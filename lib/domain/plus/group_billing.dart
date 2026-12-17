/// Estado de acesso de um grupo Plus. Espelha `functions/billing.js`: a
/// contagem usa o timestamp de vencimento, nunca dias de calendário.
enum GroupAccessStatus { active, inactive, deleted }

class BillingPolicy {
  const BillingPolicy({
    this.graceActive = const Duration(days: 7),
    this.inactiveRetention = const Duration(days: 7),
    this.voluntaryGrace = Duration.zero,
  });

  /// Falha involuntária de renovação: benefícios ainda disponíveis.
  final Duration graceActive;

  /// Depois da carência: grupo oculto, dados preservados e recuperáveis.
  final Duration inactiveRetention;

  /// Cancelamento voluntário: prazo após o fim do período pago (a spec não
  /// define; por padrão zero).
  final Duration voluntaryGrace;
}

class GroupBilling {
  const GroupBilling({
    required this.paidThrough,
    this.cancelledVoluntarily = false,
    this.policy = const BillingPolicy(),
  });

  /// Vencimento do período pago.
  final DateTime paidThrough;
  final bool cancelledVoluntarily;
  final BillingPolicy policy;

  DateTime get activeUntil => paidThrough.add(
    cancelledVoluntarily ? policy.voluntaryGrace : policy.graceActive,
  );

  DateTime get deleteAfter => activeUntil.add(policy.inactiveRetention);

  GroupAccessStatus statusAt(DateTime now) {
    if (now.isBefore(activeUntil)) return GroupAccessStatus.active;
    if (now.isBefore(deleteAfter)) return GroupAccessStatus.inactive;
    return GroupAccessStatus.deleted;
  }
}
