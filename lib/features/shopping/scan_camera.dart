import 'dart:io';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart'
    as mlkit;
import 'package:mobile_scanner/mobile_scanner.dart';

import 'label/label_scanner_service.dart';
import 'label/scanned_product.dart';
import 'receipt/receipt_model.dart';
import 'receipt/receipt_scanner_service.dart';

/// Uma só câmera para QR Code, código de barras, etiqueta e nota fiscal.
abstract class ScanCamera {
  /// Trocado nos testes, que não têm câmera.
  static ScanCamera Function() create = DeviceScanCamera.new;

  Future<void> start(ValueChanged<List<Barcode>> onCodes);
  Future<void> stop();
  Widget preview();
  Future<void> setTorch(bool on);

  /// Fotografa o que está na janela de tamanho [window] e interpreta.
  Future<ScannedProduct> readLabel(Size window);

  /// Nulo quando o usuário não escolhe nenhuma imagem.
  Future<ScannedProduct?> pickLabel();

  /// Fotografa a nota inteira e reconhece o texto.
  Future<ReceiptScan> readReceipt();

  /// Nulo quando o usuário não escolhe nenhuma imagem.
  Future<ReceiptScan?> pickReceipt();
  Future<void> dispose();
}

class DeviceScanCamera implements ScanCamera {
  CameraController? _camera;
  LabelScannerService? _labels;
  ReceiptScannerService? _receipts;
  Future<void>? _reading;
  bool _detecting = false, _capturing = false;
  final _codes = mlkit.BarcodeScanner(
    formats: [
      for (final format in [
        mlkit.BarcodeFormat.ean13,
        mlkit.BarcodeFormat.ean8,
        mlkit.BarcodeFormat.upca,
        mlkit.BarcodeFormat.upce,
        mlkit.BarcodeFormat.code128,
        mlkit.BarcodeFormat.code39,
        mlkit.BarcodeFormat.qrCode,
        mlkit.BarcodeFormat.dataMatrix,
      ])
        format,
    ],
  );

  LabelScannerService get labels => _labels ??= LabelScannerService();

  @override
  Future<void> start(ValueChanged<List<Barcode>> onCodes) async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw CameraException('empty', null);
    final back = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    final camera = CameraController(
      back,
      // Etiquetas têm letras miúdas; 1080p não basta para o recorte.
      ResolutionPreset.ultraHigh,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );
    try {
      await camera.initialize();
      await camera.setFlashMode(FlashMode.off);
      await camera.startImageStream((image) => _detect(image, camera, onCodes));
    } catch (_) {
      await camera.dispose();
      rethrow;
    }
    _camera = camera;
  }

  // Um quadro por vez; os que chegam durante a análise são descartados.
  Future<void> _detect(
    CameraImage image,
    CameraController camera,
    ValueChanged<List<Barcode>> onCodes,
  ) async {
    if (_detecting || _capturing) return;
    _detecting = true;
    try {
      final found = await _codes.processImage(
        mlkit.InputImage.fromBytes(
          bytes: image.planes.first.bytes,
          metadata: mlkit.InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: _rotation(camera),
            format: Platform.isAndroid
                ? mlkit.InputImageFormat.nv21
                : mlkit.InputImageFormat.bgra8888,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        ),
      );
      if (_camera != camera || found.isEmpty) return;
      onCodes([
        for (final code in found)
          Barcode(
            rawValue: code.rawValue,
            format: BarcodeFormat.fromRawValue(code.format.rawValue),
            type: BarcodeType.fromRawValue(code.type.index),
          ),
      ]);
    } catch (_) {
      // Um quadro ilegível não interrompe a leitura dos próximos.
    } finally {
      _detecting = false;
    }
  }

  static mlkit.InputImageRotation _rotation(CameraController camera) {
    final sensor = camera.description.sensorOrientation;
    final device = switch (camera.value.deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    return mlkit.InputImageRotationValue.fromRawValue(
          Platform.isAndroid ? (sensor - device + 360) % 360 : sensor,
        ) ??
        mlkit.InputImageRotation.rotation0deg;
  }

  @override
  Widget preview() {
    final camera = _camera;
    final sensor = camera?.value.previewSize;
    if (camera == null || sensor == null) return const SizedBox.shrink();
    return Builder(
      builder: (context) {
        final portrait =
            MediaQuery.orientationOf(context) == Orientation.portrait;
        return FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox.fromSize(
            size: portrait ? sensor.flipped : sensor,
            child: CameraPreview(camera),
          ),
        );
      },
    );
  }

  @override
  Future<void> setTorch(bool on) async =>
      _camera?.setFlashMode(on ? FlashMode.torch : FlashMode.off);

  @override
  Future<ScannedProduct> readLabel(Size window) => _shoot(
    (path) => labels.scan(path, frame: Offset.zero & window, screen: window),
  );

  @override
  Future<ScannedProduct?> pickLabel() => _pick(labels.scan);

  ReceiptScannerService get receipts => _receipts ??= ReceiptScannerService();

  @override
  Future<ReceiptScan> readReceipt() => _shoot(receipts.scan);

  @override
  Future<ReceiptScan?> pickReceipt() => _pick(receipts.scan);

  Future<T> _shoot<T>(Future<T> Function(String path) read) async {
    final camera = _camera;
    if (camera == null) throw CameraException('closed', null);
    _capturing = true;
    final reading = () async {
      final path = (await camera.takePicture()).path;
      try {
        return await read(path);
      } finally {
        await File(path).delete();
      }
    }();
    _reading = reading.then((_) {}, onError: (_) {});
    try {
      return await reading;
    } finally {
      _capturing = false;
    }
  }

  Future<T?> _pick<T>(Future<T> Function(String path) read) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final path = files.firstOrNull?.path;
    if (path == null) return null;
    final reading = read(path);
    _reading = reading.then((_) {}, onError: (_) {});
    try {
      return await reading;
    } finally {
      // O seletor entrega uma cópia no cache do app.
      final copy = File(path);
      if (await copy.exists()) await copy.delete();
    }
  }

  @override
  Future<void> stop() async {
    final camera = _camera;
    _camera = null;
    await camera?.dispose();
  }

  @override
  Future<void> dispose() async {
    await stop();
    // Só encerra o reconhecimento depois da leitura em andamento.
    await _reading;
    await _codes.close();
    await _labels?.close();
    await _receipts?.close();
  }
}
