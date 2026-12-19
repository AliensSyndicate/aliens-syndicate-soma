import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../date_formats.dart';
import '../foundation.dart';

class DateInputFormatter extends TextInputFormatter {
  const DateInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 8) return oldValue;
    final text = [
      digits.substring(0, digits.length.clamp(0, 2)),
      if (digits.length > 2) digits.substring(2, digits.length.clamp(2, 4)),
      if (digits.length > 4) digits.substring(4),
    ].join('/');
    int offset(int position) {
      if (position < 0) return text.length;
      final count = newValue.text
          .substring(0, position)
          .replaceAll(RegExp(r'[^0-9]'), '')
          .length;
      return count + (count > 4 ? 1 : 0) + (count > 2 ? 1 : 0);
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: offset(newValue.selection.baseOffset),
        extentOffset: offset(newValue.selection.extentOffset),
      ),
    );
  }
}

class DateField extends StatelessWidget {
  final String label;
  final DateTime initial;
  final ValueChanged<DateTime> onSaved;
  final DateTime? last;
  final ValueChanged<DateTime?>? onChanged;
  const DateField(
    this.label, {
    super.key,
    required this.initial,
    required this.onSaved,
    this.last,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) => LabeledInput(
    label,
    isRequired: true,
    child: TextFormField(
      selectAllOnFocus: true,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (text) => onChanged?.call(parseInputDate(text)),
      initialValue: shortDate(initial),
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      style: Type.input,
      inputFormatters: const [DateInputFormatter()],
      decoration: const InputDecoration(
        hintText: S.dateFormat,
        errorMaxLines: 2,
      ),
      validator: (text) {
        final date = parseInputDate(text ?? '');
        if (date == null) return S.invalidDate;
        if (last != null && date.isAfter(last!)) return S.futureDate;
        return null;
      },
      onSaved: (text) => onSaved(parseInputDate(text!)!),
    ),
  );
}
