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
