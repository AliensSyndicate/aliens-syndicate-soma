import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_icon.dart';

/// Standard screen header: back button, centred title, optional actions.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
    this.showBack = true,
    this.closeIcon = false,
    this.centerTitle,
    this.divider = true,
  });

  final String title;
  final List<Widget> actions;
  final bool showBack;
  final bool closeIcon;

  /// Null keeps the platform default (centred on iOS).
  final bool? centerTitle;

  /// The thin line under the header. Off on screens that read better flat.
  final bool divider;

  @override
  Size get preferredSize => const Size.fromHeight(Heights.topBar);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(title, style: TextStyles.subtitle),
    automaticallyImplyLeading: false,
    centerTitle: centerTitle,
    leading: showBack && Navigator.of(context).canPop()
        ? IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: AppIcon(closeIcon ? AppIcons.close : AppIcons.back),
          )
        : null,
    actions: actions,
    bottom: !divider
        ? null
        : const PreferredSize(
            preferredSize: Size.fromHeight(Heights.divider),
            child: Divider(
              height: Heights.divider,
              thickness: BorderWidths.thin,
              color: BorderColors.divider,
            ),
          ),
  );
}

/// Round surface button used in screen headers (back, close, actions).
class AppHeaderButton extends StatelessWidget {
  const AppHeaderButton({super.key, required this.icon, required this.onTap});

  final AppIconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: BackgroundColors.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Center(child: AppIcon(icon)),
    ),
  );
}

/// Flat screen header with the standard round back button and centred title.
class AppScreenHeader extends StatelessWidget {
  const AppScreenHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.backKey,
  });

  final String title;
  final VoidCallback onBack;
  final Key? backKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Spacings.lg,
      Spacings.sm,
      Spacings.lg,
      Spacings.sm,
    ),
    child: Row(
      children: <Widget>[
        AppHeaderButton(
          key: backKey,
          icon: AppIcons.back,
          onTap: onBack,
        ),
        Expanded(
          child: Text(
            title,
            style: TextStyles.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
        // Same width as the back button, so the title stays centred.
        const SizedBox(width: 48),
      ],
    ),
  );
}
