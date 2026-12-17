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
  if (!groupId) return null;
  const type = e.type;
  const voluntary = type === 'CANCELLATION'
    ? e.cancel_reason !== 'BILLING_ERROR'
    : e.expiration_reason !== 'BILLING_ERROR';
  return {
    groupId,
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

/** Aplica o evento em transação; devolve o motivo do resultado. */
async function handle(db, body) {
  const n = normalize(body);
  if (!n) return {ok: true, reason: 'ignored'};
  const ref = db.doc(`groupSubscriptions/${n.groupId}`);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const r = applyBillingEvent(snap.exists ? snap.data() : null, n.event);
    if (r.changed) tx.set(ref, r.sub);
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
