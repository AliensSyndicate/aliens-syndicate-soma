import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../foundation.dart';
import '../organisms/navigation.dart';
import '../../features/finance/domain/money.dart';
import 'money_formatter.dart';

Widget field(
  String name,
  TextEditingController controller, {
  bool number = false,
  String? currency,
  bool integer = false,
  bool required = false,
  bool enabled = true,
  // Sem rótulo acima: o nome do campo vira a dica.
  bool bare = false,
  // Preenchido por um teclado do app: o do aparelho não abre.
  VoidCallback? onTap,
  bool obscure = false,
  String? Function(String)? validate,
  ValueChanged<String>? onChanged,
  String? hint,
  int? maxLength,
  int? maxLines,
  List<TextInputFormatter>? formatters,
  TextInputType? keyboard,
  Widget? suffix,
}) {
  final mask = currency == null ? null : MoneyFormatter(currency);
  final input = TextFormField(
    enabled: enabled,
    readOnly: onTap != null,
    showCursor: onTap != null ? true : null,
    onTap: onTap,
    obscureText: obscure,
    style: Type.input,
    key: ValueKey(name),
    controller: mask == null ? controller : null,
    initialValue: mask?.display(controller.text),
    inputFormatters: mask == null ? formatters : [mask],
    selectAllOnFocus: mask == null ? null : true,
    autocorrect: keyboard == null && !obscure,
    keyboardType:
        keyboard ??
        (mask != null
            ? TextInputType.number
            : number || integer
            ? TextInputType.numberWithOptions(decimal: !integer)
            : TextInputType.text),
    textCapitalization: number || integer || obscure || keyboard != null
        ? TextCapitalization.none
        : TextCapitalization.sentences,
    textInputAction: TextInputAction.next,
    maxLength: maxLength,
    maxLines: maxLines,
    onChanged: mask == null
        ? onChanged
        : (value) {
            controller.text = mask.canonical(value);
            onChanged?.call(controller.text);
          },
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (raw) {
      if (!enabled) return null;
      final text = mask?.canonical(raw ?? '') ?? raw?.trim() ?? '';
      if (text.isEmpty) return required ? S.required : null;
      return validate?.call(text);
    },
    decoration: InputDecoration(
      prefixIcon: currency == null
          ? null
          : currencyPrefix(currencySymbol(currency)),
      prefixIconConstraints: const BoxConstraints(),
      suffixIcon: suffix,
      hintText: mask?.display('0') ?? (bare ? name : hint),
      errorMaxLines: 3,
    ),
  );
  if (bare) return Semantics(label: name, child: input);
  return LabeledInput(
    name,
    key: mask == null ? null : ValueKey((controller, currency)),
    isRequired: required,
    child: input,
  );
}

/// Símbolo da moeda com a mesma fonte e linha do texto digitado.
Widget currencyPrefix(String symbol) => Padding(
  padding: const EdgeInsets.only(left: Gap.l, right: Gap.s),
  child: Text(symbol, style: Type.input),
);

Widget select<T>(
  String label,
  T value,
  Map<T, String> options,
  ValueChanged<T> changed,
) => LabeledInput(
  label,
  child: DropdownButtonFormField<T>(
    style: Type.input,
    enableFeedback: false,
    key: ValueKey((label, value)),
    initialValue: value,
    icon: const InputArrow(),
    isExpanded: true,
    decoration: const InputDecoration(),
    items: [
      for (final e in options.entries)
        DropdownMenuItem(
          value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) {
      if (v != null) changed(v);
    },
  ),
);
Map<String, String> choices(Iterable<String> values) => {
  for (final v in values) v: v,
};

Widget picker(
  List<String> items,
  int selected,
  ValueChanged<int> onTap, {
  List<Glyph?>? glyphs,
}) => _Picker(items, selected, onTap, glyphs);

class _Picker extends StatefulWidget {
  final List<String> items;
  // Fora do intervalo, nenhum item fica marcado.
  final int selected;
  final ValueChanged<int> onTap;
  final List<Glyph?>? glyphs;
  const _Picker(this.items, this.selected, this.onTap, this.glyphs);
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  // Sem seleção, o fundo some no lugar em que estava.
  late int last = widget.selected < 0 ? 0 : widget.selected;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    if (selected >= 0) last = selected;
    final count = widget.items.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.base,
        borderRadius: Corners.pill,
      ),
      child: Padding(
        padding: Pad.compact,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: Motion.slide,
                curve: Curves.easeOutCubic,
                alignment: Alignment(
                  count < 2 ? 0 : last * 2 / (count - 1) - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  heightFactor: 1,
                  child: AnimatedOpacity(
                    duration: Motion.quick,
                    opacity: selected < 0 ? 0 : 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: InkTone.blue,
                        borderRadius: Corners.pill,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, item) in widget.items.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == selected,
                      child: TextButton(
                        onPressed: () => widget.onTap(i),
                        style: TextButton.styleFrom(
                          overlayColor: InkTone.transparent,
                          minimumSize: const Size(0, Dim.avatar),
                          padding: Pad.compact,
                          foregroundColor: i == selected
                              ? InkTone.canvas
                              : context.ink,
                        ),
                        child: switch (widget.glyphs?[i]) {
                          null => Text(item, textAlign: TextAlign.center),
                          final glyph => Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: Gap.xs,
                            children: [
                              Mark(
                                glyph,
                                size: TypeSize.lead,
                                color: i == selected
                                    ? InkTone.canvas
                                    : context.ink,
                              ),
                              Flexible(child: Text(item)),
                            ],
                          ),
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<DateTime?> pickDate(
  BuildContext context,
  DateTime initial, {
  DateTime? last,
}) => showDatePicker(
  useRootNavigator: false,
  context: context,
  builder: (context, child) => MenuScope.overlay(context, child!),
  initialDate: initial,
  firstDate: DateTime(1900),
  lastDate: last ?? DateTime(2200, 12, 31),
);
