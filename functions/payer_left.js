// Titular que sai do grupo Plus (spec, seção 8): o grupo é ENCERRADO e segue a
// política de retenção; não há transferência de titularidade na V1.
//
// "Encerrar" aqui significa: o grupo fica inativo agora (some para os membros,
// dados preservados) e entra na rotina de exclusão já existente depois do
// prazo de retenção (hoje 7 dias), em vez de apagar tudo de imediato — a spec
// pede para não apagar dados já pagos antes de conciliar assinatura/renovação.
//
// A assinatura na loja NÃO é cancelada daqui (só a pessoa pode, na loja). Por
// isso a marca `ended` faz o webhook ignorar renovações futuras: elas não
// reativam o grupo, e a tela avisa a pessoa para cancelar na loja.
const {POLICY} = require('./billing');

/**
 * Encerra a assinatura de [groupId] se [uid] for o titular. Idempotente.
 * @returns {Promise<'ended'|'not-payer'|'no-subscription'|'already'>}
 */
async function endGroupIfPayerLeft({db, groupId, uid, now}) {
  const ref = db.doc(`groupSubscriptions/${groupId}`);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return 'no-subscription';
    const sub = snap.data();
    if (sub.ownerUid !== uid) return 'not-payer';
    if (sub.ended || sub.purging) return 'already';
    tx.update(ref, {
      ended: true,
      endedAt: now,
      // Mesmos campos que o ciclo de cobrança usa para derivar a janela:
      // ficam coerentes com `statusAt` (revalidado na exclusão agendada).
      paidThrough: now,
      cancelledVoluntarily: true,
      billingIssue: false,
      activeUntil: now,
      deleteAfter: now + POLICY.inactiveRetentionMs,
      status: 'inactive',
    });
    return 'ended';
  });
}

module.exports = {endGroupIfPayerLeft};
