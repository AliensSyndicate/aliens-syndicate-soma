import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../design/ui.dart';
import '../calculators/page.dart';
import '../calculators/simulations.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';

/// Atalhos para o último carrinho e a última simulação de cada calculadora no padrão editorial com imagem.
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
          ?repository
              .recent(mode)
              .where((item) => item.data['inputs'] != null)
              .firstOrNull,
      ];
      if (cart == null && simulations.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.m,
        children: [
          heading(S.resumeTitle),
          if (cart != null)
            PhotoCard(
              image: Symbols.cartImage,
              eyebrow: S.cart,
              title: cart.name,
              description: money(cart.total, currency),
              onTap: () => openCart(cart.id),
            ),
          for (final item in simulations) _simulation(item),
        ],
      );
    },
  );

  Widget _simulation(FinancingSimulation item) {
    final (title, detail) = describeSimulation(item, currency);
    return PhotoCard(
      image: Symbols.calculatorImages[item.mode],
      eyebrow: S.modes[item.mode],
      title: title,
      description: detail,
      onTap: () => openSimulation(item),
    );
  }
}
