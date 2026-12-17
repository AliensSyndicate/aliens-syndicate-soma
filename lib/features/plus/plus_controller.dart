import 'dart:async';

import '../../data/models/group.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../domain/plus/group_subscription.dart';
import '../../domain/plus/plus_plans.dart';
import '../../services/billing/billing_service.dart';

/// Resultado de uma compra, do ponto de vista do app.
enum PlusPurchaseResult {
  /// Comprou e o servidor já confirmou a nova capacidade.
  confirmed,

  /// Comprou, mas o servidor ainda não confirmou (o webhook pode demorar).
  /// Nada se perde: a capacidade aparece sozinha quando ele chegar.
  pending,

  /// A pessoa desistiu na tela da loja.
  cancelled,
}

/// Compra e leitura dos grupos Plus. O app nunca decide a capacidade nem o
/// titular: depois de pagar, espera o servidor gravar `groupSubscriptions`.
class PlusController {
  PlusController({
    required SubscriptionRepository subscriptions,
    required BillingService billing,
    required String? Function() uid,
    this.confirmTimeout = const Duration(seconds: 90),
  }) : _subscriptions = subscriptions,
       _billing = billing,
       _uid = uid;

  final SubscriptionRepository _subscriptions;
  final BillingService _billing;
  final String? Function() _uid;

  /// Quanto esperar o webhook antes de dizer "ainda confirmando".
  final Duration confirmTimeout;

  bool get available => _billing.available;

  Stream<GroupSubscription?> watch(String groupId) =>
      _subscriptions.watchForGroup(groupId);

  Stream<List<GroupSubscription>> watchOwned() {
    final String? id = _uid();
    if (id == null) return const Stream<List<GroupSubscription>>.empty();
    return _subscriptions.watchOwned(id);
  }

  Future<List<PlusOffer>> offers() => _billing.offers();

  /// Vagas do grupo: a faixa contratada, ou o limite do grupo comum.
  static int capacityOf(GroupSubscription? sub) =>
      sub?.maxMembers ?? Group.maxMembers;

  /// Em grupo Plus só o titular administra; em grupo comum, todos.
  static bool canManage(GroupSubscription? sub, String? uid) =>
      sub == null || sub.isPayer(uid);

  /// Faixas que a pessoa pode comprar para [group]: comportam todos os membros
  /// e, se já há assinatura, são maiores que a atual.
  static List<PlusTier> choicesFor(Group group, GroupSubscription? current) {
    final int floor = current?.maxMembers ?? 0;
    return PlusPlans.fitting(
      group.memberIds.length,
    ).where((PlusTier t) => t.maxMembers > floor).toList();
  }

  Future<PlusPurchaseResult> buy({
    required String groupId,
    required PlusTier tier,
    GroupSubscription? current,
  }) async {
    final String? uid = _uid();
    if (uid == null) throw StateError('no signed-in user');
    final PurchaseOutcome outcome = await _billing.purchase(
      uid: uid,
      groupId: groupId,
      tier: tier,
      upgradeFrom: current?.maxMembers,
    );
    if (outcome == PurchaseOutcome.cancelled) return PlusPurchaseResult.cancelled;
    try {
      await watch(groupId)
          .firstWhere(
            (GroupSubscription? s) => s != null && s.maxMembers >= tier.maxMembers,
          )
          .timeout(confirmTimeout);
      return PlusPurchaseResult.confirmed;
    } on TimeoutException {
      return PlusPurchaseResult.pending;
    }
  }

  Future<void> restore() async {
    final String? uid = _uid();
    if (uid != null) await _billing.restore(uid);
  }

  Future<bool> manage() => _billing.openManagement();
}
