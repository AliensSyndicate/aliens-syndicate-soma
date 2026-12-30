import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:soma/design/ui.dart';
import 'package:soma/features/finance/data/store.dart';
import 'package:soma/features/settings/payment_records.dart';
import 'package:soma/features/statement/categories.dart';
import 'package:soma/features/statement/statement.dart';
import 'package:soma/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));
  tearDown(() async => Hive.close());

  testWidgets('Calendário vazio centraliza EmptyState abaixo da navegação', (
    t,
  ) async {
    final store = Store(
      await Hive.openBox<String>('empty_cal', bytes: Uint8List(0)),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[1]));
    await t.pumpAndSettle();

    final empty = find.byType(EmptyState);
    expect(empty, findsOneWidget);
    final nav = t.getRect(find.byType(PeriodNav));
    final menu = t.getRect(find.byType(TabBarMenu));
    final center = t.getCenter(empty);
    expect(center.dx, closeTo(nav.center.dx, 1));
    expect(center.dy, closeTo((nav.bottom + menu.top) / 2, Gap.l));
  });

  testWidgets('ExpensesPage e CategoryDetail vazias centralizam EmptyState', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: ExpensesPage(const [], 'BRL', (_) {}),
      ),
    );
    await t.pumpAndSettle();

    final screen = t.getRect(find.byType(Scaffold));
    final header = t.getRect(find.byType(Row).first);
    final empty = find.byType(EmptyState);
    expect(empty, findsOneWidget);
    expect(t.getCenter(empty).dx, closeTo(screen.center.dx, 1));
    expect(
      t.getCenter(empty).dy,
      closeTo((header.bottom + screen.bottom) / 2, Gap.l),
    );

    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: const CategoryDetail('Mercado', [], 'BRL'),
      ),
    );
    await t.pumpAndSettle();
    final emptyDetail = find.byType(EmptyState);
    expect(emptyDetail, findsOneWidget);
    expect(t.getCenter(emptyDetail).dx, closeTo(screen.center.dx, 1));
    expect(
      t.getCenter(emptyDetail).dy,
      closeTo((header.bottom + screen.bottom) / 2, Gap.l),
    );
  });

  testWidgets('Carrinhos, Contas e Cartões vazios centralizam EmptyState', (
    t,
  ) async {
    final store = Store(
      await Hive.openBox<String>('empty_rec', bytes: Uint8List(0)),
    );
    await t.pumpWidget(Soma(store));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(S.tabs[3]));
    await t.pumpAndSettle();

    final menu = t.getRect(find.byType(TabBarMenu));
    final title = t.getRect(find.text(S.tabs[3]));
    final emptyCarts = find.byType(EmptyState);
    expect(emptyCarts, findsOneWidget);
    expect(t.getCenter(emptyCarts).dx, closeTo(menu.center.dx, 1));
    expect(
      t.getCenter(emptyCarts).dy,
      closeTo((title.bottom + menu.top) / 2, Gap.l),
    );

    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: BankAccountsPage(store),
      ),
    );
    await t.pumpAndSettle();
    final screen = t.getRect(find.byType(Scaffold));
    final header = t.getRect(find.byType(CloseHeader));
    final emptyAcc = find.byType(EmptyState);
    expect(t.getCenter(emptyAcc).dx, closeTo(screen.center.dx, 1));
    expect(
      t.getCenter(emptyAcc).dy,
      closeTo((header.bottom + screen.bottom) / 2, Gap.l),
    );

    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CreditCardsPage(store, 'BRL'),
      ),
    );
    await t.pumpAndSettle();
    final emptyCards = find.byType(EmptyState);
    expect(t.getCenter(emptyCards).dx, closeTo(screen.center.dx, 1));
    expect(
      t.getCenter(emptyCards).dy,
      closeTo((header.bottom + screen.bottom) / 2, Gap.l),
    );
  });
}
