import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../design/ui.dart';
import 'label/scanned_product.dart';
import 'receipt/receipt_model.dart';
import 'receipt/receipt_qr_service.dart';
import 'scan_camera.dart';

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

  /// Chamado quando a foto da etiqueta rende algum dado.
  final ValueChanged<ScannedProduct> onLabel;

  /// Na aba de etiqueta a câmera só fotografa; códigos à vista são ignorados.
  final bool labels;

  /// Presente somente na aba da nota fiscal.
  final ValueChanged<ReceiptScan>? onReceipt;

  /// Fotografa a nota inteira em vez de procurar códigos.
  final bool photo;

  /// Falso quando a câmera não foi permitida; resta a galeria.
  final bool allowed;
  const CartScanner({
    super.key,
    required this.onRead,
    required this.onLabel,
    required this.labels,
    this.onReceipt,
    this.photo = false,
    this.allowed = true,
  });
  @override
  State<CartScanner> createState() => _CartScannerState();
}

class _CartScannerState extends State<CartScanner> with WidgetsBindingObserver {
  final camera = ScanCamera.create();
  bool ready = false, busy = false, torch = false, starting = false;
  String? error;
  String? _lastReceiptRaw;
  DateTime? _lastReceiptAt;

  bool get receipt => widget.onReceipt != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.allowed) {
      start();
    } else {
      error = S.cameraDenied;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    camera.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!ready && widget.allowed) start();
    } else if (state == AppLifecycleState.inactive && ready) {
      setState(() => ready = torch = false);
      camera.stop();
    }
  }

  Future<void> start() async {
    if (starting) return;
    starting = true;
    try {
      await camera.start(detect);
      if (!mounted) return await camera.stop();
      setState(() {
        ready = true;
        error = null;
      });
    } on CameraException catch (e) {
      if (mounted) {
        setState(
          () => error = e.code.startsWith('CameraAccess')
              ? S.cameraDenied
              : S.cameraError,
        );
      }
    } finally {
      starting = false;
    }
  }

  bool get current => mounted && ModalRoute.of(context)?.isCurrent == true;

  void detect(List<Barcode> codes) {
    if (widget.labels || widget.photo || busy || codes.isEmpty || !current)
      return;
    if (receipt && _detectReceiptQr(codes)) return;
    // Com vários códigos à vista, vale o primeiro que for de produto.
    final barcode = codes.firstWhere(
      (b) => ProductReader.decode(b) != null,
      orElse: () => codes.first,
    );
    final raw = barcode.rawValue;
    if (raw != null) widget.onRead(raw, ProductReader.decode(barcode));
  }

  bool _detectReceiptQr(List<Barcode> codes) {
    final qr = codes
        .where(
          (b) =>
              b.format == BarcodeFormat.qrCode &&
              b.rawValue != null &&
              ReceiptQrService.isReceiptQr(b.rawValue!),
        )
        .firstOrNull;
    final raw = qr?.rawValue?.trim();
    if (raw == null || raw.isEmpty) return false;
    final now = DateTime.now();
    // Evita repetir a mesma leitura em quadros seguidos.
    if (raw == _lastReceiptRaw &&
        _lastReceiptAt != null &&
        now.difference(_lastReceiptAt!) < const Duration(seconds: 3)) {
      return true;
    }
    _lastReceiptRaw = raw;
    _lastReceiptAt = now;
    readReceipt(() => ReceiptQrService.fetch(raw));
    return true;
  }

  // Em debug, RenderBox.size guarda o próprio RenderBox e não passa para o isolate.
  Size get window => Size.copy((context.findRenderObject()! as RenderBox).size);

  Future<void> label(Future<ScannedProduct?> Function() source) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final product = await source();
      if (product == null || !current || !widget.labels) return;
      if (product.isEmpty) {
        message(context, S.labelUnread, status: MessageStatus.error);
      } else {
        widget.onLabel(product);
      }
    } catch (e, stack) {
      debugPrint('Leitura de etiqueta: $e\n$stack');
      if (mounted) message(context, S.labelFailed, status: MessageStatus.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> readReceipt(Future<ReceiptScan?> Function() source) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final scan = await source();
      if (scan == null || !current || !receipt) return;
      if (scan.isEmpty) {
        message(context, S.receiptUnread, status: MessageStatus.error);
      } else {
        widget.onReceipt!(scan);
      }
    } catch (e, stack) {
      debugPrint('Leitura de nota: $e\n$stack');
      if (mounted) {
        message(context, S.receiptUnread, status: MessageStatus.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> toggleTorch() async {
    try {
      await camera.setTorch(!torch);
      if (mounted) setState(() => torch = !torch);
    } on CameraException {
      if (mounted) message(context, S.noTorch, status: MessageStatus.info);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.photo ? Dim.receiptHeight : Dim.scannerHeight,
    width: double.infinity,
    child: ScanWindow(
      preview: error != null
          ? Center(child: AppText(error!))
          : ready
          ? camera.preview()
          : const SizedBox.shrink(),
      busy: busy,
      torch: torch,
      onTorch: ready && !busy ? toggleTorch : null,
      captureLabel: widget.photo
          ? S.takePhoto
          : widget.labels
          ? S.capture
          : null,
      captureGlyph: widget.photo ? Symbols.receipt : Symbols.tag,
      framed: widget.photo,
      busyText: !widget.labels && receipt ? S.readingReceipt : null,
      onGallery: busy
          ? null
          : widget.photo
          ? () => readReceipt(camera.pickReceipt)
          : widget.labels
          ? () => label(camera.pickLabel)
          : null,
      onCapture: !ready || busy
          ? null
          : widget.photo
          ? () => readReceipt(camera.readReceipt)
          : widget.labels
          ? () => label(() => camera.readLabel(window))
          : null,
    ),
  );
}
