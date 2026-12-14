import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../services/rastro/rastro_media_cache_service.dart';
import '../../../shared/widgets/app_icon.dart';

/// Reusable, lifecycle-aware muted looping player for Rastro microvideos.
///
/// Guarantees:
/// - Auto-starts only while [isActive] is true and app is in the foreground.
/// - Loops continuously at original 1.0x forward speed with zero audio.
/// - Presents no transport/playback controls.
/// - Plays from the local Hive/disk cache when available to avoid duplicate
///   downloads.
/// - Immediately disposes the native [VideoPlayerController] when [isActive]
///   becomes false or the widget leaves the tree, keeping memory and battery
///   usage minimal.
class RastroVideoPlayer extends StatefulWidget {
  const RastroVideoPlayer({
    super.key,
    required this.rastroId,
    required this.videoUrl,
    required this.isActive,
    this.isPaused = false,
    this.expiresAt,
    this.fit = BoxFit.cover,
  });

  final String rastroId;
  final String videoUrl;
  final bool isActive;
  final bool isPaused;
  final DateTime? expiresAt;
  final BoxFit fit;

  @override
  State<RastroVideoPlayer> createState() => _RastroVideoPlayerState();
}

class _RastroVideoPlayerState extends State<RastroVideoPlayer>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  int _initGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.isActive) _initPlayer();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final VideoPlayerController? c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      c.pause();
    } else if (state == AppLifecycleState.resumed &&
        widget.isActive &&
        !widget.isPaused) {
      c.play();
    }
  }

  @override
  void didUpdateWidget(RastroVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl ||
        widget.rastroId != oldWidget.rastroId) {
      _disposePlayer();
      if (widget.isActive) _initPlayer();
      return;
    }
    if (widget.isActive && !oldWidget.isActive) {
      _initPlayer();
    } else if (!widget.isActive && oldWidget.isActive) {
      _disposePlayer();
    } else if (widget.isActive && widget.isPaused != oldWidget.isPaused) {
      if (widget.isPaused) {
        _controller?.pause();
      } else {
        _controller?.play();
      }
    }
  }

  Future<void> _initPlayer() async {
    _disposePlayer();
    final int gen = ++_initGeneration;

    final RastroMediaCacheService? cache = _tryCacheService();
    File? cachedFile = cache?.peekCachedFile(
      widget.rastroId,
      expectedUrl: widget.videoUrl,
    );
    cachedFile ??= await cache?.resolveVideoFile(
      rastroId: widget.rastroId,
      videoUrl: widget.videoUrl,
      expiresAt: widget.expiresAt,
    );
    if (!mounted || !widget.isActive || gen != _initGeneration) return;

    VideoPlayerController controller;
    if (cachedFile != null && cachedFile.existsSync()) {
      controller = VideoPlayerController.file(
        cachedFile,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
    } else {
      final Uri? uri = Uri.tryParse(widget.videoUrl);
      if (uri == null || !uri.hasScheme) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      controller = VideoPlayerController.networkUrl(
        uri,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
    }

    _controller = controller;
    try {
      await controller.initialize();
      await controller.setVolume(0);
      await controller.setPlaybackSpeed(1.0);
      await controller.setLooping(true);
      if (!mounted ||
          !widget.isActive ||
          _controller != controller ||
          gen != _initGeneration) {
        await controller.dispose();
        return;
      }
      if (!widget.isPaused) {
        await controller.play();
      }
      setState(() => _failed = false);
    } on Object {
      if (_controller == controller) {
        _controller = null;
      }
      await controller.dispose();
      if (mounted && gen == _initGeneration) {
        setState(() => _failed = true);
      }
    }
  }

  RastroMediaCacheService? _tryCacheService() {
    try {
      return context.services.rastroMediaCache;
    } on Object {
      return null;
    }
  }

  void _disposePlayer() {
    _initGeneration++;
    final VideoPlayerController? c = _controller;
    _controller = null;
    if (c != null) {
      c.dispose();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposePlayer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayerController? c = _controller;
    if (_failed) {
      return const ColoredBox(
        color: BackgroundColors.screen,
        child: Center(
          child: AppIcon(
            AppIcons.warning,
            size: IconSizes.lg,
            color: TextColors.secondary,
          ),
        ),
      );
    }
    if (!widget.isActive || c == null || !c.value.isInitialized) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(
            color: BackgroundColors.brand,
            strokeWidth: Sizes.loaderStroke,
          ),
        ),
      );
    }
    return SizedBox.expand(
      child: FittedBox(
        fit: widget.fit,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
        ),
      ),
    );
  }
}
