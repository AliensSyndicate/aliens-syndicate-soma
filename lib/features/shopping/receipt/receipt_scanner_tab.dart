import 'package:flutter/material.dart';

import '../scanner.dart';
import 'receipt_model.dart';

/// Conteúdo da aba Nota: a mesma câmera, com enquadramento de nota fiscal.
class ReceiptScannerTab extends StatelessWidget {
  final ValueChanged<ReceiptScan> onReceipt;
  const ReceiptScannerTab({super.key, required this.onReceipt});

  @override
  Widget build(BuildContext context) => CartScanner(
    labels: false,
    onRead: (_, _) {},
    onLabel: (_) {},
    onReceipt: onReceipt,
  );
}
