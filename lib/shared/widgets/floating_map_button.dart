import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

/// Round glass button floating over the map (settings, layers, recenter).
class FloatingMapButton extends StatelessWidget {
  const FloatingMapButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = Sizes.floatingButton,
    this.background = Glass.tint,
    this.foreground = TextColors.primary,
    this.label,
    this.tooltip,
  });

  final AppIconData icon;
  final VoidCallback onPressed;
  final double size;
  final Color background;
  final Color foreground;
  final String? label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(size / 2);
    final Widget body = GlassSurface(
      borderRadius: radius,
      color: background,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: SizedBox(
            height: size,
            width: label == null ? size : null,
            child: Padding(
              padding: label == null
                  ? Paddings.none
                  : const EdgeInsets.symmetric(horizontal: Spacings.xl),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AppIcon(icon, size: IconSizes.md, color: foreground),
                  if (label != null) ...<Widget>[
                    const SizedBox(width: Spacings.xs),
                    Text(
                      label!,
                      style: TextStyles.bodyStrong.copyWith(color: foreground),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? body : Tooltip(message: tooltip!, child: body);
  }
}
