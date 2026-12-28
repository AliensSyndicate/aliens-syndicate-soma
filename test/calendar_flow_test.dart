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
import 'package:soma/features/finance/presentation/editor.dart';
import 'package:soma/features/statement/categories.dart';
import 'package:soma/features/statement/statement.dart';
import 'package:soma/main.dart';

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

  Future<void> pickDays(WidgetTester t, int from, int to) async {
    await t.tap(find.byKey(const ValueKey('periodo')));
    await t.pumpAndSettle();
    final grid = find.byType(Calendar);
    for (final d in [from, to]) {
      await t.tap(find.descendant(of: grid, matching: find.text('$d')));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.text(S.confirm));
    await t.tap(find.text(S.confirm));
    await t.pumpAndSettle();
  }

  testWidgets('Busca, navegação, cards e categorias nessa ordem', (t) async {
    await openCalendar(t);
    Rect card(String title) => t.getRect(
      find
          .ancestor(of: find.text(title), matching: find.byType(Container))
          .first,
    );
    expect(find.byType(Calendar), findsNothing);
    final search = t.getRect(find.byType(SearchField));
    final nav = t.getRect(find.byType(PeriodNav));
    final gap = nav.top - search.bottom;
    expect(card(S.incomes).top - nav.bottom, closeTo(gap, 0.01));
    expect(
      t.getRect(find.byType(CategorySummary)).top - card(S.balanceShort).bottom,
      closeTo(gap, 0.01),
    );
  });

  testWidgets(
    'Título da navegação mostra o período escolhido e volta ao navegar',
    (t) async {
      await openCalendar(t);
      String title() =>
          t.widget<Text>(find.byKey(const ValueKey('periodo'))).data!;
      final today = DateTime(now.year, now.month, now.day);
      expect(title(), DateFormat("MMMM 'de' yyyy", 'pt_BR').format(now));
      await pickDays(t, 10, 10);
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
    expect(find.byType(CalendarCell), findsNothing);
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

  testWidgets('Escolher um dia filtra a lista para ele', (t) async {
    await openCalendar(t);
    await pickDays(t, 10, 10);
    expect(find.text('Aluguel'), findsWidgets);
    expect(find.text('Energia'), findsNothing);
  });

  testWidgets(
    'Período escolhido filtra a lista e navegar volta ao mês inteiro',
    (t) async {
      await openCalendar(t);
      await pickDays(t, 10, 12);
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
    await pickDays(t, 1, 1);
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
    expect(find.text('Saúde'), findsWidgets);
    expect(find.text('Conta em dólar'), findsNothing);
    expect(find.textContaining('Saldo '), findsNothing);
  });

  testWidgets('Gastos abre as categorias e cada uma abre o detalhe', (t) async {
    await openCalendar(t);
    await pickDays(t, 10, 15);
    final summary = find.byType(CategorySummary);
    await t.ensureVisible(summary);
    await t.pumpAndSettle();
    await t.tap(summary);
    await t.pumpAndSettle();
    final page = find.byType(ExpensesPage);
    Finder inPage(String text) =>
        find.descendant(of: page, matching: find.text(text));
    expect(inPage('Gastos'), findsOne);
    expect(inPage('Saúde'), findsNothing);
    expect(
      t.getTopLeft(inPage('Aluguel')).dy,
      lessThan(t.getTopLeft(inPage('Mercado')).dy),
    );
    await t.tap(inPage('Mercado'));
    await t.pumpAndSettle();
    final detail = find.byType(CategoryDetail);
    expect(
      find.descendant(of: detail, matching: find.byType(RowCard)),
      findsOne,
    );
    expect(
      find.descendant(
        of: detail,
        matching: find.text('${money(50000, 'BRL')} / ${money(84500, 'BRL')}'),
      ),
      findsOne,
    );
    await t.tap(find.descendant(of: detail, matching: find.byType(RowCard)));
    await t.pumpAndSettle();
    expect(find.byType(Editor), findsNothing);
    await t.tap(find.byTooltip(S.close));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.close));
    await t.pumpAndSettle();
    expect(page, findsNothing);
  });

  testWidgets('Card de gastos mostra só as 5 maiores categorias', (t) async {
    await openCalendar(t);
    final summary = find.byType(CategorySummary);
    expect(
      find.descendant(
        of: summary,
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNWidgets(CategorySummary.limit),
    );
    expect(
      find.descendant(of: summary, matching: find.text('Academia')),
      findsNothing,
    );
  });

  testWidgets('Trocar de aba anima o conteúdo e deixa o menu parado', (
    t,
  ) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[1]));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final title = find.text(S.dates);
    final moving = t.getTopLeft(title).dx;
    final menu = t.getTopLeft(find.byType(TabBarMenu));
    await t.pumpAndSettle();
    expect(moving, greaterThan(t.getTopLeft(title).dx));
    expect(t.getTopLeft(find.byType(TabBarMenu)), menu);
  });

  testWidgets('A borda do menu desliza até o botão e troca de cor', (t) async {
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    final indicator = find.byKey(const ValueKey('tab-indicator'));
    Color color() =>
        (t.widget<DecoratedBox>(indicator).decoration as BoxDecoration)
            .border!
            .top
            .color;
    final start = t.getCenter(indicator).dx;
    final startColor = color();
    await t.tap(find.byTooltip(S.tabs[3]));
    await t.pump();
    expect(t.getCenter(indicator).dx, closeTo(start, .01));
    await t.pump(const Duration(milliseconds: 210));
    final middle = t.getCenter(indicator).dx;
    final middleColor = color();
    await t.pumpAndSettle();
    expect(middle, inExclusiveRange(start, t.getCenter(indicator).dx));
    expect(middleColor, isNot(anyOf(startColor, color())));
  });
}
