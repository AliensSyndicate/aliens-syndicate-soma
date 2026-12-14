import 'package:flutter/foundation.dart';

/// Quality of the network as observed from real Rastro downloads.
enum RastroNetworkQuality { good, degraded, poor }

/// How aggressively Rastros are downloaded and decoded ahead of time.
///
/// Every number the pre-loading layer uses lives here, so a single place
/// decides the window size, the number of parallel downloads, the number of
/// prepared players and the cache budget.
@immutable
class RastroPreloadPolicy {
  const RastroPreloadPolicy({
    required this.windowAhead,
    required this.maxConcurrentDownloads,
    required this.playersAhead,
  });

  /// Next Rastros (after the selected one) kept downloaded.
  final int windowAhead;

  /// Downloads running at the same time.
  final int maxConcurrentDownloads;

  /// Next players kept initialised, ready to show their first frame.
  final int playersAhead;

  /// Previous Rastros kept in the cache for backwards navigation.
  static const int keepBehind = 5;

  /// Next Rastros protected from eviction (immediate navigation).
  static const int protectedAhead = 3;

  /// Initial cache budget (videos + thumbnails).
  static const int cacheBudgetBytes = 100 * 1024 * 1024;

  /// Normal conditions.
  static const RastroPreloadPolicy normal = RastroPreloadPolicy(
    windowAhead: 20,
    maxConcurrentDownloads: 3,
    playersAhead: 3,
  );

  /// Slow or unstable connection: fewer downloads, selected + next first.
  static const RastroPreloadPolicy degraded = RastroPreloadPolicy(
    windowAhead: 6,
    maxConcurrentDownloads: 2,
    playersAhead: 2,
  );

  /// Very poor connection or data saver: selected + the next few only.
  static const RastroPreloadPolicy poor = RastroPreloadPolicy(
    windowAhead: 3,
    maxConcurrentDownloads: 1,
    playersAhead: 1,
  );

  /// Device under memory pressure: a single prepared player.
  RastroPreloadPolicy withMemoryPressure() => RastroPreloadPolicy(
    windowAhead: windowAhead,
    maxConcurrentDownloads: maxConcurrentDownloads,
    playersAhead: 1,
  );

  static RastroPreloadPolicy forQuality(
    RastroNetworkQuality quality, {
    bool dataSaver = false,
  }) {
    if (dataSaver) return poor;
    switch (quality) {
      case RastroNetworkQuality.good:
        return normal;
      case RastroNetworkQuality.degraded:
        return degraded;
      case RastroNetworkQuality.poor:
        return poor;
    }
  }
}

/// Estimates network quality from the downloads the app already performs (no
/// extra probing traffic and no extra dependency).
///
/// A smoothed throughput estimate and a streak of failures decide between
/// [RastroNetworkQuality.good], [degraded] and [poor]. Quality recovers by
/// itself as soon as fast downloads succeed again.
class RastroNetworkMonitor extends ChangeNotifier {
  RastroNetworkMonitor({
    this.degradedBytesPerSecond = 250 * 1024,
    this.poorBytesPerSecond = 60 * 1024,
  });

  final double degradedBytesPerSecond;
  final double poorBytesPerSecond;

  static const double _smoothing = 0.4;
  static const int _minSampleBytes = 24 * 1024;

  double? _bytesPerSecond;
  int _failureStreak = 0;
  bool _dataSaver = false;
  RastroNetworkQuality _quality = RastroNetworkQuality.good;

  RastroNetworkQuality get quality => _quality;
  double? get bytesPerSecond => _bytesPerSecond;
  bool get dataSaver => _dataSaver;

  RastroPreloadPolicy get policy =>
      RastroPreloadPolicy.forQuality(_quality, dataSaver: _dataSaver);

  /// Data saver requested by the user or the platform.
  set dataSaver(bool value) {
    if (_dataSaver == value) return;
    _dataSaver = value;
    notifyListeners();
  }

  /// Records a finished download. Tiny files are ignored: their timing is
  /// dominated by connection setup, not throughput.
  void recordSuccess({required int bytes, required Duration elapsed}) {
    _failureStreak = 0;
    if (bytes >= _minSampleBytes && elapsed.inMilliseconds > 0) {
      final double sample = bytes / (elapsed.inMilliseconds / 1000.0);
      final double? previous = _bytesPerSecond;
      _bytesPerSecond = previous == null
          ? sample
          : previous * (1 - _smoothing) + sample * _smoothing;
    }
    _recompute();
  }

  void recordFailure() {
    _failureStreak++;
    _recompute();
  }

  void _recompute() {
    final double? speed = _bytesPerSecond;
    RastroNetworkQuality next = RastroNetworkQuality.good;
    if (_failureStreak >= 3 || (speed != null && speed < poorBytesPerSecond)) {
      next = RastroNetworkQuality.poor;
    } else if (_failureStreak >= 1 ||
        (speed != null && speed < degradedBytesPerSecond)) {
      next = RastroNetworkQuality.degraded;
    }
    if (next == _quality) return;
    _quality = next;
    notifyListeners();
  }
}
