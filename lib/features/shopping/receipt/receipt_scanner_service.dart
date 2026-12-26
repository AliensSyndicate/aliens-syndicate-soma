import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image/image.dart' as img;

import 'receipt_model.dart';
import 'receipt_ocr_service.dart';
import 'receipt_parser_service.dart';
import 'receipt_qr_service.dart';
import 'receipt_validation_service.dart';

typedef _Prepared = ({String path, String fingerprint, bool blurred});

// Só corrige a orientação: reduzir ou filtrar apagaria as letras miúdas.
Future<_Prepared?> _prepare(String path) => Isolate.run(() async {
  final bytes = await File(path).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final photo = img.bakeOrientation(decoded);
  final target = '$path.receipt.jpg';
  await File(target).writeAsBytes(img.encodeJpg(photo, quality: 95));
  return (
    path: target,
    fingerprint: sha256.convert(bytes).toString(),
    blurred: _sharpness(photo) < 60,
  );
});

// Variância do laplaciano numa cópia reduzida: foto tremida quase não tem bordas.
double _sharpness(img.Image photo) {
  const sample = 600;
  final small = img.grayscale(img.copyResize(photo, width: sample));
  var sum = 0.0, squares = 0.0, count = 0;
  for (var y = 1; y < small.height - 1; y++) {
    for (var x = 1; x < small.width - 1; x++) {
      final edge =
          small.getPixel(x - 1, y).r +
          small.getPixel(x + 1, y).r +
          small.getPixel(x, y - 1).r +
          small.getPixel(x, y + 1).r -
          4 * small.getPixel(x, y).r;
      sum += edge;
      squares += edge * edge;
      count++;
    }
  }
  if (count == 0) return 0;
  final mean = sum / count;
  return squares / count - mean * mean;
}

Future<String?> _enhance(String path) => Isolate.run(() async {
  final decoded = img.decodeImage(await File(path).readAsBytes());
  if (decoded == null) return null;
  final target = '$path.enhanced.jpg';
  await File(target).writeAsBytes(
    img.encodeJpg(
      img.adjustColor(img.grayscale(decoded), contrast: 1.5),
      quality: 95,
    ),
  );
  return target;
});

/// Lê uma foto de nota só no aparelho; as cópias criadas aqui são apagadas.
class ReceiptScannerService {
  final _ocr = ReceiptOcrService();

  Future<ReceiptScan> scan(String path) async {
    final photo = await _prepare(path);
    if (photo == null) {
      return const ReceiptScan('', [], blurred: true);
    }
    String? enhanced;
    try {
      var lines = await _ocr.read(photo.path);
      var found = ReceiptParserService.parse(lines);
      // Papel térmico desbotado: tenta de novo com mais contraste.
      if (_weak(found)) {
        enhanced = await _enhance(photo.path);
        if (enhanced != null) {
          final again = await _ocr.read(enhanced);
          final other = ReceiptParserService.parse(again);
          if (other.items.length > found.items.length ||
              (other.items.length == found.items.length && !_weak(other))) {
            lines = again;
            found = other;
          }
        }
      }
      return ReceiptScan(
        photo.fingerprint,
        lines,
        blurred: photo.blurred,
        qrCode: await _qr(photo.path),
      );
    } finally {
      for (final file in [photo.path, enhanced].nonNulls) {
        await File(file).delete();
      }
    }
  }

  // O QR é opcional: se não for lido, o texto da nota continua valendo.
  static Future<String?> _qr(String path) async {
    final scanner = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
    try {
      final codes = await scanner.processImage(InputImage.fromFilePath(path));
      return codes
          .map((code) => code.rawValue)
          .nonNulls
          .where(ReceiptQrService.isReceiptQr)
          .firstOrNull;
    } catch (_) {
      return null;
    } finally {
      await scanner.close();
    }
  }

  static bool _weak(ReceiptModel receipt) =>
      receipt.items.isEmpty ||
      receipt.unread > 0 ||
      ReceiptValidationService.check(receipt).diverges;

  Future<void> close() => _ocr.close();
}
