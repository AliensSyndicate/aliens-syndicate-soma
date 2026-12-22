import 'dart:math';

import '../label/label_parser.dart';
import '../label/scanned_product.dart';
import 'receipt_model.dart';

class _Row {
  final String raw, text;

  /// Algum dígito foi deduzido de uma letra trocada pelo OCR.
  final bool corrected;
  const _Row(this.raw, this.text, this.corrected);
}

/// Interpreta as linhas reconhecidas numa nota fiscal ou cupom.
abstract final class ReceiptParserService {
  static const _units =
      'UNID|UND|UN|KGS|KG|GR|G|LTA|LT|L|ML|CXA|CX|PCT|PC|PÇ|FD|DZ|PAR|PT|BDJ|BD|BJ|SC|GFA|GF|FR|EMB|KIT|RL|MT|M';
  static const _amount = r'(?:\d{1,3}(?:[.,]\d{3})+|\d{1,7})';
  static const _money = '$_amount[.,]\\d{2}(?![\\d%]|[.,]\\d)';
  static const _price = '$_amount[.,]\\d{2,3}(?![\\d%]|[.,]\\d)';
  static const _quantity = r'(?<![\d.,])(\d{1,4}(?:[.,]\d{1,4})?)';

  static final _times = RegExp(
    '$_quantity\\s*(?:($_units)\\b\\.?)?\\s*[X*×]\\s*(?:($_units)\\b\\.?\\s*)?'
    '(?:R\\\$\\s*)?($_price)(?:\\s*=?\\s*(?:R\\\$\\s*)?($_money))?\\s*\$',
  );
  static final _columns = RegExp(
    '$_quantity\\s*($_units)\\b\\.?\\s+(?:R\\\$\\s*)?($_price)\\s+'
    '(?:R\\\$\\s*)?($_money)\\s*\$',
  );
  static final _leadingCount = RegExp(r'^(\d{1,2})\s*X\s+(?=.*[A-Z]{2})');
  static final _trailingMoney = RegExp(
    '(?:(?:R\\\$\\s*)?($_money)\\s+)?(?:R\\\$\\s*)?(?<![\\d.,])($_money)\\s*\$',
  );
  static final _anyMoney = RegExp('(?<![\\d.,])$_money');
  static final _code = RegExp(
    r'^\s*(?:(?:\d{1,3}\s+)?\d{4,14}\s+|0\d{1,2}\s+)',
  );

  static final _columnTitles = RegExp(
    r'DESCRI.*(QTD|QTDE|VL|VALOR|TOTAL|UNIT)|\bITEM\b.*\bCOD|^\s*#?\s*COD.*DESC',
  );
  static final _footer = RegExp(
    r'^\W*(SUB\s?-?\s?TOTAL|TOTAL\b|VALOR (TOTAL|A PAGAR|PAGO)|VL\.? TOTAL|'
    r'QTD\.?E?\.? (TOTAL )?DE ITENS|QUANTIDADE TOTAL|FORMAS? DE PAGAMENTO)',
  );
  static final _discount = RegExp(
    r'^\W*(VL\.? |VALOR )?DESC(ONTO|ONTOS|\.|\b)',
  );
  static final _netValue = RegExp(r'^\W*(VALOR|VL\.?) ?LIQ');
  static final _surcharge = RegExp(
    r'^\W*(ACRESCIMOS?\b|SERVICO\b|TAXA D[EA] (SERVICO|ENTREGA)|TX\.? (SERV|ENTREGA)|GORJETA|COUVERT|FRETE\b)',
  );
  static final _ignored = RegExp(
    r'CNPJ|\bCPF\b|CHAVE|PROTOCOLO|ICMS|IBPT|\bTRIB|IMPOSTO|OPERADOR|CONSUMIDOR|TROCO|'
    r'HTTP|WWW\.|AUTORIZA|\bDANFE\b|DOCUMENTO AUXILIAR|NOTA FISCAL|CUPOM FISCAL|'
    r'\bNFC?-?E\b|\bSERIE\b|EMISSAO|OBRIGAD|VOLTE SEMPRE|INSCR|\bI\.?E\.?:|FANTASIA',
  );
  static final _address = RegExp(
    r'^\W*(RUA|R\.|AV\b|AV\.|AVENIDA|ROD\.|RODOVIA|PRACA|TRAV|ALAMEDA|ESTRADA)|'
    r'\bCEP\b|\bBAIRRO\b|\bFONE\b|\bTEL\b|TELEFONE|\d{5}-\d{3}|\(\d{2}\)\s?\d{4}',
  );
  static final _company = RegExp(
    r'\b(LTDA|EIRELI|EPP|ME|S[./]?A)\b\.?|COMERCIO DE|\bCIA\b',
  );

  static final _business = RegExp(
    r'MERCAD|MERCEARIA|ATACAD|FARMACIA|DROGA|RESTAURANTE|PADARIA|PANIFIC|LANCHONETE|'
    r'PIZZARIA|CHURRASC|ACOUGUE|HORTIFRUTI|SACOLAO|EMPORIO|LOJA|MAGAZINE|POSTO|LTDA|EIRELI',
  );

  static ReceiptModel parse(List<LabelLine> input) =>
      parseRows(assembleRows(input));

  /// Junta numa mesma linha os trechos que o OCR separou em colunas.
  static List<String> assembleRows(List<LabelLine> input) {
    double middle(LabelLine l) => l.top + l.height / 2;
    final lines = [
      for (final l in input)
        if (l.text.trim().isNotEmpty) l,
    ]..sort((a, b) => middle(a).compareTo(middle(b)));
    final rows = <List<LabelLine>>[];
    for (final line in lines) {
      final row = rows.lastOrNull;
      if (row != null &&
          (middle(line) - middle(row.last)).abs() <
              min(line.height, row.last.height) * .6 &&
          row.every(
            (o) =>
                min(o.right, line.right) - max(o.left, line.left) <
                min(o.width, line.width) * .5,
          )) {
        row.add(line);
      } else {
        rows.add([line]);
      }
    }
    return [
      for (final row in rows)
        (row..sort((a, b) => a.left.compareTo(b.left)))
            .map((l) => l.text.trim())
            .join(' '),
    ];
  }

  /// Une fotos parciais da mesma nota, descartando o trecho repetido.
  static List<String> mergeParts(List<String> first, List<String> next) {
    // A primeira e a última linha de cada foto podem sair cortadas.
    for (var size = min(first.length, next.length); size > 0; size--) {
      for (var cut = 0; cut <= 2; cut++) {
        for (var skip = 0; skip <= 2; skip++) {
          final start = first.length - cut - size;
          if (start < 0 || skip + size > next.length) continue;
          if (size == 1 && next[skip].length < 12) continue;
          var same = true;
          for (var i = 0; i < size && same; i++) {
            same = _similar(first[start + i], next[skip + i]);
          }
          if (same) {
            return [
              ...first.sublist(0, start + size),
              ...next.sublist(skip + size),
            ];
          }
        }
      }
    }
    return [...first, ...next];
  }

  static bool _similar(String a, String b) {
    String clean(String s) =>
        LabelParser.normalize(s).replaceAll(RegExp(r'[^A-Z0-9]'), '');
    String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
    final x = clean(a), y = clean(b);
    // Valores diferentes nunca são a mesma linha.
    if (x.isEmpty || digits(x) != digits(y)) return false;
    var previous = List.generate(y.length + 1, (i) => i);
    for (var i = 1; i <= x.length; i++) {
      final current = [i];
      for (var j = 1; j <= y.length; j++) {
        current.add(
          min(
            min(current[j - 1] + 1, previous[j] + 1),
            previous[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1),
          ),
        );
      }
      previous = current;
    }
    return previous.last <= max(x.length, y.length) * .2;
  }

  static _Row _row(String text) {
    var raw = text
        .replaceAllMapped(
          RegExp(r'(\d)(?:\s*([,.])\s+|\s+([,.]))([\dOo]{2})(?![\dOo])'),
          (m) => '${m[1]}${m[2] ?? m[3]}${m[4]}',
        )
        .trim();
    // Alíquotas, tributos entre parênteses e letras de tributação.
    raw = raw
        .replaceAll(RegExp(r'\(\s*(?:R\$)?\s*[\d.,]+\s*\)'), ' ')
        .replaceFirstMapped(
          RegExp(r'(\d[.,]\d{2})(?:\s+[A-Z]{1,2}\d{0,2}(?:[.,]\d+%)?)$'),
          (m) => m[1]!,
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    var normal = LabelParser.normalize(raw);
    normal = normal.replaceAllMapped(
      RegExp(r'(?<=\d[,.]\d?)[SB](?![A-Z])'),
      (m) => m[0] == 'S' ? '5' : '8',
    );
    int count(String s) => RegExp(r'\d').allMatches(s).length;
    return _Row(raw, normal, count(normal) != count(raw));
  }

  static int _cents(String value) {
    final digits = value.replaceAll(RegExp(r'[^\d]'), '');
    final decimals = value.length - value.lastIndexOf(RegExp(r'[.,]')) - 1;
    final number = int.parse(digits);
    return decimals == 3 ? (number + 5) ~/ 10 : number;
  }

  static int? _units1000(String value) {
    final parts = value.replaceAll(',', '.').split('.');
    final milli =
        int.parse(parts.first) * 1000 +
        (parts.length == 2
            ? int.parse(parts[1].padRight(3, '0').substring(0, 3))
            : 0);
    return milli > 0 && milli < 100000000 ? milli : null;
  }

  static String? _unit(String? value) => switch (value) {
    null => null,
    'UND' || 'UNID' => 'UN',
    'KGS' => 'KG',
    'GR' => 'G',
    'LT' => 'L',
    'CXA' => 'CX',
    'PÇ' => 'PC',
    _ => value,
  };

  static int _times1000(int units, int price) => (units * price + 500) ~/ 1000;

  static String? _name(String raw) {
    var name = raw
        .replaceFirst(_code, '')
        .replaceAll(RegExp(r'^[\s\-*.:#|]+|[\s\-*.:=|]+$'), '')
        .replaceFirst(RegExp(r'\s*R\$$'), '')
        .trim();
    if (RegExp('[A-Za-zÀ-ú]').allMatches(name).length < 2) return null;
    // Cupons imprimem tudo em maiúsculas.
    if (name == name.toUpperCase()) {
      name = name
          .split(' ')
          .map((word) {
            final lower = word.toLowerCase();
            final size = RegExp(r'^(\d+(?:[.,]\d+)?)(kg|g|mg|ml|l)$')
                .firstMatch(lower);
            if (size != null) {
              return '${size[1]}${size[2] == 'l' ? 'L' : size[2]}';
            }
            return lower.isEmpty
                ? lower
                : lower[0].toUpperCase() + lower.substring(1);
          })
          .join(' ');
    }
    return name;
  }

  static DateTime? _date(List<_Row> rows) {
    final pattern = RegExp(
      r'(?<!\d)(?:(\d{2})[/\-.](\d{2})[/\-.](\d{4}|\d{2})|(\d{4})-(\d{2})-(\d{2}))(?![\d/])',
    );
    DateTime? read(_Row row) {
      for (final m in pattern.allMatches(row.text)) {
        final iso = m[4] != null;
        var year = int.parse(iso ? m[4]! : m[3]!);
        if (year < 100) year += 2000;
        final month = int.parse(iso ? m[5]! : m[2]!);
        final day = int.parse(iso ? m[6]! : m[1]!);
        final date = DateTime(year, month, day);
        if (date.day == day &&
            date.month == month &&
            year >= 2000 &&
            !date.isAfter(DateTime.now().add(const Duration(days: 1)))) {
          return date;
        }
      }
      return null;
    }

    final usable = rows.where(
      (r) => !RegExp(r'VALID|VENC|PROMO|ATE ').hasMatch(r.text),
    );
    for (final row in usable.where((r) => r.text.contains('EMISS'))) {
      if (read(row) case final date?) return date;
    }
    return usable.map(read).nonNulls.firstOrNull;
  }

  static _Row? _storeRow(List<_Row> header) {
    final candidates = header.where((r) {
      final letters = RegExp('[A-Z]').allMatches(r.text).length;
      return letters >= 3 &&
          letters > RegExp(r'\d').allMatches(r.text).length &&
          !_ignored.hasMatch(r.text) &&
          !_address.hasMatch(r.text) &&
          !_anyMoney.hasMatch(r.text) &&
          !_times.hasMatch(r.text) &&
          !_columnTitles.hasMatch(r.text);
    }).toList();
    // O nome fantasia costuma vir sem o sufixo da razão social.
    return candidates
            .take(3)
            .where((r) => !_company.hasMatch(r.text))
            .firstOrNull ??
        candidates.firstOrNull;
  }

  static ReceiptModel parseRows(List<String> input) {
    final rows = [for (final text in input) _row(text)];
    final titles = rows.indexWhere((r) => _columnTitles.hasMatch(r.text));

    // O cabeçalho termina nos títulos das colunas, no último dado do emitente
    // ou logo antes do primeiro valor.
    var start = titles + 1;
    if (titles < 0) {
      var first = rows.indexWhere((r) => _anyMoney.hasMatch(r.text));
      if (first < 0) first = rows.length;
      for (var i = 0; i < first; i++) {
        if (_ignored.hasMatch(rows[i].text) ||
            _address.hasMatch(rows[i].text)) {
          start = i + 1;
        }
      }
    }

    String? fantasy;
    for (final row in rows) {
      final m = RegExp(r'FANTASIA\s*:?\s*(?=\S)').firstMatch(row.text);
      if (m != null && m.end < row.raw.length) {
        fantasy = row.raw.substring(m.end);
        break;
      }
    }
    var headerEnd = titles >= 0 ? titles : start;
    if (titles < 0 && start == 0) {
      // Sem cabeçalho, só um nome de comércio é aceito como estabelecimento.
      headerEnd = rows.isNotEmpty && _business.hasMatch(rows.first.text)
          ? 1
          : 0;
    }
    final storeRow = _storeRow(rows.sublist(0, headerEnd));
    if (storeRow != null && titles < 0 && start == 0) start = 1;

    final items = <ReceiptItemModel>[];
    // Linhas de descrição ainda sem valor.
    final pending = <int>[];
    var unread = 0, discount = 0, surcharge = 0, totalRank = -1;
    int? total;
    var footer = false;
    // O último item ainda pode receber preço, quantidade ou desconto.
    var simple = false;

    void drop() {
      unread += pending.where((i) => _code.hasMatch(rows[i].raw)).length;
      pending.clear();
    }

    void add(
      int index,
      String own, {
      required int? units,
      required String? unit,
      required int? unitPrice,
      required int? printed,
    }) {
      var name = _name(own);
      var key = index;
      if (name == null && pending.isNotEmpty) {
        final used = pending.sublist(max(0, pending.length - 3));
        name = _name(used.map((i) => rows[i].raw).join(' '));
        key = used.first;
        pending.removeRange(pending.length - used.length, pending.length);
      }
      drop();
      final computed = units == null || unitPrice == null
          ? null
          : _times1000(units, unitPrice);
      final value = printed ?? computed;
      if (name == null || units == null || value == null) {
        unread++;
        return;
      }
      items.add(
        ReceiptItemModel(
          key: key,
          name: name,
          units: units,
          unit: unit ?? 'UN',
          unitPrice: unitPrice,
          total: value,
          doubts: {
            if (printed == null) ReceiptField.total,
            // Arredondar ou truncar o centavo é normal.
            if (computed != null && (computed - value).abs() > 1) ...{
              ReceiptField.quantity,
              ReceiptField.price,
            },
            if (rows[index].corrected) ReceiptField.total,
            if (name.length < 3) ReceiptField.name,
          },
        ),
      );
    }

    for (var i = start; i < rows.length; i++) {
      final row = rows[i], text = row.text;
      final values = _anyMoney.allMatches(text).toList();
      final last = values.isEmpty ? null : _cents(values.last[0]!);

      if (_surcharge.hasMatch(text)) {
        if (last != null) surcharge += last;
        drop();
        simple = false;
        continue;
      }
      if (_footer.hasMatch(text) && (items.isNotEmpty || last != null)) {
        footer = true;
      }
      if (_discount.hasMatch(text) || (footer && text.contains('DESCONTO'))) {
        final value =
            last ?? (i + 1 < rows.length ? _loneMoney(rows[i + 1].text) : null);
        if (value == null || value == 0) continue;
        if (last == null) i++;
        if (footer ||
            items.isEmpty ||
            RegExp(r'GERAL|TOTAL|SUBTOTAL').hasMatch(text)) {
          discount = value;
        } else {
          final item = items.last;
          final gross = item.unitPrice == null
              ? item.total
              : _times1000(item.units, item.unitPrice!);
          // Se o impresso já é líquido, não desconta de novo.
          if ((item.total - (gross - value)).abs() > 1 && item.total >= value) {
            items.last = item.copyWith(total: item.total - value);
          }
        }
        continue;
      }
      if (footer) {
        final rank = text.contains('A PAGAR')
            ? 3
            : RegExp(r'ITENS|TRIB|DESC|PAGO|APROX').hasMatch(text)
            ? -1
            : RegExp(r'^\W*SUB').hasMatch(text)
            ? 0
            : RegExp(r'^\W*(VALOR|VL\.?) TOTAL').hasMatch(text)
            ? 1
            : RegExp(r'^\W*TOTAL\b').hasMatch(text)
            ? 2
            : -1;
        if (rank > totalRank) {
          final value =
              last ??
              (i + 1 < rows.length ? _loneMoney(rows[i + 1].text) : null);
          if (value != null) {
            total = value;
            totalRank = rank;
          }
        }
        continue;
      }
      if (_netValue.hasMatch(text)) {
        if (last != null && items.isNotEmpty) {
          items.last = items.last.copyWith(total: last);
        }
        continue;
      }
      if (_ignored.hasMatch(text) || _columnTitles.hasMatch(text)) {
        drop();
        simple = false;
        continue;
      }

      final detail = _times.firstMatch(text) ?? _columns.firstMatch(text);
      if (detail != null) {
        final times = detail.pattern == _times;
        final units = _units1000(detail[1]!);
        final unit = _unit(times ? detail[2] ?? detail[3] : detail[2]);
        final price = _cents(detail[times ? 4 : 3]!);
        final printedText = detail[times ? 5 : 4];
        final printed = printedText == null ? null : _cents(printedText);
        final own = row.raw.substring(0, min(detail.start, row.raw.length));
        // "PRODUTO 49,80" seguido de "2 x 24,90" é um item só.
        if (simple &&
            units != null &&
            pending.isEmpty &&
            _name(own) == null &&
            (_times1000(units, price) - items.last.total).abs() <= 1) {
          final item = items.last;
          items.last = ReceiptItemModel(
            key: item.key,
            name: item.name,
            units: units,
            unit: unit ?? 'UN',
            unitPrice: price,
            total: item.total,
            doubts: item.doubts,
          );
        } else {
          add(
            i,
            own,
            units: units,
            unit: unit,
            unitPrice: price,
            printed: printed,
          );
        }
        simple = false;
        continue;
      }

      final end = _trailingMoney.firstMatch(text);
      if (end != null) {
        var own = row.raw.substring(0, min(end.start, row.raw.length));
        final value = _cents(end[2]!);
        final printedPrice = end[1] == null ? null : _cents(end[1]!);
        if (_name(own) == null && pending.isEmpty) {
          // Total sozinho abaixo da linha de quantidade.
          if (items.isNotEmpty &&
              items.last.doubts.contains(ReceiptField.total)) {
            final item = items.last;
            items.last = item.copyWith(
              total: value,
              doubts: {...item.doubts}..remove(ReceiptField.total),
            );
          }
          continue;
        }
        final count = _leadingCount.firstMatch(text);
        var units = 1000;
        if (count != null && _units1000(count[1]!) != null) {
          units = _units1000(count[1]!)!;
          own = own.substring(min(count.end, own.length));
        }
        final before = items.length;
        add(
          i,
          own,
          units: units,
          unit: null,
          unitPrice: printedPrice ?? (value * 1000 + units ~/ 2) ~/ units,
          printed: value,
        );
        simple = items.length > before && count == null;
        continue;
      }

      // "2 UN X" sem preço legível.
      if (RegExp(
        r'\d\s*('
        '$_units'
        r')?\s*X\s',
      ).hasMatch(text)) {
        unread++;
        pending.clear();
        simple = false;
        continue;
      }
      if (_address.hasMatch(text)) {
        drop();
      } else if (RegExp('[A-Z]{2}').hasMatch(text) && row != storeRow) {
        pending.add(i);
      }
    }
    if (!footer) drop();

    return ReceiptModel(
      store: _name(fantasy ?? storeRow?.raw ?? ''),
      date: _date(rows),
      items: items,
      total: total,
      discount: discount,
      surcharge: surcharge,
      unread: unread,
    );
  }

  static int? _loneMoney(String text) {
    final m = RegExp('^\\W*(?:R\\\$\\s*)?($_money)\\s*\$').firstMatch(text);
    return m == null ? null : _cents(m[1]!);
  }
}
