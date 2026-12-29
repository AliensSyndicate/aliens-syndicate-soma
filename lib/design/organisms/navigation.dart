import 'dart:ui';

import 'package:flutter/material.dart';

import '../foundation.dart';

BorderSide navigationEdge(BuildContext context) =>
    const BorderSide(color: InkTone.border, width: Lines.thin);

/// Disponibiliza a navegação da tela principal às rotas abertas sobre ela.
class MenuScope extends InheritedWidget {
  final TabBarMenu? Function() menu;
  const MenuScope({super.key, required this.menu, required super.child});

  static TabBarMenu? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuScope>()?.menu();

  static Widget overlay(BuildContext context, Widget child) {
    final navigation = of(context);
    if (navigation == null) return child;
    return Builder(
      builder: (context) => Column(
        children: [
          Expanded(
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
  static final _tight = IconButton.styleFrom(
    minimumSize: const Size(40, 48),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    overlayColor: InkTone.transparent,
  );

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    final slot = _order.indexOf(tab);
    final origin = from ?? tab;

    Widget destination(int index) {
      final selected = index == tab;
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
            icon: Mark(
              Symbols.tabGlyphs[index],
              color: selected
                  ? context.accent
                  : context.secondary.withValues(alpha: 0.35),
              size: 24,
            ),
          ),
        ),
      );
    }

    return FrostedBar(
      tint: 0.94,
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
                              color: context.accentSoft,
                              borderRadius: Corners.field,
                              border: Border.all(
                                color: context.accent,
                                width: Lines.strong,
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
  final bool floating;
  final double tint;
  const FrostedBar({
    super.key,
    required this.child,
    this.floating = false,
    this.tint = 0.94,
  });

  @override
  Widget build(BuildContext context) {
    final edge = navigationEdge(context);
    if (floating) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: InkTone.canvas,
          borderRadius: Corners.panel,
        ),
        child: ClipRRect(borderRadius: Corners.panel, child: child),
      );
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: InkTone.canvas.withValues(alpha: tint),
          shape: Border(top: edge),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}
