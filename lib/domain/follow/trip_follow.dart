import '../../core/utils/map_reader.dart';

enum TripFollowStatus { pending, approved }

/// "Acompanhar" (Plus): [followerUid] pede para acompanhar a viagem de
/// [targetUid]. Só vale com o aceite explícito dele, por tempo limitado
/// ([expiresAt]), e qualquer um dos dois pode encerrar a qualquer momento.
class TripFollow {
  const TripFollow({
    required this.groupId,
    required this.followerUid,
    required this.targetUid,
    required this.status,
    required this.createdAt,
    this.expiresAt,
  });

  /// Duração máxima de um aceite (as regras do servidor também limitam).
  static const Duration maxDuration = Duration(hours: 12);

  final String groupId;
  final String followerUid;
  final String targetUid;
  final TripFollowStatus status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  String get id => '${followerUid}_$targetUid';

  bool get isPending => status == TripFollowStatus.pending;

  /// Aceito e ainda dentro do prazo.
  bool isGranted(DateTime now) =>
      status == TripFollowStatus.approved &&
      expiresAt != null &&
      now.isBefore(expiresAt!);

  Map<String, dynamic> toMap() => <String, dynamic>{
    'followerUid': followerUid,
    'targetUid': targetUid,
    'status': status.name,
    'createdAt': createdAt.millisecondsSinceEpoch,
    if (expiresAt != null) 'expiresAt': expiresAt!.millisecondsSinceEpoch,
  };

  static TripFollow fromMap(String groupId, Map<String, dynamic> m) {
    final int? exp = m.intOrNull('expiresAt');
    return TripFollow(
      groupId: groupId,
      followerUid: m.str('followerUid'),
      targetUid: m.str('targetUid'),
      status: m.strOrNull('status') == 'approved'
          ? TripFollowStatus.approved
          : TripFollowStatus.pending,
      createdAt: m.time('createdAt'),
      expiresAt: exp == null ? null : DateTime.fromMillisecondsSinceEpoch(exp),
    );
  }
}
