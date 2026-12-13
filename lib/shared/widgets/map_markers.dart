import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_avatar.dart';
import 'app_icon.dart';

/// Member pin: avatar in a white ring with a pointer underneath.
class MemberMarker extends StatelessWidget {
  const MemberMarker({
    super.key,
    required this.seed,
    required this.initials,
    this.photoUrl,
    this.selected = false,
    this.stale = false,
  });

  final String seed;
  final String initials;
  final String? photoUrl;
  final bool selected;
  final bool stale;

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: selected ? Sizes.markerSelectedScale : 1,
        duration: MotionDurations.fast,
        curve: MotionCurves.emphasized,
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: Shadows.marker),
              child: AppAvatar(
                seed: seed,
                initials: initials,
                photoUrl: photoUrl,
                size: Sizes.markerAvatar,
                ringColor: selected ? BorderColors.avatarSelectedRing : BorderColors.markerOutline,
                ringWidth: selected ? BorderWidths.selectedRing : BorderWidths.markerRing,
                dimmed: stale,
              ),
            ),
            CustomPaint(
              size: const Size(Sizes.markerTip, Sizes.markerTip),
              painter: _TipPainter(selected ? BorderColors.avatarSelectedRing : BorderColors.markerOutline),
            ),
          ],
        ),
      );
}

class _TipPainter extends CustomPainter {
  _TipPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TipPainter oldDelegate) => oldDelegate.color != color;
}

/// Place pin drawn at a geofence centre.
class PlaceMarker extends StatelessWidget {
  const PlaceMarker({super.key, this.icon = AppIcons.place});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: Sizes.placeMarker,
        height: Sizes.placeMarker,
        decoration: BoxDecoration(
          color: BackgroundColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: BorderColors.mapPlace, width: BorderWidths.thick),
          boxShadow: Shadows.marker,
        ),
        child: Center(child: AppIcon(icon, size: IconSizes.sm, color: AppColors.primary)),
      );
}
