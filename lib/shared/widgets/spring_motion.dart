import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/design/tokens.dart';
import 'map_markers.dart';

abstract final class AppMotion {
  static const AnimationStyle sheet = AnimationStyle(
    duration: MotionDurations.sheetEnter,
    reverseDuration: MotionDurations.sheetExit,
    curve: MotionCurves.springSoft,
    reverseCurve: MotionCurves.exit,
  );
}

class SpringPress extends StatefulWidget {
  const SpringPress({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.95,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<SpringPress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || reduceMotion(context)) return widget.child;
    // Usa Listener para não disputar gestos com InkWell, GestureDetector ou scroll.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: _pressed ? MotionDurations.press : MotionDurations.spring,
        curve: _pressed ? MotionCurves.enter : MotionCurves.springSnappy,
        child: widget.child,
      ),
    );
  }
}

class ElasticPopIn extends StatefulWidget {
  const ElasticPopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = MotionDurations.spring,
    this.beginScale = 0.84,
    this.alignment = Alignment.center,
    this.curve = MotionCurves.spring,
    this.slideOffset = Offset.zero,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double beginScale;
  final Alignment alignment;
  final Curve curve;
  final Offset slideOffset;

  @override
  State<ElasticPopIn> createState() => _ElasticPopInState();
}

class _ElasticPopInState extends State<ElasticPopIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> scale = Tween<double>(
      begin: widget.beginScale,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: widget.curve));
    final Animation<double> opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    final bool hasSlide = widget.slideOffset != Offset.zero;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        Widget current = Transform.scale(
          scale: scale.value,
          alignment: widget.alignment,
          child: child,
        );
        if (hasSlide) {
          final double inv = 1.0 - Curves.easeOutCubic.transform(_controller.value);
          current = Transform.translate(
            offset: Offset(
              widget.slideOffset.dx * inv,
              widget.slideOffset.dy * inv,
            ),
            child: current,
          );
        }
        return Opacity(
          opacity: opacity.value.clamp(0.0, 1.0),
          child: current,
        );
      },
    );
  }
}
