import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/circle.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../map/widgets/sheet_lists.dart';
import 'circle_controller.dart';

/// Lists the person's circles; lets them switch, create or join.
Future<void> showCircleSwitcher(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  final CircleController circles = context.services.circles;
  final NavigatorState navigator = Navigator.of(context);
  return showAppBottomSheet<void>(
    context,
    title: l10n.circlesTitle,
    builder: (BuildContext ctx) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final Circle c in circles.circles)
            AppListTile(
              key: ValueKey<String>('circle-${c.id}'),
              title: c.name,
              subtitle: l10n.membersCount(c.memberIds.length),
              trailing: AppCheckbox(value: c.id == circles.activeCircle?.id),
              onTap: () {
                circles.switchCircle(c.id);
                context.services.home.selectMember(null);
                Navigator.of(ctx).pop();
              },
            ),
          AppListTile(
            leading: const AddRowIcon(icon: AppIcons.add),
            title: l10n.createCircle,
            titleColor: TextColors.brand,
            onTap: () {
              Navigator.of(ctx).pop();
              navigator.pushNamed(AppRoutes.createCircle);
            },
          ),
          AppListTile(
            leading: const AddRowIcon(icon: AppIcons.userAdd),
            title: l10n.joinCircle,
            titleColor: TextColors.brand,
            showDivider: false,
            onTap: () {
              Navigator.of(ctx).pop();
              navigator.pushNamed(AppRoutes.joinCircle);
            },
          ),
        ],
      ),
    ),
  );
}
