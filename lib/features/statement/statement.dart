import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import 'categories.dart';

/// Lançamentos do período [start, end) agrupados por vencimento, com totais e busca.
class Resumo extends StatefulWidget {
  final Ledger book;
  final DateTime start, end;
  final String currency;
  final ValueChanged<Occurrence> onOpen;
  final Widget navigation;
  final VoidCallback onCategories;
  const Resumo(
    this.book,
    this.start,
    this.end,
    this.currency,
    this.onOpen, {
    super.key,
    required this.navigation,
    required this.onCategories,
  });

  @override
  State<Resumo> createState() => _ResumoState();
}

class _ResumoState extends State<Resumo> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // Busca pelo nome ou pelo valor, com ou sem formatação (ex.: "1500" acha "R$ 1.500,00").
  bool matches(Occurrence item, String query) {
    final b = item.bill;
    if (b.name.toLowerCase().contains(query)) return true;
    final text = money(b.amount, b.currency).toLowerCase();
    if (text.contains(query)) return true;
    final digits = query.replaceAll(RegExp(r'\D'), '');
    return digits.isNotEmpty &&
        text.replaceAll(RegExp(r'\D'), '').contains(digits);
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.currency;
    final rows = widget.book.range(
      widget.start,
      widget.end,
      currency: currency,
    );
    final today = DateTime.now();
    var entered = 0, left = 0;
    for (final item in rows) {
      final bill = item.bill;
      if (bill.income) {
        entered += bill.amount;
      } else {
        left += bill.amount;
      }
    }
    final balance = entered - left;
    final categories = expensesByCategory(rows);
    final query = controller.text.trim().toLowerCase();
    final groups = <DateTime, List<Occurrence>>{};
    for (final item in rows) {
      if (query.isNotEmpty && !matches(item, query)) continue;
      (groups[day(item.bill.due)] ??= []).add(item);
    }
    // Hoje e dias anteriores primeiro, depois os vencimentos futuros.
    final cutoff = day(today);
    final dates = groups.keys.toList()
      ..sort((a, b) {
        if (a.isAfter(cutoff) != b.isAfter(cutoff)) {
          return a.isAfter(cutoff) ? 1 : -1;
        }
        return b.compareTo(a);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.m,
      children: [
        SearchField(
          hint: S.globalSearch,
          controller: controller,
          onChanged: (_) => setState(() {}),
        ),
        widget.navigation,
        if (rows.isNotEmpty)
          Column(
            spacing: Gap.s,
            children: [
              Row(
                spacing: Gap.s,
                children: [
                  _StatCard(
                    S.incomes,
                    money(entered, currency),
                    context.success,
                  ),
                  _StatCard(S.expenses, money(left, currency), context.error),
                ],
              ),
              Row(
                spacing: Gap.s,
                children: [
                  _StatCard(
                    S.balanceShort,
                    money(balance.abs(), currency),
                    balance < 0 ? context.error : context.ink,
                  ),
                  _StatCard(S.monthEntries, '${rows.length}', context.ink),
                ],
              ),
            ],
          ),
        if (categories.isNotEmpty)
          CategorySummary(categories, currency, widget.onCategories),
        if (rows.isEmpty)
          const Expanded(child: EmptyState())
        else if (groups.isEmpty)
          const EmptyState()
        else
          for (final date in dates) ...[
            Padding(
              padding: const EdgeInsets.only(top: Gap.s),
              child: heading(relativeDate(date, today)),
            ),
            ListCard([
              for (final (index, item) in groups[date]!.indexed)
                RowCard(
                  first: index == 0,
                  last: index == groups[date]!.length - 1,
                  onTap: () => widget.onOpen(item),
                  child: ResumoRow(item, today, showChevron: true),
                ),
            ]),
          ],
      ],
    );
  }
}

/// Navegação de período: seta, título tocável (abre a escolha de data) e seta.
class PeriodNav extends StatelessWidget {
  final String label;
  final VoidCallback onPrevious, onNext;
  final VoidCallback? onTitle;
  const PeriodNav({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
    this.onTitle,
  });

  @override
  Widget build(BuildContext context) {
    Widget arrow(String tooltip, Glyph icon, VoidCallback onPressed) => Tooltip(
      message: tooltip,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.square(Dim.tap),
          padding: EdgeInsets.zero,
        ),
        onPressed: onPressed,
        child: Mark(icon, color: IconTheme.of(context).color),
      ),
    );
    return Row(
      spacing: Gap.s,
      children: [
        arrow(S.previous, Symbols.prev, onPrevious),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, Dim.tap),
              padding: const EdgeInsets.symmetric(horizontal: Gap.s),
            ),
            onPressed: onTitle,
            child: Text(
              label,
              key: const ValueKey('periodo'),
              textAlign: TextAlign.center,
              style: Type.body.copyWith(
                color: DefaultTextStyle.of(context).style.color,
                fontWeight: Weight.bold,
              ),
            ),
          ),
        ),
        arrow(S.next, Symbols.next, onNext),
      ],
    );
  }
}

// Cartão de resumo do mês, com a mesma borda dos itens da lista.
class _StatCard extends StatelessWidget {
  final String title, value;
  final Color color;
  const _StatCard(this.title, this.value, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(Gap.l),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: Corners.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label(context, title),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Type.lead.merge(Type.digits).copyWith(color: color),
            ),
          ),
        ],
      ),
    ),
  );
}

class ResumoRow extends StatelessWidget {
  final Occurrence item;
  final DateTime today;
  // Fora da lista agrupada por dia, a linha mostra o próprio vencimento.
  final bool showDate;
  final bool showChevron;
  const ResumoRow(
    this.item,
    this.today, {
    super.key,
    this.showDate = false,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final b = item.bill;
    final color = b.income ? context.success : context.error;
    final prefix = b.income ? '+ ' : '';
    final overdue = item.overdue(today);
    final status = item.status(today);
    final glyph =
        categoryGlyph(b.category) ??
        (b.income ? Symbols.income : Symbols.expense);
    return Row(
      spacing: Gap.m,
      children: [
        CategoryAvatar(
          glyph: glyph,
          category: b.category,
          badge: overdue
              ? const IconBadge(
                  Symbols.reminder,
                  color: InkTone.yellow,
                  iconColor: InkTone.forest,
                )
              : null,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Gap.xs,
            children: [
              Row(
                spacing: Gap.s,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Gap.xxs,
                      children: [
                        Text(
                          b.name,
                          style: Type.body.copyWith(
                            fontWeight: Weight.semibold,
                            color: context.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (showDate)
                          Text(
                            relativeDate(b.due, today),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Type.small.copyWith(
                              color: overdue
                                  ? context.error
                                  : context.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: Gap.xxs,
                    children: [
                      Text(
                        '$prefix${money(b.amount, b.currency)}',
                        maxLines: 1,
                        style: Type.body
                            .merge(Type.digits)
                            .copyWith(
                              fontWeight: Weight.semibold,
                              color: color,
                            ),
                      ),
                      if (b.category.isNotEmpty)
                        Text(
                          b.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Type.small.copyWith(color: context.secondary),
                        ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: Gap.xs,
                runSpacing: Gap.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (b.reminder != null)
                    IconSeal(Symbols.reminder, context.secondary, S.reminder),
                  if (item.series.frequency == Frequency.installment)
                    IconSeal(
                      Symbols.installment,
                      context.secondary,
                      S.installment,
                    )
                  else if (item.series.frequency != Frequency.once)
                    IconSeal(Symbols.repeat, context.secondary, S.recurring),
                  Seal(
                    S.statuses[(overdue ? Status.overdue : status).index],
                    overdue ? context.error : context.secondary,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showChevron)
          Mark(Symbols.next, color: InkTone.navInactive, size: Dim.chevron),
      ],
    );
  }
}
