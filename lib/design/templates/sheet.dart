import 'package:flutter/material.dart';

import '../foundation.dart';
import '../organisms/navigation.dart';
import '../molecules/controls.dart';

/// Ocupa a altura do conteúdo, até o topo. Fecha ao arrastar pelo cabeçalho ou,
/// se o conteúdo não rolar, por qualquer lugar. [headerDragOnly] reserva o
/// arraste vertical para o conteúdo.
Future<T?> sheet<T>(
  BuildContext context, {
  String title = '',
  required Widget child,
  Widget? top,
  Widget? action,
  bool showHeader = true,
  bool headerDragOnly = false,
  Color barrierColor = InkTone.scrim,
}) {
  final localTheme = Theme.of(context);
  return showGeneralDialog<T>(
    useRootNavigator: false,
    context: context,
    barrierDismissible: true,
    barrierLabel: S.close,
    barrierColor: barrierColor,
    transitionDuration: Motion.sheet,
    pageBuilder: (context, animation, secondary) => MenuScope.overlay(
      context,
      Theme(
        data: localTheme,
        child: _Sheet(
          title: title,
          showHeader: showHeader,
          headerDragOnly: headerDragOnly,
          animation: animation,
          top: top,
          action: action,
          child: child,
        ),
      ),
    ),
    transitionBuilder: (context, animation, secondary, page) => page,
  ).whenComplete(releaseFocus);
}

/// Tira o foco do campo que estava ativo, para o teclado fechar ao sair de
/// um modal ou diálogo.
void releaseFocus() => FocusManager.instance.primaryFocus?.unfocus();

Widget stack(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  spacing: Gap.m,
  children: children,
);

class _Sheet extends StatefulWidget {
  final String title;
  final bool showHeader, headerDragOnly;
  final Animation<double> animation;
  final Widget? top, action;
  final Widget child;
  const _Sheet({
    required this.animation,
    required this.title,
    required this.showHeader,
    required this.headerDragOnly,
    required this.top,
    required this.action,
    required this.child,
  });

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SingleTickerProviderStateMixin {
  int? _pointer;
  final _offset = ValueNotifier<double>(0);
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: Motion.quick,
  )..addListener(() => _offset.value = _from * (1 - _settle.value));

  double _from = 0, _start = 0, _last = 0, _speed = 0;
  Duration _at = Duration.zero;
  bool _dragging = false;

  bool _scrolls = false;

  @override
  void dispose() {
    _settle.dispose();
    _offset.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _settle.stop();
    _last = e.position.dy;
    _start = _last - _offset.value;
    _at = e.timeStamp;
    _speed = 0;
    _dragging = _offset.value > 0;
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final y = e.position.dy;
    if (!_dragging) {
      if (y - _start < Dim.dragSlop) return;
      _dragging = true;
    }
    final ms = (e.timeStamp - _at).inMicroseconds / 1000;
    if (ms > 0) _speed = (y - _last) / ms;
    _last = y;
    _at = e.timeStamp;
    final distance = y - _start;
    _offset.value = distance < 0 ? 0 : distance;
  }

  void _release(PointerEvent e, {required bool cancelled}) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (!_dragging) return;
    _dragging = false;
    final fling = e.timeStamp - _at < Motion.quick && _speed > Motion.fling;
    final close = !cancelled && (_offset.value > Dim.dismiss || fling);
    if (close && ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop();
      return;
    }
    _from = _offset.value;
    _settle.forward(from: 0);
  }

  Listener _grab(Widget child) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: (e) => _release(e, cancelled: false),
    onPointerCancel: (e) => _release(e, cancelled: true),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final header = SheetHeader(
      title: widget.title,
      onClose: () => Navigator.of(context).maybePop(),
      action: widget.action,
    );
    // Com rolagem, o arraste no corpo é da lista, e não do fechamento.
    final body = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (!widget.headerDragOnly && !_scrolls) _down(e);
      },
      onPointerMove: _move,
      onPointerUp: (e) => _release(e, cancelled: false),
      onPointerCancel: (e) => _release(e, cancelled: true),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          if (n.depth == 0) _scrolls = n.metrics.maxScrollExtent > 0;
          return false;
        },
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: Pad.sheetBody,
          child: widget.child,
        ),
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader) _grab(header),
        if (widget.top != null)
          Padding(padding: Pad.sheetTop, child: widget.top),
        Flexible(child: body),
      ],
    );
    // Mesmo cartão flutuante da barra de inserir itens do carrinho.
    final panel = FrostedBar(
      key: const ValueKey('sheet'),
      floating: true,
      tint: 0.4,
      child: content,
    );

    // A distância da transição é a altura do painel, inclusive no modo fit.
    return Padding(
      padding: EdgeInsets.only(top: media.padding.top),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(widget.animation),
          child: AnimatedBuilder(
            animation: Listenable.merge([widget.animation, _offset]),
            builder: (context, child) => Transform.translate(
              // Após soltar, percorre só o trecho que falta até a borda.
              offset: Offset(0, _offset.value * widget.animation.value),
              child: child,
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
              child: Padding(
                padding: Pad.sheetMargin.copyWith(
                  bottom: Pad.sheetMargin.bottom + media.padding.bottom,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Dim.rail),
                  child: panel,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cabeçalho dos modais: X de fechar e título alinhado à esquerda.
class SheetHeader extends StatelessWidget {
  final String title;
  final VoidCallback onClose;
  final Widget? action;
  const SheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.sheetHeader,
    child: Row(
      children: [
        closeAction(onPressed: onClose),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Type.heading,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        ?action,
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String prompt, {Widget? content}) =>
    sheet<bool>(
      context,
      title: prompt,
      child: Builder(
        builder: (c) => stack([
          ?content,
          Row(
            spacing: Gap.s,
            children: [
              Expanded(
                child: boxAction(
                  onPressed: () => Navigator.pop(c, false),
                  title: S.cancel,
                  color: c.ink,
                ),
              ),
              Expanded(
                child: SaveButton(
                  label: S.confirm,
                  onPressed: () => Navigator.pop(c, true),
                ),
              ),
            ],
          ),
        ]),
      ),
    ).then((v) => v ?? false).whenComplete(releaseFocus);
