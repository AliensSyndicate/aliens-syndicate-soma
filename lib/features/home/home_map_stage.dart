import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/overlay_visibility.dart';
import '../../shared/widgets/app_map.dart';
import '../../shared/widgets/map_camera_animator.dart';
import '../../shared/widgets/map_pin_layer.dart';
import '../map/location_tab.dart';
import 'home_controller.dart';

class MapFocusRequest {
  const MapFocusRequest({required this.id, required this.animate});

  final int id;
  final bool animate;
}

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
    this.onLongPress,
    this.attributionBottom = 2,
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
  final ValueChanged<GeoCoordinate>? onLongPress;
  final double attributionBottom;
}

class SharedMapHandle {
  SharedMapHandle({
    required this.controller,
    required this.camera,
    required this.cameraTick,
    required this.overlays,
    required bool Function() isReady,
    required HomeTab Function() activeTab,
    required void Function(HomeTab tab, MapLayerSpec spec) onLayerUpdated,
  }) : _isReady = isReady,
       _activeTab = activeTab,
       _onLayerUpdated = onLayerUpdated;

  final MapController controller;
  final MapCameraAnimator camera;
  final ValueNotifier<int> cameraTick;

  /// Visibilidade dos overlays (somem durante gestos manuais no mapa).
  final OverlayVisibility overlays;
  final bool Function() _isReady;
  final HomeTab Function() _activeTab;
  final void Function(HomeTab tab, MapLayerSpec spec) _onLayerUpdated;

  bool get isReady => _isReady();
  HomeTab get activeTab => _activeTab();
  bool isActiveTab(HomeTab tab) => _activeTab() == tab;

  void updateLayer(HomeTab tab, MapLayerSpec spec) =>
      _onLayerUpdated(tab, spec);
}

/// Palco do mapa da Home: um único mapa compartilhado com a camada de
/// localização por cima. (O Feed foi removido; ver docs/PLANO_IMPLEMENTACAO.md.)
class HomeMapStage extends StatefulWidget {
  const HomeMapStage({super.key, required this.overlays});

  /// Visibilidade dos overlays; compartilhada com o menu principal.
  final OverlayVisibility overlays;

  @override
  State<HomeMapStage> createState() => _HomeMapStageState();
}

class _HomeMapStageState extends State<HomeMapStage>
    with TickerProviderStateMixin {
  final MapController _map = MapController();
  late final MapCameraAnimator _camera = MapCameraAnimator(
    controller: _map,
    vsync: this,
  );
  final ValueNotifier<int> _cameraTick = ValueNotifier<int>(0);
  OverlayVisibility get _overlays => widget.overlays;
  final ValueNotifier<int> _layerVersion = ValueNotifier<int>(0);
  final ValueNotifier<MapFocusRequest?> _homeFocusSignal =
      ValueNotifier<MapFocusRequest?>(null);

  late final SharedMapHandle _sharedMap = SharedMapHandle(
    controller: _map,
    camera: _camera,
    cameraTick: _cameraTick,
    overlays: _overlays,
    isReady: () => _mapReady,
    activeTab: () => HomeTab.home,
    onLayerUpdated: _onLayerUpdated,
  );

  MapLayerSpec _homeLayer = const MapLayerSpec();
  bool _mapReady = false;
  bool _layerRefreshScheduled = false;

  @override
  void dispose() {
    _camera.dispose();
    _cameraTick.dispose();
    _layerVersion.dispose();
    _homeFocusSignal.dispose();
    super.dispose();
  }

  void _onLayerUpdated(HomeTab tab, MapLayerSpec spec) {
    if (tab != HomeTab.home) return;
    _homeLayer = spec;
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
              final MapLayerSpec layer = _homeLayer;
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
                onLongPress: layer.onLongPress,
                attributionBottom: layer.attributionBottom,
                onManualGesture: _overlays.gesture,
              );
            },
          ),
        ),
        // Marca o mapa como pronto após o primeiro frame para liberar animações de câmera.
        Builder(
          builder: (_) {
            if (!_mapReady) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                setState(() => _mapReady = true);
                _cameraTick.value++;
              });
            }
            return const SizedBox.shrink();
          },
        ),
        LocationTab(sharedMap: _sharedMap, focusSignal: _homeFocusSignal),
      ],
    );
  }
}
