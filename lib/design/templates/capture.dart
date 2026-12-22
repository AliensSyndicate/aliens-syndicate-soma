import 'package:flutter/material.dart';

import '../foundation.dart';

/// Janela da câmera; [labels] mostra o disparo e a galeria das etiquetas.
class ScanWindow extends StatelessWidget {
  final Widget preview;
  final bool busy, torch, labels;
  final VoidCallback? onTorch, onGallery, onCapture;
  const ScanWindow({
    super.key,
    required this.preview,
    required this.busy,
    required this.torch,
    required this.labels,
    required this.onTorch,
    required this.onGallery,
    required this.onCapture,
  });

  Widget _action(String tooltip, Glyph glyph, VoidCallback? onTap) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(backgroundColor: InkTone.scrim),
        icon: Mark(glyph, color: InkTone.text),
      );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      preview,
      if (busy) const Center(child: CircularProgressIndicator()),
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: Pad.tile,
          child: Row(
            mainAxisAlignment: labels
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            children: [
              if (labels) _action(S.fromGallery, Symbols.gallery, onGallery),
              if (labels)
                Flexible(
                  child: FilledButton.icon(
                    onPressed: onCapture,
                    style: FilledButton.styleFrom(
                      backgroundColor: InkTone.text,
                      foregroundColor: InkTone.canvas,
                    ),
                    icon: const Mark(Symbols.tag, color: InkTone.canvas),
                    label: const Text(
                      S.capture,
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
