import 'package:flutter/material.dart';

import '../../features/finance/domain/money.dart';
import '../foundation.dart';

class CalendarCell extends StatelessWidget {
  final DateTime d, today;
  final bool picked;
  final int count, income, expense;
  final String currency;
  final double height, valueHeight;
  final ValueChanged<DateTime> onSelect;
  const CalendarCell({
    super.key,
    required this.d,
    required this.picked,
    required this.today,
    required this.count,
    required this.income,
    required this.expense,
    required this.currency,
    required this.height,
    required this.valueHeight,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) {
    final isSelected = picked;
    final fill = d == today ? InkTone.blue : null;
    final text = fill != null ? InkTone.canvas : context.ink;
    return Semantics(
      button: true,
      selected: isSelected,
      label: MaterialLocalizations.of(context).formatFullDate(d),
      value: count == 0 ? null : '$count ${S.accounts}',
      child: InkWell(
        enableFeedback: false,
        borderRadius: Corners.field,
        onTap: () => onSelect(d),
        child: SizedBox(
          height: height + valueHeight,
          child: Column(
            children: [
              SizedBox(
                height: height,
                child: Center(
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : Motion.quick,
                    height: height - Gap.s,
                    width: height - Gap.s,
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                      border: isSelected && d != today
                          ? Border.all(
                              color: InkTone.blue,
                              width: Lines.field,
                            )
                          : null,
                    ),
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          '${d.day}',
                          style: Type.body
                              .merge(Type.digits)
                              .copyWith(fontWeight: Weight.bold, color: text),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (expense > 0)
                _Value(
                  money(expense, currency),
                  compactMoney(expense, currency),
                  context.error,
                ),
              if (income > 0)
                _Value(
                  money(income, currency),
                  compactMoney(income, currency),
                  context.success,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  final String label, short;
  final Color color;
  const _Value(this.label, this.short, this.color);
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          short,
          style: Type.digits.copyWith(
            fontSize: TypeSize.mini,
            height: 1,
            fontWeight: Weight.bold,
            color: color.withValues(alpha: Alpha.subdued),
          ),
        ),
      ),
    ),
  );
}
