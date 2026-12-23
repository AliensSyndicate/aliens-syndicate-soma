import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';
import 'sheet.dart';

/// Modal sheet genérico para explicar e solicitar uma permissão do sistema
/// somente no momento em que o recurso for utilizado.
Future<bool> permissionSheet(
  BuildContext context, {
  required String title,
  required String description,
  required String actionLabel,
  String? secondaryLabel,
}) => sheet<bool>(
  context,
  showHeader: false,
  child: Builder(
    builder: (c) => stack([
      Semantics(
        header: true,
        child: AppText(
          title,
          style: Type.heading,
          textAlign: TextAlign.center,
        ),
      ),
      AppText(description, muted: true, textAlign: TextAlign.center),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.s,
        children: [
          SaveButton(
            label: actionLabel,
            onPressed: () => Navigator.pop(c, true),
          ),
          textAction(
            onPressed: () => Navigator.pop(c, false),
            title: secondaryLabel ?? S.notNow,
          ),
        ],
      ),
    ]),
  ),
).then((v) => v ?? false).whenComplete(releaseFocus);
