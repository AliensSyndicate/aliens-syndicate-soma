import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/details.dart';
import 'package:soma/features/shopping/label/measurement.dart';
import 'package:soma/features/shopping/label/scanned_product.dart';
import 'package:soma/features/shopping/receipt/receipt_model.dart';
import 'package:soma/features/shopping/receipt/receipt_qr_service.dart';
import 'package:soma/features/shopping/row.dart';
import 'package:soma/features/shopping/scan_camera.dart';
import 'package:soma/features/shopping/scanner.dart';
import 'package:soma/features/shopping/page.dart';
import 'package:soma/main.dart';

class Camera implements ScanCamera {
  bool denied = false;
  ScannedProduct label = const ScannedProduct();
  ValueChanged<List<Barcode>>? detect;
  ReceiptScan receipt = const ReceiptScan('vazia', []);

  @override
  Future<void> start(ValueChanged<List<Barcode>> onCodes) async {
    if (denied) throw CameraException('CameraAccessDenied', null);
    detect = onCodes;
  }

  @override
  Future<void> stop() async {}
  @override
  Widget preview() => const SizedBox.expand();
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<ScannedProduct> readLabel(Size window) async => label;
  @override
  Future<ScannedProduct?> pickLabel() async => label;
  @override
  Future<ReceiptScan> readReceipt() async => receipt;
  @override
  Future<ReceiptScan?> pickReceipt() async => receipt;
  @override
  Future<void> dispose() async {}
}

void main() {
  late Store store;
  late CartStore carts;
  late Cart cart;
  setUp(() async {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(400, 850);
    addTearDown(view.reset);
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

  Future<void> closeSheet(WidgetTester t) async {
    await t.tapAt(
      t.getTopLeft(find.byKey(const ValueKey('cart-sheet-overlay'))) +
          const Offset(20, 20),
    );
    await t.pumpAndSettle();
  }

  Finder input(String s) => find.byKey(ValueKey(s));
  Future<void> letters(WidgetTester t, String value) async {
    await tap(t, input(S.itemName));
    for (final k in value.split('')) {
      await tap(
        t,
        find.descendant(
          of: find.byType(LetterKeypad),
          matching: find.text(k == ' ' ? S.space : k),
        ),
      );
    }
  }

  Finder key(String k) => find.descendant(
    of: find.byType(NumericKeypad),
    matching: k == NumericKeypad.erase
        ? find.byTooltip(S.eraseDigit)
        : find.text(k),
  );
  Future<void> keys(WidgetTester t, String field, String value) async {
    await tap(t, input(field));
    for (final k in value.split('')) {
      await tap(t, key(k));
    }
  }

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
      await tap(t, find.text(S.create));
      await t.enterText(input(S.cartName), name);
      await tap(t, find.text(S.save));
      expect(find.byType(CartEmptyLine), findsOneWidget);
      expect(find.text(S.initialBudget), findsNothing);
      if (name == 'Mercado') {
        await letters(t, 'Leite');
        await keys(t, S.unitPrice, '5,00');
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
    await closeSheet(t);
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
    await letters(t, 'Picanha');
    await keys(t, S.quantity, '1,25');
    await keys(t, S.pricePerKg, '40');
    await tap(t, find.byTooltip(S.addItem));
    final line = carts.carts.single.items.last;
    expect(line.subtotal, 5000);
    expect(CartLine.read(line.toJson()).weight, isTrue);
    expect(find.text('1,25 ${S.kg}'), findsOneWidget);
    expect(find.text('2 ${S.un}'), findsOneWidget);
  });
  testWidgets('Zerar a quantidade remove o item depois da espera', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    Color? color(String title) => t
        .widget<ReceiptLine>(
          find.byWidgetPredicate((w) => w is ReceiptLine && w.title == title),
        )
        .color;
    expect(color(S.balanceShort), InkTone.yellow);
    await closeSheet(t);
    await tap(t, find.byTooltip(S.reduceItem));
    expect(carts.carts.single.total, 250);
    await tap(t, find.byTooltip(S.reduceItem));
    expect(find.text('0 ${S.un}'), findsOneWidget);
    expect(color(S.balanceShort), InkTone.green);
    await t.pump(const Duration(seconds: 1));
    await tap(t, find.byTooltip(S.increaseItem));
    await t.pump(Motion.cartRemoval);
    expect(find.text('1 ${S.un}'), findsOneWidget);
    await tap(t, find.byTooltip(S.reduceItem));
    await t.pump(Motion.cartRemoval);
    await t.pumpAndSettle();
    expect(carts.carts.single.items, isEmpty);
    expect(find.text('Arroz'), findsNothing);
  });
  testWidgets('Sair da tela grava a remoção pendente', (t) async {
    await carts.save(cart.withItems([CartLine('Sal', 1, 100)]));
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await closeSheet(t);
    await tap(t, find.byTooltip(S.reduceItem));
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    expect(carts.carts.single.items, isEmpty);
  });
  testWidgets('Teclado próprio, apagar e separador da moeda', (t) async {
    await t.pumpWidget(
      SomaApp(home: CartDetails(carts, store, cart.id, 'USD')),
    );
    await t.pumpAndSettle();
    await keys(t, S.unitPrice, '12.555');
    expect(find.text('12.55'), findsOneWidget);
    await tap(t, key(NumericKeypad.erase));
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.carts.single.items.last.price, 1250);
    expect(carts.carts.single.items.last.name, S.itemNumber(2));
  });
  testWidgets('Tocar na aba ativa fecha o painel', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    expect(find.byType(NumericKeypad), findsOneWidget);
    await tap(t, find.text(S.cartManual));
    expect(find.byType(NumericKeypad), findsNothing);
    expect(find.byType(CartScanner), findsNothing);
    await tap(t, find.text(S.cartManual));
    expect(find.byType(NumericKeypad), findsOneWidget);
  });
  testWidgets('Enviar o carrinho lança direto, sem formulário nem duplicar', (
    t,
  ) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await closeSheet(t);
    await tap(t, find.byTooltip(S.sendCart));
    expect(find.byType(Editor), findsNothing);
    final series = store.book.series.single;
    expect(series.id, cart.id);
    expect(series.base.name, cart.name);
    expect(series.base.amount, 500);
    expect(series.base.income, false);
    expect(series.base.due, day(DateTime.now()));
    expect(find.text(S.sentCart), findsOneWidget);
    expect(find.byTooltip(S.sendCart), findsNothing);
    expect(
      () => store.book.create(series.base, sourceId: cart.id),
      throwsStateError,
    );
    expect(carts.carts.single.items, hasLength(1));
  });
  for (final mode in Brightness.values) {
    testWidgets('Teclados em tela estreita $mode', (t) async {
      t.view.physicalSize = const Size(320, 640);
      await t.pumpWidget(
        MaterialApp(
          theme: mode == Brightness.dark ? appTheme() : ThemeData.light(),
          home: details(),
        ),
      );
      await t.pumpAndSettle();
      await letters(t, 'Sal');
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('Alterar o carrinho enviado atualiza o lançamento', (t) async {
    await t.runAsync(
      () => store.write(
        (book) => book.create(
          Bill('Feira', 500, day(DateTime.now())),
          sourceId: cart.id,
        ),
      ),
    );
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await closeSheet(t);
    expect(find.byTooltip(S.sentCart), findsOneWidget);
    await t.tap(find.byTooltip(S.increaseItem));
    await t.pump();
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.pump(Motion.syncing);
    await t.pumpAndSettle();
    expect(store.book.series.single.base.amount, 750);
    expect(find.byTooltip(S.sentCart), findsOneWidget);
  });
  test('Parcelas e pagamentos ao atualizar o total do carrinho', () {
    final book = Ledger()
      ..create(
        Bill('Feira', 900, DateTime(2026, 1, 10)),
        sourceId: 'c',
        frequency: Frequency.installment,
        parts: 3,
      );
    book.retotal('c', 1200, 'Feira', 'Mercado');
    final parts = [for (var i = 0; i < 3; i++) book.series.single.at(i)!.bill];
    expect([for (final p in parts) p.amount], [400, 400, 400]);
    expect(parts.first.name, 'Mercado · 1/3');
    book.settle('c/0', DateTime(2026, 1, 10));
    expect(
      () => book.retotal('c', 900, 'Mercado', 'Mercado'),
      throwsStateError,
    );
  });
  testWidgets('Overlay padrão aparece com sheet aberto e fecha ao tocar', (
    t,
  ) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    final overlay = find.byKey(const ValueKey('cart-sheet-overlay'));
    final opacity = t.widget<AnimatedOpacity>(
      find.descendant(of: overlay, matching: find.byType(AnimatedOpacity)),
    );
    final box = t.widget<ColoredBox>(
      find.descendant(of: overlay, matching: find.byType(ColoredBox)),
    );
    expect(opacity.opacity, 1);
    expect(box.color, InkTone.scrim);
    await closeSheet(t);
    expect(find.byType(NumericKeypad), findsNothing);
    final closedOpacity = t.widget<AnimatedOpacity>(
      find.descendant(of: overlay, matching: find.byType(AnimatedOpacity)),
    );
    expect(closedOpacity.opacity, 0);
  });
  testWidgets('Arrastar o painel para baixo fecha', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await t.drag(find.byType(NumericKeypad), const Offset(0, 40));
    await t.pumpAndSettle();
    expect(find.byType(NumericKeypad), findsOneWidget);
    await t.drag(find.byType(NumericKeypad), const Offset(0, 200));
    await t.pumpAndSettle();
    expect(find.byType(NumericKeypad), findsNothing);
  });
  testWidgets('Nome usa o teclado de letras do app', (t) async {
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await letters(t, 'Pao de mel');
    expect(t.testTextInput.isVisible, isFalse);
    expect(find.byType(NumericKeypad), findsNothing);
    await tap(t, find.byTooltip(S.eraseLetter));
    expect(find.text('Pao de me'), findsOneWidget);
    await tap(t, find.byTooltip(S.done));
    expect(find.byType(LetterKeypad), findsNothing);
    expect(find.byType(NumericKeypad), findsOneWidget);
    await tap(t, input(S.itemName));
    await t.longPress(find.text('a'));
    await t.pumpAndSettle();
    await t.tap(find.text('ã'));
    await t.pumpAndSettle();
    expect(find.text('Pao de meã'), findsOneWidget);
  });
  testWidgets('Etiqueta preenche, alerta, aceita correção e adiciona', (
    t,
  ) async {
    CartLine? added;
    final camera = Camera()
      ..label = const ScannedProduct(
        name: 'LEITE COCO MAIS COCO',
        currency: 'BRL',
        measurement: Measurement(500000, MeasureUnit.ml),
        price: 9999,
        options: [
          PriceOption(9999, PriceKind.sale),
          PriceOption(1100, PriceKind.member),
        ],
        informed: InformedUnitPrice(2200, 1000000, Dimension.volume),
      );
    ScanCamera.create = () => camera;
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(
          body: ProductBar(carts, 'BRL', (line) async {
            added = line;
            return true;
          }, itemCount: 1),
        ),
      ),
    );
    await tap(t, find.text(S.cartLabel));
    await tap(t, find.text(S.capture));
    expect(find.textContaining('199,98'), findsWidgets);
    expect(find.textContaining('A etiqueta diz'), findsOneWidget);
    await t.tap(find.textContaining('Clube'));
    await t.pumpAndSettle();
    expect(find.textContaining('A etiqueta diz'), findsNothing);
    await t.tap(find.byTooltip(S.addItem));
    await t.pumpAndSettle();
    expect(added!.name, 'LEITE COCO MAIS COCO 500 ml');
    expect(added!.price, 1100);
    expect(added!.units, 1000);
    expect(find.text(S.checkLabel), findsNothing);
    expect(find.byType(CartScanner), findsOneWidget);
  });
  testWidgets('Novo carrinho a partir da foto da nota', (t) async {
    final camera = Camera()
      ..receipt = ReceiptScan('foto', const [
        LabelLine('ARROZ 5KG 24,90', 0, 0, 200, 20),
      ]);
    ScanCamera.create = () => camera;
    await t.pumpWidget(
      SomaApp(
        home: Scaffold(body: Shopping(carts, store, currency: 'BRL')),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text(S.create));
    await tap(t, find.text(S.addReceipt));
    await tap(t, find.byTooltip(S.fromGallery));
    expect(find.text(S.receiptReview), findsOneWidget);
    expect(find.text(S.insertItem), findsNothing);
    await t.scrollUntilVisible(
      find.text('Arroz 5kg'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Arroz 5kg'), findsOneWidget);
    expect(carts.carts.where((c) => c.name == S.cartReceiptName), hasLength(1));
  });
  testWidgets('Nota preenche a lista e só grava após confirmar', (t) async {
    await carts.save(cart.withItems([]));
    final camera = Camera();
    const qrUrl =
        'https://www.nfce.fazenda.sp.gov.br/qrcode?p=35260312345678000190650010000001231000001234|2|1|1|abc';
    final oldFetch = ReceiptQrService.fetch;
    addTearDown(() => ReceiptQrService.fetch = oldFetch);
    ReceiptQrService.fetch = (_) async => ReceiptScan(
      ReceiptQrService.fingerprint(qrUrl),
      const [],
      parsed: ReceiptModel(
        store: 'Mercado Central',
        date: DateTime(2026, 3, 15),
        total: 5000,
        items: const [
          ReceiptItemModel(
            key: 0,
            name: 'Arroz 5kg',
            units: 2000,
            unit: 'UN',
            unitPrice: 2490,
            total: 4980,
          ),
        ],
      ),
    );
    ScanCamera.create = () => camera;
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.cartScan));
    expect(find.text(S.cartReceipt), findsNothing);
    expect(find.text(S.scanGuide), findsOneWidget);
    expect(find.text(S.takePhoto), findsNothing);
    camera.detect!([
      const Barcode(rawValue: qrUrl, format: BarcodeFormat.qrCode),
    ]);
    await t.pumpAndSettle();
    Future<void> reveal(Finder f) async {
      await t.scrollUntilVisible(
        f,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
    }

    await reveal(find.text('Arroz 5kg'));
    await reveal(find.text(S.receiptDiverges));
    expect(carts.find(cart.id)!.items, isEmpty);
    await reveal(find.text(S.confirmPurchase));
    await tap(t, find.text(S.confirmPurchase));
    final saved = carts.find(cart.id)!;
    expect(saved.name, 'Mercado Central');
    expect(saved.purchased, DateTime(2026, 3, 15));
    expect(saved.total, 4980);
    expect(find.text(S.confirmPurchase), findsNothing);
  });
  testWidgets('Nota: editar, excluir e descartar não gravam nada', (t) async {
    final camera = Camera();
    const qrUrl =
        'https://www.nfce.fazenda.sp.gov.br/qrcode?p=35260312345678000190650010000004561000004567|2|1|1|xyz';
    final oldFetch = ReceiptQrService.fetch;
    addTearDown(() => ReceiptQrService.fetch = oldFetch);
    ReceiptQrService.fetch = (_) async => const ReceiptScan(
      'outra',
      [],
      parsed: ReceiptModel(
        items: [
          ReceiptItemModel(key: 0, name: 'Cafe', total: 900),
          ReceiptItemModel(key: 1, name: 'Leite', total: 500),
        ],
      ),
    );
    ScanCamera.create = () => camera;
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.cartScan));
    camera.detect!([
      const Barcode(rawValue: qrUrl, format: BarcodeFormat.qrCode),
    ]);
    await t.pumpAndSettle();
    Future<void> reveal(Finder f) async {
      await t.scrollUntilVisible(
        f,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
    }

    await reveal(find.text('Cafe'));
    await tap(t, find.text('Cafe'));
    await t.enterText(find.byKey(const ValueKey(S.itemName)), 'Café moído');
    await t.pumpAndSettle();
    await tap(t, find.text(S.save));
    await reveal(find.text('Café moído'));
    await reveal(find.text('Leite'));
    await tap(t, find.text('Leite'));
    await tap(t, find.text(S.removeItem));
    expect(find.text('Leite'), findsNothing);
    await reveal(find.text(S.discardReceipt));
    await tap(t, find.text(S.discardReceipt));
    expect(find.text('Café moído'), findsNothing);
    expect(carts.find(cart.id)!.items.single.name, 'Arroz');
  });
  testWidgets('A câmera desliga já no começo da troca de aba', (t) async {
    final camera = Camera();
    ScanCamera.create = () => camera;
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.cartScan));
    await t.tap(find.text(S.cartManual));
    await t.pump();
    await t.pump(Motion.quick);
    expect(find.byType(CartScanner), findsNothing);
    expect(find.byType(NumericKeypad), findsOneWidget);
    await t.pumpAndSettle();
  });
  testWidgets('Câmera: cadastrar o código novo e depois adicionar direto', (
    t,
  ) async {
    final camera = Camera()..denied = true;
    ScanCamera.create = () => camera;
    await t.pumpWidget(SomaApp(home: details()));
    await t.pumpAndSettle();
    await tap(t, find.text(S.cartScan));
    expect(find.text(S.cameraDenied), findsOneWidget);
    await tap(t, find.text(S.cartScan));
    camera.denied = false;
    await tap(t, find.text(S.cartScan));
    Future<void> scan([String value = 'ABC123']) async {
      camera.detect!([Barcode(rawValue: value, format: BarcodeFormat.qrCode)]);
      await t.pumpAndSettle();
    }

    await scan();
    expect(carts.lookup('ABC123'), isNull);
    expect(find.byType(LetterKeypad), findsOneWidget);
    await letters(t, 'Farinha');
    await keys(t, S.unitPrice, '4,99');
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.lookup('ABC123')!.price, 499);
    expect(find.byType(CartScanner), findsOneWidget);
    // O código que continua à vista não entra duas vezes.
    await scan();
    expect(carts.carts.single.items.last.units, 1000);
    await t.pump(Motion.rescan);
    await scan();
    expect(carts.carts.single.items.length, 2);
    expect(carts.carts.single.items.last.units, 2000);
    expect(find.text(S.addedItem('Farinha')), findsOneWidget);
    expect(find.byType(CartScanner), findsOneWidget);
    await t.pump(Motion.rescan);
    await scan('https://example.com');
    expect(find.byType(NumericKeypad), findsNothing);
    expect(find.byType(CartScanner), findsNothing);
    expect(find.text(S.invalidCode), findsOneWidget);
    expect(carts.carts.single.items.length, 2);
  });
  test('QR no padrão GS1 vira o código do produto', () {
    final code = ProductReader.decode(
      const Barcode(
        rawValue: 'https://id.gs1.org/01/07891000100103/10/AB',
        format: BarcodeFormat.qrCode,
        type: BarcodeType.url,
      ),
    );
    expect(code?.value, '7891000100103');
  });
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
