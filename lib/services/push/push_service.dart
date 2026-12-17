import 'dart:async';

import '../../domain/push/push_payload.dart';

/// Notificações push (FCM): registra este aparelho para a pessoa logada, entrega
/// o que chega com o app aberto e o toque que abriu o app.
abstract interface class PushService {
  /// Registra o aparelho de [uid] (token + idioma). Idempotente.
  Future<void> register({required String uid, required String locale});

  /// Remove o registro ao sair da conta: o aparelho para de receber avisos dela.
  Future<void> unregister(String uid);

  /// Mensagens recebidas com o app em primeiro plano.
  Stream<PushMessage> get foreground;

  /// Toques em notificações (app em segundo plano ou fechado).
  Stream<PushPayload> get taps;

  /// "Cheguei bem": avisa os outros membros dos grupos escolhidos (ou de todos).
  Future<void> sendArrivedSafe({List<String>? groupIds});
}

/// Sem push (Firebase indisponível).
class NoopPushService implements PushService {
  const NoopPushService();

  @override
  Future<void> register({required String uid, required String locale}) async {}

  @override
  Future<void> unregister(String uid) async {}

  @override
  Stream<PushMessage> get foreground => const Stream<PushMessage>.empty();

  @override
  Stream<PushPayload> get taps => const Stream<PushPayload>.empty();

  @override
  Future<void> sendArrivedSafe({List<String>? groupIds}) async {}
}

/// Para testes: guarda o que o app pediu e permite simular o que chega.
class MemoryPushService implements PushService {
  final Map<String, String> registered = <String, String>{};
  final List<List<String>?> arrivedSafeCalls = <List<String>?>[];
  final StreamController<PushMessage> _foreground =
      StreamController<PushMessage>.broadcast();
  final StreamController<PushPayload> _taps =
      StreamController<PushPayload>.broadcast();

  void deliver(PushMessage message) => _foreground.add(message);

  void tap(PushPayload payload) => _taps.add(payload);

  @override
  Future<void> register({required String uid, required String locale}) async =>
      registered[uid] = locale;

  @override
  Future<void> unregister(String uid) async => registered.remove(uid);

  @override
  Stream<PushMessage> get foreground => _foreground.stream;

  @override
  Stream<PushPayload> get taps => _taps.stream;

  @override
  Future<void> sendArrivedSafe({List<String>? groupIds}) async =>
      arrivedSafeCalls.add(groupIds);
}
