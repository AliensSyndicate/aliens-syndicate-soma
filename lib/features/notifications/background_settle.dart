import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../finance/domain/ledger.dart';

const settleAction = 'settle';
const settlePortName = 'soma/settle';

Future<File> _activeBoxFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/active_box');

/// Guarda qual caixa está em uso, pois o segundo plano não conhece o usuário logado.
Future<void> rememberActiveBox(String name) async =>
    (await _activeBoxFile()).writeAsString(name);

/// Quita a ocorrência direto na caixa; devolve false se não havia o que quitar.
Future<bool> settleInBox(Box<String> box, String id) async {
  final raw = box.get('ledger');
  if (raw == null) return false;
  final book = Ledger.decode(raw);
  if (!book.settle(id, DateTime.now())) return false;
  await box.put('ledger', book.encode());
  return true;
}

/// Botão "Concluir" da notificação, executado sem abrir o app.
@pragma('vm:entry-point')
Future<void> settleFromNotification(NotificationResponse response) async {
  final id = response.payload;
  if (response.actionId != settleAction || id == null) return;
  // App vivo: quem grava é ele, para não haver duas cópias da mesma caixa.
  final live = IsolateNameServer.lookupPortByName(settlePortName);
  if (live != null) {
    live.send(id);
    return;
  }
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  await Hive.initFlutter();
  final file = await _activeBoxFile();
  if (!await file.exists()) return;
  final box = await Hive.openBox<String>(await file.readAsString());
  try {
    await settleInBox(box, id);
  } finally {
    await box.close();
  }
}

/// Recebe, no app aberto, os pedidos de conclusão vindos da notificação.
ReceivePort listenForSettle(void Function(String id) onSettle) {
  final port = ReceivePort();
  IsolateNameServer.removePortNameMapping(settlePortName);
  IsolateNameServer.registerPortWithName(port.sendPort, settlePortName);
  port.listen((message) {
    if (message is String) onSettle(message);
  });
  return port;
}
