import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../app/app_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/rastro.dart';
import '../../../services/rastro/rastro_media_cache_service.dart';
import '../../../services/rastro/rastro_player_pool.dart';
import '../../../shared/widgets/glass_surface.dart';

/// Video surface of one Rastro: no controls, no loading indicator.
///
/// Three stacked layers keep the transition invisible:
/// 1. black background;
/// 2. the first-frame thumbnail (from the local cache), shown immediately;
/// 3. the video, drawn above the thumbnail only once frames are really being
///    presented, with the same `BoxFit.contain` box as the thumbnail, so there
///    is no flash, black frame or change of proportion.
///
/// The player itself comes from the shared [RastroPlayerPool]; this widget
/// never downloads or initialises anything on its own. If the file could not
/// be obtained it shows a discreet message with a "try again" action.
class RastroVideoPlayer extends StatelessWidget {
  const RastroVideoPlayer({
    super.key,
    required this.rastro,
    required this.isActive,
  });

  final Rastro rastro;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final RastroMediaCacheService cache = context.services.rastroMediaCache;
    final RastroPlayerPool pool = context.services.rastroPlayers;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[pool, cache]),
      builder: (BuildContext context, _) {
        final RastroPlayerSlot? slot = pool.slotFor(rastro.id);
        final File? thumb = cache.peekThumbnail(rastro);
        final VideoPlayerController? controller = slot?.controller;
        final bool videoReady =
            slot != null && slot.isReady && controller != null;
        // With a thumbnail the video waits until frames are presented; without
        // one the first decoded frame is the earliest thing worth showing.
        final bool showVideo = videoReady && (slot.started || thumb == null);
        final bool failed =
            isActive &&
            !videoReady &&
            (slot?.status == RastroSlotStatus.failed ||
                (slot == null && cache.isFailed(rastro.id)) ||
                cache.isFailed(rastro.id));

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const ColoredBox(color: Colors.black),
            if (thumb != null)
              Image.file(
                thumb,
                key: ValueKey<String>('rastro-thumb-${rastro.id}'),
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.low,
              ),
            if (showVideo)
              FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            if (failed)
              Align(
                alignment: Alignment.center,
                child: _UnavailableNotice(
                  onRetry: () {
                    if (slot != null) {
                      pool.retry(rastro);
                    } else {
                      cache.retry(rastro);
                    }
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Discreet message shown only after the controlled retries were exhausted.
class _UnavailableNotice extends StatelessWidget {
  const _UnavailableNotice({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    // Same frosted glass as the main navigation bar.
    return Padding(
      key: const ValueKey<String>('rastro-unavailable'),
      padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
      child: GlassSurface(
        borderRadius: Radii.chip,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacings.md,
            vertical: Spacings.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  l10n.rastroVideoUnavailable,
                  style: TextStyles.caption.copyWith(
                    color: TextColors.secondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: Spacings.sm),
              GestureDetector(
                key: const ValueKey<String>('rastro-unavailable-retry'),
                behavior: HitTestBehavior.opaque,
                onTap: onRetry,
                child: Text(
                  l10n.actionRetry,
                  style: TextStyles.caption.copyWith(
                    color: BackgroundColors.brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
