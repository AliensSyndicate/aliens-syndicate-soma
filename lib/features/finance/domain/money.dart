import 'package:intl/intl.dart';

class _Currency {
  final String locale, symbol, country;
  const _Currency(this.locale, this.symbol, this.country);
}

// Moedas oficiais em circulação (ISO 4217), com as principais primeiro e demais em ordem alfabética.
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
  'AFN': _Currency('en_US', '؋', 'Afeganistão'),
  'ALL': _Currency('pt_BR', 'L', 'Albânia'),
  'AMD': _Currency('pt_BR', '֏', 'Armênia'),
  'ANG': _Currency('pt_BR', 'ƒ', 'Curaçao e Sint Maarten'),
  'AOA': _Currency('pt_BR', 'Kz', 'Angola'),
  'AWG': _Currency('pt_BR', 'ƒ', 'Aruba'),
  'AZN': _Currency('pt_BR', '₼', 'Azerbaijão'),
  'BAM': _Currency('pt_BR', 'KM', 'Bósnia e Herzegovina'),
  'BBD': _Currency('en_US', r'Bds$', 'Barbados'),
  'BDT': _Currency('en_US', '৳', 'Bangladesh'),
  'BGN': _Currency('pt_BR', 'лв', 'Bulgária'),
  'BHD': _Currency('en_US', 'BD', 'Bahrein'),
  'BIF': _Currency('pt_BR', 'FBu', 'Burundi'),
  'BMD': _Currency('en_US', r'BD$', 'Bermudas'),
  'BND': _Currency('en_US', r'B$', 'Brunei'),
  'BOB': _Currency('pt_BR', 'Bs', 'Bolívia'),
  'BSD': _Currency('en_US', r'B$', 'Bahamas'),
  'BTN': _Currency('en_US', 'Nu.', 'Butão'),
  'BWP': _Currency('en_US', 'P', 'Botsuana'),
  'BYN': _Currency('pt_BR', 'Br', 'Belarus'),
  'BZD': _Currency('en_US', r'BZ$', 'Belize'),
  'CDF': _Currency('pt_BR', 'FC', 'República Democrática do Congo'),
  'CRC': _Currency('en_US', '₡', 'Costa Rica'),
  'CUC': _Currency('en_US', r'CUC$', 'Cuba (conversível)'),
  'CUP': _Currency('en_US', r'CUP$', 'Cuba'),
  'CVE': _Currency('pt_BR', 'Esc', 'Cabo Verde'),
  'CZK': _Currency('pt_BR', 'Kč', 'República Tcheca'),
  'DJF': _Currency('pt_BR', 'Fdj', 'Djibuti'),
  'DOP': _Currency('en_US', r'RD$', 'República Dominicana'),
  'DZD': _Currency('pt_BR', 'DA', 'Argélia'),
  'EGP': _Currency('en_US', 'E£', 'Egito'),
  'ERN': _Currency('en_US', 'Nfk', 'Eritreia'),
  'ETB': _Currency('en_US', 'Br', 'Etiópia'),
  'FJD': _Currency('en_US', r'FJ$', 'Fiji'),
  'FKP': _Currency('en_GB', '£', 'Ilhas Malvinas'),
  'GEL': _Currency('pt_BR', '₾', 'Geórgia'),
  'GHS': _Currency('en_US', 'GH₵', 'Gana'),
  'GIP': _Currency('en_GB', '£', 'Gibraltar'),
  'GMD': _Currency('en_US', 'D', 'Gâmbia'),
  'GNF': _Currency('pt_BR', 'FG', 'Guiné'),
  'GTQ': _Currency('en_US', 'Q', 'Guatemala'),
  'GYD': _Currency('en_US', r'G$', 'Guiana'),
  'HNL': _Currency('en_US', 'L', 'Honduras'),
  'HTG': _Currency('en_US', 'G', 'Haiti'),
  'HUF': _Currency('pt_BR', 'Ft', 'Hungria'),
  'IDR': _Currency('pt_BR', 'Rp', 'Indonésia'),
  'ILS': _Currency('en_US', '₪', 'Israel'),
  'IQD': _Currency('en_US', 'IQD', 'Iraque'),
  'IRR': _Currency('en_US', 'IRR', 'Irã'),
  'ISK': _Currency('pt_BR', 'kr', 'Islândia'),
  'JMD': _Currency('en_US', r'J$', 'Jamaica'),
  'JOD': _Currency('en_US', 'JD', 'Jordânia'),
  'KES': _Currency('en_US', 'KSh', 'Quênia'),
  'KGS': _Currency('pt_BR', 'сом', 'Quirguistão'),
  'KHR': _Currency('en_US', '៛', 'Camboja'),
  'KMF': _Currency('pt_BR', 'CF', 'Comores'),
  'KPW': _Currency('en_US', '₩', 'Coreia do Norte'),
  'KWD': _Currency('en_US', 'KD', 'Kuwait'),
  'KYD': _Currency('en_US', r'CI$', 'Ilhas Cayman'),
  'KZT': _Currency('pt_BR', '₸', 'Cazaquistão'),
  'LAK': _Currency('pt_BR', '₭', 'Laos'),
  'LBP': _Currency('en_US', 'L£', 'Líbano'),
  'LKR': _Currency('en_US', 'Rs', 'Sri Lanka'),
  'LRD': _Currency('en_US', r'L$', 'Libéria'),
  'LSL': _Currency('en_US', 'L', 'Lesoto'),
  'LYD': _Currency('en_US', 'LD', 'Líbia'),
  'MAD': _Currency('pt_BR', 'DH', 'Marrocos'),
  'MDL': _Currency('pt_BR', 'L', 'Moldávia'),
  'MGA': _Currency('pt_BR', 'Ar', 'Madagascar'),
  'MKD': _Currency('pt_BR', 'ден', 'Macedônia do Norte'),
  'MMK': _Currency('en_US', 'K', 'Mianmar'),
  'MNT': _Currency('en_US', '₮', 'Mongólia'),
  'MOP': _Currency('en_US', r'MOP$', 'Macau'),
  'MRU': _Currency('pt_BR', 'UM', 'Mauritânia'),
  'MUR': _Currency('en_US', 'Rs', 'Maurício'),
  'MVR': _Currency('en_US', 'Rf', 'Maldivas'),
  'MWK': _Currency('en_US', 'MK', 'Malawi'),
  'MYR': _Currency('en_US', 'RM', 'Malásia'),
  'MZN': _Currency('pt_BR', 'MT', 'Moçambique'),
  'NAD': _Currency('en_US', r'N$', 'Namíbia'),
  'NGN': _Currency('en_US', '₦', 'Nigéria'),
  'NIO': _Currency('en_US', r'C$', 'Nicarágua'),
  'NPR': _Currency('en_US', 'Rs', 'Nepal'),
  'OMR': _Currency('en_US', 'OMR', 'Omã'),
  'PAB': _Currency('en_US', 'B/.', 'Panamá'),
  'PGK': _Currency('en_US', 'K', 'Papua-Nova Guiné'),
  'PHP': _Currency('en_US', '₱', 'Filipinas'),
  'PKR': _Currency('en_US', 'Rs', 'Paquistão'),
  'PYG': _Currency('pt_BR', '₲', 'Paraguai'),
  'QAR': _Currency('en_US', 'QR', 'Catar'),
  'RON': _Currency('pt_BR', 'lei', 'Romênia'),
  'RSD': _Currency('pt_BR', 'din.', 'Sérvia'),
  'RUB': _Currency('pt_BR', '₽', 'Rússia'),
  'RWF': _Currency('pt_BR', 'FRw', 'Ruanda'),
  'SAR': _Currency('en_US', 'SAR', 'Arábia Saudita'),
  'SBD': _Currency('en_US', r'SI$', 'Ilhas Salomão'),
  'SCR': _Currency('en_US', 'SR', 'Seicheles'),
  'SDG': _Currency('en_US', 'SDG', 'Sudão'),
  'SHP': _Currency('en_GB', '£', 'Santa Helena'),
  'SLE': _Currency('en_US', 'Le', 'Serra Leoa'),
  'SOS': _Currency('en_US', 'Sh', 'Somália'),
  'SRD': _Currency('pt_BR', r'SR$', 'Suriname'),
  'SSP': _Currency('en_US', 'SSP', 'Sudão do Sul'),
  'STN': _Currency('pt_BR', 'Db', 'São Tomé e Príncipe'),
  'SYP': _Currency('en_US', 'LS', 'Síria'),
  'SZL': _Currency('en_US', 'E', 'Essuatíni'),
  'TJS': _Currency('pt_BR', 'SM', 'Tajiquistão'),
  'TMT': _Currency('pt_BR', 'm', 'Turcomenistão'),
  'TND': _Currency('pt_BR', 'DT', 'Tunísia'),
  'TOP': _Currency('en_US', r'T$', 'Tonga'),
  'TTD': _Currency('en_US', r'TT$', 'Trinidad e Tobago'),
  'TWD': _Currency('en_US', r'NT$', 'Taiwan'),
  'TZS': _Currency('en_US', 'TSh', 'Tanzânia'),
  'UAH': _Currency('pt_BR', '₴', 'Ucrânia'),
  'UGX': _Currency('en_US', 'USh', 'Uganda'),
  'UZS': _Currency('pt_BR', 'soʻm', 'Uzbequistão'),
  'VES': _Currency('pt_BR', 'Bs.S', 'Venezuela'),
  'VND': _Currency('pt_BR', '₫', 'Vietnã'),
  'VUV': _Currency('en_US', 'VT', 'Vanuatu'),
  'WST': _Currency('en_US', r'WS$', 'Samoa'),
  'XAF': _Currency('pt_BR', 'FCFA', 'África Central (Franco CFA)'),
  'XCD': _Currency('en_US', r'EC$', 'Caribe Oriental'),
  'XCG': _Currency('pt_BR', 'Cg', 'Caribe Holandês (Florim)'),
  'XOF': _Currency('pt_BR', 'CFA', 'África Ocidental (Franco CFA)'),
  'XPF': _Currency('pt_BR', 'CFP', 'Polinésia Francesa (Franco CFP)'),
  'YER': _Currency('en_US', 'YER', 'Iêmen'),
  'ZMW': _Currency('en_US', 'ZK', 'Zâmbia'),
  'ZWG': _Currency('en_US', 'ZiG', 'Zimbábue'),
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
