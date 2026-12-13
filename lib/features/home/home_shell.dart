import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import '../../shared/widgets/system_bars.dart';
import '../map/location_tab.dart';

/// Signed-in home: the map is the whole screen. There is no bottom navigation;
/// search and profile open from the buttons at the top of the map.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => const SystemBars.transparent(
    child: Scaffold(
      backgroundColor: BackgroundColors.screen,
      extendBody: true,
      body: LocationTab(),
    ),
  );
}
