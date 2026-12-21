import 'package:flutter/material.dart';

import '../../design/ui.dart';

/// Tela de configurações; as opções entram aqui conforme forem definidas.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => PageFrame(
    header: const TitleHeader(S.settings),
    child: const SizedBox.shrink(),
  );
}
