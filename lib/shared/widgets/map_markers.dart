import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'app_avatar.dart';
import 'app_icon.dart';

bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Desativa a animação de entrada de [PinEntry] (usado em pins saindo de cena).
class NoPinEntry extends InheritedWidget {
  const NoPinEntry({super.key, required super.child});

  @override
  bool updateShouldNotify(NoPinEntry oldWidget) => false;
}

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

/// Posiciona a ponta do pin na borda inferior de [Sizes.markerBox] para coincidir com a coordenada.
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

class MemberMarker extends StatelessWidget {
  const MemberMarker({
    super.key,
    required this.seed,
    required this.initials,
    this.photoUrl,
    this.isSelf = false,
    this.sharing = true,
    this.headingDegrees,
    this.staleLabel,
  });

  final String seed;
  final String initials;
  final String? photoUrl;
  final bool isSelf;
  final bool sharing;

  /// Direção de deslocamento (0° = norte, sentido horário).
  final double? headingDegrees;

  /// Horário da última atualização quando o compartilhamento está ativo mas a
  /// posição ficou desatualizada (falha de GPS/rede): pin vermelho com horário.
  /// Nulo = posição recente (pin branco).
  final String? staleLabel;

  @override
  Widget build(BuildContext context) {
    final bool stale = staleLabel != null;
    final Color frame = stale
        ? BorderColors.markerPaused
        : (isSelf
              ? (sharing ? BorderColors.markerSharing : BorderColors.markerPaused)
              : BorderColors.markerOutline);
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
          if (stale)
            Positioned(
              top: -14,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  key: const ValueKey<String>('stale-pin-label'),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: BorderColors.markerPaused,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    staleLabel!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          if (headingDegrees != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeadingArrowPainter(
                    headingDegrees: headingDegrees!,
                    color: BorderColors.markerSharing,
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

class ClusterAvatar {
  const ClusterAvatar({required this.seed, required this.initials, this.photoUrl});

  final String seed;
  final String initials;
  final String? photoUrl;
}

class ClusterMarker extends StatelessWidget {
  const ClusterMarker({super.key, required this.avatars, required this.count, this.sharing = true});

  final List<ClusterAvatar> avatars;
  final int count;

  /// Verde se ao menos um membro estiver compartilhando; vermelho só se todos estiverem pausados.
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
          frameColor: BorderColors.markerOutline,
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

/// Marcador de borda; [angle] em radianos (0 = direita).
class EdgeMarker extends StatelessWidget {
  const EdgeMarker({
    super.key,
    required this.avatar,
    required this.angle,
    this.count = 1,
    this.isSelf = false,
    this.sharing = true,
  });

  final ClusterAvatar avatar;
  final double angle;
  final int count;
  final bool isSelf;
  final bool sharing;

  @override
  Widget build(BuildContext context) {
    final Color frame = isSelf && count == 1
        ? (sharing ? BorderColors.markerSharing : BorderColors.markerPaused)
        : BorderColors.markerOutline;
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

class PlaceMarker extends StatelessWidget {
  const PlaceMarker({super.key, this.icon = AppIcons.place});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: Sizes.placeMarker,
    height: Sizes.placeMarker,
    decoration: BoxDecoration(
      color: BackgroundColors.brand,
      shape: BoxShape.circle,
      border: Border.all(color: BorderColors.markerOutline, width: BorderWidths.thick),
      boxShadow: Shadows.marker,
    ),
    child: Center(
      child: AppIcon(icon, size: IconSizes.sm, color: TextColors.onBrand),
    ),
  );
}
