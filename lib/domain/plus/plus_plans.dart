/// Faixa mensal do grupo Plus. Valores PROPOSTOS, sujeitos à validação de custo
/// e às regras das lojas: não publicar como preço definitivo (spec, seção 6).
class PlusTier {
  const PlusTier({required this.maxMembers, required this.monthlyPriceCents});

  /// Capacidade contratada (o titular conta como integrante).
  final int maxMembers;
  final int monthlyPriceCents;

  /// Produto na loja (Google Play): `bruci_plus_<capacidade>`. O servidor lê a
  /// capacidade desse mesmo padrão (`functions/play_billing.js`).
  String get productId => 'bruci_plus_$maxMembers';
}

enum InviteDecisionKind {
  /// Há vaga: o convite pode ser enviado.
  allowed,

  /// Sem vaga: mostrar o sheet de upgrade para [InviteDecision.nextTier].
  upgradeRequired,

  /// No teto da maior faixa: apenas informar o limite, sem sugerir plano.
  ceilingReached,
}

class InviteDecision {
  const InviteDecision(this.kind, [this.nextTier]);

  final InviteDecisionKind kind;
  final PlusTier? nextTier;
}

abstract final class PlusPlans {
  /// Faixas que comportam [members] integrantes.
  static List<PlusTier> fitting(int members) =>
      tiers.where((PlusTier t) => t.maxMembers >= members).toList();

  static const List<PlusTier> tiers = <PlusTier>[
    PlusTier(maxMembers: 5, monthlyPriceCents: 990),
    PlusTier(maxMembers: 10, monthlyPriceCents: 1490),
    PlusTier(maxMembers: 20, monthlyPriceCents: 2490),
    PlusTier(maxMembers: 50, monthlyPriceCents: 4990),
    PlusTier(maxMembers: 100, monthlyPriceCents: 8990),
  ];

  /// Menor faixa que comporta [members]; nulo acima do teto.
  static PlusTier? forMembers(int members) {
    for (final PlusTier t in tiers) {
      if (members <= t.maxMembers) return t;
    }
    return null;
  }

  /// Próxima faixa acima da capacidade contratada; nulo no teto.
  static PlusTier? nextAbove(int capacity) {
    for (final PlusTier t in tiers) {
      if (t.maxMembers > capacity) return t;
    }
    return null;
  }

  /// O botão adicionar fica sempre ativo; ao tocar, isto decide o que mostrar.
  /// Sem pagamento confirmado nenhum convite passa da capacidade (as regras do
  /// Firestore também impõem isso no servidor).
  static InviteDecision decideInvite({
    required int members,
    required int capacity,
  }) {
    if (members < capacity) return const InviteDecision(InviteDecisionKind.allowed);
    final PlusTier? next = nextAbove(capacity);
    return next == null
        ? const InviteDecision(InviteDecisionKind.ceilingReached)
        : InviteDecision(InviteDecisionKind.upgradeRequired, next);
  }
}
