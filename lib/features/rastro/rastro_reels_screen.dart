import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/rastro.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/system_bars.dart';
import 'rastro_controller.dart';

/// Signature for injecting a custom video surface in tests.
typedef RastroVideoBuilder =
    Widget Function(
      BuildContext context,
      Rastro rastro,
      bool isActive,
      bool isPaused,
    );

/// Full-screen Reels-style vertical viewer for Rastros.
///
/// Swiping up and down switches between Rastros across the full screen. Each
/// video plays muted in a continuous loop, and only the currently visible
/// Rastro holds an active [VideoPlayerController] to minimize memory usage.
class RastroReelsScreen extends StatefulWidget {
  const RastroReelsScreen({
    super.key,
    required this.initialPlaylist,
    required this.initialIndex,
    this.videoBuilder,
  });

  final List<Rastro> initialPlaylist;
  final int initialIndex;
  final RastroVideoBuilder? videoBuilder;

  @override
  State<RastroReelsScreen> createState() => _RastroReelsScreenState();
}

class _RastroReelsScreenState extends State<RastroReelsScreen> {
  late List<Rastro> _playlist;
  late PageController _pageController;
  late int _currentIndex;
  bool _isPaused = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _playlist = List<Rastro>.of(widget.initialPlaylist);
    _currentIndex = widget.initialIndex.clamp(
      0,
      _playlist.isEmpty ? 0 : _playlist.length - 1,
    );
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _playlist.isEmpty) return;
      context.services.rastros.markSeen(_playlist[_currentIndex].id);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (!mounted) return;
    setState(() {
      _currentIndex = index;
      _isPaused = false;
    });
    if (index >= 0 && index < _playlist.length) {
      context.services.rastros.markSeen(_playlist[index].id);
    }
  }

  Future<void> _confirmDelete(Rastro rastro) async {
    final AppLocalizations l10n = context.l10n;
    final bool confirmed = await showConfirmDialog(
      context,
      title: l10n.rastroDeleteConfirmTitle,
      message: l10n.rastroDeleteConfirmBody,
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      final RastroController controller = context.services.rastros;
      await controller.deleteRastro(rastro);
      if (!mounted) return;
      showCenterToast(context, l10n.rastroDeleted, positive: true);
      setState(() {
        _playlist.removeWhere((Rastro r) => r.id == rastro.id);
        if (_playlist.isNotEmpty) {
          _currentIndex = _currentIndex.clamp(0, _playlist.length - 1);
        }
      });
      if (_playlist.isEmpty) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Formatters fmt = Formatters(
      Localizations.localeOf(context),
      l10n,
      context.services.settings.value.distanceUnit,
    );
    final String? currentUid = context.services.rastros.currentUid;
    final DateTime now = DateTime.now();

    return SystemBars.transparent(
      child: Scaffold(
        key: const ValueKey<String>('rastro-reels-screen'),
        backgroundColor: Colors.black,
        body: _playlist.isEmpty
            ? const SizedBox.shrink()
            : PageView.builder(
                key: const ValueKey<String>('rastro-reels-pager'),
                controller: _pageController,
                scrollDirection: Axis.vertical,
                onPageChanged: _onPageChanged,
                itemCount: _playlist.length,
                itemBuilder: (BuildContext context, int index) {
                  final Rastro rastro = _playlist[index];
                  final bool isActive = index == _currentIndex;
                  final bool isOwn =
                      currentUid != null && rastro.authorUid == currentUid;
                  return GestureDetector(
                    onLongPressStart: (_) => setState(() => _isPaused = true),
                    onLongPressEnd: (_) => setState(() => _isPaused = false),
                    child: Stack(
                      key: ValueKey<String>('rastro-reel-page-${rastro.id}'),
                      fit: StackFit.expand,
                      children: <Widget>[
                        // Full-screen muted looping video surface.
                        if (widget.videoBuilder != null)
                          widget.videoBuilder!(
                            context,
                            rastro,
                            isActive,
                            _isPaused,
                          )
                        else
                          _LoopingMutedVideo(
                            key: ValueKey<String>('rastro-video-${rastro.id}'),
                            videoUrl: rastro.videoUrl,
                            isActive: isActive,
                            isPaused: _isPaused,
                          ),
                        // Top gradient scrim for legibility.
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 140,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: <Color>[
                                    Colors.black.withValues(alpha: 0.72),
                                    Colors.black.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Bottom gradient scrim.
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: 120,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: <Color>[
                                    Colors.black.withValues(alpha: 0.65),
                                    Colors.black.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Header overlay: author info, delete (for own), close.
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              Spacings.lg,
                              Spacings.md,
                              Spacings.lg,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    AppAvatar(
                                      seed: rastro.authorUid,
                                      initials: rastro.authorInitials,
                                      photoUrl: rastro.authorPhotoUrl,
                                      size: Sizes.avatarMd,
                                      ringColor: BackgroundColors.brand,
                                      ringWidth: BorderWidths.regular,
                                    ),
                                    const SizedBox(width: Spacings.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Text(
                                            rastro.authorName,
                                            style: TextStyles.bodyStrong
                                                .copyWith(
                                                  color: TextColors.primary,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${fmt.relative(rastro.createdAt, now)} · ${l10n.rastroExpiresBadge}',
                                            style: TextStyles.caption.copyWith(
                                              color: TextColors.secondary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isOwn) ...<Widget>[
                                      IconButton(
                                        key: const ValueKey<String>(
                                          'rastro-delete-button',
                                        ),
                                        tooltip: l10n.actionDelete,
                                        onPressed: _deleting
                                            ? null
                                            : () => _confirmDelete(rastro),
                                        icon: const AppIcon(
                                          AppIcons.delete,
                                          size: IconSizes.md,
                                          color: TextColors.primary,
                                        ),
                                      ),
                                    ],
                                    IconButton(
                                      key: const ValueKey<String>(
                                        'rastro-close-button',
                                      ),
                                      tooltip: l10n.actionCancel,
                                      onPressed: () =>
                                          Navigator.of(context).pop(),
                                      icon: const AppIcon(
                                        AppIcons.close,
                                        size: IconSizes.md,
                                        color: TextColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                // Bottom place / position indicator.
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: Spacings.lg,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      if (rastro.placeName != null &&
                                          rastro.placeName!.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Spacings.md,
                                            vertical: Spacings.xs,
                                          ),
                                          decoration: BoxDecoration(
                                            color: BackgroundColors.surface
                                                .withValues(alpha: 0.72),
                                            borderRadius: Radii.chip,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              const AppIcon(
                                                AppIcons.place,
                                                size: IconSizes.sm,
                                                color: BackgroundColors.brand,
                                              ),
                                              const SizedBox(
                                                width: Spacings.xs,
                                              ),
                                              Text(
                                                rastro.placeName!,
                                                style: TextStyles.caption
                                                    .copyWith(
                                                      color: TextColors.primary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      const Spacer(),
                                      if (_playlist.length > 1)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Spacings.sm,
                                            vertical: Spacings.xs,
                                          ),
                                          decoration: BoxDecoration(
                                            color: BackgroundColors.surface
                                                .withValues(alpha: 0.6),
                                            borderRadius: Radii.chip,
                                          ),
                                          child: Text(
                                            '${index + 1}/${_playlist.length}',
                                            style: TextStyles.caption.copyWith(
                                              color: TextColors.secondary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Hardware-accelerated muted looping video player that initializes only while
/// active and disposes immediately when scrolled off screen.
class _LoopingMutedVideo extends StatefulWidget {
  const _LoopingMutedVideo({
    super.key,
    required this.videoUrl,
    required this.isActive,
    required this.isPaused,
  });

  final String videoUrl;
  final bool isActive;
  final bool isPaused;

  @override
  State<_LoopingMutedVideo> createState() => _LoopingMutedVideoState();
}

class _LoopingMutedVideoState extends State<_LoopingMutedVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _initPlayer();
    }
  }

  @override
  void didUpdateWidget(_LoopingMutedVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    final Uri? uri = Uri.tryParse(widget.videoUrl);
    if (uri == null || !uri.hasScheme) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    final VideoPlayerController controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setVolume(0);
      await controller.setLooping(true);
      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }
      if (!widget.isPaused) {
        await controller.play();
      }
      setState(() => _failed = false);
    } on Object {
      if (mounted && _controller == controller) {
        setState(() => _failed = true);
      }
    }
  }

  void _disposePlayer() {
    final VideoPlayerController? c = _controller;
    _controller = null;
    if (c != null) {
      c.dispose();
    }
  }

  @override
  void dispose() {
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
    if (c == null || !c.value.isInitialized) {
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
        fit: BoxFit.cover,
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
