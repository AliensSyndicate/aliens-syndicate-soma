// Gera imagens das telas do calendário com o mock: flutter test --update-goldens tool/calendar/screens_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

import '../../test/support/calendar_mock.dart';

Future<void> _font(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    final sdk = Platform.environment['FLUTTER_ROOT']!;
    await _font('Nunito', 'assets/fonts/Nunito-VariableFont_wght.ttf');
    await _font(
      'MaterialIcons',
      '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });

  for (final (name, view) in [
    ('mes', null),
    ('dia', 0),
    ('semana', 1),
    ('resumo', 3),
  ]) {
    testWidgets('Calendário: $name', (t) async {
      debugDisableShadows = false;
      t.view.physicalSize = const Size(1080, 1920);
      t.view.devicePixelRatio = 2.625;
      addTearDown(t.view.reset);
      final store = Store(
        await Hive.openBox<String>('screens_$name', bytes: Uint8List(0)),
      );
      await t.runAsync(() => seedCalendarMock(store, DateTime.now()));
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.tabs[1]));
      await t.pumpAndSettle();
      if (view != null) {
        final order = [2, 1, 0, 3];
        final label = view == 3 ? S.resumo : S.views[view];
        await t.tap(find.text(label.toUpperCase()));
        await t.pumpAndSettle();
        expect(order.contains(view), isTrue);
      }
      await expectLater(
        find.byType(Soma),
        matchesGoldenFile('goldens/calendar_$name.png'),
      );
      await Hive.close();
    });
  }
}
