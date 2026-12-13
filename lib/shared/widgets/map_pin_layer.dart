import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/edge_projection.dart';
import '../../domain/map/pin_clustering.dart';
import 'edge_pin_layer.dart';
import 'map_markers.dart';

/// A member pin handed to [MapPinLayer].
class MapPin {
  const MapPin({
    required this.id,
    required this.coordinate,
    required this.child,
    this.isSelf = false,
    this.selected = false,
    this.avatar,
    this.sharing = true,
  });

  final String id;
  final GeoCoordinate coordinate;

  /// The single-pin widget (its own taps are handled inside).
  final Widget child;
  final bool isSelf;

  /// Selected pins are never merged into a cluster and draw on top.
  final bool selected;

  /// Picture for the border bubble shown when the member is off screen.
  final ClusterAvatar? avatar;

  /// Whether the member is sharing location (green pin) or paused (red).
  final bool sharing;
}

typedef ClusterWidgetBuilder = Widget Function(BuildContext context, List<MapPin> members);

/// Draws member pins on the map with the behaviour of the reference app:
/// pins that would overlap merge into a cluster (re-computed at every zoom),
/// a small cluster fans out at the highest zoom, pins slide to new fixes
/// instead of jumping, and pins enter and leave with a short scale/fade.
class MapPinLayer extends StatefulWidget {
  const MapPinLayer({
    super.key,
    required this.pins,
    required this.clusterBuilder,
    required this.onClusterTap,
    this.edgeInsets,
    this.onSelectedPinTick,
  });

  final List<MapPin> pins;
  final ClusterWidgetBuilder clusterBuilder;
  final void Function(List<MapPin> members) onClusterTap;

  /// Visible part of the map; pins beyond it fade out as their bubble
  /// (`EdgePinOverlay`) fades in.
  final EdgeInsets? edgeInsets;

  /// Called on every animation frame while the selected pin is sliding so the
  /// map camera can stay locked to the pin's exact visual position.
  final ValueChanged<GeoCoordinate>? onSelectedPinTick;

  @override
  State<MapPinLayer> createState() => _MapPinLayerState();
}

class _Slide {
  _Slide({required this.from, required this.to, required this.start, required this.duration});

  final GeoCoordinate from;
  final GeoCoordinate to;
  final Duration start;
  final Duration duration;
}

class _Entry {
  const _Entry({required this.key, required this.coordinate, required this.child, required this.layer});

  final String key;
  final GeoCoordinate coordinate;
  final Widget child;

  /// Draw order: clusters, then single pins, then the selected one.
  final int layer;
}

class _MapPinLayerState extends State<MapPinLayer> with SingleTickerProviderStateMixin {
  final Stopwatch _clock = Stopwatch()..start();
  late final Ticker _ticker = createTicker(_onTick);
  final Map<String, GeoCoordinate> _shown = <String, GeoCoordinate>{};
  final Map<String, GeoCoordinate> _targets = <String, GeoCoordinate>{};
  final Map<String, _Slide> _slides = <String, _Slide>{};
  Map<String, _Entry> _previous = <String, _Entry>{};
  final Map<String, _Entry> _leaving = <String, _Entry>{};

  @override
  void initState() {
    super.initState();
    _syncTargets(animate: false);
  }

  @override
  void didUpdateWidget(MapPinLayer old) {
    super.didUpdateWidget(old);
    _syncTargets(animate: !reduceMotion(context));
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncTargets({required bool animate}) {
    final Set<String> ids = widget.pins.map((MapPin p) => p.id).toSet();
    for (final String gone in _targets.keys.where((String id) => !ids.contains(id)).toList()) {
      _targets.remove(gone);
      _shown.remove(gone);
      _slides.remove(gone);
    }
    for (final MapPin pin in widget.pins) {
      final GeoCoordinate? previous = _targets[pin.id];
      _targets[pin.id] = pin.coordinate;
      if (previous == null || !animate) {
        _shown[pin.id] = pin.coordinate;
        _slides.remove(pin.id);
        continue;
      }
      if (previous == pin.coordinate) continue;
      final double meters = _shown[pin.id]!.distanceTo(pin.coordinate);
      if (meters < 1) {
        _shown[pin.id] = pin.coordinate;
        _slides.remove(pin.id);
        continue;
      }
      final int millis = (MotionDurations.pinSlideMin.inMilliseconds + meters * MapTokens.pinSlideMillisPerMeter)
          .clamp(MotionDurations.pinSlideMin.inMilliseconds, MotionDurations.pinSlideMax.inMilliseconds)
          .round();
      _slides[pin.id] = _Slide(
        from: _shown[pin.id]!,
        to: pin.coordinate,
        start: _clock.elapsed,
        duration: Duration(milliseconds: millis),
      );
    }
    if (_slides.isNotEmpty && !_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration _) {
    final Duration now = _clock.elapsed;
    final List<String> done = <String>[];
    String? selectedId;
    for (final MapPin p in widget.pins) {
      if (p.selected) {
        selectedId = p.id;
        break;
      }
    }
    GeoCoordinate? selectedShown;
    _slides.forEach((String id, _Slide s) {
      final double t = ((now - s.start).inMicroseconds / s.duration.inMicroseconds).clamp(0, 1).toDouble();
      final double e = Curves.easeInOut.transform(t);
      final GeoCoordinate next = GeoCoordinate(
        s.from.latitude + (s.to.latitude - s.from.latitude) * e,
        s.from.longitude + (s.to.longitude - s.from.longitude) * e,
      );
      _shown[id] = next;
      if (id == selectedId) selectedShown = next;
      if (t >= 1) done.add(id);
    });
    done.forEach(_slides.remove);
    if (_slides.isEmpty) _ticker.stop();
    if (selectedShown != null) {
      widget.onSelectedPinTick?.call(selectedShown!);
    }
    setState(() {});
  }

  Marker _marker(String key, GeoCoordinate at, Widget child) => Marker(
    key: ValueKey<String>(key),
    point: LatLng(at.latitude, at.longitude),
    width: Sizes.markerBox,
    height: Sizes.markerBox,
    alignment: Alignment.topCenter,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final MapCamera camera = MapCamera.of(context);
    final double zoom = camera.zoom;
    final Map<String, MapPin> byId = <String, MapPin>{for (final MapPin p in widget.pins) p.id: p};
    final List<PinCluster> clusters = PinClustering.cluster(
      <ClusterPin>[
        for (final MapPin p in widget.pins)
          ClusterPin(id: p.id, coordinate: _shown[p.id] ?? p.coordinate, isSelf: p.isSelf, pinned: p.selected),
      ],
      zoom: zoom,
      radiusPx: MapTokens.clusterRadiusPx,
    );

    final List<_Entry> entries = <_Entry>[];
    for (final PinCluster c in clusters) {
      if (c.isSingle) {
        final MapPin pin = byId[c.ids.single]!;
        entries.add(
          _Entry(
            key: 'm-${pin.id}',
            coordinate: _shown[pin.id] ?? pin.coordinate,
            child: pin.child,
            layer: pin.selected ? 2 : 1,
          ),
        );
      } else if (zoom >= MapTokens.fanZoom && c.ids.length <= MapTokens.fanMaxMembers) {
        final Map<String, GeoCoordinate> spots = PinClustering.fan(c, zoom: zoom, radiusPx: MapTokens.fanRadiusPx);
        for (final String id in c.ids) {
          entries.add(_Entry(key: 'm-$id', coordinate: spots[id]!, child: byId[id]!.child, layer: 1));
        }
      } else {
        final List<MapPin> members = <MapPin>[for (final String id in c.ids) byId[id]!];
        entries.add(
          _Entry(
            key: 'c-${c.key}',
            coordinate: c.centroid,
            layer: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onClusterTap(members),
              child: widget.clusterBuilder(context, members),
            ),
          ),
        );
      }
    }
    entries.sort((_Entry a, _Entry b) => a.layer.compareTo(b.layer));

    _trackLeaving(entries);
    return MarkerLayer(
      markers: <Marker>[
        for (final MapEntry<String, _Entry> e in _leaving.entries)
          _marker('x-${e.key}', e.value.coordinate, _PinExit(child: e.value.child)),
        for (final _Entry e in entries) _marker(e.key, e.coordinate, _faded(camera, e)),
      ],
    );
  }

  /// The pin gives way to its edge bubble as it leaves the visible area. The
  /// wrapper is always present so the pin keeps its state.
  Widget _faded(MapCamera camera, _Entry e) {
    final EdgeInsets? insets = widget.edgeInsets;
    final EdgePlacement? spot = insets == null ? null : edgePlacementFor(camera, insets, e.coordinate);
    final double opacity = spot == null ? 1 : EdgeProjection.pinOpacity(spot.outside);
    return IgnorePointer(ignoring: opacity < 0.5, child: Opacity(opacity: opacity, child: e.child));
  }

  /// Keeps pins that just left (merged into a cluster, split out of one, or
  /// removed) on screen for the exit fade, then drops them.
  void _trackLeaving(List<_Entry> current) {
    final Map<String, _Entry> now = <String, _Entry>{for (final _Entry e in current) e.key: e};
    now.keys.forEach(_leaving.remove);
    if (!reduceMotion(context)) {
      for (final MapEntry<String, _Entry> old in _previous.entries) {
        if (now.containsKey(old.key) || _leaving.containsKey(old.key)) continue;
        _leaving[old.key] = old.value;
        Timer(MotionDurations.clusterSwap, () {
          if (!mounted) return;
          setState(() => _leaving.remove(old.key));
        });
      }
    }
    _previous = now;
  }
}

/// Fades and shrinks a pin that is leaving, towards its tip.
class _PinExit extends StatelessWidget {
  const _PinExit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => NoPinEntry(
    child: IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1, end: 0),
        duration: MotionDurations.clusterSwap,
        curve: MotionCurves.exit,
        child: child,
        builder: (BuildContext context, double t, Widget? child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.6 + 0.4 * t, alignment: Alignment.bottomCenter, child: child),
        ),
      ),
    ),
  );
}
