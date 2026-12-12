import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';

String shortDate(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d);
String monthName(DateTime d) =>
    toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'pt_BR').format(d));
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
      final isSelected = d == selected;
      final outside = d.month != selected.month;
      final items = marks[d] ?? [];
      final overdue = items.any((o) => o.overdue(today));
      final text = isSelected
          ? InkTone.black
          : outside
          ? context.secondary
          : context.ink;
      return Expanded(
        child: Semantics(
          button: true,
          selected: isSelected,
          label: MaterialLocalizations.of(context).formatFullDate(d),
          value: items.isEmpty ? null : '${items.length} ${S.accounts}',
          child: InkWell(
            borderRadius: Corners.field,
            onTap: () => onSelect(d),
            child: Center(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : Motion.quick,
                height: height,
                width: height,
                decoration: BoxDecoration(
                  color: isSelected ? InkTone.lime : null,
                  shape: BoxShape.circle,
                  border: d == today && !isSelected
                      ? Border.all(color: context.ink, width: Lines.thin)
                      : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        '${d.day}',
                        style: Type.body
                            .merge(Type.digits)
                            .copyWith(
                              fontWeight: isSelected || d == today
                                  ? Weight.bold
                                  : Weight.medium,
                              color: text,
                            ),
                      ),
                    ),
                    if (items.isNotEmpty)
                      Positioned(
                        bottom: Gap.xs,
                        child: Row(
                          spacing: Gap.xs,
                          children: [
                            for (final income
                                in items.map((o) => o.bill.income).toSet())
                              Container(
                                width: Dim.mark,
                                height: Dim.mark,
                                decoration: BoxDecoration(
                                  color: overdue && !isSelected
                                      ? context.error
                                      : text,
                                  shape: income
                                      ? BoxShape.circle
                                      : BoxShape.rectangle,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return panel(context, [
      if (onMode != null) picker(S.views, mode, onMode!),
      Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () async {
                final date = await pickDate(context, selected);
                if (date != null) onSelect(date);
              },
              child: Text(
                mode == 0 ? shortDate(selected) : monthName(selected),
                style: Type.heading,
              ),
            ),
          ),
          if (selected != today)
            TextButton(
              onPressed: () => onSelect(today),
              child: const Text(S.today),
            ),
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
                  child: Text(
                    name,
                    style: Type.small.copyWith(color: context.secondary),
                  ),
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
    ], padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, Gap.m));
  }
}
