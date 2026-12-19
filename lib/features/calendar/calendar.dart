import 'dart:math';

import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';

DateTime weekStart(DateTime d) => addDays(d, -(d.weekday % 7));
DateTime moveDate(DateTime d, int mode, int delta) => switch (mode) {
  0 => addDays(d, delta),
  1 => addDays(d, delta * 7),
  _ => addMonths(d, delta),
};

class Calendar extends StatelessWidget {
  final DateTime selected;
  final Ledger book;
  final ValueChanged<DateTime> onSelect;
  final int mode;
  final ValueChanged<int>? onMode;
  const Calendar(
    this.book,
    this.selected,
    this.onSelect, {
    super.key,
    this.mode = 2,
    this.onMode,
  });
  @override
  Widget build(BuildContext context) {
    final first = mode == 2 ? weekStart(month(selected)) : weekStart(selected);
    final weeks = mode == 1
        ? 1
        : ((DateTime(selected.year, selected.month + 1, 0).day +
                      month(selected).weekday % 7) /
                  7)
              .ceil();
    final today = day(DateTime.now());
    final marks = <DateTime, List<Occurrence>>{};
    for (final o in book.range(first, addDays(first, weeks * 7))) {
      (marks[o.bill.due] ??= []).add(o);
    }
    final height = max(
      Dim.cell,
      MediaQuery.textScalerOf(context).scale(TypeSize.body) + Gap.xxl,
    );
    Widget cell(DateTime d) {
      final items = marks[d] ?? [];
      return Expanded(
        child: CalendarCell(
          d: d,
          selected: selected,
          today: today,
          count: items.length,
          overdue: items.any((o) => o.overdue(today)),
          markers: items.map((o) => o.bill.income).toSet(),
          height: height,
          onSelect: onSelect,
        ),
      );
    }

    return panel(context, [
      if (onMode != null) picker(S.views, mode, onMode!),
      Row(
        children: [
          Expanded(
            child: InkWell(
              enableFeedback: false,
              onTap: () async {
                final date = await pickDate(context, selected);
                if (date != null) onSelect(date);
              },
              child: AppText(
                mode == 0 ? shortDate(selected) : monthName(selected),
                style: Type.heading,
              ),
            ),
          ),
          if (selected != today)
            textAction(onPressed: () => onSelect(today), title: S.today),
          action(
            S.previous,
            Symbols.prev,
            () => onSelect(moveDate(selected, mode, -1)),
          ),
          action(
            S.next,
            Symbols.next,
            () => onSelect(moveDate(selected, mode, 1)),
          ),
        ],
      ),
      if (mode != 0) ...[
        Row(
          children: [
            for (final name in S.week)
              Expanded(
                child: Center(
                  child: AppText(name, style: Type.small, muted: true),
                ),
              ),
          ],
        ),
        Column(
          children: [
            for (int w = 0; w < weeks; w++)
              Row(
                children: [
                  for (int i = 0; i < 7; i++) cell(addDays(first, 7 * w + i)),
                ],
              ),
          ],
        ),
      ],
    ], padding: Pad.calendar);
  }
}
