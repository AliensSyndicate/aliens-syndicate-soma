import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_avatar.dart';
import 'app_icon.dart';

/// True when the platform asks for reduced motion.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Tells [PinEntry] below it not to play (used by pins fading out).
class NoPinEntry extends InheritedWidget {
  const NoPinEntry({super.key, required super.child});

  @override
  bool updateShouldNotify(NoPinEntry oldWidget) => false;
}

/// Scales (anchored at the pin tip) and fades a pin in the first time it is
/// mounted: on first load, when a member shows up, and when a cluster swaps
/// with single pins while zooming.
class PinEntry extends StatefulWidget {
  const PinEntry({super.key, required this.child, this.duration = MotionDurations.pinEntry});

  final Widget child;
  final Duration duration;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context) || context.getInheritedWidgetOfExactType<NoPinEntry>() != null) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (BuildContext context, Widget? child) {
      final double t = _controller.value;
      return Opacity(
        opacity: Curves.easeOut.transform((t / 0.6).clamp(0, 1)),
        child: Transform.scale(
          scale: MotionCurves.emphasized.transform(t).clamp(0, 2),
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      );
    },
  );
}

/// Squircle pin body with a pointer underneath: the white (or selected) frame
/// that holds a picture or stacked pictures.
class PinBody extends StatelessWidget {
  const PinBody({super.key, required this.child, required this.frameColor, this.dimmed = false});

  final Widget child;
  final Color frameColor;
  final bool dimmed;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dimmed ? Opacities.staleMarker : 1,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: Sizes.markerBody,
          height: Sizes.markerBody,
          decoration: ShapeDecoration(
            color: frameColor,
            shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.marker))),
            shadows: Shadows.marker,
          ),
          alignment: Alignment.center,
          child: child,
        ),
        Transform.translate(
          offset: const Offset(0, -1),
          child: CustomPaint(size: const Size(Sizes.markerTip * 2, Sizes.markerTip), painter: _TipPainter(frameColor)),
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

/// Lays a pin out in the [Sizes.markerBox] square with the tip on the bottom
/// edge, so the tip sits on the map coordinate. [front] is drawn over the pin
/// (only the count badge of a cluster uses it).
class _PinFrame extends StatelessWidget {
  const _PinFrame({required this.pin, this.front = const <Widget>[]});

  final Widget pin;
  final List<Widget> front;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: Sizes.markerBox,
    height: Sizes.markerBox,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: <Widget>[
        Align(alignment: Alignment.bottomCenter, child: pin),
        ...front,
      ],
    ),
  );
}

/// Member pin: squircle picture in a frame with a pointer. Every member has
/// this same layout; the frame colour (green when sharing, red when paused) is
/// the only thing that differs between them.
class MemberMarker extends StatelessWidget {
  const MemberMarker({
    super.key,
    required this.seed,
    required this.initials,
    this.photoUrl,
    this.sharing = true,
    this.headingDegrees,
  });

  final String seed;
  final String initials;
  final String? photoUrl;

  /// Frame and tip colour: green when sharing, red when paused.
  final bool sharing;

  /// When non-null (moving member), draws a directional arrow pointing along
  /// the travel bearing (0° = north, clockwise).
  final double? headingDegrees;

  @override
  Widget build(BuildContext context) {
    final Color frame = sharing ? BorderColors.markerSharing : BorderColors.markerPaused;
    const double ring = (Sizes.markerBody - Sizes.markerAvatar) / 2;
    return PinEntry(
      child: _PinFrame(
        pin: PinBody(
          frameColor: frame,
          child: AppAvatar(
            seed: seed,
            initials: initials,
            photoUrl: photoUrl,
            size: Sizes.markerAvatar,
            cornerRadius: Radii.marker - ring,
          ),
        ),
        front: <Widget>[
          if (headingDegrees != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeadingArrowPainter(
                    headingDegrees: headingDegrees!,
                    color: frame,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeadingArrowPainter extends CustomPainter {
  const _HeadingArrowPainter({
    required this.headingDegrees,
    required this.color,
  });

  final double headingDegrees;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height - Sizes.markerTip - Sizes.markerBody / 2);
    final double radius = Sizes.markerBody / 2 + 6;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(headingDegrees * math.pi / 180);
    final Path arrow = Path()
      ..moveTo(0, -radius - 7)
      ..lineTo(-5.5, -radius + 1)
      ..lineTo(0, -radius - 1.5)
      ..lineTo(5.5, -radius + 1)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(arrow, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeadingArrowPainter oldDelegate) =>
      oldDelegate.headingDegrees != headingDegrees || oldDelegate.color != color;
}

/// One picture shown inside a [ClusterMarker].
class ClusterAvatar {
  const ClusterAvatar({required this.seed, required this.initials, this.photoUrl});

  final String seed;
  final String initials;
  final String? photoUrl;
}

/// Several members at nearly the same spot: two stacked pictures in the same
/// pin frame and a badge with how many are in the group.
class ClusterMarker extends StatelessWidget {
  const ClusterMarker({super.key, required this.avatars, required this.count, this.sharing = true});

  /// Pictures to show; only the first two are drawn.
  final List<ClusterAvatar> avatars;
  final int count;

  /// Frame colour: green while any member of the group shares, red only when
  /// every member in it is paused.
  final bool sharing;

  @override
  Widget build(BuildContext context) {
    final List<ClusterAvatar> shown = avatars.take(2).toList();
    Widget picture(ClusterAvatar a) => AppAvatar(
      seed: a.seed,
      initials: a.initials,
      photoUrl: a.photoUrl,
      size: Sizes.clusterAvatar,
      cornerRadius: Radii.md,
      ringColor: BorderColors.markerOutline,
      ringWidth: BorderWidths.thick,
    );
    return PinEntry(
      duration: MotionDurations.clusterSwap,
      child: _PinFrame(
        pin: PinBody(
          frameColor: sharing ? BorderColors.markerSharing : BorderColors.markerPaused,
          child: SizedBox(
            width: Sizes.markerAvatar,
            height: Sizes.markerAvatar,
            child: Stack(
              children: <Widget>[
                if (shown.length > 1)
                  Positioned(right: Sizes.clusterInset, bottom: Sizes.clusterInset, child: picture(shown[1])),
                if (shown.isNotEmpty)
                  Positioned(left: Sizes.clusterInset, top: Sizes.clusterInset, child: picture(shown[0])),
              ],
            ),
          ),
        ),
        front: <Widget>[
          Positioned(
            right: (Sizes.markerBox - Sizes.markerBody) / 2 - 6,
            bottom: Sizes.markerTip + Sizes.markerBody - Sizes.clusterCountBadge + 6,
            child: Container(
              constraints: const BoxConstraints(minWidth: Sizes.clusterCountBadge, minHeight: Sizes.clusterCountBadge),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BackgroundColors.brand,
                borderRadius: Radii.chip,
                border: Border.all(color: BorderColors.markerOutline, width: BorderWidths.thick),
              ),
              child: Text(
                '$count',
                style: TextStyles.micro.copyWith(color: TextColors.onBrand, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pin for a member who is off the screen, drawn on the screen border: the
/// same squircle frame and squircle picture as the map pin, smaller, with an
/// arrow pointing the way ([angle], radians, 0 = right). [count] above one
/// means several members share it.
class EdgeMarker extends StatelessWidget {
  const EdgeMarker({
    super.key,
    required this.avatar,
    required this.angle,
    this.count = 1,
    this.sharing = true,
  });

  final ClusterAvatar avatar;
  final double angle;
  final int count;

  /// Frame and arrow colour: green when sharing, red when paused.
  final bool sharing;

  @override
  Widget build(BuildContext context) {
    final Color frame = sharing ? BorderColors.markerSharing : BorderColors.markerPaused;
    const double ring = (Sizes.edgeBody - Sizes.edgeAvatar) / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Align(
          alignment: Alignment(math.cos(angle) * 0.875, math.sin(angle) * 0.875),
          child: Transform.rotate(
            angle: angle,
            child: CustomPaint(size: const Size(6, 9), painter: _ArrowPainter(frame)),
          ),
        ),
        Center(
          child: Container(
            width: Sizes.edgeBody,
            height: Sizes.edgeBody,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: frame,
              shape: const RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(Radius.circular(Radii.edgeMarker)),
              ),
              shadows: Shadows.marker,
            ),
            child: AppAvatar(
              seed: avatar.seed,
              initials: avatar.initials,
              photoUrl: avatar.photoUrl,
              size: Sizes.edgeAvatar,
              cornerRadius: Radii.edgeMarker - ring,
            ),
          ),
        ),
        if (count > 1)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BackgroundColors.brand,
                borderRadius: Radii.chip,
                border: Border.all(color: BorderColors.markerOutline, width: BorderWidths.thick),
              ),
              child: Text(
                '$count',
                style: TextStyles.micro.copyWith(color: TextColors.onBrand, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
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
    child: Center(
      child: AppIcon(icon, size: IconSizes.sm, color: AppColors.primary),
    ),
  );
}
