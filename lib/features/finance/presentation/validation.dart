import '../../../design/tokens/strings.dart';
import '../domain/money.dart';

abstract final class InputRules {
  static String? amount(String value, {bool allowZero = false, int? maximum}) {
    final cents = parseCents(value);
    if (cents == null || (!allowZero && cents == 0)) {
      return allowZero ? S.invalidMoney : S.positiveMoney;
    }
    if (maximum != null && cents > maximum) return S.overBalance;
    return null;
  }

  static String? integer(String value, {int min = 1, int? max}) {
    final n = int.tryParse(value, radix: 10);
    if (!RegExp(r'^[0-9]+$').hasMatch(value) ||
        n == null ||
        n < min ||
        max != null && n > max) {
      return max == null ? S.positiveInteger : S.integerRange(min, max);
    }
    return null;
  }

  static String? installments(String value, int? cents) {
    final issue = integer(value, min: 2, max: 120);
    if (issue != null) return issue;
    if (cents != null && cents > 0 && int.parse(value) > cents) {
      return S.partTooSmall;
    }
    return null;
  }

  static String? safeText(String value) =>
      RegExp(r'(?:\d[ -]?){13,}').hasMatch(value)
      ? S.cardNumberNotAllowed
      : null;

  static String? percentage(String value) {
    if (!RegExp(r'^\d{1,3}([,.]\d{1,2})?$').hasMatch(value) ||
        (parseCents(value) ?? 10001) > 10000) {
      return S.invalidPercent;
    }
    return null;
  }

  static String? expiry(String value) =>
      RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(value)
      ? null
      : S.invalidExpiry;
  static String? cardNumber(String value) {
    final digits = value.replaceAll(' ', '');
    return RegExp(r'^\d{13,19}$').hasMatch(digits) && _luhn(digits)
        ? null
        : S.invalidCardNumber;
  }

  /// Algoritmo de Luhn: detecta número de cartão digitado errado.
  static bool _luhn(String digits) {
    var sum = 0;
    var double = false;
    for (final c in digits.split('').reversed) {
      var n = int.parse(c);
      if (double) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      double = !double;
    }
    return sum % 10 == 0;
  }

  static String? holderName(String value) =>
      RegExp(r"^[A-Za-zÀ-ÿ' .-]{2,}$").hasMatch(value.trim())
      ? null
      : S.invalidHolder;

  static String? day(String value) =>
      RegExp(r'^(0[1-9]|[12]\d|3[01])$').hasMatch(value) ? null : S.invalidDay;

  static String? cvv(String value) =>
      RegExp(r'^\d{3,4}$').hasMatch(value.trim()) ? null : S.invalidCvv;
}
