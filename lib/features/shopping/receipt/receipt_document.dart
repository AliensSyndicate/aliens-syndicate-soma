import '../label/label_parser.dart';
import 'receipt_model.dart';
import 'receipt_parser_service.dart';
import 'receipt_validation_service.dart';

/// Monta o retorno estruturado de uma NF-e ou NFC-e a partir das linhas do OCR.
/// O que não foi lido fica nulo, nunca zero.
abstract final class ReceiptDocument {
  static const _amount =
      r'(?<![\d.,])(\d{1,3}(?:\.\d{3})+|\d{1,7})[.,](\d{2})(?![\d%])';
  static final _money = RegExp(_amount);
  static const _methods = {
    'cash': r'DINHEIRO',
    'pix': r'\bPIX\b|PAGAMENTO INSTANTANEO',
    'creditCard': r'CREDITO',
    'debitCard': r'DEBITO',
    'foodVoucher': r'ALIMENTACAO',
    'mealVoucher': r'REFEICAO',
    'voucher': r'VOUCHER',
    'other': r'^\W*OUTROS',
  };

  static Map<String, dynamic> build(
    List<String> rows,
    ReceiptModel receipt, {
    String? qrCode,
  }) {
    final text = [for (final row in rows) LabelParser.normalize(row)];
    final warnings = <String>[];

    String? first(String pattern, [List<String>? source]) {
      final regex = RegExp(pattern);
      for (final line in source ?? text) {
        final m = regex.firstMatch(line);
        if (m != null) return (m.groupCount == 0 ? m[0] : m[1])?.trim();
      }
      return null;
    }

    int? amount(String label, {String? except}) {
      final wanted = RegExp(label);
      for (var i = 0; i < text.length; i++) {
        if (!wanted.hasMatch(text[i])) continue;
        if (except != null && RegExp(except).hasMatch(text[i])) continue;
        // O valor pode ter ficado sozinho na linha de baixo.
        var found = _money.allMatches(text[i]).lastOrNull;
        if (found == null && i + 1 < text.length) {
          found = RegExp('^\\W*(?:R\\\$\\s*)?$_amount\\s*\$')
              .firstMatch(text[i + 1]);
        }
        if (found != null) return _cents(found);
      }
      return null;
    }

    final key = _accessKey(qrCode, text);
    if (key.invalid) warnings.add('Chave de acesso ilegível ou inválida.');
    final accessKey = key.value;
    final model =
        accessKey?.substring(20, 22) ??
        (text.any((l) => RegExp(r'NFC-?E\b|DE CONSUMIDOR').hasMatch(l))
            ? '65'
            : text.any(
                (l) =>
                    RegExp(r'DANFE|\bNF-?E\b|NOTA FISCAL ELETRONICA')
                        .hasMatch(l),
              )
            ? '55'
            : null);

    final consumerAt = text.indexWhere(
      (l) =>
          RegExp(r'CONSUMIDOR\s*[:\-]|\bCPF\b|DESTINATARIO').hasMatch(l) &&
          !l.contains('NOTA FISCAL'),
    );
    final consumer = consumerAt < 0 ? '' : text[consumerAt];
    // Os dados do emitente vêm antes dos do consumidor.
    final header = consumerAt < 0 ? text : text.sublist(0, consumerAt);
    const cnpjPattern = r'\d{2}\.?\d{3}\.?\d{3}\s?/\s?\d{4}\s?-?\s?\d{2}';
    final cnpj =
        _digits(first(cnpjPattern, header)) ?? accessKey?.substring(6, 20);
    if (cnpj != null && !_validCnpj(cnpj)) {
      warnings.add('CNPJ do estabelecimento precisa de conferência.');
    }

    String? original(String pattern) {
      final i = header.indexWhere(RegExp(pattern).hasMatch);
      return i < 0 ? null : rows[i].trim();
    }

    final street = original(
      r'^\W*(RUA|R\.|AV\b|AV\.|AVENIDA|ROD\.|RODOVIA|PRACA|TRAV|ALAMEDA|ESTRADA)',
    );
    final parts = street?.split(RegExp(r'\s*(?:,| - )\s*')) ?? const [];
    final numberAt = parts.indexWhere(
      (p) => RegExp(r'^(\d+|S/?N)\b', caseSensitive: false).hasMatch(p),
    );
    final cityState = RegExp(
      r'([A-ZÀ-Ú][A-ZÀ-Ú .]{2,})\s*[-/]\s*(AC|AL|AP|AM|BA|CE|DF|ES|GO|MA|MT|MS|MG|PA|PB|PR|PE|PI|RJ|RN|RS|RO|RR|SC|SP|SE|TO)\b\s*$',
      caseSensitive: false,
    );
    RegExpMatch? city;
    for (var i = 0; i < header.length && city == null; i++) {
      final tail = rows[i].split(',').last.split(' - ');
      city = cityState.firstMatch(
        tail.length > 1 ? tail.sublist(tail.length - 2).join(' - ') : tail.last,
      );
    }

    final issued = _issuedAt(text);
    final items = receipt.items;
    final calculated = <String>[
      for (final (i, item) in items.indexed)
        for (final field in item.calculated) 'items[$i].$field',
    ];
    final check = ReceiptValidationService.check(receipt);
    for (final (i, item) in items.indexed) {
      if (item.doubts.isNotEmpty) {
        warnings.add('Item ${i + 1} precisa de revisão.');
      }
    }
    if (receipt.unread > 0) warnings.add('Há produtos sem valor legível.');
    if (check.diverges) warnings.add('A soma dos itens difere do total.');

    final shipping = amount(r'^\W*FRETE');
    final extras = receipt.surcharge - (shipping ?? 0);
    final discount =
        amount(r'^\W*(DESCONTOS?\b|VALOR DESCONTO)', except: 'ITEM') ??
        (receipt.discount > 0 ? receipt.discount : null);
    final payments = [
      for (final MapEntry(key: method, value: pattern) in _methods.entries)
        if (text.any(RegExp(pattern).hasMatch))
          {'method': method, 'amount': _decimal(amount(pattern))},
    ];
    final count = first(r'(?:ITENS|QUANTIDADE TOTAL)\D*?(\d{1,4})\s*$');
    final review = warnings.isNotEmpty;

    return {
      'documentType': model == '65'
          ? 'NFC-e'
          : model == '55'
          ? 'NF-e'
          : null,
      'documentNumber': accessKey != null
          ? '${int.parse(accessKey.substring(25, 34))}'
          : first(r'(?:NFC?-?E\s*(?:N[O°º.]*)?|NUMERO)\s*:?\s*(\d{1,9})\b'),
      'series': accessKey != null
          ? '${int.parse(accessKey.substring(22, 25))}'
          : first(r'SERIE\s*:?\s*(\d{1,3})\b'),
      'accessKey': accessKey,
      'authorizationProtocol': _digits(
        first(r'PROTOCOLO[^\d]*(\d{3} ?\d{12})(?!\d)'),
      ),
      'issuedAt': issued,
      'qrCode': qrCode,
      'merchant': {
        'tradeName': receipt.store,
        'legalName': original(r'\b(LTDA|EIRELI|EPP|S[./]?A)\b\.?|COMERCIO DE'),
        'cnpj': cnpj,
        'stateRegistration': _digits(
          first(
            r'(?:\bI\.?E\.?|INSCR[A-Z.]* ESTADUAL)\s*:?\s*([\d.\-/]{8,18})',
            header,
          ),
        ),
        'phone': first(r'(\(?\b\d{2}\)?\s?9?\d{4}-\d{4})\b', header),
        'address': {
          'street': parts.firstOrNull,
          'number': numberAt < 0 ? null : parts[numberAt].split(' ').first,
          'district': numberAt < 0 || numberAt + 1 >= parts.length
              ? null
              : parts[numberAt + 1],
          'city': city?[1]?.trim(),
          'state': city?[2]?.toUpperCase(),
          'zipCode': _digits(first(r'\b(\d{2}\.?\d{3}-\d{3})\b', header)),
        },
      },
      'consumer': {
        'cpf': _digits(
          RegExp(r'\d{3}\.?\d{3}\.?\d{3}-?\d{2}(?!\d)')
              .firstMatch(consumer)?[0],
        ),
        'cnpj': _digits(RegExp(cnpjPattern).firstMatch(consumer)?[0]),
      },
      'items': [
        for (final item in items)
          {
            'sequence': item.sequence,
            'code': item.code,
            'barcode': item.barcode,
            'description':
                item.description ?? (item.name.isEmpty ? null : item.name),
            'quantity': item.calculated.contains('quantity')
                ? null
                : item.units / 1000,
            'unit': item.calculated.contains('quantity') ? null : item.unit,
            'unitPrice': item.calculated.contains('unitPrice')
                ? null
                : item.exactPrice != null
                ? item.exactPrice! / 10000
                : _decimal(item.unitPrice),
            'grossAmount': _decimal(item.grossAmount ?? item.total),
            'discount': _decimal(item.discount),
            'netAmount': _decimal(item.total),
            'requiresReview': item.doubts.isNotEmpty,
          },
      ],
      'totals': {
        'itemCount': count == null ? null : int.parse(count),
        'subtotal': _decimal(
          amount(r'^\W*(SUB\s?-?\s?TOTAL|(VALOR|VL\.?) TOTAL DOS PRODUTOS)'),
        ),
        'discount': _decimal(discount),
        'additionalCharges': extras > 0 ? extras / 100 : null,
        'shipping': _decimal(shipping),
        'total': _decimal(receipt.total),
        'paidAmount': _decimal(amount(r'^\W*VALOR PAGO\b')),
        'change': _decimal(amount(r'^\W*TROCO')),
      },
      'payments': payments,
      'validation': {
        'isConsistent': receipt.total == null ? null : !check.diverges,
        'requiresReview': review,
        'calculatedFields': calculated,
        'warnings': warnings,
      },
      'rawText': rows.join('\n'),
    };
  }

  static double? _decimal(int? cents) => cents == null ? null : cents / 100;

  static int _cents(Match m) =>
      int.parse('${m[1]!.replaceAll('.', '')}${m[2]}');

  static String? _digits(String? value) {
    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
    return digits.isEmpty ? null : digits;
  }

  /// Chave de 44 dígitos, do QR Code ou impressa em grupos.
  static ({String? value, bool invalid}) _accessKey(
    String? qrCode,
    List<String> text,
  ) {
    var invalid = false;
    final candidates = [
      ?qrCode,
      for (var i = 0; i < text.length; i++)
        // A chave pode quebrar em duas linhas.
        for (final line in [
          text[i],
          if (i + 1 < text.length) '${text[i]} ${text[i + 1]}',
        ])
          line.replaceAll(RegExp(r'(?<=\d)\s+(?=\d)'), ''),
    ];
    for (final candidate in candidates) {
      for (final m in RegExp(r'(?<!\d)\d{44}(?!\d)').allMatches(candidate)) {
        if (isAccessKey(m[0]!)) return (value: m[0], invalid: false);
        invalid = true;
      }
    }
    return (value: null, invalid: invalid);
  }

  static bool isAccessKey(String key) {
    if (!RegExp(r'^\d{44}$').hasMatch(key)) return false;
    var sum = 0;
    for (var i = 0; i < 43; i++) {
      sum += int.parse(key[42 - i]) * (2 + i % 8);
    }
    final digit = 11 - sum % 11;
    return int.parse(key[43]) == (digit >= 10 ? 0 : digit);
  }

  static bool _validCnpj(String cnpj) {
    if (!RegExp(r'^\d{14}$').hasMatch(cnpj)) return false;
    bool matches(int size) {
      var sum = 0;
      for (var i = 0; i < size; i++) {
        sum += int.parse(cnpj[size - 1 - i]) * (2 + i % 8);
      }
      final rest = sum % 11;
      return int.parse(cnpj[size]) == (rest < 2 ? 0 : 11 - rest);
    }

    return matches(12) && matches(13);
  }

  /// Data de emissão em ISO 8601; ignora autorização, vencimento e impressão.
  static String? _issuedAt(List<String> text) {
    final usable = text.where(
      (l) => !RegExp(r'VALID|VENC|PROMO|AUTORIZ|PROTOCOLO|IMPRESS').hasMatch(l),
    );
    final preferred = [
      ...usable.where((l) => RegExp(r'EMISS|EMITIDA').hasMatch(l)),
      ...usable,
    ];
    for (final line in preferred) {
      final date = ReceiptParserService.parseRows([line]).date;
      if (date == null) continue;
      final time = RegExp(r'(?<!\d)([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?')
          .firstMatch(line);
      final day = date.toIso8601String().substring(0, 10);
      return time == null
          ? day
          : '${day}T${time[1]}:${time[2]}:${time[3] ?? '00'}';
    }
    return null;
  }
}
