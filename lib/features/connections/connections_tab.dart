import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/coming_soon_view.dart';

/// People you follow: the list, and unfollowing.
class ConnectionsTab extends StatelessWidget {
  const ConnectionsTab({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BackgroundColors.screen,
    child: ComingSoonView(icon: AppIcons.group, title: context.l10n.tabConnections),
  );
}
