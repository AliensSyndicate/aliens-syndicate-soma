import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/geo.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../check_in_feed_item.dart';

/// Borderless frosted-glass card representing one check-in in the vertical feed.
class CheckInFeedCard extends StatefulWidget {
  const CheckInFeedCard({
    super.key,
    required this.item,
    required this.fmt,
    required this.now,
    this.userLocation,
    this.currentUid,
    this.myReaction,
    this.onSelectReaction,
    this.onComment,
    this.onRoute,
    this.onOpenRastro,
  });

  final CheckInFeedItem item;
  final Formatters fmt;
  final DateTime now;
  final GeoCoordinate? userLocation;
  final String? currentUid;
  final CheckInReaction? myReaction;
  final ValueChanged<CheckInReaction?>? onSelectReaction;
  final VoidCallback? onComment;
  final VoidCallback? onRoute;
  final VoidCallback? onOpenRastro;

  @override
  State<CheckInFeedCard> createState() => _CheckInFeedCardState();
}

class _CheckInFeedCardState extends State<CheckInFeedCard> {
  final GlobalKey _reactButtonKey = GlobalKey();
  OverlayEntry? _pickerEntry;

  bool get _hasPhoto =>
      widget.item.photoUrl != null && widget.item.photoUrl!.startsWith('http');

  bool get _hasRastro =>
      widget.item.rastroVideoUrl != null &&
      widget.item.rastroVideoUrl!.trim().isNotEmpty;

  @override
  void dispose() {
    _closePicker();
    super.dispose();
  }

  void _closePicker() {
    _pickerEntry?.remove();
    _pickerEntry = null;
  }

  void _togglePicker() {
    if (_pickerEntry != null) {
      _closePicker();
      return;
    }
    final RenderBox? button =
        _reactButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (button == null || !button.hasSize) return;
    final OverlayState overlay = Overlay.of(context);
    final Size screen = MediaQuery.sizeOf(context);
    final Offset buttonPos = button.localToGlobal(Offset.zero);
    const double pickerWidth = 264;
    const double pickerHeight = 48;
    final double left = (buttonPos.dx + button.size.width / 2 - pickerWidth / 2)
        .clamp(Spacings.lg, screen.width - pickerWidth - Spacings.lg);
    final double top = (buttonPos.dy - pickerHeight - Spacings.sm).clamp(
      MediaQuery.paddingOf(context).top + Spacings.sm,
      screen.height - pickerHeight - Spacings.lg,
    );

    _pickerEntry = OverlayEntry(
      builder: (BuildContext context) => Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closePicker,
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: pickerWidth,
            height: pickerHeight,
            child: Material(
              type: MaterialType.transparency,
              child: GlassSurface(
                key: ValueKey<String>('reaction-picker-${widget.item.id}'),
                borderRadius: Radii.chip,
                color: Glass.sheetTint,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    for (final CheckInReaction reaction
                        in CheckInReaction.values)
                      _ReactionOption(
                        key: ValueKey<String>(
                          'reaction-option-${widget.item.id}-${reaction.name}',
                        ),
                        reaction: reaction,
                        selected: widget.myReaction == reaction,
                        onTap: () {
                          final CheckInReaction? next =
                              widget.myReaction == reaction ? null : reaction;
                          _closePicker();
                          widget.onSelectReaction?.call(next);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(_pickerEntry!);
  }

  /// Combines stored reactions with the signed-in person's local reaction so
  /// the summary updates immediately.
  Map<String, CheckInReaction> _effectiveReactions() {
    final Map<String, CheckInReaction> map = Map<String, CheckInReaction>.of(
      widget.item.reactions,
    );
    final String? uid = widget.currentUid;
    if (uid != null) {
      if (widget.myReaction != null) {
        map[uid] = widget.myReaction!;
      } else {
        map.remove(uid);
      }
    }
    return map;
  }

  /// Distinct reaction emojis ordered with the user's own reaction first (up to
  /// 3 shown in the summary line, Facebook-style).
  List<CheckInReaction> _topReactions(Map<String, CheckInReaction> reactions) {
    final Map<CheckInReaction, int> counts = <CheckInReaction, int>{};
    for (final CheckInReaction r in reactions.values) {
      counts[r] = (counts[r] ?? 0) + 1;
    }
    final List<CheckInReaction> ordered = counts.keys.toList()
      ..sort((CheckInReaction a, CheckInReaction b) {
        if (a == widget.myReaction) return -1;
        if (b == widget.myReaction) return 1;
        return counts[b]!.compareTo(counts[a]!);
      });
    return ordered.take(3).toList();
  }

  String _summaryText(
    AppLocalizations l10n,
    Map<String, CheckInReaction> reactions,
  ) {
    final bool hasMe =
        widget.currentUid != null && reactions.containsKey(widget.currentUid);
    final int others = reactions.length - (hasMe ? 1 : 0);
    if (hasMe && others == 0) return l10n.feedReactionYou;
    if (hasMe && others > 0) return l10n.feedReactionYouAndOthers(others);
    return l10n.feedReactionOthers(others);
  }

  String? _locationSubtitle(AppLocalizations l10n) {
    final List<String> parts = <String>[];
    final String? address = widget.item.address?.trim();
    if (address != null && address.isNotEmpty) {
      parts.add(address);
    }
    final GeoCoordinate? me = widget.userLocation;
    if (me != null) {
      final double meters = me.distanceTo(widget.item.coordinate);
      parts.add(l10n.feedDistanceFromYou(widget.fmt.distance(meters)));
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CheckInFeedItem item = widget.item;
    final List<String> groups = item.resolvedGroupNames;
    final bool hasMessage =
        item.message != null && item.message!.trim().isNotEmpty;
    final String? locationSubtitle = _locationSubtitle(l10n);
    final Map<String, CheckInReaction> reactions = _effectiveReactions();
    final List<CheckInReaction> topReactions = _topReactions(reactions);

    return GlassSurface(
      borderRadius: Radii.sheet,
      color: Glass.sheetTint,
      child: Padding(
        padding: const EdgeInsets.all(Spacings.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header: avatar, author name, zero/one/more groups + relative time.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                AppAvatar(
                  seed: item.authorUid,
                  initials: item.authorInitials,
                  photoUrl: item.authorPhotoUrl,
                  size: Sizes.avatarMd,
                ),
                const SizedBox(width: Spacings.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.authorName,
                        style: TextStyles.bodyStrong,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: Spacings.xxs),
                      Wrap(
                        spacing: Spacings.xs,
                        runSpacing: Spacings.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          for (final String group in groups)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Spacings.sm,
                                vertical: Spacings.xxxs,
                              ),
                              decoration: const BoxDecoration(
                                color: BackgroundColors.chip,
                                borderRadius: Radii.chip,
                              ),
                              child: Text(
                                group,
                                style: TextStyles.caption.copyWith(
                                  color: TextColors.secondary,
                                ),
                              ),
                            ),
                          Text(
                            widget.fmt.relative(item.createdAt, widget.now),
                            style: TextStyles.footnote.copyWith(
                              color: TextColors.tertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacings.md),
            // Dark inner location card: check-in icon, place name, city +
            // distance from the user, and navigation arrow on the right.
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey<String>('checkin-location-card-${item.id}'),
                onTap: widget.onRoute,
                borderRadius: Radii.dialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Spacings.md,
                    vertical: Spacings.md,
                  ),
                  decoration: const BoxDecoration(
                    color: Glass.navSelected,
                    borderRadius: Radii.dialog,
                  ),
                  child: Row(
                    children: <Widget>[
                      const AppIcon(
                        AppIcons.tabFeed,
                        size: IconSizes.md,
                        color: TextColors.inverse,
                      ),
                      const SizedBox(width: Spacings.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              item.placeName,
                              style: TextStyles.bodyStrong.copyWith(
                                color: TextColors.inverse,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (locationSubtitle != null) ...<Widget>[
                              const SizedBox(height: Spacings.xxxs),
                              Text(
                                locationSubtitle,
                                style: TextStyles.footnote.copyWith(
                                  color: TextColors.secondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: Spacings.sm),
                      const AppIcon(
                        AppIcons.directions,
                        size: IconSizes.sm,
                        color: TextColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasMessage || _hasPhoto) ...<Widget>[
              const SizedBox(height: Spacings.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (hasMessage)
                    Expanded(
                      child: Text(
                        item.message!,
                        style: TextStyles.body.copyWith(
                          color: TextColors.secondary,
                        ),
                      ),
                    ),
                  if (_hasPhoto) ...<Widget>[
                    if (hasMessage) const SizedBox(width: Spacings.md),
                    ClipRRect(
                      borderRadius: Radii.card,
                      child: Image.network(
                        item.photoUrl!,
                        width: 72,
                        height: 54,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (reactions.isNotEmpty || item.commentCount > 0) ...<Widget>[
              const SizedBox(height: Spacings.md),
              Row(
                key: ValueKey<String>('checkin-meta-row-${item.id}'),
                children: <Widget>[
                  Expanded(
                    child: reactions.isEmpty
                        ? const SizedBox.shrink()
                        : Row(
                            key: ValueKey<String>(
                              'checkin-reactions-summary-${item.id}',
                            ),
                            children: <Widget>[
                              Text(
                                topReactions
                                    .map((CheckInReaction r) => r.emoji)
                                    .join(),
                                style: const TextStyle(
                                  fontSize: FontSizes.caption,
                                ),
                              ),
                              const SizedBox(width: Spacings.xxs),
                              Expanded(
                                child: Text(
                                  _summaryText(l10n, reactions),
                                  style: TextStyles.caption.copyWith(
                                    color: TextColors.secondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (item.commentCount > 0) ...<Widget>[
                    const SizedBox(width: Spacings.sm),
                    Text(
                      l10n.feedCommentsCount(item.commentCount),
                      key: ValueKey<String>(
                        'checkin-comments-count-${item.id}',
                      ),
                      style: TextStyles.caption.copyWith(
                        color: TextColors.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: Spacings.md),
            // Compact borderless icon-only buttons: React, Comment.
            Row(
              children: <Widget>[
                KeyedSubtree(
                  key: _reactButtonKey,
                  child: _ActionButton(
                    key: ValueKey<String>('checkin-react-${item.id}'),
                    icon: AppIcons.react,
                    emoji: widget.myReaction?.emoji,
                    highlighted: widget.myReaction != null,
                    tooltip: l10n.feedReact,
                    onTap: _togglePicker,
                  ),
                ),
                const SizedBox(width: Spacings.xs),
                _ActionButton(
                  key: ValueKey<String>('checkin-comment-${item.id}'),
                  icon: AppIcons.comment,
                  tooltip: l10n.feedComment,
                  onTap: widget.onComment,
                ),
                if (_hasRastro) ...<Widget>[
                  const SizedBox(width: Spacings.xs),
                  _ActionButton(
                    key: ValueKey<String>('checkin-rastro-${item.id}'),
                    icon: AppIcons.rastro,
                    tooltip: l10n.feedOpenRastro,
                    onTap: widget.onOpenRastro,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionOption extends StatelessWidget {
  const _ReactionOption({
    super.key,
    required this.reaction,
    required this.selected,
    required this.onTap,
  });

  final CheckInReaction reaction;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: selected ? Glass.selected : Colors.transparent,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(reaction.emoji, style: const TextStyle(fontSize: 22)),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.emoji,
    this.highlighted = false,
    this.onTap,
  });

  static const double _width = 40;
  static const double _height = 30;
  static const double _iconSize = 16;

  final AppIconData icon;
  final String tooltip;
  final String? emoji;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: Radii.chip,
          child: Container(
            width: _width,
            height: _height,
            decoration: BoxDecoration(
              color: highlighted ? Glass.selected : BackgroundColors.chip,
              borderRadius: Radii.chip,
            ),
            child: Center(
              child: emoji != null
                  ? Text(emoji!, style: const TextStyle(fontSize: 15))
                  : AppIcon(
                      icon,
                      size: _iconSize,
                      color: TextColors.primary,
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Borderless frosted-glass placeholder card shown when there are no check-ins yet.
class CheckInEmptyCard extends StatelessWidget {
  const CheckInEmptyCard({super.key});

  @override
  Widget build(BuildContext context) => GlassSurface(
    key: const ValueKey<String>('feed-empty-card'),
    borderRadius: Radii.sheet,
    color: Glass.sheetTint,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacings.xl,
        vertical: Spacings.xl,
      ),
      child: Row(
        children: <Widget>[
          const AppIcon(
            AppIcons.tabFeed,
            size: IconSizes.lg,
            color: TextColors.secondary,
          ),
          const SizedBox(width: Spacings.md),
          Expanded(
            child: Text(
              context.l10n.feedEmptyTitle,
              style: TextStyles.body.copyWith(color: TextColors.secondary),
            ),
          ),
        ],
      ),
    ),
  );
}
