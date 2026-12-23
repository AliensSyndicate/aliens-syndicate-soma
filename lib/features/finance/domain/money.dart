import 'package:intl/intl.dart';

class _Currency {
  final String locale, symbol, country;
  const _Currency(this.locale, this.symbol, this.country);
}

const _currencyFormats = {
  'BRL': _Currency('pt_BR', r'R$', 'Brasil'),
  'USD': _Currency('en_US', r'US$', 'Estados Unidos'),
  'EUR': _Currency('de_DE', '€', 'Zona do euro'),
  'GBP': _Currency('en_GB', '£', 'Reino Unido'),
  'ARS': _Currency('es_AR', r'AR$', 'Argentina'),
  'CAD': _Currency('en_CA', r'CA$', 'Canadá'),
  'AUD': _Currency('en_AU', r'A$', 'Austrália'),
  'CHF': _Currency('de_CH', 'CHF', 'Suíça'),
  'JPY': _Currency('ja_JP', '¥', 'Japão'),
  'CNY': _Currency('zh_CN', 'CN¥', 'China'),
  'MXN': _Currency('es_MX', r'MX$', 'México'),
  'CLP': _Currency('es_CL', r'CL$', 'Chile'),
  'COP': _Currency('es_CO', r'COL$', 'Colômbia'),
  'PEN': _Currency('es_PE', 'S/', 'Peru'),
  'UYU': _Currency('es_UY', r'$U', 'Uruguai'),
  'INR': _Currency('en_IN', '₹', 'Índia'),
  'KRW': _Currency('ko_KR', '₩', 'Coreia do Sul'),
  'SGD': _Currency('en_SG', r'S$', 'Singapura'),
  'HKD': _Currency('en_HK', r'HK$', 'Hong Kong'),
  'NZD': _Currency('en_NZ', r'NZ$', 'Nova Zelândia'),
  'SEK': _Currency('sv_SE', 'kr', 'Suécia'),
  'NOK': _Currency('nb_NO', 'kr', 'Noruega'),
  'DKK': _Currency('da_DK', 'kr.', 'Dinamarca'),
  'PLN': _Currency('pl_PL', 'zł', 'Polônia'),
  'ZAR': _Currency('en_ZA', 'R', 'África do Sul'),
  'AED': _Currency('en_AE', 'AED', 'Emirados Árabes Unidos'),
  'TRY': _Currency('tr_TR', '₺', 'Turquia'),
  'THB': _Currency('th_TH', '฿', 'Tailândia'),
};
final currencies = List<String>.unmodifiable(_currencyFormats.keys);

/// Opções do seletor: "BRL Brasil", "USD Estados Unidos" etc.
final currencyOptions = Map<String, String>.unmodifiable({
  for (final code in currencies)
    code: '$code ${_currencyFormats[code]!.country}',
});

final _formats = <String, NumberFormat>{};
String currencySymbol(String currency) =>
    _currencyFormats[currency]?.symbol ?? currency;

NumberFormat _format(String currency) => _formats.putIfAbsent(
  currency,
  () => NumberFormat('#,##0.00', _currencyFormats[currency]?.locale ?? 'pt_BR'),
);

String decimalSeparator(String currency) =>
    _format(currency).symbols.DECIMAL_SEP;

String moneyDigits(int cents, String currency) =>
    _format(currency).format(cents / 100);
String money(int cents, [String currency = 'BRL']) =>
    '${currencySymbol(currency)} ${moneyDigits(cents, currency)}';

int? parseCurrencyPaste(String text, String currency) {
  var raw = text.trim();
  for (final prefix in [currencySymbol(currency), currency]) {
    if (raw.startsWith(prefix)) raw = raw.substring(prefix.length).trim();
    if (raw.endsWith(prefix))
      raw = raw.substring(0, raw.length - prefix.length).trim();
  }
  final symbols = _format(currency).symbols;
  final group = RegExp.escape(symbols.GROUP_SEP);
  final point = RegExp.escape(symbols.DECIMAL_SEP);
  final pattern = RegExp(
    '^(?:[0-9]+|[0-9]{1,3}(?:$group[0-9]{3})+)(?:$point[0-9]{1,2})?' + r'$',
  );
  if (pattern.hasMatch(raw)) {
    return parseCents(
      raw
          .replaceAll(symbols.GROUP_SEP, '')
          .replaceAll(symbols.DECIMAL_SEP, ','),
    );
  }
  if (RegExp(r'^[0-9]+[,.][0-9]{1,2}$').hasMatch(raw)) return parseCents(raw);
  return null;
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

/// Valor curto para células pequenas, como "1,2 mil".
String compactMoney(int cents, String currency) =>
    NumberFormat.compact(locale: _currencyFormats[currency]?.locale ?? 'pt_BR')
        .format(cents / 100);
