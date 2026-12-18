import 'group_billing.dart';

/// Assinatura Plus de um grupo, como o servidor a grava em
/// `groupSubscriptions/{groupId}` (só o webhook escreve; o app apenas lê).
class GroupSubscription {
  const GroupSubscription({
    required this.groupId,
    required this.ownerUid,
    required this.maxMembers,
    required this.paidThrough,
    required this.activeUntil,
    required this.deleteAfter,
    this.cancelledVoluntarily = false,
    this.billingIssue = false,
    this.ended = false,
    this.groupName,
  });

  final String groupId;

  /// Titular: quem paga e administra o grupo.
  final String ownerUid;
  final int maxMembers;

  /// Fim do período pago.
  final DateTime paidThrough;

  /// Até aqui o grupo segue ativo (período + tolerância).
  final DateTime activeUntil;

  /// Depois disso o grupo é apagado, se nada for regularizado.
  final DateTime deleteAfter;
  final bool cancelledVoluntarily;
  final bool billingIssue;

  /// O titular saiu: o grupo foi encerrado (e nenhuma renovação o reativa).
  final bool ended;
  final String? groupName;

  bool isPayer(String? uid) => uid != null && uid == ownerUid;

  GroupAccessStatus statusAt(DateTime now) {
    if (now.isBefore(activeUntil)) return GroupAccessStatus.active;
    if (now.isBefore(deleteAfter)) return GroupAccessStatus.inactive;
    return GroupAccessStatus.deleted;
  }

  /// Ativo, mas já passou do vencimento: a renovação falhou e a tolerância corre.
  bool inGracePeriod(DateTime now) =>
      billingIssue && now.isAfter(paidThrough) && now.isBefore(activeUntil);

  static GroupSubscription? fromMap(String groupId, Map<String, dynamic>? m) {
    if (m == null) return null;
    DateTime? ms(Object? v) =>
        v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
    final DateTime? paid = ms(m['paidThrough']);
    final DateTime? active = ms(m['activeUntil']);
    final DateTime? del = ms(m['deleteAfter']);
    final Object? max = m['maxMembers'];
    final Object? owner = m['ownerUid'];
    if (paid == null ||
        active == null ||
        del == null ||
        max is! num ||
        owner is! String) {
      return null;
    }
    return GroupSubscription(
      groupId: groupId,
      ownerUid: owner,
      maxMembers: max.toInt(),
      paidThrough: paid,
      activeUntil: active,
      deleteAfter: del,
      cancelledVoluntarily: m['cancelledVoluntarily'] == true,
      billingIssue: m['billingIssue'] == true,
      ended: m['ended'] == true,
      groupName: m['groupName'] as String?,
    );
  }
}
