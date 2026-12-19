import 'package:flutter/material.dart';

import '../foundation.dart';

class AnimatedItem {
  final Object key;
  final Widget child;
  const AnimatedItem(this.key, this.child);
}

/// Coluna que anima a entrada e a saída de itens: quem chega abre espaço,
/// quem sai encolhe e os demais deslizam para ocupar o lugar.
class AnimatedItems extends StatefulWidget {
  final List<AnimatedItem> items;
  final double gap;
  const AnimatedItems(this.items, {super.key, this.gap = Gap.s});

  @override
  State<AnimatedItems> createState() => _AnimatedItemsState();
}

class _Slot {
  final Object key;
  Widget child;
  bool removing = false;
  final bool animateIn;
  _Slot(this.key, this.child, {this.animateIn = false});
}

class _AnimatedItemsState extends State<AnimatedItems> {
  late List<_Slot> slots = [
    for (final i in widget.items) _Slot(i.key, i.child),
  ];

  @override
  void didUpdateWidget(AnimatedItems old) {
    super.didUpdateWidget(old);
    final keys = [for (final i in widget.items) i.key];
    final byKey = {for (final s in slots) s.key: s};
    final merged = <_Slot>[];
    final emitted = <Object>{};
    var next = 0;
    void emitUntil(int last) {
      while (next <= last) {
        final item = widget.items[next++];
        if (!emitted.add(item.key)) continue;
        final existing = byKey[item.key];
        if (existing != null) {
          existing.child = item.child;
          existing.removing = false;
          merged.add(existing);
        } else {
          merged.add(_Slot(item.key, item.child, animateIn: true));
        }
      }
    }

    for (final slot in slots) {
      final index = keys.indexOf(slot.key);
      if (index < 0) {
        slot.removing = true;
        if (emitted.add(slot.key)) merged.add(slot);
      } else {
        emitUntil(index);
      }
    }
    emitUntil(widget.items.length - 1);
    slots = merged;
  }

  void _gone(_Slot slot) {
    if (mounted && slot.removing) setState(() => slots.remove(slot));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final slot in slots)
        _SlotView(
          key: ValueKey(slot.key),
          removing: slot.removing,
          animateIn: slot.animateIn,
          gap: widget.gap,
          onGone: () => _gone(slot),
          child: slot.child,
        ),
    ],
  );
}

class _SlotView extends StatefulWidget {
  final bool removing, animateIn;
  final double gap;
  final VoidCallback onGone;
  final Widget child;
  const _SlotView({
    super.key,
    required this.removing,
    required this.animateIn,
    required this.gap,
    required this.onGone,
    required this.child,
  });

  @override
  State<_SlotView> createState() => _SlotViewState();
}

class _SlotViewState extends State<_SlotView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: widget.animateIn ? 0 : 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animateIn) _controller.forward();
  }

  @override
  void didUpdateWidget(_SlotView old) {
    super.didUpdateWidget(old);
    if (widget.removing && !old.removing) {
      _controller.reverse().whenComplete(() {
        if (mounted && widget.removing) widget.onGone();
      });
    } else if (!widget.removing && old.removing) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _curve,
    alignment: Alignment.topCenter,
    child: FadeTransition(
      opacity: _curve,
      child: IgnorePointer(
        ignoring: widget.removing,
        child: Padding(
          padding: EdgeInsets.only(top: widget.gap),
          child: widget.child,
        ),
      ),
    ),
  );
}
