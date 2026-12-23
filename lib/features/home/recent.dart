import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../design/ui.dart';
import '../calculators/page.dart';
import '../calculators/simulations.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';

/// Atalhos para o último carrinho e a última simulação de cada calculadora.
class RecentShortcuts extends StatelessWidget {
  final CartStore carts;
  final Box<String> box;
  final String currency;
  final ValueChanged<String> openCart;
  final ValueChanged<FinancingSimulation> openSimulation;
  const RecentShortcuts({
    super.key,
    required this.carts,
    required this.box,
    required this.currency,
    required this.openCart,
    required this.openSimulation,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([carts, box.listenable()]),
    builder: (context, _) {
      final cart = carts.carts.lastOrNull;
      final repository = FinancingSimulationRepository(box, currency);
      final simulations = [
        for (final mode in S.modes.asMap().keys)
          // Registro incompleto não pode derrubar a tela inicial.
          ?repository
              .recent(mode)
              .where((item) => item.data['inputs'] != null)
              .firstOrNull,
      ];
      if (cart == null && simulations.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.s,
        children: [
          Padding(padding: Pad.heading, child: heading(S.resumeTitle)),
          if (cart != null)
            _Shortcut(
              art: const Mark(
                Symbols.cart,
                color: InkTone.red,
                size: Dim.shortcutArt,
              ),
              kind: S.cart,
              title: cart.name,
              detail: money(cart.total, currency),
              onTap: () => openCart(cart.id),
            ),
          for (final item in simulations) _simulation(item),
        ],
      );
    },
  );

  Widget _simulation(FinancingSimulation item) {
    final (title, detail) = describeSimulation(item, currency);
    return _Shortcut(
      art: SvgPicture.asset(
        Symbols.calculatorMarks[item.mode],
        width: Dim.shortcutArt,
        height: Dim.shortcutArt,
        excludeFromSemantics: true,
      ),
      kind: S.modes[item.mode],
      title: title,
      detail: detail,
      onTap: () => openSimulation(item),
    );
  }
}

class _Shortcut extends StatelessWidget {
  final Widget art;
  final String kind, title, detail;
  final VoidCallback onTap;
  const _Shortcut({
    required this.art,
    required this.kind,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Type.small.copyWith(color: context.secondary);
    return Semantics(
      button: true,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.card,
          side: BorderSide(color: context.elementSecondary, width: Lines.field),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          enableFeedback: false,
          child: Padding(
            padding: Pad.panel,
            child: Row(
              spacing: Gap.l,
              children: [
                art,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Gap.xs,
                    children: [
                      Text(kind, style: muted),
                      Text(title, style: Type.lead),
                      Text(detail, style: muted),
                    ],
                  ),
                ),
                const Mark(Symbols.next, color: InkTone.inputArrow),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
