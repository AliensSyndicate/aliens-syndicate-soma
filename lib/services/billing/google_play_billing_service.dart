import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/plus/plus_plans.dart';
import '../platform/external_actions.dart';
import 'billing_service.dart';

/// Entrega o token de uma compra ao servidor e devolve o motivo
/// (`applied`, `duplicate`, `not-member`...). Quem valida é o servidor, junto à
/// API do Google Play; o app só repassa o token.
typedef PurchaseClaimer = Future<String> Function(String purchaseToken);

/// Motivos em que a compra foi aceita pelo servidor e pode ser confirmada
/// (acknowledge) na loja. Nos demais, ela fica sem confirmação e o Google
/// devolve o dinheiro sozinho em 3 dias.
const Set<String> acceptedClaimReasons = <String>{
  'applied',
  'duplicate',
  'superseded',
};

/// Compra direta pelo Google Play Billing (Android).
///
/// A compra leva o uid do pagante (`obfuscatedAccountId`) e o id do grupo
/// (`obfuscatedProfileId`); o Google as guarda junto da assinatura e o servidor
/// as lê de lá. O app nunca decide a capacidade: depois de comprar, espera o
/// servidor gravar `groupSubscriptions`.
class GooglePlayBillingService implements BillingService {
  GooglePlayBillingService({
    InAppPurchase? iap,
    PurchaseClaimer? claimer,
    ExternalActions? actions,
  }) : _iapOverride = iap,
       _claimer = claimer ?? _claimOnServer,
       _actions = actions;

  final InAppPurchase? _iapOverride;
  final PurchaseClaimer _claimer;
  final ExternalActions? _actions;

  InAppPurchase get _iap => _iapOverride ?? InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _stream;
  Completer<PurchaseOutcome>? _pending;
  String? _pendingProduct;

  static Future<String> _claimOnServer(String token) async {
    final HttpsCallableResult<dynamic> r = await FirebaseFunctions.instance
        .httpsCallable('claimPlayPurchase')
        .call(<String, dynamic>{'purchaseToken': token});
    final Object? data = r.data;
    return data is Map ? '${data['reason']}' : 'unknown';
  }

  @override
  bool get available =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Começa a ouvir as compras. Compras pendentes de uma sessão anterior (o app
  /// fechou antes de confirmar) são reentregues assim que alguém escuta.
  void _listen() {
    _stream ??= _iap.purchaseStream.listen((List<PurchaseDetails> updates) {
      for (final PurchaseDetails p in updates) {
        unawaited(_handle(p));
      }
    }, onError: (Object e) => _fail(e));
  }

  Future<void> _handle(PurchaseDetails p) async {
    final bool ours = _pending != null && p.productID == _pendingProduct;
    switch (p.status) {
      case PurchaseStatus.pending:
        // Pagamento ainda em andamento: o servidor confirma quando concluir.
        if (ours) _finish(PurchaseOutcome.purchased);
      case PurchaseStatus.canceled:
        if (ours) _finish(PurchaseOutcome.cancelled);
      case PurchaseStatus.error:
        if (ours) _fail(p.error?.message ?? 'purchase error');
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        await _settle(p, ours: ours);
    }
  }

  Future<void> _settle(PurchaseDetails p, {required bool ours}) async {
    try {
      final String reason = await _claimer(
        p.verificationData.serverVerificationData,
      );
      if (!acceptedClaimReasons.contains(reason)) {
        if (ours) _fail('claim rejected: $reason');
        return;
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      if (ours) _finish(PurchaseOutcome.purchased);
    } on Object catch (e) {
      // Sem rede ou servidor indisponível: não confirma agora. A compra volta
      // na próxima abertura do app e é tentada de novo.
      if (ours) _fail(e);
    }
  }

  void _finish(PurchaseOutcome outcome) {
    final Completer<PurchaseOutcome>? c = _pending;
    _pending = null;
    _pendingProduct = null;
    if (c != null && !c.isCompleted) c.complete(outcome);
  }

  void _fail(Object error) {
    final Completer<PurchaseOutcome>? c = _pending;
    _pending = null;
    _pendingProduct = null;
    debugPrint('Purchase failed: $error');
    if (c != null && !c.isCompleted) {
      c.completeError(_failure(error));
    }
  }

  AppException _failure(Object e) {
    if (e is FirebaseFunctionsException && e.code == 'unavailable') {
      return const AppException(AppErrorCode.network);
    }
    return AppException(AppErrorCode.purchaseFailed, details: '$e');
  }

  @override
  Future<List<PlusOffer>> offers() async {
    if (!available) return const <PlusOffer>[];
    try {
      _listen();
      if (!await _iap.isAvailable()) return const <PlusOffer>[];
      final ProductDetailsResponse r = await _iap.queryProductDetails(<String>{
        for (final PlusTier t in PlusPlans.tiers) t.productId,
      });
      ProductDetails? find(PlusTier t) {
        for (final ProductDetails p in r.productDetails) {
          if (p.id == t.productId) return p;
        }
        return null;
      }

      return <PlusOffer>[
        for (final PlusTier t in PlusPlans.tiers)
          if (find(t) != null) PlusOffer(tier: t, priceLabel: find(t)!.price),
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
    if (_pending != null) throw const AppException(AppErrorCode.purchaseFailed);
    try {
      _listen();
      final ProductDetailsResponse r = await _iap.queryProductDetails(<String>{
        tier.productId,
      });
      if (r.productDetails.isEmpty) {
        throw const AppException(AppErrorCode.billingUnavailable);
      }
      final ProductDetails details = r.productDetails.first;
      ChangeSubscriptionParam? change;
      if (upgradeFrom != null) {
        change = ChangeSubscriptionParam(
          oldPurchaseDetails: await _currentPurchase('bruci_plus_$upgradeFrom'),
          replacementMode: ReplacementMode.chargeProratedPrice,
        );
      }
      final Completer<PurchaseOutcome> done = Completer<PurchaseOutcome>();
      _pending = done;
      _pendingProduct = tier.productId;
      final bool started = await _iap.buyNonConsumable(
        purchaseParam: GooglePlayPurchaseParam(
          productDetails: details,
          applicationUserName: uid,
          obfuscatedProfileId: groupId,
          changeSubscriptionParam: change,
        ),
      );
      if (!started) {
        _fail('billing flow not started');
      }
      return await done.future;
    } on AppException {
      _pending = null;
      _pendingProduct = null;
      rethrow;
    } on Object catch (e) {
      _pending = null;
      _pendingProduct = null;
      throw _failure(e);
    }
  }

  /// A assinatura atual da conta na loja, a trocar num upgrade.
  Future<GooglePlayPurchaseDetails> _currentPurchase(String productId) async {
    final InAppPurchaseAndroidPlatformAddition addition = _iap
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final QueryPurchaseDetailsResponse past = await addition
        .queryPastPurchases();
    for (final GooglePlayPurchaseDetails p in past.pastPurchases) {
      if (p.productID == productId) return p;
    }
    throw const AppException(AppErrorCode.purchaseFailed);
  }

  @override
  Future<void> restore(String uid) async {
    if (!available) throw const AppException(AppErrorCode.billingUnavailable);
    try {
      _listen();
      await _iap.restorePurchases(applicationUserName: uid);
    } on Object catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<bool> openManagement() async {
    final ExternalActions? actions = _actions;
    if (actions == null) return false;
    return actions.openUrl(
      'https://play.google.com/store/account/subscriptions',
    );
  }
}
