import 'package:flutter/material.dart';

import '../../../design/ui.dart';
import '../../../design/organisms/summary.dart';
import '../../../design/organisms/entries.dart';
import '../../calendar/calendar.dart';
import '../data/store.dart';
import '../domain/dates.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';

class Management extends StatefulWidget {
  final Store store;
  final DateTime date;
  final String currency;
  final ValueChanged<DateTime> change;
  final ValueChanged<Occurrence> open;
  final Future<bool> Function(Bill) edit;
  const Management(
    this.store,
    this.date,
    this.currency,
    this.change,
    this.open,
    this.edit, {
    super.key,
  });
  @override
  State<Management> createState() => _ManagementState();
}

class _ManagementState extends State<Management> {
  int filter = 0;
  Future<void> card() async {
    final fields = [
      S.nickname,
      S.bank,
      S.brand,
      S.limit,
      S.expiry,
      S.last,
      S.closing,
      S.due,
    ];
    final inputs = List.generate(fields.length, (_) => TextEditingController());
    String? error;
    var busy = false;
    await sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => stack(S.card, [
          for (final e in fields.indexed)
            field(
              e.$2,
              inputs[e.$1],
              number: e.$1 == 3 || e.$1 >= 5,
              maxLength: e.$1 == 5 ? 4 : null,
            ),
          if (error != null) Text(error!, style: TextStyle(color: c.error)),
          primary(
            S.save,
            busy
                ? null
                : () async {
                    final v = inputs.map((c) => c.text.trim()).toList();
                    final limit = parseCents(v[3]);
                    bool validDay(String d) =>
                        int.tryParse(d) != null &&
                        int.parse(d) >= 1 &&
                        int.parse(d) <= 31;
                    if (v[0].isEmpty ||
                        v
                            .take(3)
                            .any(
                              (s) => RegExp(r'(?:\d[ -]?){13,}').hasMatch(s),
                            ) ||
                        limit == null ||
                        !RegExp(r'^(0[1-9]|1[012])/\d{2}$').hasMatch(v[4]) ||
                        !RegExp(r'^\d{4}$').hasMatch(v[5]) ||
                        !validDay(v[6]) ||
                        !validDay(v[7])) {
                      update(() => error = S.invalid);
                      return;
                    }
                    update(() => busy = true);
                    try {
                      await widget.store.write(
                        (book) => book.cards.add({
                          'name': v[0],
                          'bank': v[1],
                          'brand': v[2],
                          'limit': limit,
                          'expiry': v[4],
                          'last': v[5],
                          'closing': int.parse(v[6]),
                          'due': int.parse(v[7]),
                        }),
                      );
                      if (c.mounted) Navigator.pop(c);
                    } catch (_) {
                      if (c.mounted) {
                        update(() {
                          busy = false;
                          error = S.error;
                        });
                      }
                    }
                  },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.date;
    final book = widget.store.book;
    final r = Report(book, date, widget.currency);
    final sum = r.expectedIncome + r.expectedExpense;
    Widget bar(String name, int value, int total) => Column(
      spacing: Gap.s,
      children: [
        pair(name, money(value, widget.currency)),
        LinearProgressIndicator(
          value: total == 0 ? 0 : value / total,
          minHeight: Dim.chart,
          borderRadius: Corners.pill,
          backgroundColor: context.base,
          color: context.success,
        ),
      ],
    );
    return Column(
      spacing: Gap.m,
      children: [
        Row(
          children: [
            action(
              S.previous,
              Symbols.prev,
              () => widget.change(addMonths(date, -1)),
            ),
            Expanded(
              child: Text(
                monthName(date),
                style: Type.lead,
                textAlign: TextAlign.center,
              ),
            ),
            action(
              S.next,
              Symbols.next,
              () => widget.change(addMonths(date, 1)),
            ),
          ],
        ),
        Summary(r, widget.currency),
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
        picker(
          [S.all, S.pending, S.late],
          filter,
          (v) => setState(() => filter = v),
        ),
        Entries(
          S.accounts,
          r.entries
              .where(
                (o) =>
                    filter == 0 ||
                    (filter == 1 ? o.remaining > 0 : o.overdue(DateTime.now())),
              )
              .toList(),
          widget.open,
          categories: book.categories,
        ),
        panel(context, [
          heading(S.cards, action(S.card, Symbols.add, card)),
          label(context, S.manual),
          for (final card in book.cards)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Mark(Symbols.card),
              title: Text("${card['name']} • ${card['last']}"),
              subtitle: Text("${S.due} ${card['due']}"),
              trailing: action(S.invoice, Symbols.add, () {
                final title = "${S.invoice} ${card['name']} • ${card['last']}";
                if (r.entries.any((o) => o.bill.name == title)) {
                  message(context, S.duplicate);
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
                widget.edit(
                  Bill(
                    title,
                    0,
                    due,
                    bank: card['bank'],
                    currency: widget.currency,
                  ),
                );
              }),
            ),
        ]),
      ],
    );
  }
}
