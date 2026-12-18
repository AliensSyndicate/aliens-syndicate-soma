import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/plus/plus_plans.dart';
import '../platform/external_actions.dart';
import 'billing_service.dart';

/// RevenueCat de verdade. A chave pública vem do build
/// (`--dart-define=REVENUECAT_ANDROID_KEY=...` / `REVENUECAT_IOS_KEY=...`); sem
/// ela use [UnavailableBillingService].
///
/// O `app_user_id` é o uid do Firebase (o titular). O grupo comprado vai no
/// atributo `groupId`, que o webhook lê só na compra inicial.
class RevenueCatBillingService implements BillingService {
  RevenueCatBillingService({required String apiKey, ExternalActions? actions})
    : _apiKey = apiKey,
      _actions = actions;

  final String _apiKey;
  final ExternalActions? _actions;
  bool _configured = false;
  String? _uid;

  @override
  bool get available => _apiKey.isNotEmpty;

  Future<void> _ensure([String? uid]) async {
    if (!_configured) {
      await Purchases.configure(PurchasesConfiguration(_apiKey));
      _configured = true;
    }
    if (uid != null && _uid != uid) {
      await Purchases.logIn(uid);
      _uid = uid;
    }
  }

  AppException _failure(Object e) {
    if (e is PlatformException) {
      final PurchasesErrorCode code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.networkError) {
        return const AppException(AppErrorCode.network);
      }
    }
    debugPrint('Purchase failed: $e');
    return AppException(AppErrorCode.purchaseFailed, details: '$e');
  }

  @override
  Future<List<PlusOffer>> offers() async {
    if (!available) return const <PlusOffer>[];
    try {
      await _ensure();
      final List<StoreProduct> products = await Purchases.getProducts(<String>[
        for (final PlusTier t in PlusPlans.tiers) t.productId,
      ]);
      // Na Google Play o identificador de assinatura vem como `produto:plano-base`.
      StoreProduct? find(PlusTier t) {
        for (final StoreProduct p in products) {
          if (p.identifier == t.productId ||
              p.identifier.startsWith('${t.productId}:')) {
            return p;
          }
        }
        return null;
      }

      return <PlusOffer>[
        for (final PlusTier t in PlusPlans.tiers)
          if (find(t) != null)
            PlusOffer(tier: t, priceLabel: find(t)!.priceString),
      ];
    } on Object catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<PurchaseOutcome> purchase({
    required String uid,
    required String groupId,
    required PlusTier tier,
    int? upgradeFrom,
  }) async {
    if (!available) throw const AppException(AppErrorCode.billingUnavailable);
    try {
      await _ensure(uid);
      final List<StoreProduct> products = await Purchases.getProducts(
        <String>[tier.productId],
      );
      if (products.isEmpty) {
        throw const AppException(AppErrorCode.billingUnavailable);
      }
      await Purchases.setAttributes(<String, String>{'groupId': groupId});
      final StoreProductChangeInfo? change = upgradeFrom == null
          ? null
          : StoreProductChangeInfo(
              'bruci_plus_$upgradeFrom',
              replacementMode: StoreReplacementMode.chargeProratedPrice,
            );
      await Purchases.purchase(
        PurchaseParams.storeProduct(
          products.first,
          productChangeInfo: change,
        ),
      );
      return PurchaseOutcome.purchased;
    } on AppException {
      rethrow;
    } on Object catch (e) {
      if (e is PlatformException &&
          PurchasesErrorHelper.getErrorCode(e) ==
              PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      throw _failure(e);
    }
  }

  @override
  Future<void> restore(String uid) async {
    if (!available) throw const AppException(AppErrorCode.billingUnavailable);
    try {
      await _ensure(uid);
      await Purchases.restorePurchases();
    } on Object catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<bool> openManagement() async {
    final ExternalActions? actions = _actions;
    if (actions == null) return false;
    return actions.openUrl(
      defaultTargetPlatform == TargetPlatform.iOS
          ? 'https://apps.apple.com/account/subscriptions'
          : 'https://play.google.com/store/account/subscriptions',
    );
  }
}
