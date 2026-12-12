import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'dart:io';

import 'package:bruci/main.dart';
import 'package:bruci/design/ui.dart';
import 'package:bruci/features/finance/data/store.dart';
import 'package:bruci/features/finance/domain/dates.dart';
import 'package:bruci/features/finance/domain/ledger.dart';
import 'package:bruci/features/notifications/reminders.dart';
import 'package:bruci/features/auth/firebase_boot.dart';
import 'package:bruci/features/assistant/qwen.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Fluxo USB isolado', (t) async {
    Future<void> tap(String title) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      final target = find.text(title).last;
      await Scrollable.ensureVisible(t.element(target), alignment: 0.5);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await bootFirebase();
    final token = await FirebaseAppCheck.instance.getToken(true);
    expect(token, isNotEmpty);
    debugPrint('BRUCI_USB App Check OK');
    final dir = await (await getTemporaryDirectory()).createTemp('usb');
    final box = await Hive.openBox<String>('bruci_usb', path: dir.path);
    final store = Store(box);
    await t.pumpWidget(Bruci(store));
    await t.pumpAndSettle();
    await tap(S.newButton);
    await t.enterText(find.byKey(const ValueKey(S.name)), 'Teste USB');
    await t.enterText(find.byKey(const ValueKey(S.amount)), '500,00');
    await tap(S.save);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(store.book.series.single.base.amount, 50000);
    debugPrint('BRUCI_USB salvar OK');
    await tap(S.tabs[1]);
    await tap('Teste USB');
    await tap(S.partial);
    await t.enterText(find.byKey(const ValueKey(S.amount)), '200,00');
    await tap(S.confirm);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(store.book.series.single.at(0)!.remaining, 30000);
    debugPrint('BRUCI_USB parcial OK');
    await tap(S.tabs[2]);
    await tap(S.tabs[3]);
    await tap(S.addItem);
    await t.enterText(find.byKey(const ValueKey(S.quantity)), '2');
    await t.enterText(find.byKey(const ValueKey(S.unitPrice)), '3,25');
    await tap(S.save);
    await tap(S.finish);
    expect(find.text('6,50'), findsOneWidget);
    await tap(S.save);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(store.book.series.length, 2);
    await tap(S.tabs[4]);
    debugPrint('BRUCI_USB carrinho e abas OK');
    await t.pumpWidget(const SizedBox.shrink());
    await box.close();
    final reopened = Store(
      await Hive.openBox<String>('bruci_usb', path: dir.path),
    );
    expect(reopened.book.series.first.at(0)!.remaining, 30000);

    debugPrint('BRUCI_USB Hive OK');
    final plugin = Reminders();
    await plugin.init();
    final testStore = Store(reopened.box, reminders: plugin);
    await testStore.write(
      (book) => book.create(
        Bill('Teste', 100, addDays(DateTime.now(), 2), reminder: 600),
      ),
    );
    await t.pumpWidget(Bruci(testStore));
    await t.pumpAndSettle();
    final pending = await plugin.plugin.pendingNotificationRequests();
    expect(pending, hasLength(1));
    void trigger(String action) {
      plugin.action.value = NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        payload: pending.single.payload,
        actionId: action,
      );
    }

    trigger('later');
    await t.pump(const Duration(seconds: 1));
    expect(reopened.box.get('later/${pending.single.payload}'), isNotNull);
    trigger('settle');
    await t.pumpAndSettle();
    expect(testStore.book.series.last.at(0)!.remaining, 100);
    await tap(S.confirm);
    await t.pump(const Duration(seconds: 1));
    expect(testStore.book.series.last.at(0)!.remaining, 0);
    expect(await plugin.plugin.pendingNotificationRequests(), isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
    await reopened.box.close();
    await dir.delete(recursive: true);
    debugPrint('BRUCI_USB lembrete OK');
    final q = Qwen();
    final t0 = Stopwatch()..start();
    final rss = ProcessInfo.currentRss;
    await q.load();
    final load = t0.elapsedMilliseconds;
    final intent = await q.classify(S.hint);
    debugPrint(
      'BRUCI_USB Qwen load=$load ms query=${t0.elapsedMilliseconds - load} ms rss=${(ProcessInfo.currentRss - rss) ~/ 1048576} MiB category=$intent',
    );
    await q.close();
    debugPrint('BRUCI_USB concluído');
  });
}
