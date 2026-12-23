import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../design/ui.dart';

Future<PictureInfo> loadWordmark() =>
    vg.loadPicture(const SvgAssetLoader('assets/design/soma.svg'), null);

class Splash extends StatefulWidget {
  final PictureInfo? logo;
  final bool ready;
  final VoidCallback onFinished;
  const Splash({
    super.key,
    this.logo,
    required this.onFinished,
    this.ready = true,
  });

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  // O logo já vem do splash nativo: só se mantém brevemente antes de sair.
  static const hold = .15;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.ready) _leave();
  }

  @override
  void didUpdateWidget(Splash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready) _leave();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    // Espera o primeiro quadro da Home pronta por baixo antes de revelar.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await controller.forward();
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    widget.logo?.picture.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: InkTone.transparent,
      systemNavigationBarColor: InkTone.transparent,
      systemNavigationBarDividerColor: InkTone.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    ),
    child: FadeTransition(
      // O fundo só sai depois que o logo sumiu, revelando a Home.
      opacity: controller.drive(
        Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Interval(.65, 1))),
      ),
      child: ColoredBox(
        color: InkTone.blue,
        child: Center(
          child: FadeTransition(
            opacity: controller.drive(
              Tween(
                begin: 1.0,
                end: 0.0,
              ).chain(CurveTween(curve: Interval(hold, .65))),
            ),
            child: Transform.scale(
              // O splash do Android desenha o logo na metade do tamanho.
              scale: defaultTargetPlatform == TargetPlatform.android ? .5 : 1,
              child: Semantics(
                label: S.title,
                image: true,
                child: CustomPaint(
                  size: const Size(172, 172 * 76 / 258),
                  painter: widget.logo != null
                      ? _Wordmark(widget.logo!)
                      : const _VectorWordmark(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Wordmark extends CustomPainter {
  final PictureInfo logo;
  const _Wordmark(this.logo);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / logo.size.width);
    canvas.drawPicture(logo.picture);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Wordmark oldDelegate) => oldDelegate.logo != logo;
}

// Mesmos traços de assets/design/soma.svg para pintar no quadro 0 sem I/O.
class _VectorWordmark extends CustomPainter {
  const _VectorWordmark();

  static final _s = Path()
    ..moveTo(46, 18)
    ..cubicTo(37, 11, 12, 12, 12, 26)
    ..cubicTo(12, 41, 48, 34, 48, 50)
    ..cubicTo(48, 65, 21, 65, 10, 57);

  static final _m = Path()
    ..moveTo(128, 61)
    ..lineTo(128, 16)
    ..moveTo(128, 32)
    ..cubicTo(128, 8, 162, 8, 162, 32)
    ..lineTo(162, 61)
    ..moveTo(162, 32)
    ..cubicTo(162, 8, 196, 8, 196, 32)
    ..lineTo(196, 61);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = InkTone.canvas
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(size.width / 258);
    canvas.drawPath(_s, paint);
    canvas.drawCircle(const Offset(87, 38), 24, paint);
    canvas.save();
    canvas.translate(17, 0);
    canvas.scale(0.86, 1);
    canvas.drawPath(_m, paint);
    canvas.restore();
    canvas.drawCircle(const Offset(225, 38), 23, paint);
    canvas.drawLine(const Offset(248, 16), const Offset(248, 61), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VectorWordmark oldDelegate) => false;
}
