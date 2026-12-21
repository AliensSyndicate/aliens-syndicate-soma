import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/animated_items.dart';
import '../molecules/content.dart';
import '../molecules/seal.dart';
import '../../features/finance/domain/ledger.dart';
import '../../features/finance/domain/money.dart';
import '../date_formats.dart';

class Entries extends StatelessWidget {
  final String title, empty;
  final List<Occurrence> entries;
  final void Function(Occurrence) onTap;
  final Widget? trailing;
  final bool showDate;
  // Lista de cadastros: mostra o registro base, sem data nem status.
  final bool registry;
  // Texto do selo dos itens já concluídos que continuam na lista.
  final String? doneSeal;
  // Com este callback, a bolinha à esquerda conclui o lançamento.
  final Future<void> Function(Occurrence)? onComplete;
  // Com este, a bolinha de um lançamento concluído o reabre.
  final Future<void> Function(Occurrence)? onReopen;
  const Entries(
    this.title,
    this.entries,
    this.onTap, {
    super.key,
    this.empty = S.empty,
    this.trailing,
    this.showDate = true,
    this.registry = false,
    this.doneSeal,
    this.onComplete,
    this.onReopen,
  });
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty || trailing != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.s),
            child: heading(title, trailing),
          ),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Gap.s),
            child: label(context, empty),
          ),
        AnimatedItems([
          for (final item in entries)
            AnimatedItem(
              item.id,
              _EntryTile(
                key: ValueKey(item.id),
                item: item,
                today: today,
                showDate: showDate,
                registry: registry,
                doneSeal: doneSeal,
                onTap: onTap,
                onComplete: onComplete,
                onReopen: onReopen,
              ),
            ),
        ]),
      ],
    );
  }
}

class _EntryTile extends StatefulWidget {
  final Occurrence item;
  final DateTime today;
  final bool showDate, registry;
  final String? doneSeal;
  final void Function(Occurrence) onTap;
  final Future<void> Function(Occurrence)? onComplete, onReopen;
  const _EntryTile({
    super.key,
    required this.item,
    required this.today,
    required this.showDate,
    required this.registry,
    required this.doneSeal,
    required this.onTap,
    required this.onComplete,
    required this.onReopen,
  });

  @override
  State<_EntryTile> createState() => _EntryTileState();
}

enum _Stage { idle, marked, fading }

class _EntryTileState extends State<_EntryTile> {
  _Stage stage = _Stage.idle;

  Occurrence get item => widget.item;
  DateTime get today => widget.today;

  // Marca a bolinha, espera meio segundo e conclui. O card só some se já
  // venceu; o adiantado continua na lista.
  Future<void> complete() async {
    if (stage != _Stage.idle) return;
    setState(() => stage = _Stage.marked);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (!early) {
      setState(() => stage = _Stage.fading);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
    }
    await widget.onComplete!(item);
    if (mounted) setState(() => stage = _Stage.idle);
  }

  // Desmarca a bolinha e reabre. Fora da lista de planejados, o card some.
  Future<void> reopen() async {
    if (stage != _Stage.idle) return;
    setState(() => stage = _Stage.marked);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    if (widget.doneSeal == null) {
      setState(() => stage = _Stage.fading);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
    }
    await widget.onReopen!(item);
    if (mounted) setState(() => stage = _Stage.idle);
  }

  bool get early {
    final due = item.bill.due;
    return DateTime(
      due.year,
      due.month,
      due.day,
    ).isAfter(DateTime(today.year, today.month, today.day));
  }

  Color _statusColor(BuildContext context, Status status) {
    if (item.overdue(today)) return context.error;
    return switch (status) {
      Status.paid || Status.received => context.success,
      Status.partial => InkTone.blue,
      _ => context.warning,
    };
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.registry ? item.series.base : item.bill;
    final status = item.status(today);
    final tone = b.income ? context.success : context.error;
    final overdue = item.overdue(today);
    final days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(b.due.year, b.due.month, b.due.day)).inDays;
    final late = 'há $days ${days == 1 ? 'dia' : 'dias'}';
    final statusLabel = widget.doneSeal != null && item.remaining == 0
        ? widget.doneSeal!
        : !overdue
        ? S.statuses[status.index]
        : status == Status.partial
        ? '${S.statuses[status.index]} · atrasado $late'
        : '${S.statuses[Status.overdue.index]} $late';
    return AnimatedOpacity(
      opacity: stage == _Stage.fading ? 0 : 1,
      duration: const Duration(milliseconds: 300),
      child: Material(
        color: context.surface,
        borderRadius: Corners.panel,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          enableFeedback: false,
          onTap: () => widget.onTap(item),
          child: Padding(
            padding: Pad.tile,
            child: Row(
              spacing: Gap.s,
              children: [
                if (widget.onComplete != null || widget.onReopen != null)
                  Padding(
                    padding: const EdgeInsets.only(left: Gap.xs, right: Gap.s),
                    child: _check(context, tone),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Gap.xs,
                    children: [
                      Row(
                        spacing: Gap.s,
                        children: [
                          Expanded(child: Text(b.name, style: Type.lead)),
                          Flexible(
                            child: digits(
                              money(b.amount, b.currency),
                              style: Type.lead.copyWith(
                                fontSize: TypeSize.lead - 2,
                              ),
                              color: tone,
                            ),
                          ),
                        ],
                      ),
                      if (widget.registry)
                        Text(
                          recurrenceText(item.series),
                          style: Type.small.copyWith(color: context.secondary),
                        )
                      else if (widget.showDate || overdue)
                        Text(
                          relativeDate(b.due, today),
                          style: Type.small.copyWith(
                            color: overdue ? context.error : context.secondary,
                          ),
                        ),
                      Wrap(
                        spacing: Gap.xs,
                        runSpacing: Gap.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconSeal(
                            b.income
                                ? Symbols.entryIncome
                                : Symbols.entryExpense,
                            tone,
                            b.income ? S.income : S.expense,
                          ),
                          if (b.reminder != null)
                            IconSeal(
                              Symbols.reminder,
                              InkTone.blue,
                              S.reminder,
                            ),
                          if (!widget.registry)
                            Seal(statusLabel, _statusColor(context, status)),
                          if (!widget.registry &&
                              widget.doneSeal != null &&
                              item.remaining == 0 &&
                              early)
                            Seal(
                              b.income ? S.receivedEarly : S.paidEarly,
                              InkTone.blue,
                            ),
                          if (b.category.isNotEmpty)
                            Seal(b.category, categoryColor(b.category)),
                        ],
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

  Widget _check(BuildContext context, Color tone) {
    final done = item.remaining == 0;
    final marked = stage != _Stage.idle;
    final filled = done && !marked;
    return Tooltip(
      message: done ? S.undo : S.conclude,
      child: InkWell(
        customBorder: const CircleBorder(),
        enableFeedback: false,
        onTap: done
            ? (widget.onReopen == null ? null : reopen)
            : (widget.onComplete == null ? null : complete),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled
                ? context.fillOf(tone)
                : marked && !done
                ? context.ink
                : null,
            border: filled
                ? null
                : Border.all(
                    color: marked ? context.ink : context.elementSecondary,
                    width: Lines.field,
                  ),
          ),
          child: filled
              ? const Mark(Symbols.check, color: InkTone.canvas, size: 16)
              : null,
        ),
      ),
    );
  }
}
