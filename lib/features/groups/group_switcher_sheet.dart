import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/group.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../map/widgets/sheet_lists.dart';
import 'group_controller.dart';

Future<void> showGroupSwitcher(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  final GroupController groups = context.services.groups;
  final NavigatorState navigator = Navigator.of(context);
  return showAppBottomSheet<void>(
    context,
    title: l10n.groupsTitle,
    builder: (BuildContext ctx) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final Group c in groups.groups)
            AppListTile(
              key: ValueKey<String>('group-${c.id}'),
              title: c.name,
              subtitle: l10n.membersCount(c.memberIds.length),
              trailing: AppCheckbox(value: c.id == groups.activeGroup?.id),
              onTap: () {
                groups.switchGroup(c.id);
                context.services.home.selectMember(null);
                Navigator.of(ctx).pop();
              },
            ),
          AppListTile(
            leading: const AddRowIcon(icon: AppIcons.add),
            title: l10n.createGroup,
            titleColor: TextColors.brand,
            showDivider: false,
            onTap: () {
              Navigator.of(ctx).pop();
              navigator.pushNamed(AppRoutes.createGroup);
            },
          ),
        ],
      ),
    ),
  );
}
