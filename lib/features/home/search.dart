import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/catalog.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';

class HomeSearch extends StatefulWidget {
  final Ledger book;
  final CartStore carts;
  final TabBarMenu menu;
  final ValueChanged<Occurrence> open;
  final ValueChanged<String> chooseCart;
  final Widget child;
  final VoidCallback? register;
  const HomeSearch({
    super.key,
    required this.book,
    required this.carts,
    required this.menu,
    required this.open,
    required this.chooseCart,
    required this.child,
    this.register,
  });

  @override
  State<HomeSearch> createState() => _HomeSearchState();
}

class _HomeSearchState extends State<HomeSearch> {
  final controller = TextEditingController();
  int limit = 20;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Iterable<Widget> results(String query) sync* {
    final terms = foldText(query).split(RegExp(r'\s+'));
    bool matches(String text) {
      final normalized = foldText(text);
      return terms.every(normalized.contains);
    }

    Widget row(String title, String detail, VoidCallback tap) => itemTile(
      title: AppText(title),
      subtitle: AppText(detail, muted: true),
      onTap: () {
        FocusScope.of(context).unfocus();
        tap();
      },
    );
    final menu = widget.menu;
    final shortcuts = <String, VoidCallback>{
      S.dates: () => menu.onSelect(1),
      S.accounts: () => menu.onSelect(2),
      S.tabs[3]: () => menu.onSelect(3),
      S.tools: () => menu.onSelect(4),
      S.settings: menu.openSettings,
      S.newEntry: menu.newEntry,
      S.newCart: menu.newCart,
    };
    for (final e in shortcuts.entries) {
      if (matches(e.key)) yield row(e.key, S.menu, e.value);
    }
    for (final (labels, group, select) in [
      (S.modes, S.tools, menu.onCalculation),
      (S.views, S.dates, menu.onCalendar),
      (S.filters, S.accounts, menu.onFilter),
    ]) {
      for (final (i, label) in labels.indexed) {
        if (matches('$group $label')) yield row(label, group, () => select(i));
      }
    }
    for (final s in widget.book.series) {
      // Uma ocorrência padrão por série, mais as edições individuais.
      var first = 0;
      while (s.exceptions.containsKey(first)) {
        first++;
      }
      for (final i in [first, ...s.exceptions.keys]) {
        final o = s.at(i);
        if (o == null) continue;
        final b = o.bill;
        final detail = '${shortDate(b.due)} • ${money(b.amount, b.currency)}';
        if (matches(
          [
            b.name,
            b.description,
            b.notes,
            b.bank,
            b.card,
            b.account,
            b.category,
            b.method,
            b.income ? S.incomes : S.expenses,
            detail,
            ...b.attachments.map((a) => a.name),
          ].join(' '),
        )) {
          yield row(b.name, detail, () => widget.open(o));
        }
      }
    }
    for (final cart in widget.carts.carts) {
      if (matches(cart.name)) {
        yield row(cart.name, S.cart, () => widget.chooseCart(cart.id));
      }
      for (final item in cart.items) {
        if (matches(item.name)) {
          yield row(
            item.name,
            '${S.cart} • ${cart.name}',
            () => widget.chooseCart(cart.id),
          );
        }
      }
    }
    for (final (records, label) in [
      (widget.book.cards, S.cards),
      (widget.book.accounts, S.bankAccount),
    ]) {
      for (final record in records) {
        final name = record['name'] as String;
        final detail = [
          label,
          record['bank'],
          record['brand'],
          record['type'],
          record['last'],
        ].whereType<String>().where((v) => v.isNotEmpty).join(' • ');
        if (matches('$name $detail')) {
          yield row(
            name,
            detail,
            () => sheet(context, title: name, child: AppText(detail)),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.carts,
    builder: (context, _) {
      final query = controller.text.trim();
      final hits = query.isEmpty
          ? <Widget>[]
          : results(query).take(limit + 1).toList();
      return ResultsView(
        header: Column(
          children: [
            if (query.isEmpty && widget.register != null)
              Padding(
                padding: Pad.listItem,
                child: _CloudInvite(widget.register!),
              ),
            Padding(
              padding: Pad.tile.copyWith(top: 0, left: 0, right: 0),
              child: TextField(
                controller: controller,
                style: Type.input,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() => limit = 20),
                decoration: InputDecoration(
                  hintText: S.globalSearch,
                  prefixIcon: const Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Mark(Symbols.search),
                  ),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : action(
                          S.clearSearch,
                          Symbols.close,
                          () => setState(controller.clear),
                        ),
                ),
              ),
            ),
          ],
        ),
        content: query.isEmpty
            ? widget.child
            : hits.isEmpty
            ? null
            : Material(
                color: context.surface,
                borderRadius: Corners.panel,
                child: Column(
                  children: [
                    ...hits.take(limit),
                    if (hits.length > limit)
                      textAction(
                        title: S.moreResults,
                        onPressed: () => setState(() => limit += 20),
                      ),
                  ],
                ),
              ),
      );
    },
  );
}

class _CloudInvite extends StatelessWidget {
  final VoidCallback register;
  const _CloudInvite(this.register);

  @override
  Widget build(BuildContext context) => Material(
    color: InkTone.lime,
    borderRadius: Corners.card,
    child: InkWell(
      borderRadius: Corners.card,
      onTap: register,
      child: Padding(
        padding: Pad.panel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: Gap.s,
              children: [
                const Mark(
                  Symbols.cloudUpload,
                  color: InkTone.canvas,
                  size: Gap.wide,
                ),
                Expanded(
                  child: Text(
                    S.cloudTitle,
                    style: Type.heading.copyWith(color: InkTone.canvas),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.s),
            Text(
              S.cloudInvite,
              style: Type.body.copyWith(color: InkTone.canvas),
            ),
            const SizedBox(height: Gap.m),
            DecoratedBox(
              decoration: BoxDecoration(
                color: InkTone.canvas,
                borderRadius: Corners.pill,
              ),
              child: Padding(
                padding: Pad.tile,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Gap.s,
                  children: [
                    Flexible(
                      child: Text(
                        S.createAccount,
                        style: Type.lead.copyWith(color: InkTone.lime),
                      ),
                    ),
                    const Mark(
                      Symbols.next,
                      color: InkTone.lime,
                      size: Dim.sealIcon,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
