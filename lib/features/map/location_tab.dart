import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/place.dart';
import '../../domain/presence/member_status.dart';
import '../../services/location/location_source.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/floating_map_button.dart';
import '../../shared/widgets/glass_surface.dart';
import '../../shared/widgets/map_markers.dart';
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

class _LocationTabState extends State<LocationTab> {
  final MapController _map = MapController();
  final DraggableScrollableController _sheet = DraggableScrollableController();
  double _sheetExtent = MapTokens.sheetInitialSize;
  int _handledFocus = -1;
  bool _framedOnce = false;
  bool _mapReady = false;

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  List<CircleMember> _locatedMembers(CircleController circles) => circles.members
      .where((CircleMember m) => m.sharingLocation && m.location != null)
      .toList();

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

  void _frame(CircleController circles, HomeController home) {
    if (!_mapReady) return;
    final String? selected = home.selectedMemberUid;
    final List<CircleMember> located = _locatedMembers(circles);
    final List<CircleMember> targets = selected == null
        ? located
        : located.where((CircleMember x) => x.uid == selected).toList();
    if (targets.isEmpty) return;
    _map.fitCamera(CameraFit.coordinates(
      coordinates: targets.map((CircleMember m) => toLatLng(m.location!.coordinate)).toList(),
      padding: _visibleInsets(),
      maxZoom: selected == null && targets.length > 1 ? MapTokens.circleOverviewMaxZoom : MapTokens.memberFocusZoom,
    ));
  }

  void _afterBuild(CircleController circles, HomeController home) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (home.focusRequest != _handledFocus) {
        _handledFocus = home.focusRequest;
        _frame(circles, home);
      } else if (!_framedOnce && _locatedMembers(circles).isNotEmpty) {
        _framedOnce = true;
        _frame(circles, home);
      }
    });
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
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: AppMap(
                controller: _map,
                attribution: l10n.mapAttribution,
                style: context.services.settings.value.mapStyle,
                initialCenter: located.isEmpty ? null : located.first.location!.coordinate,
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
                  for (final CircleMember m in located)
                    AppMapMarker(
                      id: 'member-${m.uid}',
                      coordinate: m.location!.coordinate,
                      child: GestureDetector(
                        onTap: () => home.selectMember(m.uid),
                        child: MemberMarker(
                          seed: m.uid,
                          initials: m.initials,
                          photoUrl: m.photoUrl,
                          selected: m.uid == home.selectedMemberUid,
                          stale: MemberStatusRules.presenceOf(m, now) != MemberPresence.live,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Marks the map as ready after the first frame so camera moves are safe.
            Builder(builder: (_) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _mapReady = true);
              return const SizedBox.shrink();
            }),
            SafeArea(
              child: Padding(
                padding: Paddings.mapTopBar,
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        FloatingMapButton(
                          key: const ValueKey<String>('open-settings'),
                          icon: AppIcons.settings,
                          tooltip: l10n.settings,
                          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
                        ),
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

