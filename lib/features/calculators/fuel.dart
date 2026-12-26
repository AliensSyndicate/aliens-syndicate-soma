import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';
import 'calculations.dart';
import 'copy.dart';
import 'results.dart';

class FuelCalculator extends StatefulWidget {
  static const mode = 4;
  final String currency;
  final ValueChanged<int>? onEntry;
  const FuelCalculator({super.key, required this.currency, this.onEntry});
  @override
  State<FuelCalculator> createState() => _FuelCalculatorState();
}

class _FuelCalculatorState extends State<FuelCalculator> {
  final controllers = {
    for (final key in Fuel.values) key: TextEditingController(),
  };
  // Os dois últimos campos digitados; o terceiro é o calculado.
  final typed = <Fuel>[];
  final revisions = <Fuel, int>{};

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // A máscara monetária lê o valor inicial na montagem do campo.
  void write(Fuel key, String value) {
    if (controllers[key]!.text == value) return;
    controllers[key]!.text = value;
    revisions[key] = (revisions[key] ?? 0) + 1;
  }

  void edit(Fuel key, String value) => setState(() {
    typed.remove(key);
    if (value.isNotEmpty) typed.add(key);
    if (typed.length > 2) typed.removeAt(0);
    solve(key);
  });

  void solve(Fuel edited) {
    int? read(Fuel key) {
      if (!typed.contains(key)) return null;
      final text = controllers[key]!.text;
      return key == Fuel.quantity ? parseQuantity(text) : parseCents(text);
    }

    for (final key in Fuel.values) {
      // Não reescreve o campo em digitação.
      if (typed.contains(key) || key == edited) continue;
      final v = solveFuel(
        key,
        price: read(Fuel.price),
        quantity: read(Fuel.quantity),
        total: read(Fuel.total),
      );
      write(
        key,
        v == null
            ? ''
            : key == Fuel.quantity
            ? number(v / 1000, 3)
            : decimal(v),
      );
    }
  }

  Widget input(Fuel key) {
    final quantity = key == Fuel.quantity;
    return KeyedSubtree(
      key: ValueKey((key, revisions[key])),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          field(
            switch (key) {
              Fuel.price => Copy.unitPrice,
              Fuel.quantity => S.quantity,
              Fuel.total => Copy.finalPrice,
            },
            controllers[key]!,
            number: true,
            currency: quantity ? null : widget.currency,
            formatters: quantity
                ? [
                    TextInputFormatter.withFunction(
                      (old, next) =>
                          RegExp(r'^\d{0,5}([.,]\d{0,3})?$').hasMatch(next.text)
                          ? next
                          : old,
                    ),
                  ]
                : null,
            onChanged: (value) => edit(key, value),
          ),
          if (!typed.contains(key) && controllers[key]!.text.isNotEmpty)
            const Text(Copy.auto, style: Type.small),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = parseCents(controllers[Fuel.total]!.text) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.m,
      children: [
        const Text(Copy.fuelPrompt, style: Type.small),
        for (final key in Fuel.values) input(key),
        if (widget.onEntry != null)
          SaveButton(
            label: Copy.addToEntries,
            onPressed: total > 0
                ? () {
                    FocusScope.of(context).unfocus();
                    widget.onEntry!(total);
                  }
                : null,
          ),
        boxAction(
          title: Copy.clear,
          onPressed: () {
            FocusScope.of(context).unfocus();
            setState(() {
              typed.clear();
              for (final key in Fuel.values) {
                write(key, '');
              }
            });
          },
          color: context.error,
        ),
      ],
    );
  }
}
