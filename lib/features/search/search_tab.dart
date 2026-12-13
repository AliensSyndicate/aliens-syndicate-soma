import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/coming_soon_view.dart';

/// Search for people and places.
class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BackgroundColors.screen,
    child: ComingSoonView(icon: AppIcons.search, title: context.l10n.tabSearch),
  );
}
