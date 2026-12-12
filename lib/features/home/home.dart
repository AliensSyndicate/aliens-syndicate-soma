import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../../design/organisms/entries.dart';
import '../../design/organisms/summary.dart';
import '../calendar/calendar.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';

List<Occurrence> closestBills(Ledger book, DateTime now, bool late) {
  final today = day(now);
  final results = <Occurrence>[];
  for (final s in book.series) {
    // Busca limitada ao número de exceções e pagamentos para séries longas.
    final start = s.frequency.firstIndex(s.base.due, today);
    final exceptions = s.exceptions.keys.toSet();
    final step = late ? -1 : 1;
    final initial = late && s.end != null && s.end! <= start
        ? s.end! - 1
        : start;
    for (var i = initial, n = 0; i >= 0 && n < 3; i += step) {
      if (s.end != null && i >= s.end!) break;
      if (exceptions.contains(i)) continue;
      final o = s.at(i);
      if (o == null || o.bill.income) break;
      if (o.bill.due.isBefore(today) == late && o.remaining > 0) {
        results.add(o);
        n++;
      }
    }
    for (final i in exceptions) {
      final o = s.at(i);
      if (o != null &&
          !o.bill.income &&
          o.remaining > 0 &&
          o.bill.due.isBefore(today) == late) {
        results.add(o);
      }
    }
  }
  results.sort((a, b) => a.bill.due.compareTo(b.bill.due) * (late ? -1 : 1));
  return results.take(3).toList();
}

class Home extends StatelessWidget {
  final Ledger book;
  final DateTime date;
  final String currency;
  final ValueChanged<Occurrence> open;
  final ValueChanged<DateTime> choose;
  final VoidCallback add;
  const Home(
    this.book,
    this.date,
    this.currency,
    this.open,
    this.choose,
    this.add, {
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      spacing: Gap.m,
      children: [
        Calendar(book, date, choose),
        Summary(Report(book, date, currency), currency),
        Entries(
          shortDate(date),
          book.range(date, addDays(date, 1)),
          open,
          categories: book.categories,
          trailing: action(S.newEntry, Symbols.add, add),
        ),
        Entries(
          S.late,
          closestBills(book, now, true),
          open,
          categories: book.categories,
          empty: S.noLate,
        ),
        Entries(
          S.upcoming,
          closestBills(book, now, false),
          open,
          categories: book.categories,
          empty: S.noNext,
        ),
      ],
    );
  }
}
