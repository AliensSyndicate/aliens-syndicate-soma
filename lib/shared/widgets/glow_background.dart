import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';

/// Soft lime light behind the content, the glow the glass panels sit on.
class GlowBackground extends StatelessWidget {
  const GlowBackground({super.key, required this.child, this.alignment = const Alignment(0.9, -0.8)});

  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: <Widget>[
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 0.8,
                  colors: <Color>[
                    BackgroundColors.brandSoft,
                    BackgroundColors.brandSoft.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      );
}
