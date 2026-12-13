import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import 'feedback_views.dart';

/// Placeholder body of a tab whose feature is not built yet.
class ComingSoonView extends StatelessWidget {
  const ComingSoonView({super.key, required this.icon, required this.title});

  final AppIconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: <Widget>[
        Padding(
          padding: Paddings.screenAll,
          child: Text(title, style: TextStyles.title),
        ),
        Expanded(
          child: Center(
            child: EmptyState(
              icon: icon,
              title: context.l10n.comingSoonTitle,
              message: context.l10n.comingSoonBody,
            ),
          ),
        ),
      ],
    ),
  );
}
