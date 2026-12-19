import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/notifications/background_settle.dart';
import 'package:soma/features/notifications/reminders.dart';
import 'package:soma/main.dart';
import 'package:soma/design/ui.dart';

import 'support/fake_plugin.dart';

NotificationResponse response(String? payload, {String? action}) =>
    NotificationResponse(
      notificationResponseType: action == null
          ? NotificationResponseType.selectedNotification
          : NotificationResponseType.selectedNotificationAction,
      payload: payload,
      actionId: action,
    );

void main() {
  late Ledger book;
  late String id;
  setUp(() {
    book = Ledger()..create(Bill('Aluguel', 1000, day(DateTime.now())));
    id = book.series.single.at(0)!.id;
  });

  test('Ledger quita pelo id e recusa o que já foi quitado', () {
    expect(book.occurrence(id)?.bill.name, 'Aluguel');
    expect(book.occurrence('nada/0'), isNull);
    expect(book.occurrence('sem-barra'), isNull);
    expect(book.settle(id, DateTime.now()), isTrue);
    expect(book.occurrence(id)!.remaining, 0);
    expect(book.settle(id, DateTime.now()), isFalse);
  });

  test('conclusão em segundo plano grava na caixa', () async {
    Hive.init(Directory.systemTemp.createTempSync().path);
    final box = await Hive.openBox<String>('segundo-plano');
    await box.put('ledger', book.encode());
    expect(await settleInBox(box, id), isTrue);
    expect(Ledger.decode(box.get('ledger')!).occurrence(id)!.remaining, 0);
    expect(await settleInBox(box, id), isFalse);
    await box.close();
  });

  test('com o app aberto, o botão entrega o pedido ao app', () async {
    final received = <String>[];
    final port = listenForSettle(received.add);
    addTearDown(port.close);
    await settleFromNotification(response(id, action: settleAction));
    await Future<void>.delayed(Duration.zero);
    expect(received, [id]);
  });

  group('com o app', () {
    late Store store;
    late Reminders reminders;
    setUp(() async {
      reminders = Reminders(plugin: FakePlugin());
      final box = await Hive.openBox<String>('temp', bytes: Uint8List(0));
      await box.put('ledger', book.encode());
      store = Store(box, reminders: reminders);
    });
    tearDown(Hive.close);

    test('Store conclui o lançamento e ignora repetição', () async {
      await store.settle(id);
      expect(store.book.occurrence(id)!.remaining, 0);
      await store.settle(id);
    });

    testWidgets('tocar na notificação abre a aba Lançamentos', (t) async {
      await t.pumpWidget(Soma(store));
      await t.pumpAndSettle();
      expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 0);
      reminders.action.value = response(id);
      await t.pumpAndSettle();
      expect(t.widget<TabBarMenu>(find.byType(TabBarMenu)).tab, 2);
    });
  });
}
