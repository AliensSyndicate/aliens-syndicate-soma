import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/map_camera_animator.dart';
import '../../shared/widgets/map_markers.dart';
import '../../shared/widgets/map_pin_layer.dart';
import '../feed/feed_screen.dart';
import '../map/location_tab.dart';
import 'home_controller.dart';

/// Request emitted by [HomeFeedMapStage] when a map tab becomes active and
/// should frame its target pin on the shared map.
class MapFocusRequest {
  const MapFocusRequest({required this.id, required this.animate});

  final int id;
  final bool animate;
}

/// Declarative map overlays supplied by a tab (Home or Feed) to the single
/// persistent [AppMap] in [HomeFeedMapStage].
class MapLayerSpec {
  const MapLayerSpec({
    this.markers = const <AppMapMarker>[],
    this.circles = const <AppMapCircle>[],
    this.pins = const <MapPin>[],
    this.clusterBuilder,
    this.onClusterTap,
    this.onTap,
    this.edgeInsets,
    this.onSelectedPinTick,
    this.initialCenter,
    this.initialZoom = MapTokens.defaultZoom,
  });

  final List<AppMapMarker> markers;
  final List<AppMapCircle> circles;
  final List<MapPin> pins;
  final ClusterWidgetBuilder? clusterBuilder;
  final void Function(List<MapPin> members)? onClusterTap;
  final ValueChanged<GeoCoordinate>? onTap;
  final EdgeInsets? edgeInsets;
  final ValueChanged<GeoCoordinate>? onSelectedPinTick;
  final GeoCoordinate? initialCenter;
  final double initialZoom;
}

/// Bridge handed by [HomeFeedMapStage] to [LocationTab] and [FeedScreen] so
/// both tabs drive one persistent [AppMap] and [MapCameraAnimator] instead of
/// mounting separate maps.
class SharedMapHandle {
  SharedMapHandle({
    required this.controller,
    required this.camera,
    required this.cameraTick,
    required bool Function() isReady,
    required HomeTab Function() activeTab,
    required void Function(HomeTab tab, MapLayerSpec spec) onLayerUpdated,
  }) : _isReady = isReady,
       _activeTab = activeTab,
       _onLayerUpdated = onLayerUpdated;

  final MapController controller;
  final MapCameraAnimator camera;
  final ValueNotifier<int> cameraTick;
  final bool Function() _isReady;
  final HomeTab Function() _activeTab;
  final void Function(HomeTab tab, MapLayerSpec spec) _onLayerUpdated;

  bool get isReady => _isReady();
  HomeTab get activeTab => _activeTab();
  bool isActiveTab(HomeTab tab) => _activeTab() == tab;

  void updateLayer(HomeTab tab, MapLayerSpec spec) =>
      _onLayerUpdated(tab, spec);
}

/// Shared map stage for [HomeTab.home] and [HomeTab.feed].
///
/// Renders a single persistent [AppMap] underneath both tabs. Switching
/// between Home and Feed glides the shared map camera to the destination tab's
/// active pin while cross-fading the screen overlays.
class HomeFeedMapStage extends StatefulWidget {
  const HomeFeedMapStage({super.key});

  @override
  State<HomeFeedMapStage> createState() => _HomeFeedMapStageState();
}

class _HomeFeedMapStageState extends State<HomeFeedMapStage>
    with TickerProviderStateMixin {
  final MapController _map = MapController();
  late final MapCameraAnimator _camera = MapCameraAnimator(
    controller: _map,
    vsync: this,
  );
  final ValueNotifier<int> _cameraTick = ValueNotifier<int>(0);
  final ValueNotifier<int> _layerVersion = ValueNotifier<int>(0);
  final ValueNotifier<MapFocusRequest?> _homeFocusSignal =
      ValueNotifier<MapFocusRequest?>(null);
  final ValueNotifier<MapFocusRequest?> _feedFocusSignal =
      ValueNotifier<MapFocusRequest?>(null);

  /// 0.0 = Home fully visible, 1.0 = Feed fully visible.
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: MotionDurations.slow,
  );

  /// Home fades out over 0.0..0.55 when leaving and fades in over 0.55..0.0
  /// when returning.
  late final Animation<double> _homeOpacity = Tween<double>(begin: 1, end: 0)
      .animate(
        CurvedAnimation(
          parent: _transition,
          curve: const Interval(0.0, 0.55, curve: MotionCurves.exit),
          reverseCurve: const Interval(0.0, 0.55, curve: MotionCurves.enter),
        ),
      );

  /// Feed fades in over 0.45..1.0 when entering and fades out over 1.0..0.45
  /// when leaving.
  late final Animation<double> _feedOpacity = Tween<double>(begin: 0, end: 1)
      .animate(
        CurvedAnimation(
          parent: _transition,
          curve: const Interval(0.45, 1.0, curve: MotionCurves.enter),
          reverseCurve: const Interval(0.45, 1.0, curve: MotionCurves.exit),
        ),
      );

  late final SharedMapHandle _sharedMap = SharedMapHandle(
    controller: _map,
    camera: _camera,
    cameraTick: _cameraTick,
    isReady: () => _mapReady,
    activeTab: () => _activeMapTab,
    onLayerUpdated: _onLayerUpdated,
  );

  HomeController? _home;
  HomeTab _lastObservedTab = HomeTab.home;
  HomeTab _activeMapTab = HomeTab.home;
  MapLayerSpec _homeLayer = const MapLayerSpec();
  MapLayerSpec _feedLayer = const MapLayerSpec();
  bool _mapReady = false;
  bool _layerRefreshScheduled = false;
  int _focusSeq = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final HomeController home = context.services.home;
    if (_home != home) {
      _home?.removeListener(_onHomeChanged);
      _home = home;
      _lastObservedTab = home.tab;
      _activeMapTab = home.tab == HomeTab.feed ? HomeTab.feed : HomeTab.home;
      _transition.value = _activeMapTab == HomeTab.feed ? 1 : 0;
      home.addListener(_onHomeChanged);
    }
  }

  @override
  void dispose() {
    _home?.removeListener(_onHomeChanged);
    _transition.dispose();
    _camera.dispose();
    _cameraTick.dispose();
    _layerVersion.dispose();
    _homeFocusSignal.dispose();
    _feedFocusSignal.dispose();
    super.dispose();
  }

  void _onHomeChanged() {
    final HomeController? home = _home;
    if (home == null) return;
    final HomeTab next = home.tab;
    if (next == _lastObservedTab) return;
    final HomeTab prev = _lastObservedTab;
    _lastObservedTab = next;

    if (next != HomeTab.home && next != HomeTab.feed) return;
    if (next == _activeMapTab) return;

    final bool directMapSwap =
        (prev == HomeTab.home && next == HomeTab.feed) ||
        (prev == HomeTab.feed && next == HomeTab.home);
    final bool animate = directMapSwap && mounted && !reduceMotion(context);

    _activeMapTab = next;
    _layerVersion.value++;

    if (next == HomeTab.feed) {
      if (animate) {
        _transition.forward();
      } else {
        _transition.value = 1;
      }
      _feedFocusSignal.value = MapFocusRequest(
        id: ++_focusSeq,
        animate: animate,
      );
    } else {
      if (animate) {
        _transition.reverse();
      } else {
        _transition.value = 0;
      }
      _homeFocusSignal.value = MapFocusRequest(
        id: ++_focusSeq,
        animate: animate,
      );
    }
    if (mounted) setState(() {});
  }

  void _onLayerUpdated(HomeTab tab, MapLayerSpec spec) {
    if (tab == HomeTab.home) {
      _homeLayer = spec;
    } else if (tab == HomeTab.feed) {
      _feedLayer = spec;
    } else {
      return;
    }
    if (tab != _activeMapTab) return;
    _scheduleLayerRefresh();
  }

  void _scheduleLayerRefresh() {
    if (_layerRefreshScheduled) return;
    _layerRefreshScheduled = true;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _layerRefreshScheduled = false;
        if (mounted) _layerVersion.value++;
      });
    } else {
      _layerRefreshScheduled = false;
      if (mounted) _layerVersion.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              _layerVersion,
              context.services.settings,
            ]),
            builder: (BuildContext context, _) {
              final MapLayerSpec layer = _activeMapTab == HomeTab.feed
                  ? _feedLayer
                  : _homeLayer;
              return AppMap(
                controller: _map,
                style: context.services.settings.value.mapStyle,
                initialCenter: layer.initialCenter,
                initialZoom: layer.initialZoom,
                onTap: layer.onTap,
                circles: layer.circles,
                markers: layer.markers,
                pins: layer.pins,
                clusterBuilder: layer.clusterBuilder,
                onClusterTap: layer.onClusterTap,
                edgeInsets: layer.edgeInsets,
                cameraTick: _cameraTick,
                onSelectedPinTick: layer.onSelectedPinTick,
              );
            },
          ),
        ),
        // Marks the shared map ready after its first frame so camera glides
        // and edge-pin projections are safe.
        Builder(
          builder: (_) {
            if (!_mapReady) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _mapReady = true;
                _cameraTick.value++;
              });
            }
            return const SizedBox.shrink();
          },
        ),
        _FadingTabOverlay(
          opacity: _homeOpacity,
          interactive: _activeMapTab == HomeTab.home,
          child: LocationTab(
            sharedMap: _sharedMap,
            focusSignal: _homeFocusSignal,
          ),
        ),
        _FadingTabOverlay(
          opacity: _feedOpacity,
          interactive: _activeMapTab == HomeTab.feed,
          child: FeedScreen(
            sharedMap: _sharedMap,
            focusSignal: _feedFocusSignal,
          ),
        ),
      ],
    );
  }
}

class _FadingTabOverlay extends StatelessWidget {
  const _FadingTabOverlay({
    required this.opacity,
    required this.interactive,
    required this.child,
  });

  final Animation<double> opacity;
  final bool interactive;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: opacity,
    child: child,
    builder: (BuildContext context, Widget? child) {
      final double value = opacity.value;
      return Offstage(
        offstage: value <= 0.001,
        child: IgnorePointer(
          ignoring: !interactive,
          child: ExcludeSemantics(
            excluding: !interactive,
            child: Opacity(opacity: value, child: child),
          ),
        ),
      );
    },
  );
}
