import 'package:flutter/services.dart';

/// Fallback que extrai o primeiro frame de um vídeo local para Rastros sem thumbnail.
abstract interface class RastroThumbnailer {
  Future<String?> thumbnailFor(String videoPath);
}

/// Implementação nativa (Android `MediaMetadataRetriever`, iOS `AVAssetImageGenerator`)
/// no mesmo canal do compressor.
class PlatformRastroThumbnailer implements RastroThumbnailer {
  const PlatformRastroThumbnailer({
    MethodChannel channel = const MethodChannel(
      'com.alienssyndicate.bruci/rastro_video_compressor',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<String?> thumbnailFor(String videoPath) async {
    try {
      return await _channel.invokeMethod<String>('thumbnail', <String, Object>{
        'videoPath': videoPath,
      });
    } on Object {
      return null;
    }
  }
}
