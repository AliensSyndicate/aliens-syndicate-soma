import 'package:flutter/material.dart';

import '../foundation.dart';

/// Troca o conteúdo deslizando para o lado de [index] e ajusta a altura junto.
/// Com [index] nulo, o painel recolhe.
class SlideSwitcher extends StatefulWidget {
  final int? index;
  final Widget child;
  const SlideSwitcher({super.key, required this.index, required this.child});
  @override
  State<SlideSwitcher> createState() => _SlideSwitcherState();
}

class _SlideSwitcherState extends State<SlideSwitcher> {
  // 1 entra pela direita, -1 pela esquerda, 0 só abre ou fecha.
  double direction = 0;
  // Abrir passa um pouco do tamanho; fechar estica antes de recolher.
  Duration duration = Motion.slide;
  Curve curve = Curves.easeOutCubic;

  @override
  void didUpdateWidget(SlideSwitcher old) {
    super.didUpdateWidget(old);
    final from = old.index, to = widget.index;
    if (from == to) return;
    final toggles = from == null || to == null;
    direction = toggles ? 0 : (to - from).sign.toDouble();
    duration = toggles ? Motion.elastic : Motion.slide;
    curve = !toggles
        ? Curves.easeOutCubic
        : to == null
        ? Curves.easeInBack
        : Curves.easeOutBack;
  }

  // A mesma estrutura nos dois estados, para o conteúdo que sai não ser remontado.
  Widget _slot(Widget child, {required bool leaving}) => TickerMode(
    key: child.key,
    // O conteúdo que sai usa isto para desligar o que consome o aparelho.
    enabled: !leaving,
    child: IgnorePointer(
      ignoring: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: leaving ? 0 : 1,
          child: child,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final current = ValueKey(widget.index);
    // O conteúdo que sai é mais alto que o espaço e não pode vazar sobre as abas.
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: curve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween(
              begin: Offset(child.key == current ? direction : -direction, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
          // Só o conteúdo novo define a altura; o que sai fica por cima do espaço.
          layoutBuilder: (child, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [
              for (final old in previous) _slot(old, leaving: true),
              if (child != null) _slot(child, leaving: false),
            ],
          ),
          child: KeyedSubtree(key: current, child: widget.child),
        ),
      ),
    );
  }
}
