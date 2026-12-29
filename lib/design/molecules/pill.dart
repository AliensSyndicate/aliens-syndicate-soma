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
    final fg = selected ? InkTone.forest : context.forest;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
          side: BorderSide.none,
          foregroundColor: fg,
          backgroundColor: selected ? InkTone.lime : context.accentSoft,
          overlayColor: InkTone.transparent,
          textStyle: Type.body.copyWith(
            fontWeight: selected ? Weight.semibold : Weight.medium,
          ),
        ),
        onPressed: onPressed,
        child: icon == null
            ? Text(label)
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Gap.s,
                children: [
                  Mark(icon!, color: fg, size: 18),
                  Flexible(child: Text(label)),
                ],
              ),
      ),
    );
  }
}
