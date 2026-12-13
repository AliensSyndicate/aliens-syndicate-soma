import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Waits for [frames] frames, then writes the boundary under [key] as PNG.
Future<void> captureAfterFrames(GlobalKey key, String path, {required int frames}) async {
  for (int i = 0; i < frames; i++) {
    SchedulerBinding.instance.scheduleFrame();
    await SchedulerBinding.instance.endOfFrame;
  }
  final RenderObject? object = key.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) {
    stderr.writeln('Screenshot failed: nothing rendered');
    return;
  }
  final double ratio = WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
  final ui.Image image = await object.toImage(pixelRatio: ratio);
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  if (png == null) return;
  final File file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
}
