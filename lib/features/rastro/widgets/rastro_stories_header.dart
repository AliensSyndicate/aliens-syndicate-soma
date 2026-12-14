import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../data/models/app_user.dart';
import '../../../domain/rastro/rastro_rules.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_icon.dart';

/// Horizontal Stories-style strip of active Rastros floating at the top of the
/// Feed screen — avatars, rings, and names only, with no card background.
///
/// Tapping the first slot opens the Rastro recorder (or lets the user view
/// their own active Rastro); tapping any member avatar opens the full-screen
/// Reels-style vertical Rastro viewer.
class RastroStoriesHeader extends StatelessWidget {
  const RastroStoriesHeader({
    super.key,
    required this.currentUser,
    required this.hasOwnActiveRastro,
    required this.hasUnseenOwnRastro,
    required this.authorGroups,
    required this.onTapOwnSlot,
    required this.onTapAuthor,
    this.uploading = false,
  });

  final AppUser? currentUser;
  final bool hasOwnActiveRastro;
  final bool hasUnseenOwnRastro;
  final List<RastroAuthorGroup> authorGroups;
  final VoidCallback onTapOwnSlot;
  final ValueChanged<RastroAuthorGroup> onTapAuthor;
  final bool uploading;

  static const double _avatarSize = 46;
  static const double _ringGap = 2.5;
  static const double _ringStroke = 2.5;
  static const double _slotWidth = 64;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return SizedBox(
      key: const ValueKey<String>('rastro-stories-header'),
      height: _avatarSize + (_ringGap + _ringStroke) * 2 + 24,
      child: ListView.separated(
        key: const ValueKey<String>('rastro-stories-list'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
        itemCount: 1 + authorGroups.length,
        separatorBuilder: (_, _) => const SizedBox(width: Spacings.sm),
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return _OwnRastroSlot(
              key: const ValueKey<String>('rastro-own-slot'),
              label: l10n.rastroYourSlot,
              user: currentUser,
              hasActive: hasOwnActiveRastro,
              hasUnseen: hasUnseenOwnRastro,
              uploading: uploading,
              onTap: onTapOwnSlot,
            );
          }
          final RastroAuthorGroup group = authorGroups[index - 1];
          return _AuthorRastroSlot(
            key: ValueKey<String>('rastro-avatar-${group.authorUid}'),
            group: group,
            onTap: () => onTapAuthor(group),
          );
        },
      ),
    );
  }
}

class _OwnRastroSlot extends StatelessWidget {
  const _OwnRastroSlot({
    super.key,
    required this.label,
    required this.user,
    required this.hasActive,
    required this.hasUnseen,
    required this.uploading,
    required this.onTap,
  });

  final String label;
  final AppUser? user;
  final bool hasActive;
  final bool hasUnseen;
  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double outerSize =
        RastroStoriesHeader._avatarSize +
        (RastroStoriesHeader._ringGap + RastroStoriesHeader._ringStroke) * 2;
    return SizedBox(
      width: RastroStoriesHeader._slotWidth,
      child: InkWell(
        onTap: uploading ? null : onTap,
        borderRadius: Radii.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                _RastroAvatarRing(
                  size: outerSize,
                  strokeWidth: RastroStoriesHeader._ringStroke,
                  gap: RastroStoriesHeader._ringGap,
                  unseen: hasActive && hasUnseen,
                  child: uploading
                      ? const Center(
                          child: SizedBox(
                            width: Sizes.loaderSmall,
                            height: Sizes.loaderSmall,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: BackgroundColors.brand,
                            ),
                          ),
                        )
                      : (hasActive && user != null)
                      ? AppAvatar(
                          seed: user!.uid,
                          initials: user!.initials,
                          photoUrl: user!.photoUrl,
                          size: RastroStoriesHeader._avatarSize,
                        )
                      : Container(
                          decoration: const BoxDecoration(
                            color: BackgroundColors.surfaceMuted,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const AppIcon(
                            AppIcons.add,
                            size: IconSizes.md,
                            color: TextColors.primary,
                          ),
                        ),
                ),
                if (hasActive && !uploading)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: BackgroundColors.brand,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: BackgroundColors.surface,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const AppIcon(
                        AppIcons.add,
                        size: 12,
                        color: TextColors.onBrand,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Spacings.xs),
            Text(
              label,
              style: TextStyles.caption.copyWith(
                color: TextColors.primary,
                shadows: const <Shadow>[
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthorRastroSlot extends StatelessWidget {
  const _AuthorRastroSlot({
    super.key,
    required this.group,
    required this.onTap,
  });

  final RastroAuthorGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double outerSize =
        RastroStoriesHeader._avatarSize +
        (RastroStoriesHeader._ringGap + RastroStoriesHeader._ringStroke) * 2;
    return SizedBox(
      width: RastroStoriesHeader._slotWidth,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.card,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _RastroAvatarRing(
              size: outerSize,
              strokeWidth: RastroStoriesHeader._ringStroke,
              gap: RastroStoriesHeader._ringGap,
              unseen: group.hasUnseen,
              child: AppAvatar(
                seed: group.authorUid,
                initials: group.authorInitials,
                photoUrl: group.authorPhotoUrl,
                size: RastroStoriesHeader._avatarSize,
              ),
            ),
            const SizedBox(height: Spacings.xs),
            Text(
              group.authorFirstName,
              style: TextStyles.caption.copyWith(
                color: TextColors.primary,
                shadows: const <Shadow>[
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Modern glassmorphic + gradient ring around a Rastro avatar.
///
/// When [unseen] is true, draws a luminous sweep gradient rooted in the brand
/// lime (`#DEFFA9`) with specular highlight, subtle outer glow, and frosted
/// inner glass cushion. When already seen, switches to a soft translucent
/// glass border.
class _RastroAvatarRing extends StatelessWidget {
  const _RastroAvatarRing({
    required this.size,
    required this.strokeWidth,
    required this.gap,
    required this.unseen,
    required this.child,
  });

  final double size;
  final double strokeWidth;
  final double gap;
  final bool unseen;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: unseen
            ? <BoxShadow>[
                BoxShadow(
                  color: BackgroundColors.brand.withValues(alpha: 0.34),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ]
            : const <BoxShadow>[
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 6,
                ),
              ],
      ),
      child: CustomPaint(
        painter: _GradientGlassRingPainter(
          strokeWidth: strokeWidth,
          unseen: unseen,
        ),
        child: Padding(
          padding: EdgeInsets.all(strokeWidth + gap),
          child: child,
        ),
      ),
    ),
  );
}

class _GradientGlassRingPainter extends CustomPainter {
  const _GradientGlassRingPainter({
    required this.strokeWidth,
    required this.unseen,
  });

  final double strokeWidth;
  final bool unseen;

  static const Color _limeSpecular = Color(0xFFF4FFDF);
  static const Color _limeOrigin = BackgroundColors.brand; // #DEFFA9
  static const Color _limeVibrant = Color(0xFFC5FA78);
  static const Color _limeDeep = Color(0xFF7FA95E);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double outerRadius = size.shortestSide / 2;
    final Rect bounds = Rect.fromCircle(center: center, radius: outerRadius);

    // Subtle dark frosted cushion behind the gap for glassmorphism over the map.
    final Paint cushionPaint = Paint()
      ..color = Colors.black.withValues(alpha: unseen ? 0.30 : 0.24)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, outerRadius - strokeWidth / 2, cushionPaint);

    // Main gradient ring.
    final double ringRadius = outerRadius - strokeWidth / 2;
    final Paint ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = unseen
          ? const SweepGradient(
              transform: GradientRotation(-math.pi * 0.75),
              colors: <Color>[
                _limeSpecular,
                _limeOrigin,
                _limeVibrant,
                _limeDeep,
                _limeOrigin,
                _limeSpecular,
              ],
              stops: <double>[0.0, 0.22, 0.48, 0.72, 0.88, 1.0],
            ).createShader(bounds)
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Colors.white.withValues(alpha: 0.42),
                Colors.white.withValues(alpha: 0.16),
                Colors.white.withValues(alpha: 0.28),
              ],
            ).createShader(bounds);
    canvas.drawCircle(center, ringRadius, ringPaint);

    // Thin inner glass specular rim.
    final Paint sheenPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Colors.white.withValues(alpha: unseen ? 0.55 : 0.28),
          Colors.white.withValues(alpha: 0.04),
        ],
      ).createShader(bounds);
    canvas.drawCircle(center, ringRadius - strokeWidth / 2, sheenPaint);
  }

  @override
  bool shouldRepaint(_GradientGlassRingPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth || oldDelegate.unseen != unseen;
}
