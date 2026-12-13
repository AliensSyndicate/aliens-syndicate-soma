import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'glass_surface.dart';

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

  /// Solid fill; defaults to the glass gradient.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: GlassSurface(
          blur: false,
          color: color,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
          ),
        ),
      );
}
