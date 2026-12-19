import 'package:flutter/material.dart';

import '../foundation.dart';

/// Botão em pílula usado nos sheets de escolha. O selecionado fica preenchido.
class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;
  const Pill(
    this.label, {
    super.key,
    required this.selected,
    required this.onPressed,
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
        child: Text(label),
      ),
    );
  }
}
