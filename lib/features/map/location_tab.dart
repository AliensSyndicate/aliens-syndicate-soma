import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/group_member.dart';
import '../../data/models/member_location.dart';
import '../../data/models/place.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/pin_clustering.dart';
import '../../domain/presence/member_status.dart';
import '../../services/geocoding/geocoding_service.dart';
import '../../services/permissions/permission_service.dart';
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
import '../../shared/widgets/spring_motion.dart';
import '../groups/group_controller.dart';
import '../groups/group_switcher_sheet.dart';
import '../home/home_controller.dart';
import '../home/home_map_stage.dart';
import 'widgets/map_search_sheet.dart';
import '../../shared/widgets/auto_hide_overlay.dart';
import 'widgets/member_detail_panel.dart';
import 'widgets/temporary_pin_sheet.dart';
import 'widgets/sheet_lists.dart';

class LocationTab extends StatefulWidget {
  const LocationTab({super.key, this.sharedMap, this.focusSignal});

  final SharedMapHandle? sharedMap;
  final ValueListenable<MapFocusRequest?>? focusSignal;

  @override
  State<LocationTab> createState() => _LocationTabState();
}

class _LocationTabState extends State<LocationTab>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MapController? _localMap;
  MapCameraAnimator? _localCamera;
  ValueNotifier<int>? _localCameraTick;
  bool _localMapReady = false;
  int _handledFocusSignal = 0;

  MapController get _map =>
      widget.sharedMap?.controller ?? (_localMap ??= MapController());

  MapCameraAnimator get _camera =>
      widget.sharedMap?.camera ??
      (_localCamera ??= MapCameraAnimator(controller: _map, vsync: this));

  ValueNotifier<int> get _cameraTick =>
      widget.sharedMap?.cameraTick ??
      (_localCameraTick ??= ValueNotifier<int>(0));

  bool get _mapReady => widget.sharedMap?.isReady ?? _localMapReady;
  bool get _isMapActive => widget.sharedMap?.isActiveTab(HomeTab.home) ?? true;

  static const double _deselectZoomOut = 2;

  /// Pin provisório (pressão longa ou busca de endereço); some ao fechar o sheet.
  GeoCoordinate? _tempPin;
  final DraggableScrollableController _sheet = DraggableScrollableController();
  double _sheetExtent = MapTokens.sheetMinSize;
  double _closedExtent = MapTokens.sheetMinSize;
  bool _closedExtentReady = false;
  double _closedContentHeight = ClosedMembersStrip.height;
  double? _dragStartExtent;
  final GlobalKey _closedPreviewKey = GlobalKey();
  final GlobalKey _detailPanelKey = GlobalKey();
  String? _prevSelectedUid;
  GeoCoordinate? _lastFollowedCoordinate;
  double? _extentBeforeSelect;
  int _handledFocus = -1;
  int? _handledExpand;
  bool _framedOnce = false;
  bool _appForeground = true;
  GroupController? _groupsRef;
  HomeController? _homeRef;

  /// Marcado ao ativar o compartilhamento para centralizar no próprio pino assim que houver localização.
  bool _focusMePending = false;

  /// Garante que o enquadramento inicial feito em terceiros seja corrigido quando o próprio pino aparecer.
  bool _framedOnMe = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.focusSignal?.addListener(_onFocusSignal);
  }

  @override
  void didUpdateWidget(LocationTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusSignal != widget.focusSignal) {
      oldWidget.focusSignal?.removeListener(_onFocusSignal);
      widget.focusSignal?.addListener(_onFocusSignal);
    }
  }

  void _onFocusSignal() {
    final MapFocusRequest? req = widget.focusSignal?.value;
    if (req == null || req.id == _handledFocusSignal) return;
    _handledFocusSignal = req.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady || !_isMapActive) return;
      final GroupController groups = context.services.groups;
      final HomeController home = context.services.home;
      _focusForTabEntry(groups, home, animate: req.animate);
    });
  }

  void _focusForTabEntry(
    GroupController groups,
    HomeController home, {
    required bool animate,
  }) {
    final List<GroupMember> located = _locatedMembers(groups);
    if (located.isEmpty) return;
    final String? selected = home.selectedMemberUid;
    List<GroupMember> targets;
    if (selected != null) {
      targets = located.where((GroupMember m) => m.uid == selected).toList();
    } else {
      final String? uid = groups.uid;
      final List<GroupMember> mine = located
          .where((GroupMember m) => m.uid == uid)
          .toList();
      targets = mine.isNotEmpty ? mine : _biggestGroup(located, groups);
    }
    if (targets.isEmpty) return;
    _framedOnce = true;
    _fit(
      targets
          .map((GroupMember m) => _locationOf(m, groups)!.coordinate)
          .toList(),
      maxZoom: selected == null && targets.length > 1
          ? MapTokens.circleOverviewMaxZoom
          : MapTokens.memberFocusZoom,
      animate: animate,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool foreground = state == AppLifecycleState.resumed;
    if (foreground == _appForeground) return;
    _appForeground = foreground;
    _groupsRef?.setLiveWatchedMember(
      foreground && _isMapActive ? _homeRef?.selectedMemberUid : null,
    );
  }

  @override
  void dispose() {
    widget.focusSignal?.removeListener(_onFocusSignal);
    WidgetsBinding.instance.removeObserver(this);
    _groupsRef?.setLiveWatchedMember(null);
    _localCamera?.dispose();
    _localCameraTick?.dispose();
    _sheet.dispose();
    super.dispose();
  }

  List<GroupMember> _locatedMembers(GroupController groups) => groups
      .members
      .where((GroupMember m) => _locationOf(m, groups) != null)
      .toList();

  /// Retorna a localização publicada ou, para o próprio usuário pausado, a última salva localmente.
  MemberLocation? _locationOf(GroupMember m, GroupController groups) {
    if (m.location != null && m.sharingLocation) return m.location;
    final String? groupId = groups.activeGroup?.id;
    if (m.uid != groups.uid || groupId == null) return null;
    return groups.lastOwnLocationIn(groupId);
  }

  /// A altura da barra de navegação já vem em [MediaQuery.paddingOf]; soma apenas o espaçamento visual.
  double _sheetBottomInset() =>
      MediaQuery.paddingOf(context).bottom + Spacings.lg;

  double _sheetTopFromBottom() {
    final double inset = _sheetBottomInset();
    return inset + (MediaQuery.sizeOf(context).height - inset) * _sheetExtent;
  }

  bool get _sheetExpanded => _sheetExtent > _closedExtent + 0.01;

  void _onHandleDragStart(DragStartDetails details) {
    if (!_sheet.isAttached) return;
    _dragStartExtent = _sheet.size;
  }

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

  void _onHandleDragEnd(DragEndDetails details) {
    if (!_sheet.isAttached) return;
    final double current = _sheet.size;
    final double start = _dragStartExtent ?? current;
    _dragStartExtent = null;
    final double velocity = details.primaryVelocity ?? 0;
    final double delta = current - start;
    double target;
    if (velocity < -100 || (start <= _closedExtent + 0.01 && delta > 0.015)) {
      target = MapTokens.sheetMaxSize;
    } else if (velocity > 100 ||
        (start >= MapTokens.sheetMaxSize - 0.01 && delta < -0.015)) {
      target = _closedExtent;
    } else {
      target =
          (current - _closedExtent).abs() <=
              (current - MapTokens.sheetMaxSize).abs()
          ? _closedExtent
          : MapTokens.sheetMaxSize;
    }
    _sheet.animateTo(
      target,
      duration: MotionDurations.spring,
      curve: MotionCurves.springSoft,
    );
  }

  EdgeInsets _visibleInsets() => EdgeInsets.fromLTRB(
    MapTokens.fitPadding,
    MediaQuery.paddingOf(context).top +
        Spacings.lg +
        Heights.topBar +
        MapTokens.fitPadding,
    MapTokens.fitPadding,
    _sheetTopFromBottom() + MapTokens.fitPadding,
  );

  MemberLocation? _ownLocation(GroupController groups) {
    final String? uid = groups.uid;
    final GroupMember? me = uid == null ? null : groups.memberById(uid);
    return me == null ? null : _locationOf(me, groups);
  }

  bool _recenterOnMe(GroupController groups, {bool animate = true}) {
    final MemberLocation? location = _ownLocation(groups);
    if (!_mapReady || location == null) return false;
    _fit(
      <GeoCoordinate>[location.coordinate],
      maxZoom: MapTokens.memberFocusZoom,
      animate: animate,
    );
    return true;
  }

  List<GroupMember> _biggestGroup(
    List<GroupMember> located,
    GroupController groups,
  ) {
    final Set<String> group = PinClustering.focusGroup(
      <ClusterPin>[
        for (final GroupMember m in located)
          ClusterPin(
            id: m.uid,
            coordinate: _locationOf(m, groups)!.coordinate,
            isSelf: m.uid == groups.uid,
          ),
      ],
      linkMeters: MapTokens.groupLinkMeters,
    ).map((ClusterPin p) => p.id).toSet();
    return located.where((GroupMember m) => group.contains(m.uid)).toList();
  }

  bool _frame(
    GroupController groups,
    HomeController home, {
    required bool animate,
  }) {
    if (!_mapReady) return false;
    final String? selected = home.selectedMemberUid;
    final List<GroupMember> located = _locatedMembers(groups);
    List<GroupMember> targets;
    if (selected != null) {
      targets = located.where((GroupMember x) => x.uid == selected).toList();
    } else if (!_framedOnce) {
      // Abertura inicial centraliza no usuário logado, não no círculo inteiro.
      final String? uid = groups.uid;
      final List<GroupMember> mine = located
          .where((GroupMember m) => m.uid == uid)
          .toList();
      targets = mine.isNotEmpty ? mine : _biggestGroup(located, groups);
    } else {
      targets = _biggestGroup(located, groups);
    }
    if (targets.isEmpty) return false;
    _fit(
      targets
          .map((GroupMember m) => _locationOf(m, groups)!.coordinate)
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

  /// Fixa a câmera no pino selecionado a cada frame da animação para mantê-lo centralizado enquanto se move.
  void _centerSelectedPin(GeoCoordinate coordinate) {
    if (!_mapReady || !_isMapActive) return;
    _camera.stop();
    final double zoom = _map.camera.zoom;
    final MapCamera target = CameraFit.coordinates(
      coordinates: <GeoCoordinate>[coordinate].map(toLatLng).toList(),
      padding: _visibleInsets(),
      maxZoom: zoom,
    ).fit(_map.camera);
    _map.move(target.center, zoom);
  }

  void _zoomOutOnDeselect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady || !_isMapActive) return;
      final MapCamera camera = _map.camera;
      final double wanted = camera.zoom - _deselectZoomOut;
      _camera.moveTo(
        camera.center,
        wanted < MapTokens.minZoom ? MapTokens.minZoom : wanted,
        animate: !reduceMotion(context),
      );
    });
  }

  void _afterBuild(GroupController groups, HomeController home) {
    _groupsRef = groups;
    _homeRef = home;
    groups.setLiveWatchedMember(
      _appForeground && _isMapActive ? home.selectedMemberUid : null,
    );
    if (!_sheetExpanded && home.selectedMemberUid == null) _measureClosedRow();
    final String? nowSelected = home.selectedMemberUid;
    if (nowSelected != _prevSelectedUid) {
      _lastFollowedCoordinate = null;
      if (nowSelected != null) {
        _extentBeforeSelect ??= _sheet.isAttached ? _sheet.size : _closedExtent;
        _measureDetailPanel();
      } else if (_extentBeforeSelect != null) {
        final double restore = _extentBeforeSelect!;
        _extentBeforeSelect = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _sheet.isAttached) {
            _sheet.animateTo(
              restore,
              duration: MotionDurations.spring,
              curve: MotionCurves.springSoft,
            );
          }
        });
      }
      if (nowSelected == null && _prevSelectedUid != null) {
        _zoomOutOnDeselect();
      }
      _prevSelectedUid = nowSelected;
    }
    _handledExpand ??= home.expandSheetRequest;
    if (home.expandSheetRequest != _handledExpand) {
      _handledExpand = home.expandSheetRequest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _sheet.isAttached) {
          _sheet.animateTo(
            MapTokens.sheetMaxSize,
            duration: MotionDurations.spring,
            curve: MotionCurves.springSoft,
          );
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isMapActive || !_mapReady) return;
      if ((_focusMePending || !_framedOnMe) && home.selectedMemberUid == null) {
        if (_recenterOnMe(groups, animate: _framedOnce)) {
          _focusMePending = false;
          _framedOnMe = true;
          _framedOnce = true;
          _handledFocus = home.focusRequest;
          return;
        }
      }
      if (home.focusRequest != _handledFocus) {
        _handledFocus = home.focusRequest;
        if (_frame(groups, home, animate: _framedOnce)) _framedOnce = true;
        final GroupMember? sel = home.selectedMemberUid == null
            ? null
            : groups.memberById(home.selectedMemberUid!);
        _lastFollowedCoordinate = sel == null
            ? null
            : _locationOf(sel, groups)?.coordinate;
      } else if (home.selectedMemberUid != null && _mapReady) {
        // Com movimento reduzido não há animação por frame via [onSelectedPinTick], então centraliza aqui.
        final GroupMember? sel = groups.memberById(home.selectedMemberUid!);
        final GeoCoordinate? next = sel == null
            ? null
            : _locationOf(sel, groups)?.coordinate;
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
      } else if (!_framedOnce && _locatedMembers(groups).isNotEmpty) {
        _framedOnce = _frame(groups, home, animate: false);
      }
    });
  }

  MapPin _pinFor(
    GroupMember m,
    GroupController groups,
    HomeController home,
    DateTime now,
  ) {
    final MemberLocation location = _locationOf(m, groups)!;
    final bool selected = m.uid == home.selectedMemberUid;
    final bool dimmed = home.selectedMemberUid != null && !selected;
    final double? heading =
        m.sharingLocation &&
            location.speedMps >= 1.5 &&
            location.headingDegrees != null
        ? location.headingDegrees
        : null;
    final bool isSelf = m.uid == groups.uid;
    // Compartilhamento ativo com posição velha = falha técnica (pin vermelho com horário).
    final bool stale =
        m.sharingLocation &&
        MemberStatusRules.presenceOf(m, now) == MemberPresence.stale;
    final Widget marker = MemberMarker(
      seed: m.uid,
      initials: m.initials,
      photoUrl: m.photoUrl,
      isSelf: isSelf,
      sharing: m.sharingLocation,
      headingDegrees: heading,
      staleLabel: stale
          ? Formatters(
              Localizations.localeOf(context),
              context.l10n,
              context.services.settings.value.distanceUnit,
            ).time(location.timestamp)
          : null,
    );
    return MapPin(
      id: m.uid,
      coordinate: location.coordinate,
      isSelf: isSelf,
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

  Future<void> _onRecenterTapped(GroupController groups) async {
    final String? uid = groups.uid;
    final GroupMember? me = uid == null ? null : groups.memberById(uid);
    final MemberLocation? location = me == null
        ? null
        : _locationOf(me, groups);
    if (location != null) {
      _recenterOnMe(groups);
      return;
    }
    final bool granted = await ensureAppPermission(
      context,
      AppPermission.location,
    );
    if (!granted || !mounted) return;
    _focusMePending = true;
    _recenterOnMe(groups);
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
      await context.services.groups.setSharingEverywhere(enabled);
      if (mounted) {
        showAppSnack(context, enabled ? l10n.sharingOn : l10n.sharingOff);
      }
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    }
  }

  Future<void> _openSearch(
    GroupController groups,
    HomeController home,
    Formatters fmt,
  ) async {
    final MapSearchSelection? result = await showMapSearchSheet(
      context,
      groups: groups,
      home: home,
      fmt: fmt,
      geocoding: context.services.backends.geocoding,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case MapSearchMemberSelection(:final GroupMember member):
        home.selectMember(member.uid);
      case MapSearchAddressSelection(:final AddressMatch match):
        unawaited(_showTempPin(match.coordinate, address: match.label));
      case MapSearchPlaceSelection(:final Place place):
        home.selectMember(null);
        _fit(
          <GeoCoordinate>[place.center],
          maxZoom: MapTokens.memberFocusZoom,
          animate: true,
        );
    }
  }

  /// Cria o pin temporário, centraliza o mapa e abre o sheet com Salvar local
  /// e Rota. Fechar o sheet remove o pin (nada é persistido).
  Future<void> _showTempPin(
    GeoCoordinate coordinate, {
    String? address,
    String? name,
  }) async {
    final HomeController home = context.services.home;
    home.selectMember(null);
    setState(() => _tempPin = coordinate);
    _fit(
      <GeoCoordinate>[coordinate],
      maxZoom: MapTokens.memberFocusZoom,
      animate: true,
    );
    await showAppBottomSheet<void>(
      context,
      builder: (BuildContext ctx) => TemporaryPinSheet(
        coordinate: coordinate,
        geocoding: context.services.backends.geocoding,
        knownAddress: address,
        knownName: name,
        onRoute: () =>
            context.services.backends.actions.openDirections(coordinate),
        onSave: (String? resolvedAddress) {
          Navigator.of(ctx).pop();
          Navigator.of(context).pushNamed(
            AppRoutes.placeEditor,
            arguments: PlaceEditorArgs(
              initialCenter: coordinate,
              initialAddress: resolvedAddress,
              initialName: name,
            ),
          );
        },
      ),
    );
    if (mounted) setState(() => _tempPin = null);
  }

  Future<void> _pickMapStyle() async {
    final AppLocalizations l10n = context.l10n;
    final MapStyle? style = await showAppBottomSheet<MapStyle>(
      context,
      title: l10n.mapType,
      builder: (BuildContext ctx) => OptionSelector<MapStyle>(
        options: MapStyle.values,
        selected: context.services.settings.value.mapStyle,
        labelOf: (MapStyle s) => switch (s) {
          MapStyle.standard => l10n.mapTypeStandard,
          MapStyle.satellite => l10n.mapTypeSatellite,
          MapStyle.automatic => l10n.mapTypeAutomatic,
        },
        onChanged: (MapStyle s) => Navigator.of(ctx).pop(s),
      ),
    );
    if (style != null && mounted) {
      await context.services.settings.update(
        (AppSettings s) => s.copyWith(mapStyle: style),
      );
    }
  }

  /// [_closedContentHeight] começa estimado e é ajustado após o layout em [_measureClosedRow].
  double _closedSheetExtentFor(BuildContext context) {
    final double available =
        MediaQuery.sizeOf(context).height - _sheetBottomInset();
    return ((Heights.sheetDragHandle + _closedContentHeight) / available).clamp(
      0.0,
      MapTokens.sheetMaxSize,
    );
  }

  void _measureClosedRow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isMapActive) return;
      final double? height =
          (_closedPreviewKey.currentContext?.findRenderObject() as RenderBox?)
              ?.size
              .height;
      if (height == null || (height - _closedContentHeight).abs() < 0.5) return;
      final bool wasAtClosed = !_sheetExpanded;
      setState(() {
        _closedContentHeight = height;
        _closedExtent = _closedSheetExtentFor(context);
        if (wasAtClosed) _sheetExtent = _closedExtent;
      });
      if (wasAtClosed && _sheet.isAttached) _sheet.jumpTo(_closedExtent);
    });
  }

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
        duration: MotionDurations.spring,
        curve: MotionCurves.springSoft,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _handledExpand ??= context.services.home.expandSheetRequest;
    _closedExtent = _closedSheetExtentFor(context);
    _closedExtentReady = true;
    // Sincroniza antes de o sheet reportar o tamanho para o primeiro build não tratá-lo como expandido.
    if (!_sheet.isAttached) _sheetExtent = _closedExtent;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final GroupController groups = context.services.groups;
    final HomeController home = context.services.home;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        groups,
        home,
        context.services.settings,
        context.services.tracker,
      ]),
      builder: (BuildContext context, _) {
        _afterBuild(groups, home);
        final Formatters fmt = Formatters(
          Localizations.localeOf(context),
          l10n,
          context.services.settings.value.distanceUnit,
        );
        final DateTime now = DateTime.now();
        final List<GroupMember> located = _locatedMembers(groups);
        final GroupMember? selected = home.selectedMemberUid == null
            ? null
            : groups.memberById(home.selectedMemberUid!);
        final bool sharing = groups.sharingAnywhere;
        final double sheetTop = _sheetTopFromBottom();
        // Pinos fora da tela ficam nas bordas ignorando barras e botões, que desenham por cima deles.
        const double edgePinMargin = (Sizes.edgeMarker - Sizes.edgeBody) / 2;
        const EdgeInsets edgeInsets = EdgeInsets.all(edgePinMargin);
        final List<MapPin> pins = <MapPin>[
          for (final GroupMember m in located) _pinFor(m, groups, home, now),
        ];
        final MemberLocation? ownLocation = _ownLocation(groups);
        final MapLayerSpec mapSpec = MapLayerSpec(
          initialCenter:
              ownLocation?.coordinate ??
              (located.isEmpty
                  ? null
                  : _locationOf(located.first, groups)!.coordinate),
          onTap: (_) => home.selectMember(null),
          onLongPress: (GeoCoordinate c) => unawaited(_showTempPin(c)),
          // Atribuição obrigatória fica logo acima do sheet recolhido.
          attributionBottom: sheetTop + Spacings.lg + Sizes.floatingButton + 4,
          circles: <AppMapCircle>[
            for (final Place p in groups.places)
              AppMapCircle(center: p.center, radiusMeters: p.radiusMeters),
          ],
          markers: <AppMapMarker>[
            if (_tempPin != null)
              AppMapMarker(
                id: 'temp-pin',
                coordinate: _tempPin!,
                width: Sizes.placeMarker,
                height: Sizes.placeMarker,
                anchorBottom: false,
                child: const TemporaryPinMarker(),
              ),
            for (final Place p in groups.places)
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
          pins: pins,
          clusterBuilder: (BuildContext context, List<MapPin> members) {
            final Widget cluster = ClusterMarker(
              count: members.length,
              // O grupo só fica vermelho quando todos os membros estão pausados.
              sharing: members.any((MapPin pin) => pin.sharing),
              avatars: <ClusterAvatar>[
                for (final MapPin pin in members)
                  if (groups.memberById(pin.id) case final GroupMember m)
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
          onSelectedPinTick: _centerSelectedPin,
          onClusterTap: (List<MapPin> members) => _fit(
            members.map((MapPin p) => p.coordinate).toList(),
            maxZoom: MapTokens.maxZoom,
            animate: true,
          ),
        );
        widget.sharedMap?.updateLayer(HomeTab.home, mapSpec);
        return Stack(
          children: <Widget>[
            if (widget.sharedMap == null)
              Positioned.fill(
                child: AppMap(
                  controller: _map,
                  style: context.services.settings.value.mapStyle,
                  initialCenter: mapSpec.initialCenter,
                  onTap: mapSpec.onTap,
                  circles: mapSpec.circles,
                  markers: mapSpec.markers,
                  pins: mapSpec.pins,
                  clusterBuilder: mapSpec.clusterBuilder,
                  edgeInsets: mapSpec.edgeInsets,
                  cameraTick: _cameraTick,
                  onSelectedPinTick: mapSpec.onSelectedPinTick,
                  onClusterTap: mapSpec.onClusterTap,
                ),
              ),
            Positioned.fill(
              child: EdgePinOverlay(
                controller: _map,
                camera: _cameraTick,
                ready: () => _mapReady,
                pins: pins,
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
            if (widget.sharedMap == null)
              Builder(
                builder: (_) {
                  if (!_localMapReady) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      setState(() => _localMapReady = true);
                      _cameraTick.value++;
                    });
                  }
                  return const SizedBox.shrink();
                },
              ),
            AutoHideOverlay(
              visibility: widget.sharedMap?.overlays,
              child: SafeArea(
                child: Padding(
                  padding: Paddings.mapEdge,
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const _BrandLogo(),
                          const Spacer(),
                          FloatingMapButton(
                            key: const ValueKey<String>('home-search'),
                            icon: AppIcons.search,
                            tooltip: l10n.tabSearch,
                            onPressed: () => _openSearch(groups, home, fmt),
                          ),
                          const SizedBox(width: Sizes.navGap),
                          FloatingMapButton(
                            key: const ValueKey<String>('home-notifications'),
                            icon: AppIcons.notifications,
                            tooltip: l10n.notificationsTitle,
                            showBadge: home.hasUnreadNotifications,
                            onPressed: () {
                              home.setHasUnreadNotifications(false);
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.notifications);
                            },
                          ),
                          const SizedBox(width: Sizes.navGap),
                          FloatingMapButton(
                            key: const ValueKey<String>('sharing-toggle'),
                            icon: AppIcons.mapLocation,
                            tooltip: sharing
                                ? l10n.sharingPauseTooltip
                                : l10n.sharingResumeTooltip,
                            background: sharing
                                ? BackgroundColors.brand
                                : AppColors.danger,
                            foreground: sharing
                                ? TextColors.onBrand
                                : TextColors.inverse,
                            onPressed: () => _toggleSharing(!sharing),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: Spacings.lg,
              right: Spacings.lg,
              bottom: sheetTop + Spacings.lg,
              child: AutoHideOverlay(
                visibility: widget.sharedMap?.overlays,
                child: AnimatedOpacity(
                  opacity: _sheetExpanded ? 0 : 1,
                  duration: MotionDurations.fast,
                  child: IgnorePointer(
                    ignoring: _sheetExpanded,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _GroupSwitcherPill(
                              name: groups.activeGroup?.name ?? '',
                              onTap: () => showGroupSwitcher(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacings.md),
                        FloatingMapButton(
                          key: const ValueKey<String>('map-style'),
                          icon: AppIcons.layers,
                          tooltip: l10n.mapType,
                          onPressed: _pickMapStyle,
                        ),
                        const SizedBox(width: Sizes.navGap),
                        FloatingMapButton(
                          key: const ValueKey<String>('recenter'),
                          icon: AppIcons.recenter,
                          tooltip: l10n.recenter,
                          onPressed: () => _onRecenterTapped(groups),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AutoHideOverlay(
              visibility: widget.sharedMap?.overlays,
              child: NotificationListener<DraggableScrollableNotification>(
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
                    initialChildSize: _closedExtentReady
                        ? _closedExtent
                        : MapTokens.sheetMinSize,
                    minChildSize: _closedExtentReady
                        ? _closedExtent
                        : MapTokens.sheetMinSize,
                    maxChildSize: MapTokens.sheetMaxSize,
                    snap: true,
                    snapSizes: <double>[
                      _closedExtentReady
                          ? _closedExtent
                          : MapTokens.sheetMinSize,
                      MapTokens.sheetMaxSize,
                    ],
                    builder: (BuildContext context, ScrollController scroll) =>
                        GlassSurface(
                          borderRadius: Radii.sheet,
                          color: Glass.sheetTint,
                          // Alça e abas ficam fora do ListView para arrastar o sheet sempre funcionar e manter abas fixas.
                          child: Column(
                            children: <Widget>[
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onVerticalDragStart: _onHandleDragStart,
                                onVerticalDragUpdate: _onHandleDragUpdate,
                                onVerticalDragEnd: _onHandleDragEnd,
                                child: const SheetHandle(),
                              ),
                              if (selected == null &&
                                  _sheetExpanded) ...<Widget>[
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
                                    onChanged: (int i) =>
                                        home.selectSheetTab(SheetTab.values[i]),
                                  ),
                                ),
                                const SizedBox(height: Spacings.sm),
                              ],
                              Expanded(
                                child: ListView(
                                  key: const ValueKey<String>('map-sheet'),
                                  controller: scroll,
                                  padding: Paddings.none,
                                  children: <Widget>[
                                    if (selected != null)
                                      KeyedSubtree(
                                        key: _detailPanelKey,
                                        child: MemberDetailPanel(
                                          member: selected,
                                          isMe: selected.uid == groups.uid,
                                          fmt: fmt,
                                          onClose: () =>
                                              home.selectMember(null),
                                        ),
                                      )
                                    else if (!_sheetExpanded)
                                      KeyedSubtree(
                                        key: _closedPreviewKey,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onVerticalDragStart:
                                              _onHandleDragStart,
                                          onVerticalDragUpdate:
                                              _onHandleDragUpdate,
                                          onVerticalDragEnd: _onHandleDragEnd,
                                          child: ClosedMembersStrip(
                                            groups: groups,
                                            onSelect: (GroupMember m) =>
                                                home.selectMember(m.uid),
                                          ),
                                        ),
                                      )
                                    else
                                      ...switch (home.sheetTab) {
                                        SheetTab.people => peopleRows(
                                          context,
                                          groups: groups,
                                          fmt: fmt,
                                          onSelect: (GroupMember m) =>
                                              home.selectMember(m.uid),
                                        ),
                                        SheetTab.places => placeRows(
                                          context,
                                          groups: groups,
                                          onSelect: (Place p) =>
                                              openPlace(context, p),
                                        ),
                                      },
                                  ],
                                ),
                              ),
                            ],
                          ),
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

class _BrandLogo extends StatelessWidget {
  const _BrandLogo();

  static const String asset = 'assets/images/brand_inverse.svg';

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    key: const ValueKey<String>('home-brand'),
    height: Sizes.floatingButton * 0.7,
    semanticsLabel: 'Bruci',
  );
}

class _GroupSwitcherPill extends StatelessWidget {
  const _GroupSwitcherPill({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SpringPress(
    pressedScale: 0.94,
    child: GlassSurface(
      key: const ValueKey<String>('group-switcher'),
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
    ),
  );
}
