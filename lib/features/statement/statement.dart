import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';

/// Lançamentos do mês agrupados por vencimento.
class Resumo extends StatefulWidget {
  final Ledger book;
  final DateTime date;
  final String currency;
  final ValueChanged<DateTime> onSelect;
  const Resumo(this.book, this.date, this.currency, this.onSelect, {super.key});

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
    final book = widget.book, date = widget.date, currency = widget.currency;
    final rows = book.range(month(date), month(date, 1), currency: currency);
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
    final nav = Row(
      children: [
        action(
          S.previous,
          Symbols.prev,
          () => widget.onSelect(addMonths(date, -1)),
        ),
        Expanded(
          child: Text(
            DateFormat("MMMM 'de' yyyy", 'pt_BR').format(date),
            textAlign: TextAlign.center,
            style: Type.body.copyWith(fontWeight: Weight.bold),
          ),
        ),
        action(S.next, Symbols.next, () => widget.onSelect(addMonths(date, 1))),
      ],
    );
    // Sem lançamentos, o estado vazio ocupa a página toda para ficar centralizado.
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: Gap.l),
        child: Stack(
          children: [
            Positioned.fill(child: const Center(child: EmptyState())),
            nav,
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.m,
        children: [
          nav,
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
                    money(balance, currency),
                    context.ink,
                  ),
                  _StatCard(S.monthEntries, '${rows.length}', context.ink),
                ],
              ),
            ],
          ),
          SearchField(
            hint: S.globalSearch,
            controller: controller,
            onChanged: (_) => setState(() {}),
          ),
          if (groups.isEmpty)
            Center(child: label(context, S.empty))
          else
            for (final date in dates) ...[
              Padding(
                padding: const EdgeInsets.only(top: Gap.s),
                child: heading(relativeDate(date, today)),
              ),
              Column(
                children: [
                  for (final (index, item) in groups[date]!.indexed)
                    RowCard(
                      first: index == 0,
                      last: index == groups[date]!.length - 1,
                      onTap: null,
                      child: _ResumoRow(item, today),
                    ),
                ],
              ),
            ],
        ],
      ),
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
        borderRadius: Corners.card,
        border: Border.all(color: context.elementSecondary, width: Lines.field),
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

class _ResumoRow extends StatelessWidget {
  final Occurrence item;
  final DateTime today;
  const _ResumoRow(this.item, this.today);

  @override
  Widget build(BuildContext context) {
    final b = item.bill;
    final color = b.income ? context.success : context.error;
    final overdue = item.overdue(today);
    final status = item.status(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.xs,
      children: [
        Row(
          spacing: Gap.s,
          children: [
            Expanded(
              child: Text(
                b.name,
                style: Type.lead.copyWith(fontSize: TypeSize.lead - 2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              money(b.amount, b.currency),
              style: Type.lead
                  .merge(Type.digits)
                  .copyWith(fontSize: TypeSize.lead - 2, color: color),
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
              IconSeal(Symbols.installment, context.secondary, S.installment)
            else if (item.series.frequency != Frequency.once)
              IconSeal(Symbols.repeat, context.secondary, S.recurring),
            Seal(
              S.statuses[(overdue ? Status.overdue : status).index],
              overdue ? context.error : context.secondary,
            ),
            if (b.category.isNotEmpty) Seal(b.category, context.secondary),
          ],
        ),
      ],
    );
  }
}
