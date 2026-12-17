import 'dart:async';

import 'package:flutter/foundation.dart';

/// Controla a visibilidade dos overlays do mapa durante gestos manuais.
///
/// Cada evento de gesto manual chama [gesture]: os overlays somem na hora e só
/// voltam [restoreDelay] depois do último evento. Movimentos automáticos (como
/// centralizar) nunca chamam [gesture] e portanto não ocultam a interface.
class OverlayVisibility extends ChangeNotifier {
  OverlayVisibility({this.restoreDelay = const Duration(seconds: 1)});

  /// Atraso após cessar a interação antes de restaurar (~1 s).
  final Duration restoreDelay;

  Timer? _timer;
  bool _visible = true;
  bool _disposed = false;

  bool get visible => _visible;

  /// Registra interação manual com o mapa.
  void gesture() {
    _timer?.cancel();
    _timer = Timer(restoreDelay, () {
      _visible = true;
      if (!_disposed) notifyListeners();
    });
    if (_visible) {
      _visible = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
