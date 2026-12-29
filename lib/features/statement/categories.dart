import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import 'statement.dart';

const _fallback = 'Outros';
const _title = 'Gastos';

String _categoryName(Occurrence item) =>
    item.bill.category.isEmpty ? _fallback : item.bill.category;

/// Despesas de [rows] agrupadas por categoria, da maior para a menor.
List<(String, List<Occurrence>)> expensesByCategory(List<Occurrence> rows) {
  final groups = <String, List<Occurrence>>{};
  for (final item in rows) {
    if (!item.bill.income) (groups[_categoryName(item)] ??= []).add(item);
  }
  return [for (final e in groups.entries) (e.key, e.value)]
    ..sort((a, b) => _total(b.$2).compareTo(_total(a.$2)));
}

int _total(List<Occurrence> items) =>
    items.fold(0, (sum, item) => sum + item.bill.amount);

/// Card com o pago e o total das categorias com mais despesa.
class CategorySummary extends StatelessWidget {
  static const limit = 5;
  final List<(String, List<Occurrence>)> groups;
  final String currency;
  final VoidCallback onOpen;
  const CategorySummary(this.groups, this.currency, this.onOpen, {super.key});

  @override
  Widget build(BuildContext context) => _Panel(
    onTap: onOpen,
    child: Padding(
      padding: Pad.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.l,
        children: [
          const Text(_title, style: Type.lead),
          for (final (name, items) in groups.take(limit))
            _CategoryTotal(name, items, currency),
        ],
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Panel({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => Material(
    color: context.surface,
    borderRadius: Corners.card,
    clipBehavior: Clip.antiAlias,
    child: InkWell(enableFeedback: false, onTap: onTap, child: child),
  );
}

class _CategoryTotal extends StatelessWidget {
  final String name, currency;
  final List<Occurrence> items;
  const _CategoryTotal(this.name, this.items, this.currency);

  @override
  Widget build(BuildContext context) {
    final total = _total(items);
    final paid = items.fold(0, (sum, item) => sum + item.paid);
    final color = categoryColor(name);
    return Row(
      spacing: Gap.m,
      children: [
        Container(
          padding: Pad.tile,
          decoration: BoxDecoration(color: color, borderRadius: Corners.field),
          child: Mark(
            categoryGlyph(name) ?? categoryGlyph(_fallback)!,
            color:
                ThemeData.estimateBrightnessForColor(color) == Brightness.light
                ? InkTone.forest
                : InkTone.white,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Gap.s,
            children: [
              Row(
                spacing: Gap.s,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: Type.body.copyWith(fontWeight: Weight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${money(paid, currency)} / ${money(total, currency)}',
                    style: Type.small.merge(Type.digits),
                  ),
                ],
              ),
              LinearProgressIndicator(
                value: total == 0 ? 0 : paid / total,
                minHeight: Dim.chart,
                borderRadius: Corners.pill,
                color: color,
                backgroundColor: context.elementSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tela com todas as categorias de despesa do período, da maior para a menor.
class ExpensesPage extends StatelessWidget {
  final String currency;
  final List<Occurrence> rows;
  final ValueChanged<String> onOpen;
  const ExpensesPage(this.rows, this.currency, this.onOpen, {super.key});

  @override
  Widget build(BuildContext context) => _Page(
    _title,
    spacing: Gap.s,
    children: [
      for (final (name, items) in expensesByCategory(rows))
        _Panel(
          onTap: () => onOpen(name),
          child: Padding(
            padding: Pad.panel,
            child: _CategoryTotal(name, items, currency),
          ),
        ),
    ],
  );
}

/// Tela com os lançamentos de uma categoria no período.
class CategoryDetail extends StatelessWidget {
  final String name, currency;
  final List<Occurrence> rows;
  const CategoryDetail(this.name, this.rows, this.currency, {super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final item in rows)
        if (!item.bill.income && _categoryName(item) == name) item,
    ];
    final today = DateTime.now();
    return _Page(
      name,
      spacing: Gap.m,
      children: [
        if (items.isNotEmpty) ...[
          _CategoryTotal(name, items, currency),
          Column(
            children: [
              for (final (index, item) in items.indexed)
                RowCard(
                  first: index == 0,
                  last: index == items.length - 1,
                  onTap: null,
                  child: ResumoRow(item, today, showDate: true),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Page extends StatelessWidget {
  final String title;
  final double spacing;
  final List<Widget> children;
  const _Page(this.title, {required this.spacing, required this.children});

  @override
  Widget build(BuildContext context) => PageFrame(
    header: Padding(
      padding: Pad.sheetHeader,
      child: Row(
        children: [
          closeAction(onPressed: () => Navigator.pop(context)),
          Expanded(child: Text(title, style: Type.heading)),
        ],
      ),
    ),
    child: children.isEmpty
        ? const EmptyState()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing,
            children: children,
          ),
  );
}
