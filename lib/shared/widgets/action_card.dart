import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'spring_motion.dart';

/// A rounded card that works as a button: an icon on top and its title at the
/// bottom, with an optional description and control (such as a switch).
///
/// Fills the space it is given, so it takes the size of its grid cell.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final AppIconData icon;
  final String title;
  final String? body;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? TextColors.danger : TextColors.primary;
    return SpringPress(
      enabled: onTap != null,
      pressedScale: 0.96,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Spacings.lg),
          decoration: ShapeDecoration(
            color: BackgroundColors.surfaceMuted,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(Radii.xl + Radii.sm),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppIcon(
                icon,
                color: danger ? TextColors.danger : TextColors.secondary,
              ),
              const Spacer(),
              Text(title, style: TextStyles.bodyStrong.copyWith(color: color)),
              if (body != null) ...<Widget>[
                const SizedBox(height: Spacings.xxxs),
                Text(body!, style: TextStyles.caption),
              ],
              if (trailing != null) ...<Widget>[
                const SizedBox(height: Spacings.sm),
                Align(alignment: Alignment.centerLeft, child: trailing),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
