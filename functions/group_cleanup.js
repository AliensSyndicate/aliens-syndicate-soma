// Varredura agendada que exclui grupos Plus DELETADOS. Idempotente, em lotes e
// com revalidação transacional da cobrança imediatamente antes de apagar.
const {statusAt} = require('./billing');

/**
 * @param {object} o
 * @param {FirebaseFirestore.Firestore} o.db
 * @param {(groupId: string) => Promise<void>} o.deleteFiles apaga arquivos exclusivos do grupo
 * @param {number} o.now milissegundos UTC
 * @param {number} [o.limit] grupos por execução (lote)
 */
async function sweepDeletedGroups({db, deleteFiles, now, limit = 20}) {
  const due = await db.collection('groupSubscriptions').where('deleteAfter', '<=', now).limit(limit).get();
  const result = {deleted: [], skipped: []};
  for (const doc of due.docs) {
    const groupId = doc.id;
    const subRef = doc.ref;
    // Revalida e "reserva" a exclusão em uma transação: uma renovação gravada
    // no mesmo instante conflita e a transação reexecuta, vendo o grupo ativo.
    const verdict = await db.runTransaction(async (tx) => {
      const fresh = await tx.get(subRef);
      if (!fresh.exists) return 'gone';
      const sub = fresh.data();
      if (statusAt(sub, now) !== 'deleted') return 'revalidated';
      if (sub.purging && sub.purgeStartedAt > now - 10 * 60 * 1000) return 'in-progress';
      tx.update(subRef, {purging: true, purgeStartedAt: now, status: 'deleted'});
      return 'go';
    });
    if (verdict !== 'go') {
      result.skipped.push({groupId, reason: verdict});
      continue;
    }
    // Contas, conexões individuais e outros grupos não são tocados: apenas o
    // documento do grupo, suas subcoleções e os arquivos exclusivos dele.
    await db.recursiveDelete(db.doc(`groups/${groupId}`));
    await deleteFiles(groupId);
    await subRef.delete();
    result.deleted.push(groupId);
  }
  return result;
}

module.exports = {sweepDeletedGroups};
