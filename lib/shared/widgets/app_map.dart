import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../data/models/app_settings.dart';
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

class AppMap extends StatelessWidget {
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

  /// Callbacks de câmera podem ocorrer durante o build; adia o tick para evitar rebuild síncrono.
  void _bump() {
    final ValueNotifier<int>? tick = cameraTick;
    if (tick == null) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => tick.value++);
    } else {
      tick.value++;
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BackgroundColors.mapFallback,
    child: FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter == null
            ? const LatLng(20, 0)
            : toLatLng(initialCenter!),
        initialZoom: initialCenter == null ? MapTokens.worldZoom : initialZoom,
        minZoom: MapTokens.minZoom,
        maxZoom: MapTokens.maxZoom,
        backgroundColor: BackgroundColors.mapFallback,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onTap == null
            ? null
            : (TapPosition _, LatLng p) => onTap!(fromLatLng(p)),
        onPositionChanged: onPositionChanged == null && cameraTick == null
            ? null
            : (MapCamera camera, bool hasGesture) {
                onPositionChanged?.call(fromLatLng(camera.center));
                _bump();
              },
      ),
      children: <Widget>[
        if (style == MapStyle.satellite)
          TileLayer(
            urlTemplate: MapTokens.tileUrlSatellite,
            userAgentPackageName: MapTokens.userAgentPackage,
            tileDimension: MapTokens.tileDimension,
            zoomOffset: MapTokens.tileZoomOffset,
            keepBuffer: MapTokens.tileKeepBuffer,
            panBuffer: MapTokens.tilePanBuffer,
            evictErrorTileStrategy:
                EvictErrorTileStrategy.notVisibleRespectMargin,
          )
        else
          ColorFiltered(
            colorFilter: MapTokens.tileTone,
            child: TileLayer(
              urlTemplate: MapTokens.tileUrlStandard,
              userAgentPackageName: MapTokens.userAgentPackage,
              tileDimension: MapTokens.tileDimension,
              zoomOffset: MapTokens.tileZoomOffset,
              keepBuffer: MapTokens.tileKeepBuffer,
              panBuffer: MapTokens.tilePanBuffer,
              evictErrorTileStrategy:
                  EvictErrorTileStrategy.notVisibleRespectMargin,
            ),
          ),
        if (circles.isNotEmpty)
          CircleLayer(
            circles: <CircleMarker>[
              for (final AppMapCircle c in circles)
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
        if (route.length > 1)
          PolylineLayer(
            polylines: <Polyline>[
              Polyline(
                points: route.map(toLatLng).toList(),
                strokeWidth: Sizes.routeStroke,
                color: AppColors.mapRoute,
              ),
            ],
          ),
        MarkerLayer(
          markers: <Marker>[
            for (final AppMapMarker m in markers)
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
        if (clusterBuilder != null)
          MapPinLayer(
            pins: pins,
            clusterBuilder: clusterBuilder!,
            onClusterTap: onClusterTap ?? (List<MapPin> _) {},
            edgeInsets: edgeInsets,
            onSelectedPinTick: onSelectedPinTick,
          ),
      ],
    ),
  );
}
