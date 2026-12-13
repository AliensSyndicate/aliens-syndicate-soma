import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

/// Round white button floating over the map (settings, layers, recenter).
class FloatingMapButton extends StatelessWidget {
  const FloatingMapButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = Sizes.floatingButton,
    this.background = BackgroundColors.floatingButton,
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
    final Widget body = Material(
      color: background,
      shape: label == null ? const CircleBorder() : const StadiumBorder(),
      elevation: Elevations.floating,
      shadowColor: AppColors.shadow.withValues(alpha: Opacities.shadowStrong),
      child: InkWell(
        customBorder: label == null ? const CircleBorder() : const StadiumBorder(),
        onTap: onPressed,
        child: SizedBox(
          height: size,
          width: label == null ? size : null,
          child: Padding(
            padding: label == null ? Paddings.none : Paddings.buttonSmall,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                AppIcon(icon, size: IconSizes.md, color: foreground),
                if (label != null) ...<Widget>[
                  const SizedBox(width: Spacings.xs),
                  Text(label!, style: TextStyles.bodyStrong.copyWith(color: foreground)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? body : Tooltip(message: tooltip!, child: body);
  }
}
