import 'dart:ui';

import 'package:flutter/material.dart';

import '../foundation.dart';
import '../molecules/controls.dart';

/// Disponibiliza a navegação da tela principal às rotas abertas sobre ela.
class MenuScope extends InheritedWidget {
  final TabBarMenu? Function() menu;
  const MenuScope({super.key, required this.menu, required super.child});

  static TabBarMenu? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuScope>()?.menu();

  static Widget overlay(BuildContext context, Widget child) {
    final navigation = of(context);
    if (navigation == null) return child;
    return Column(
      children: [
        Expanded(child: child),
        navigation,
      ],
    );
  }

  @override
  bool updateShouldNotify(MenuScope oldWidget) => menu != oldWidget.menu;
}

class TabBarMenu extends StatelessWidget {
  final int tab, filter, calendarMode, calculation;
  final ValueChanged<int> onSelect, onFilter, onCalendar, onCalculation;
  final VoidCallback newEntry, newCart, openSettings;

  const TabBarMenu({
    super.key,
    required this.tab,
    required this.filter,
    required this.calendarMode,
    required this.calculation,
    required this.onCalendar,
    required this.onCalculation,
    required this.onSelect,
    required this.onFilter,
    required this.newEntry,
    required this.newCart,
    required this.openSettings,
  });

  Future<void> open(BuildContext context) async {
    _opened.value = true;
    final action = await showGeneralDialog<VoidCallback>(
      context: context,
      barrierLabel: S.close,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: Motion.slide,
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (context, animation, _) => SafeArea(
        child: Column(
          children: [
            Expanded(
              // O corte faz o painel nascer na borda de cima da barra fixa.
              child: ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                        .animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                            reverseCurve: Curves.easeInCubic,
                          ),
                        ),
                    child: panel(context),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: barHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: edge),
                child: Row(
                  children: [
                    for (var i = 0; i < _slots - 1; i++)
                      const Expanded(child: SizedBox()),
                    Expanded(
                      child: Center(
                        child: _menuButton(
                          selected: true,
                          tooltip: S.close,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    _opened.value = false;
    if (action == null || !context.mounted) return;
    action();
  }

  Widget panel(BuildContext context) {
    var side = 56.0;
    Widget item(
      Glyph glyph,
      String label,
      String? category,
      bool selected,
      VoidCallback action, {
      String? caption,
      required Color color,
    }) => NavigationItem(
      color: color,
      glyph: glyph,
      caption: caption,
      label: label,
      category: category,
      side: side,
      selected: selected,
      onTap: () => Navigator.pop(context, action),
    );
    // Cards quadrados, 4 por linha; na última linha, as vagas sobrando ficam vazias.
    // Cards na mesma linha têm a mesma altura, a do mais alto.
    Widget grid(List<Widget> items) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.s,
      children: [
        for (var i = 0; i < items.length; i += 4)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.s,
              children: [
                for (final w in items.skip(i).take(4)) Expanded(child: w),
                for (var k = items.length - i; k < 4; k++) const Spacer(),
              ],
            ),
          ),
      ],
    );

    // Desce a espessura da borda para escondê-la atrás da barra fixa, que já tem a sua.
    return Transform.translate(
      offset: const Offset(0, Lines.field),
      child: SizedBox(
        width: double.infinity,
        child: _Frosted(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.l,
              vertical: edge,
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                side = (box.maxWidth - Gap.s * 3) / 4;
                return grid([
                  item(
                    Symbols.home,
                    S.tabs[0],
                    null,
                    tab == 0,
                    () => onSelect(0),
                    color: InkTone.yellow,
                  ),
                  for (var i = 0; i < S.filters.length; i++)
                    item(
                      Symbols.filters[i],
                      S.filters[i],
                      S.entryGroup,
                      tab == 2 && filter == i,
                      () => onFilter(i),
                      caption: i == 1 ? S.calculated : null,
                      color: InkTone.green,
                    ),
                  item(
                    Symbols.add,
                    S.newEntry,
                    S.entryGroup,
                    false,
                    newEntry,
                    caption: S.newShort,
                    color: InkTone.green,
                  ),
                  for (var i = 0; i < S.views.length; i++)
                    item(
                      Symbols.views[i],
                      S.views[i],
                      S.dates,
                      tab == 1 && calendarMode == i,
                      () => onCalendar(i),
                      color: InkTone.blue,
                    ),
                  item(
                    Symbols.cart,
                    S.tabs[3],
                    S.cart,
                    tab == 3,
                    () => onSelect(3),
                    caption: S.cartList,
                    color: InkTone.red,
                  ),
                  item(
                    Symbols.add,
                    S.newCart,
                    S.cart,
                    false,
                    newCart,
                    caption: S.newShort,
                    color: InkTone.red,
                  ),
                  item(
                    Symbols.tools,
                    S.tools,
                    null,
                    tab == 4 && calculation == -1,
                    () => onCalculation(-1),
                    color: InkTone.orange,
                  ),
                  for (var i = 0; i < S.modes.length; i++)
                    item(
                      Symbols.calculations[i],
                      S.modes[i],
                      S.calculatorGroup,
                      tab == 4 && calculation == i,
                      () => onCalculation(i),
                      color: InkTone.orange,
                    ),
                  item(
                    Symbols.settings,
                    S.settings,
                    null,
                    false,
                    openSettings,
                    caption: 'Ajustes',
                    color: InkTone.lilac,
                  ),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }

  static const barHeight = 64.0;

  // Mesmo tamanho para o botão da barra e o do painel, para trocarem no mesmo lugar.
  static final _tight = IconButton.styleFrom(
    minimumSize: const Size(40, 48),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  // Verdadeiro enquanto o painel expansível está aberto.
  static final _opened = ValueNotifier<bool>(false);

  // Lado da caixa de seleção que se move por trás dos botões da barra.
  static const _box = 44.0;
  // Cinco abas e o botão de menu, cada um em uma fatia igual da barra.
  static const _slots = 6;

  static BoxDecoration _selectionDecoration(bool selected, Color color) =>
      BoxDecoration(
        color: selected ? InkTone.blue.withValues(alpha: .09) : null,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? color.withValues(alpha: .75) : Colors.transparent,
          width: Lines.field,
        ),
      );

  static Widget _menuButton({
    required bool selected,
    required VoidCallback onPressed,
    String? tooltip,
  }) => IconButton(
    tooltip: tooltip,
    padding: EdgeInsets.zero,
    style: _tight,
    onPressed: onPressed,
    icon: AnimatedContainer(
      duration: Motion.slide,
      width: _box,
      height: _box,
      alignment: Alignment.center,
      decoration: _selectionDecoration(selected, InkTone.lilac),
      child: const Icon(
        Icons.more_horiz_rounded,
        size: 24,
        color: InkTone.lilac,
      ),
    ),
  );

  /// Padding horizontal da barra fixa, o mesmo do painel expansível.
  static const edge = Gap.xl;

  // Posição de cada aba na barra; o botão de menu é a última fatia.
  int _slotOf(int index) => const {0: 0, 2: 1, 1: 2, 3: 3, 4: 4}[index]!;

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    const menuSlot = _slots - 1;

    Widget destination(int index, Color color) => Expanded(
      child: Center(
        child: IconButton(
          tooltip: current ? (index == 2 ? S.accounts : S.tabs[index]) : null,
          padding: EdgeInsets.zero,
          style: _tight,
          onPressed: () => onSelect(index),
          icon: Mark(Symbols.tabs[index], color: color, size: 24),
        ),
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _opened,
      builder: (_, opened, _) {
        final slot = opened ? menuSlot : _slotOf(tab);
        final color = opened
            ? InkTone.lilac
            : const {
                0: InkTone.yellow,
                1: InkTone.blue,
                2: InkTone.green,
                3: InkTone.red,
                4: InkTone.orange,
              }[tab]!;
        return FrostedBar(
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: barHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: edge),
                child: LayoutBuilder(
                  builder: (_, box) {
                    final slotWidth = box.maxWidth / _slots;
                    return Stack(
                      children: [
                        // Caixa única que desliza e troca de cor entre os botões.
                        AnimatedPositioned(
                          duration: Motion.slide,
                          curve: Curves.easeOutCubic,
                          left: slotWidth * slot + (slotWidth - _box) / 2,
                          top: (barHeight - _box) / 2,
                          width: _box,
                          height: _box,
                          child: AnimatedContainer(
                            duration: Motion.slide,
                            decoration: _selectionDecoration(true, color),
                          ),
                        ),
                        Row(
                          children: [
                            destination(0, InkTone.yellow),
                            destination(2, InkTone.green),
                            destination(1, InkTone.blue),
                            destination(3, InkTone.red),
                            destination(4, InkTone.orange),
                            Expanded(
                              child: Center(
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _opened,
                                  builder: (_, opened, child) => Opacity(
                                    opacity: opened ? 0 : 1,
                                    child: child,
                                  ),
                                  child: _menuButton(
                                    selected: false,
                                    tooltip: current ? S.menu : null,
                                    onPressed: () => open(context),
                                  ),
                                ),
                              ),
                            ),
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
      },
    );
  }
}

class FrostedBar extends StatelessWidget {
  final Widget child;
  // Cartão com cantos arredondados e contorno em toda a volta.
  final bool floating;
  const FrostedBar({super.key, required this.child, this.floating = false});

  @override
  Widget build(BuildContext context) => floating
      ? _Frosted(borderRadius: Corners.panel, openBottom: true, child: child)
      : _Frosted(bar: true, child: child);
}

/// Fundo translúcido compartilhado pelas barras e pelo menu expansivo.
class _Frosted extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final bool bar, openBottom;
  const _Frosted({
    required this.child,
    this.borderRadius,
    this.bar = false,
    this.openBottom = false,
  });

  @override
  Widget build(BuildContext context) {
    final edge =
        Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide ??
        const BorderSide(color: InkTone.border, width: Lines.field);
    if (openBottom) {
      final radius = borderRadius!.topLeft.x;
      return ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: CustomPaint(
            foregroundPainter: _OpenEdgePainter(edge, radius),
            child: Material(
              color: context.surface.withValues(alpha: 0.6),
              child: child,
            ),
          ),
        ),
      );
    }
    final clipped = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Material(
        color: context.surface.withValues(alpha: 0.6),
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

/// Contorno sem a base: topo arredondado e laterais, que descem até a borda de baixo da barra.
class _OpenEdgePainter extends CustomPainter {
  final BorderSide edge;
  final double radius;
  const _OpenEdgePainter(this.edge, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final inset = edge.width / 2;
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, size.height));
    final rect = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height + radius,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      ),
      Paint()
        ..color = edge.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = edge.width,
    );
  }

  @override
  bool shouldRepaint(_OpenEdgePainter old) =>
      old.edge != edge || old.radius != radius;
}
