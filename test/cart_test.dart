import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/details.dart';
import 'package:soma/features/shopping/scanner.dart';
import 'package:soma/features/shopping/page.dart';
import 'package:soma/main.dart';

class Camera extends MobileScannerPlatform {
  bool denied = false;
  final events = StreamController<BarcodeCapture>.broadcast();
  @override
  Stream<BarcodeCapture?> get barcodesStream => events.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    if (denied) {
      throw const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      );
    }
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.unavailable,
      size: Size(400, 400),
      numberOfCameras: 1,
    );
  }

  @override
  Widget buildCameraView() => const SizedBox.expand();
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  late Store store;
  late CartStore carts;
  late Cart cart;
  setUp(() async {
    store = Store(await Hive.openBox<String>('carttest', bytes: Uint8List(0)));
    carts = CartStore();
    cart = Cart('Feira', budget: 500, items: [CartLine('Arroz', 2, 250)]);
    await carts.save(cart);
  });
  tearDown(() => Hive.close());
  testWidgets('Resumo fica vermelho somente acima do orçamento', (t) async {
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(body: Shopping(carts, store, currency: 'BRL')),
      ),
    );
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    for (final budget in [500, 499, 501, null]) {
      await carts.save(cart.renamed(cart.name, budget));
      await t.pumpAndSettle();
      final seals = t.widgetList<Seal>(find.byType(Seal));
      expect(seals, hasLength(budget == null ? 2 : 3));
      expect(seals.first.semanticLabel, startsWith('Total:'));
      expect(seals.first.label, contains('5,00'));
      expect(seals.elementAt(1).label, '1');
      expect(seals.elementAt(1).semanticLabel, '1 item');
      expect(seals.map((s) => s.glyph), [
        Symbols.cartTotal,
        Symbols.bag,
        if (budget != null) Symbols.wallet,
      ]);
      if (budget != null)
        expect(seals.last.semanticLabel, startsWith('Orçamento:'));
      expect(
        seals.map((s) => s.color),
        everyElement(budget == 499 ? InkTone.red : InkTone.muted),
      );
    }
  });
  test(
    'Persistência offline, catálogo independente e múltiplos carrinhos',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      Future<Box<String>> open() =>
          Hive.openBox<String>('carts', path: dir.path);
      final local = CartStore(await open());
      final p = CartLine(
        'Café',
        1,
        501,
        milli: 750,
        barcode: '1234',
        format: 'qrCode',
      );
      await local.save(cart.withItems([p]), product: p);
      final other = CartLine('Café', 2, 700, barcode: '1234', format: 'qrCode');
      await local.save(Cart('Loja', items: [other]), product: other);
      await local.box!.close();
      final next = CartStore(await open());
      expect(next.carts.length, 2);
      expect(next.find(cart.id)!.total, 376);
      expect(next.lookup('1234')!.price, 700);
      expect(next.find(cart.id)!.items.single.id, p.id);
      await next.remove(cart.id);
      expect(next.carts.single.total, 1400);
      expect(next.lookup('1234'), isNotNull);
      await next.box!.close();
      await expectLater(next.save(Cart('Falha')), throwsA(isA<HiveError>()));
      expect(next.carts.length, 1);
    },
  );
  test('Migra quantidade inteira e orçamento ausente do formato anterior', () {
    final old = Cart.read({
      'id': 'old',
      'name': 'Antigo',
      'created': 1,
      'budget': 0,
      'items': [
        {'name': 'Leite', 'quantity': 3, 'price': 275},
      ],
    });
    expect(old.total, 825);
    expect(old.budget, isNull);
    expect(Cart.read(old.toJson()).total, 825);
  });
  test('Milésimos e arredondamento por produto', () {
    expect(parseQuantity('0,750'), 750);
    expect(parseQuantity('1.250'), 1250);
    for (final v in ['0', '-1', '1.0001', 'a']) {
      expect(parseQuantity(v), isNull);
    }
    expect(CartLine('A', 1, 1, milli: 500).subtotal, 1);
    expect(CartLine('B', 10, 25).quantity, '10');
    expect(cart.usagePercent, 100);
    expect(() => Cart('A', budget: -1), throwsArgumentError);
    expect(() => CartLine('A', 1, -1), throwsArgumentError);
  });
  Widget details() => CartDetails(carts, store, cart.id, 'BRL');
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Finder input(String s) => find.byKey(ValueKey(s));
  testWidgets('Menu aparece na lista e libera espaço no carrinho aberto', (
    t,
  ) async {
    await t.pumpWidget(Soma(store, carts: carts));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip(S.tabs[3]));
    final menu = find.byType(TabBarMenu);
    final bottom = t.getBottomLeft(menu).dy;
    await tap(t, find.text(cart.name));
    expect(menu, findsNothing);
    final card = t.getRect(find.byType(FrostedBar));
    expect(card.bottom, bottom);
    expect(card.left, Gap.l);
    expect(
      card.right,
      t.view.physicalSize.width / t.view.devicePixelRatio - Gap.l,
    );
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(menu, findsOneWidget);
  });

  testWidgets('Criar dois carrinhos, alternar e manter listas independentes', (
    t,
  ) async {
    final local = CartStore();
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(body: Shopping(local, store, currency: 'BRL')),
      ),
    );
    await t.pumpAndSettle();
    for (final name in ['Mercado', 'Farmácia']) {
      await tap(t, find.text(S.create.toUpperCase()));
      await t.enterText(input(S.cartName), name);
      await tap(t, find.text(S.save));
      expect(find.text(S.emptyState), findsOneWidget);
      expect(find.text(S.initialBudget), findsNothing);
      if (name == 'Mercado') {
        await t.enterText(input(S.itemName), 'Leite');
        await t.enterText(input(S.unitPrice), '5,00');
        await tap(t, find.byTooltip(S.addItem));
        expect(find.text('Leite'), findsOneWidget);
      }
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
    }
    expect(local.carts.length, 2);
    await tap(t, find.text('Mercado'));
    expect(find.text('Leite'), findsOneWidget);
    expect(local.carts.last.total, 0);
  });
  testWidgets('Editar carrinho, retirar orçamento e excluir com confirmação', (
    t,
  ) async {
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(body: Shopping(carts, store, currency: 'BRL')),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byTooltip(S.editCart), findsNothing);
    expect(find.byTooltip(S.deleteCart), findsNothing);
    await tap(t, find.text(cart.name));
    await tap(t, find.byTooltip(S.editCart));
    expect(find.byType(EditableText), findsNWidgets(2));
    await t.enterText(input(S.cartName), 'Mercado');
    await t.enterText(input(S.initialBudget), '');
    await tap(t, find.text(S.save));
    expect(carts.carts.single.budget, isNull);
    expect(carts.carts.single.total, 500);
    expect(find.text('Mercado'), findsOneWidget);
    await tap(t, find.byTooltip(S.deleteCart));
    await tap(t, find.text(S.cancel));
    expect(carts.carts, hasLength(1));
    await tap(t, find.byTooltip(S.deleteCart));
    await tap(t, find.text(S.confirm));
    expect(find.text(S.emptyState), findsOneWidget);
  });
  testWidgets('Produto por quilo mostra kg e por unidade mostra un', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.un));
    await t.enterText(input(S.itemName), 'Picanha');
    await t.enterText(input(S.quantity), '1,25');
    await t.enterText(input(S.pricePerKg), '40,00');
    await tap(t, find.byTooltip(S.addItem));
    final line = carts.carts.single.items.last;
    expect(line.subtotal, 5000);
    expect(CartLine.read(line.toJson()).weight, isTrue);
    expect(find.text('1,25 ${S.kg}'), findsOneWidget);
    expect(find.text('2 ${S.un}'), findsOneWidget);
  });
  testWidgets('Editar e excluir produto, cores do saldo', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    Color? color(String label) =>
        t.widget<Text>(find.textContaining(label)).style?.color;
    expect(color(S.remainingBudget), InkTone.yellow);
    await tap(t, find.text('Arroz'));
    expect(find.text(S.removeProduct), findsOneWidget);
    await tap(t, find.text(S.confirm));
    expect(carts.carts.single.total, 0);
    expect(color(S.remainingBudget), InkTone.green);
  });
  testWidgets('Cancelar, confirmar despesa única e evitar duplicação', (
    t,
  ) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.sendCart));
    final editor = t.widget<Editor>(find.byType(Editor));
    expect(editor.initial.income, false);
    expect(editor.frequency, Frequency.once);
    expect(editor.initial.due, day(DateTime.now()));
    expect(editor.initial.description, cart.name);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
    expect(find.text('Arroz'), findsOneWidget);
    await tap(t, find.text(S.sendCart));
    await tap(t, find.text(S.save));
    expect(store.book.series.single.id, cart.id);
    expect(store.book.series.single.base.amount, 500);
    expect(find.text(S.sendCart), findsNothing);
    expect(
      () => store.book.create(editor.initial, sourceId: cart.id),
      throwsStateError,
    );
    expect(carts.carts.single.items, hasLength(1));
  });
  for (final mode in Brightness.values) {
    testWidgets('Barra fixa com teclado em tela estreita $mode', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: mode == Brightness.dark ? appTheme() : ThemeData.light(),
          home: details(),
        ),
      );
      await t.pumpAndSettle();
      final add = find.byTooltip(S.addItem);
      expect(t.getBottomRight(add).dy, lessThanOrEqualTo(340));
      final pos = t.getCenter(add);
      await t.drag(find.byType(ListView), const Offset(0, -300));
      await t.pumpAndSettle();
      expect(t.getCenter(add), pos);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'Câmera negada, cancelar, cadastrar e reconhecer sem adicionar automaticamente',
    (t) async {
      final platform = MobileScannerPlatform.instance;
      final camera = Camera()..denied = true;
      MobileScannerPlatform.instance = camera;
      addTearDown(() async {
        MobileScannerPlatform.instance = platform;
        await camera.events.close();
      });
      await t.pumpWidget(SomaApp(home: details()));
      await t.pumpAndSettle();
      await tap(t, find.byTooltip(S.scan));
      expect(find.text(S.cameraDenied), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      camera.denied = false;
      await tap(t, find.byTooltip(S.scan));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      Future<void> scan() async {
        await tap(t, find.byTooltip(S.scan));
        camera.events.add(
          const BarcodeCapture(
            barcodes: [
              Barcode(rawValue: 'ABC123', format: BarcodeFormat.qrCode),
            ],
          ),
        );
        await t.pumpAndSettle();
      }

      await scan();
      expect(carts.lookup('ABC123'), isNull);
      await t.enterText(input(S.itemName), 'Farinha');
      await t.enterText(input(S.unitPrice), '4,99');
      await tap(t, find.byTooltip(S.addItem));
      expect(carts.lookup('ABC123')!.price, 499);
      await scan();
      expect(find.text('Farinha'), findsNWidgets(2));
      expect(find.text('4,99'), findsOneWidget);
      expect(carts.carts.single.items.length, 2);
    },
  );
  test('Rejeita URLs, Pix e boletos', () {
    for (final v in [
      'https://example.com',
      '000201123456',
      '1' * 44,
      'rm -rf',
    ]) {
      expect(
        ProductReader.decode(
          Barcode(rawValue: v, format: BarcodeFormat.qrCode),
        ),
        isNull,
      );
    }
  });
}
