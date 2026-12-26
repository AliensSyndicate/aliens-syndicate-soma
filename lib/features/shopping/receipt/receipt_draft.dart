import 'package:flutter/foundation.dart';

import 'receipt_document.dart';
import 'receipt_model.dart';
import 'receipt_parser_service.dart';

/// Nota lida e ainda não confirmada: nada daqui é gravado.
class ReceiptDraft extends ChangeNotifier {
  var _rows = <String>[];
  var _parsed = const ReceiptModel();
  final fingerprints = <String>{};
  final _edited = <int, ReceiptItemModel>{};
  final _removed = <int>{};
  final _manual = <ReceiptItemModel>[];
  var _nextManual = -1;
  String? _store;
  DateTime? _date;
  bool blurred = false;
  bool photographed = false;
  String? _qrCode;

  /// Dados completos da leitura, no formato de intercâmbio.
  Map<String, dynamic> get document =>
      ReceiptDocument.build(_rows, receipt, qrCode: _qrCode);

  /// Acrescenta uma nota lida; a mesma nota é ignorada.
  bool add(ReceiptScan scan) {
    if (!fingerprints.add(scan.fingerprint)) return false;
    if (scan.parsed != null) {
      _parsed = scan.parsed!;
      blurred = false;
      notifyListeners();
      return true;
    }
    photographed = true;
    _qrCode ??= scan.qrCode;
    _rows = ReceiptParserService.mergeParts(
      _rows,
      ReceiptParserService.assembleRows(scan.lines),
    );
    _parsed = ReceiptParserService.parseRows(_rows);
    blurred = blurred || scan.blurred;
    notifyListeners();
    return true;
  }

  ReceiptModel get receipt => ReceiptModel(
    store: _store ?? _parsed.store,
    date: _date ?? _parsed.date,
    items: [
      for (final item in _parsed.items)
        if (!_removed.contains(item.key)) _edited[item.key] ?? item,
      ..._manual,
    ],
    total: _parsed.total,
    discount: _parsed.discount,
    surcharge: _parsed.surcharge,
    unread: _parsed.unread,
  );

  bool get incomplete =>
      _parsed.unread > 0 ||
      _parsed.items.isEmpty ||
      (blurred && _parsed.total == null);

  void rename(String value) => _store = value;
  void date(DateTime? value) {
    _date = value;
    notifyListeners();
  }

  void put(ReceiptItemModel item) {
    final index = _manual.indexWhere((m) => m.key == item.key);
    if (index >= 0) {
      _manual[index] = item;
    } else if (item.key < 0) {
      _manual.add(item);
    } else {
      _edited[item.key] = item;
    }
    notifyListeners();
  }

  int newKey() => _nextManual--;

  void remove(int key) {
    _manual.removeWhere((m) => m.key == key);
    if (key >= 0) _removed.add(key);
    notifyListeners();
  }
}
