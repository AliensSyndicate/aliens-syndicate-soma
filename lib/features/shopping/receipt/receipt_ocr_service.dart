import 'dart:math';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../label/label_scanner_service.dart';
import '../label/scanned_product.dart';

/// Reconhece o texto no aparelho com o mesmo motor da etiqueta.
class ReceiptOcrService {
  final _text = TextRecognitionService();

  Future<List<LabelLine>> read(String path) async {
    final result = await _text.recognize(path);
    return straighten([
      for (final block in result.blocks)
        for (final line in block.lines) line,
    ]);
  }

  /// Desfaz a inclinação da foto, para as colunas de uma linha ficarem juntas.
  static List<LabelLine> straighten(List<TextLine> lines) {
    double length(Point<int> a, Point<int> b) => a.distanceTo(b);
    final slopes = [
      for (final line in lines)
        if (line.cornerPoints case [final a, final b, _, _] when b.x > a.x)
          atan2(b.y - a.y, b.x - a.x),
    ]..sort();
    final angle = slopes.isEmpty ? 0.0 : slopes[slopes.length ~/ 2];
    return [
      for (final line in lines)
        () {
          final box = line.boundingBox, corners = line.cornerPoints;
          final x = box.center.dx, y = box.center.dy;
          final width = corners.length == 4
              ? length(corners[0], corners[1])
              : box.width;
          final height = corners.length == 4
              ? length(corners[0], corners[3])
              : box.height;
          return LabelLine(
            line.text,
            x * cos(angle) + y * sin(angle) - width / 2,
            y * cos(angle) - x * sin(angle) - height / 2,
            width,
            height,
          );
        }(),
    ];
  }

  Future<void> close() => _text.close();
}
