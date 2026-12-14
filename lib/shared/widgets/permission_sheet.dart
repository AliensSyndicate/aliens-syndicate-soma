import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../services/permissions/permission_service.dart';
import 'app_bottom_sheet.dart';
import 'app_button.dart';
import 'feedback_views.dart';

/// Checks [permission] silently; if already granted, returns `true` right away.
/// Otherwise shows the standard modal bottom sheet explaining why full access
/// is needed, with a button that triggers the OS permission prompt (or opens
/// device settings when permanently denied).
Future<bool> ensureAppPermission(
  BuildContext context,
  AppPermission permission,
) async {
  final PermissionService service = context.services.backends.permissions;
  final AppPermissionStatus current = await service.check(permission);
  if (current == AppPermissionStatus.granted) return true;
  if (!context.mounted) return false;

  final bool? granted = await showAppBottomSheet<bool>(
    context,
    builder: (BuildContext ctx) => _PermissionSheetContent(
      permission: permission,
      initialStatus: current,
    ),
  );
  return granted ?? false;
}

class _PermissionSheetContent extends StatefulWidget {
  const _PermissionSheetContent({
    required this.permission,
    required this.initialStatus,
  });

  final AppPermission permission;
  final AppPermissionStatus initialStatus;

  @override
  State<_PermissionSheetContent> createState() =>
      _PermissionSheetContentState();
}

class _PermissionSheetContentState extends State<_PermissionSheetContent>
    with WidgetsBindingObserver {
  late AppPermissionStatus _status = widget.initialStatus;
  bool _busy = false;
  bool _openedSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _openedSettings) {
      _openedSettings = false;
      _recheckAfterSettings();
    }
  }

  Future<void> _recheckAfterSettings() async {
    final PermissionService service = context.services.backends.permissions;
    final AppPermissionStatus next = await service.check(widget.permission);
    if (!mounted) return;
    if (next == AppPermissionStatus.granted) {
      if (widget.permission == AppPermission.location) {
        await context.services.tracker.refreshAccess();
      }
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    setState(() => _status = next);
  }

  bool get _needsSettings =>
      _status == AppPermissionStatus.permanentlyDenied ||
      _status == AppPermissionStatus.serviceDisabled;

  Future<void> _onPrimary() async {
    if (_busy) return;
    final PermissionService service = context.services.backends.permissions;
    if (_needsSettings) {
      _openedSettings = true;
      await service.openSettings();
      return;
    }
    setState(() => _busy = true);
    final AppPermissionStatus next = await service.request(widget.permission);
    if (!mounted) return;
    if (widget.permission == AppPermission.location) {
      await context.services.tracker.refreshAccess();
    }
    if (!mounted) return;
    if (next == AppPermissionStatus.granted) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _status = next;
    });
  }

  _PermissionCopy _copy(AppLocalizations l10n) => switch (widget.permission) {
    AppPermission.location => _PermissionCopy(
      title: l10n.permissionLocationTitle,
      body: l10n.permissionLocationBody,
      allowLabel: l10n.allowLocation,
      deniedMessage: _status == AppPermissionStatus.serviceDisabled
          ? l10n.errorLocationServicesDisabled
          : l10n.permissionLocationDenied,
    ),
    AppPermission.notifications => _PermissionCopy(
      title: l10n.permissionNotificationsTitle,
      body: l10n.permissionNotificationsBody,
      allowLabel: l10n.allowNotifications,
      deniedMessage: l10n.permissionNotificationsDenied,
    ),
    AppPermission.camera => _PermissionCopy(
      title: l10n.permissionCameraTitle,
      body: l10n.permissionCameraBody,
      allowLabel: l10n.allowCamera,
      deniedMessage: l10n.permissionCameraDenied,
    ),
    AppPermission.photos => _PermissionCopy(
      title: l10n.permissionPhotosTitle,
      body: l10n.permissionPhotosBody,
      allowLabel: l10n.allowPhotos,
      deniedMessage: l10n.permissionPhotosDenied,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final _PermissionCopy copy = _copy(l10n);
    return Padding(
      padding: Paddings.screenAll,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            copy.title,
            style: TextStyles.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacings.sm),
          Text(
            copy.body,
            style: TextStyles.bodySecondary,
            textAlign: TextAlign.center,
          ),
          if (_needsSettings) ...<Widget>[
            const SizedBox(height: Spacings.lg),
            InfoBanner(message: copy.deniedMessage),
          ],
          const SizedBox(height: Spacings.xl),
          AppButton(
            key: ValueKey<String>('permission-primary-${widget.permission.name}'),
            label: _needsSettings ? l10n.openSettings : copy.allowLabel,
            loading: _busy,
            onPressed: _onPrimary,
          ),
          const SizedBox(height: Spacings.xs),
          AppButton(
            key: ValueKey<String>('permission-dismiss-${widget.permission.name}'),
            label: l10n.actionNotNow,
            variant: AppButtonVariant.text,
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

class _PermissionCopy {
  const _PermissionCopy({
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.deniedMessage,
  });

  final String title;
  final String body;
  final String allowLabel;
  final String deniedMessage;
}
