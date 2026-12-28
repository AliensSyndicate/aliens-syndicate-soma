import 'package:flutter/material.dart';

/// Entrada da aba do menu principal; só o conteúdo se move, o menu fica parado.
class TabMotion extends InheritedWidget {
  final Animation<double> animation;
  // 1 = a aba nova vem da direita, -1 = da esquerda.
  final int direction;
  const TabMotion({
    super.key,
    required this.animation,
    required this.direction,
    required super.child,
  });

  static Widget enter(BuildContext context, Widget child) {
    final motion = context.dependOnInheritedWidgetOfExactType<TabMotion>();
    if (motion == null) return child;
    return SlideTransition(
      position: motion.animation
          .drive(CurveTween(curve: Curves.easeInOutCubic))
          .drive(
            Tween(
              begin: Offset(motion.direction.toDouble(), 0),
              end: Offset.zero,
            ),
          ),
      child: child,
    );
  }

  @override
  bool updateShouldNotify(TabMotion oldWidget) =>
      animation != oldWidget.animation || direction != oldWidget.direction;
}
