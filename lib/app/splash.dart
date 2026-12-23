import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../design/ui.dart';

Future<PictureInfo> loadWordmark() =>
    vg.loadPicture(const SvgAssetLoader('assets/design/soma.svg'), null);

class Splash extends StatefulWidget {
  final PictureInfo? logo;
  final VoidCallback onFinished;
  const Splash({
    super.key,
    required this.logo,
    required this.onFinished,
  });

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  // O logo já vem do splash nativo: só se mantém antes de sair.
  static const hold = .2;

  @override
  void initState() {
    super.initState();
    enter();
  }

  Future<void> enter() async {
    // A contagem só começa com o primeiro quadro na tela.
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
              child: widget.logo == null
                  ? const Text(
                      S.title,
                      style: TextStyle(color: InkTone.canvas, fontSize: 44),
                    )
                  : Semantics(
                      label: S.title,
                      image: true,
                      child: CustomPaint(
                        size: const Size(172, 172 * 76 / 258),
                        painter: _Wordmark(widget.logo!),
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
