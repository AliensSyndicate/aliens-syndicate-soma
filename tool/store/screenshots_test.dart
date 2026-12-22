// Gera as capturas da loja: flutter test --update-goldens tool/store/screenshots_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/shopping/cart.dart';
import 'package:soma/main.dart';

Future<void> _font(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    final sdk = Platform.environment['FLUTTER_ROOT']!;
    await _font('Nunito', 'assets/fonts/Nunito-VariableFont_wght.ttf');
    await _font(
      'MaterialIcons',
      '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });

  testWidgets('Capturas da loja', (t) async {
    debugDisableShadows = false;
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.625;
    final store = Store(
      await Hive.openBox<String>('shots', bytes: Uint8List(0)),
    );
    final carts = CartStore();
    final now = DateTime.now();
    DateTime day(int d) => DateTime(now.year, now.month, d);
    await t.runAsync(() async {
      await store.write((book) {
        Series monthly(Bill bill) => Series(bill, frequency: Frequency.monthly);
        book.series.addAll([
          monthly(
            Bill('Salário', 620000, day(5), income: true, category: 'Salário'),
          ),
          monthly(Bill('Aluguel', 185000, day(10), category: 'Aluguel')),
          monthly(Bill('Energia', 21490, day(now.day), category: 'Energia')),
          monthly(Bill('Internet', 11990, day(now.day), category: 'Internet')),
          monthly(Bill('Academia', 9900, day(28), category: 'Academia')),
          Series(Bill('Projeto extra', 90000, day(26), income: true)),
        ]);
        for (final s in book.series.take(2).toList()) {
          book.settle('${s.id}/0', s.base.due);
        }
      });
      await carts.save(
        Cart(
          'Mercado do mês',
          budget: 45000,
          items: [
            CartLine('Arroz 5 kg', 2, 2890),
            CartLine('Feijão 1 kg', 3, 899),
            CartLine('Café 500 g', 1, 2450),
            CartLine('Leite 1 L', 12, 549),
            CartLine('Azeite 500 ml', 1, 3990),
          ],
        ),
      );
    });
    await t.pumpWidget(Soma(store, carts: carts));
    await t.pumpAndSettle();

    Future<void> shot(String name) async {
      for (var i = 0; i < 3; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pumpAndSettle();
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../store/play/$name.png'),
      );
    }

    await shot('1_inicio');
    final tabs = [
      (S.dates, '2_calendario'),
      (S.accounts, '3_planejados'),
      (S.tabs[3], '4_carrinhos'),
      (S.tools, '5_calculadoras'),
    ];
    for (final (tooltip, name) in tabs) {
      await t.tap(find.byTooltip(tooltip));
      await t.pumpAndSettle();
      await shot(name);
    }
    debugDisableShadows = true;
  });
}
