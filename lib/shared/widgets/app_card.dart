import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = Paddings.card,
    this.margin = Margins.card,
    this.color = BackgroundColors.surface,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: Radii.card,
            boxShadow: Shadows.card,
            border: Border.all(color: BorderColors.divider, width: BorderWidths.thin),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: Radii.card,
            clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
          ),
        ),
      );
}
