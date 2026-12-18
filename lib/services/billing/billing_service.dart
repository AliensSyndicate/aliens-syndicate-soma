import '../../core/errors/app_exception.dart';
import '../../data/memory/memory_subscription_repository.dart';
import '../../domain/plus/group_subscription.dart';
import '../../domain/plus/plus_plans.dart';

/// Faixa à venda, com o preço que a LOJA mostra (o das faixas em `PlusPlans` é
/// só uma proposta e nunca deve ser exibido como definitivo).
class PlusOffer {
  const PlusOffer({required this.tier, required this.priceLabel});

  final PlusTier tier;

  /// Preço formatado pela loja, na moeda do usuário. Nulo se a loja não o informou.
  final String? priceLabel;
}

enum PurchaseOutcome { purchased, cancelled }

/// Compra de grupos Plus pela loja (hoje, Google Play Billing direto).
/// O app nunca decide a capacidade: depois de comprar, espera o servidor
/// (validação na API do Google) gravar a assinatura.
abstract interface class BillingService {
  /// `false` quando a cobrança não está configurada neste build.
  bool get available;

  Future<List<PlusOffer>> offers();

  /// Compra [tier] para [groupId]. [upgradeFrom] é a capacidade atual quando é
  /// uma troca de faixa de assinatura existente. Lança [AppException] em falha;
  /// cancelar não é falha.
  Future<PurchaseOutcome> purchase({
    required String uid,
    required String groupId,
    required PlusTier tier,
    int? upgradeFrom,
  });

  /// Recupera compras da conta da loja (aparelho novo).
  Future<void> restore(String uid);

  /// Abre o gerenciamento de assinaturas da loja (cancelar, trocar forma de pagamento).
  Future<bool> openManagement();
}

/// Cobrança desligada (fora do Android): o app não vende nada.
class UnavailableBillingService implements BillingService {
  const UnavailableBillingService();

  @override
  bool get available => false;

  @override
  Future<List<PlusOffer>> offers() async => const <PlusOffer>[];

  @override
  Future<PurchaseOutcome> purchase({
    required String uid,
    required String groupId,
    required PlusTier tier,
    int? upgradeFrom,
  }) => throw const AppException(AppErrorCode.billingUnavailable);

  @override
  Future<void> restore(String uid) async {}

  @override
  Future<bool> openManagement() async => false;
}

/// Para testes: faz o papel da loja + servidor gravando a assinatura em memória.
class MemoryBillingService implements BillingService {
  MemoryBillingService(this.subscriptions);

  final MemorySubscriptionRepository subscriptions;

  /// Próximo resultado simulado: 'cancel' ou 'error'; nulo = compra com sucesso.
  String? nextResult;
  bool isAvailable = true;
  final List<String> log = <String>[];
  DateTime Function() now = DateTime.now;

  @override
  bool get available => isAvailable;

  @override
  Future<List<PlusOffer>> offers() async => <PlusOffer>[
    for (final PlusTier t in PlusPlans.tiers)
      PlusOffer(
        tier: t,
        priceLabel: 'R\$ ${(t.monthlyPriceCents / 100).toStringAsFixed(2)}',
      ),
  ];

  @override
  Future<PurchaseOutcome> purchase({
    required String uid,
    required String groupId,
    required PlusTier tier,
    int? upgradeFrom,
  }) async {
    log.add('buy:${tier.productId}:$groupId${upgradeFrom == null ? '' : ':from$upgradeFrom'}');
    final String? result = nextResult;
    nextResult = null;
    if (result == 'cancel') return PurchaseOutcome.cancelled;
    if (result == 'error') {
      throw const AppException(AppErrorCode.purchaseFailed);
    }
    final DateTime t = now();
    final DateTime paid = t.add(const Duration(days: 30));
    final DateTime active = paid.add(const Duration(days: 7));
    subscriptions.grant(
      GroupSubscription(
        groupId: groupId,
        ownerUid: subscriptions[groupId]?.ownerUid ?? uid,
        maxMembers: tier.maxMembers,
        paidThrough: paid,
        activeUntil: active,
        deleteAfter: active.add(const Duration(days: 7)),
      ),
    );
    return PurchaseOutcome.purchased;
  }

  @override
  Future<void> restore(String uid) async => log.add('restore');

  @override
  Future<bool> openManagement() async {
    log.add('manage');
    return true;
  }
}
