import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Link between the in-app sharing switch and the Android Quick Settings tile.
///
/// The tile lives outside Flutter, so the two sides talk through a small
/// native store: the app publishes the current state, and a tap on the tile
/// leaves a request that the app picks up with [takePending].
abstract interface class SharingTile {
  /// Called when the tile was tapped while the app is running.
  set onRequest(VoidCallback? callback);

  /// Tells the tile whether sharing is on, so it shows the right state.
  Future<void> publish({required bool sharing});

  /// A sharing request left by the tile, or null if there is none. Reading it
  /// clears it.
  Future<bool?> takePending();
}

/// Does nothing; used where there is no tile (iOS, tests, desktop).
class NoopSharingTile implements SharingTile {
  const NoopSharingTile();

  @override
  set onRequest(VoidCallback? callback) {}

  @override
  Future<void> publish({required bool sharing}) async {}

  @override
  Future<bool?> takePending() async => null;
}

/// Android implementation backed by `SharingTileBridge` in the native code.
class AndroidSharingTile implements SharingTile {
  AndroidSharingTile() {
    _channel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'requested') _onRequest?.call();
    });
  }

  static const MethodChannel _channel = MethodChannel('bruci/sharing_tile');
  VoidCallback? _onRequest;

  @override
  set onRequest(VoidCallback? callback) => _onRequest = callback;

  @override
  Future<void> publish({required bool sharing}) async {
    try {
      await _channel.invokeMethod<void>('publish', sharing);
    } on PlatformException catch (e) {
      debugPrint('Sharing tile publish failed: $e');
    } on MissingPluginException {
      // No native side (for example a desktop build).
    }
  }

  @override
  Future<bool?> takePending() async {
    try {
      return await _channel.invokeMethod<bool>('takePending');
    } on PlatformException catch (e) {
      debugPrint('Sharing tile read failed: $e');
    } on MissingPluginException {
      // No native side.
    }
    return null;
  }
}

/// The tile only exists on Android.
SharingTile createSharingTile() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? AndroidSharingTile()
    : const NoopSharingTile();
