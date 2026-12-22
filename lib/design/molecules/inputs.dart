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
  bool obscure = false,
  String? Function(String)? validate,
  ValueChanged<String>? onChanged,
  String? hint,
  int? maxLength,
  int? maxLines,
  List<TextInputFormatter>? formatters,
  TextInputType? keyboard,
}) {
  final mask = currency == null ? null : MoneyFormatter(currency);
  return LabeledInput(
    name,
    key: mask == null ? null : ValueKey((controller, currency)),
    isRequired: required,
    child: TextFormField(
      enabled: enabled,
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
            : Padding(
                padding: Pad.input,
                child: Text(currencySymbol(currency), style: Type.lead),
              ),
        hintText: mask?.display('0') ?? hint,
        errorMaxLines: 3,
      ),
    ),
  );
}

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
  ValueChanged<int> onTap,
) => Builder(
  builder: (context) => DecoratedBox(
    decoration: BoxDecoration(color: context.base, borderRadius: Corners.pill),
    child: Padding(
      padding: Pad.compact,
      child: Row(
        children: [
          for (final pair in items.indexed)
            Expanded(
              child: Semantics(
                selected: pair.$1 == selected,
                child: TextButton(
                  onPressed: () => onTap(pair.$1),
                  style: TextButton.styleFrom(
                    overlayColor: InkTone.transparent,
                    minimumSize: const Size(0, Dim.avatar),
                    padding: Pad.compact,
                    backgroundColor: pair.$1 == selected ? InkTone.blue : null,
                    foregroundColor: pair.$1 == selected
                        ? InkTone.canvas
                        : context.ink,
                  ),
                  child: Text(pair.$2, textAlign: TextAlign.center),
                ),
              ),
            ),
        ],
      ),
    ),
  ),
);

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
