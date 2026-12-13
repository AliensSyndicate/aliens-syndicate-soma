import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../data/models/member_role.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/option_selector.dart';

String roleLabel(AppLocalizations l10n, MemberRole role) => switch (role) {
      MemberRole.mom => l10n.roleMom,
      MemberRole.dad => l10n.roleDad,
      MemberRole.son => l10n.roleSon,
      MemberRole.daughter => l10n.roleDaughter,
      MemberRole.grandparent => l10n.roleGrandparent,
      MemberRole.partner => l10n.rolePartner,
      MemberRole.friend => l10n.roleFriend,
      MemberRole.other => l10n.roleOther,
    };

/// "What's your role in this circle?" picker.
Future<MemberRole?> pickRole(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  return showAppBottomSheet<MemberRole>(
    context,
    title: l10n.roleTitle,
    builder: (BuildContext ctx) => SingleChildScrollView(
      child: OptionSelector<MemberRole>(
        options: MemberRole.values,
        selected: null,
        labelOf: (MemberRole r) => roleLabel(l10n, r),
        onChanged: (MemberRole r) => Navigator.of(ctx).pop(r),
      ),
    ),
  );
}
