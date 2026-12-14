import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/pin_clustering.dart';
import '../../services/permissions/permission_service.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/floating_map_button.dart';
import '../../shared/widgets/glass_surface.dart';
import '../../shared/widgets/edge_pin_layer.dart';
import '../../shared/widgets/map_camera_animator.dart';
import '../../shared/widgets/map_markers.dart';
import '../../shared/widgets/map_pin_layer.dart';
import '../../shared/widgets/option_selector.dart';
import '../../shared/widgets/permission_sheet.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../circles/circle_controller.dart';
import '../circles/circle_switcher_sheet.dart';
import '../home/home_controller.dart';
import 'widgets/map_search_sheet.dart';
import 'widgets/member_detail_panel.dart';
import 'widgets/sheet_lists.dart';

/// The map tab: every member of the active circle on a full-screen map with a
/// draggable sheet of People / Items / Places.
class LocationTab extends StatefulWidget {
  const LocationTab({super.key});

  @override
  State<LocationTab> createState() => _LocationTabState();
}

class _LocationTabState extends State<LocationTab>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MapController _map = MapController();

  /// How many zoom levels closing a person's panel steps back out.
  static const double _deselectZoomOut = 2;
  late final MapCameraAnimator _camera = MapCameraAnimator(
    controller: _map,
    vsync: this,
  );
  final DraggableScrollableController _sheet = DraggableScrollableController();
  double _sheetExtent = MapTokens.sheetMinSize;
  double _closedExtent = MapTokens.sheetMinSize;
  bool _closedExtentReady = false;
  double _closedRowHeight = Heights.listTile;
  final GlobalKey _closedPreviewKey = GlobalKey();
  final GlobalKey _detailPanelKey = GlobalKey();
  String? _prevSelectedUid;
  GeoCoordinate? _lastFollowedCoordinate;
  double? _extentBeforeSelect;
  int _handledFocus = -1;
  int _handledExpand = -1;
  bool _framedOnce = false;
  bool _appForeground = true;
  CircleController? _circlesRef;
  HomeController? _homeRef;

  /// Set when sharing is turned on: the map follows the person's own pin as
  /// soon as it has a published location.
  bool _focusMePending = false;

  /// Whether the map has been framed on the person's own pin at least once, so
  /// a first framing on other people (own pin not known yet) is corrected.
  bool _framedOnMe = false;
  bool _mapReady = false;
  final ValueNotifier<int> _cameraTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool foreground = state == AppLifecycleState.resumed;
    if (foreground == _appForeground) return;
    _appForeground = foreground;
    _circlesRef?.setLiveWatchedMember(
      foreground ? _homeRef?.selectedMemberUid : null,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _circlesRef?.setLiveWatchedMember(null);
    _camera.dispose();
    _cameraTick.dispose();
    _sheet.dispose();
    super.dispose();
  }

  /// Members to draw: everyone with a location being shared, plus the person
  /// themself from their last known location when none is published (paused).
  List<CircleMember> _locatedMembers(CircleController circles) => circles
      .members
      .where((CircleMember m) => _locationOf(m, circles) != null)
      .toList();

  /// Where a member is drawn: the published location, or for the person
  /// themself, the last location kept on this phone.
  MemberLocation? _locationOf(CircleMember m, CircleController circles) {
    if (m.location != null && m.sharingLocation) return m.location;
    final String? circleId = circles.activeCircle?.id;
    if (m.uid != circles.uid || circleId == null) return null;
    return circles.lastOwnLocationIn(circleId);
  }

  /// Gap under the sheet: sits cleanly above the floating navigation bar
  /// (whose height is already included in [MediaQuery.paddingOf]), matching
  /// the gap between the sheet and the buttons above it.
  double _sheetBottomInset() =>
      MediaQuery.paddingOf(context).bottom + Spacings.lg;

  /// Distance from the bottom of the screen to the top of the sheet.
  double _sheetTopFromBottom() {
    final double inset = _sheetBottomInset();
    return inset + (MediaQuery.sizeOf(context).height - inset) * _sheetExtent;
  }

  /// The sheet is pulled up past its starting size: the map buttons hide.
  bool get _sheetExpanded => _sheetExtent > _closedExtent + 0.01;

  /// Dragging the handle resizes the sheet directly, regardless of how much
  /// content the list holds, so closed (one row) is always easy to expand.
  void _onHandleDragUpdate(DragUpdateDetails details) {
    if (!_sheet.isAttached) return;
    final double height = MediaQuery.sizeOf(context).height;
    if (height <= 0) return;
    final double next = (_sheet.size - details.delta.dy / height).clamp(
      _closedExtent,
      MapTokens.sheetMaxSize,
    );
    _sheet.jumpTo(next);
  }

  /// Snaps the handle drag to closed or open, whichever is nearer, or the
  /// other one on a fast flick in its direction.
  void _onHandleDragEnd(DragEndDetails details) {
    if (!_sheet.isAttached) return;
    final List<double> stages = <double>[_closedExtent, MapTokens.sheetMaxSize];
    final double current = _sheet.size;
    final double velocity = details.primaryVelocity ?? 0;
    double target;
    if (velocity < -200) {
      target = stages.firstWhere(
        (double s) => s > current + 0.01,
        orElse: () => stages.last,
      );
    } else if (velocity > 200) {
      target = stages.lastWhere(
        (double s) => s < current - 0.01,
        orElse: () => stages.first,
      );
    } else {
      target = stages.reduce(
        (double a, double b) =>
            (current - a).abs() <= (current - b).abs() ? a : b,
      );
    }
    _sheet.animateTo(
      target,
      duration: MotionDurations.fast,
      curve: Curves.easeOut,
    );
  }

  EdgeInsets _visibleInsets() => EdgeInsets.fromLTRB(
    MapTokens.fitPadding,
    MapTokens.fitPadding + Heights.topBar,
    MapTokens.fitPadding,
    _sheetTopFromBottom() + MapTokens.fitPadding,
  );

  /// Centres the map on the signed-in person and nothing else.
  void _recenterOnMe(CircleController circles, {bool animate = true}) {
    final String? uid = circles.uid;
    final CircleMember? me = uid == null ? null : circles.memberById(uid);
    final MemberLocation? location = me == null
        ? null
        : _locationOf(me, circles);
    if (location == null) return;
    _fit(
      <GeoCoordinate>[location.coordinate],
      maxZoom: MapTokens.memberFocusZoom,
      animate: animate,
    );
  }

  /// Members of the biggest group of locations within [MapTokens.groupLinkMeters]
  /// of each other (not necessarily including the signed-in person).
  List<CircleMember> _biggestGroup(
    List<CircleMember> located,
    CircleController circles,
  ) {
    final Set<String> group = PinClustering.focusGroup(
      <ClusterPin>[
        for (final CircleMember m in located)
          ClusterPin(
            id: m.uid,
            coordinate: _locationOf(m, circles)!.coordinate,
            isSelf: m.uid == circles.uid,
          ),
      ],
      linkMeters: MapTokens.groupLinkMeters,
    ).map((ClusterPin p) => p.id).toSet();
    return located.where((CircleMember m) => group.contains(m.uid)).toList();
  }

  /// Frames the selected member, the signed-in person on the very first
  /// framing, or otherwise the biggest group (the others stay reachable from
  /// the People list). Returns false when there was nothing to frame.
  bool _frame(
    CircleController circles,
    HomeController home, {
    required bool animate,
  }) {
    if (!_mapReady) return false;
    final String? selected = home.selectedMemberUid;
    final List<CircleMember> located = _locatedMembers(circles);
    List<CircleMember> targets;
    if (selected != null) {
      targets = located.where((CircleMember x) => x.uid == selected).toList();
    } else if (!_framedOnce) {
      // The app opens centred on the signed-in person, not the whole circle.
      final String? uid = circles.uid;
      final List<CircleMember> mine = located
          .where((CircleMember m) => m.uid == uid)
          .toList();
      targets = mine.isNotEmpty ? mine : _biggestGroup(located, circles);
    } else {
      targets = _biggestGroup(located, circles);
    }
    if (targets.isEmpty) return false;
    _fit(
      targets
          .map((CircleMember m) => _locationOf(m, circles)!.coordinate)
          .toList(),
      maxZoom: selected == null && targets.length > 1
          ? MapTokens.circleOverviewMaxZoom
          : MapTokens.memberFocusZoom,
      animate: animate,
    );
    return true;
  }

  void _fit(
    List<GeoCoordinate> coordinates, {
    required double maxZoom,
    required bool animate,
  }) {
    if (!_mapReady || coordinates.isEmpty) return;
    _camera.fit(
      CameraFit.coordinates(
        coordinates: coordinates.map(toLatLng).toList(),
        padding: _visibleInsets(),
        maxZoom: maxZoom,
      ),
      animate: animate && !reduceMotion(context),
    );
  }

  /// Locks the map camera directly onto [coordinate] in the centre of the
  /// visible map area on every slide frame so a selected moving pin stays
  /// dead-centre while the map glides underneath.
  void _centerSelectedPin(GeoCoordinate coordinate) {
    if (!_mapReady) return;
    _camera.stop();
    final double zoom = _map.camera.zoom;
    final MapCamera target = CameraFit.coordinates(
      coordinates: <GeoCoordinate>[coordinate].map(toLatLng).toList(),
      padding: _visibleInsets(),
      maxZoom: zoom,
    ).fit(_map.camera);
    _map.move(target.center, zoom);
  }

  /// Closing a person's panel only steps the zoom back out, keeping the same
  /// centre. Nothing else on the map moves.
  void _zoomOutOnDeselect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      final MapCamera camera = _map.camera;
      final double wanted = camera.zoom - _deselectZoomOut;
      _camera.moveTo(
        camera.center,
        wanted < MapTokens.minZoom ? MapTokens.minZoom : wanted,
        animate: !reduceMotion(context),
      );
    });
  }

  void _afterBuild(CircleController circles, HomeController home) {
    _circlesRef = circles;
    _homeRef = home;
    circles.setLiveWatchedMember(
      _appForeground ? home.selectedMemberUid : null,
    );
    if (!_sheetExpanded && home.selectedMemberUid == null) _measureClosedRow();
    final String? nowSelected = home.selectedMemberUid;
    if (nowSelected != _prevSelectedUid) {
      _lastFollowedCoordinate = null;
      if (nowSelected != null) {
        // Selecting a person opens their panel at a size that fits it,
        // whatever stage the sheet was at.
        _extentBeforeSelect ??= _sheet.isAttached ? _sheet.size : _closedExtent;
        _measureDetailPanel();
      } else if (_extentBeforeSelect != null) {
        // Closing the panel returns the sheet to where it was before.
        final double restore = _extentBeforeSelect!;
        _extentBeforeSelect = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _sheet.isAttached) {
            _sheet.animateTo(
              restore,
              duration: MotionDurations.fast,
              curve: Curves.easeOut,
            );
          }
        });
      }
      if (nowSelected == null && _prevSelectedUid != null) {
        _zoomOutOnDeselect();
      }
      _prevSelectedUid = nowSelected;
    }
    if (home.expandSheetRequest != _handledExpand) {
      _handledExpand = home.expandSheetRequest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _sheet.isAttached) {
          _sheet.animateTo(
            MapTokens.sheetMaxSize,
            duration: MotionDurations.fast,
            curve: Curves.easeOut,
          );
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if ((_focusMePending || !_framedOnMe) && home.selectedMemberUid == null) {
        final CircleMember? me = circles.me;
        if (me != null && me.sharingLocation && me.location != null) {
          _focusMePending = false;
          _framedOnMe = true;
          _recenterOnMe(circles, animate: _framedOnce);
          _framedOnce = true;
          return;
        }
      }
      // The very first framing jumps; later ones glide.
      if (home.focusRequest != _handledFocus) {
        _handledFocus = home.focusRequest;
        if (_frame(circles, home, animate: _framedOnce)) _framedOnce = true;
        final CircleMember? sel = home.selectedMemberUid == null
            ? null
            : circles.memberById(home.selectedMemberUid!);
        _lastFollowedCoordinate = sel == null
            ? null
            : _locationOf(sel, circles)?.coordinate;
      } else if (home.selectedMemberUid != null && _mapReady) {
        // While a member is selected, keep the camera locked to them.
        // Smooth animated slides call [_centerSelectedPin] on every frame via
        // [onSelectedPinTick]; when reduced motion skips the slide, jump here.
        final CircleMember? sel = circles.memberById(home.selectedMemberUid!);
        final GeoCoordinate? next = sel == null
            ? null
            : _locationOf(sel, circles)?.coordinate;
        if (next != null &&
            _lastFollowedCoordinate != null &&
            next != _lastFollowedCoordinate) {
          _lastFollowedCoordinate = next;
          if (reduceMotion(context)) {
            _centerSelectedPin(next);
          }
        } else if (next != null && _lastFollowedCoordinate == null) {
          _lastFollowedCoordinate = next;
        }
      } else if (!_framedOnce && _locatedMembers(circles).isNotEmpty) {
        _framedOnce = _frame(circles, home, animate: false);
      }
    });
  }

  MapPin _pinFor(
    CircleMember m,
    CircleController circles,
    HomeController home,
    DateTime now,
  ) {
    final MemberLocation location = _locationOf(m, circles)!;
    final bool selected = m.uid == home.selectedMemberUid;
    final bool dimmed = home.selectedMemberUid != null && !selected;
    final double? heading =
        m.sharingLocation &&
            location.speedMps >= 1.5 &&
            location.headingDegrees != null
        ? location.headingDegrees
        : null;
    final Widget marker = MemberMarker(
      seed: m.uid,
      initials: m.initials,
      photoUrl: m.photoUrl,
      sharing: m.sharingLocation,
      headingDegrees: heading,
    );
    return MapPin(
      id: m.uid,
      coordinate: location.coordinate,
      isSelf: m.uid == circles.uid,
      selected: selected,
      sharing: m.sharingLocation,
      avatar: ClusterAvatar(
        seed: m.uid,
        initials: m.initials,
        photoUrl: m.photoUrl,
      ),
      child: GestureDetector(
        onTap: () => home.selectMember(m.uid),
        child: dimmed ? Opacity(opacity: 0.4, child: marker) : marker,
      ),
    );
  }

  Future<void> _onRecenterTapped(CircleController circles) async {
    final String? uid = circles.uid;
    final CircleMember? me = uid == null ? null : circles.memberById(uid);
    final MemberLocation? location = me == null
        ? null
        : _locationOf(me, circles);
    if (location != null) {
      _recenterOnMe(circles);
      return;
    }
    final bool granted = await ensureAppPermission(
      context,
      AppPermission.location,
    );
    if (!granted || !mounted) return;
    _focusMePending = true;
    _recenterOnMe(circles);
  }

  Future<void> _checkIn() async {
    final AppLocalizations l10n = context.l10n;
    final String? circleId = context.services.circles.activeCircle?.id;
    if (circleId == null) return;
    final bool granted = await ensureAppPermission(
      context,
      AppPermission.location,
    );
    if (!granted || !mounted) return;
    final bool ok = await context.services.tracker.checkIn(circleId);
    if (mounted) {
      showAppSnack(context, ok ? l10n.checkInSent : l10n.checkInFailed);
    }
  }

  Future<void> _toggleSharing(bool enabled) async {
    final AppLocalizations l10n = context.l10n;
    if (enabled) {
      final bool granted = await ensureAppPermission(
        context,
        AppPermission.location,
      );
      if (!granted || !mounted) return;
    }
    try {
      await context.services.circles.setSharingEverywhere(enabled);
      if (mounted) {
        showAppSnack(context, enabled ? l10n.sharingOn : l10n.sharingOff);
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  Future<void> _openSearch(
    CircleController circles,
    HomeController home,
    Formatters fmt,
  ) async {
    final MapSearchSelection? result = await showMapSearchSheet(
      context,
      circles: circles,
      home: home,
      fmt: fmt,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case MapSearchMemberSelection(:final CircleMember member):
        home.selectMember(member.uid);
      case MapSearchPlaceSelection(:final Place place):
        home.selectMember(null);
        _fit(
          <GeoCoordinate>[place.center],
          maxZoom: MapTokens.memberFocusZoom,
          animate: true,
        );
    }
  }

  Future<void> _pickMapStyle() async {
    final AppLocalizations l10n = context.l10n;
    final MapStyle? style = await showAppBottomSheet<MapStyle>(
      context,
      title: l10n.mapType,
      builder: (BuildContext ctx) => OptionSelector<MapStyle>(
        options: MapStyle.values,
        selected: context.services.settings.value.mapStyle,
        labelOf: (MapStyle s) => s == MapStyle.standard
            ? l10n.mapTypeStandard
            : l10n.mapTypeSatellite,
        onChanged: (MapStyle s) => Navigator.of(ctx).pop(s),
      ),
    );
    if (style != null && mounted) {
      await context.services.settings.update(
        (AppSettings s) => s.copyWith(mapStyle: style),
      );
    }
  }

  /// Extent of the closed stage: the handle plus one full, uncropped
  /// person row. [_closedRowHeight] starts as an estimate and is corrected,
  /// once the actual preview row is laid out, by [_measureClosedRow].
  double _closedSheetExtentFor(BuildContext context) {
    final double available =
        MediaQuery.sizeOf(context).height - _sheetBottomInset();
    return ((Heights.sheetDragHandle + _closedRowHeight) / available).clamp(
      0.0,
      MapTokens.sheetMaxSize,
    );
  }

  /// The preview row's text can wrap onto a second line, making it taller
  /// than [Heights.listTile]: once it is laid out, measure it for real and
  /// correct the closed extent so the row is never cropped.
  void _measureClosedRow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final double? height =
          (_closedPreviewKey.currentContext?.findRenderObject() as RenderBox?)
              ?.size
              .height;
      if (height == null || (height - _closedRowHeight).abs() < 0.5) return;
      final bool wasAtClosed = !_sheetExpanded;
      setState(() {
        _closedRowHeight = height;
        _closedExtent = _closedSheetExtentFor(context);
      });
      if (wasAtClosed && _sheet.isAttached) _sheet.jumpTo(_closedExtent);
    });
  }

  /// Opens the sheet to fit the selected person's detail panel, however
  /// tall it turns out to be.
  void _measureDetailPanel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sheet.isAttached) return;
      final double? height =
          (_detailPanelKey.currentContext?.findRenderObject() as RenderBox?)
              ?.size
              .height;
      if (height == null) return;
      final double available =
          MediaQuery.sizeOf(context).height - _sheetBottomInset();
      final double extent = ((Heights.sheetDragHandle + height) / available)
          .clamp(_closedExtent, MapTokens.sheetMaxSize);
      _sheet.animateTo(
        extent,
        duration: MotionDurations.fast,
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _closedExtent = _closedSheetExtentFor(context);
    _closedExtentReady = true;
    // Keep the two in sync before the sheet has reported its own extent, so
    // the very first build doesn't read itself as already expanded.
    if (!_sheet.isAttached) _sheetExtent = _closedExtent;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    final HomeController home = context.services.home;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        circles,
        home,
        context.services.settings,
        context.services.tracker,
      ]),
      builder: (BuildContext context, _) {
        _afterBuild(circles, home);
        final Formatters fmt = Formatters(
          Localizations.localeOf(context),
          l10n,
          context.services.settings.value.distanceUnit,
        );
        final DateTime now = DateTime.now();
        final List<CircleMember> located = _locatedMembers(circles);
        final CircleMember? selected = home.selectedMemberUid == null
            ? null
            : circles.memberById(home.selectedMemberUid!);
        final bool sharing = circles.sharingAnywhere;
        final double sheetTop = _sheetTopFromBottom();
        // Off-screen members sit on the real screen border, clear only of the
        // system bars. Buttons, menu and sheet are drawn over the pins and
        // the pins pass behind them: nothing here reacts to that UI. The
        // view's own padding is used because the Scaffold adds the height of
        // the bottom menu to MediaQuery.padding for the body.
        final EdgeInsets systemInsets = MediaQueryData.fromView(
          View.of(context),
        ).padding;
        const double edgePinMargin = 8;
        final EdgeInsets edgeInsets = EdgeInsets.fromLTRB(
          edgePinMargin,
          systemInsets.top + edgePinMargin,
          edgePinMargin,
          systemInsets.bottom + edgePinMargin,
        );
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: AppMap(
                controller: _map,
                style: context.services.settings.value.mapStyle,
                initialCenter: located.isEmpty
                    ? null
                    : _locationOf(located.first, circles)!.coordinate,
                onTap: (_) => home.selectMember(null),
                circles: <AppMapCircle>[
                  for (final Place p in circles.places)
                    AppMapCircle(
                      center: p.center,
                      radiusMeters: p.radiusMeters,
                    ),
                ],
                markers: <AppMapMarker>[
                  for (final Place p in circles.places)
                    AppMapMarker(
                      id: 'place-${p.id}',
                      coordinate: p.center,
                      width: Sizes.placeMarker,
                      height: Sizes.placeMarker,
                      anchorBottom: false,
                      child: GestureDetector(
                        onTap: () => openPlace(context, p),
                        child: const PlaceMarker(),
                      ),
                    ),
                ],
                pins: <MapPin>[
                  for (final CircleMember m in located)
                    _pinFor(m, circles, home, now),
                ],
                clusterBuilder: (BuildContext context, List<MapPin> members) {
                  final Widget cluster = ClusterMarker(
                    count: members.length,
                    // A group is red only when every member in it is paused.
                    sharing: members.any((MapPin pin) => pin.sharing),
                    avatars: <ClusterAvatar>[
                      for (final MapPin pin in members)
                        if (circles.memberById(pin.id)
                            case final CircleMember m)
                          ClusterAvatar(
                            seed: m.uid,
                            initials: m.initials,
                            photoUrl: m.photoUrl,
                          ),
                    ],
                  );
                  return home.selectedMemberUid != null
                      ? Opacity(opacity: 0.4, child: cluster)
                      : cluster;
                },
                edgeInsets: edgeInsets,
                cameraTick: _cameraTick,
                onSelectedPinTick: _centerSelectedPin,
                onClusterTap: (List<MapPin> members) => _fit(
                  members.map((MapPin p) => p.coordinate).toList(),
                  maxZoom: MapTokens.maxZoom,
                  animate: true,
                ),
              ),
            ),
            // Bubbles for members off the visible map. Right above the map and
            // before every button, sheet and menu below, so all of those draw
            // over them.
            Positioned.fill(
              child: EdgePinOverlay(
                controller: _map,
                camera: _cameraTick,
                ready: () => _mapReady,
                pins: <MapPin>[
                  for (final CircleMember m in located)
                    _pinFor(m, circles, home, now),
                ],
                insets: edgeInsets,
                dimmed: home.selectedMemberUid != null,
                onTap: (List<MapPin> members) {
                  if (members.length == 1) {
                    home.selectMember(members.single.id);
                  } else {
                    _fit(
                      members.map((MapPin p) => p.coordinate).toList(),
                      maxZoom: MapTokens.circleOverviewMaxZoom,
                      animate: true,
                    );
                  }
                },
              ),
            ),
            // Marks the map as ready after the first frame so camera moves are safe.
            Builder(
              builder: (_) {
                if (!_mapReady) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    _mapReady = true;
                    // The edge pins read the camera: tell them it exists now.
                    _cameraTick.value++;
                  });
                }
                return const SizedBox.shrink();
              },
            ),
            SafeArea(
              child: Padding(
                padding: Paddings.mapEdge,
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _SearchPill(
                          label: l10n.tabSearch,
                          onTap: () => _openSearch(circles, home, fmt),
                        ),
                        const Spacer(),
                        FloatingMapButton(
                          key: const ValueKey<String>('sharing-toggle'),
                          icon: AppIcons.mapLocation,
                          tooltip: sharing
                              ? l10n.sharingPauseTooltip
                              : l10n.sharingResumeTooltip,
                          background: sharing
                              ? BackgroundColors.brand
                              : Glass.tint,
                          foreground: sharing
                              ? TextColors.onBrand
                              : TextColors.primary,
                          onPressed: () => _toggleSharing(!sharing),
                        ),
                        const SizedBox(width: Sizes.navGap),
                        _ProfileButton(
                          user: circles.user,
                          tooltip: l10n.tabProfile,
                          onTap: () =>
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.settings),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Bottom row: check-in on the left, the circle switcher on the
            // right.
            Positioned(
              left: Spacings.lg,
              right: Spacings.lg,
              bottom: sheetTop + Spacings.lg,
              child: AnimatedOpacity(
                opacity: _sheetExpanded ? 0 : 1,
                duration: MotionDurations.fast,
                child: IgnorePointer(
                  ignoring: _sheetExpanded,
                  child: Row(
                    children: <Widget>[
                      FloatingMapButton(
                        key: const ValueKey<String>('check-in'),
                        icon: AppIcons.checkIn,
                        label: l10n.checkIn,
                        onPressed: _checkIn,
                      ),
                      const Spacer(),
                      _CircleSwitcherPill(
                        name: circles.activeCircle?.name ?? '',
                        onTap: () => showCircleSwitcher(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Right edge, stacked above the bottom row: recenter and map type.
            Positioned(
              right: Spacings.lg,
              bottom:
                  sheetTop + Spacings.lg + Sizes.floatingButton + Sizes.navGap,
              child: AnimatedOpacity(
                opacity: _sheetExpanded ? 0 : 1,
                duration: MotionDurations.fast,
                child: IgnorePointer(
                  ignoring: _sheetExpanded,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      FloatingMapButton(
                        icon: AppIcons.recenter,
                        tooltip: l10n.recenter,
                        onPressed: () => _onRecenterTapped(circles),
                      ),
                      const SizedBox(height: Sizes.navGap),
                      FloatingMapButton(
                        key: const ValueKey<String>('map-style'),
                        icon: AppIcons.layers,
                        tooltip: l10n.mapType,
                        onPressed: _pickMapStyle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (DraggableScrollableNotification n) {
                setState(() => _sheetExtent = n.extent);
                return false;
              },
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  Spacings.lg,
                  0,
                  Spacings.lg,
                  _sheetBottomInset(),
                ),
                child: DraggableScrollableSheet(
                  controller: _sheet,
                  // The sheet opens closed (one full row); _closedExtent,
                  // known only once laid out, sizes it exactly.
                  initialChildSize: _closedExtentReady
                      ? _closedExtent
                      : MapTokens.sheetMinSize,
                  minChildSize: _closedExtentReady
                      ? _closedExtent
                      : MapTokens.sheetMinSize,
                  maxChildSize: MapTokens.sheetMaxSize,
                  snap: true,
                  snapSizes: <double>[
                    _closedExtentReady ? _closedExtent : MapTokens.sheetMinSize,
                    MapTokens.sheetMaxSize,
                  ],
                  builder: (BuildContext context, ScrollController scroll) =>
                      GlassSurface(
                        borderRadius: Radii.sheet,
                        color: Glass.sheetTint,
                        // The handle sits above the list, outside its
                        // scrollable, so dragging it always resizes the sheet
                        // instead of competing with the list's own scrolling.
                        child: Stack(
                          children: <Widget>[
                            ListView(
                              key: const ValueKey<String>('map-sheet'),
                              controller: scroll,
                              padding: const EdgeInsets.only(
                                top: Heights.sheetDragHandle,
                              ),
                              children: <Widget>[
                                if (selected != null)
                                  KeyedSubtree(
                                    key: _detailPanelKey,
                                    child: MemberDetailPanel(
                                      member: selected,
                                      isMe: selected.uid == circles.uid,
                                      fmt: fmt,
                                      onClose: () => home.selectMember(null),
                                      onCheckIn: _checkIn,
                                    ),
                                  )
                                else if (!_sheetExpanded)
                                  for (final Widget row in closedPreviewRow(
                                    context,
                                    circles: circles,
                                    fmt: fmt,
                                    onSelect: (CircleMember m) =>
                                        home.selectMember(m.uid),
                                  ))
                                    KeyedSubtree(
                                      key: _closedPreviewKey,
                                      child: row,
                                    )
                                else ...<Widget>[
                                  Padding(
                                    padding: Paddings.screen,
                                    child: SegmentedTabs(
                                      labels: <String>[
                                        l10n.sheetPeople,
                                        l10n.sheetPlaces,
                                      ],
                                      keys: const <Key>[
                                        ValueKey<String>('sheet-people'),
                                        ValueKey<String>('sheet-places'),
                                      ],
                                      selected: home.sheetTab.index,
                                      onChanged: (int i) => home.selectSheetTab(
                                        SheetTab.values[i],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: Spacings.sm),
                                  ...switch (home.sheetTab) {
                                    SheetTab.people => peopleRows(
                                      context,
                                      circles: circles,
                                      fmt: fmt,
                                      onSelect: (CircleMember m) =>
                                          home.selectMember(m.uid),
                                    ),
                                    SheetTab.places => placeRows(
                                      context,
                                      circles: circles,
                                      onSelect: (Place p) =>
                                          openPlace(context, p),
                                    ),
                                  },
                                ],
                              ],
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onVerticalDragUpdate: _onHandleDragUpdate,
                                onVerticalDragEnd: _onHandleDragEnd,
                                child: const SizedBox(
                                  height: Heights.sheetDragHandle,
                                  child: SheetHandle(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Search entry in the top bar: looks like the circle pill, opens the search
/// screen on tap.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassSurface(
    key: const ValueKey<String>('home-search'),
    borderRadius: Radii.chip,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: Sizes.floatingButton,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacings.xl),
            child: Row(
              children: <Widget>[
                const AppIcon(
                  AppIcons.search,
                  size: IconSizes.sm,
                  color: TextColors.secondary,
                ),
                const SizedBox(width: Spacings.xs),
                Text(
                  label,
                  style: TextStyles.bodyStrong.copyWith(
                    color: TextColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Profile avatar in the top bar, round like the other floating buttons.
class _ProfileButton extends StatelessWidget {
  const _ProfileButton({
    required this.user,
    required this.tooltip,
    required this.onTap,
  });

  final AppUser? user;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: GestureDetector(
      key: const ValueKey<String>('profile-avatar'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppAvatar(
        seed: user?.uid ?? '',
        initials: user?.initials ?? '?',
        photoUrl: user?.photoUrl,
        size: Sizes.floatingButton,
      ),
    ),
  );
}

class _CircleSwitcherPill extends StatelessWidget {
  const _CircleSwitcherPill({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassSurface(
    key: const ValueKey<String>('circle-switcher'),
    borderRadius: Radii.chip,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: Sizes.floatingButton,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacings.xl),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: Widths.dialogMax / 2,
                  ),
                  child: Text(
                    name,
                    style: TextStyles.bodyStrong,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: Spacings.xs),
                const AppIcon(AppIcons.chevronDown, size: IconSizes.sm),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
