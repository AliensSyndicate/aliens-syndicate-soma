import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/money.dart';
import 'package:soma/main.dart';
import 'package:soma/features/statement/resumo_mock.dart';

import 'support/calendar_mock.dart';

void main() {
  late Store store;
  final now = DateTime.now();

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  setUp(() async {
    store = Store(
      await Hive.openBox<String>('calendar_flow', bytes: Uint8List(0)),
    );
    await seedCalendarMock(store, now);
  });
  tearDown(() async => Hive.close());

  Future<void> openCalendar(WidgetTester t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[1]));
    await t.pumpAndSettle();
  }

  Future<void> tapView(WidgetTester t, String label) async {
    await t.tap(find.text(label.toUpperCase()));
    await t.pumpAndSettle();
  }

  Future<void> tapDay(WidgetTester t, int d) async {
    await t.tap(find.text('$d').first);
    await t.pumpAndSettle();
  }

  testWidgets('Prévia agrupa dois trades no Resumo sem alterar o livro', (
    t,
  ) async {
    final original = store.book.encode();
    previewCalendar = true;
    addTearDown(() => previewCalendar = false);
    await openCalendar(t);
    for (final i in [2, 1, 0]) {
      await tapView(t, S.views[i]);
      expect(t.widget<Entries>(find.byType(Entries)).entries, hasLength(22));
    }
    await tapView(t, S.resumo);
    expect(find.text('Salário empresa'), findsWidgets);
    final lastDay = DateTime(now.year, now.month + 1, 0);
    expect(find.text(relativeDate(lastDay, now)), findsOneWidget);
    expect(find.text('Trade PETR4'), findsOneWidget);
    expect(find.text('Trade VALE3'), findsOneWidget);
    final cards = [
      for (final trade in ['Trade PETR4', 'Trade VALE3'])
        find.ancestor(of: find.text(trade), matching: find.byType(RowCard)),
    ]..sort((a, b) => t.getTopLeft(a).dy.compareTo(t.getTopLeft(b).dy));
    expect(
      t.getBottomLeft(cards.first).dy,
      closeTo(t.getTopLeft(cards.last).dy, 0.01),
    );
    expect(t.widget<RowCard>(cards.first).last, isFalse);
    expect(t.widget<RowCard>(cards.last).first, isFalse);
    expect(calendarPreview(now, 'BRL', 3).series, hasLength(24));
    expect(store.book.encode(), original);
  });

  testWidgets('Mês mostra despesas em vermelho e receitas em verde', (t) async {
    await openCalendar(t);
    expect(find.text(compactMoney(185000, 'BRL')), findsWidgets);
    expect(find.text(compactMoney(620000, 'BRL')), findsWidgets);
    expect(find.text(compactMoney(5000, 'USD')), findsNothing);
  });

  testWidgets('Abas do Calendário estão em Resumo, Mês, Semana e Dia', (
    t,
  ) async {
    await openCalendar(t);
    final labels = t
        .widgetList<FilterTabs>(find.byType(FilterTabs))
        .first
        .labels;
    expect(labels, [S.resumo, S.views[2], S.views[1], S.views[0]]);
  });

  testWidgets('Próximo e anterior trocam o mês exibido', (t) async {
    await openCalendar(t);
    final current = DateFormat("MMMM 'de' yyyy", 'pt_BR').format(now);
    final next = DateFormat(
      "MMMM 'de' yyyy",
      'pt_BR',
    ).format(DateTime(now.year, now.month + 1));
    expect(find.text(current), findsOneWidget);
    await t.tap(find.byTooltip(S.next));
    await t.pumpAndSettle();
    expect(find.text(next), findsOneWidget);
    await t.tap(find.byTooltip(S.previous));
    await t.pumpAndSettle();
    expect(find.text(current), findsOneWidget);
  });

  testWidgets('Dia lista os lançamentos do dia escolhido', (t) async {
    await openCalendar(t);
    await tapDay(t, 10);
    await tapView(t, S.views[0]);
    expect(find.text('Aluguel'), findsWidgets);
    expect(find.text('Energia'), findsNothing);
  });

  testWidgets('Dia sem lançamento mostra estado vazio', (t) async {
    await openCalendar(t);
    await tapDay(t, 1);
    await tapView(t, S.views[0]);
    expect(find.byType(EmptyState), findsWidgets);
  });

  testWidgets('Semana inclui os lançamentos da semana do dia escolhido', (
    t,
  ) async {
    await openCalendar(t);
    await tapDay(t, 10);
    await tapView(t, S.views[1]);
    expect(find.text('Aluguel'), findsWidgets);
    expect(find.text('Cartão fatura'), findsNothing);
  });

  testWidgets('Resumo agrupa pendentes e pagos pelo vencimento', (t) async {
    await openCalendar(t);
    await tapView(t, S.resumo);
    String date(int d) =>
        relativeDate(DateTime(now.year, now.month, d), DateTime.now());
    expect(find.text(date(12)), findsOneWidget);
    expect(find.text(date(15)), findsOneWidget);
    expect(find.text(date(16)), findsNothing);
    expect(find.text(date(17)), findsNothing);
    expect(find.text(money(84500, 'BRL')), findsOneWidget);
    expect(find.text('Dentista'), findsOneWidget);
    expect(find.text('Saúde'), findsOneWidget);
    expect(find.text('Conta em dólar'), findsNothing);
    expect(find.textContaining('Saldo '), findsNothing);
  });
}
