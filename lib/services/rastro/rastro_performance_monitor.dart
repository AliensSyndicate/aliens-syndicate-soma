import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Collects the Rastro playback indicators (first frame, play start,
/// transitions, cache hit rate, duplicate downloads, memory pressure proxies).
///
/// It only keeps small counters and bounded sample lists, never touches the
/// network, and logs a summary in debug builds only.
class RastroPerformanceMonitor {
  RastroPerformanceMonitor({this.maxSamples = 100});

  final int maxSamples;

  final List<int> _firstFrameMs = <int>[];
  final List<int> _playStartMs = <int>[];
  final List<int> _transitionMs = <int>[];

  int cacheHits = 0;
  int cacheMisses = 0;
  int downloadsStarted = 0;
  int downloadsCompleted = 0;
  int downloadsCancelled = 0;
  int downloadsFailed = 0;
  int duplicateRequestsAvoided = 0;
  int bytesDownloaded = 0;
  int playbackInterruptions = 0;
  int activePlayers = 0;
  int peakActivePlayers = 0;
  int lastCompressedBytes = 0;

  void _add(List<int> list, Duration d) {
    list.add(d.inMilliseconds);
    if (list.length > maxSamples) list.removeAt(0);
  }

  void recordFirstFrame(Duration d) => _add(_firstFrameMs, d);
  void recordPlayStart(Duration d) => _add(_playStartMs, d);
  void recordTransition(Duration d) => _add(_transitionMs, d);

  void recordCacheLookup({required bool hit}) {
    if (hit) {
      cacheHits++;
    } else {
      cacheMisses++;
    }
  }

  void recordCompressedSize(int bytes) => lastCompressedBytes = bytes;

  void playerCreated() {
    activePlayers++;
    peakActivePlayers = math.max(peakActivePlayers, activePlayers);
  }

  void playerReleased() {
    if (activePlayers > 0) activePlayers--;
  }

  double get cacheHitRate {
    final int total = cacheHits + cacheMisses;
    return total == 0 ? 0 : cacheHits / total;
  }

  static int? _median(List<int> values) {
    if (values.isEmpty) return null;
    final List<int> sorted = List<int>.of(values)..sort();
    return sorted[sorted.length ~/ 2];
  }

  Map<String, Object?> snapshot() => <String, Object?>{
    'firstFrameMsMedian': _median(_firstFrameMs),
    'playStartMsMedian': _median(_playStartMs),
    'transitionMsMedian': _median(_transitionMs),
    'cacheHitRate': cacheHitRate,
    'downloadsStarted': downloadsStarted,
    'downloadsCompleted': downloadsCompleted,
    'downloadsCancelled': downloadsCancelled,
    'downloadsFailed': downloadsFailed,
    'duplicateRequestsAvoided': duplicateRequestsAvoided,
    'bytesDownloaded': bytesDownloaded,
    'playbackInterruptions': playbackInterruptions,
    'activePlayers': activePlayers,
    'peakActivePlayers': peakActivePlayers,
    'lastCompressedBytes': lastCompressedBytes,
  };

  /// Prints the summary in debug builds.
  void logSummary(String reason) {
    if (!kDebugMode) return;
    debugPrint('[rastro-perf] $reason ${snapshot()}');
  }
}
