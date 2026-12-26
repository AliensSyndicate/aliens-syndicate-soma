import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/dates.dart';
import 'package:soma/features/finance/domain/ledger.dart';
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/home/home.dart';
import 'package:soma/main.dart';

void main() {
  late Directory dir;
  late Store store;

  setUpAll(() async => initializeDateFormatting('pt_BR'));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('soma_editor_reminder');
    Hive.init(dir.path);
    store = Store(await Hive.openBox<String>('editor_reminder'));
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  testWidgets(
    'Frequência remove Personalizar e lembrete mostra dia da semana para semanal, dias da semana e fins de semana',
    (t) async {
      // 23/12/2026 é quarta-feira; lembrete 1 dia antes = terça-feira (Ter).
      final initial = Bill(
        'Almoço',
        2500,
        DateTime(2026, 12, 23),
        reminder: 9 * 60 - 1440,
      );

      await t.pumpWidget(SomaApp(home: Editor(store, initial)));
      await t.pumpAndSettle();

      // Frequência padrão é Mensal -> data completa.
      expect(find.textContaining('22/12/2026 ·'), findsOneWidget);

      // Abre frequência e garante que Personalizar não existe.
      await t.ensureVisible(find.text(S.frequencies[Frequency.monthly.index]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[Frequency.monthly.index]));
      await t.pumpAndSettle();
      expect(
        find.text(S.frequencies[Frequency.custom.index]),
        findsNothing,
      );

      // Seleciona Semanal -> mostra "Ter · ...".
      await t.tap(find.text(S.frequencies[Frequency.weekly.index]));
      await t.pumpAndSettle();
      expect(find.textContaining('Ter ·'), findsOneWidget);

      // Seleciona Dias da semana -> mostra "Ter · ...".
      await t.tap(find.text(S.frequencies[Frequency.weekly.index]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[Frequency.weekdays.index]));
      await t.pumpAndSettle();
      expect(find.textContaining('Ter ·'), findsOneWidget);

      // Seleciona Finais de semana -> mostra "Ter · ...".
      await t.tap(find.text(S.frequencies[Frequency.weekdays.index]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[Frequency.weekends.index]));
      await t.pumpAndSettle();
      expect(find.textContaining('Ter ·'), findsOneWidget);
    },
  );

  testWidgets(
    'Edição de lançamento semanal mostra dia da semana no lembrete',
    (t) async {
      // 23/12/2026 é quarta-feira; lembrete no dia = Qua.
      await t.runAsync(() async {
        await store.write((book) {
          book.create(
            Bill('Academia', 10000, DateTime(2026, 12, 23), reminder: 9 * 60),
            frequency: Frequency.weekly,
          );
        });
      });
      final item = store.book
          .range(DateTime(2026, 12, 23), DateTime(2026, 12, 24))
          .first;

      await t.pumpWidget(SomaApp(home: Editor(store, item.bill, item: item)));
      await t.pumpAndSettle();

      expect(find.textContaining('Qua ·'), findsOneWidget);
      expect(find.textContaining('23/12/2026 ·'), findsNothing);
    },
  );

  testWidgets(
    'Alterar o vencimento atualiza a data do lembrete automaticamente',
    (t) async {
      // 23/12/2026 (quarta) com lembrete no mesmo dia.
      final initial = Bill(
        'Aluguel',
        120000,
        DateTime(2026, 12, 23),
        reminder: 9 * 60,
      );

      await t.pumpWidget(SomaApp(home: Editor(store, initial)));
      await t.pumpAndSettle();

      expect(find.textContaining('23/12/2026 ·'), findsOneWidget);

      final dateField = find.descendant(
        of: find.byType(DateField),
        matching: find.byType(TextFormField),
      );
      await t.ensureVisible(dateField);
      await t.pumpAndSettle();
      // Troca o vencimento para 25/12/2026 (sexta).
      await t.enterText(dateField, '25122026');
      await t.pumpAndSettle();

      expect(find.textContaining('25/12/2026 ·'), findsOneWidget);
      expect(find.textContaining('23/12/2026 ·'), findsNothing);

      // Troca frequência para Semanal -> deve refletir Sex (25/12/2026).
      await t.ensureVisible(find.text(S.frequencies[Frequency.monthly.index]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[Frequency.monthly.index]));
      await t.pumpAndSettle();
      await t.tap(find.text(S.frequencies[Frequency.weekly.index]));
      await t.pumpAndSettle();

      expect(find.textContaining('Sex ·'), findsOneWidget);

      // Troca o vencimento para 28/12/2026 (segunda) -> deve atualizar para Seg.
      await t.ensureVisible(dateField);
      await t.pumpAndSettle();
      await t.enterText(dateField, '28122026');
      await t.pumpAndSettle();

      expect(find.textContaining('Seg ·'), findsOneWidget);
      expect(find.textContaining('Sex ·'), findsNothing);
    },
  );

  test('closestBills não entra em loop infinito com lançamento recorrente de valor 0', () {
    final book = Ledger();
    book.create(
      Bill('Lembrete sem valor', 0, DateTime(2026, 12, 24)),
      frequency: Frequency.monthly,
    );
    expect(closestBills(book, DateTime(2026, 12, 24), false), hasLength(3));
    expect(closestBills(book, DateTime(2026, 12, 24), true), isEmpty);
  });
}
