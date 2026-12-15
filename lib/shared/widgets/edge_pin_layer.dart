import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/geo.dart';
import '../../domain/map/edge_projection.dart';
import 'map_markers.dart';
import 'map_pin_layer.dart';

const double pinBodyCentreAboveTip = Sizes.markerTip + Sizes.markerBody / 2;

/// Compartilhado entre pins e bolhas de borda para usar exatamente o mesmo limiar de visibilidade.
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

/// Exibe membros fora da tela na borda real da tela (passando atrás de botões e sheets).
/// Deve ficar na Stack logo acima do mapa e abaixo de toda a UI.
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

  final Listenable camera;

  /// Falso até o primeiro layout do mapa (a câmera não pode ser lida antes).
  final bool Function() ready;
  final List<MapPin> pins;

  /// Margem livre nas bordas físicas da tela (desconsiderando barras do sistema e UI).
  final EdgeInsets insets;
  final void Function(List<MapPin> members) onTap;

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
              isSelf: lead.pin.isSelf,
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
