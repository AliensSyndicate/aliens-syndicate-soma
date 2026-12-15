import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';
import 'spring_motion.dart';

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
    this.showBadge = false,
  });

  final AppIconData icon;
  final VoidCallback onPressed;
  final double size;
  final Color background;
  final Color foreground;
  final String? label;
  final String? tooltip;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(size / 2);
    final bool isPrimaryBrand =
        background == BackgroundColors.brand || background == AppColors.primary;
    final Widget content = Material(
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
    );
    final Widget surface = isPrimaryBrand
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: BackgroundColors.brandGradient,
              borderRadius: radius,
              boxShadow: Shadows.floating,
            ),
            child: content,
          )
        : GlassSurface(borderRadius: radius, color: background, child: content);
    final Widget body = showBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              surface,
              Positioned(
                top: 1,
                right: 1,
                child: IgnorePointer(
                  child: ElasticPopIn(
                    beginScale: 0.2,
                    duration: MotionDurations.spring,
                    child: Container(
                      key: const ValueKey<String>('floating-button-badge'),
                      width: Sizes.statusDot,
                      height: Sizes.statusDot,
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : surface;
    final Widget interactive = SpringPress(pressedScale: 0.90, child: body);
    return tooltip == null
        ? interactive
        : Tooltip(message: tooltip!, child: interactive);
  }
}
