import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/event_comment.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/glass_surface.dart';
import '../../../shared/widgets/map_markers.dart';
import '../../../shared/widgets/spring_motion.dart';
import '../../circles/circle_controller.dart';
import '../check_in_feed_item.dart';

Future<void> showCheckInCommentsSheet(
  BuildContext context, {
  required CheckInFeedItem item,
  required CircleController circles,
  required Formatters fmt,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.scrim.withValues(alpha: Opacities.scrim),
  shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
  sheetAnimationStyle: reduceMotion(context)
      ? AnimationStyle.noAnimation
      : AppMotion.sheet,
  builder: (BuildContext ctx) => _CheckInCommentsSheet(
    item: item,
    circles: circles,
    fmt: fmt,
  ),
);

class _CheckInCommentsSheet extends StatefulWidget {
  const _CheckInCommentsSheet({
    required this.item,
    required this.circles,
    required this.fmt,
  });

  final CheckInFeedItem item;
  final CircleController circles;
  final Formatters fmt;

  @override
  State<_CheckInCommentsSheet> createState() => _CheckInCommentsSheetState();
}

class _CheckInCommentsSheetState extends State<_CheckInCommentsSheet> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late final Stream<List<EventComment>> _stream = widget.circles.watchComments(
    widget.item.id,
  );
  EventComment? _replyTo;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startReply(EventComment parent) {
    setState(() => _replyTo = parent);
    _focusNode.requestFocus();
  }

  void _cancelReply() => setState(() => _replyTo = null);

  Future<void> _submit() async {
    final String text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final EventComment? target = _replyTo;
    setState(() => _sending = true);
    try {
      await widget.circles.addComment(
        eventId: widget.item.id,
        text: text,
        parentCommentId: target?.id,
        replyToUid: target?.authorUid,
      );
      if (!mounted) return;
      _input.clear();
      setState(() => _replyTo = null);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateTime now = DateTime.now();
    final double topInset = MediaQueryData.fromView(View.of(context)).padding.top;
    final double bottomInset =
        MediaQueryData.fromView(View.of(context)).padding.bottom;
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Spacings.lg,
        topInset + Spacings.xs,
        Spacings.lg,
        keyboardInset > 0 ? keyboardInset : bottomInset,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 1.0,
        minChildSize: 0.45,
        maxChildSize: 1.0,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) =>
            GlassSurface(
              key: const ValueKey<String>('checkin-comments-sheet'),
              borderRadius: Radii.sheet,
              color: Glass.sheetTint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SheetHandle(),
                  Expanded(
                    child: StreamBuilder<List<EventComment>>(
                      stream: _stream,
                      builder: (
                        BuildContext context,
                        AsyncSnapshot<List<EventComment>> snapshot,
                      ) {
                        final List<EventComment> all =
                            snapshot.data ?? const <EventComment>[];
                        final List<EventComment> parents = all
                            .where((EventComment c) => !c.isReply)
                            .toList();
                        final Map<String, List<EventComment>> repliesByParent =
                            <String, List<EventComment>>{};
                        for (final EventComment c in all) {
                          if (!c.isReply) continue;
                          repliesByParent
                              .putIfAbsent(
                                c.parentCommentId!,
                                () => <EventComment>[],
                              )
                              .add(c);
                        }

                        if (parents.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(Spacings.xl),
                              child: Text(
                                l10n.commentsEmpty,
                                style: TextStyles.body.copyWith(
                                  color: TextColors.secondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          key: const ValueKey<String>('comments-list'),
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            Spacings.lg,
                            Spacings.xs,
                            Spacings.lg,
                            Spacings.lg,
                          ),
                          itemCount: parents.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: Spacings.lg),
                          itemBuilder: (BuildContext context, int index) {
                            final EventComment parent = parents[index];
                            final List<EventComment> replies =
                                repliesByParent[parent.id] ??
                                const <EventComment>[];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _CommentRow(
                                  comment: parent,
                                  fmt: widget.fmt,
                                  now: now,
                                  onReply: () => _startReply(parent),
                                ),
                                if (replies.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: Spacings.md),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: Sizes.avatarSm + Spacings.md,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        for (
                                          int i = 0;
                                          i < replies.length;
                                          i++
                                        ) ...<Widget>[
                                          if (i > 0)
                                            const SizedBox(height: Spacings.md),
                                          _CommentRow(
                                            comment: replies[i],
                                            fmt: widget.fmt,
                                            now: now,
                                            isReply: true,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (_replyTo != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Spacings.lg,
                        Spacings.xs,
                        Spacings.lg,
                        0,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.commentReplyingTo(_replyTo!.authorName),
                              style: TextStyles.caption.copyWith(
                                color: TextColors.secondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GestureDetector(
                            key: const ValueKey<String>('cancel-reply'),
                            onTap: _cancelReply,
                            child: const Padding(
                              padding: EdgeInsets.all(Spacings.xxs),
                              child: AppIcon(
                                AppIcons.close,
                                size: IconSizes.xs,
                                color: TextColors.tertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Spacings.lg,
                      Spacings.sm,
                      Spacings.lg,
                      Spacings.lg,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            key: const ValueKey<String>('comment-input'),
                            controller: _input,
                            focusNode: _focusNode,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submit(),
                            style: TextStyles.body,
                            decoration: InputDecoration(
                              hintText: l10n.commentHint,
                              hintStyle: TextStyles.body.copyWith(
                                color: TextColors.tertiary,
                              ),
                              filled: true,
                              fillColor: GlassScope.of(context)
                                  ? Glass.secondary
                                  : BackgroundColors.input,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: Spacings.md,
                                vertical: Spacings.sm,
                              ),
                              border: const OutlineInputBorder(
                                borderRadius: Radii.chip,
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: const OutlineInputBorder(
                                borderRadius: Radii.chip,
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: const OutlineInputBorder(
                                borderRadius: Radii.chip,
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacings.sm),
                        Semantics(
                          button: true,
                          label: l10n.commentSend,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              key: const ValueKey<String>('comment-send'),
                              onTap: _sending ? null : _submit,
                              borderRadius: Radii.chip,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  gradient: BackgroundColors.brandGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: AppIcon(
                                    AppIcons.directions,
                                    size: IconSizes.sm,
                                    color: TextColors.onBrand,
                                  ),
                                ),
                              ),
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
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.comment,
    required this.fmt,
    required this.now,
    this.isReply = false,
    this.onReply,
  });

  final EventComment comment;
  final Formatters fmt;
  final DateTime now;
  final bool isReply;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) => Row(
    key: ValueKey<String>('comment-item-${comment.id}'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      AppAvatar(
        seed: comment.authorUid,
        initials: comment.authorInitials,
        photoUrl: comment.authorPhotoUrl,
        size: isReply ? Sizes.avatarXs : Sizes.avatarSm,
      ),
      const SizedBox(width: Spacings.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    comment.authorName,
                    style: TextStyles.bodyStrong,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: Spacings.xs),
                Text(
                  fmt.relative(comment.createdAt, now),
                  style: TextStyles.caption.copyWith(
                    color: TextColors.tertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacings.xxxs),
            Text(
              comment.text,
              style: TextStyles.body.copyWith(color: TextColors.secondary),
            ),
            if (!isReply && onReply != null) ...<Widget>[
              const SizedBox(height: Spacings.xxs),
              GestureDetector(
                key: ValueKey<String>('comment-reply-${comment.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: onReply,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacings.xxxs),
                  child: Text(
                    context.l10n.commentReply,
                    style: TextStyles.caption.copyWith(
                      color: TextColors.tertiary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
