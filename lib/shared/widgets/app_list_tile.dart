import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';
import 'glass_surface.dart';

/// Row used by every list: leading visual, title, subtitle, trailing widget.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.leadingIcon,
    this.leadingIconColor = TextColors.secondary,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.titleColor = TextColors.primary,
    this.dense = false,
    this.showDivider = true,
    this.backgroundColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final AppIconData? leadingIcon;
  final Color leadingIconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final Color titleColor;
  final bool dense;
  final bool showDivider;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final Widget? lead =
        leading ??
        (leadingIcon == null
            ? null
            : AppIcon(
                leadingIcon!,
                size: IconSizes.md,
                color: leadingIconColor,
              ));
    return Material(
      color: backgroundColor ?? Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(
            minHeight: dense ? Heights.listTileCompact : Heights.listTile,
          ),
          padding: Paddings.listTile,
          decoration: showDivider && !GlassScope.of(context)
              ? const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: BorderColors.divider,
                      width: BorderWidths.thin,
                    ),
                  ),
                )
              : null,
          child: Row(
            children: <Widget>[
              if (lead != null) ...<Widget>[
                lead,
                const SizedBox(width: Spacings.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyles.bodyStrong.copyWith(color: titleColor),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: Spacings.xxxs),
                      Text(
                        subtitle!,
                        style: TextStyles.footnote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: Spacings.sm),
                trailing!,
              ],
              if (showChevron) ...<Widget>[
                const SizedBox(width: Spacings.xs),
                const AppIcon(
                  AppIcons.forward,
                  size: IconSizes.sm,
                  color: TextColors.tertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
