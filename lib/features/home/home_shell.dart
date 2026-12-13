import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../shared/widgets/system_bars.dart';
import '../map/location_tab.dart';
import 'home_controller.dart';

/// Signed-in home: the map is the whole screen. The top bar and the bottom
/// controls are drawn by [LocationTab].
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeController home = context.services.home;
    return SystemBars.transparent(
      child: ListenableBuilder(
        listenable: home,
        builder: (BuildContext context, _) => PopScope(
          // With a person selected, the system back gesture only drops that
          // selection and leaves the map where it is.
          canPop: home.selectedMemberUid == null,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) home.selectMember(null);
          },
          child: const Scaffold(
            backgroundColor: BackgroundColors.screen,
            body: LocationTab(),
          ),
        ),
      ),
    );
  }
}
