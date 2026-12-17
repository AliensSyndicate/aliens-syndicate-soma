// Webhook do RevenueCat -> `groupSubscriptions/{groupId}`.
// O app grava o atributo de assinante `groupId` ao comprar; o `app_user_id` é o
// pagante (titular). Apenas o servidor escreve nessa coleção (ver regras).
const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret} = require('firebase-functions/params');
const {getFirestore} = require('firebase-admin/firestore');
const {applyBillingEvent, TIERS} = require('./billing');

const webhookAuth = defineSecret('REVENUECAT_WEBHOOK_AUTH');

// Produtos seguem o padrão `bruci_plus_<capacidade>` (ex.: bruci_plus_10).
function maxMembersOf(productId) {
  const m = /^bruci_plus_(\d+)/.exec(String(productId || ''));
  const n = m ? Number(m[1]) : null;
  return TIERS.some((t) => t.maxMembers === n) ? n : null;
}

/** Converte o payload do RevenueCat em evento normalizado (ou null se irrelevante). */
function normalize(body) {
  const e = body && body.event;
  if (!e || !e.id) return null;
  const groupId = e.subscriber_attributes && e.subscriber_attributes.groupId
    ? e.subscriber_attributes.groupId.value : null;
  const originalId = e.original_transaction_id ? String(e.original_transaction_id) : null;
  // O atributo `groupId` é do cliente (e muda se a pessoa paga por outro grupo):
  // só vale na compra inicial. Depois, a assinatura é achada pelo id original.
  if (!groupId && !originalId) return null;
  const type = e.type;
  const voluntary = type === 'CANCELLATION'
    ? e.cancel_reason !== 'BILLING_ERROR'
    : e.expiration_reason !== 'BILLING_ERROR';
  return {
    groupId,
    originalId,
    event: {
      id: e.id,
      at: e.event_timestamp_ms,
      type,
      expiresAt: e.expiration_at_ms,
      maxMembers: maxMembersOf(e.product_id),
      ownerUid: e.app_user_id,
      voluntary,
    },
  };
}

/**
 * Aplica o evento em transação; devolve o motivo do resultado.
 * Proteções: a compra inicial só vale para um grupo que existe e do qual o
 * pagante já é membro; depois, só o pagante registrado altera a assinatura.
 */
async function handle(db, body) {
  const n = normalize(body);
  if (!n) return {ok: true, reason: 'ignored'};
  return db.runTransaction(async (tx) => {
    const linkRef = n.originalId ? db.doc(`subscriptionLinks/${n.originalId}`) : null;
    const link = linkRef ? await tx.get(linkRef) : null;
    const groupId = link && link.exists ? link.data().groupId : n.groupId;
    if (!groupId) return {ok: true, reason: 'ignored'};

    const ref = db.doc(`groupSubscriptions/${groupId}`);
    const [snap, groupSnap] = await Promise.all([tx.get(ref), tx.get(db.doc(`groups/${groupId}`))]);
    const current = snap.exists ? snap.data() : null;

    if (current && current.ownerUid && n.event.ownerUid && current.ownerUid !== n.event.ownerUid) {
      return {ok: true, reason: 'not-payer'};
    }
    if (!current) {
      const members = groupSnap.exists ? groupSnap.data().memberIds : [];
      if (!members.includes(n.event.ownerUid)) return {ok: true, reason: 'not-member'};
    }
    const r = applyBillingEvent(current, n.event);
    if (r.changed) {
      const name = groupSnap.exists && typeof groupSnap.data().name === 'string' ? groupSnap.data().name : null;
      tx.set(ref, {...r.sub, ...(name ? {groupName: name} : {})});
      if (linkRef && !(link && link.exists)) tx.set(linkRef, {groupId, ownerUid: n.event.ownerUid});
    }
    return {ok: true, reason: r.reason};
  });
}

exports.billingWebhook = onRequest({secrets: [webhookAuth]}, async (req, res) => {
  if (req.method !== 'POST' || req.get('authorization') !== webhookAuth.value()) {
    res.status(401).send('unauthorized');
    return;
  }
  const out = await handle(getFirestore(), req.body);
  res.status(200).json(out);
});

exports.normalize = normalize;
exports.handle = handle;
exports.maxMembersOf = maxMembersOf;
