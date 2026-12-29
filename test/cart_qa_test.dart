import 'dart:math';
import 'dart:typed_data';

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
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/details.dart';
import 'package:soma/features/shopping/label/measurement.dart';
import 'package:soma/features/shopping/label/scanned_product.dart';
import 'package:soma/features/shopping/receipt/receipt_model.dart';
import 'package:soma/features/shopping/scan_camera.dart';
import 'package:soma/features/shopping/scanner.dart';
import 'package:soma/main.dart';

/// Câmera de teste: o código ou a etiqueta são entregues pelo teste.
class FakeCamera implements ScanCamera {
  bool denied = false, failLabel = false;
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
  Future<ScannedProduct> readLabel(Size window) async {
    if (failLabel) throw StateError('falha de teste');
    return label;
  }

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
  late FakeCamera camera;
  setUp(() async {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(400, 850);
    addTearDown(view.reset);
    store = Store(await Hive.openBox<String>('qa', bytes: Uint8List(0)));
    carts = CartStore();
    cart = Cart('Feira', budget: 500, items: [CartLine('Arroz', 2, 250)]);
    await carts.save(cart);
    camera = FakeCamera();
    ScanCamera.create = () => camera;
  });
  tearDown(() async {
    ScanCamera.create = DeviceScanCamera.new;
    await Hive.close();
  });

  Widget details() => CartDetails(carts, store, cart.id, 'BRL');
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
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

  Future<void> openCart(WidgetTester t, Widget home) async {
    await t.pumpWidget(SomaApp(home: home));
    await t.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester t) async {
    await t.tapAt(
      t.getTopLeft(find.byKey(const ValueKey('cart-sheet-overlay'))) +
          const Offset(20, 20),
    );
    await t.pumpAndSettle();
  }

  testWidgets('Item manual sem nome recebe numeração automática', (t) async {
    await openCart(t, details());
    await keys(t, S.unitPrice, '3,50');
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.find(cart.id)!.items.last.name, S.itemNumber(2));
    expect(carts.find(cart.id)!.items.last.price, 350);
  });

  testWidgets('Preço zero não adiciona o item e mostra o erro', (t) async {
    await openCart(t, details());
    await letters(t, 'Sal');
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.find(cart.id)!.items, hasLength(1));
    expect(find.text(S.invalidMoney), findsOneWidget);
  });

  testWidgets('Quantidade zero não adiciona o item', (t) async {
    await openCart(t, details());
    await letters(t, 'Sal');
    await keys(t, S.quantity, '0');
    await keys(t, S.unitPrice, '2,00');
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.find(cart.id)!.items, hasLength(1));
  });

  testWidgets('Teclado aberto não estoura a tela do carrinho', (t) async {
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await openCart(t, details());
    expect(find.byType(CartDetails), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Inserir item tem X e título à esquerda, e o X fecha', (t) async {
    await openCart(t, details());
    final header = find.byType(SheetHeader);
    final close = find.descendant(
      of: header,
      matching: find.byTooltip(S.close),
    );
    final title = find.text(S.insertItem);
    expect(t.getCenter(close).dx, lessThan(t.getTopLeft(title).dx));
    expect(t.getTopLeft(title).dx - t.getTopRight(close).dx, lessThan(Gap.l));
    await tap(t, close);
    expect(header, findsNothing);
    expect(input(S.itemName), findsNothing);
    expect(t.widget<FilterTabs>(find.byType(FilterTabs)).underline, isFalse);
    await tap(t, find.text(S.cartManual));
    expect(header, findsOneWidget);
  });

  testWidgets('Painel abre e fecha com efeito elástico', (t) async {
    await openCart(t, details());
    final panel = find.byType(ProductBar);
    final open = t.getSize(panel).height;
    Future<List<double>> heights() async {
      final seen = <double>[];
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 16));
        seen.add(t.getSize(panel).height);
      }
      await t.pumpAndSettle();
      return seen;
    }

    await t.tap(find.byTooltip(S.close).last);
    await t.pump();
    final closing = await heights();
    final closed = t.getSize(panel).height;
    expect(closed, lessThan(open / 2));
    expect(closing.reduce(max), greaterThan(open));

    await t.tap(find.text(S.cartManual));
    await t.pump();
    final opening = await heights();
    expect(t.getSize(panel).height, closeTo(open, 0.5));
    expect(opening.reduce(max), greaterThan(open));
  });

  testWidgets('Adicionar e remover item pelos botões de quantidade', (t) async {
    await openCart(t, details());
    await closeSheet(t);
    final line = carts.find(cart.id)!.items.single;
    await tap(t, find.byTooltip(S.increaseItem));
    expect(carts.find(cart.id)!.items.single.units, 3000);
    expect(carts.find(cart.id)!.total, 750);
    await tap(t, find.byTooltip(S.reduceItem));
    expect(carts.find(cart.id)!.items.single.id, line.id);
    expect(carts.find(cart.id)!.items.single.units, 2000);
  });

  testWidgets('Etiqueta sem nenhum dado mostra aviso e não preenche nada', (
    t,
  ) async {
    camera.label = const ScannedProduct();
    await openCart(t, details());
    await tap(t, find.text(S.cartLabel));
    await tap(t, find.text(S.capture));
    expect(find.text(S.labelUnread), findsOneWidget);
    expect(find.byType(LetterKeypad), findsNothing);
  });

  testWidgets('Falha na leitura da etiqueta mostra erro e a câmera continua', (
    t,
  ) async {
    camera.failLabel = true;
    await openCart(t, details());
    await tap(t, find.text(S.cartLabel));
    await tap(t, find.text(S.capture));
    expect(find.text(S.labelFailed), findsOneWidget);
    expect(find.byType(CartScanner), findsOneWidget);
  });

  testWidgets('Etiqueta sem preço preenche nome e deixa o preço vazio', (
    t,
  ) async {
    camera.label = const ScannedProduct(
      name: 'Café Torrado',
      measurement: Measurement(250000, MeasureUnit.g),
    );
    await openCart(t, details());
    await tap(t, find.text(S.cartLabel));
    await tap(t, find.text(S.capture));
    expect(find.text('Café Torrado'), findsWidgets);
    expect(find.text(S.labelNoPrice), findsOneWidget);
    await tap(t, find.byTooltip(S.addItem));
    expect(carts.find(cart.id)!.items, hasLength(1));
  });

  testWidgets('Código de produto desconhecido mostra o cadastro manual', (
    t,
  ) async {
    await openCart(t, details());
    await tap(t, find.text(S.cartScan));
    camera.detect!([
      Barcode(rawValue: '7891000100103', format: BarcodeFormat.ean13),
    ]);
    await t.pumpAndSettle();
    expect(find.text(S.unknownCode), findsOneWidget);
    expect(find.byType(LetterKeypad), findsOneWidget);
  });

  testWidgets('Duas leituras do mesmo código somam no mesmo item', (t) async {
    final farinha = CartLine(
      'Farinha',
      1,
      499,
      barcode: 'ABC',
      format: 'qrCode',
    );
    await carts.save(cart.withItems([farinha]), product: farinha);
    await openCart(t, details());
    await tap(t, find.text(S.cartScan));
    camera.detect!([Barcode(rawValue: 'ABC', format: BarcodeFormat.qrCode)]);
    await t.pumpAndSettle();
    expect(carts.find(cart.id)!.items.last.units, 2000);
    await t.pump(Motion.rescan);
    camera.detect!([Barcode(rawValue: 'ABC', format: BarcodeFormat.qrCode)]);
    await t.pumpAndSettle();
    expect(carts.find(cart.id)!.items.last.units, 3000);
  });

  testWidgets('Excluir carrinho enviado mantém o lançamento', (t) async {
    await t.runAsync(
      () => store.write(
        (book) => book.create(
          Bill('Feira', 250, day(DateTime.now())),
          sourceId: cart.id,
        ),
      ),
    );
    await openCart(t, details());
    await closeSheet(t);
    await tap(t, find.byTooltip(S.deleteCart));
    await tap(t, find.text(S.confirm));
    expect(carts.find(cart.id), isNull);
    expect(store.book.series.where((s) => s.id == cart.id), hasLength(1));
  });

  testWidgets('Carrinho sem itens não pode ser enviado', (t) async {
    await carts.save(cart.withItems([]));
    await openCart(t, details());
    final send = t.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(S.sendCart),
        matching: find.byType(IconButton),
      ),
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('Gasto acima do orçamento mostra Excedente no card de saldo', (
    t,
  ) async {
    await carts.save(
      cart.renamed(cart.name, 100).withItems([CartLine('Carne', 2, 1000)]),
    );
    await openCart(t, details());
    expect(find.text(S.excess), findsOneWidget);
    final card = t.widget<ReceiptLine>(
      find.byWidgetPredicate((w) => w is ReceiptLine && w.title == S.excess),
    );
    expect(card.color, isNotNull);
  });

  testWidgets('Quantidade acima do limite não é aceita no teclado', (t) async {
    await openCart(t, details());
    await letters(t, 'Ouro');
    await keys(t, S.quantity, '999999');
    await keys(t, S.unitPrice, '1,00');
    final field = t.widget<KeypadField>(find.byKey(const ValueKey(S.quantity)));
    expect(field.value, '99999');
  });
}
