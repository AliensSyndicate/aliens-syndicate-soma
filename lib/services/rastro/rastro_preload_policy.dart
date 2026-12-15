import 'package:flutter/foundation.dart';

enum RastroNetworkQuality { good, degraded, poor }

/// Centraliza janela de pré-carregamento, downloads simultâneos, players prontos e limite de cache.
@immutable
class RastroPreloadPolicy {
  const RastroPreloadPolicy({
    required this.windowAhead,
    required this.maxConcurrentDownloads,
    required this.playersAhead,
  });

  final int windowAhead;

  final int maxConcurrentDownloads;

  final int playersAhead;

  static const int keepBehind = 5;

  static const int protectedAhead = 3;

  static const int cacheBudgetBytes = 100 * 1024 * 1024;

  static const RastroPreloadPolicy normal = RastroPreloadPolicy(
    windowAhead: 20,
    maxConcurrentDownloads: 3,
    playersAhead: 3,
  );

  static const RastroPreloadPolicy degraded = RastroPreloadPolicy(
    windowAhead: 6,
    maxConcurrentDownloads: 2,
    playersAhead: 2,
  );

  static const RastroPreloadPolicy poor = RastroPreloadPolicy(
    windowAhead: 3,
    maxConcurrentDownloads: 1,
    playersAhead: 1,
  );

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

/// Estima a qualidade da rede passivamente pelos downloads reais (sem tráfego extra).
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

  set dataSaver(bool value) {
    if (_dataSaver == value) return;
    _dataSaver = value;
    notifyListeners();
  }

  /// Arquivos muito pequenos são ignorados porque o tempo reflete handshake, não banda.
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
