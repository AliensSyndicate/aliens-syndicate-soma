import 'package:intl/intl.dart';

const currencies = ['BRL', 'USD', 'EUR', 'GBP', 'ARS', 'CAD', 'AUD', 'CHF'];

final _formats = <String, NumberFormat>{};
String money(int cents, [String currency = 'BRL']) {
  final format = _formats.putIfAbsent(
    currency,
    () => NumberFormat.currency(
      locale: 'pt_BR',
      symbol: currency == 'BRL' ? r'R$' : currency,
      decimalDigits: 2,
    ),
  );
  return format.format(cents / 100);
}

String decimal(int cents) =>
    (cents / 100).toStringAsFixed(2).replaceAll('.', ',');

int? parseCents(String value) {
  final raw = value.trim();
  if (!RegExp(r'^(?:\d{1,10}|\d{1,3}(?:\.\d{3}){1,3})(?:,\d{1,2})?$')
          .hasMatch(raw) &&
      !RegExp(r'^\d{1,10}\.\d{1,2}$').hasMatch(raw)) {
    return null;
  }
  final normalized = raw.contains(',') || RegExp(r'\.\d{3}$').hasMatch(raw)
      ? raw.replaceAll('.', '').replaceAll(',', '.')
      : raw;
  final parts = normalized.split('.');
  final whole = int.parse(parts.first);
  if (whole > 9999999999) return null;
  return whole * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

List<int> splitAmount(int amount, int count) {
  if (count < 2 || count > 120 || count > amount) throw ArgumentError();
  return List.generate(
    count,
    (i) => amount ~/ count + (i < amount % count ? 1 : 0),
  );
}
