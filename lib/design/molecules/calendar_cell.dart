import 'package:flutter/material.dart';

import '../foundation.dart';

class CalendarCell extends StatelessWidget {
  final DateTime d, selected, today;
  final int count;
  final bool overdue;
  final Set<bool> markers;
  final double height;
  final ValueChanged<DateTime> onSelect;
  const CalendarCell({
    super.key,
    required this.d,
    required this.selected,
    required this.today,
    required this.count,
    required this.overdue,
    required this.markers,
    required this.height,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) {
    final isSelected = d == selected;
    final outside = d.month != selected.month;

    final text = isSelected
        ? InkTone.canvas
        : outside
        ? context.secondary
        : context.ink;
    return Semantics(
      button: true,
      selected: isSelected,
      label: MaterialLocalizations.of(context).formatFullDate(d),
      value: count == 0 ? null : '$count ${S.accounts}',
      child: InkWell(
        enableFeedback: false,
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
              color: isSelected ? InkTone.lilac : null,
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
                if (count > 0)
                  Positioned(
                    bottom: Gap.xs,
                    child: Row(
                      spacing: Gap.xs,
                      children: [
                        for (final income in markers)
                          StatusMark(
                            round: income,
                            color: overdue && !isSelected
                                ? context.error
                                : text,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
