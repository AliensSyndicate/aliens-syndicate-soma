import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'package:bruci/core/errors/app_exception.dart';
import 'package:bruci/domain/plus/plus_plans.dart';
import 'package:bruci/services/billing/billing_service.dart';
import 'package:bruci/services/billing/google_play_billing_service.dart';

/// Loja falsa: o teste decide o que o Google Play "responde" à compra.
class FakeStore implements InAppPurchase {
  final StreamController<List<PurchaseDetails>> _updates =
      StreamController<List<PurchaseDetails>>.broadcast();
  final List<PurchaseDetails> completed = <PurchaseDetails>[];
  PurchaseParam? lastParam;

  /// Resposta à próxima compra; nula = a tela da loja segue aberta.
  PurchaseStatus? onBuy = PurchaseStatus.purchased;
  Set<String> products = <String>{'bruci_plus_5', 'bruci_plus_10'};

  PurchaseDetails details(PurchaseStatus status, {String product = 'bruci_plus_10'}) {
    final PurchaseDetails d = PurchaseDetails(
      purchaseID: 'order-1',
      productID: product,
      verificationData: PurchaseVerificationData(
        localVerificationData: 'local',
        serverVerificationData: 'token-123',
        source: 'google_play',
      ),
      transactionDate: '0',
      status: status,
    )..pendingCompletePurchase = true;
    return d;
  }

  void emit(PurchaseDetails d) => _updates.add(<PurchaseDetails>[d]);

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _updates.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async =>
      ProductDetailsResponse(
        productDetails: <ProductDetails>[
          for (final String id in identifiers)
            if (products.contains(id))
              ProductDetails(
                id: id,
                title: id,
                description: '',
                price: 'R\$ 14,90',
                rawPrice: 14.9,
                currencyCode: 'BRL',
              ),
        ],
        notFoundIDs: <String>[],
      );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    lastParam = purchaseParam;
    final PurchaseStatus? status = onBuy;
    if (status != null) {
      scheduleMicrotask(() => emit(details(status, product: purchaseParam.productDetails.id)));
    }
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => completed.add(purchase);

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    scheduleMicrotask(() => emit(details(PurchaseStatus.restored)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  GooglePlayBillingService build(FakeStore store, PurchaseClaimer claimer) =>
      GooglePlayBillingService(iap: store, claimer: claimer);

  PlusTier tier(int n) => PlusPlans.tiers.firstWhere((PlusTier t) => t.maxMembers == n);

  test('available only on Android', () {
    final GooglePlayBillingService s = GooglePlayBillingService(iap: FakeStore());
    expect(s.available, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(s.available, isFalse);
  });

  test('offers show the price the store reports, only for products it knows', () async {
    final FakeStore store = FakeStore();
    final List<PlusOffer> offers = await build(store, (_) async => 'applied').offers();
    expect(offers.map((PlusOffer o) => o.tier.maxMembers), <int>[5, 10]);
    expect(offers.first.priceLabel, 'R\$ 14,90');
  });

  test('purchase carries payer and group to the store, is claimed on the server and then acknowledged', () async {
    final FakeStore store = FakeStore();
    final List<String> tokens = <String>[];
    final GooglePlayBillingService s = build(store, (String t) async {
      tokens.add(t);
      return 'applied';
    });
    final PurchaseOutcome r = await s.purchase(uid: 'u1', groupId: 'g1', tier: tier(10));
    expect(r, PurchaseOutcome.purchased);
    final GooglePlayPurchaseParam param = store.lastParam! as GooglePlayPurchaseParam;
    expect(param.applicationUserName, 'u1');
    expect(param.obfuscatedProfileId, 'g1');
    expect(tokens, <String>['token-123']);
    expect(store.completed, hasLength(1));
  });

  test('cancelling in the store is not a failure', () async {
    final FakeStore store = FakeStore()..onBuy = PurchaseStatus.canceled;
    final PurchaseOutcome r = await build(store, (_) async => 'applied')
        .purchase(uid: 'u1', groupId: 'g1', tier: tier(10));
    expect(r, PurchaseOutcome.cancelled);
    expect(store.completed, isEmpty);
  });

  test('a purchase the server rejects is not acknowledged (Google refunds it) and fails', () async {
    final FakeStore store = FakeStore();
    final GooglePlayBillingService s = build(store, (_) async => 'not-member');
    await expectLater(
      s.purchase(uid: 'u1', groupId: 'g1', tier: tier(10)),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.purchaseFailed)),
    );
    expect(store.completed, isEmpty);
  });

  test('server unavailable: fails now, nothing acknowledged, retried when the purchase is redelivered', () async {
    final FakeStore store = FakeStore();
    bool down = true;
    final GooglePlayBillingService s = build(store, (_) async {
      if (down) throw StateError('offline');
      return 'applied';
    });
    await expectLater(
      s.purchase(uid: 'u1', groupId: 'g1', tier: tier(10)),
      throwsA(isA<AppException>()),
    );
    expect(store.completed, isEmpty);
    down = false;
    await s.restore('u1');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(store.completed, hasLength(1));
  });

  test('restore claims what the store still holds and acknowledges it', () async {
    final FakeStore store = FakeStore();
    final List<String> tokens = <String>[];
    final GooglePlayBillingService s = build(store, (String t) async {
      tokens.add(t);
      return 'duplicate';
    });
    await s.restore('u1');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(tokens, <String>['token-123']);
    expect(store.completed, hasLength(1));
  });

  test('a payment still pending in the store returns control; the server confirms later', () async {
    final FakeStore store = FakeStore()..onBuy = PurchaseStatus.pending;
    final PurchaseOutcome r = await build(store, (_) async => 'applied')
        .purchase(uid: 'u1', groupId: 'g1', tier: tier(10));
    expect(r, PurchaseOutcome.purchased);
    expect(store.completed, isEmpty);
  });

  test('no products in the store (sideloaded build) means billing unavailable', () async {
    final FakeStore store = FakeStore()..products = <String>{};
    await expectLater(
      build(store, (_) async => 'applied').purchase(uid: 'u1', groupId: 'g1', tier: tier(10)),
      throwsA(isA<AppException>().having((AppException e) => e.code, 'code', AppErrorCode.billingUnavailable)),
    );
  });
}
