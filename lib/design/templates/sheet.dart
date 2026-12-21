import 'package:flutter/material.dart';

import '../foundation.dart';
import '../organisms/navigation.dart';
import '../molecules/controls.dart';

/// `fit` ocupa a altura do conteúdo e fecha ao arrastar em qualquer lugar.
/// `full` sobe até o topo, com margem superior igual à barra de status, e
/// fecha ao arrastar somente pelo header.
enum SheetSize { fit, full }

/// Fecha pelo cabeçalho ou pelo toque no fundo escurecido.
Future<T?> sheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  SheetSize size = SheetSize.fit,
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
          size: size,
          animation: animation,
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
  final SheetSize size;
  final Animation<double> animation;
  final Widget child;
  const _Sheet({
    required this.animation,
    required this.title,
    required this.size,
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

  bool get _full => widget.size == SheetSize.full;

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
    final full = _full;

    final header = Padding(
      padding: Pad.sheetHeader,
      child: Row(
        children: [
          IconButton(
            tooltip: S.close,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Mark(Symbols.close, color: InkTone.border),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                widget.title,
                style: Type.heading,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
    final body = SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: Pad.sheetBody,
      child: widget.child,
    );

    final content = SafeArea(
      top: false,
      child: Column(
        mainAxisSize: full ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          full ? _grab(header) : header,
          if (full) Expanded(child: body) else Flexible(child: body),
        ],
      ),
    );
    final panel = Material(
      key: const ValueKey('sheet'),
      color: context.base,
      child: full ? content : _grab(content),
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
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Dim.rail),
                child: panel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String prompt) => showDialog<bool>(
  useRootNavigator: false,
  context: context,
  barrierColor: InkTone.scrim,
  builder: (c) => MenuScope.overlay(
    c,
    AlertDialog(
      title: Text(prompt, style: Type.lead),
      actions: [
        textAction(onPressed: () => Navigator.pop(c, false), title: S.cancel),
        primary(S.confirm, () => Navigator.pop(c, true)),
      ],
    ),
  ),
).then((v) => v ?? false).whenComplete(releaseFocus);
