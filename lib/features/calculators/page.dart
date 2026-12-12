import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'engine.dart';

class Calculators extends StatefulWidget {
  const Calculators({super.key});
  @override
  State<Calculators> createState() => _CalculatorsState();
}

class _CalculatorsState extends State<Calculators> {
  final inputs = <String, TextEditingController>{};
  int mode = 0;
  String promo = S.promoTypes.first, unit = S.units.first, system = '';
  Map<String, String> result = {};
  String? error;
  @override
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  String raw(String k) => inputs[k]?.text.trim() ?? '';
  int cents(String k, {bool optional = false}) => optional && raw(k).isEmpty
      ? 0
      : parseCents(raw(k)) ?? (throw ArgumentError());
  int count(String k) => int.tryParse(raw(k)) ?? (throw ArgumentError());
  double per(String k) => unitCost(
    cents(S.price + k),
    double.tryParse(raw(S.pack + k).replaceAll(',', '.')) ?? 0,
    count(S.count + k),
  );
  void reset() {
    error = null;
    result = {};
  }

  void run() {
    reset();
    try {
      switch (mode) {
        case 0:
          final a = per(S.optionA), b = per(S.optionB);
          result = {
            S.best: a == b
                ? S.tie
                : a < b
                ? S.optionA
                : S.optionB,
            S.optionA: money(a.round()),
            S.optionB: money(b.round()),
          };
        case 1:
          final price = cents(S.amount);
          final bulk = promo == S.promoTypes.last;
          final finalPrice = bulk
              ? bundle(price, count(S.take), count(S.payFor))
              : discount(
                  price,
                  cents(S.discount),
                  cents(S.second, optional: true),
                );
          result = {
            S.finalPrice: money(finalPrice),
            S.saved: money((bulk ? price * count(S.take) : price) - finalPrice),
          };
        case 2:
          final cash = cents(S.cash);
          final total = cost(count(S.parts), cents(S.partPrice));
          if (cash <= 0) throw ArgumentError();
          result = {
            S.financed: money(total),
            S.difference: money(total - cash),
            '%': '${decimal(((total - cash) * 10000 / cash).round())}%',
          };
        case 3:
          if (system.isEmpty) throw ArgumentError();
          final v = finance(
            amount: cents(S.amount),
            down: cents(S.down, optional: true),
            charges: cents(S.charges, optional: true),
            months: count(S.months),
            rate: cents(S.rate),
            sac: system == S.systems.last,
          );
          result = {
            S.first: money(v.first),
            S.lastPart: money(v.last),
            S.total: money(v.total),
          };
      }
    } on ArgumentError {
      error = S.invalid;
    }
    setState(() {});
  }

  Widget input(String name, [String suffix = '']) => field(
    name,
    inputs.putIfAbsent(
      name + suffix,
      () => TextEditingController(text: name == S.count ? '1' : ''),
    ),
    number: true,
    onChanged: (_) {
      if (result.isNotEmpty || error != null) setState(reset);
    },
  );
  @override
  Widget build(BuildContext context) => panel(context, [
    select(
      S.type,
      mode,
      S.modes.asMap(),
      (i) => setState(() {
        mode = i;
        reset();
      }),
    ),
    if (mode == 0) ...[
      select(
        S.unit,
        unit,
        choices(S.units),
        (s) => setState(() {
          unit = s;
          reset();
        }),
      ),
      for (final k in [S.optionA, S.optionB])
        Column(
          spacing: Gap.s,
          children: [
            heading(k),
            input(S.price, k),
            input(S.count, k),
            input(S.pack, k),
          ],
        ),
    ],
    if (mode == 1) ...[
      select(
        S.type,
        promo,
        choices(S.promoTypes),
        (s) => setState(() {
          promo = s;
          reset();
        }),
      ),
      input(S.amount),
      if (promo == S.promoTypes.first) ...[
        input(S.discount),
        input(S.second),
      ] else ...[
        input(S.take),
        input(S.payFor),
      ],
    ],
    if (mode == 2) ...[input(S.cash), input(S.parts), input(S.partPrice)],
    if (mode == 3) ...[
      select(
        S.system,
        system,
        {'': S.system, ...choices(S.systems)},
        (s) => setState(() {
          system = s;
          reset();
        }),
      ),
      input(S.amount),
      input(S.down),
      input(S.months),
      input(S.rate),
      input(S.charges),
    ],
    primary(S.calculate, run),
    if (error != null) Text(error!, style: TextStyle(color: context.error)),
    for (final v in result.entries) pair(v.key, v.value),
  ]);
}
