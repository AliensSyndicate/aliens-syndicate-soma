import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// Notifications inbox. Empty placeholder until notifications are wired up.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(title: l10n.notificationsTitle),
      body: Center(
        child: EmptyState(
          icon: AppIcons.notifications,
          title: l10n.notificationsEmptyTitle,
          message: l10n.notificationsEmptyBody,
        ),
      ),
    );
  }
}
