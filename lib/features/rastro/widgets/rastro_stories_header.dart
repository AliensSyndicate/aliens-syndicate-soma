import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/rastro/rastro_rules.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_icon.dart';

class RastroStoriesHeader extends StatelessWidget {
  const RastroStoriesHeader({
    super.key,
    required this.authorGroups,
    required this.onTapOwnSlot,
    required this.onTapAuthor,
    this.uploading = false,
  });

  final List<RastroAuthorGroup> authorGroups;
  final VoidCallback onTapOwnSlot;
  final ValueChanged<RastroAuthorGroup> onTapAuthor;
  final bool uploading;

  static const double _avatarSize = 46;
  static const double _ringGap = 2.5;
  static const double _ringStroke = 2.5;
  static const double _slotWidth = 64;

  /// Altura total da faixa, usada pelo feed para manter o pino do mapa desobstruído.
  static const double height = _avatarSize + (_ringGap + _ringStroke) * 2 + 24;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return SizedBox(
      key: const ValueKey<String>('rastro-stories-header'),
      height: height,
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
    required this.uploading,
    required this.onTap,
  });

  final String label;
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
            _RastroAvatarRing(
              size: outerSize,
              strokeWidth: RastroStoriesHeader._ringStroke,
              gap: RastroStoriesHeader._ringGap,
              unseen: true,
              child: Container(
                decoration: ShapeDecoration(
                  shape: AppAvatar.shapeFor(RastroStoriesHeader._avatarSize),
                  gradient: BackgroundColors.brandGradient,
                ),
                alignment: Alignment.center,
                child: uploading
                    ? const SizedBox(
                        width: Sizes.loaderSmall,
                        height: Sizes.loaderSmall,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: TextColors.onBrand,
                        ),
                      )
                    : const AppIcon(
                        AppIcons.rastroCreate,
                        size: IconSizes.md,
                        color: TextColors.onBrand,
                      ),
              ),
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
  Widget build(BuildContext context) {
    final double outerRadius = AppAvatar.radiusFor(size);
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(outerRadius),
          ),
          shadows: unseen
              ? <BoxShadow>[
                  BoxShadow(
                    color: BackgroundColors.brand.withValues(alpha: 0.34),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(color: Color(0x33000000), blurRadius: 6),
                ],
        ),
        child: CustomPaint(
          painter: _GradientGlassRingPainter(
            strokeWidth: strokeWidth,
            unseen: unseen,
            cornerRadius: outerRadius,
          ),
          child: Padding(
            padding: EdgeInsets.all(strokeWidth + gap),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _GradientGlassRingPainter extends CustomPainter {
  const _GradientGlassRingPainter({
    required this.strokeWidth,
    required this.unseen,
    required this.cornerRadius,
  });

  final double strokeWidth;
  final bool unseen;
  final double cornerRadius;

  static const Color _limeSpecular = Color(0xFFF4FFDF);
  static const Color _limeOrigin = BackgroundColors.brand;
  static const Color _limeVibrant = Color(0xFFC5FA78);
  static const Color _limeDeep = Color(0xFF7FA95E);

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final RSuperellipse outerShape = RSuperellipse.fromRectAndRadius(
      bounds.deflate(strokeWidth / 2),
      Radius.circular((cornerRadius - strokeWidth / 2).clamp(0, cornerRadius)),
    );

    // Fundo escuro translúcido para manter contraste sobre o mapa.
    final Paint cushionPaint = Paint()
      ..color = Colors.black.withValues(alpha: unseen ? 0.30 : 0.24)
      ..style = PaintingStyle.fill;
    canvas.drawRSuperellipse(outerShape, cushionPaint);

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
    canvas.drawRSuperellipse(outerShape, ringPaint);

    final double innerInset = strokeWidth;
    final RSuperellipse innerShape = RSuperellipse.fromRectAndRadius(
      bounds.deflate(innerInset),
      Radius.circular((cornerRadius - innerInset).clamp(0, cornerRadius)),
    );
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
    canvas.drawRSuperellipse(innerShape, sheenPaint);
  }

  @override
  bool shouldRepaint(_GradientGlassRingPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.unseen != unseen ||
      oldDelegate.cornerRadius != cornerRadius;
}
