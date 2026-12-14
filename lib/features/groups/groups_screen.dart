import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/circle.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../circles/circle_controller.dart';
import 'group_tile.dart';

/// Groups area: the person's groups as squares holding their members, and a
/// a button to create another one.
///
/// Flat background: this page is about managing groups, not about locations,
/// so there is no map behind it. Groups are private: there is no way to find
/// or join one. Someone is added by a member who is connected with them.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  /// Room kept under the grid for the floating create button.
  static const double _createButtonSpace = 72;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    // Already includes the floating navigation bar (the shell extends the body
    // behind it) and the system inset.
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: BackgroundColors.screen,
      appBar: AppTopBar(
        title: l10n.tabGroups,
        showBack: false,
        centerTitle: false,
        divider: false,
      ),
      body: ListenableBuilder(
        listenable: circles,
        builder: (BuildContext context, _) {
          final List<Circle> groups = circles.circles;
          return Stack(
            children: <Widget>[
              if (groups.isEmpty)
                Center(
                  child: EmptyState(
                    icon: AppIcons.tabGroups,
                    title: l10n.groupsEmptyTitle,
                    message: l10n.groupsEmptyBody,
                  ),
                )
              else
                GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    Spacings.lg,
                    Spacings.md,
                    Spacings.lg,
                    bottom + _createButtonSpace,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: Spacings.lg,
                    mainAxisSpacing: Spacings.xl,
                    // Square plus the name and the member count underneath.
                    childAspectRatio: 0.78,
                  ),
                  itemCount: groups.length,
                  itemBuilder: (BuildContext context, int i) {
                    final Circle g = groups[i];
                    return GroupTile(
                      key: ValueKey<String>('group-${g.id}'),
                      group: g,
                      members: circles.groupMembersOf(g.id),
                      onOpen: () => Navigator.of(context)
                          .pushNamed(AppRoutes.groupDetail, arguments: g.id),
                      onAddPeople: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.groupAddMembers, arguments: g.id),
                    );
                  },
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: bottom + Spacings.md,
                child: Center(
                  child: AppButton(
                    key: const ValueKey<String>('groups-create'),
                    label: l10n.actionCreate,
                    icon: AppIcons.add,
                    expand: false,
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.createCircle),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
