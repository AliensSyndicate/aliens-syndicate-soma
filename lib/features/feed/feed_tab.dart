import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/coming_soon_view.dart';

/// Social feed of check-ins.
class FeedTab extends StatelessWidget {
  const FeedTab({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BackgroundColors.screen,
    child: ComingSoonView(icon: AppIcons.checkIn, title: context.l10n.tabFeed),
  );
}
