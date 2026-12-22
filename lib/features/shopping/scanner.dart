import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../design/ui.dart';

typedef ProductCode = ({String value, String format});

class ProductReader {
  static const formats = [
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.code128,
    BarcodeFormat.code39,
    BarcodeFormat.qrCode,
    BarcodeFormat.dataMatrix,
  ];
  final controller = MobileScannerController(formats: formats);
  static ProductCode? decode(Barcode barcode) {
    final raw = barcode.rawValue;
    if (raw == null || !formats.contains(barcode.format)) return null;
    // QR do padrão GS1: aproveita o código do produto sem abrir o link.
    final gtin = RegExp(r'^https?://[^\s?#]+/01/(\d{8,14})(?:[/?#]|$)')
        .firstMatch(raw)
        ?.group(1);
    if (gtin != null) {
      final value = gtin.length == 14 && gtin.startsWith('0')
          ? gtin.substring(1)
          : gtin;
      return (value: value, format: barcode.format.name);
    }
    if (!const {
      BarcodeType.unknown,
      BarcodeType.text,
      BarcodeType.product,
    }.contains(barcode.type)) {
      return null;
    }
    // Somente identificadores simples. Nunca resolver links ou instruções.
    if (!RegExp(r'^[A-Za-z0-9_-]{1,40}$').hasMatch(raw) ||
        raw.startsWith('000201') ||
        raw.toLowerCase().startsWith('pix')) {
      return null;
    }
    return (value: raw, format: barcode.format.name);
  }
}

class CartScanner extends StatefulWidget {
  /// Chamado a cada leitura; o código vem nulo quando não é de um produto.
  final void Function(String raw, ProductCode? code) onRead;
  const CartScanner({super.key, required this.onRead});
  @override
  State<CartScanner> createState() => _CartScannerState();
}

class _CartScannerState extends State<CartScanner> {
  final reader = ProductReader();
  @override
  void dispose() {
    reader.controller.dispose();
    super.dispose();
  }

  void detect(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty) return;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    // Com vários códigos à vista, vale o primeiro que for de produto.
    final barcode = capture.barcodes.firstWhere(
      (b) => ProductReader.decode(b) != null,
      orElse: () => capture.barcodes.first,
    );
    final raw = barcode.rawValue;
    if (raw != null) widget.onRead(raw, ProductReader.decode(barcode));
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Dim.scannerHeight,
    width: double.infinity,
    child: MobileScanner(
      controller: reader.controller,
      onDetect: detect,
      errorBuilder: (context, error) => Center(
        child: AppText(
          error.errorCode == MobileScannerErrorCode.permissionDenied
              ? S.cameraDenied
              : S.cameraError,
        ),
      ),
    ),
  );
}
