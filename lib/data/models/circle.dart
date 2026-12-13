import '../../core/utils/map_reader.dart';

/// A private group whose members share their location with each other.
class Circle {
  const Circle({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.adminIds,
    required this.inviteCode,
    required this.inviteCodeExpiresAt,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final List<String> adminIds;
  final String inviteCode;
  final DateTime inviteCodeExpiresAt;
  final DateTime createdAt;

  bool isAdmin(String uid) => adminIds.contains(uid);
  bool hasMember(String uid) => memberIds.contains(uid);

  Circle copyWith({
    String? name,
    List<String>? memberIds,
    List<String>? adminIds,
    String? inviteCode,
    DateTime? inviteCodeExpiresAt,
  }) =>
      Circle(
        id: id,
        name: name ?? this.name,
        ownerId: ownerId,
        memberIds: memberIds ?? this.memberIds,
        adminIds: adminIds ?? this.adminIds,
        inviteCode: inviteCode ?? this.inviteCode,
        inviteCodeExpiresAt: inviteCodeExpiresAt ?? this.inviteCodeExpiresAt,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'ownerId': ownerId,
        'memberIds': memberIds,
        'adminIds': adminIds,
        'inviteCode': inviteCode,
        'inviteCodeExpiresAt': inviteCodeExpiresAt.millisecondsSinceEpoch,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  static Circle fromMap(Map<String, dynamic> map) => Circle(
        id: map.str('id'),
        name: map.str('name'),
        ownerId: map.str('ownerId'),
        memberIds: map.strings('memberIds'),
        adminIds: map.strings('adminIds'),
        inviteCode: map.str('inviteCode'),
        inviteCodeExpiresAt: map.time('inviteCodeExpiresAt'),
        createdAt: map.time('createdAt'),
      );
}
