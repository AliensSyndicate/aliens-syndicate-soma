// Cobrança direta pelo Google Play Billing (sem intermediário).
//
// O app compra com `obfuscatedAccountId = uid do pagante` e
// `obfuscatedProfileId = id do grupo`. O Google guarda esses dois valores junto
// da compra, então o servidor NÃO confia no que o app diz: pergunta à API do
// Google Play (subscriptionsv2) e lê dali quem paga, por qual grupo, qual
// produto e até quando está pago.
//
// Dois caminhos levam ao mesmo cálculo (`applyBillingEvent`, ver billing.js):
//  - `claimPlayPurchase` (callable): o app acabou de comprar e entrega o token.
//  - `onPlayNotification` (Pub/Sub): notificações em tempo real do Google
//    (renovação, cancelamento, falha de cobrança, expiração, reembolso).
// Em ambos o estado é buscado na API (nunca derivado do texto da notificação),
// então notificações repetidas ou fora de ordem são inofensivas.
const crypto = require('node:crypto');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onMessagePublished} = require('firebase-functions/v2/pubsub');
const {getFirestore} = require('firebase-admin/firestore');
const {GoogleAuth} = require('google-auth-library');
const {applyBillingEvent, TIERS} = require('./billing');

const PACKAGE_NAME = 'com.alienssyndicate.bruci';
const TOPIC = 'play-rtdn';
const API = 'https://androidpublisher.googleapis.com/androidpublisher/v3';

// Produtos seguem o padrão `bruci_plus_<capacidade>` (ex.: bruci_plus_10).
function maxMembersOf(productId) {
  const m = /^bruci_plus_(\d+)/.exec(String(productId || ''));
  const n = m ? Number(m[1]) : null;
  return TIERS.some((t) => t.maxMembers === n) ? n : null;
}

const tokenKeyOf = (token) => crypto.createHash('sha256').update(String(token)).digest('hex');

let auth = null;
/** Consulta a assinatura no Google Play. Usa a conta de serviço da própria função. */
async function fetchSubscription(token) {
  auth ||= new GoogleAuth({scopes: ['https://www.googleapis.com/auth/androidpublisher']});
  const client = await auth.getClient();
  const url = `${API}/applications/${PACKAGE_NAME}/purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`;
  try {
    return (await client.request({url})).data;
  } catch (e) {
    const status = e && e.response && e.response.status;
    if (status === 404 || status === 410 || status === 400) return null;
    throw e;
  }
}

/**
 * Converte a assinatura do Google em evento de cobrança (ou null se irrelevante).
 * Pura: não lê relógio nem rede. [now] vira o instante do evento.
 */
function toEvent(resource, token, now) {
  if (!resource) return null;
  const ids = resource.externalAccountIdentifiers || {};
  const groupId = ids.obfuscatedExternalProfileId || null;
  const ownerUid = ids.obfuscatedExternalAccountId || null;
  const line = (resource.lineItems || [])[0];
  if (!groupId || !ownerUid || !line) return null;
  const maxMembers = maxMembersOf(line.productId);
  if (!maxMembers) return null;
  const expiresAt = Date.parse(line.expiryTime);
  if (!Number.isFinite(expiresAt)) return null;

  const state = String(resource.subscriptionState || '');
  const ctx = resource.canceledStateContext || {};
  const key = tokenKeyOf(token);
  const base = {
    id: `${key.slice(0, 16)}:${state}:${expiresAt}`,
    at: now,
    expiresAt,
    maxMembers,
    ownerUid,
  };
  let type;
  let voluntary;
  switch (state) {
    case 'SUBSCRIPTION_STATE_ACTIVE':
      type = 'RENEWAL';
      break;
    case 'SUBSCRIPTION_STATE_CANCELED':
      type = 'CANCELLATION';
      voluntary = Boolean(ctx.userInitiatedCancellation);
      break;
    case 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD':
    case 'SUBSCRIPTION_STATE_ON_HOLD':
    case 'SUBSCRIPTION_STATE_PAUSED':
      type = 'BILLING_ISSUE';
      break;
    case 'SUBSCRIPTION_STATE_EXPIRED':
      type = 'EXPIRATION';
      voluntary = Boolean(ctx.userInitiatedCancellation);
      break;
    default:
      // PENDING (pagamento ainda não concluído) e estados desconhecidos.
      return null;
  }
  const linked = resource.linkedPurchaseToken ? tokenKeyOf(resource.linkedPurchaseToken) : null;
  return {groupId, tokenKey: key, linkedKey: linked, event: {...base, type, voluntary}};
}

/**
 * Aplica o evento em transação; devolve o motivo do resultado.
 * Proteções: a compra inicial só vale para um grupo que existe e do qual o
 * pagante já é membro; depois, só o pagante registrado altera a assinatura; e
 * eventos de um token antigo (ex.: a assinatura trocada num upgrade) nunca
 * encurtam o período pago pelo token atual.
 */
async function applyPlayEvent(db, n) {
  return db.runTransaction(async (tx) => {
    const ref = db.doc(`groupSubscriptions/${n.groupId}`);
    const [snap, groupSnap] = await Promise.all([tx.get(ref), tx.get(db.doc(`groups/${n.groupId}`))]);
    const current = snap.exists ? snap.data() : null;
    const {event} = n;

    if (current && current.ownerUid && current.ownerUid !== event.ownerUid) {
      return {ok: true, reason: 'not-payer'};
    }
    if (!current) {
      const members = groupSnap.exists ? groupSnap.data().memberIds : [];
      if (!members.includes(event.ownerUid)) return {ok: true, reason: 'not-member'};
    } else if (current.currentToken && current.currentToken !== n.tokenKey) {
      const isUpgrade = n.linkedKey && n.linkedKey === current.currentToken;
      const isNewer = event.expiresAt > Number(current.paidThrough);
      if (!isUpgrade && !isNewer) return {ok: true, reason: 'superseded'};
    }
    const r = applyBillingEvent(current, event);
    if (r.changed) {
      const name = groupSnap.exists && typeof groupSnap.data().name === 'string' ? groupSnap.data().name : null;
      tx.set(ref, {...r.sub, currentToken: n.tokenKey, ...(name ? {groupName: name} : {})});
    }
    return {ok: true, reason: r.reason};
  });
}

/** Busca o estado no Google e aplica. [fetcher] e [now] são injetáveis para teste. */
async function processToken(db, token, {fetcher = fetchSubscription, now = Date.now, uid} = {}) {
  const resource = await fetcher(token);
  if (!resource) return {ok: false, reason: 'unknown-token'};
  const n = toEvent(resource, token, now());
  if (!n) return {ok: false, reason: 'ignored'};
  if (uid && n.event.ownerUid !== uid) return {ok: false, reason: 'wrong-account'};
  return applyPlayEvent(db, n);
}

/** O app entrega o token logo após comprar. Só o dono da compra pode reivindicá-la. */
exports.claimPlayPurchase = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'sign-in required');
  const token = request.data && request.data.purchaseToken;
  if (typeof token !== 'string' || token.length < 10 || token.length > 2000) {
    throw new HttpsError('invalid-argument', 'purchaseToken required');
  }
  const out = await processToken(getFirestore(), token, {uid});
  if (out.reason === 'wrong-account') throw new HttpsError('permission-denied', 'purchase belongs to another account');
  return out;
});

/** Notificações em tempo real do Google Play (tópico Pub/Sub `play-rtdn`). */
exports.onPlayNotification = onMessagePublished(TOPIC, async (event) => {
  const msg = event.data.message.json || {};
  if (msg.packageName && msg.packageName !== PACKAGE_NAME) return;
  const token = (msg.subscriptionNotification && msg.subscriptionNotification.purchaseToken) ||
    (msg.voidedPurchaseNotification && msg.voidedPurchaseNotification.purchaseToken);
  if (!token) return; // testNotification e tipos que não tratamos
  const out = await processToken(getFirestore(), token);
  console.log('onPlayNotification', JSON.stringify({reason: out.reason}));
});

exports.maxMembersOf = maxMembersOf;
exports.toEvent = toEvent;
exports.applyPlayEvent = applyPlayEvent;
exports.processToken = processToken;
exports.tokenKeyOf = tokenKeyOf;
