import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';

/// Check-ins from the people the signed-in person follows. Placeholder until
/// the feature is built.
class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BackgroundColors.screen,
    appBar: AppTopBar(title: context.l10n.tabFeed),
    body: Center(
      child: EmptyState(
        icon: AppIcons.tabFeed,
        title: context.l10n.comingSoonTitle,
        message: context.l10n.comingSoonBody,
      ),
    ),
  );
}
