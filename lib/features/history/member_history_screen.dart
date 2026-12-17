import 'package:flutter/material.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/group.dart';
import '../../data/models/place.dart';
import '../../domain/history/travel_report.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../plus/plus_upsell_sheet.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/group_member.dart';
import '../../data/models/location_point.dart';
import '../../domain/history/history_timeline.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/loading_indicator.dart';
import '../../shared/widgets/map_markers.dart';
import '../groups/group_controller.dart';

class MemberHistoryScreen extends StatefulWidget {
  const MemberHistoryScreen({super.key, required this.memberUid});

  final String memberUid;

  @override
  State<MemberHistoryScreen> createState() => _MemberHistoryScreenState();
}

const int _historyDays = 30;

class _MemberHistoryScreenState extends State<MemberHistoryScreen> {
  final MapController _map = MapController();
  int _dayOffset = 0;
  bool _loading = true;
  Object? _error;
  List<LocationPoint> _points = const <LocationPoint>[];
  List<TimelineEntry> _timeline = const <TimelineEntry>[];

  bool _started = false;

  String? get _groupId => context.services.groups.activeGroup?.id;

  /// Só carrega depois de saber que o grupo tem Plus ativo (a assinatura chega
  /// por um stream e pode demorar a primeira vez).
  void _startIfPlus(GroupController groups) {
    final String? id = groups.activeGroup?.id;
    if (_started || id == null || !groups.isPlusActive(id)) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  DateTime get _dayStart {
    final DateTime now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: _dayOffset));
  }

  Future<void> _load() async {
    final GroupController groups = context.services.groups;
    final String? groupId = groups.activeGroup?.id;
    if (groupId == null || !groups.isPlusActive(groupId)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<LocationPoint> points = await context.services.backends.history
          .fetchPoints(
            groupId,
            widget.memberUid,
            _dayStart,
            _dayStart.add(const Duration(days: 1)),
          );
      if (!mounted) return;
      setState(() {
        _points = points;
        _timeline = const HistoryTimelineBuilder().build(
          points,
          groups.places,
        );
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _openPeriod() async {
    final GroupController groups = context.services.groups;
    final String? id = groups.activeGroup?.id;
    if (id == null) return;
    await showAppBottomSheet<void>(
      context,
      title: context.l10n.historyPeriodTitle,
      builder: (_) => _PeriodReportSheet(
        groupId: id,
        memberUid: widget.memberUid,
        places: groups.places,
      ),
    );
  }

  Future<void> _deleteMine() async {
    final AppLocalizations l10n = context.l10n;
    final String? id = _groupId;
    final String? me = context.services.groups.uid;
    if (id == null || me == null) return;
    final bool ok = await showConfirmDialog(
      context,
      title: l10n.historyDeleteMine,
      message: l10n.historyDeleteBody,
      confirmLabel: l10n.historyDeleteMine,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.services.backends.history.deleteAll(id, me);
      if (!mounted) return;
      showAppSnack(context, l10n.historyDeleted);
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  void _fit() {
    if (_points.length < 2) return;
    try {
      _map.fitCamera(
        CameraFit.coordinates(
          coordinates: _points
              .map((LocationPoint p) => toLatLng(p.coordinate))
              .toList(),
          padding: const EdgeInsets.all(MapTokens.fitPadding / 2),
          maxZoom: MapTokens.circleOverviewMaxZoom,
        ),
      );
    } on Object {
      // Mapa ainda não possui layout.
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    return ListenableBuilder(
      listenable: groups,
      builder: (BuildContext context, _) => _screen(context, l10n, groups),
    );
  }

  Widget _screen(
    BuildContext context,
    AppLocalizations l10n,
    GroupController groups,
  ) {
    _startIfPlus(groups);
    final Group? group = groups.activeGroup;
    final bool plus = group != null && groups.isPlusActive(group.id);
    final GroupMember? member = groups.memberById(widget.memberUid);
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final DateTime now = DateTime.now();
    final List<GeoCoordinate> route = _points
        .map((LocationPoint p) => p.coordinate)
        .toList();
    if (!plus) {
      return Scaffold(
        appBar: AppTopBar(title: l10n.historyTitle(member?.firstName ?? '')),
        body: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: Paddings.screenAll,
              child: Column(
                children: <Widget>[
                  EmptyState(
                    icon: AppIcons.history,
                    title: l10n.historyPlusTitle,
                    message: l10n.historyPlusBody,
                  ),
                  if (group != null)
                    AppButton(
                      key: const ValueKey<String>('history-plus-options'),
                      label: l10n.historyPlusAction,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => showPlusSheet(
                        context,
                        group: group,
                        subscription: groups.subscriptionOf(group.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppTopBar(title: l10n.historyTitle(member?.firstName ?? '')),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: Heights.historyMap,
            child: AppMap(
              controller: _map,
              style: context.services.settings.value.mapStyle,
              initialCenter: route.isNotEmpty
                  ? route.last
                  : member?.location?.coordinate,
              route: route,
              markers: <AppMapMarker>[
                if (route.isNotEmpty && member != null)
                  AppMapMarker(
                    id: 'history-${member.uid}',
                    coordinate: route.last,
                    child: MemberMarker(
                      seed: member.uid,
                      initials: member.initials,
                      photoUrl: member.photoUrl,
                      isSelf: member.uid == context.services.groups.uid,
                      sharing: member.sharingLocation,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: Heights.segmented + Spacings.lg,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: Paddings.mapTopBar,
              itemCount: _historyDays,
              separatorBuilder: (_, _) => const SizedBox(width: Spacings.xs),
              itemBuilder: (BuildContext context, int i) => ChoiceChip(
                label: Text(fmt.day(now.subtract(Duration(days: i)), now)),
                selected: i == _dayOffset,
                selectedColor: BackgroundColors.chipSelected,
                labelStyle: TextStyles.footnote.copyWith(
                  color: i == _dayOffset
                      ? TextColors.onBrand
                      : TextColors.primary,
                ),
                onSelected: (_) {
                  setState(() => _dayOffset = i);
                  _load();
                },
              ),
            ),
          ),
          Expanded(child: _body(l10n, fmt)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l10n, Formatters fmt) {
    if (_loading) return const LoadingView();
    if (_error != null) {
      final Object? err = _error;
      final bool denied =
          err is AppException && err.code == AppErrorCode.permissionDenied;
      return Center(
        child: Padding(
          padding: Paddings.screenAll,
          child: ErrorMessage(
            message: denied ? l10n.historyUnavailable : l10n.errorMessage(_error),
            retryLabel: l10n.actionRetry,
            onRetry: _load,
          ),
        ),
      );
    }
    final TravelReport day = const TravelReportBuilder().build(_timeline);
    final bool mine = widget.memberUid == context.services.groups.uid;
    final Widget tools = Padding(
      padding: Paddings.screenAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_timeline.isNotEmpty)
            Text(
              l10n.historyDaySummary(
                fmt.distance(day.distanceMeters),
                fmt.duration(day.movingTime),
                day.places.length,
              ),
              key: const ValueKey<String>('history-day-summary'),
              style: TextStyles.body,
            ),
          const SizedBox(height: Spacings.sm),
          AppButton(
            key: const ValueKey<String>('history-period'),
            label: l10n.historyPeriodButton,
            variant: AppButtonVariant.secondary,
            small: true,
            onPressed: _openPeriod,
          ),
          if (mine) ...<Widget>[
            const SizedBox(height: Spacings.xs),
            AppButton(
              key: const ValueKey<String>('history-delete'),
              label: l10n.historyDeleteMine,
              variant: AppButtonVariant.text,
              small: true,
              onPressed: _deleteMine,
            ),
          ],
          const SizedBox(height: Spacings.xs),
          Text(l10n.historyRetentionNote, style: TextStyles.footnote),
        ],
      ),
    );
    if (_timeline.isEmpty) {
      return ListView(
        children: <Widget>[
          EmptyState(
            icon: AppIcons.history,
            title: l10n.historyEmptyTitle,
            message: l10n.historyEmptyBody,
          ),
          tools,
        ],
      );
    }
    return ListView(
      children: <Widget>[
        tools,
        for (final TimelineEntry e in _timeline)
          switch (e) {
            TimelineStay() => AppListTile(
              leading: const AppIcon(AppIcons.place, color: AppColors.primary),
              title:
                  e.place?.name ??
                  e.address ??
                  l10n.locationCoordinates(e.center.toString()),
              subtitle: '${fmt.time(e.start)} – ${fmt.time(e.end)}',
              onTap: () =>
                  _map.move(toLatLng(e.center), MapTokens.memberFocusZoom),
            ),
            TimelineTrip() => AppListTile(
              leading: const AppIcon(
                AppIcons.route,
                color: TextColors.secondary,
              ),
              title: l10n.tripSummary(
                fmt.distance(e.distanceMeters),
                fmt.duration(e.end.difference(e.start)),
              ),
              subtitle: l10n.topSpeed(fmt.speed(e.topSpeedMps)),
            ),
          },
      ],
    );
  }
}

/// Relatório de 7 ou 30 dias: baixa os pontos do período uma vez e monta a
/// linha do tempo dia a dia (para as paradas não se misturarem entre dias).
class _PeriodReportSheet extends StatefulWidget {
  const _PeriodReportSheet({
    required this.groupId,
    required this.memberUid,
    required this.places,
  });

  final String groupId;
  final String memberUid;
  final List<Place> places;

  @override
  State<_PeriodReportSheet> createState() => _PeriodReportSheetState();
}

class _PeriodReportSheetState extends State<_PeriodReportSheet> {
  int _days = 7;
  Future<TravelReport>? _report;

  Future<TravelReport> _build(int days) async {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days - 1));
    final List<LocationPoint> points = await context.services.backends.history
        .fetchPoints(widget.groupId, widget.memberUid, start, now.add(const Duration(minutes: 1)));
    final Map<DateTime, List<LocationPoint>> byDay = <DateTime, List<LocationPoint>>{};
    for (final LocationPoint p in points) {
      final DateTime t = p.timestamp;
      byDay.putIfAbsent(DateTime(t.year, t.month, t.day), () => <LocationPoint>[]).add(p);
    }
    final List<TimelineEntry> entries = <TimelineEntry>[
      for (final List<LocationPoint> day in byDay.values)
        ...const HistoryTimelineBuilder().build(day, widget.places),
    ];
    return const TravelReportBuilder().build(entries);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= _build(_days);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Spacings.xl, Spacings.sm, Spacings.xl, Spacings.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: Spacings.xs,
            children: <Widget>[
              for (final int d in <int>[7, 30])
                ChoiceChip(
                  key: ValueKey<String>('history-period-$d'),
                  label: Text(l10n.historyPeriodDays(d)),
                  selected: _days == d,
                  onSelected: (_) => setState(() {
                    _days = d;
                    _report = _build(d);
                  }),
                ),
            ],
          ),
          const SizedBox(height: Spacings.md),
          FutureBuilder<TravelReport>(
            future: _report,
            builder: (BuildContext context, AsyncSnapshot<TravelReport> snap) {
              if (snap.hasError) {
                final Object e = snap.error!;
                final bool denied = e is AppException && e.code == AppErrorCode.permissionDenied;
                return Text(denied ? l10n.historyUnavailable : l10n.errorMessage(e));
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(Spacings.lg),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final TravelReport r = snap.data!;
              if (r.isEmpty) {
                return Text(l10n.historyReportEmpty, key: const ValueKey<String>('history-report-empty'));
              }
              Widget row(String label, String value) => Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacings.xs),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text(label, style: TextStyles.bodySecondary)),
                    Text(value, style: TextStyles.body),
                  ],
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                key: const ValueKey<String>('history-report'),
                children: <Widget>[
                  row(l10n.historyReportDistance, fmt.distance(r.distanceMeters)),
                  row(l10n.historyReportMoving, fmt.duration(r.movingTime)),
                  row(l10n.historyReportStill, fmt.duration(r.stillTime)),
                  row(l10n.historyReportTrips, '${r.trips}'),
                  row(l10n.historyReportTopSpeed, fmt.speed(r.topSpeedMps)),
                  if (r.places.isNotEmpty) ...<Widget>[
                    const SizedBox(height: Spacings.sm),
                    Text(l10n.historyReportPlaces, style: TextStyles.sectionHeader),
                    for (final VisitedPlace v in r.places)
                      row(v.place.name, l10n.historyReportVisits(v.visits, fmt.duration(v.totalTime))),
                  ],
                  if (r.otherStops > 0)
                    row(l10n.historyReportOtherStops(r.otherStops), ''),
                  const SizedBox(height: Spacings.sm),
                  Text(l10n.historyReportDisclaimer, style: TextStyles.footnote),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
