enum PushType { joinRequest, arrivedSafe, followRequest, unknown }

/// Dados que acompanham uma notificação push. Nunca há localização aqui: só o
/// bastante para abrir a tela certa.
class PushPayload {
  const PushPayload({
    required this.type,
    this.groupId,
    this.requesterUid,
    this.fromUid,
  });

  final PushType type;
  final String? groupId;
  final String? requesterUid;
  final String? fromUid;

  static PushPayload fromData(Map<String, dynamic>? data) {
    final Map<String, dynamic> d = data ?? const <String, dynamic>{};
    String? s(String k) {
      final Object? v = d[k];
      return v is String && v.isNotEmpty ? v : null;
    }

    return PushPayload(
      type: switch (s('type')) {
        'joinRequest' => PushType.joinRequest,
        'arrivedSafe' => PushType.arrivedSafe,
        'followRequest' => PushType.followRequest,
        _ => PushType.unknown,
      },
      groupId: s('groupId'),
      requesterUid: s('requesterUid'),
      fromUid: s('fromUid'),
    );
  }
}

/// Mensagem recebida com o app aberto (o sistema não a exibe sozinho).
class PushMessage {
  const PushMessage({required this.title, required this.body, required this.payload});

  final String title;
  final String body;
  final PushPayload payload;
}
