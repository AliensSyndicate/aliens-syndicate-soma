import 'dart:io';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart' as codes;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:soma/features/shopping/scanner.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/features/shopping/details.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Leitura nativa offline de EAN-13 e QR', (t) async {
    final dir = await Directory.systemTemp.createTemp();
    final reader = MobileScannerController(formats: ProductReader.formats);
    try {
      for (final (sym, data) in [
        (codes.Barcode.ean13(), '4006381333931'),
        (codes.Barcode.qrCode(), 'SKU-123'),
      ]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..drawColor(Colors.white, BlendMode.src);
        for (final bar
            in sym
                .make(data, width: 600, height: 600, drawText: false)
                .whereType<codes.BarcodeBar>()) {
          if (bar.black) {
            canvas.drawRect(
              Rect.fromLTWH(60 + bar.left, 60 + bar.top, bar.width, bar.height),
              Paint()..isAntiAlias = false,
            );
          }
        }
        final image = await recorder.endRecording().toImage(720, 720);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = await File('${dir.path}/$data.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        final read = await reader.analyzeImage(
          file.path,
          formats: ProductReader.formats,
        );
        expect(ProductReader.decode(read!.barcodes.first)?.value, data);
      }
    } finally {
      await reader.dispose();
      await dir.delete(recursive: true);
    }
  });
  testWidgets('Inclusão com teclado e envio confirmado no dispositivo', (
    t,
  ) async {
    final dir = await Directory.systemTemp.createTemp();
    final box = await Hive.openBox<String>('device_cart', path: dir.path);
    final store = Store(
      await Hive.openBox<String>('device_ledger', path: dir.path),
    );
    final carts = CartStore(box);
    final cart = Cart('Mercado', budget: 1000);
    await carts.save(cart);
    await t.pumpWidget(
      SomaApp(home: CartDetails(carts, store, cart.id, 'BRL')),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey(S.itemName)));
    await t.pumpAndSettle();
    for (final k in 'Arroz'.split('')) {
      await t.tap(
        find.descendant(of: find.byType(LetterKeypad), matching: find.text(k)),
      );
      await t.pumpAndSettle();
    }
    Future<void> keys(String field, String value) async {
      await t.tap(find.byKey(ValueKey(field)));
      await t.pumpAndSettle();
      for (final k in value.split('')) {
        await t.tap(
          find.descendant(
            of: find.byType(NumericKeypad),
            matching: find.text(k),
          ),
        );
        await t.pumpAndSettle();
      }
    }

    await keys(S.quantity, '0,750');
    await keys(S.unitPrice, '20,00');
    await t.tap(find.byTooltip(S.addItem));
    await t.pumpAndSettle();
    expect(carts.carts.single.total, 1500);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.sendCart));
    await t.pumpAndSettle();
    expect(store.book.series, isEmpty);
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    expect(store.book.series.single.base.amount, 1500);
    await t.pumpWidget(const SizedBox());
    await box.close();
    final reopened = await Hive.openBox<String>('device_cart', path: dir.path);
    expect(CartStore(reopened).carts.single.total, 1500);
    await reopened.close();
    await store.box.close();
    await dir.delete(recursive: true);
  });
}
