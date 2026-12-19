import 'package:flutter/services.dart';

import '../../features/finance/domain/money.dart';

/// Digitação em centavos. O símbolo fica fora do texto editável.
class MoneyFormatter extends TextInputFormatter {
  final String currency;
  const MoneyFormatter(this.currency);

  static final _notDigit = RegExp(r'[^0-9]');

  String display(String raw) {
    final cents = parseCents(raw);
    return cents == null ? '' : moneyDigits(cents, currency);
  }

  String canonical(String text) {
    final digits = text.replaceAll(_notDigit, '');
    return digits.isEmpty ? '' : decimal(int.parse(digits));
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return TextEditingValue.empty;
    final raw = newValue.text;
    final previous = oldValue.text;
    final selection = oldValue.selection;
    final replacing =
        previous.isEmpty ||
        selection.isValid &&
            selection.start == 0 &&
            selection.end == previous.length ||
        raw.length > previous.length + 1;
    String digits;
    if (replacing && raw.contains(_notDigit)) {
      final pasted = parseCurrencyPaste(raw, currency);
      if (pasted == null) return oldValue;
      digits = pasted.toString();
    } else {
      if (RegExp(r"[^0-9.,’']").hasMatch(raw)) return oldValue;
      digits = raw.replaceAll(_notDigit, '');
      if (digits.isEmpty) return TextEditingValue.empty;
      if (raw.length < previous.length &&
          int.tryParse(digits) == 0 &&
          previous == moneyDigits(0, currency)) {
        return TextEditingValue.empty;
      }
    }
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > 12) return oldValue;
    final formatted = moneyDigits(int.parse(digits), currency);
    final end = newValue.selection.isValid
        ? newValue.selection.end
        : raw.length;
    var remaining = raw.substring(end).replaceAll(_notDigit, '').length;
    var cursor = formatted.length;
    while (cursor > 0 && remaining > 0) {
      cursor--;
      if (!_notDigit.hasMatch(formatted[cursor])) remaining--;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
