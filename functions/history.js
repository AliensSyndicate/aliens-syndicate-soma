// Retenção do histórico de localização (recurso Plus): 30 dias.
//
// - `purgeOldHistory` roda agendada e apaga, em lotes, os pontos mais velhos que
//   a retenção. Idempotente: pode rodar de novo a qualquer momento.
// - `purgeMemberData` apaga histórico e posições de quem saiu (ou foi removido)
//   do grupo, para nada ficar órfão e ilegível no banco.
const {onDocumentDeleted} = require('firebase-functions/v2/firestore');
const {getFirestore} = require('firebase-admin/firestore');
const {endGroupIfPayerLeft} = require('./payer_left');

const DAY = 24 * 60 * 60 * 1000;
/** Parâmetro configurável (spec: "até 30 dias"). */
const RETENTION_MS = 30 * DAY;

/**
 * Apaga pontos anteriores a `now - retentionMs`. Devolve quantos apagou.
 * @param {object} o
 * @param {FirebaseFirestore.Firestore} o.db
 * @param {number} o.now milissegundos UTC
 */
async function purgeOldHistory({db, now, retentionMs = RETENTION_MS, batchSize = 400, maxBatches = 50}) {
  const cutoff = now - retentionMs;
  let deleted = 0;
  for (let i = 0; i < maxBatches; i++) {
    const snap = await db.collectionGroup('history').where('timestamp', '<', cutoff).limit(batchSize).get();
    if (snap.empty) break;
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    deleted += snap.size;
    if (snap.size < batchSize) break;
  }
  return {deleted, cutoff};
}

/** Apaga o que pertencia a um integrante que não está mais no grupo. */
async function purgeMemberData(db, groupId, uid) {
  const base = `groups/${groupId}/members/${uid}`;
  await db.recursiveDelete(db.collection(`${base}/history`));
  await db.recursiveDelete(db.collection(`${base}/locations`));
  // Cópias de locais que esta pessoa compartilhava com o grupo deixam de aparecer.
  const shares = await db.collection(`groups/${groupId}/placeShares`).where('createdBy', '==', uid).get();
  await Promise.all(shares.docs.map((d) => d.ref.delete()));
  // "Acompanhar" entre esta pessoa e os outros termina com a saída dela.
  const follows = db.collection(`groups/${groupId}/follows`);
  for (const field of ['targetUid', 'followerUid']) {
    const snap = await follows.where(field, '==', uid).get();
    await Promise.all(snap.docs.map((d) => d.ref.delete()));
  }
}

const onMemberDeleted = onDocumentDeleted('groups/{groupId}/members/{uid}', async (event) => {
  const db = getFirestore();
  await purgeMemberData(db, event.params.groupId, event.params.uid);
  // Se quem saiu era o titular do Plus, o grupo é encerrado (ver payer_left.js).
  await endGroupIfPayerLeft({db, groupId: event.params.groupId, uid: event.params.uid, now: Date.now()});
});

module.exports = {RETENTION_MS, purgeOldHistory, purgeMemberData, onMemberDeleted};
