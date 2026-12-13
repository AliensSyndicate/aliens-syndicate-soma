import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/edge_projection.dart';
import 'map_markers.dart';
import 'map_pin_layer.dart';

/// From the pin tip (the coordinate) up to the centre of its body.
const double pinBodyCentreAboveTip = Sizes.markerTip + Sizes.markerBody / 2;

/// Where [coordinate] falls relative to the visible area [insets] of the map
/// (null while the pin body fits). Shared by the pins (to fade out) and by the
/// bubbles (to fade in) so both use exactly the same border.
EdgePlacement? edgePlacementFor(MapCamera camera, EdgeInsets insets, GeoCoordinate coordinate) {
  final Size size = camera.size;
  final Offset at = camera.latLngToScreenOffset(LatLng(coordinate.latitude, coordinate.longitude));
  return EdgeProjection.place(
    targetX: at.dx,
    targetY: at.dy - pinBodyCentreAboveTip,
    left: insets.left,
    top: insets.top,
    right: size.width - insets.right,
    bottom: size.height - insets.bottom,
    halfSize: Sizes.edgeBody / 2,
  );
}

/// Shows members who are off the screen as small pins on the border of the
/// screen (sides, top and bottom), each with an arrow towards the real
/// position. Members whose bubbles would overlap share one bubble
/// with a count. Tapping a bubble goes to that member (or group).
///
/// The border is the real edge of the screen, not the part left free by other
/// UI: the pins do not react to buttons or sheets, they simply pass behind
/// them. This is a plain overlay, not part of the map: put it in the stack
/// right above the map and below every button, menu and sheet, which then
/// always draw over the pins.
class EdgePinOverlay extends StatelessWidget {
  const EdgePinOverlay({
    super.key,
    required this.controller,
    required this.camera,
    required this.ready,
    required this.pins,
    required this.insets,
    required this.onTap,
    this.dimmed = false,
  });

  final MapController controller;

  /// Bumped whenever the map camera changes.
  final Listenable camera;

  /// False until the map has been laid out (its camera cannot be read before).
  final bool Function() ready;
  final List<MapPin> pins;

  /// Margin kept free at the screen edges (system bars), not the area covered
  /// by app UI.
  final EdgeInsets insets;
  final void Function(List<MapPin> members) onTap;

  /// When true (another member is selected), unselected edge pins dim to 40%.
  final bool dimmed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: camera,
        builder: (BuildContext context, Widget? _) => ready() ? _bubbles() : const SizedBox.shrink(),
      );

  Widget _bubbles() {
    final MapCamera cam = controller.camera;
    final List<MapPin> ordered = <MapPin>[
      for (final MapPin p in pins)
        if (p.avatar != null) p,
    ]..sort((MapPin a, MapPin b) {
        if (a.isSelf != b.isSelf) return a.isSelf ? -1 : 1;
        return a.id.compareTo(b.id);
      });

    final List<_Bubble> placed = <_Bubble>[];
    for (final MapPin pin in ordered) {
      final EdgePlacement? spot = edgePlacementFor(cam, insets, pin.coordinate);
      if (spot != null && EdgeProjection.bubbleOpacity(spot.outside) > 0) placed.add(_Bubble(pin, spot));
    }
    if (placed.isEmpty) return const SizedBox.shrink();

    final List<List<_Bubble>> groups = <List<_Bubble>>[];
    for (final _Bubble bubble in placed) {
      List<_Bubble>? near;
      for (final List<_Bubble> g in groups) {
        if ((g.first.spot.x - bubble.spot.x).abs() < Sizes.edgeBody &&
            (g.first.spot.y - bubble.spot.y).abs() < Sizes.edgeBody) {
          near = g;
          break;
        }
      }
      if (near == null) {
        groups.add(<_Bubble>[bubble]);
      } else {
        near.add(bubble);
      }
    }

    return SizedBox.expand(
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (final List<_Bubble> group in groups) _positioned(group),
        ],
      ),
    );
  }

  Widget _positioned(List<_Bubble> group) {
    final _Bubble lead = group.first;
    final double baseOpacity = group
        .map((_Bubble b) => EdgeProjection.bubbleOpacity(b.spot.outside))
        .reduce((double a, double b) => a > b ? a : b);
    final bool hasSelected = group.any((_Bubble b) => b.pin.selected);
    final double opacity = dimmed && !hasSelected ? baseOpacity * 0.4 : baseOpacity;
    return Positioned(
      key: ValueKey<String>('edge-${lead.pin.id}'),
      left: lead.spot.x - Sizes.edgeMarker / 2,
      top: lead.spot.y - Sizes.edgeMarker / 2,
      width: Sizes.edgeMarker,
      height: Sizes.edgeMarker,
      child: IgnorePointer(
        ignoring: opacity < 0.5,
        child: Opacity(
          opacity: opacity,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(<MapPin>[for (final _Bubble b in group) b.pin]),
            child: EdgeMarker(
              avatar: lead.pin.avatar!,
              angle: lead.spot.angle,
              count: group.length,
              sharing: lead.pin.sharing,
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble {
  const _Bubble(this.pin, this.spot);

  final MapPin pin;
  final EdgePlacement spot;
}
