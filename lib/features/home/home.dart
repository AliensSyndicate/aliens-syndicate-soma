import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../statement/categories.dart';

List<Occurrence> closestBills(Ledger book, DateTime now, bool late) {
  final today = day(now);
  final results = <Occurrence>[];
  for (final s in book.series) {
    // Busca limitada ao número de exceções e pagamentos para séries longas.
    final start = s.frequency.firstIndex(
      s.base.due,
      today,
      every: s.every,
      unit: s.unit,
    );
    final exceptions = s.exceptions.keys.toSet();
    final step = late ? -1 : 1;
    final initial = late && s.end != null && s.end! <= start
        ? s.end! - 1
        : start;
    final limit = s.history.length + s.exceptions.length + 12;
    for (
      var i = initial, n = 0, steps = 0;
      i >= 0 && n < 3 && steps < limit;
      i += step, steps++
    ) {
      if (s.end != null && i >= s.end!) break;
      if (exceptions.contains(i)) continue;
      final o = s.at(i);
      if (o == null) continue;
      if (o.bill.due.isBefore(today) == late && !o.done) {
        results.add(o);
        n++;
      }
    }
    for (final i in exceptions) {
      final o = s.at(i);
      if (o != null && !o.done && o.bill.due.isBefore(today) == late) {
        results.add(o);
      }
    }
  }
  results.sort((a, b) => a.bill.due.compareTo(b.bill.due) * (late ? -1 : 1));
  return results.take(3).toList();
}

class Home extends StatelessWidget {
  final Ledger book;
  final String currency;
  final ValueChanged<Occurrence> open;
  final Future<void> Function(Occurrence)? onComplete;
  final void Function(DateTime start, DateTime end) onCategories;
  final Widget footer;
  final VoidCallback create;
  const Home(
    this.book,
    this.open, {
    super.key,
    required this.currency,
    required this.onCategories,
    this.onComplete,
    required this.create,
    required this.footer,
  });
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = month(now);
    final end = month(now, 1);
    final late = closestBills(book, now, true);
    final upcoming = closestBills(book, now, false);
    final categories = expensesByCategory(
      book.range(start, end, currency: currency),
    );
    return Column(
      spacing: Gap.xxl,
      children: [
        if (book.series.isEmpty)
          ArtCard(
            art: SvgPicture.asset(
              'assets/design/first_entry.svg',
              width: Dim.calculatorArt,
              height: Dim.calculatorArt,
              excludeFromSemantics: true,
            ),
            title: S.firstEntry,
            description: S.firstEntryHint,
            onTap: create,
          ),
        if (late.isNotEmpty)
          HomeEntries(S.late, late, open, onComplete: onComplete),
        if (late.isNotEmpty || upcoming.isNotEmpty)
          HomeEntries(
            S.upcoming,
            upcoming,
            open,
            empty: S.noNext,
            onComplete: onComplete,
          ),
        if (categories.isNotEmpty)
          CategorySummary(categories, currency, () => onCategories(start, end)),
        footer,
      ],
    );
  }
}
