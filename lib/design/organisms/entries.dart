import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/content.dart';
import '../../features/finance/domain/ledger.dart';
import '../../features/finance/domain/money.dart';
import '../date_formats.dart';

class Entries extends StatelessWidget {
  final String title, empty;
  final List<Occurrence> entries;
  final void Function(Occurrence) onTap;
  final Widget? trailing;
  final Map<String, int> categories;
  const Entries(
    this.title,
    this.entries,
    this.onTap, {
    super.key,
    this.empty = S.empty,
    this.trailing,
    this.categories = const {},
  });
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    Widget row(Occurrence item) {
      final b = item.bill;
      final icon = categories[b.category] ?? S.categories.indexOf(b.category);
      final status = item.status(today);
      final extra = status == Status.partial && item.overdue(today)
          ? ' · ${S.late}'
          : '';
      return InkWell(
        enableFeedback: false,
        onTap: () => onTap(item),
        borderRadius: Corners.field,
        child: Padding(
          padding: Pad.tile,
          child: Row(
            spacing: Gap.s,
            children: [
              CircleAvatar(
                backgroundColor: context.base,
                radius: Dim.avatarRadius,
                child: Mark(
                  icon >= 0
                      ? Symbols.categories[icon]
                      : b.income
                      ? Symbols.income
                      : Symbols.expense,
                  color: context.ink,
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name, style: Type.lead),
                    Text(
                      '${shortDate(b.due)} · ${S.statuses[status.index]}$extra',
                      style: Type.small.copyWith(
                        color: item.overdue(today)
                            ? context.error
                            : context.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                flex: 2,
                child: digits(
                  '${b.income ? "+" : "−"} ${money(b.amount, b.currency)}',
                  color: b.income ? context.success : context.ink,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return panel(context, [
      heading(title, trailing),
      if (entries.isEmpty) label(context, empty),
      for (final item in entries) row(item),
    ]);
  }
}
