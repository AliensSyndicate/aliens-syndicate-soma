import 'package:flutter/material.dart';

import '../../design/ui.dart';

class SettingsPage extends StatelessWidget {
  final Widget settings;
  const SettingsPage(this.settings, {super.key});

  @override
  Widget build(BuildContext context) =>
      PageFrame(header: sectionHeader(S.settings), child: settings);
}

void openSettingsChild(BuildContext context, String title, Widget child) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PageFrame(header: CloseHeader(title), child: child),
    ),
  );
}
