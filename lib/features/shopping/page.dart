import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/data/store.dart';
import '../finance/domain/money.dart';
import 'cart.dart';
import 'details.dart';
import 'form.dart';
import 'row.dart';

class Shopping extends StatefulWidget {
  final CartStore carts;
  final Store store;
  final String currency;
  const Shopping(this.carts, this.store, {super.key, required this.currency});
  @override
  State<Shopping> createState() => ShoppingState();
}

class ShoppingState extends State<Shopping> {
  String? selected;
  Cart? get current => widget.carts.find(selected);
  Future<void> selectCart(String id) async {
    final nav = Navigator.of(context);
    nav.popUntil((route) => route.isFirst);
    selected = id;
    await nav.push(
      MaterialPageRoute(
        builder: (_) =>
            CartDetails(widget.carts, widget.store, id, widget.currency),
      ),
    );
    if (selected == id) selected = null;
  }

  Future<void> create() async {
    final cart = await editCart(context, widget.carts, widget.currency);
    if (mounted && cart != null) await selectCart(cart.id);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.carts,
    builder: (context, _) {
      final carts = widget.carts.carts;
      return Column(
        children: [
          Padding(
            padding: Pad.page,
            child: Row(
              children: [
                Expanded(child: AppText(S.tabs[3], style: Type.heading)),
                captionAction(onPressed: create, title: S.create),
              ],
            ),
          ),
          Expanded(
            child: carts.isEmpty
                ? ListView(
                    padding: Pad.page,
                    children: [
                      stack([
                        const AppText(S.noCarts, style: Type.lead),
                        const AppText(S.cartIntro),
                        Theme(
                          data: cartTheme(context),
                          child: SaveButton(
                            label: S.createCart,
                            onPressed: create,
                          ),
                        ),
                      ]),
                    ],
                  )
                : ListView.builder(
                    padding: Pad.page,
                    itemCount: carts.length,

                    itemBuilder: (context, i) {
                      final cart = carts[i];
                      final count = cart.items.length;
                      final total = cart.total;
                      final formattedTotal = money(total, widget.currency);
                      final budget = cart.budget == null
                          ? null
                          : money(cart.budget!, widget.currency);
                      final tone = cart.budget != null && total > cart.budget!
                          ? context.error
                          : context.secondary;
                      return CartRow(
                        index: i,
                        count: carts.length,
                        name: cart.name,
                        detail: Wrap(
                          spacing: Gap.xs,
                          runSpacing: Gap.xs,
                          children: [
                            Seal(
                              formattedTotal,
                              tone,
                              glyph: Symbols.cartTotal,
                              semanticLabel: '${S.total}: $formattedTotal',
                            ),
                            Seal(
                              '$count',
                              tone,
                              glyph: Symbols.bag,
                              semanticLabel:
                                  '$count ${count == 1 ? S.oneItem : S.items}',
                            ),
                            if (budget != null)
                              Seal(
                                budget,
                                tone,
                                glyph: Symbols.wallet,
                                semanticLabel: '${S.budget}: $budget',
                              ),
                          ],
                        ),
                        onTap: () => selectCart(cart.id),
                        actions: const [
                          SizedBox(width: Gap.s),
                          Mark(Symbols.next, color: InkTone.inputArrow),
                        ],
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}
