import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../services/rastro/rastro_player_pool.dart';

/// Thin (3 px) progress bar at the bottom edge of a Rastro's video.
///
/// It stays empty until the video is really playing, freezes while paused and
/// restarts with each loop. The platform reports the position only a few times
/// per second, so between reports the position is extrapolated with a ticker
/// to keep the bar moving smoothly.
class RastroProgressBar extends StatelessWidget {
  const RastroProgressBar({super.key, required this.rastroId});

  static const double height = 3;

  final String rastroId;

  @override
  Widget build(BuildContext context) {
    final RastroPlayerPool pool = context.services.rastroPlayers;
    return ListenableBuilder(
      listenable: pool,
      builder: (BuildContext context, _) =>
          _Progress(slot: pool.slotFor(rastroId)),
    );
  }
}

class _Progress extends StatefulWidget {
  const _Progress({required this.slot});

  final RastroPlayerSlot? slot;

  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _fraction = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(_onTick);
  VideoPlayerController? _watching;
  Duration _lastPosition = Duration.zero;
  DateTime _lastReportAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(_Progress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watch();
  }

  /// Follows the slot's current controller; the ticker only runs while the
  /// video is playing, so a paused or still-loading Rastro costs no frames.
  void _watch() {
    final VideoPlayerController? next = widget.slot?.controller;
    if (!identical(next, _watching)) {
      _watching?.removeListener(_wake);
      _watching = next;
      _watching?.addListener(_wake);
      _lastPosition = Duration.zero;
    }
    _wake();
  }

  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _ticker.start();
  }

  void _onTick(Duration _) {
    final RastroPlayerSlot? slot = widget.slot;
    final VideoPlayerController? c = slot?.controller;
    if (slot == null || c == null || !slot.started || !c.value.isInitialized) {
      _fraction.value = 0;
      _lastPosition = Duration.zero;
      _ticker.stop();
      return;
    }
    final VideoPlayerValue v = c.value;
    final int totalMs = v.duration.inMilliseconds;
    if (totalMs <= 0) {
      _ticker.stop();
      return;
    }
    final DateTime now = DateTime.now();
    if (v.position != _lastPosition) {
      _lastPosition = v.position;
      _lastReportAt = now;
    }
    final int elapsedMs = v.isPlaying
        ? now.difference(_lastReportAt).inMilliseconds
        : 0;
    final double f = (_lastPosition.inMilliseconds + elapsedMs) / totalMs;
    _fraction.value = f.clamp(0.0, 1.0);
    // Paused: the value is final until the controller reports again.
    if (!v.isPlaying) _ticker.stop();
  }

  @override
  void dispose() {
    _watching?.removeListener(_wake);
    _ticker.dispose();
    _fraction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    key: const ValueKey<String>('rastro-progress-bar'),
    height: RastroProgressBar.height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(RastroProgressBar.height / 2),
      child: ValueListenableBuilder<double>(
        valueListenable: _fraction,
        builder: (BuildContext context, double value, _) => Stack(
          children: <Widget>[
            Positioned.fill(
              child: ColoredBox(color: Colors.white.withValues(alpha: 0.25)),
            ),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value,
                child: const ColoredBox(color: BackgroundColors.brand),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
