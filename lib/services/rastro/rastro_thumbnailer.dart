import 'package:flutter/services.dart';

/// Extracts the first frame of a local video as a small JPEG.
///
/// Used as a fallback so every Rastro has a poster to show instantly (for
/// example Rastros published before thumbnails existed).
abstract interface class RastroThumbnailer {
  /// Path of a new JPEG file, or null if it could not be produced.
  Future<String?> thumbnailFor(String videoPath);
}

/// Native implementation (Android `MediaMetadataRetriever`, iOS
/// `AVAssetImageGenerator`) on the same channel as the compressor.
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
