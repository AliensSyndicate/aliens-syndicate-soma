/// Grandezas que podem ser comparadas entre si.
enum Dimension { volume, weight, count, length }

/// Unidade de etiqueta; [micro] é quanto ela vale em milionésimos da unidade de referência.
enum MeasureUnit {
  ml('ml', Dimension.volume, 1000),
  l('l', Dimension.volume, 1000000),
  mg('mg', Dimension.weight, 1),
  g('g', Dimension.weight, 1000),
  kg('kg', Dimension.weight, 1000000),
  un('un', Dimension.count, 1000000),
  capsules('cápsulas', Dimension.count, 1000000),
  mm('mm', Dimension.length, 1000),
  cm('cm', Dimension.length, 10000),
  m('m', Dimension.length, 1000000);

  final String label;
  final Dimension dimension;
  final int micro;
  const MeasureUnit(this.label, this.dimension, this.micro);

  String get reference => switch (dimension) {
    Dimension.volume => 'l',
    Dimension.weight => 'kg',
    Dimension.count => 'un',
    Dimension.length => 'm',
  };
}

/// Conteúdo da embalagem: [items] unidades com [each] (em milésimos de [unit]) cada.
class Measurement {
  final int items, each;
  final MeasureUnit unit;
  const Measurement(this.each, this.unit, {this.items = 1});

  int get totalMicro => items * each * unit.micro ~/ 1000;

  static String _number(int milli) {
    final decimals = (milli % 1000)
        .toString()
        .padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return decimals.isEmpty ? '${milli ~/ 1000}' : '${milli ~/ 1000},$decimals';
  }

  String get label =>
      '${items > 1 ? '$items x ' : ''}${_number(each)} ${unit.label}';
}

abstract final class MeasurementNormalizer {
  static const _units = {
    'ML': MeasureUnit.ml,
    'L': MeasureUnit.l,
    'LT': MeasureUnit.l,
    'LTS': MeasureUnit.l,
    'LITRO': MeasureUnit.l,
    'LITROS': MeasureUnit.l,
    'MG': MeasureUnit.mg,
    'G': MeasureUnit.g,
    'GR': MeasureUnit.g,
    'GRS': MeasureUnit.g,
    'GRAMAS': MeasureUnit.g,
    'KG': MeasureUnit.kg,
    'QUILO': MeasureUnit.kg,
    'KILO': MeasureUnit.kg,
    'UN': MeasureUnit.un,
    'UND': MeasureUnit.un,
    'UNID': MeasureUnit.un,
    'UNIDADE': MeasureUnit.un,
    'UNIDADES': MeasureUnit.un,
    'CAPS': MeasureUnit.capsules,
    'CPS': MeasureUnit.capsules,
    'CAPSULA': MeasureUnit.capsules,
    'CAPSULAS': MeasureUnit.capsules,
    'COMPRIMIDO': MeasureUnit.capsules,
    'COMPRIMIDOS': MeasureUnit.capsules,
    'MM': MeasureUnit.mm,
    'CM': MeasureUnit.cm,
    'M': MeasureUnit.m,
    'MT': MeasureUnit.m,
    'MTS': MeasureUnit.m,
    'METRO': MeasureUnit.m,
    'METROS': MeasureUnit.m,
  };

  /// Unidades aceitas, das mais longas para as mais curtas, para expressões regulares.
  static final pattern =
      (_units.keys.toList()..sort((a, b) => b.length - a.length)).join('|');

  static MeasureUnit? unit(String text) => _units[text];

  /// Converte "1,5" em 1500.
  static int? milli(String text) {
    final value = double.tryParse(text.replaceAll(',', '.'));
    return value == null || value <= 0 || value > 100000
        ? null
        : (value * 1000).round();
  }

  /// Centavos por unidade de referência, arredondado.
  static int? unitPrice(int cents, int totalMicro) => totalMicro <= 0
      ? null
      : ((BigInt.from(cents) * BigInt.from(1000000) +
                    BigInt.from(totalMicro ~/ 2)) ~/
                BigInt.from(totalMicro))
            .toInt();
}
