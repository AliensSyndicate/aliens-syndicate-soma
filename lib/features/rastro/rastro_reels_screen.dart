import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/app_scope.dart';
import '../../app/app_services.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/rastro.dart';
import '../../domain/rastro/rastro_rules.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/glass_surface.dart';
import '../../shared/widgets/system_bars.dart';
import '../../services/rastro/rastro_player_pool.dart';
import '../../services/rastro/rastro_preload_coordinator.dart';
import '../feed/check_in_feed_item.dart';
import '../feed/widgets/check_in_comments_sheet.dart';
import '../feed/widgets/reaction_picker.dart';
import 'rastro_controller.dart';
import 'widgets/rastro_progress_bar.dart';
import 'widgets/rastro_video_player.dart';

/// Signature for injecting a custom video surface in tests.
typedef RastroVideoBuilder = Widget Function(
  BuildContext context,
  Rastro rastro,
  bool isActive,
  bool isPaused,
);

/// Full-screen viewer for Rastros.
///
/// Layout: the 9:16 video is aligned to the top of the safe area and any
/// leftover space is plain black at the bottom; the system bars are black with
/// light icons. The only thing at the top is a fixed back button over the
/// video. Over the video's bottom edge: the author, time and place on the left
/// and, stacked vertically on the right, reaction, comment and options.
/// Swiping up and down switches between Rastros. Players and files come from
/// the shared [RastroPlayerPool] and media cache, which prepare the next
/// Rastros before they are requested.
class RastroReelsScreen extends StatefulWidget {
  const RastroReelsScreen({
    super.key,
    required this.initialPlaylist,
    required this.initialIndex,
    this.videoBuilder,
    this.checkInFor,
    this.reactionFor,
    this.onReact,
  });

  final List<Rastro> initialPlaylist;
  final int initialIndex;
  final RastroVideoBuilder? videoBuilder;

  /// The check-in tied to a Rastro, if any. Reactions and comments reuse the
  /// check-in's; a Rastro without a card gets the equivalent item built from
  /// itself ([CheckInFeedItem.fromRastro]), so every Rastro can be reacted to
  /// and commented.
  final CheckInFeedItem? Function(Rastro rastro)? checkInFor;

  /// Current reaction of the signed-in person on a check-in.
  final CheckInReaction? Function(CheckInFeedItem item)? reactionFor;

  /// Called when the signed-in person picks (or clears) a reaction.
  final void Function(CheckInFeedItem item, CheckInReaction? reaction)? onReact;

  @override
  State<RastroReelsScreen> createState() => _RastroReelsScreenState();
}

class _RastroReelsScreenState extends State<RastroReelsScreen> {
  /// Same in every language.
  static const String _logoAsset = 'assets/images/rastro.svg';
  static const double _logoHeight = 26;

  late List<Rastro> _playlist;
  late PageController _pageController;
  late int _currentIndex;
  bool _isPaused = false;
  bool _deleting = false;
  RastroPlayerPool? _pool;
  RastroPreloadCoordinator? _preload;
  final Map<String, GlobalKey> _reactKeys = <String, GlobalKey>{};
  final Map<String, CheckInReaction?> _reactions = <String, CheckInReaction?>{};
  OverlayEntry? _pickerEntry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pool ??= context.services.rastroPlayers;
    _preload ??= context.services.rastroPreload;
  }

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
    // Before the first frame: the player pool and the download window already
    // know which Rastro is selected, so the first page can show its thumbnail
    // (or its decoded first frame) right away.
    _syncPlayback(_currentIndex);
  }

  /// Tells the shared services which Rastro is selected so they re-prioritise
  /// downloads and prepare the next players.
  void _syncPlayback(int index) {
    if (widget.videoBuilder != null || _playlist.isEmpty) return;
    // initState runs before didChangeDependencies: read without subscribing.
    final AppServices? services = _pool == null
        ? context.getInheritedWidgetOfExactType<AppScope>()?.services
        : null;
    _pool ??= services?.rastroPlayers;
    _preload ??= services?.rastroPreload;
    _preload?.focus(playlist: _playlist, index: index);
    _pool?.update(_playlist, index);
  }

  @override
  void dispose() {
    _closePicker();
    _pageController.dispose();
    _pool?.release();
    _preload?.release();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (!mounted) return;
    _closePicker();
    setState(() {
      _currentIndex = index;
      _isPaused = false;
    });
    _pool?.setPaused(false);
    if (index >= 0 && index < _playlist.length) {
      context.services.rastros.markSeen(_playlist[index].id);
      _syncPlayback(index);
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
      _syncPlayback(_currentIndex);
      if (_playlist.isEmpty) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  // -- Reactions, comments, options -----------------------------------------

  void _closePicker() {
    _pickerEntry?.remove();
    _pickerEntry = null;
  }

  CheckInReaction? _reactionOf(CheckInFeedItem item) =>
      _reactions.containsKey(item.id)
      ? _reactions[item.id]
      : widget.reactionFor?.call(item);

  void _toggleReactionPicker(CheckInFeedItem item) {
    if (_pickerEntry != null) {
      _closePicker();
      return;
    }
    final OverlayState overlay = Overlay.of(context);
    final OverlayEntry? entry = buildReactionPickerEntry(
      context,
      anchorKey: _reactKeys.putIfAbsent(item.id, GlobalKey.new),
      itemId: item.id,
      selected: _reactionOf(item),
      onClose: _closePicker,
      onSelect: (CheckInReaction? next) {
        _closePicker();
        setState(() => _reactions[item.id] = next);
        widget.onReact?.call(item, next);
      },
    );
    if (entry == null) return;
    _pickerEntry = entry;
    overlay.insert(entry);
  }

  void _openComments(CheckInFeedItem item) {
    final AppServices services = context.services;
    showCheckInCommentsSheet(
      context,
      item: item,
      circles: services.circles,
      fmt: Formatters(
        Localizations.localeOf(context),
        context.l10n,
        services.settings.value.distanceUnit,
      ),
    );
  }

  Future<void> _openOptions(Rastro rastro, bool isOwn) async {
    final AppLocalizations l10n = context.l10n;
    final String? action = await showAppBottomSheet<String>(
      context,
      builder: (BuildContext ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (rastro.coordinate != null)
            AppListTile(
              key: const ValueKey<String>('rastro-option-route'),
              leadingIcon: AppIcons.directions,
              title: l10n.feedRoute,
              showDivider: isOwn,
              onTap: () => Navigator.of(ctx).pop('route'),
            ),
          if (isOwn)
            AppListTile(
              key: const ValueKey<String>('rastro-option-delete'),
              leadingIcon: AppIcons.delete,
              leadingIconColor: TextColors.danger,
              title: l10n.actionDelete,
              titleColor: TextColors.danger,
              showDivider: false,
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    final GeoCoordinate? place = rastro.coordinate;
    if (action == 'route' && place != null) {
      await context.services.backends.actions.openDirections(place);
    } else if (action == 'delete') {
      await _confirmDelete(rastro);
    }
  }

  // -- Layout ---------------------------------------------------------------

  Widget _buildPage(
    BuildContext context,
    int index,
    Formatters fmt,
    String? currentUid,
    DateTime now,
  ) {
    final AppLocalizations l10n = context.l10n;
    final Rastro rastro = _playlist[index];
    final bool isActive = index == _currentIndex;
    final bool isOwn = currentUid != null && rastro.authorUid == currentUid;
    final CheckInFeedItem checkIn =
        widget.checkInFor?.call(rastro) ?? CheckInFeedItem.fromRastro(rastro);

    // The 9:16 video sits at the top; whatever height is left stays black.
    return GestureDetector(
      onLongPressStart: (_) {
        setState(() => _isPaused = true);
        _pool?.setPaused(true);
      },
      onLongPressEnd: (_) {
        setState(() => _isPaused = false);
        _pool?.setPaused(false);
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: AspectRatio(
          aspectRatio: RastroRules.aspectRatio,
          child: Stack(
            key: ValueKey<String>('rastro-reel-page-${rastro.id}'),
            fit: StackFit.expand,
            children: <Widget>[
              if (widget.videoBuilder != null)
                widget.videoBuilder!(context, rastro, isActive, _isPaused)
              else
                RastroVideoPlayer(
                  key: ValueKey<String>('rastro-video-${rastro.id}'),
                  rastro: rastro,
                  isActive: isActive,
                ),
              // Scrims keep the back button and the bottom info legible.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 96,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.black.withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 200,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: <Color>[
                          Colors.black.withValues(alpha: 0.7),
                          Colors.black.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Bottom: the data bar spans the whole width (who, when and
              // where, bottom-left) and the vertical actions sit right above
              // it, on the right.
              Positioned(
                left: Spacings.lg,
                right: Spacings.lg,
                bottom: Spacings.lg,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        key: ValueKey<String>('rastro-actions-${rastro.id}'),
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ...<Widget>[
                            KeyedSubtree(
                              key: _reactKeys.putIfAbsent(
                                checkIn.id,
                                GlobalKey.new,
                              ),
                              child: _RoundAction(
                                key: const ValueKey<String>(
                                  'rastro-react-button',
                                ),
                                icon: AppIcons.react,
                                emoji: _reactionOf(checkIn)?.emoji,
                                tooltip: l10n.feedReact,
                                onTap: () => _toggleReactionPicker(checkIn),
                              ),
                            ),
                            const SizedBox(height: Spacings.md),
                            _RoundAction(
                              key: const ValueKey<String>(
                                'rastro-comment-button',
                              ),
                              icon: AppIcons.comment,
                              tooltip: l10n.feedComment,
                              onTap: () => _openComments(checkIn),
                            ),
                            const SizedBox(height: Spacings.md),
                          ],
                          // Options exist only for the author of the Rastro.
                          if (isOwn)
                            _RoundAction(
                              key: const ValueKey<String>(
                                'rastro-options-button',
                              ),
                              icon: AppIcons.options,
                              tooltip: l10n.rastroOptions,
                              onTap: _deleting
                                  ? null
                                  : () => _openOptions(rastro, isOwn),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Spacings.md),
                    Column(
                      key: ValueKey<String>('rastro-info-${rastro.id}'),
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    rastro.authorName,
                                    style: TextStyles.bodyStrong.copyWith(
                                      color: TextColors.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    fmt.relative(rastro.createdAt, now),
                                    style: TextStyles.caption.copyWith(
                                      color: TextColors.secondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (rastro.placeName != null &&
                            rastro.placeName!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: Spacings.sm),
                          GlassSurface(
                            borderRadius: Radii.chip,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Spacings.md,
                                vertical: Spacings.xs,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const AppIcon(
                                    AppIcons.tabFeed,
                                    size: IconSizes.sm,
                                    color: BackgroundColors.brand,
                                  ),
                                  const SizedBox(width: Spacings.xs),
                                  Flexible(
                                    child: Text(
                                      rastro.placeName!,
                                      style: TextStyles.caption.copyWith(
                                        color: TextColors.primary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // End of the content: 3 px progress of the playing video.
              if (isActive)
                Positioned(
                  left: Spacings.lg,
                  right: Spacings.lg,
                  bottom: 0,
                  child: RastroProgressBar(rastroId: rastro.id),
                ),
            ],
          ),
        ),
      ),
    );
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

    // Same system-bar treatment as the Rastro recorder: black bars with light
    // icons, never immersive, and everything kept inside the safe area so the
    // video can not run under the bars (also on edge-to-edge Android).
    return SystemBars(
      color: Colors.black,
      child: Scaffold(
        key: const ValueKey<String>('rastro-reels-screen'),
        backgroundColor: Colors.black,
        body: SafeArea(
          child: _playlist.isEmpty
              ? const SizedBox.shrink()
              : Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: PageView.builder(
                        key: const ValueKey<String>('rastro-reels-pager'),
                        controller: _pageController,
                        scrollDirection: Axis.vertical,
                        onPageChanged: _onPageChanged,
                        itemCount: _playlist.length,
                        itemBuilder: (BuildContext context, int index) =>
                            _buildPage(context, index, fmt, currentUid, now),
                      ),
                    ),
                    // The only elements at the top: a fixed back button and the
                    // title. "Rastro" is the feature's name and is not translated.
                    Positioned(
                      top: Spacings.sm,
                      left: Spacings.sm,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _RoundAction(
                            key: const ValueKey<String>('rastro-back-button'),
                            icon: AppIcons.back,
                            tooltip: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 20),
                          // The word "Rastro" is a brand mark: the same artwork in
                          // every language.
                          SvgPicture.asset(
                            _logoAsset,
                            key: const ValueKey<String>('rastro-title'),
                            height: _logoHeight,
                            semanticsLabel: 'Rastro',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Round translucent button used over the video.
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    super.key,
    required this.icon,
    required this.tooltip,
    this.emoji,
    this.onTap,
  });

  static const double _size = 44;
  static final ShapeBorder _shape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(Radii.navButton),
  );

  final AppIconData icon;
  final String tooltip;
  final String? emoji;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: Tooltip(
      message: tooltip,
      // Same frosted glass as the main navigation bar (blur + tint + sheen,
      // squircle outline).
      child: GlassSurface(
        shape: _shape,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: _shape,
            onTap: onTap,
            child: SizedBox(
              width: _size,
              height: _size,
              child: Center(
                child: emoji != null
                    ? Text(emoji!, style: const TextStyle(fontSize: 20))
                    : AppIcon(
                        icon,
                        size: IconSizes.md,
                        color: TextColors.primary,
                      ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
