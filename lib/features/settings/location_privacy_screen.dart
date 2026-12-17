import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/connection_profile.dart';
import '../../domain/privacy/sharing_level.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/option_selector.dart';
import '../../shared/widgets/section_header.dart';
import '../groups/group_controller.dart';

/// Quem vê minha localização: nível por conexão e compartilhamento temporário.
class LocationPrivacyScreen extends StatefulWidget {
  const LocationPrivacyScreen({super.key});

  @override
  State<LocationPrivacyScreen> createState() => _LocationPrivacyScreenState();
}

class _LocationPrivacyScreenState extends State<LocationPrivacyScreen> {
  Stream<List<ConnectionProfile>>? _connections;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connections ??= context.services.groups.watchConnections();
  }

  String _label(AppLocalizations l10n, SharingLevel level) => switch (level) {
    SharingLevel.exact => l10n.sharingLevelExact,
    SharingLevel.approximate => l10n.sharingLevelApproximate,
    SharingLevel.none => l10n.sharingLevelNone,
  };

  Future<void> _pick({
    required String title,
    required SharingLevel current,
    required Future<void> Function(SharingLevel) apply,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final SharingLevel? level = await showAppBottomSheet<SharingLevel>(
      context,
      title: title,
      builder: (BuildContext ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          OptionSelector<SharingLevel>(
            options: SharingLevel.values,
            selected: current,
            labelOf: (SharingLevel l) => _label(l10n, l),
            onChanged: (SharingLevel l) => Navigator.of(ctx).pop(l),
          ),
          Padding(
            padding: Paddings.screenAll,
            child: Text(
              l10n.sharingLevelApproximateHint,
              style: TextStyles.footnote,
            ),
          ),
        ],
      ),
    );
    if (level == null || level == current) return;
    try {
      await apply(level);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, context.l10n.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.locationPrivacyTitle),
      body: ListenableBuilder(
        listenable: groups,
        builder: (BuildContext context, _) {
          final TemporarySharing? temp = groups.prefs.temporary;
          return StreamBuilder<List<ConnectionProfile>>(
            stream: _connections,
            builder: (BuildContext context, AsyncSnapshot<List<ConnectionProfile>> snap) {
              final List<ConnectionProfile> people =
                  snap.data ?? const <ConnectionProfile>[];
              return ListView(
                children: <Widget>[
                  Padding(
                    padding: Paddings.screenAll,
                    child: Text(
                      l10n.locationPrivacyBody,
                      style: TextStyles.bodySecondary,
                    ),
                  ),
                  SectionHeader(l10n.sharingTemporaryHeader),
                  if (temp == null) ...<Widget>[
                    AppListTile(
                      key: const ValueKey<String>('share-1h'),
                      title: l10n.sharingFor1h,
                      subtitle: l10n.sharingTemporaryBody,
                      showChevron: true,
                      onTap: () => _run(
                        () => groups.startTemporarySharing(
                          const Duration(hours: 1),
                        ),
                      ),
                    ),
                    AppListTile(
                      key: const ValueKey<String>('share-8h'),
                      title: l10n.sharingFor8h,
                      showChevron: true,
                      onTap: () => _run(
                        () => groups.startTemporarySharing(
                          const Duration(hours: 8),
                        ),
                      ),
                    ),
                  ] else
                    AppListTile(
                      key: const ValueKey<String>('share-stop'),
                      title: l10n.sharingTemporaryUntil(
                        Formatters(
                          Localizations.localeOf(context),
                          l10n,
                          context.services.settings.value.distanceUnit,
                        ).time(temp.until),
                      ),
                      subtitle: l10n.sharingStopNow,
                      showChevron: true,
                      onTap: () => _run(groups.stopTemporarySharing),
                    ),
                  SectionHeader(l10n.sharingConnectionsHeader),
                  AppListTile(
                    key: const ValueKey<String>('level-default'),
                    title: l10n.sharingDefaultLevel,
                    subtitle: _label(l10n, groups.prefs.defaultLevel),
                    showChevron: true,
                    onTap: () => _pick(
                      title: l10n.sharingDefaultLevel,
                      current: groups.prefs.defaultLevel,
                      apply: groups.setDefaultLevel,
                    ),
                  ),
                  if (people.isEmpty)
                    Padding(
                      padding: Paddings.screenAll,
                      child: Text(
                        l10n.locationPrivacyEmpty,
                        style: TextStyles.footnote,
                      ),
                    ),
                  for (final ConnectionProfile p in people)
                    AppListTile(
                      key: ValueKey<String>('level-${p.uid}'),
                      leading: AppAvatar(
                        seed: p.uid,
                        initials: p.initials,
                        photoUrl: p.photoUrl,
                        size: Sizes.avatarSm,
                      ),
                      title: p.fullName,
                      subtitle: _label(l10n, groups.levelFor(p.uid)),
                      showChevron: true,
                      onTap: () => _pick(
                        title: p.fullName,
                        current: groups.levelFor(p.uid),
                        apply: (SharingLevel l) => groups.setLevel(p.uid, l),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
