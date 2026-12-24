import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/app/app_update.dart';
import 'package:soma/app/shell.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/main.dart';

class FakeUpdateService implements AppUpdateService {
  bool available;
  bool shouldThrow;
  int checks = 0;
  int opens = 0;

  FakeUpdateService({this.available = false, this.shouldThrow = false});

  @override
  Future<bool> isUpdateAvailable() async {
    checks++;
    if (shouldThrow) throw StateError('store failure');
    return available;
  }

  @override
  Future<bool> openStorePage() async {
    opens++;
    return true;
  }
}

void main() {
  test('AppUpdateTracker atualiza estado e ignora erros da loja', () async {
    final service = FakeUpdateService(available: true);
    final tracker = AppUpdateTracker(service);
    addTearDown(tracker.dispose);

    expect(tracker.isAvailable, isFalse);
    await tracker.refresh();
    expect(tracker.isAvailable, isTrue);

    service.shouldThrow = true;
    await tracker.refresh();
    expect(tracker.isAvailable, isFalse);

    await tracker.openStore();
    expect(service.opens, 1);
  });

  test('UpdateAvailableButton.twoLines quebra após o ponto final', () {
    expect(
      UpdateAvailableButton.twoLines(S.updateAvailable),
      'ATUALIZAÇÃO DISPONÍVEL.\nTOQUE PARA ATUALIZAR',
    );
  });

  group('Botão de atualização na Home', () {
    late Directory dir;
    late Store store;

    setUpAll(() async => initializeDateFormatting('pt_BR'));

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('soma_update_test');
      Hive.init(dir.path);
      store = Store(await Hive.openBox<String>('update_test'));
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    testWidgets('Exibe botão pulsante quando há atualização e abre a loja', (
      t,
    ) async {
      final service = FakeUpdateService(available: true);
      await t.pumpWidget(
        SomaApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Shell(store, null, null, updateService: service),
          ),
        ),
      );
      await t.pumpAndSettle();

      final button = find.byKey(const ValueKey('update-available-button'));
      expect(button, findsOneWidget);
      await t.tap(button);
      await t.pump();
      expect(service.opens, 1);
    });

    testWidgets('Não exibe botão quando o app está atualizado', (t) async {
      final service = FakeUpdateService(available: false);
      await t.pumpWidget(
        SomaApp(home: Shell(store, null, null, updateService: service)),
      );
      await t.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('update-available-button')),
        findsNothing,
      );
    });
  });
}
