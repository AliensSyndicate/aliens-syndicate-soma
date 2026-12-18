import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/group.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/skeleton.dart';
import '../groups/group_controller.dart';
import 'group_tile.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  /// Espaço reservado abaixo da grade para o botão flutuante de criação.
  static const double _createButtonSpace = 72;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    // Já inclui a barra de navegação flutuante (extendBody: true no shell) e a área segura.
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
        listenable: groups,
        builder: (BuildContext context, _) {
          final List<Group> groupList = groups.groups;
          return Stack(
            children: <Widget>[
              if (groupList.isEmpty && !groups.groupsLoaded)
                SkeletonGrid(
                  padding: EdgeInsets.fromLTRB(
                    Spacings.lg,
                    Spacings.md,
                    Spacings.lg,
                    bottom + _createButtonSpace,
                  ),
                )
              else if (groupList.isEmpty)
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
                    childAspectRatio: 0.78,
                  ),
                  itemCount: groupList.length,
                  itemBuilder: (BuildContext context, int i) {
                    final Group g = groupList[i];
                    return GroupTile(
                      key: ValueKey<String>('group-${g.id}'),
                      group: g,
                      members: groups.groupMembersOf(g.id),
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    AppButton(
                      key: const ValueKey<String>('groups-join'),
                      label: l10n.joinWithInvite,
                      icon: AppIcons.qrCode,
                      variant: AppButtonVariant.secondary,
                      expand: false,
                      onPressed: () =>
                          Navigator.of(context)
                              .pushNamed(AppRoutes.joinWithInvite),
                    ),
                    const SizedBox(width: Spacings.sm),
                    AppButton(
                      key: const ValueKey<String>('groups-create'),
                      label: l10n.actionCreate,
                      icon: AppIcons.add,
                      expand: false,
                      onPressed: () =>
                          Navigator.of(context)
                              .pushNamed(AppRoutes.createGroup),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
