import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// Connections area. Placeholder until the dedicated screen is built.
class ConnectionsScreen extends StatelessWidget {
  const ConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BackgroundColors.screen,
    appBar: AppTopBar(title: context.l10n.tabConnections),
    body: Center(
      child: EmptyState(
        icon: AppIcons.tabConnections,
        title: context.l10n.comingSoonTitle,
        message: context.l10n.comingSoonBody,
      ),
    ),
  );
}
