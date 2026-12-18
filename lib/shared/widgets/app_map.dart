import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../data/models/app_settings.dart';
import '../../domain/map/map_layer_resolver.dart';
import 'map_pin_layer.dart';

class AppMapMarker {
  const AppMapMarker({
    required this.id,
    required this.coordinate,
    required this.child,
    this.width = Sizes.markerBox,
    this.height = Sizes.markerBox,
    this.anchorBottom = true,
  });

  final String id;
  final GeoCoordinate coordinate;
  final Widget child;
  final double width;
  final double height;

  final bool anchorBottom;
}

class AppMapCircle {
  const AppMapCircle({
    required this.center,
    required this.radiusMeters,
    this.color = AppColors.mapPlaceFill,
  });

  final GeoCoordinate center;
  final double radiusMeters;
  final Color color;
}

LatLng toLatLng(GeoCoordinate c) => LatLng(c.latitude, c.longitude);

GeoCoordinate fromLatLng(LatLng l) => GeoCoordinate(l.latitude, l.longitude);

class AppMap extends StatefulWidget {
  const AppMap({
    super.key,
    required this.controller,
    this.markers = const <AppMapMarker>[],
    this.circles = const <AppMapCircle>[],
    this.route = const <GeoCoordinate>[],
    this.style = MapStyle.standard,
    this.initialCenter,
    this.initialZoom = MapTokens.defaultZoom,
    this.onTap,
    this.onPositionChanged,
    this.interactive = true,
    this.pins = const <MapPin>[],
    this.clusterBuilder,
    this.onClusterTap,
    this.edgeInsets,
    this.cameraTick,
    this.onSelectedPinTick,
    this.onManualGesture,
    this.onLongPress,
    this.attributionBottom = 2,
    this.showAttribution = true,
    this.layerResolver = const MapLayerResolver(),
  });

  final MapController controller;
  final List<AppMapMarker> markers;
  final List<AppMapCircle> circles;
  final List<GeoCoordinate> route;
  final MapStyle style;
  final GeoCoordinate? initialCenter;
  final double initialZoom;
  final ValueChanged<GeoCoordinate>? onTap;
  final ValueChanged<GeoCoordinate>? onPositionChanged;
  final bool interactive;

  final List<MapPin> pins;
  final ClusterWidgetBuilder? clusterBuilder;
  final void Function(List<MapPin> members)? onClusterTap;

  /// Área do mapa coberta por UI; pins fora da região visível esmaecem dando lugar ao `EdgePinOverlay`.
  final EdgeInsets? edgeInsets;

  /// Incrementado a cada mudança de câmera para sincronizar overlays externos.
  final ValueNotifier<int>? cameraTick;

  final ValueChanged<GeoCoordinate>? onSelectedPinTick;

  /// Chamado a cada evento de interação manual (arrastar, zoom, gestos de
  /// dois dedos, inércia). Movimentos programáticos não disparam.
  final VoidCallback? onManualGesture;

  /// Distância da atribuição obrigatória até a borda inferior (acima do sheet).
  final double attributionBottom;

  /// Falso oculta o texto de atribuição (a Home não o exibe).
  final bool showAttribution;

  /// Pressão longa em um ponto qualquer do mapa.
  final ValueChanged<GeoCoordinate>? onLongPress;

  /// Limiares de troca Rua/Satélite do modo automático.
  final MapLayerResolver layerResolver;

  @override
  State<AppMap> createState() => _AppMapState();
}

/// Eventos que representam o dedo do usuário no mapa (inclui a inércia).
const Set<MapEventSource> _manualSources = <MapEventSource>{
  MapEventSource.dragStart,
  MapEventSource.onDrag,
  MapEventSource.dragEnd,
  MapEventSource.multiFingerGestureStart,
  MapEventSource.onMultiFinger,
  MapEventSource.multiFingerEnd,
  MapEventSource.flingAnimationController,
  MapEventSource.doubleTap,
  MapEventSource.doubleTapHold,
  MapEventSource.doubleTapZoomAnimationController,
  MapEventSource.scrollWheel,
  MapEventSource.cursorKeyboardRotation,
  MapEventSource.keyboard,
};

class _AppMapState extends State<AppMap> with SingleTickerProviderStateMixin {
  /// Transição suave Rua → Satélite (0 = rua, 1 = satélite).
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  ResolvedMapLayer _layer = ResolvedMapLayer.street;

  @override
  void initState() {
    super.initState();
    _layer = widget.layerResolver.resolve(
      widget.style,
      widget.initialCenter == null ? MapTokens.worldZoom : widget.initialZoom,
      ResolvedMapLayer.street,
    );
    _fade.value = _layer == ResolvedMapLayer.satellite ? 1 : 0;
    _fade.addStatusListener((AnimationStatus st) {
      // Quando a rua volta por completo, descarta a camada de satélite.
      if (st == AnimationStatus.dismissed && mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(AppMap old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style) _applyZoom(null);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _applyZoom(double? zoom) {
    final double z =
        zoom ??
        (widget.initialCenter == null
            ? MapTokens.worldZoom
            : widget.initialZoom);
    final ResolvedMapLayer next = widget.layerResolver.resolve(
      widget.style,
      z,
      _layer,
    );
    if (next == _layer && zoom != null) return;
    _layer = next;
    if (_layer == ResolvedMapLayer.satellite) {
      if (mounted) setState(() {});
      _fade.forward();
    } else {
      _fade.reverse();
    }
  }

  void _onMapEvent(MapEvent event) {
    if (_manualSources.contains(event.source)) widget.onManualGesture?.call();
    if (widget.style == MapStyle.automatic) _applyZoom(event.camera.zoom);
  }

  /// Callbacks de câmera podem ocorrer durante o build; adia o tick para evitar rebuild síncrono.
  void _bump() {
    final ValueNotifier<int>? tick = widget.cameraTick;
    if (tick == null) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => tick.value++);
    } else {
      tick.value++;
    }
  }

  bool get _showSatellite =>
      widget.style == MapStyle.satellite ||
      (widget.style == MapStyle.automatic &&
          (_layer == ResolvedMapLayer.satellite || _fade.value > 0));

  bool get _showStreet =>
      widget.style != MapStyle.satellite &&
      !(widget.style == MapStyle.automatic &&
          _layer == ResolvedMapLayer.satellite &&
          _fade.value >= 1);

  TileLayer _tiles(String url) => TileLayer(
    urlTemplate: url,
    userAgentPackageName: MapTokens.userAgentPackage,
    tileDimension: MapTokens.tileDimension,
    zoomOffset: MapTokens.tileZoomOffset,
    keepBuffer: MapTokens.tileKeepBuffer,
    panBuffer: MapTokens.tilePanBuffer,
    evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
  );

  @override
  Widget build(BuildContext context) {
    final AppMap w = widget;
    return ColoredBox(
      color: BackgroundColors.mapFallback,
      child: FlutterMap(
        mapController: w.controller,
        options: MapOptions(
          initialCenter: w.initialCenter == null
              ? const LatLng(20, 0)
              : toLatLng(w.initialCenter!),
          initialZoom: w.initialCenter == null
              ? MapTokens.worldZoom
              : w.initialZoom,
          minZoom: MapTokens.minZoom,
          maxZoom: MapTokens.maxZoom,
          backgroundColor: BackgroundColors.mapFallback,
          interactionOptions: InteractionOptions(
            flags: w.interactive
                ? InteractiveFlag.all & ~InteractiveFlag.rotate
                : InteractiveFlag.none,
          ),
          onTap: w.onTap == null
              ? null
              : (TapPosition _, LatLng p) => w.onTap!(fromLatLng(p)),
          onLongPress: w.onLongPress == null
              ? null
              : (TapPosition _, LatLng p) => w.onLongPress!(fromLatLng(p)),
          onMapEvent: _onMapEvent,
          onPositionChanged: w.onPositionChanged == null && w.cameraTick == null
              ? null
              : (MapCamera camera, bool hasGesture) {
                  w.onPositionChanged?.call(fromLatLng(camera.center));
                  _bump();
                },
        ),
        children: <Widget>[
          if (_showStreet)
            ColorFiltered(
              colorFilter: MapTokens.tileTone,
              child: _tiles(MapTokens.tileUrlStandard),
            ),
          if (_showSatellite)
            FadeTransition(
              opacity: _fade,
              child: _tiles(MapTokens.tileUrlSatellite),
            ),
          if (w.circles.isNotEmpty)
            CircleLayer(
              circles: <CircleMarker>[
                for (final AppMapCircle c in w.circles)
                  CircleMarker(
                    point: toLatLng(c.center),
                    radius: c.radiusMeters,
                    useRadiusInMeter: true,
                    color: c.color.withValues(alpha: Opacities.placeFill),
                    borderColor: c.color,
                    borderStrokeWidth: BorderWidths.regular,
                  ),
              ],
            ),
          if (w.route.length > 1)
            PolylineLayer(
              polylines: <Polyline>[
                Polyline(
                  points: w.route.map(toLatLng).toList(),
                  strokeWidth: Sizes.routeStroke,
                  color: AppColors.mapRoute,
                ),
              ],
            ),
          MarkerLayer(
            markers: <Marker>[
              for (final AppMapMarker m in w.markers)
                Marker(
                  key: ValueKey<String>('marker-${m.id}'),
                  point: toLatLng(m.coordinate),
                  width: m.width,
                  height: m.height,
                  alignment: m.anchorBottom
                      ? Alignment.topCenter
                      : Alignment.center,
                  child: m.child,
                ),
            ],
          ),
          if (w.clusterBuilder != null)
            MapPinLayer(
              pins: w.pins,
              clusterBuilder: w.clusterBuilder!,
              onClusterTap: w.onClusterTap ?? (List<MapPin> _) {},
              edgeInsets: w.edgeInsets,
              onSelectedPinTick: w.onSelectedPinTick,
            ),
          // Atribuição do Mapbox/OpenStreetMap: não some com o fade de gestos
          // e fica fora do conteúdo auto-ocultável.
          if (w.showAttribution) _MapAttribution(bottom: w.attributionBottom),
        ],
      ),
    );
  }
}

/// Texto de atribuição exigido pelos provedores de mapa, sempre visível.
class _MapAttribution extends StatelessWidget {
  const _MapAttribution({required this.bottom});

  final double bottom;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomLeft,
    child: Padding(
      padding: EdgeInsets.only(left: 6, bottom: bottom),
      child: const IgnorePointer(
        child: Text(
          '© Mapbox © OpenStreetMap',
          key: ValueKey<String>('map-attribution'),
          style: TextStyle(
            fontSize: 9,
            color: Color(0xCC000000),
            shadows: <Shadow>[Shadow(color: Color(0x99FFFFFF), blurRadius: 3)],
          ),
        ),
      ),
    ),
  );
}
