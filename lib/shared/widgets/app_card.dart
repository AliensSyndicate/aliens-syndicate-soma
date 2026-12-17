import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = Paddings.card,
    this.margin = Margins.card,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final EdgeInsets margin;

  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? BackgroundColors.surface,
            borderRadius: Radii.card,
            boxShadow: Shadows.card,
          ),
          child: ClipRRect(
            borderRadius: Radii.card,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      );
}
