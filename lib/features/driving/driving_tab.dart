import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/drive.dart';
import '../../domain/membership/membership_rules.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/premium_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../circles/circle_controller.dart';
import '../home/home_controller.dart';

/// Weekly driving summary per member, built from drives detected on each
/// member's phone.
class DrivingTab extends StatefulWidget {
  const DrivingTab({super.key});

  /// Length of the summary window.
  static const Duration window = Duration(days: 7);

  @override
  State<DrivingTab> createState() => _DrivingTabState();
}

class _DrivingTabState extends State<DrivingTab> {
  String? _memberUid;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    return ListenableBuilder(
      listenable: circles,
      builder: (BuildContext context, _) {
        final List<CircleMember> members = circles.members;
        final String? uid = members.any((CircleMember m) => m.uid == _memberUid) ? _memberUid : circles.uid;
        final String? circleId = circles.activeCircle?.id;
        final Formatters fmt = Formatters(
          Localizations.localeOf(context),
          l10n,
          context.services.settings.value.distanceUnit,
        );
        return Scaffold(
          appBar: AppBar(title: Text(l10n.drivingTitle, style: TextStyles.subtitle)),
          body: ListView(
            children: <Widget>[
              SizedBox(
                height: Sizes.avatarLg + Spacings.xl,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: Paddings.screen,
                  children: <Widget>[
                    for (final CircleMember m in members)
                      Padding(
                        padding: const EdgeInsets.only(right: Spacings.md),
                        child: GestureDetector(
                          onTap: () => setState(() => _memberUid = m.uid),
                          child: Column(
                            children: <Widget>[
                              AppAvatar(
                                seed: m.uid,
                                initials: m.initials,
                                photoUrl: m.photoUrl,
                                size: Sizes.avatarMd,
                                ringColor: m.uid == uid ? BorderColors.avatarSelectedRing : null,
                              ),
                              const SizedBox(height: Spacings.xxs),
                              Text(m.firstName, style: TextStyles.caption),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (!context.services.settings.value.driveDetectionEnabled && uid == circles.uid)
                Padding(
                  padding: Paddings.screen,
                  child: InfoBanner(message: l10n.driveDetectionOffBanner),
                ),
              if (circleId != null && uid != null)
                StreamBuilder<List<Drive>>(
                  stream: context.services.backends.history
                      .watchDrives(circleId, uid, DateTime.now().subtract(DrivingTab.window)),
                  builder: (BuildContext context, AsyncSnapshot<List<Drive>> snap) =>
                      _DriveSummary(drives: snap.data ?? const <Drive>[], fmt: fmt, loading: !snap.hasData && !snap.hasError),
                ),
              _PremiumDrivingCard(circles: circles),
            ],
          ),
        );
      },
    );
  }
}

class _DriveSummary extends StatelessWidget {
  const _DriveSummary({required this.drives, required this.fmt, required this.loading});

  final List<Drive> drives;
  final Formatters fmt;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final double distance = drives.fold<double>(0, (double a, Drive d) => a + d.distanceMeters);
    final double top = drives.fold<double>(0, (double a, Drive d) => d.topSpeedMps > a ? d.topSpeedMps : a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(l10n.drivingThisWeek),
        AppCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _Stat(value: fmt.number(drives.length), label: l10n.drivesLabel),
              _Stat(value: fmt.distance(distance), label: l10n.distanceLabel),
              _Stat(value: fmt.speed(top), label: l10n.topSpeedLabel),
            ],
          ),
        ),
        SectionHeader(l10n.recentDrives),
        if (!loading && drives.isEmpty)
          EmptyState(icon: AppIcons.drive, title: l10n.drivesEmptyTitle, message: l10n.drivesEmptyBody),
        for (final Drive d in drives)
          AppListTile(
            leadingIcon: AppIcons.drive,
            title: l10n.driveTitle(fmt.distance(d.distanceMeters), fmt.duration(d.duration)),
            subtitle: '${fmt.day(d.startedAt, DateTime.now())} · ${fmt.time(d.startedAt)} – ${fmt.time(d.endedAt)}\n'
                '${l10n.topSpeed(fmt.speed(d.topSpeedMps))}',
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: Widths.driveStatTile,
        child: Column(
          children: <Widget>[
            Text(value, style: TextStyles.title, textAlign: TextAlign.center),
            const SizedBox(height: Spacings.xxs),
            Text(label, style: TextStyles.caption, textAlign: TextAlign.center),
          ],
        ),
      );
}

class _PremiumDrivingCard extends StatelessWidget {
  const _PremiumDrivingCard({required this.circles});

  final CircleController circles;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool unlocked = MembershipRules.allows(circles.tier, PremiumFeature.driverReports);
    return AppCard(
      onTap: unlocked ? null : () => context.services.home.selectTab(HomeTab.membership),
      child: Row(
        children: <Widget>[
          const AppIcon(AppIcons.speed, size: IconSizes.lg, color: AppColors.primaryInk),
          const SizedBox(width: Spacings.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(child: Text(l10n.driverReportsTitle, style: TextStyles.bodyStrong)),
                    const SizedBox(width: Spacings.xs),
                    PremiumBadge(
                      tier: MembershipRules.requiredTier(PremiumFeature.driverReports),
                      label: l10n.tierGold,
                    ),
                  ],
                ),
                const SizedBox(height: Spacings.xxs),
                Text(unlocked ? l10n.driverReportsLimited : l10n.driverReportsBody, style: TextStyles.footnote),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
