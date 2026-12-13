import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/pin_clustering.dart';
import '../../services/location/location_source.dart';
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
import '../../shared/widgets/segmented_tabs.dart';
import '../circles/circle_controller.dart';
import '../circles/circle_switcher_sheet.dart';
import '../home/home_controller.dart';
import 'widgets/member_detail_panel.dart';
import 'widgets/sheet_lists.dart';

/// The map tab: every member of the active circle on a full-screen map with a
/// draggable sheet of People / Items / Places.
class LocationTab extends StatefulWidget {
  const LocationTab({super.key});

  @override
  State<LocationTab> createState() => _LocationTabState();
}

class _LocationTabState extends State<LocationTab> with SingleTickerProviderStateMixin {
  final MapController _map = MapController();
  late final MapCameraAnimator _camera = MapCameraAnimator(controller: _map, vsync: this);
  final DraggableScrollableController _sheet = DraggableScrollableController();
  double _sheetExtent = MapTokens.sheetInitialSize;
  int _handledFocus = -1;
  bool _framedOnce = false;
  bool _mapReady = false;
  final ValueNotifier<int> _cameraTick = ValueNotifier<int>(0);

  @override
  void dispose() {
    _camera.dispose();
    _cameraTick.dispose();
    _sheet.dispose();
    super.dispose();
  }

  /// Members to draw: everyone with a location being shared, plus the person
  /// themself from their last known location when none is published (paused).
  List<CircleMember> _locatedMembers(CircleController circles) => circles.members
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

  /// Insets that keep framed pins clear of the top bar and the sheet.
  EdgeInsets _visibleInsets() {
    final double height = MediaQuery.sizeOf(context).height;
    return EdgeInsets.fromLTRB(
      MapTokens.fitPadding,
      MapTokens.fitPadding + Heights.topBar,
      MapTokens.fitPadding,
      height * _sheetExtent + MapTokens.fitPadding,
    );
  }

  /// Frames the selected member, or the circle: when members are far apart
  /// only the biggest group is framed (the others stay reachable from the
  /// People list). Returns false when there was nothing to frame.
  bool _frame(CircleController circles, HomeController home, {required bool animate}) {
    if (!_mapReady) return false;
    final String? selected = home.selectedMemberUid;
    final List<CircleMember> located = _locatedMembers(circles);
    final List<CircleMember> targets;
    if (selected != null) {
      targets = located.where((CircleMember x) => x.uid == selected).toList();
    } else {
      final Set<String> group = PinClustering.focusGroup(
        <ClusterPin>[
          for (final CircleMember m in located)
            ClusterPin(id: m.uid, coordinate: _locationOf(m, circles)!.coordinate, isSelf: m.uid == circles.uid),
        ],
        linkMeters: MapTokens.groupLinkMeters,
      ).map((ClusterPin p) => p.id).toSet();
      targets = located.where((CircleMember m) => group.contains(m.uid)).toList();
    }
    if (targets.isEmpty) return false;
    _fit(
      targets.map((CircleMember m) => _locationOf(m, circles)!.coordinate).toList(),
      maxZoom: selected == null && targets.length > 1 ? MapTokens.circleOverviewMaxZoom : MapTokens.memberFocusZoom,
      animate: animate,
    );
    return true;
  }

  void _fit(List<GeoCoordinate> coordinates, {required double maxZoom, required bool animate}) {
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

  void _afterBuild(CircleController circles, HomeController home) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The very first framing jumps; later ones glide.
      if (home.focusRequest != _handledFocus) {
        _handledFocus = home.focusRequest;
        if (_frame(circles, home, animate: _framedOnce)) _framedOnce = true;
      } else if (!_framedOnce && _locatedMembers(circles).isNotEmpty) {
        _framedOnce = _frame(circles, home, animate: false);
      }
    });
  }

  MapPin _pinFor(CircleMember m, CircleController circles, HomeController home, DateTime now) {
    final MemberLocation location = _locationOf(m, circles)!;
    final bool selected = m.uid == home.selectedMemberUid;
    return MapPin(
      id: m.uid,
      coordinate: location.coordinate,
      isSelf: m.uid == circles.uid,
      selected: selected,
      sharing: m.sharingLocation,
      avatar: ClusterAvatar(seed: m.uid, initials: m.initials, photoUrl: m.photoUrl),
      child: GestureDetector(
        onTap: () => home.selectMember(m.uid),
        child: MemberMarker(
          seed: m.uid,
          initials: m.initials,
          photoUrl: m.photoUrl,
          sharing: m.sharingLocation,
        ),
      ),
    );
  }

  Future<void> _checkIn() async {
    final AppLocalizations l10n = context.l10n;
    final String? circleId = context.services.circles.activeCircle?.id;
    if (circleId == null) return;
    final bool ok = await context.services.tracker.checkIn(circleId);
    if (mounted) showAppSnack(context, ok ? l10n.checkInSent : l10n.checkInFailed);
  }

  Future<void> _toggleSharing(bool enabled) async {
    final AppLocalizations l10n = context.l10n;
    try {
      await context.services.circles.setSharingEverywhere(enabled);
      if (mounted) showAppSnack(context, enabled ? l10n.sharingOn : l10n.sharingOff);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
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
        labelOf: (MapStyle s) => s == MapStyle.standard ? l10n.mapTypeStandard : l10n.mapTypeSatellite,
        onChanged: (MapStyle s) => Navigator.of(ctx).pop(s),
      ),
    );
    if (style != null && mounted) {
      await context.services.settings.update((AppSettings s) => s.copyWith(mapStyle: style));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CircleController circles = context.services.circles;
    final HomeController home = context.services.home;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[circles, home, context.services.settings, context.services.tracker]),
      builder: (BuildContext context, _) {
        _afterBuild(circles, home);
        final Formatters fmt = Formatters(
          Localizations.localeOf(context),
          l10n,
          context.services.settings.value.distanceUnit,
        );
        final DateTime now = DateTime.now();
        final List<CircleMember> located = _locatedMembers(circles);
        final CircleMember? selected =
            home.selectedMemberUid == null ? null : circles.memberById(home.selectedMemberUid!);
        final LocationAccess access = context.services.tracker.access;
        final bool locationOff = access != LocationAccess.always && access != LocationAccess.whileInUse;
        final bool sharing = circles.sharingAnywhere;
        final double sheetTop = MediaQuery.sizeOf(context).height * _sheetExtent;
        // Off-screen members sit on the real screen border, clear only of the
        // system bars. Buttons, menu and sheet are drawn over the pins and
        // the pins pass behind them: nothing here reacts to that UI. The
        // view's own padding is used because the Scaffold adds the height of
        // the bottom menu to MediaQuery.padding for the body.
        final EdgeInsets systemInsets = MediaQueryData.fromView(View.of(context)).padding;
        final EdgeInsets edgeInsets = EdgeInsets.fromLTRB(
          Spacings.xs,
          systemInsets.top + Spacings.xs,
          Spacings.xs,
          systemInsets.bottom + Spacings.xs,
        );
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: AppMap(
                controller: _map,
                attribution: l10n.mapAttribution,
                style: context.services.settings.value.mapStyle,
                initialCenter: located.isEmpty ? null : _locationOf(located.first, circles)!.coordinate,
                onTap: (_) => home.selectMember(null),
                circles: <AppMapCircle>[
                  for (final Place p in circles.places) AppMapCircle(center: p.center, radiusMeters: p.radiusMeters),
                ],
                markers: <AppMapMarker>[
                  for (final Place p in circles.places)
                    AppMapMarker(
                      id: 'place-${p.id}',
                      coordinate: p.center,
                      width: Sizes.placeMarker,
                      height: Sizes.placeMarker,
                      anchorBottom: false,
                      child: GestureDetector(onTap: () => openPlace(context, p), child: const PlaceMarker()),
                    ),
                ],
                pins: <MapPin>[
                  for (final CircleMember m in located) _pinFor(m, circles, home, now),
                ],
                clusterBuilder: (BuildContext context, List<MapPin> members) => ClusterMarker(
                  count: members.length,
                  // A group is red only when every member in it is paused.
                  sharing: members.any((MapPin pin) => pin.sharing),
                  avatars: <ClusterAvatar>[
                    for (final MapPin pin in members)
                      if (circles.memberById(pin.id) case final CircleMember m)
                        ClusterAvatar(seed: m.uid, initials: m.initials, photoUrl: m.photoUrl),
                  ],
                ),
                edgeInsets: edgeInsets,
                cameraTick: _cameraTick,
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
                  for (final CircleMember m in located) _pinFor(m, circles, home, now),
                ],
                insets: edgeInsets,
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
            Builder(builder: (_) {
              if (!_mapReady) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _mapReady = true;
                  // The edge pins read the camera: tell them it exists now.
                  _cameraTick.value++;
                });
              }
              return const SizedBox.shrink();
            }),
            SafeArea(
              child: Padding(
                padding: Paddings.mapTopBar,
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        // Same width as the sharing button on the right so the
                        // circle name stays centred.
                        const SizedBox(width: Sizes.floatingButton),
                        const Spacer(),
                        _CircleSwitcherPill(
                          name: circles.activeCircle?.name ?? '',
                          onTap: () => showCircleSwitcher(context),
                        ),
                        const Spacer(),
                        FloatingMapButton(
                          key: const ValueKey<String>('sharing-toggle'),
                          icon: sharing ? AppIcons.locationSharing : AppIcons.locationOff,
                          tooltip: sharing ? l10n.sharingPauseTooltip : l10n.sharingResumeTooltip,
                          background: sharing ? BackgroundColors.brand : Glass.tint,
                          foreground: sharing ? TextColors.onBrand : TextColors.primary,
                          onPressed: () => _toggleSharing(!sharing),
                        ),
                      ],
                    ),
                    if (locationOff) ...<Widget>[
                      const SizedBox(height: Spacings.sm),
                      InfoBanner(
                        icon: AppIcons.locationOff,
                        message: l10n.locationOffBanner,
                        actionLabel: l10n.turnOn,
                        onAction: access == LocationAccess.denied
                            ? context.services.tracker.requestAccess
                            : context.services.tracker.openSettings,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(
              left: Spacings.md,
              right: Spacings.md,
              bottom: sheetTop + Spacings.sm,
              child: Row(
                children: <Widget>[
                  FloatingMapButton(
                    key: const ValueKey<String>('check-in'),
                    icon: AppIcons.checkIn,
                    label: l10n.checkIn,
                    onPressed: _checkIn,
                  ),
                  const Spacer(),
                  FloatingMapButton(icon: AppIcons.recenter, tooltip: l10n.recenter, onPressed: home.requestRecenter),
                  const SizedBox(width: Spacings.sm),
                  FloatingMapButton(
                    key: const ValueKey<String>('map-style'),
                    icon: AppIcons.layers,
                    tooltip: l10n.mapType,
                    onPressed: _pickMapStyle,
                  ),
                ],
              ),
            ),
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (DraggableScrollableNotification n) {
                setState(() => _sheetExtent = n.extent);
                return false;
              },
              child: DraggableScrollableSheet(
                controller: _sheet,
                initialChildSize: MapTokens.sheetInitialSize,
                minChildSize: MapTokens.sheetMinSize,
                maxChildSize: MapTokens.sheetMaxSize,
                snap: true,
                snapSizes: MapTokens.sheetSnapSizes,
                builder: (BuildContext context, ScrollController scroll) => GlassSurface(
                  borderRadius: Radii.sheetTop,
                  color: Glass.sheetTint,
                  child: ListView(
                    key: const ValueKey<String>('map-sheet'),
                    controller: scroll,
                    padding: Paddings.none,
                    children: <Widget>[
                      const SheetHandle(),
                      if (selected != null)
                        MemberDetailPanel(
                          member: selected,
                          isMe: selected.uid == circles.uid,
                          fmt: fmt,
                          onClose: () => home.selectMember(null),
                          onCheckIn: _checkIn,
                        )
                      else ...<Widget>[
                        Padding(
                          padding: Paddings.screen,
                          child: SegmentedTabs(
                            labels: <String>[l10n.sheetPeople, l10n.sheetItems, l10n.sheetPlaces],
                            keys: const <Key>[
                              ValueKey<String>('sheet-people'),
                              ValueKey<String>('sheet-items'),
                              ValueKey<String>('sheet-places'),
                            ],
                            selected: home.sheetTab.index,
                            onChanged: (int i) => home.selectSheetTab(SheetTab.values[i]),
                          ),
                        ),
                        const SizedBox(height: Spacings.sm),
                        ...switch (home.sheetTab) {
                          SheetTab.people => peopleRows(
                              context,
                              circles: circles,
                              fmt: fmt,
                              onSelect: (CircleMember m) => home.selectMember(m.uid),
                            ),
                          SheetTab.items => itemRows(context),
                          SheetTab.places => placeRows(
                              context,
                              circles: circles,
                              onSelect: (Place p) => openPlace(context, p),
                            ),
                        },
                      ],
                    ],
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
            child: Padding(
              padding: Paddings.buttonSmall,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Widths.dialogMax / 2),
                    child: Text(name, style: TextStyles.bodyStrong, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: Spacings.xs),
                  const AppIcon(AppIcons.chevronDown, size: IconSizes.sm),
                ],
              ),
            ),
          ),
        ),
      );
}

