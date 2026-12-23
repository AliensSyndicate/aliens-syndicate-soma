import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/ui.dart';

class Splash extends StatefulWidget {
  final bool ready;
  final VoidCallback onFinished;
  const Splash({super.key, required this.onFinished, this.ready = true});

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
                  size: const Size(172, 172 * 52 / 174),
                  painter: const _Wordmark(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// Mesmos traços de assets/design/soma.svg para pintar no quadro 0 sem I/O.
class _Wordmark extends CustomPainter {
  const _Wordmark();

  static final _letters = [
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(32, 6)
      ..quadraticBezierTo(33, 7, 32.5, 9)
      ..lineTo(30.6, 16)
      ..quadraticBezierTo(30, 18.4, 28, 17)
      ..cubicTo(25, 14.8, 21.3, 13, 18.8, 13)
      ..cubicTo(15, 13, 14.9, 16.4, 18.5, 18.2)
      ..lineTo(25, 21.6)
      ..cubicTo(31.1, 24.8, 34, 29.1, 34, 35.3)
      ..cubicTo(34, 44.8, 27.6, 50.5, 17.6, 50.5)
      ..cubicTo(11.1, 50.5, 5.7, 48.4, 2.6, 45)
      ..quadraticBezierTo(1.6, 44, 2.2, 42)
      ..lineTo(4.6, 34.7)
      ..quadraticBezierTo(5.2, 32.5, 7.2, 34)
      ..cubicTo(11, 37, 14.9, 38.9, 17.6, 38.9)
      ..cubicTo(21.9, 38.9, 21.7, 35.1, 18.5, 33.4)
      ..lineTo(11.9, 30)
      ..cubicTo(5.9, 26.9, 3, 23, 3, 16.6)
      ..cubicTo(3, 7.2, 9.7, 1.5, 19, 1.5)
      ..quadraticBezierTo(27, 1.5, 32, 6)
      ..close(),
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(56, 1.5)
      ..cubicTo(69.6, 1.5, 76, 10, 76, 26)
      ..cubicTo(76, 42, 69.6, 50.5, 56, 50.5)
      ..cubicTo(42.4, 50.5, 36, 42, 36, 26)
      ..cubicTo(36, 10, 42.4, 1.5, 56, 1.5)
      ..close()
      ..moveTo(56, 14)
      ..cubicTo(52, 14, 50.6, 17.4, 50.6, 26)
      ..cubicTo(50.6, 34.6, 52, 38, 56, 38)
      ..cubicTo(60, 38, 61.4, 34.6, 61.4, 26)
      ..cubicTo(61.4, 17.4, 60, 14, 56, 14)
      ..close(),
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(80, 47.5)
      ..lineTo(80, 4.5)
      ..quadraticBezierTo(80, 2.5, 82, 2.5)
      ..lineTo(93.2, 2.5)
      ..quadraticBezierTo(95, 2.5, 95.7, 4.4)
      ..lineTo(103.5, 24)
      ..lineTo(111.3, 4.4)
      ..quadraticBezierTo(112, 2.5, 113.8, 2.5)
      ..lineTo(125, 2.5)
      ..quadraticBezierTo(127, 2.5, 127, 4.5)
      ..lineTo(127, 47.5)
      ..quadraticBezierTo(127, 49.5, 125, 49.5)
      ..lineTo(116, 49.5)
      ..quadraticBezierTo(114, 49.5, 114, 47.5)
      ..lineTo(114, 26)
      ..lineTo(108, 41)
      ..quadraticBezierTo(107.4, 42.5, 106, 42.5)
      ..lineTo(101, 42.5)
      ..quadraticBezierTo(99.6, 42.5, 99, 41)
      ..lineTo(93, 26)
      ..lineTo(93, 47.5)
      ..quadraticBezierTo(93, 49.5, 91, 49.5)
      ..lineTo(82, 49.5)
      ..quadraticBezierTo(80, 49.5, 80, 47.5)
      ..close(),
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(130, 47.3)
      ..lineTo(141.4, 4.5)
      ..quadraticBezierTo(142, 2.5, 144, 2.5)
      ..lineTo(158, 2.5)
      ..quadraticBezierTo(160, 2.5, 160.6, 4.5)
      ..lineTo(172, 47.3)
      ..quadraticBezierTo(172.5, 49.5, 170.3, 49.5)
      ..lineTo(159.7, 49.5)
      ..quadraticBezierTo(157.6, 49.5, 157.2, 47.5)
      ..lineTo(156, 41.5)
      ..lineTo(146, 41.5)
      ..lineTo(144.8, 47.5)
      ..quadraticBezierTo(144.4, 49.5, 142.3, 49.5)
      ..lineTo(131.7, 49.5)
      ..quadraticBezierTo(129.5, 49.5, 130, 47.3)
      ..close()
      ..moveTo(147.8, 31)
      ..lineTo(154.2, 31)
      ..lineTo(151, 14)
      ..close(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    canvas.save();
    canvas.scale(size.width / 174);
    for (final letter in _letters) {
      canvas.drawPath(letter, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Wordmark oldDelegate) => false;
}
