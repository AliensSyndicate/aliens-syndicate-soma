import 'package:flutter/material.dart';

import '../../domain/map/overlay_visibility.dart';
import 'map_markers.dart';

/// Esmaece [child] enquanto o usuário interage com o mapa: some em ~200 ms e
/// volta em ~300 ms. Oculto, ignora toques para nunca interceptar o gesto.
class AutoHideOverlay extends StatelessWidget {
  const AutoHideOverlay({
    super.key,
    required this.visibility,
    required this.child,
    this.enabled = true,
  });

  static const Duration hideDuration = Duration(milliseconds: 200);
  static const Duration showDuration = Duration(milliseconds: 300);

  /// Nulo (ex.: mapa sem palco compartilhado) mantém sempre visível.
  final OverlayVisibility? visibility;
  final Widget child;

  /// Falso mantém [child] sempre visível sem alterar a estrutura da árvore.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final OverlayVisibility? v = visibility;
    if (v == null) return child;
    return ListenableBuilder(
      listenable: v,
      builder: (BuildContext context, Widget? _) {
        final bool visible = !enabled || v.visible;
        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: reduceMotion(context)
                ? Duration.zero
                : (visible ? showDuration : hideDuration),
            curve: Curves.easeOut,
            child: child,
          ),
        );
      },
    );
  }
}
