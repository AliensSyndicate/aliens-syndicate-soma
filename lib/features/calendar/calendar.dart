import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';

DateTime weekStart(DateTime d) => addDays(d, -(d.weekday % 7));
DateTime moveDate(DateTime d, int mode, int delta) => switch (mode) {
  0 => addDays(d, delta),
  1 => addDays(d, delta * 7),
  _ => addMonths(d, delta),
};

Future<DateTimeRange?> pickCalendarPeriod(
  BuildContext context,
  Ledger book,
  String currency,
  DateTime selected, {
  DateTime? from,
  DateTime? to,
}) {
  var visibleMonth = month(from ?? selected);
  var tab = 0;
  return sheet<DateTimeRange>(
    context,
    title: S.period,
    child: StatefulBuilder(
      builder: (context, update) {
        void pick(DateTime d) => update(() {
          if (tab == 0) {
            from = d;
            if (to != null && d.isAfter(to!)) to = null;
            tab = 1;
          } else {
            to = d;
            tab = 0;
          }
          if (from != null && to != null && from!.isAfter(to!)) {
            (from, to) = (to, from);
          }
        });
        final start = from, end = to;
        String label(String name, DateTime? date) =>
            date == null ? name : '$name ${shortDate(date)}';
        return stack([
          FilterTabs(
            labels: [label(S.initialDate, start), label(S.finalDate, end)],
            index: tab,
            onChanged: (index) => update(() {
              tab = index;
              final target = index == 0 ? start : end;
              if (target != null) visibleMonth = month(target);
            }),
          ),
          Calendar(
            book,
            visibleMonth,
            currency,
            (d) => update(() => visibleMonth = d),
            showToday: false,
            onPick: pick,
            from: start ?? end,
            to: end ?? start,
          ),
          primary(
            S.confirm,
            start == null || end == null
                ? null
                : () => Navigator.pop(
                    context,
                    DateTimeRange(start: start, end: end),
                  ),
          ),
        ]);
      },
    ),
  );
}

class Calendar extends StatelessWidget {
  final DateTime selected;
  final Ledger book;
  final String currency;
  final ValueChanged<DateTime> onSelect;
  // Toque num dia da grade; sem ele, as setas e o botão Hoje usam onSelect.
  final ValueChanged<DateTime>? onPick;
  final int mode;
  // A navegação de período fica fora da grade, no topo da aba.
  final bool showHeader;
  // Dias escolhidos, do primeiro ao último (inclusive); nulo = nenhum destacado.
  final DateTime? from, to;
  // O botão Hoje fica dentro da grade só na tela Início.
  final bool showToday;
  const Calendar(
    this.book,
    this.selected,
    this.currency,
    this.onSelect, {
    this.onPick,
    super.key,
    this.mode = 2,
    this.showHeader = true,
    this.from,
    this.to,
    this.showToday = true,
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
    final marks = <DateTime, int>{};
    final income = <DateTime, int>{}, expense = <DateTime, int>{};
    for (final o in book.range(
      first,
      addDays(first, weeks * 7),
      currency: currency,
    )) {
      marks.update(o.bill.due, (count) => count + 1, ifAbsent: () => 1);
      (o.bill.income ? income : expense).update(
        o.bill.due,
        (sum) => sum + o.bill.amount,
        ifAbsent: () => o.bill.amount,
      );
    }
    final textScaler = MediaQuery.textScalerOf(context);
    final height = max(Dim.cell, textScaler.scale(TypeSize.body) + Gap.xxl);
    final valueHeight =
        textScaler.scale(TypeSize.mini).ceilToDouble() * 2 + Gap.xs;
    bool visible(DateTime d) => mode == 1 || d.month == selected.month;
    bool picked(DateTime d) =>
        from != null &&
        to != null &&
        !d.isBefore(day(from!)) &&
        !d.isAfter(day(to!));

    Widget cell(DateTime d) {
      if (!visible(d)) return const Spacer();
      return Expanded(
        child: CalendarCell(
          d: d,
          picked: picked(d),
          today: today,
          count: marks[d] ?? 0,
          income: income[d] ?? 0,
          expense: expense[d] ?? 0,
          currency: currency,
          height: height,
          valueHeight: valueHeight,
          onSelect: onPick ?? onSelect,
        ),
      );
    }

    Widget weekRow(DateTime sunday) {
      final days = List.generate(7, (i) => addDays(sunday, i));
      final start = days.indexWhere(visible);
      final past = days.where((d) => visible(d) && d.isBefore(today)).length;
      return Stack(
        alignment: Alignment.topCenter,
        children: [
          if (past > 0)
            Row(
              children: [
                if (start > 0) Spacer(flex: start),
                Expanded(
                  flex: past,
                  child: Container(
                    margin: Pad.calendarPill,
                    height: height - Gap.s,
                    decoration: BoxDecoration(
                      color: InkTone.blue.withValues(alpha: .18),
                      borderRadius: Corners.pill,
                    ),
                  ),
                ),
                if (start + past < 7) Spacer(flex: 7 - start - past),
              ],
            ),
          Row(children: days.map(cell).toList()),
        ],
      );
    }

    return Container(
      padding: Pad.calendar,
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: Corners.card,
        border: Border.all(color: context.elementSecondary, width: Lines.field),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHeader)
            Row(
              children: [
                action(
                  S.previous,
                  Symbols.prev,
                  () => onSelect(moveDate(selected, mode, -1)),
                ),
                Expanded(
                  child: InkWell(
                    enableFeedback: false,
                    onTap: onPick != null
                        ? null
                        : () async {
                            final date = await pickDate(context, selected);
                            if (date != null) onSelect(date);
                          },
                    child: Text(
                      mode == 0
                          ? shortDate(selected)
                          : DateFormat(
                              "MMMM 'de' yyyy",
                              'pt_BR',
                            ).format(selected),
                      textAlign: TextAlign.center,
                      style: Type.body.copyWith(fontWeight: Weight.bold),
                    ),
                  ),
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: Type.body.copyWith(
                            fontWeight: Weight.bold,
                            color: InkTone.inputArrow,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Gap.s),
            for (int w = 0; w < weeks; w++) weekRow(addDays(first, w * 7)),
          ],
          if (showToday && selected != today)
            textAction(onPressed: () => onSelect(today), title: S.today),
        ],
      ),
    );
  }
}
