import 'package:flutter/material.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import 'engine.dart';
import '../finance/presentation/validation.dart';

class Calculators extends StatefulWidget {
  final String currency;
  final int mode;
  final ValueChanged<int> onMode;
  const Calculators({
    super.key,
    required this.currency,
    required this.mode,
    required this.onMode,
  });
  @override
  State<Calculators> createState() => _CalculatorsState();
}

class _CalculatorsState extends State<Calculators> {
  final form = GlobalKey<FormState>();
  final inputs = <String, TextEditingController>{};
  int get mode => widget.mode;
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

  String formatted(int cents) => money(cents, widget.currency);
  @override
  void didUpdateWidget(Calculators oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currency != widget.currency || oldWidget.mode != mode)
      reset();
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
    if (!form.currentState!.validate()) return;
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
            S.optionA: formatted(a.round()),
            S.optionB: formatted(b.round()),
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
            S.finalPrice: formatted(finalPrice),
            S.saved: formatted(
              (bulk ? price * count(S.take) : price) - finalPrice,
            ),
          };
        case 2:
          final cash = cents(S.cash);
          final total = cost(count(S.parts), cents(S.partPrice));
          if (cash <= 0) throw ArgumentError();
          result = {
            S.financed: formatted(total),
            S.difference: formatted(total - cash),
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
            S.first: formatted(v.first),
            S.lastPart: formatted(v.last),
            S.total: formatted(v.total),
          };
      }
    } on ArgumentError {
      error = S.invalid;
    }
    setState(() {});
  }

  String? inputError(String name, String text) {
    if (name == S.count || name == S.take) return InputRules.integer(text);
    if (name == S.payFor) {
      return InputRules.integer(text, max: int.tryParse(raw(S.take)));
    }
    if (name == S.parts || name == S.months) {
      return InputRules.integer(text, min: 2, max: 120);
    }
    if (name == S.discount || name == S.second || name == S.rate) {
      return InputRules.percentage(text);
    }
    if (name == S.pack) {
      final size = double.tryParse(text.replaceAll(',', '.'));
      return size == null || !size.isFinite || size <= 0 ? S.invalidSize : null;
    }
    if (name == S.down) {
      final price = parseCents(raw(S.amount));
      final down = parseCents(text);
      if (price != null && down != null && down >= price) return S.invalidDown;
    }
    return InputRules.amount(
      text,
      allowZero: name == S.down || name == S.charges,
    );
  }

  Widget input(String name, [String suffix = '']) => field(
    name,
    inputs.putIfAbsent(
      name + suffix,
      () => TextEditingController(text: name == S.count ? '1' : ''),
    ),
    currency:
        [
          S.price,
          S.amount,
          S.cash,
          S.partPrice,
          S.down,
          S.charges,
        ].contains(name)
        ? widget.currency
        : null,
    number: true,
    integer: [S.count, S.take, S.payFor, S.parts, S.months].contains(name),
    required: ![S.down, S.charges, S.second].contains(name),
    validate: (text) => inputError(name, text),
    onChanged: (_) {
      if (result.isNotEmpty || error != null) setState(reset);
    },
  );
  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: panel(context, [
      select(S.type, mode, S.modes.asMap(), widget.onMode),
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
      primary(S.calculate, run, accent: true),
      if (error != null) ErrorLabel(error!),
      for (final v in result.entries) pair(v.key, v.value),
    ]),
  );
}
