import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../data/store.dart';
import '../domain/dates.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import 'editor.dart';
import 'registry.dart';

class Management extends StatefulWidget {
  final Store store;
  final DateTime date;
  final String currency;
  final ValueChanged<DateTime> change;
  final ValueChanged<Occurrence> open;
  final Future<bool> Function(Bill) edit;
  final String query;
  final int filter;
  const Management(
    this.store,
    this.date,
    this.currency,
    this.change,
    this.open,
    this.edit, {
    super.key,
    this.query = '',
    this.filter = 0,
  });
  @override
  State<Management> createState() => _ManagementState();
}

class _ManagementState extends State<Management> {
  int get filter => widget.filter;
  bool sortByDate = false;

  void open(Occurrence o) => openEntry(context, widget.store, o);

  Future<void> complete(Occurrence o) async {
    try {
      await widget.store.write(
        (book) => book.pay(o, o.remaining, DateTime.now()),
      );
    } catch (_) {
      if (mounted) message(context, S.error, status: MessageStatus.error);
    }
  }

  Future<void> reopen(Occurrence o) async {
    try {
      await widget.store.write((book) => book.reopen(o));
    } catch (_) {
      if (mounted) message(context, S.error, status: MessageStatus.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.store.book;
    final now = DateTime.now();
    final today = day(now);
    final q = widget.query.trim().toLowerCase();
    final all = book
        .range(DateTime(2000), addMonths(today, 12), currency: widget.currency)
        .where((o) => q.isEmpty || o.bill.name.toLowerCase().contains(q))
        .toList();
    final planned = all
        .where((o) => o.remaining > 0 || day(o.bill.due).isAfter(today))
        .toList();
    final late = planned.where((o) => o.overdue(now)).toList();
    final days = <DateTime, List<Occurrence>>{};
    for (final o in planned) {
      if (!o.overdue(now)) (days[day(o.bill.due)] ??= []).add(o);
    }
    final done = all.where((o) => o.remaining == 0).toList()
      ..sort((a, b) => b.bill.due.compareTo(a.bill.due));
    // Um item por cadastro: o próximo em aberto ou, sem ele, o último.
    final bySeries = <String, Occurrence>{};
    for (final o in all) {
      final current = bySeries[o.series.id];
      if (current == null || current.remaining == 0) bySeries[o.series.id] = o;
    }
    final names = bySeries.values.toList()
      ..sort((a, b) {
        if (sortByDate) {
          final byDate = a.bill.due.compareTo(b.bill.due);
          if (byDate != 0) return byDate;
        }
        return a.bill.name.toLowerCase().compareTo(b.bill.name.toLowerCase());
      });

    AnimatedItem list(
      Object key,
      List<Occurrence> items,
      String title, {
      bool showDate = true,
      bool registry = false,
      bool planned = false,
    }) => AnimatedItem(
      key,
      Entries(
        title,
        items,
        open,
        showDate: showDate,
        registry: registry,
        doneSeal: planned ? S.done : null,
        onComplete: registry ? null : complete,
        onReopen: registry ? null : reopen,
      ),
    );

    final empty = switch (filter) {
      0 => planned.isEmpty,
      1 => done.isEmpty,
      _ => names.isEmpty,
    };
    if (empty) return const EmptyState();
    final body = switch (filter) {
      0 => [
        if (late.isNotEmpty) list('late', late, S.statuses[3], planned: true),
        for (final e in days.entries)
          list(
            e.key,
            e.value,
            relativeDate(e.key, now),
            showDate: false,
            planned: true,
          ),
      ],
      1 => [list('done', done, '')],
      _ => [list('all', names, '', registry: true)],
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (filter == 2) ...[
          const SizedBox(height: Gap.s),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              Pill(
                S.sortByName,
                selected: !sortByDate,
                onPressed: () => setState(() => sortByDate = false),
              ),
              Pill(
                S.sortByDate,
                selected: sortByDate,
                onPressed: () => setState(() => sortByDate = true),
              ),
            ],
          ),
          const SizedBox(height: Gap.s),
        ],
        AnimatedItems(body, key: ValueKey((filter, sortByDate)), gap: Gap.m),
      ],
    );
  }
}

// Visão do mês (previstos, resultado, cartões e contas), fora da tela de lançamentos por enquanto.
class Overview extends StatelessWidget {
  final Store store;
  final DateTime date;
  final String currency;
  final ValueChanged<DateTime> change;
  final Future<bool> Function(Bill) edit;
  const Overview(
    this.store,
    this.date,
    this.currency,
    this.change,
    this.edit, {
    super.key,
  });

  Future<void> card(BuildContext context) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => NewCardPage(store, currency)),
    );
  }

  Future<void> account(BuildContext context) async {
    await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => NewAccountPage(store)));
  }

  @override
  Widget build(BuildContext context) {
    final book = store.book;
    final r = Report(book, date, currency);
    final sum = r.expectedIncome + r.expectedExpense;
    Widget bar(String name, int value, int total) => progressPair(
      context,
      name,
      money(value, currency),
      total == 0 ? 0 : value / total,
    );
    return Column(
      spacing: Gap.m,
      children: [
        Row(
          children: [
            action(S.previous, Symbols.prev, () => change(addMonths(date, -1))),
            Expanded(
              child: AppText(
                monthName(date),
                style: Type.lead,
                textAlign: TextAlign.center,
              ),
            ),
            action(S.next, Symbols.next, () => change(addMonths(date, 1))),
          ],
        ),
        Summary(r, currency),
        panel(context, [
          heading(S.expected),
          bar(S.incomes, r.expectedIncome, sum),
          bar(S.expenses, r.expectedExpense, sum),
          if (r.byCategory.isNotEmpty) ...[
            const Divider(),
            heading(S.distribution),
            for (final e in r.byCategory.entries)
              bar(e.key.isEmpty ? S.none : e.key, e.value, r.expectedExpense),
          ],
        ]),
        panel(context, [
          heading(S.cards, action(S.card, Symbols.add, () => card(context))),
          label(context, S.manual),
          for (final card in book.cards)
            itemTile(
              flush: true,
              leading: const Mark(Symbols.card),
              title: AppText("${card['name']} • ${card['last']}"),
              subtitle: AppText("${S.due} ${card['due']}"),
              trailing: action(S.invoice, Symbols.add, () {
                final title = "${S.invoice} ${card['name']} • ${card['last']}";
                if (r.entries.any((o) => o.bill.name == title)) {
                  message(context, S.duplicate, status: MessageStatus.info);
                  return;
                }
                final due = DateTime(
                  date.year,
                  date.month,
                  (card['due'] as int).clamp(
                    1,
                    DateTime(date.year, date.month + 1, 0).day,
                  ),
                );
                edit(
                  Bill(title, 0, due, bank: card['bank'], currency: currency),
                );
              }),
            ),
        ]),
        panel(context, [
          heading(
            S.bankAccount,
            action(S.newAccount, Symbols.add, () => account(context)),
          ),
          for (final a in book.accounts)
            itemTile(
              flush: true,
              leading: const Mark(Symbols.bank),
              title: AppText("${a['name']}"),
              subtitle: AppText("${a['bank']}"),
            ),
        ]),
      ],
    );
  }
}
