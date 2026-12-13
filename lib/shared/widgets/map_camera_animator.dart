import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/design/tokens.dart';

/// Moves a [MapController] to a camera fit with an eased glide instead of a
/// jump. Needs a [TickerProvider] (the owning State).
class MapCameraAnimator {
  MapCameraAnimator({required this.controller, required TickerProvider vsync})
    : _animation = AnimationController(vsync: vsync, duration: MotionDurations.mapMove);

  final MapController controller;
  final AnimationController _animation;
  VoidCallback? _listener;

  /// Frames [fit]. When [animate] is false (first frame, reduced motion) the
  /// camera jumps.
  void fit(CameraFit fit, {required bool animate}) {
    final MapCamera target = fit.fit(controller.camera);
    moveTo(target.center, target.zoom, animate: animate);
  }

  void moveTo(LatLng center, double zoom, {required bool animate}) {
    _stop();
    if (!animate) {
      controller.move(center, zoom);
      return;
    }
    final LatLng fromCenter = controller.camera.center;
    final double fromZoom = controller.camera.zoom;
    final Animation<double> curve = CurvedAnimation(parent: _animation, curve: MotionCurves.standard);
    _listener = () {
      final double t = curve.value;
      controller.move(
        LatLng(
          fromCenter.latitude + (center.latitude - fromCenter.latitude) * t,
          fromCenter.longitude + (center.longitude - fromCenter.longitude) * t,
        ),
        fromZoom + (zoom - fromZoom) * t,
      );
    };
    _animation
      ..addListener(_listener!)
      ..forward(from: 0);
  }

  /// Cancels any active camera glide without moving the map.
  void stop() => _stop();

  void _stop() {
    _animation.stop();
    if (_listener != null) {
      _animation.removeListener(_listener!);
      _listener = null;
    }
  }

  void dispose() {
    _stop();
    _animation.dispose();
  }
}
