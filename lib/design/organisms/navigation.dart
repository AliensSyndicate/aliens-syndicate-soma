import 'dart:ui';

import 'package:flutter/gestures.dart';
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
    return Stack(fit: StackFit.expand, children: [child, navigation]);
  }

  @override
  bool updateShouldNotify(MenuScope oldWidget) => menu != oldWidget.menu;
}

class TabBarMenu extends StatelessWidget {
  final ValueNotifier<Alignment> position;
  final ValueChanged<Alignment> onMove;
  final int tab, filter, calendarMode, calculation;
  final ValueChanged<int> onSelect, onFilter, onCalendar, onCalculation;
  final VoidCallback newEntry, newCart;

  const TabBarMenu({
    super.key,
    required this.position,
    required this.onMove,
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
  });

  Glyph get icon => switch (tab) {
    1 => Symbols.views[calendarMode],
    2 => Symbols.filters[filter],
    4 => Symbols.calculations[calculation],
    _ => Symbols.tabs[tab],
  };

  Future<void> open(BuildContext context) async {
    final action = await showGeneralDialog<VoidCallback>(
      context: context,
      barrierLabel: S.close,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 460),
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (context, animation, _) => _MenuDock(
        position: position,
        onMove: onMove,
        panel: (anchor) => AnimatedBuilder(
          animation: animation,
          child: panel(context, animation),
          builder: (_, child) {
            final t = _progress(animation);
            final width = t < .16
                ? lerpDouble(.74, .56, Curves.easeInOut.transform(t / .16))!
                : lerpDouble(
                    .56,
                    1,
                    Curves.easeOutBack.transform((t - .16) / .84),
                  )!;
            final height = lerpDouble(
              .12,
              1,
              const Cubic(.26, .32, .22, 1.32).transform(t),
            )!;
            return Opacity(
              opacity: const Interval(0, .14).transform(t),
              child: Transform.translate(
                offset: Offset(
                  0,
                  anchor.y * 10 * (1 - const Interval(.2, .65).transform(t)),
                ),
                child: Transform.scale(
                  alignment: Alignment(0, anchor.y),
                  scaleX: width,
                  scaleY: height,
                  child: child,
                ),
              ),
            );
          },
        ),
        button: AnimatedBuilder(
          animation: animation,
          child: button(context, animation),
          builder: (_, child) {
            final t = _progress(animation);
            final pulse = t < .2
                ? Curves.easeOut.transform(t / .2)
                : 1 - Curves.easeOutBack.transform((t - .2) / .8);
            return Transform.scale(scale: 1 + .25 * pulse, child: child);
          },
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    action();
  }

  // A volta comprime o painel logo ao toque e termina sem deixar uma barra.
  double _progress(Animation<double> animation) {
    final t = animation.value;
    if (animation.status == AnimationStatus.reverse) {
      return const Interval(.32, 1, curve: Curves.easeInCubic).transform(t);
    }
    return t;
  }

  Widget panel(BuildContext context, Animation<double> animation) {
    Widget item(
      Glyph glyph,
      String label,
      bool selected,
      VoidCallback action, {
      String? caption,
    }) => Expanded(
      child: NavigationItem(
        glyph: glyph,
        caption: caption,
        label: label,
        selected: selected,
        onTap: () => Navigator.pop(context, action),
      ),
    );
    Widget group(String title, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.s,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.s),
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
        ),
        for (var offset = 0; offset < items.length; offset += 4)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...items.skip(offset).take(4),
              for (var i = items.length - offset; i < 4; i++) const Spacer(),
            ],
          ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: _Frosted(
        borderRadius: BorderRadius.circular(24),
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, child) {
            final t = _progress(animation);
            final reveal = const Interval(
              .12,
              .55,
              curve: Curves.easeInOut,
            ).transform(t);
            final blur = 9 * (1 - reveal);
            return Opacity(
              opacity: reveal,
              child: ImageFiltered(
                enabled: blur > 0,
                imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: child,
              ),
            );
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              vertical: Gap.l,
              horizontal: Gap.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Gap.l,
              children: [
                group(S.entryGroup, [
                  for (var i = 0; i < S.filters.length; i++)
                    item(
                      Symbols.filters[i],
                      S.filters[i],
                      tab == 2 && filter == i,
                      () => onFilter(i),
                      caption: i == 1 ? S.calculated : null,
                    ),
                  item(
                    Symbols.add,
                    S.newEntry,
                    false,
                    newEntry,
                    caption: S.newShort,
                  ),
                ]),
                group(S.calculatorGroup, [
                  for (var i = 0; i < S.modes.length; i++)
                    item(
                      Symbols.calculations[i],
                      S.modes[i],
                      tab == 4 && calculation == i,
                      () => onCalculation(i),
                    ),
                ]),
                group(S.dates, [
                  for (var i = 0; i < S.views.length; i++)
                    item(
                      Symbols.views[i],
                      S.views[i],
                      tab == 1 && calendarMode == i,
                      () => onCalendar(i),
                    ),
                ]),
                group(S.cart, [
                  item(
                    Symbols.cart,
                    S.tabs[3],
                    tab == 3,
                    () => onSelect(3),
                    caption: S.cartList,
                  ),
                  item(
                    Symbols.add,
                    S.newCart,
                    false,
                    newCart,
                    caption: S.newShort,
                  ),
                ]),
                group(S.general, [
                  item(Symbols.home, S.tabs[0], tab == 0, () => onSelect(0)),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget button(BuildContext context, [Animation<double>? animation]) =>
      _Frosted(
        shape: BoxShape.circle,
        child: IconButton(
          style: IconButton.styleFrom(shape: const CircleBorder()),
          tooltip: animation == null ? S.menu : S.close,
          constraints: const BoxConstraints.tightFor(
            width: Dim.menuButton,
            height: Dim.menuButton,
          ),
          onPressed: animation == null
              ? () => open(context)
              : () => Navigator.pop(context),
          icon: animation == null
              ? Mark(icon, color: context.ink)
              : AnimatedBuilder(
                  animation: animation,
                  builder: (_, _) {
                    final t = _progress(animation);
                    final turn = Curves.easeOutBack.transform(t);
                    final mix = const Interval(0, .23).transform(t);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: 1 - mix,
                          child: Mark(icon, color: context.ink),
                        ),
                        Opacity(
                          opacity: mix,
                          child: Transform.rotate(
                            angle: (turn - 1) * .785398,
                            child: Mark(Symbols.close, color: context.ink),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!(ModalRoute.isCurrentOf(context) ?? true)) {
      return const SizedBox.shrink();
    }
    return _MenuDock(
      position: position,
      onMove: onMove,
      button: Material(type: MaterialType.transparency, child: button(context)),
    );
  }
}

/// Fundo translúcido da barra de navegação original.
class _Frosted extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  const _Frosted({
    required this.child,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context) {
    final edge =
        Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide ??
        const BorderSide(color: InkTone.border, width: Lines.field);
    final clipped = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Material(
        color: context.surface.withValues(alpha: 0.6),
        shape: shape == BoxShape.circle
            ? CircleBorder(side: edge)
            : RoundedRectangleBorder(side: edge, borderRadius: borderRadius!),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
    return shape == BoxShape.circle
        ? ClipOval(child: clipped)
        : ClipRRect(borderRadius: borderRadius!, child: clipped);
  }
}

class _MenuDock extends StatefulWidget {
  final ValueNotifier<Alignment> position;
  final ValueChanged<Alignment> onMove;
  final Widget button;
  final Widget Function(Alignment)? panel;

  const _MenuDock({
    required this.position,
    required this.onMove,
    required this.button,
    this.panel,
  });

  @override
  State<_MenuDock> createState() => _MenuDockState();
}

class _MenuDockState extends State<_MenuDock> {
  Alignment? drag;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding:
          Pad.panel +
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth - Dim.menuButton;
          final height = bounds.maxHeight - Dim.menuButton;
          return ValueListenableBuilder<Alignment>(
            valueListenable: widget.position,
            builder: (context, anchor, button) {
              final panel = widget.panel;
              const inset = Dim.menuButton + Gap.l;
              final stacked = bounds.maxWidth < 328 && anchor.y.abs() > .6;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (panel != null)
                    Padding(
                      padding: stacked
                          ? EdgeInsets.only(
                              top: anchor.y < 0 ? inset : 0,
                              bottom: anchor.y > 0 ? inset : 0,
                            )
                          : EdgeInsets.only(
                              left: anchor.x < 0 ? inset : 0,
                              right: anchor.x > 0 ? inset : 0,
                            ),
                      child: Align(alignment: anchor, child: panel(anchor)),
                    ),
                  AnimatedAlign(
                    alignment: drag ?? anchor,
                    duration: drag == null ? Motion.quick : Duration.zero,
                    curve: Curves.easeOutCubic,
                    child: GestureDetector(
                      dragStartBehavior: DragStartBehavior.down,
                      onPanUpdate: (details) {
                        final current = drag ?? anchor;
                        setState(
                          () => drag = Alignment(
                            width <= 0
                                ? anchor.x
                                : (current.x + 2 * details.delta.dx / width)
                                      .clamp(-1.0, 1.0),
                            height <= 0
                                ? anchor.y
                                : (current.y + 2 * details.delta.dy / height)
                                      .clamp(-1.0, 1.0),
                          ),
                        );
                      },
                      onPanCancel: () => setState(() => drag = null),
                      onPanEnd: (_) {
                        final end = drag;
                        if (end == null) return;
                        widget.onMove(Alignment(end.x < 0 ? -1 : 1, end.y));
                        setState(() => drag = null);
                      },
                      child: button,
                    ),
                  ),
                ],
              );
            },
            child: widget.button,
          );
        },
      ),
    ),
  );
}
