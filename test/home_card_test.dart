import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  tearDown(() async => Hive.close());

  testWidgets('Card da home vazia abre um novo lançamento', (t) async {
    final store = Store(
      await Hive.openBox<String>('home_card', bytes: Uint8List(0)),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.text(S.firstEntry));
    await t.pumpAndSettle();
    expect(find.byType(SaveButton), findsOneWidget);
  });
}
