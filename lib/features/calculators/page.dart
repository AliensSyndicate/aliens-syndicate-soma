import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../design/ui.dart';
import '../finance/domain/money.dart';
import '../shopping/cart.dart';
import 'add_to_cart.dart';
import 'calculations.dart';
import 'copy.dart';
import 'fuel.dart';
import 'results.dart';
import 'simulations.dart';
import 'unit_comparison.dart';

Map<Input, num> parseInputs(Map<Input, String> inputs) => {
  for (final e in inputs.entries)
    e.key: switch (e.key) {
      Input.rate => double.parse(e.value),
      Input.count => int.parse(e.value),
      _ => parseCents(e.value) ?? (throw ArgumentError()),
    },
};

/// Título e resumo de uma simulação salva.
(String, String) describeSimulation(FinancingSimulation item, String currency) {
  if (item.mode == 1) {
    final amount = money(item.data['principalAmount'], currency),
        payment = money(item.data['installmentAmount'], currency);
    final int count = item.data['installmentCount'];
    return (
      item.name ?? Copy.title(amount, count),
      Copy.summary(amount, count, payment),
    );
  }
  final promotion = item.mode == 0;
  final result = compare(parseInputs(item.inputs), promotion: promotion)!;
  final original = money(result.original, currency),
      other = money(result.alternative, currency);
  return (
    promotion ? Copy.offer(original, other) : Copy.options(other, original),
    '${promotion ? Copy.fields[Input.count] : Copy.parts}: ${result.count ?? '-'}',
  );
}

class Calculators extends StatelessWidget {
  final Box<String> box;
  final String currency;
  final int mode;
  final ValueChanged<int> onMode;
  // Permite ao cabeçalho abrir o histórico do formulário.
  final GlobalKey<CalculatorFormState>? formKey;
  final CartStore? carts;
  // Ação do botão de carrinho no cabeçalho; nula enquanto não há resultado.
  final ValueNotifier<VoidCallback?>? cartAction;
  // Abre um lançamento já com o valor calculado.
  final ValueChanged<int>? onEntry;
  const Calculators({
    super.key,
    this.formKey,
    this.carts,
    this.cartAction,
    this.onEntry,
    required this.box,
    required this.currency,
    required this.mode,
    required this.onMode,
  });
  @override
  Widget build(BuildContext context) => Theme(
    data: cartTheme(context, InkTone.lime),
    child: mode < 0
        ? Column(
            children: [
              for (final index in S.modes.asMap().keys)
                CalculatorListItem(index: index, onTap: () => onMode(index)),
            ],
          )
        : PopScope(
            canPop: false,
            onPopInvokedWithResult: (popped, _) {
              if (!popped) onMode(-1);
            },
            child: mode == FuelCalculator.mode
                ? FuelCalculator(
                    key: ValueKey((mode, currency, box.name)),
                    currency: currency,
                    onEntry: onEntry,
                  )
                : mode == UnitComparison.mode
                ? UnitComparison(
                    key: ValueKey((mode, currency, box.name)),
                    currency: currency,
                    carts: carts,
                    cartAction: cartAction,
                  )
                : CalculatorForm(
                    key: formKey ?? ValueKey((mode, currency, box.name)),
                    mode: mode,
                    repository: FinancingSimulationRepository(box, currency),
                    carts: carts,
                    cartAction: cartAction,
                  ),
          ),
  );
}

class CalculatorListItem extends StatelessWidget {
  final int index;
  final VoidCallback onTap;
  const CalculatorListItem({
    super.key,
    required this.index,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: RowCard(
      first: index == 0,
      last: index == S.modes.length - 1,
      onTap: onTap,
      child: Row(
        spacing: Gap.xl,
        children: [
          SvgPicture.asset(
            Symbols.calculatorMarks[index],
            width: Dim.calculatorArt,
            height: Dim.calculatorArt,
            excludeFromSemantics: true,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Gap.s,
              children: [
                Text(S.modes[index], style: Type.lead),
                Text(
                  Copy.descriptions[index],
                  style: Type.body.copyWith(color: context.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class CalculatorCartButton extends StatelessWidget {
  final ValueListenable<VoidCallback?> cartAction;
  const CalculatorCartButton(this.cartAction, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: cartAction,
    builder: (context, include, _) => include == null
        ? const SizedBox.shrink()
        : action(Copy.addToCart, Symbols.cart, include),
  );
}

/// Só aparece quando a calculadora tem algo salvo.
class CalculatorHistoryButton extends StatelessWidget {
  final Box<String> box;
  final String currency;
  final int mode;
  final VoidCallback onPressed;
  const CalculatorHistoryButton({
    super.key,
    required this.box,
    required this.currency,
    required this.mode,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: box.listenable(),
    builder: (context, _, _) =>
        FinancingSimulationRepository(box, currency).recent(mode).isEmpty
        ? const SizedBox.shrink()
        : action(Copy.recent, Symbols.history, onPressed),
  );
}

class CalculatorForm extends StatefulWidget {
  final int mode;
  final FinancingSimulationRepository repository;
  final CartStore? carts;
  final ValueNotifier<VoidCallback?>? cartAction;
  const CalculatorForm({
    super.key,
    required this.mode,
    required this.repository,
    this.carts,
    this.cartAction,
  });
  @override
  State<CalculatorForm> createState() => CalculatorFormState();
}

class CalculatorFormState extends State<CalculatorForm> {
  final name = TextEditingController();
  final controllers = {
    for (final key in Input.values) key: TextEditingController(),
  };
  final revisions = <Input, int>{};
  final manual = <Input, String>{};
  bool annual = false, invalid = false, busy = false, dirty = false;
  FinancingSimulation? selected;
  Financing? loan;
  Comparison? comparison;
  // Valor esperado da promoção, exibido antes de haver preço promocional.
  int? expected;
  bool get financing => widget.mode == 1;
  bool get promotion => widget.mode == 0;
  FinancingSimulationRepository get repository => widget.repository;
  String get currency => repository.currency;
  List<Input> get fields => switch (widget.mode) {
    0 => [Input.unit, Input.count, Input.offer],
    1 => [Input.principal, Input.payment, Input.count, Input.rate],
    _ => [Input.cash, Input.count, Input.payment, Input.total],
  };
  @override
  void dispose() {
    name.dispose();
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _evictOverflow(Input edited) {
    if (financing) {
      if (manual.length <= 3) return;
      final drop = edited == Input.payment ? Input.rate : Input.payment;
      manual.remove(drop);
      return;
    }
    final unit = promotion ? Input.unit : Input.payment;
    final linked = [unit, Input.count, Input.total];
    if (linked.every(manual.containsKey)) {
      manual.remove(edited == Input.total ? unit : Input.total);
    }
  }

  void calculate() {
    _solve();
    widget.cartAction?.value = widget.carts != null && offer != null
        ? includeInCart
        : null;
  }

  void includeInCart() =>
      addToCart(context, widget.carts!, currency, offer!, Copy.discountItem);

  void _solve() {
    invalid = false;
    loan = null;
    comparison = null;
    expected = null;
    var values = <Input, num>{};
    try {
      values = parseInputs(manual);
      if (financing) {
        loan = simulate(values);
      } else {
        comparison = compare(values, promotion: promotion);
        if (promotion) expected = values[Input.total] as int?;
      }
    } on ArgumentError {
      invalid = true;
    } on FormatException {
      invalid = true;
    }
    for (final key in fields) {
      if (manual.containsKey(key)) continue;
      final v = invalid ? null : values[key];
      write(
        key,
        v == null
            ? ''
            : switch (key) {
                Input.count => v.toString(),
                Input.rate => rateText(v.toDouble()),
                _ => decimal(v.toInt()),
              },
      );
    }
  }

  String rateText(double monthly) =>
      number((annual ? annualRate(monthly) : monthly) * 100);
  // A máscara monetária lê o valor inicial na montagem do campo.
  void write(Input key, String value) {
    if (controllers[key]!.text == value) return;
    controllers[key]!.text = value;
    revisions[key] = (revisions[key] ?? 0) + 1;
  }

  void load([FinancingSimulation? item]) {
    FocusScope.of(context).unfocus();
    setState(() {
      selected = item;
      dirty = false;
      annual = item?.annual ?? false;
      name.text = item?.name ?? '';
      manual
        ..clear()
        ..addAll(item?.inputs ?? {});
      for (final e in manual.entries) {
        write(
          e.key,
          e.key == Input.rate ? rateText(double.parse(e.value)) : e.value,
        );
      }
      calculate();
    });
    if (financing && item != null && item.changed(loan)) {
      message(context, Copy.changed, status: MessageStatus.info);
    }
  }

  Future<void> save({bool create = false}) async {
    if (busy || (loan == null && comparison == null)) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      final previous = create ? null : selected;
      final item = financing
          ? await repository.save(
              loan!,
              manual,
              name.text,
              annual,
              previous: previous,
            )
          : await repository.saveComparison(
              widget.mode,
              manual,
              previous: previous,
            );
      if (mounted) {
        selected = item;
        dirty = false;
        message(context, Copy.saved, status: MessageStatus.success);
      }
    } catch (_) {
      if (mounted) message(context, Copy.failed, status: MessageStatus.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(FinancingSimulation item) async {
    if (!await confirm(context, Copy.remove) || !mounted) return;
    final repo = repository;
    await repo.delete(item);
    if (!mounted) return;
    if (selected?.id == item.id) load();
    showMessage(
      Overlay.of(context, rootOverlay: true),
      Copy.removed,
      status: MessageStatus.success,
      undo: () => repo.restore(item),
    );
  }

  Widget input(Input key) {
    final count = key == Input.count, rate = key == Input.rate;
    final title = count && !promotion
        ? Copy.parts
        : key == Input.total && !promotion
        ? Copy.financed
        : Copy.fields[key]!;
    final auto = !manual.containsKey(key) && controllers[key]!.text.isNotEmpty;
    return KeyedSubtree(
      key: ValueKey((key, revisions[key])),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          field(
            title,
            controllers[key]!,
            integer: count,
            number: true,
            currency: count || rate ? null : currency,
            hint: count && financing ? Copy.range : null,
            formatters: count
                ? [
                    TextInputFormatter.withFunction(
                      (old, next) => RegExp(r'^\d{0,12}$').hasMatch(next.text)
                          ? next
                          : old,
                    ),
                  ]
                : [
                    TextInputFormatter.withFunction(
                      (old, next) =>
                          RegExp(r'^\d{0,12}([.,]\d{0,8})?$')
                              .hasMatch(next.text)
                          ? next
                          : old,
                    ),
                  ],
            onChanged: (value) => setState(() {
              dirty = true;
              if (value.isEmpty) {
                manual.remove(key);
              } else if (rate) {
                final v =
                    (double.tryParse(value.replaceAll(',', '.')) ??
                        double.nan) /
                    100;
                manual[key] = (annual ? monthlyRate(v) : v).toString();
                _evictOverflow(key);
              } else {
                manual[key] = value;
                _evictOverflow(key);
              }
              calculate();
            }),
          ),
          if (auto) Text(Copy.auto, style: Type.small),
        ],
      ),
    );
  }

  /// Quantidade, preço unitário e total da promoção, se já der para saber.
  CartOffer? get offer {
    if (!promotion) return null;
    final total = comparison?.alternative ?? expected;
    if (total == null || total <= 0) return null;
    final count = comparison?.count ?? int.tryParse(manual[Input.count] ?? '');
    return (
      quantity: count ?? 1,
      price: count == null ? total : (total / count).round(),
      total: total,
    );
  }

  Future<void> showHistory() async {
    FocusScope.of(context).unfocus();
    final item = await sheet<FinancingSimulation>(
      context,
      title: Copy.recent,
      child: ValueListenableBuilder(
        valueListenable: repository.box.listenable(),
        builder: (sheetContext, _, _) => Column(
          spacing: Gap.s,
          children: [
            for (final item in repository.recent(widget.mode))
              historyItem(sheetContext, item),
          ],
        ),
      ),
    );
    if (item != null && mounted) load(item);
  }

  Widget historyItem(BuildContext sheetContext, FinancingSimulation item) {
    final (title, summary) = describeSimulation(item, currency);
    return onPanel(
      RowCard(
        first: true,
        last: true,
        onTap: () => Navigator.pop(sheetContext, item),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Type.lead),
                  Text(summary),
                  Text(shortDate(item.updated), style: Type.small),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    absorbing: busy,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.m,
      children: [
        if (financing)
          field(
            Copy.name,
            name,
            onChanged: (_) => setState(() => dirty = true),
          ),
        for (final key in fields) input(key),
        if (financing) ...[
          FilterTabs(
            labels: Copy.periods,
            index: annual ? 1 : 0,
            onChanged: (i) => setState(() {
              annual = i == 1;
              dirty = true;
              final rate = double.tryParse(manual[Input.rate] ?? '');
              if (rate != null && rate.isFinite) {
                write(Input.rate, rateText(rate));
              }
              calculate();
            }),
          ),
          const Text(Copy.price, style: Type.small),
        ],
        if (invalid)
          ErrorLabel(financing ? Copy.invalidLoan : Copy.invalid)
        else if (loan != null)
          financingResult(context, loan!, currency)
        else if (comparison != null)
          comparisonResult(context, comparison!, promotion, currency)
        else if (expected != null)
          onPanel(
            panel(context, [
              pair(Copy.fields[Input.total]!, money(expected!, currency)),
            ]),
          )
        else if (promotion)
          resultMessage(Copy.start, Copy.prompt),
        SaveButton(
          label: selected == null ? Copy.save : Copy.update,
          onPressed: (loan != null || comparison != null) && dirty && !busy
              ? save
              : null,
        ),
        if (selected != null && dirty)
          textAction(
            title: Copy.another,
            onPressed: loan == null && comparison == null
                ? null
                : () => save(create: true),
          ),
        boxAction(title: Copy.clear, onPressed: load, color: context.error),
        if (selected != null)
          boxAction(
            title: S.remove,
            onPressed: () => remove(selected!),
            color: context.error,
          ),
      ],
    ),
  );
}
