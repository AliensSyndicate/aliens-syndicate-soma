// Ciclo de cobrança dos grupos Plus. Funções puras: nada aqui lê relógio, rede
// ou banco, para poderem ser testadas e reaproveitadas pela Cloud Function de
// webhook e pela varredura agendada. Todos os instantes são milissegundos UTC,
// derivados de timestamps de vencimento (nunca de "dias de calendário").

const DAY = 24 * 60 * 60 * 1000;

// Parâmetros configuráveis (spec, seção 13): não são decisões fechadas.
const POLICY = Object.freeze({
  // Falha involuntária de renovação: benefícios ainda ativos.
  graceActiveMs: 7 * DAY,
  // Depois da carência: grupo INATIVO (oculto, dados preservados).
  inactiveRetentionMs: 7 * DAY,
  // Cancelamento voluntário: benefícios até o fim do período pago + este prazo.
  // A spec não define carência para cancelamento voluntário; por padrão é zero.
  voluntaryGraceMs: 0,
});

// Faixas mensais PROPOSTAS (sujeitas a validação de custo e regras das lojas).
const TIERS = Object.freeze([
  {maxMembers: 5, priceCents: 990},
  {maxMembers: 10, priceCents: 1490},
  {maxMembers: 20, priceCents: 2490},
  {maxMembers: 50, priceCents: 4990},
  {maxMembers: 100, priceCents: 8990},
]);

/** Janela de acesso derivada dos timestamps da assinatura. */
function computeWindow(sub, policy = POLICY) {
  const due = Number(sub.paidThrough);
  if (!Number.isFinite(due)) throw new Error('paidThrough inválido');
  const grace = sub.cancelledVoluntarily ? policy.voluntaryGraceMs : policy.graceActiveMs;
  const activeUntil = due + grace;
  return {activeUntil, deleteAfter: activeUntil + policy.inactiveRetentionMs};
}

/** 'active' | 'inactive' | 'deleted' no instante [now]. */
function statusAt(sub, now, policy = POLICY) {
  const {activeUntil, deleteAfter} = computeWindow(sub, policy);
  if (now < activeUntil) return 'active';
  if (now < deleteAfter) return 'inactive';
  return 'deleted';
}

/**
 * Aplica um evento (já normalizado) da loja à assinatura [sub] (pode ser null).
 * Idempotente: eventos repetidos ou mais antigos que o último aplicado são
 * ignorados. Nunca restaura um grupo que já entrou em exclusão (`purging`).
 */
function applyBillingEvent(sub, event, policy = POLICY) {
  const current = sub || {};
  if (current.lastEventId === event.id) return {sub: current, changed: false, reason: 'duplicate'};
  if (current.lastEventAt && event.at < current.lastEventAt) {
    return {sub: current, changed: false, reason: 'stale'};
  }
  if (current.purging) return {sub: current, changed: false, reason: 'purging'};
  // O titular saiu: o grupo foi encerrado e renovações não o reativam.
  if (current.ended) return {sub: current, changed: false, reason: 'ended'};

  const next = {...current, lastEventId: event.id, lastEventAt: event.at};
  switch (event.type) {
    case 'INITIAL_PURCHASE':
    case 'RENEWAL':
    case 'PRODUCT_CHANGE':
    case 'UNCANCELLATION':
      next.paidThrough = event.expiresAt;
      next.cancelledVoluntarily = false;
      next.billingIssue = false;
      if (event.maxMembers) next.maxMembers = event.maxMembers;
      if (event.ownerUid) next.ownerUid = event.ownerUid;
      break;
    case 'CANCELLATION':
      // Cancelou, mas segue pago até o fim do período.
      next.cancelledVoluntarily = event.voluntary !== false;
      break;
    case 'BILLING_ISSUE':
      // Falha involuntária: o vencimento (paidThrough) continua a referência.
      next.billingIssue = true;
      break;
    case 'EXPIRATION':
      next.cancelledVoluntarily = event.voluntary === true;
      if (Number.isFinite(event.expiresAt)) next.paidThrough = event.expiresAt;
      break;
    default:
      return {sub: current, changed: false, reason: 'ignored'};
  }
  if (!Number.isFinite(Number(next.paidThrough))) return {sub: current, changed: false, reason: 'no-period'};
  Object.assign(next, computeWindow(next, policy));
  next.status = statusAt(next, event.at, policy);
  return {sub: next, changed: true, reason: 'applied'};
}

/** Menor faixa que comporta [members]; null acima do teto. */
function tierFor(members) {
  return TIERS.find((t) => members <= t.maxMembers) || null;
}

/** Próxima faixa acima da capacidade contratada; null no teto. */
function nextTierAbove(maxMembers) {
  return TIERS.find((t) => t.maxMembers > maxMembers) || null;
}

module.exports = {DAY, POLICY, TIERS, computeWindow, statusAt, applyBillingEvent, tierFor, nextTierAbove};
