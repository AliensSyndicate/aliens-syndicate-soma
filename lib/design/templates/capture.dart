import 'package:flutter/material.dart';

import '../foundation.dart';

/// Janela da câmera; com [captureLabel], mostra o disparo e a galeria.
class ScanWindow extends StatelessWidget {
  final Widget preview;
  final bool busy, torch, framed;
  final String? captureLabel, busyText;
  final Glyph captureGlyph;
  final VoidCallback? onTorch, onGallery, onCapture;
  const ScanWindow({
    super.key,
    required this.preview,
    required this.busy,
    required this.torch,
    required this.captureLabel,
    required this.captureGlyph,
    this.framed = false,
    this.busyText,
    required this.onTorch,
    required this.onGallery,
    required this.onCapture,
  });

  Widget _action(String tooltip, Glyph glyph, VoidCallback? onTap) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(backgroundColor: InkTone.scrim),
        icon: Mark(glyph, color: InkTone.white),
      );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      preview,
      // Moldura de orientação; a foto inteira continua sendo lida.
      if (framed)
        IgnorePointer(
          child: Padding(
            padding: Pad.frame,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: InkTone.white, width: Lines.strong),
                borderRadius: Corners.field,
              ),
            ),
          ),
        ),
      if (busy)
        Center(
          child: busyText == null
              ? const CircularProgressIndicator()
              : ColoredBox(
                  color: InkTone.scrim,
                  child: Padding(
                    padding: Pad.panel,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Gap.m,
                      children: [
                        const CircularProgressIndicator(),
                        AppText(busyText!, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
        ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: Pad.tile,
          child: Row(
            mainAxisAlignment: captureLabel != null
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            children: [
              if (captureLabel != null)
                _action(S.fromGallery, Symbols.gallery, onGallery),
              if (captureLabel != null)
                Flexible(
                  child: FilledButton.icon(
                    onPressed: onCapture,
                    style: FilledButton.styleFrom(
                      backgroundColor: InkTone.lime,
                      foregroundColor: InkTone.forest,
                    ),
                    icon: Mark(captureGlyph, color: InkTone.forest),
                    label: Text(
                      captureLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              _action(
                S.torch,
                torch ? Symbols.torch : Symbols.torchOff,
                onTorch,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
