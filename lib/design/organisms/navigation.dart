import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../foundation.dart';

BorderSide navigationEdge(BuildContext context) =>
    Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide ??
    const BorderSide(color: InkTone.border, width: Lines.field);

/// Disponibiliza a navegação da tela principal às rotas abertas sobre ela.
class MenuScope extends InheritedWidget {
  final TabBarMenu? Function() menu;
  const MenuScope({super.key, required this.menu, required super.child});

  static TabBarMenu? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuScope>()?.menu();

  static Widget overlay(BuildContext context, Widget child) {
    final navigation = of(context);
    if (navigation == null) return child;
    // Com o teclado aberto o menu fica atrás dele e não pode somar ao recuo.
    return Builder(
      builder: (context) => Column(
        children: [
          Expanded(
            // O menu já cobre a área segura de baixo.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: child,
            ),
          ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0) navigation,
        ],
      ),
    );
  }

  @override
  bool updateShouldNotify(MenuScope oldWidget) => menu != oldWidget.menu;
}

class TabBarMenu extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onSelect, onFilter, onCalendar, onCalculation;
  final VoidCallback newEntry, newCart, openSettings;
  // Cada aba tem o seu menu: a caixa precisa saber de onde vem para deslizar.
  final int? from;
  final Animation<double> motion;

  const TabBarMenu({
    super.key,
    required this.tab,
    required this.onCalendar,
    required this.onCalculation,
    required this.onSelect,
    required this.onFilter,
    required this.newEntry,
    required this.newCart,
    required this.openSettings,
    this.from,
    this.motion = kAlwaysCompleteAnimation,
  });

  static const barHeight = 64.0;
  static const edge = Gap.xl;
  static const _box = 44.0;
  static const _order = [0, 2, 1, 3, 4, 5];
  static int position(int tab) => _order.indexOf(tab);
  static const _colors = [
    InkTone.yellow,
    InkTone.blue,
    InkTone.green,
    InkTone.red,
    InkTone.orange,
    InkTone.lilac,
  ];
  static final _tight = IconButton.styleFrom(
    minimumSize: const Size(40, 48),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    final slot = _order.indexOf(tab);
    final color = _colors[tab];
    final origin = from ?? tab;
    Widget destination(int index) {
      final title = switch (index) {
        2 => S.accounts,
        5 => S.settings,
        _ => S.tabs[index],
      };
      return Expanded(
        child: Center(
          child: IconButton(
            tooltip: current ? title : null,
            padding: EdgeInsets.zero,
            style: _tight,
            onPressed: index == 5 ? openSettings : () => onSelect(index),
            icon: SvgPicture.asset(Symbols.tabs[index], width: 28, height: 28),
          ),
        ),
      );
    }

    return FrostedBar(
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: barHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: edge),
            child: LayoutBuilder(
              builder: (_, box) {
                final slotWidth = box.maxWidth / _order.length;
                return Stack(
                  children: [
                    // Caixa única que desliza e troca de cor entre os botões.
                    AnimatedBuilder(
                      animation: motion,
                      builder: (context, _) {
                        final t = Curves.easeInOutCubic.transform(motion.value);
                        final at = lerpDouble(_order.indexOf(origin), slot, t)!;
                        return Positioned(
                          left: slotWidth * at + (slotWidth - _box) / 2,
                          top: (barHeight - _box) / 2,
                          width: _box,
                          height: _box,
                          child: DecoratedBox(
                            key: const ValueKey('tab-indicator'),
                            decoration: BoxDecoration(
                              color: InkTone.blue.withValues(alpha: .09),
                              borderRadius: Corners.field,
                              border: Border.all(
                                color: Color.lerp(
                                  _colors[origin],
                                  color,
                                  t,
                                )!.withValues(alpha: .75),
                                width: Lines.field,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    Row(
                      children: [
                        for (final index in _order) destination(index),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class FrostedBar extends StatelessWidget {
  final Widget child;
  // Cartão com cantos arredondados e contorno em toda a volta.
  final bool floating;
  // Opacidade do fundo: menor deixa o conteúdo de trás mais visível.
  final double tint;
  const FrostedBar({
    super.key,
    required this.child,
    this.floating = false,
    this.tint = 0.6,
  });

  @override
  Widget build(BuildContext context) => floating
      ? _Frosted(borderRadius: Corners.panel, tint: tint, child: child)
      : _Frosted(bar: true, tint: tint, child: child);
}

/// Fundo translúcido compartilhado pelas barras.
class _Frosted extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final bool bar;
  final double tint;
  const _Frosted({
    required this.child,
    this.borderRadius,
    this.bar = false,
    this.tint = 0.6,
  });

  @override
  Widget build(BuildContext context) {
    final edge = navigationEdge(context);
    final clipped = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Material(
        color: context.surface.withValues(alpha: tint),
        shape: bar
            ? Border(top: edge)
            : RoundedRectangleBorder(side: edge, borderRadius: borderRadius!),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
    return bar
        ? ClipRect(child: clipped)
        : ClipRRect(borderRadius: borderRadius!, child: clipped);
  }
}
