import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

import 'label_parser.dart';
import 'scanned_product.dart';

/// Retângulo, em frações da foto, que corresponde à moldura desenhada sobre a
/// câmera. A prévia cobre a tela inteira, então as sobras ficam fora dela.
Rect frameInImage(Rect frame, Size screen, Size image) {
  final scale = [
    screen.width / image.width,
    screen.height / image.height,
  ].reduce((a, b) => a > b ? a : b);
  final shown = image * scale;
  final left = (screen.width - shown.width) / 2;
  final top = (screen.height - shown.height) / 2;
  // Folga para a etiqueta que passa um pouco da moldura.
  final wide = frame.inflate(frame.height * .15);
  return Rect.fromLTRB(
    ((wide.left - left) / shown.width).clamp(0, 1),
    ((wide.top - top) / shown.height).clamp(0, 1),
    ((wide.right - left) / shown.width).clamp(0, 1),
    ((wide.bottom - top) / shown.height).clamp(0, 1),
  );
}

// Devolve o recorte da moldura já na orientação certa, ou nulo se não der.
Future<String?> _crop(String path, Rect frame, Size screen) =>
    Isolate.run(() async {
      final decoded = img.decodeImage(await File(path).readAsBytes());
      if (decoded == null) return null;
      final photo = img.bakeOrientation(decoded);
      final area = frameInImage(
        frame,
        screen,
        Size(photo.width.toDouble(), photo.height.toDouble()),
      );
      final width = (area.width * photo.width).round();
      final height = (area.height * photo.height).round();
      if (width < 50 || height < 50) return null;
      final cut = img.copyCrop(
        photo,
        x: (area.left * photo.width).round(),
        y: (area.top * photo.height).round(),
        width: width,
        height: height,
      );
      final target = '$path.label.jpg';
      await File(target).writeAsBytes(img.encodeJpg(cut, quality: 92));
      return target;
    });

// Fontes estreitas, comuns em etiquetas, só são lidas direito se alargadas.
Future<String?> _widen(String path) => Isolate.run(() async {
  final decoded = img.decodeImage(await File(path).readAsBytes());
  if (decoded == null) return null;
  final photo = img.bakeOrientation(decoded);
  // O teto evita estourar a memória com fotos grandes da galeria.
  final width = (photo.width * 1.5).round().clamp(1, 3200);
  final wide = img.copyResize(
    photo,
    width: width,
    height: (photo.height * width / (photo.width * 1.5)).round(),
    interpolation: img.Interpolation.linear,
  );
  final target = '$path.wide.jpg';
  await File(target).writeAsBytes(img.encodeJpg(wide, quality: 92));
  return target;
});

class TextRecognitionService {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<RecognizedText> recognize(String path) =>
      _recognizer.processImage(InputImage.fromFilePath(path));

  Future<List<LabelLine>> read(String path) async {
    final result = await recognize(path);
    if (kDebugMode) {
      debugPrint('OCR: ${result.text.replaceAll('\n', ' | ')}');
    }
    return [
      for (final block in result.blocks)
        for (final line in block.lines)
          LabelLine(
            line.text,
            line.boundingBox.left,
            line.boundingBox.top,
            line.boundingBox.width,
            line.boundingBox.height,
          ),
    ];
  }

  Future<void> close() => _recognizer.close();
}

class BarcodeRecognitionService {
  final _scanner = BarcodeScanner(
    formats: [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upca,
      BarcodeFormat.upce,
    ],
  );

  Future<String?> read(String path) async {
    final found = await _scanner.processImage(InputImage.fromFilePath(path));
    return found
        .map((b) => b.rawValue)
        .nonNulls
        .where((v) => RegExp(r'^\d{8,13}$').hasMatch(v))
        .firstOrNull;
  }

  Future<void> close() => _scanner.close();
}

/// Lê uma foto de etiqueta só no aparelho; nada é enviado nem guardado.
class LabelScannerService {
  final _text = TextRecognitionService();
  final _barcodes = BarcodeRecognitionService();

  /// [frame] e [screen] limitam a leitura à moldura; sem eles vale a foto toda.
  Future<ScannedProduct> scan(String path, {Rect? frame, Size? screen}) async {
    final cut = frame == null || screen == null
        ? null
        : await _crop(path, frame, screen);
    String? wide;
    try {
      final source = cut ?? path;
      var product = LabelParser.parse(await _text.read(source));
      wide = await _widen(source);
      if (wide != null) {
        product = product.orBetter(LabelParser.parse(await _text.read(wide)));
      }
      // Sem preço no recorte, a etiqueta pode ter passado da moldura.
      if (cut != null && product.price == null) {
        product = product.orBetter(LabelParser.parse(await _text.read(path)));
      }
      final code = await _barcodes.read(source);
      return code == null ? product : product.copyWith(barcode: code);
    } finally {
      for (final file in [cut, wide].nonNulls) {
        await File(file).delete();
      }
    }
  }

  Future<void> close() async {
    await _text.close();
    await _barcodes.close();
  }
}
