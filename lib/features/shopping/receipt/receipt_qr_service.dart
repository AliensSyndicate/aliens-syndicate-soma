import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../finance/domain/money.dart';
import 'receipt_model.dart';

/// Lê o QR Code de uma NFC-e brasileira e extrai os dados da página da SEFAZ.
abstract final class ReceiptQrService {
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'pt-BR,pt;q=0.9',
  };

  /// Trocado nos testes para evitar chamadas de rede.
  static Future<ReceiptScan> Function(String raw) fetch = _fetchHttp;

  /// Aceita apenas links HTTP(S) de portais governamentais (.gov.br).
  static bool isReceiptQr(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    return host.endsWith('.gov.br');
  }

  /// Usa a chave de acesso de 44 dígitos como identidade da nota.
  static String fingerprint(String raw) {
    final trimmed = raw.trim();
    final key = RegExp(r'\d{44}').firstMatch(trimmed)?.group(0);
    return key ?? trimmed;
  }

  static Future<ReceiptScan> _fetchHttp(
    String raw, {
    http.Client? client,
  }) async {
    final trimmed = raw.trim();
    if (!isReceiptQr(trimmed)) {
      throw const FormatException('QR Code fora do domínio SEFAZ');
    }
    final ownClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse(trimmed);
      final body = await _getHtml(httpClient, uri);
      var parsed = parseHtml(body);
      if (parsed.items.isEmpty) {
        final iframeUrl = _iframeUrl(body, uri);
        if (iframeUrl != null && isReceiptQr(iframeUrl.toString())) {
          final inner = await _getHtml(httpClient, iframeUrl);
          parsed = parseHtml(inner);
        }
      }
      return ReceiptScan(fingerprint(trimmed), const [], parsed: parsed);
    } finally {
      if (ownClient) httpClient.close();
    }
  }

  static Future<String> _getHtml(http.Client client, Uri uri) async {
    final response = await client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'SEFAZ retornou HTTP ${response.statusCode}',
        uri,
      );
    }
    return _decodeBody(response);
  }

  static String _decodeBody(http.Response response) {
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('iso-8859-1') ||
        contentType.contains('latin1') ||
        contentType.contains('windows-1252')) {
      return latin1.decode(response.bodyBytes);
    }
    try {
      return utf8.decode(response.bodyBytes);
    } on FormatException {
      return latin1.decode(response.bodyBytes);
    }
  }

  static Uri? _iframeUrl(String rawHtml, Uri base) {
    final doc = html_parser.parse(rawHtml);
    for (final frame in doc.querySelectorAll('iframe[src]')) {
      final src = frame.attributes['src']?.trim();
      if (src != null && src.isNotEmpty) {
        return base.resolve(src);
      }
    }
    return null;
  }

  /// Interpreta o HTML retornado pelos principais portais estaduais de NFC-e.
  static ReceiptModel parseHtml(String rawHtml) {
    final doc = html_parser.parse(rawHtml);
    final store = _parseStore(doc);
    final date = _parseDate(doc);
    var items = _parseSvrsItems(doc);
    if (items.isEmpty) items = _parseMgItems(doc);
    if (items.isEmpty) items = _parseTabularItems(doc);
    final totals = _parseTotals(doc);
    return ReceiptModel(
      store: store,
      date: date,
      items: items,
      total: totals.total,
      discount: totals.discount,
      surcharge: totals.surcharge,
    );
  }

  static String? _parseStore(Document doc) {
    const selectors = [
      '#u20',
      '.txtTopo',
      '#nomeEmitente',
      '.NFCCabecalho_SubTitulo',
      'h4.text-center',
      'th.text-center b',
      'th.text-center',
    ];
    for (final selector in selectors) {
      for (final el in doc.querySelectorAll(selector)) {
        final cleaned = _cleanSpaces(el.text);
        if (cleaned.length >= 2 &&
            !RegExp(
              r'^(CNPJ|DOCUMENTO AUXILIAR|DANFE|NFC-?E|NOTA FISCAL)',
              caseSensitive: false,
            ).hasMatch(cleaned)) {
          return _titleCase(cleaned);
        }
      }
    }
    return null;
  }

  static DateTime? _parseDate(Document doc) {
    final fullText = _cleanSpaces(doc.body?.text ?? '');
    final emission = RegExp(
      r'Emiss[ãa]o[^0-9]{0,30}(\d{2}/\d{2}/\d{4})',
      caseSensitive: false,
    ).firstMatch(fullText)?.group(1);
    if (emission != null) return _parseBrDate(emission);
    final infos = _cleanSpaces(doc.querySelector('#infos')?.text ?? '');
    final fallback = RegExp(r'\b(\d{2}/\d{2}/\d{4})\b').firstMatch(infos);
    if (fallback != null) return _parseBrDate(fallback.group(1)!);
    return null;
  }

  /// Layout padrão SVRS / SP / RJ / PR / SC / BA / CE / GO / PE / ES / MT.
  static List<ReceiptItemModel> _parseSvrsItems(Document doc) {
    final rows = doc.querySelectorAll('#tabResult tr, tr[id^="Item"]');
    final items = <ReceiptItemModel>[];
    for (final row in rows) {
      final nameEl = row.querySelector('.txtTit, .txtTit2');
      if (nameEl == null) continue;
      final name = _cleanProductName(nameEl.text);
      if (name.isEmpty) continue;

      final qtyText = row.querySelector('.Rqtd')?.text ?? '';
      final unitText = row.querySelector('.RUN')?.text ?? '';
      final unitPriceText = row.querySelector('.RvlUnit')?.text ?? '';
      final totalText = row.querySelector('.valor')?.text ?? '';

      final units = _parseMilli(qtyText) ?? 1000;
      final unit = _parseUnit(unitText);
      final unitPrice = _parseCentsValue(unitPriceText);
      final total =
          _parseCentsValue(totalText) ??
          (unitPrice != null ? (unitPrice * units + 500) ~/ 1000 : null);
      if (total == null || total <= 0) continue;

      items.add(
        ReceiptItemModel(
          key: items.length,
          name: name,
          units: units,
          unit: unit,
          unitPrice: unitPrice,
          total: total,
        ),
      );
    }
    return items;
  }

  /// Layout do portal NFC-e de MG (`tbody#myTable`).
  static List<ReceiptItemModel> _parseMgItems(Document doc) {
    final rows = doc.querySelectorAll('#myTable tr');
    final items = <ReceiptItemModel>[];
    for (final row in rows) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 4) continue;
      final titleEl = cells[0].querySelector('h7, strong, b');
      final rawName = titleEl?.text ?? cells[0].text.split('(Código').first;
      final name = _cleanProductName(rawName);
      if (name.isEmpty) continue;

      final units = _parseMilli(cells[1].text) ?? 1000;
      final unit = _parseUnit(cells[2].text);
      final total = _parseCentsValue(cells[3].text);
      if (total == null || total <= 0) continue;

      items.add(
        ReceiptItemModel(
          key: items.length,
          name: name,
          units: units,
          unit: unit,
          total: total,
        ),
      );
    }
    return items;
  }

  /// Layout tabular genérico (6 colunas: código, descrição, qtd, un, unit, total).
  static List<ReceiptItemModel> _parseTabularItems(Document doc) {
    final items = <ReceiptItemModel>[];
    for (final row in doc.querySelectorAll('table tr')) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 6) continue;
      final name = _cleanProductName(cells[1].text);
      if (name.isEmpty ||
          RegExp(r'^(descri[çc][ãa]o|produto)$', caseSensitive: false)
              .hasMatch(name)) {
        continue;
      }
      final units = _parseMilli(cells[2].text);
      final unit = _parseUnit(cells[3].text);
      final unitPrice = _parseCentsValue(cells[4].text);
      final total = _parseCentsValue(cells[5].text);
      if (units == null || total == null || total <= 0) continue;

      items.add(
        ReceiptItemModel(
          key: items.length,
          name: name,
          units: units,
          unit: unit,
          unitPrice: unitPrice,
          total: total,
        ),
      );
    }
    return items;
  }

  static ({int? total, int discount, int surcharge}) _parseTotals(
    Document doc,
  ) {
    int? payable, subtotal;
    var discount = 0, surcharge = 0;

    for (final line in doc.querySelectorAll(
      '#totalNota #linhaTotal, #totalNota tr, .linhaTotal',
    )) {
      final text = _cleanSpaces(line.text).toLowerCase();
      final valueEl = line.querySelector('.totalNumb, .txtMax, td:last-child');
      final cents = _parseCentsValue(valueEl?.text ?? line.text);
      if (cents == null) continue;
      if (text.contains('valor a pagar')) {
        payable = cents;
      } else if (text.contains('valor total')) {
        subtotal = cents;
      } else if (text.contains('desconto')) {
        discount = cents;
      } else if (text.contains('acréscimo') || text.contains('acrescimo')) {
        surcharge = cents;
      }
    }

    if (payable == null && subtotal == null) {
      final fullText = _cleanSpaces(doc.body?.text ?? '');
      payable = _matchMoney(
        fullText,
        r'Valor\s+a\s+pagar[^0-9]{0,20}(\d[\d.,]*)',
      );
      subtotal = _matchMoney(
        fullText,
        r'Valor\s+total[^0-9]{0,20}(\d[\d.,]*)',
      );
      if (discount == 0) {
        discount =
            _matchMoney(fullText, r'Descontos?[^0-9]{0,20}(\d[\d.,]*)') ?? 0;
      }
      if (surcharge == 0) {
        surcharge =
            _matchMoney(fullText, r'Acr[ée]scimos?[^0-9]{0,20}(\d[\d.,]*)') ??
            0;
      }
    }

    return (
      total: payable ?? subtotal,
      discount: discount,
      surcharge: surcharge,
    );
  }

  static int? _matchMoney(String text, String pattern) {
    final match = RegExp(pattern, caseSensitive: false).firstMatch(text);
    return match == null ? null : _parseCentsValue(match.group(1)!);
  }

  static int? _parseCentsValue(String raw) {
    final matches = RegExp(r'\d+(?:\.\d{3})*,\d{2}|\d+\.\d{2}').allMatches(raw);
    if (matches.isEmpty) return null;
    final token = matches.last.group(0)!;
    if (token.contains(',')) return parseCents(token);
    return parseCents(token.replaceAll('.', ','));
  }

  static int? _parseMilli(String raw) {
    final match = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(raw);
    if (match == null) return null;
    final normalized = match.group(1)!.replaceAll(',', '.');
    final value = double.tryParse(normalized);
    if (value == null || value <= 0) return null;
    return (value * 1000).round();
  }

  static String? _parseUnit(String raw) {
    final cleaned = _cleanSpaces(raw)
        .replaceFirst(RegExp(r'^UN\s*:?\s*', caseSensitive: false), '')
        .trim()
        .toUpperCase();
    if (cleaned.isEmpty || cleaned.length > 6) return null;
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(cleaned)) return null;
    return cleaned;
  }

  static DateTime? _parseBrDate(String raw) {
    final parts = raw.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    final date = DateTime(year, month, day);
    if (date.day != day || date.month != month || date.year != year) {
      return null;
    }
    return date;
  }

  static String _cleanSpaces(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _cleanProductName(String text) {
    final cleaned = _cleanSpaces(text)
        .replaceFirst(RegExp(r'\s*\(C[óo]digo:.*$', caseSensitive: false), '')
        .trim();
    return cleaned.isEmpty ? '' : _titleCase(cleaned);
  }

  static String _titleCase(String text) {
    if (text != text.toUpperCase()) return text;
    return text
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
