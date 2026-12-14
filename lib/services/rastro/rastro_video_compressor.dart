import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/rastro/rastro_rules.dart';

/// Result of compressing a raw Full HD Rastro recording into a 720p@15fps
/// silent H.264 MP4 ready for Firebase Storage upload.
class CompressedRastroVideo {
  const CompressedRastroVideo({
    required this.outputPath,
    required this.sizeBytes,
    required this.durationMs,
    required this.width,
    required this.height,
    required this.fps,
    required this.bitrateBps,
    required this.processingMs,
    this.hasAudio = false,
    this.thumbnailPath,
  });

  final String outputPath;
  final int sizeBytes;
  final int durationMs;
  final int width;
  final int height;
  final int fps;
  final int bitrateBps;
  final int processingMs;
  final bool hasAudio;

  /// JPEG of the first frame, generated while the video was processed.
  final String? thumbnailPath;

  Duration get duration => Duration(milliseconds: durationMs);
}

/// Independent service responsible for local, hardware-accelerated compression
/// of Rastro microvideos (1080p@30fps -> 720p@15fps, H.264, no audio,
/// adaptive 600–1200 kbps bitrate).
abstract interface class RastroVideoCompressor {
  Future<CompressedRastroVideo> compress({
    required String inputPath,
    required Duration duration,
  });
}

/// Production implementation backed by native hardware codecs:
/// - Android: Media3 Transformer (H.264 hardware encoder, 720x1280, 15 fps, audio stripped)
/// - iOS: AVFoundation / VideoToolbox (H.264 hardware encoder, 720x1280, 15 fps, audio stripped)
class PlatformRastroVideoCompressor implements RastroVideoCompressor {
  const PlatformRastroVideoCompressor({MethodChannel channel = _defaultChannel})
    : _channel = channel;

  static const MethodChannel _defaultChannel = MethodChannel(
    'com.alienssyndicate.bruci/rastro_video_compressor',
  );

  final MethodChannel _channel;

  @override
  Future<CompressedRastroVideo> compress({
    required String inputPath,
    required Duration duration,
  }) async {
    final File inputFile = File(inputPath);
    if (!await inputFile.exists()) {
      throw FileSystemException('Raw Rastro video not found.', inputPath);
    }
    final int sourceSizeBytes = await inputFile.length();
    final int adaptiveBitrateBps = RastroRules.selectAdaptiveBitrateBps(
      sourceSizeBytes: sourceSizeBytes,
      duration: duration,
    );

    final int targetMaxBytes = RastroRules.targetMaxFileSizeBytesFor(duration);
    final int clampedDurationMs = duration.inMilliseconds.clamp(
      RastroRules.minDuration.inMilliseconds,
      RastroRules.maxDuration.inMilliseconds,
    );

    final Map<Object?, Object?>? raw = await _channel
        .invokeMapMethod<Object?, Object?>('compress', <String, Object>{
          'inputPath': inputPath,
          'targetWidth': RastroRules.outputWidth,
          'targetHeight': RastroRules.outputHeight,
          'targetFps': RastroRules.outputFps,
          'targetBitrateBps': adaptiveBitrateBps,
          'minBitrateBps': RastroRules.minVideoBitrateBps,
          'maxBitrateBps': RastroRules.maxVideoBitrateBps,
          'targetMaxBytes': targetMaxBytes,
          'maxDurationMs': clampedDurationMs,
        });

    if (raw == null) {
      throw StateError('Video compressor returned no result.');
    }

    final String outputPath = (raw['outputPath'] as String?) ?? '';
    final bool hasAudio = (raw['hasAudio'] as bool?) ?? false;
    if (outputPath.isEmpty || outputPath == inputPath) {
      throw StateError(
        'Compressor must produce a distinct compressed file and never upload raw Full HD.',
      );
    }
    if (hasAudio) {
      throw StateError('Compressed Rastro must not contain an audio track.');
    }

    final File outputFile = File(outputPath);
    if (!await outputFile.exists()) {
      throw FileSystemException(
        'Compressed Rastro output missing.',
        outputPath,
      );
    }
    final int sizeBytes =
        (raw['sizeBytes'] as num?)?.toInt() ?? await outputFile.length();
    if (sizeBytes <= 0 || sizeBytes > RastroRules.maxFileSizeBytes) {
      try {
        await outputFile.delete();
      } on Object {
        // Best-effort cleanup.
      }
      throw StateError(
        'Compressed Rastro size ($sizeBytes bytes) exceeds safety limit (${RastroRules.maxFileSizeBytes} bytes).',
      );
    }

    // Delete the original raw Full HD temporary file immediately so it is never
    // retained or accidentally uploaded.
    try {
      if (await inputFile.exists()) {
        await inputFile.delete();
      }
    } on Object {
      // Best-effort cleanup of raw temp capture.
    }

    return CompressedRastroVideo(
      outputPath: outputPath,
      sizeBytes: sizeBytes,
      durationMs:
          (raw['durationMs'] as num?)?.toInt() ??
          duration.inMilliseconds.clamp(
            RastroRules.minDuration.inMilliseconds,
            RastroRules.maxDuration.inMilliseconds,
          ),
      width: (raw['width'] as num?)?.toInt() ?? RastroRules.outputWidth,
      height: (raw['height'] as num?)?.toInt() ?? RastroRules.outputHeight,
      fps: (raw['fps'] as num?)?.toInt() ?? RastroRules.outputFps,
      bitrateBps: (raw['bitrateBps'] as num?)?.toInt() ?? adaptiveBitrateBps,
      processingMs: (raw['processingMs'] as num?)?.toInt() ?? 0,
      hasAudio: false,
      thumbnailPath: _validThumbnail(raw['thumbnailPath'] as String?),
    );
  }

  static String? _validThumbnail(String? path) {
    if (path == null || path.isEmpty) return null;
    return File(path).existsSync() ? path : null;
  }
}

/// Deterministic in-memory compressor for unit and widget tests.
class MemoryRastroVideoCompressor implements RastroVideoCompressor {
  MemoryRastroVideoCompressor({
    this.simulatedSizeBytes = 320 * 1024,
    this.shouldFail = false,
  });

  final int simulatedSizeBytes;
  final bool shouldFail;
  final List<String> compressedInputs = <String>[];

  @override
  Future<CompressedRastroVideo> compress({
    required String inputPath,
    required Duration duration,
  }) async {
    compressedInputs.add(inputPath);
    if (shouldFail) {
      throw StateError('Simulated compression failure.');
    }
    final int bitrate = RastroRules.selectAdaptiveBitrateBps(
      sourceSizeBytes: 3 * 1024 * 1024,
      duration: duration,
    );
    return CompressedRastroVideo(
      outputPath: '$inputPath.compressed.mp4',
      sizeBytes: simulatedSizeBytes,
      durationMs: duration.inMilliseconds.clamp(
        RastroRules.minDuration.inMilliseconds,
        RastroRules.maxDuration.inMilliseconds,
      ),
      width: RastroRules.outputWidth,
      height: RastroRules.outputHeight,
      fps: RastroRules.outputFps,
      bitrateBps: bitrate,
      processingMs: 120,
      hasAudio: false,
    );
  }
}
