import 'dart:async';

import 'package:flutter/material.dart';

import '../foundation.dart';

enum MessageStatus { success, info, error }

final _current = Expando<OverlayEntry>();

void message(
  BuildContext context,
  String text, {
  required MessageStatus status,
}) => showMessage(Overlay.of(context, rootOverlay: true), text, status: status);

/// Aviso do topo da tela; um novo substitui o anterior.
/// Recebe o overlay raiz para continuar valendo depois que a tela fecha.
void showMessage(
  OverlayState overlay,
  String text, {
  required MessageStatus status,
  VoidCallback? undo,
}) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Message(
      text: text,
      status: status,
      undo: undo,
      onGone: () {
        if (_current[overlay] != entry) return;
        _current[overlay] = null;
        entry
          ..remove()
          ..dispose();
      },
    ),
  );
  _current[overlay]
    ?..remove()
    ..dispose();
  _current[overlay] = entry;
  overlay.insert(entry);
}

class _Message extends StatefulWidget {
  final String text;
  final MessageStatus status;
  final VoidCallback? undo;
  final VoidCallback onGone;
  const _Message({
    required this.text,
    required this.status,
    required this.undo,
    required this.onGone,
  });

  @override
  State<_Message> createState() => _MessageState();
}

class _MessageState extends State<_Message>
    with SingleTickerProviderStateMixin {
  late final slide = AnimationController(vsync: this, duration: Motion.slide)
    ..forward();
  late final Timer timer;
  bool leaving = false;

  @override
  void initState() {
    super.initState();
    timer = Timer(widget.undo == null ? Motion.message : Motion.undo, leave);
  }

  @override
  void dispose() {
    timer.cancel();
    slide.dispose();
    super.dispose();
  }

  void leave() {
    if (leaving) return;
    leaving = true;
    slide.reverse().then((_) => widget.onGone());
  }

  @override
  Widget build(BuildContext context) {
    final (title, fill) = switch (widget.status) {
      MessageStatus.success => (S.messageSuccess, InkTone.green),
      MessageStatus.info => (S.messageInfo, InkTone.blue),
      MessageStatus.error => (S.messageError, InkTone.red),
    };
    final undo = widget.undo;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: slide, curve: Curves.easeOutCubic)),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: Pad.page,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Dim.rail),
                child: Dismissible(
                  key: const ValueKey('message'),
                  direction: DismissDirection.up,
                  onDismissed: (_) => widget.onGone(),
                  child: Material(
                    color: fill,
                    borderRadius: Corners.card,
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: Padding(
                        padding: Pad.panel,
                        child: Row(
                          spacing: Gap.s,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    title,
                                    style: Type.lead.copyWith(
                                      color: InkTone.canvas,
                                    ),
                                  ),
                                  Text(
                                    widget.text,
                                    style: Type.body.copyWith(
                                      color: InkTone.canvas,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (undo != null)
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: InkTone.canvas,
                                ),
                                onPressed: () {
                                  if (leaving) return;
                                  undo();
                                  leave();
                                },
                                child: const Text(S.undo),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
