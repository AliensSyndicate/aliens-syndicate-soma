enum PushType { joinRequest, arrivedSafe, followRequest, event, unknown }

/// Dados que acompanham uma notificação push. Nunca há localização aqui: só o
/// bastante para abrir a tela certa.
class PushPayload {
  const PushPayload({
    required this.type,
    this.groupId,
    this.requesterUid,
    this.fromUid,
    this.eventId,
  });

  final PushType type;
  final String? groupId;
  final String? requesterUid;
  final String? fromUid;

  /// Id do evento de grupo (chegada/saída/viagem): é também o `tag` da notificação.
  final String? eventId;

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
        'event' => PushType.event,
        _ => PushType.unknown,
      },
      groupId: s('groupId'),
      requesterUid: s('requesterUid'),
      fromUid: s('fromUid'),
      eventId: s('eventId'),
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
