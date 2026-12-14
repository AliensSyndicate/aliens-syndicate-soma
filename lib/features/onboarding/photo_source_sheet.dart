import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../services/permissions/permission_service.dart';
import '../../services/platform/photo_picker.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/permission_sheet.dart';

/// Asks camera or library, then returns the picked photo bytes.
Future<Uint8List?> pickProfilePhoto(BuildContext context) async {
  final AppLocalizations l10n = context.l10n;
  final PhotoPicker picker = context.services.backends.photos;
  final PhotoSource? source = await showAppBottomSheet<PhotoSource>(
    context,
    title: l10n.addPhoto,
    builder: (BuildContext ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppListTile(
          leadingIcon: AppIcons.camera,
          title: l10n.takePhoto,
          onTap: () => Navigator.of(ctx).pop(PhotoSource.camera),
        ),
        AppListTile(
          leadingIcon: AppIcons.user,
          title: l10n.chooseFromLibrary,
          onTap: () => Navigator.of(ctx).pop(PhotoSource.gallery),
          showDivider: false,
        ),
      ],
    ),
  );
  if (source == null || !context.mounted) return null;
  final AppPermission needed = source == PhotoSource.camera
      ? AppPermission.camera
      : AppPermission.photos;
  final bool granted = await ensureAppPermission(context, needed);
  if (!granted) return null;
  return picker.pick(source);
}
