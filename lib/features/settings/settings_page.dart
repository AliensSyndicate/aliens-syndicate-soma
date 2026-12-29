import 'package:flutter/material.dart';

import '../../design/ui.dart';

class SettingsPage extends StatelessWidget {
  final Widget settings;
  final Widget? navigation;
  const SettingsPage(this.settings, {super.key, this.navigation});

  @override
  Widget build(BuildContext context) => PageFrame(
    header: sectionHeader(S.settings),
    navigation: navigation,
    child: settings,
  );
}

void openSettingsChild(BuildContext context, String title, Widget child) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PageFrame(header: CloseHeader(title), child: child),
    ),
  );
}
