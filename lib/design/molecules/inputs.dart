import 'package:flutter/material.dart';

import '../foundation.dart';

Widget field(
  String name,
  TextEditingController controller, {
  bool number = false,
  bool integer = false,
  bool required = false,
  ValueChanged<String>? onChanged,
  String? hint,
  int? maxLength,
}) => TextFormField(
  key: ValueKey(name),
  controller: controller,
  keyboardType: number || integer
      ? TextInputType.numberWithOptions(decimal: !integer)
      : TextInputType.text,
  textCapitalization: number || integer
      ? TextCapitalization.none
      : TextCapitalization.sentences,
  textInputAction: TextInputAction.next,
  maxLength: maxLength,
  onChanged: onChanged,
  validator: (s) =>
      required && (s == null || s.trim().isEmpty) ? S.required : null,
  decoration: InputDecoration(labelText: name, hintText: hint),
);
Widget select<T>(
  String label,
  T value,
  Map<T, String> options,
  ValueChanged<T> changed,
) => DropdownButtonFormField<T>(
  enableFeedback: false,
  key: ValueKey((label, value)),
  initialValue: value,
  icon: const Mark(Symbols.down),
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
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
                    backgroundColor: pair.$1 == selected ? InkTone.green : null,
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
  context: context,
  initialDate: initial,
  firstDate: DateTime(1900),
  lastDate: last ?? DateTime(2200, 12, 31),
);
