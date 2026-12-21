import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

void main() {
  late Store store;
  setUp(() async {
    store = Store(await Hive.openBox<String>('swipe', bytes: Uint8List(0)));
  });
  tearDown(() async {
    await Hive.close();
  });

  testWidgets('Arrastar na horizontal troca o filtro das abas', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.accounts));
    await t.pumpAndSettle();
    final pages = find.byType(PageView);
    await t.fling(pages, const Offset(-300, 0), 2000);
    await t.pumpAndSettle();
    final tab = t.widget<Text>(find.text(S.filters[1].toUpperCase()));
    expect(tab.style?.color, InkTone.blue);
  });
}
