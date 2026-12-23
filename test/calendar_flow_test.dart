import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/calendar/calendar.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/finance/domain/money.dart';
import 'package:soma/features/statement/statement.dart';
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
    expect(find.byType(RowCard), findsNWidgets(24));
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

  testWidgets('Espaço entre nav, calendário, cards e busca é o mesmo', (
    t,
  ) async {
    await openCalendar(t);
    Rect card(String title) => t.getRect(
      find
          .ancestor(of: find.text(title), matching: find.byType(Container))
          .first,
    );
    final nav = t.getRect(find.byType(PeriodNav));
    final calendar = t.getRect(find.byType(Calendar));
    final cardsTop = card(S.incomes).top;
    final cardsBottom = card(S.balanceShort).bottom;
    final search = t.getRect(find.byType(SearchField));
    final gap = calendar.top - nav.bottom;
    expect(cardsTop - calendar.bottom, closeTo(gap, 0.01));
    expect(search.top - cardsBottom, closeTo(gap, 0.01));
  });

  testWidgets(
    'Título da navegação mostra o período escolhido e volta ao navegar',
    (t) async {
      await openCalendar(t);
      String title() =>
          t.widget<Text>(find.byKey(const ValueKey('periodo'))).data!;
      final today = DateTime(now.year, now.month, now.day);
      expect(title(), DateFormat("MMMM 'de' yyyy", 'pt_BR').format(now));
      await tapDay(t, 10);
      expect(title(), relativeDate(DateTime(now.year, now.month, 10), today));
      await t.tap(find.byTooltip(S.next));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.previous));
      await t.pumpAndSettle();
      expect(title(), DateFormat("MMMM 'de' yyyy", 'pt_BR').format(now));
    },
  );

  testWidgets('Calendário é uma tela só, sem abas', (t) async {
    await openCalendar(t);
    expect(find.byType(FilterTabs), findsNothing);
    expect(find.byType(CalendarCell), findsWidgets);
    expect(find.byType(RowCard), findsWidgets);
  });

  testWidgets('Três botões secundários e seleção de período pelo título', (
    t,
  ) async {
    await openCalendar(t);
    expect(
      find.descendant(
        of: find.byType(PeriodNav),
        matching: find.byType(OutlinedButton),
      ),
      findsNWidgets(3),
    );
    await t.tap(find.byKey(const ValueKey('periodo')));
    await t.pumpAndSettle();
    final tabs = find.byType(FilterTabs).last;
    expect(t.widget<FilterTabs>(tabs).index, 0);
    expect(find.text(S.initialDate.toUpperCase()), findsOneWidget);
    expect(find.text(S.finalDate.toUpperCase()), findsOneWidget);
    expect(
      t.getBottomLeft(tabs).dy,
      lessThan(t.getTopLeft(find.byType(Calendar).last).dy),
    );
    final grid = find.byType(Calendar).last;
    expect(find.byType(DatePickerDialog), findsNothing);
    await t.tap(find.descendant(of: grid, matching: find.text('8')));
    await t.pumpAndSettle();
    expect(t.widget<FilterTabs>(tabs).index, 1);
    expect(t.widget<Calendar>(grid).from, DateTime(now.year, now.month, 8));
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, S.confirm))
          .onPressed,
      isNull,
    );
    await t.tap(find.descendant(of: grid, matching: find.text('10')));
    await t.pumpAndSettle();
    expect(t.widget<Calendar>(grid).to, DateTime(now.year, now.month, 10));
    expect(t.widget<FilterTabs>(tabs).index, 0);
    await t.tap(find.textContaining(S.finalDate.toUpperCase()).last);
    await t.pumpAndSettle();
    expect(t.widget<FilterTabs>(tabs).index, 1);
    await t.ensureVisible(find.text(S.confirm));
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
    expect(find.text('Aluguel'), findsWidgets);
    expect(find.text('Energia'), findsNothing);
  });

  testWidgets('Modal preserva o início ao avançar um mês', (t) async {
    await openCalendar(t);
    await t.tap(find.byKey(const ValueKey('periodo')));
    await t.pumpAndSettle();
    final grid = find.byType(Calendar).last;
    await t.tap(find.descendant(of: grid, matching: find.text('24')));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: grid, matching: find.byTooltip(S.next)));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: grid, matching: find.text('2')));
    await t.pumpAndSettle();
    expect(t.widget<Calendar>(grid).from, DateTime(now.year, now.month, 24));
    expect(t.widget<Calendar>(grid).to, DateTime(now.year, now.month + 1, 2));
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

  testWidgets('Tocar num dia da grade filtra a lista para ele', (t) async {
    await openCalendar(t);
    await tapDay(t, 10);
    expect(find.text('Aluguel'), findsWidgets);
    expect(find.text('Energia'), findsNothing);
  });

  testWidgets(
    'Dois toques escolhem um período e navegar volta ao mês inteiro',
    (t) async {
      await openCalendar(t);
      await tapDay(t, 10);
      await tapDay(t, 12);
      expect(find.text('Aluguel'), findsWidgets);
      expect(find.text('Energia'), findsWidgets);
      expect(find.text('Cartão fatura'), findsNothing);
      await t.tap(find.byTooltip(S.next));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(S.previous));
      await t.pumpAndSettle();
      expect(find.text('Cartão fatura'), findsWidgets);
    },
  );

  testWidgets('Dia sem lançamento mostra estado vazio', (t) async {
    await openCalendar(t);
    await tapDay(t, 1);
    expect(find.byType(EmptyState), findsWidgets);
  });

  testWidgets('Resumo agrupa pendentes e pagos pelo vencimento', (t) async {
    await openCalendar(t);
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
