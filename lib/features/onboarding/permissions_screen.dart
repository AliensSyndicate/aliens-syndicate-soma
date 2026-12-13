import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../services/location/location_source.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/step_scaffold.dart';

/// Explains why location ("Always") and notifications are needed, then asks
/// the operating system.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  int _step = 0;
  bool _busy = false;
  LocationAccess? _result;

  Future<void> _requestLocation() async {
    setState(() => _busy = true);
    final LocationAccess access = await context.services.tracker.requestAccess();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = access;
      if (access == LocationAccess.always || access == LocationAccess.whileInUse) _step = 1;
    });
  }

  Future<void> _requestNotifications() async {
    setState(() => _busy = true);
    await context.services.backends.notifications.requestPermission();
    if (!mounted) return;
    setState(() => _busy = false);
    await context.services.session.completePermissionsPrimer();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (_step == 0) {
      final bool denied = _result != null && _result != LocationAccess.always && _result != LocationAccess.whileInUse;
      return StepScaffold(
        progress: 0.9,
        title: l10n.permissionLocationTitle,
        subtitle: l10n.permissionLocationBody,
        primaryLabel: denied ? l10n.openSettings : l10n.allowLocation,
        primaryLoading: _busy,
        onPrimary: denied ? context.services.tracker.openSettings : _requestLocation,
        secondaryLabel: l10n.actionNotNow,
        onSecondary: () => setState(() => _step = 1),
        child: Column(
          children: <Widget>[
            const _PermissionIllustration(icon: AppIcons.locationSharing),
            if (denied) ...<Widget>[
              const SizedBox(height: Spacings.lg),
              InfoBanner(
                message: _result == LocationAccess.serviceDisabled
                    ? l10n.errorLocationServicesDisabled
                    : l10n.permissionLocationDenied,
              ),
            ],
          ],
        ),
      );
    }
    return StepScaffold(
      progress: 1,
      title: l10n.permissionNotificationsTitle,
      subtitle: l10n.permissionNotificationsBody,
      primaryLabel: l10n.allowNotifications,
      primaryLoading: _busy,
      onPrimary: _requestNotifications,
      secondaryLabel: l10n.actionNotNow,
      onSecondary: context.services.session.completePermissionsPrimer,
      child: const _PermissionIllustration(icon: AppIcons.notifications),
    );
  }
}

class _PermissionIllustration extends StatelessWidget {
  const _PermissionIllustration({required this.icon});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: Sizes.emptyIllustration * 1.6,
          height: Sizes.emptyIllustration * 1.6,
          decoration: const BoxDecoration(color: BackgroundColors.brandSoft, shape: BoxShape.circle),
          child: Center(child: AppIcon(icon, size: IconSizes.xxl, color: AppColors.primary)),
        ),
      );
}
