import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ponte com o bloco de Configurações Rápidas do Android.
///
/// O bloco vive fora do Flutter; o app publica o estado atual e lê
/// solicitações pendentes com [takePending].
abstract interface class SharingTile {
  set onRequest(VoidCallback? callback);

  Future<void> publish({required bool sharing});

  /// Retorna e limpa a solicitação pendente deixada pelo bloco, ou null.
  Future<bool?> takePending();
}

class NoopSharingTile implements SharingTile {
  const NoopSharingTile();

  @override
  set onRequest(VoidCallback? callback) {}

  @override
  Future<void> publish({required bool sharing}) async {}

  @override
  Future<bool?> takePending() async => null;
}

/// Implementação Android apoiada por `SharingTileBridge` no código nativo.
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
      // Sem implementação nativa (ex.: desktop).
    }
  }

  @override
  Future<bool?> takePending() async {
    try {
      return await _channel.invokeMethod<bool>('takePending');
    } on PlatformException catch (e) {
      debugPrint('Sharing tile read failed: $e');
    } on MissingPluginException {
      // Sem implementação nativa.
    }
    return null;
  }
}

SharingTile createSharingTile() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? AndroidSharingTile()
    : const NoopSharingTile();
