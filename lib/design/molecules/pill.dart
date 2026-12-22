import 'package:flutter/material.dart';

import '../foundation.dart';

class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final Glyph? icon;
  const Pill(
    this.label, {
    super.key,
    required this.selected,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          padding: Pad.page,
          side: selected
              ? null
              : const BorderSide(color: InkTone.border, width: Lines.field),
          foregroundColor: selected ? InkTone.canvas : context.ink,
          backgroundColor: selected ? accent : context.surface,
          overlayColor: InkTone.transparent,
          textStyle: Type.lead,
        ),
        onPressed: onPressed,
        child: icon == null
            ? Text(label)
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Gap.s,
                children: [
                  Mark(
                    icon!,
                    color: selected ? InkTone.canvas : InkTone.inputArrow,
                  ),
                  Flexible(child: Text(label)),
                ],
              ),
      ),
    );
  }
}
