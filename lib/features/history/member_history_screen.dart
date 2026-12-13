import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/location_point.dart';
import '../../domain/history/history_timeline.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/loading_indicator.dart';
import '../../shared/widgets/map_markers.dart';
import '../circles/circle_controller.dart';

/// A member's location history for one day: route on the map and a timeline
/// of stays and trips.
class MemberHistoryScreen extends StatefulWidget {
  const MemberHistoryScreen({super.key, required this.memberUid});

  final String memberUid;

  @override
  State<MemberHistoryScreen> createState() => _MemberHistoryScreenState();
}

/// Days of history that can be browsed.
const int _historyDays = 30;

class _MemberHistoryScreenState extends State<MemberHistoryScreen> {
  final MapController _map = MapController();
  int _dayOffset = 0;
  bool _loading = true;
  Object? _error;
  List<LocationPoint> _points = const <LocationPoint>[];
  List<TimelineEntry> _timeline = const <TimelineEntry>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _points.isEmpty && _error == null) _load();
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
    final CircleController circles = context.services.circles;
    final String? circleId = circles.activeCircle?.id;
    if (circleId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<LocationPoint> points = await context.services.backends.history
          .fetchPoints(
            circleId,
            widget.memberUid,
            _dayStart,
            _dayStart.add(const Duration(days: 1)),
          );
      if (!mounted) return;
      setState(() {
        _points = points;
        _timeline = const HistoryTimelineBuilder().build(
          points,
          circles.places,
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
      // Map not laid out yet.
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    final CircleMember? member = circles.memberById(widget.memberUid);
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final DateTime now = DateTime.now();
    final List<GeoCoordinate> route = _points
        .map((LocationPoint p) => p.coordinate)
        .toList();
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
      return Center(
        child: Padding(
          padding: Paddings.screenAll,
          child: ErrorMessage(
            message: l10n.errorMessage(_error),
            retryLabel: l10n.actionRetry,
            onRetry: _load,
          ),
        ),
      );
    }
    if (_timeline.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: AppIcons.history,
            title: l10n.historyEmptyTitle,
            message: l10n.historyEmptyBody,
          ),
        ),
      );
    }
    return ListView(
      children: <Widget>[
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
