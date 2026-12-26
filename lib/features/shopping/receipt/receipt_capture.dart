import 'package:flutter/material.dart';

import '../../../app/permissions.dart';
import '../../../design/ui.dart';
import '../scanner.dart';
import 'receipt_model.dart';

/// Abre a câmera da nota num sheet; devolve nulo se o usuário desistir.
Future<ReceiptScan?> captureReceipt(BuildContext context) async {
  FocusScope.of(context).unfocus();
  final allowed = await AppPermissions.ensure(context, AppPermission.camera);
  if (!context.mounted) return null;
  return sheet<ReceiptScan>(
    context,
    title: S.addReceipt,
    child: Builder(
      builder: (c) => stack([
        ClipRRect(
          borderRadius: Corners.field,
          child: CartScanner(
            labels: false,
            photo: true,
            allowed: allowed,
            onRead: (_, _) {},
            onLabel: (_) {},
            onReceipt: (scan) => Navigator.pop(c, scan),
          ),
        ),
        const AppText(S.receiptPhotoGuide, style: Type.small, muted: true),
      ]),
    ),
  );
}
