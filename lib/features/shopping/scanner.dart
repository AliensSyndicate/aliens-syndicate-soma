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

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final reader = ProductReader();
  bool done = false;
  @override
  void dispose() {
    reader.controller.dispose();
    super.dispose();
  }

  Future<void> detect(BarcodeCapture capture) async {
    if (done || capture.barcodes.isEmpty) return;
    final code = ProductReader.decode(capture.barcodes.first);
    done = true;
    try {
      await reader.controller.stop();
    } on MobileScannerException {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        message(context, S.cameraError);
        Navigator.pop(context);
      }
      return;
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (code == null) message(context, S.invalidCode);
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppText(S.scan)),
    body: MobileScanner(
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
