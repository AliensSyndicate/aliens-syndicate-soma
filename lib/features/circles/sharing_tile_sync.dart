import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../services/platform/sharing_tile.dart';
import 'circle_controller.dart';

/// Keeps the Quick Settings tile and the in-app sharing switch in step:
/// publishes the current state to the tile and applies a tap on the tile.
class SharingTileSync with WidgetsBindingObserver {
  SharingTileSync({
    required CircleController circles,
    required SharingTile tile,
  }) : _circles = circles,
       _tile = tile {
    _circles.addListener(_onCirclesChanged);
    _tile.onRequest = () => unawaited(_applyPending());
    WidgetsFlutterBinding.ensureInitialized().addObserver(this);
    _onCirclesChanged();
  }

  final CircleController _circles;
  final SharingTile _tile;
  bool? _published;
  bool _applying = false;

  void _onCirclesChanged() {
    if (!_circles.sharingLoaded) return;
    // A tap left while the app was closed is applied once the circles are known.
    unawaited(_applyPending());
    _publish();
  }

  void _publish() {
    final bool sharing = _circles.sharingAnywhere;
    if (sharing == _published) return;
    _published = sharing;
    unawaited(_tile.publish(sharing: sharing));
  }

  Future<void> _applyPending() async {
    if (_applying || !_circles.sharingLoaded) return;
    _applying = true;
    try {
      final bool? wanted = await _tile.takePending();
      if (wanted != null && wanted != _circles.sharingAnywhere) {
        await _circles.setSharingEverywhere(wanted);
      }
    } on Object catch (e) {
      debugPrint('Sharing tile request failed: $e');
      // Put the tile back to what is really stored.
      _published = null;
      _publish();
    } finally {
      _applying = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_applyPending());
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _circles.removeListener(_onCirclesChanged);
    _tile.onRequest = null;
  }
}
