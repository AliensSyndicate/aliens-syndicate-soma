import 'dart:math';

import 'measurement.dart';
import 'scanned_product.dart';

class _Price {
  final int cents, start, end;
  final LabelLine line;
  final bool currency;
  String before = '', after = '', around = '';
  _Price(this.cents, this.line, this.start, this.end, this.currency);
}

class _Size {
  final Measurement value;
  final LabelLine line;
  final String text;
  final bool composite;
  _Size(this.value, this.line, this.text, this.composite);
}

/// Interpreta o texto de uma etiqueta sem depender de posições fixas.
abstract final class LabelParser {
  static const _accents = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  static const _plain = 'AAAAAEEEEIIIIOOOOOUUUUC';

  /// Maiúsculas sem acento e dígitos corrigidos, no mesmo tamanho do original.
  static String normalize(String text) {
    final chars = [
      for (final c in text.split(''))
        () {
          final upper = c.toUpperCase();
          final i = _accents.indexOf(upper);
          return i >= 0 ? _plain[i] : (upper.length == 1 ? upper : c);
        }(),
    ];
    var result = chars.join();
    // O OCR troca zero por "O" e um por "I" dentro de números.
    final zero = RegExp(r'(?<=\d[.,]?)O|O(?=[.,]?\d)');
    final one = RegExp(r'(?<=\d)[I|](?=[\d.,])|(?<![A-Z])[I|](?=\d)');
    while (zero.hasMatch(result)) {
      result = result.replaceAll(zero, '0');
    }
    return result.replaceAll(one, '1');
  }

  static const _currency = r'(?:R\s?[$S]|US\$|€)';
  static final _currencyOnly = RegExp('^\\s*$_currency\\s*\$');
  static final _money = RegExp(
    r'(?<![\d.,/])(\d{1,3}(?:\.\d{3})+|\d{1,6})\s?[,.]\s?(\d{2,3})(?![\d/]|[.,]\d)',
  );
  static final _splitMoney = RegExp(
    '($_currency)\\s*(\\d{1,4}) (\\d{2})(?![\\d,.])',
  );
  static const _per =
      r'(100\s?G|100\s?ML|LITRO|LT|L|QUILO|KILO|KG|METRO|UNIDADE|UNID|UN)';
  static final _perBefore = RegExp(
    '(?:PREC\\w*|VALOR|VL)\\s*(?:POR|DO|DA|DE)?\\s*$_per(?![A-Z])'
    '|(?:R\\\$\\s*/|\\bPOR)\\s*(100\\s?G|100\\s?ML|LITRO|QUILO|KILO|KG|METRO|UNIDADE)(?![A-Z])',
  );
  static final _perAfter = RegExp(
    '^\\s*(?:/|POR\\s|O\\s|A\\s)\\s*$_per(?![A-Z])',
  );
  static final _tax = RegExp(r'TRIB|IMPOSTO|IBPT|APROX');
  static final _installment = RegExp(
    r'PARCEL|SEM JUROS|\b\d{1,2}\s?X\s*(DE\s*)?(R\$\s*)?$',
  );
  static final _member = RegExp(
    r'CLUBE|SOCIO|ASSOCIAD|FIDELIDADE|NO APP|CARTAO',
  );
  static final _conditional = RegExp(
    r'LEVE|LEVANDO|A PARTIR|ACIMA DE|OU MAIS|NA COMPRA|CADA',
  );
  static final _original = RegExp(r'(?:^|\s)DE\s*:?\s*(?:R\$)?\s*$');
  static final _promo = RegExp(r'OFERTA|PROMO|(?:^|\s)POR\s*:?\s*(?:R\$)?\s*$');
  static final _notName = RegExp(
    r'PRECO|TRIB|IBPT|APROX|CAMPANHA|\bCOD\b|\bEAN\b|VALID|OFERTA|PROMO|CLUBE|SOCIO|'
    r'LEVE\s\d|A PARTIR|PARCEL|R\$|\bCADA\b|^\s*(DE|POR)\s*:?\s*$|MAXIMO|LIMITE|ATE \d',
  );

  static ScannedProduct parse(List<LabelLine> input) {
    final lines = _joinSplitPrices([
      for (final l in input)
        if (l.text.trim().isNotEmpty) l,
    ]);
    final texts = {for (final l in lines) l: normalize(l.text)};
    final barcode = _barcode(texts.values);
    final prices = _prices(lines, texts);

    InformedUnitPrice? informed;
    final options = <_Price, PriceKind>{};
    for (final price in prices) {
      final per =
          _perBefore.firstMatch(price.before) ??
          _perBefore.firstMatch(price.around) ??
          _perAfter.firstMatch(price.after);
      final context = '${price.around} ${price.before}';
      if (_tax.hasMatch(context)) continue;
      if (_installment.hasMatch(price.before) ||
          _installment.hasMatch(price.around)) {
        continue;
      }
      if (per != null) {
        informed ??= _informed(price.cents, per);
        continue;
      }
      options[price] = _member.hasMatch(context)
          ? PriceKind.member
          : _conditional.hasMatch('$context ${price.after}')
          ? PriceKind.conditional
          : _original.hasMatch(price.before) || _original.hasMatch(price.around)
          ? PriceKind.original
          : _promo.hasMatch(price.before) || _promo.hasMatch(price.around)
          ? PriceKind.promotional
          : PriceKind.sale;
    }

    final tallest = prices.fold(1.0, (h, p) => max(h, p.line.height));
    double score(MapEntry<_Price, PriceKind> e) =>
        10 * e.key.line.height / tallest +
        (e.key.currency ? 2 : 0) +
        (e.value == PriceKind.promotional ? 3 : 0);
    final main =
        options.entries
            .where(
              (e) =>
                  e.value == PriceKind.sale || e.value == PriceKind.promotional,
            )
            .toList()
          ..sort((a, b) => score(b).compareTo(score(a)));

    var size = _size(lines, texts);
    // O "L" de "ML" some em fontes estreitas; o preço por litro desfaz a dúvida.
    final lostLetter =
        size?.value.unit == MeasureUnit.m &&
        informed?.dimension == Dimension.volume;
    if (lostLetter) {
      final read = size!;
      size = _Size(
        Measurement(read.value.each, MeasureUnit.ml, items: read.value.items),
        read.line,
        read.text,
        read.composite,
      );
    }
    final name = _name(lines, texts, size);
    var price = main.firstOrNull?.key.cents;
    // Sem embalagem e com preço por quilo, o produto é vendido por peso.
    final byWeight =
        size == null &&
        (texts.values.any((t) => RegExp(r'(?<![\d,.]\s?)\bKG\b').hasMatch(t)) ||
            informed?.dimension == Dimension.weight);
    if (price == null && byWeight && informed?.referenceMicro == 1000000) {
      price = informed!.cents;
    }
    final seen = <int>{};
    return ScannedProduct(
      name: name,
      brand: texts.values
          .map((t) => RegExp(r'\bMARCA\s*:\s*(.+)$').firstMatch(t)?.group(1))
          .nonNulls
          .firstOrNull,
      currency: texts.values.any((t) => t.contains(r'US$'))
          ? 'USD'
          : texts.values.any((t) => t.contains('€'))
          ? 'EUR'
          : texts.values.any((t) => RegExp(r'R\s?\$|\bRS\b').hasMatch(t))
          ? 'BRL'
          : null,
      barcode: barcode,
      measurement: size?.value,
      price: price,
      options: [
        for (final e in [
          ...main,
          ...options.entries.where((e) => !main.any((m) => m.key == e.key)),
        ])
          if (seen.add(e.key.cents)) PriceOption(e.key.cents, e.value),
      ],
      informed: informed,
      byWeight: byWeight,
    );
  }

  // Etiquetas costumam imprimir os centavos menores, como um bloco separado.
  static List<LabelLine> _joinSplitPrices(List<LabelLine> lines) {
    final whole = RegExp(r'^\s*(?:R\$\s*)?\d{1,4}\s*[,.]?\s*$');
    final cents = RegExp(r'^\s*[,.]?\s?(\d{2})\s*$');
    final used = <LabelLine>{};
    final joined = <LabelLine>[];
    for (final big in lines.where((l) => whole.hasMatch(l.text))) {
      for (final small in lines) {
        final digits = cents.firstMatch(small.text)?.group(1);
        if (digits == null || small == big || used.contains(small)) continue;
        if (small.height <= big.height * .8 &&
            small.left >= big.right - big.height * .5 &&
            small.left <= big.right + big.height &&
            small.top >= big.top - big.height * .3 &&
            small.top < big.bottom) {
          used.addAll([big, small]);
          final text = big.text.trim().replaceFirst(RegExp(r'[,.]$'), '');
          joined.add(
            LabelLine(
              '$text,$digits',
              big.left,
              big.top,
              small.right - big.left,
              big.height,
            ),
          );
          break;
        }
      }
    }
    return [...joined, ...lines.where((l) => !used.contains(l))];
  }

  static List<_Price> _prices(
    List<LabelLine> lines,
    Map<LabelLine, String> texts,
  ) {
    final prices = <_Price>[];
    for (final line in lines) {
      final text = texts[line]!.replaceAllMapped(
        _splitMoney,
        (m) => '${m[1]} ${m[2]},${m[3]}',
      );
      var previous = 0;
      final found = <_Price>[];
      for (final m in _money.allMatches(text)) {
        final before = text.substring(previous, m.start);
        final after = text.substring(m.end);
        final currency = RegExp('$_currency\\s*\$').hasMatch(before);
        // "1,50 L" é medida e "12,5%" é percentual, não dinheiro.
        if (!currency &&
            RegExp(r'^\s?(ML|L|LT|KG|G|GR|CM|MM|M|%)(?![A-Z])')
                .hasMatch(after)) {
          continue;
        }
        final perContext =
            _perBefore.hasMatch(before) || _perAfter.hasMatch(after);
        if (m[2]!.length == 3 && !currency && !perContext) continue;
        final cents =
            int.parse(m[1]!.replaceAll('.', '')) * 100 +
            int.parse(m[2]!.substring(0, 2));
        if (cents <= 0 || cents > 99999999) continue;
        found.add(
          _Price(
            cents,
            line,
            m.start,
            m.end,
            currency || _currencyBeside(line, lines, texts),
          )..before = before,
        );
        previous = m.end;
      }
      for (final (i, price) in found.indexed) {
        price.after = text.substring(
          price.end,
          i + 1 < found.length ? found[i + 1].start : text.length,
        );
      }
      prices.addAll(found);
    }
    // Rótulos soltos ("DE:", "CLUBE", "VL APROX TRIB") valem para o preço mais próximo.
    for (final label in lines) {
      if (prices.any((p) => p.line == label)) continue;
      final text = texts[label]!;
      if (![
        _tax,
        _installment,
        _member,
        _conditional,
        _original,
        _promo,
        _perBefore,
      ].any((r) => r.hasMatch(text))) {
        continue;
      }
      _Price? nearest;
      var best = double.infinity;
      for (final price in prices) {
        final gap = _gap(label, price.line);
        // No empate, o rótulo costuma ficar acima ou à esquerda do valor.
        final distance =
            gap + (price.line.bottom < label.top ? label.height : 0);
        if (distance < best) {
          best = distance;
          nearest = price;
        }
      }
      if (nearest != null &&
          _gap(label, nearest.line) <=
              1.5 * max(label.height, nearest.line.height)) {
        nearest.around = '${nearest.around} $text'.trim();
      }
    }
    return prices;
  }

  static bool _currencyBeside(
    LabelLine value,
    List<LabelLine> lines,
    Map<LabelLine, String> texts,
  ) => lines.any(
    (l) =>
        _currencyOnly.hasMatch(texts[l]!) &&
        l.top + l.height / 2 > value.top - l.height &&
        l.top + l.height / 2 < value.bottom + l.height &&
        _gap(l, value) <= value.height * 1.5,
  );

  static double _gap(LabelLine a, LabelLine b) {
    final dx = max(0, max(a.left - b.right, b.left - a.right));
    final dy = max(0, max(a.top - b.bottom, b.top - a.bottom));
    return sqrt(dx * dx + dy * dy);
  }

  static InformedUnitPrice _informed(int cents, RegExpMatch per) {
    final word = [for (var i = 1; i <= per.groupCount; i++) per.group(i)]
        .nonNulls
        .first;
    final compact = word.replaceAll(' ', '');
    final hundred = compact.startsWith('100');
    final unit = MeasurementNormalizer.unit(
      hundred ? compact.substring(3) : compact,
    )!;
    return InformedUnitPrice(
      cents,
      hundred ? 100 * unit.micro : 1000000,
      unit.dimension,
    );
  }

  static _Size? _size(List<LabelLine> lines, Map<LabelLine, String> texts) {
    final units = MeasurementNormalizer.pattern;
    const number = r'(\d{1,4}(?:[.,]\d{1,3})?)';
    final composite = RegExp(
      '(?<![A-Z0-9,.\$])(\\d{1,3})\\s*(?:X|(?:UNIDADES|UNID|UND|UN)\\s+DE)\\s*'
      '$number\\s*($units)(?![A-Z0-9])',
    );
    final simple = RegExp('(?<![A-Z0-9,.\$/])$number\\s*($units)(?![A-Z0-9])');
    final ignore = RegExp(
      r'PRECO|LEVE|LEVANDO|A PARTIR|ACIMA|OU MAIS|MAXIMO|LIMITE|POR (LITRO|QUILO|KG|100)|/\s?(L|KG|UN|100)',
    );
    final found = <_Size>[];
    for (final line in lines) {
      final text = texts[line]!;
      if (ignore.hasMatch(text)) continue;
      final multi = composite.allMatches(text).toList();
      for (final m in multi) {
        final each = MeasurementNormalizer.milli(m[2]!);
        final items = int.parse(m[1]!);
        if (each == null || items < 1) continue;
        found.add(
          _Size(
            Measurement(each, MeasurementNormalizer.unit(m[3]!)!, items: items),
            line,
            m[0]!,
            true,
          ),
        );
      }
      if (multi.isNotEmpty) continue;
      for (final m in simple.allMatches(text)) {
        final each = MeasurementNormalizer.milli(m[1]!);
        if (each == null) continue;
        found.add(
          _Size(
            Measurement(each, MeasurementNormalizer.unit(m[2]!)!),
            line,
            m[0]!,
            false,
          ),
        );
      }
    }
    int rank(_Size s) =>
        (s.composite ? 2 : 0) +
        (s.value.unit.dimension == Dimension.count ? 0 : 1);
    found.sort(
      (a, b) => rank(a) != rank(b)
          ? rank(b) - rank(a)
          : b.line.height.compareTo(a.line.height),
    );
    return found.firstOrNull;
  }

  static int _letters(String text) => RegExp('[A-Z]').allMatches(text).length;

  static String? _name(
    List<LabelLine> lines,
    Map<LabelLine, String> texts,
    _Size? size,
  ) {
    bool candidate(LabelLine l) {
      final text = texts[l]!;
      return _letters(text) >= 3 &&
          !_notName.hasMatch(text) &&
          !_money.hasMatch(text) &&
          _letters(text) > RegExp(r'\d').allMatches(text).length &&
          // Texto na vertical é código ou campanha.
          l.width >= l.height;
    }

    final names = lines.where(candidate).toList();
    if (names.isEmpty) return null;
    double score(LabelLine l) => l.height * min(_letters(texts[l]!), 24);
    final best = names.reduce((a, b) => score(a) >= score(b) ? a : b);
    final block = [best];
    var grew = true;
    while (grew) {
      grew = false;
      for (final line in names) {
        if (block.contains(line)) continue;
        if (block.any(
          (other) =>
              (other.height - line.height).abs() <= other.height * .25 &&
              max(0, max(line.top - other.bottom, other.top - line.bottom)) <=
                  other.height * .6 &&
              line.left < other.right &&
              other.left < line.right,
        )) {
          block.add(line);
          grew = true;
        }
      }
    }
    block.sort((a, b) => a.top.compareTo(b.top));
    final parts = <String>[];
    for (final line in block) {
      var text = line.text;
      if (size != null && size.line == line) {
        final i = texts[line]!.indexOf(size.text);
        if (i >= 0) text = text.replaceRange(i, i + size.text.length, ' ');
      }
      parts.add(text);
    }
    final name = parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final clean = name
        .replaceFirst(RegExp(r'[\s,\-/]*\bKG\s*$', caseSensitive: false), '')
        .trim();
    return clean.isEmpty ? null : clean;
  }

  // Aceita só códigos com dígito verificador correto, para não confundir com valores.
  static String? _barcode(Iterable<String> texts) {
    for (final text in texts) {
      final digits = text.replaceAll(' ', '');
      if (RegExp(r'^(\d{8}|\d{12,13})$').hasMatch(digits) && validEan(digits)) {
        return digits;
      }
    }
    return null;
  }

  static bool validEan(String digits) {
    var sum = 0;
    for (var i = 0; i < digits.length - 1; i++) {
      final fromRight = digits.length - 1 - i;
      sum += int.parse(digits[i]) * (fromRight.isOdd ? 3 : 1);
    }
    return (10 - sum % 10) % 10 == int.parse(digits[digits.length - 1]);
  }
}
