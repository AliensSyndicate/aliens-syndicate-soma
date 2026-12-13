import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../data/models/app_settings.dart';
import 'map_pin_layer.dart';

/// A widget pinned to a coordinate on the map.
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

  /// True for pins whose tip touches the coordinate.
  final bool anchorBottom;
}

/// A shaded radius (places, accuracy).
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

/// The map used across the app (home, place editor, history).
class AppMap extends StatelessWidget {
  const AppMap({
    super.key,
    required this.controller,
    required this.attribution,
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
  });

  final MapController controller;
  final String attribution;
  final List<AppMapMarker> markers;
  final List<AppMapCircle> circles;
  final List<GeoCoordinate> route;
  final MapStyle style;
  final GeoCoordinate? initialCenter;
  final double initialZoom;
  final ValueChanged<GeoCoordinate>? onTap;
  final ValueChanged<GeoCoordinate>? onPositionChanged;
  final bool interactive;

  /// Member pins that cluster, slide and animate (see [MapPinLayer]).
  final List<MapPin> pins;
  final ClusterWidgetBuilder? clusterBuilder;
  final void Function(List<MapPin> members)? onClusterTap;

  /// Parts of the map covered by other UI. When set, member pins that stop
  /// fitting in the remaining area fade out (their bubble, drawn by
  /// `EdgePinOverlay` outside the map, fades in).
  final EdgeInsets? edgeInsets;

  /// Bumped on every camera change, for overlays drawn outside the map.
  final ValueNotifier<int>? cameraTick;

  /// Camera callbacks can arrive while the map is being built; listeners that
  /// rebuild must not run then.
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
        TileLayer(
          urlTemplate: style == MapStyle.satellite
              ? MapTokens.tileUrlSatellite
              : MapTokens.tileUrlStandard,
          userAgentPackageName: MapTokens.userAgentPackage,
          tileDimension: MapTokens.tileDimension,
          zoomOffset: MapTokens.tileZoomOffset,
          keepBuffer: MapTokens.tileKeepBuffer,
          panBuffer: MapTokens.tilePanBuffer,
          evictErrorTileStrategy:
              EvictErrorTileStrategy.notVisibleRespectMargin,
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
        if (pins.isNotEmpty && clusterBuilder != null)
          MapPinLayer(
            pins: pins,
            clusterBuilder: clusterBuilder!,
            onClusterTap: onClusterTap ?? (List<MapPin> _) {},
            edgeInsets: edgeInsets,
          ),
        Align(
          alignment: Alignment.bottomRight,
          child: ColoredBox(
            color: BackgroundColors.surface.withValues(
              alpha: Opacities.pressed,
            ),
            child: Padding(
              padding: Paddings.badge,
              child: Text(attribution, style: TextStyles.micro),
            ),
          ),
        ),
      ],
    ),
  );
}
