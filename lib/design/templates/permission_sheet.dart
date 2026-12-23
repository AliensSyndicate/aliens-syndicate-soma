import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';
import 'sheet.dart';

/// Modal sheet genérico para explicar e solicitar uma permissão do sistema
/// somente no momento em que o recurso for utilizado.
Future<bool> permissionSheet(
  BuildContext context, {
  required Glyph glyph,
  required String title,
  required String description,
  required String actionLabel,
  String? secondaryLabel,
}) => sheet<bool>(
  context,
  title: title,
  child: Builder(
    builder: (c) => stack([
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.m,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: InkTone.panel,
              borderRadius: Corners.card,
              border: Border.all(color: InkTone.border, width: Lines.thin),
            ),
            child: SizedBox.square(
              dimension: Dim.tap,
              child: Center(
                child: Mark(glyph, color: InkTone.blue, size: Dim.icon),
              ),
            ),
          ),
          Expanded(child: AppText(description, muted: true)),
        ],
      ),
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
