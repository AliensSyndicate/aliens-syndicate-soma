import '../../core/utils/map_reader.dart';
import 'member_location.dart';

class GroupMember {
  const GroupMember({
    required this.uid,
    required this.groupId,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.sharingLocation = true,
    this.location,
    this.liveWatchUntil,
    required this.joinedAt,
  });

  final String uid;
  final String groupId;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final bool sharingLocation;
  final MemberLocation? location;

  /// Quando futuro, indica que alguém selecionou este membro no mapa solicitando atualizações em alta frequência.
  final DateTime? liveWatchUntil;
  final DateTime joinedAt;

  bool isLiveWatchedAt(DateTime now) =>
      liveWatchUntil != null && liveWatchUntil!.isAfter(now);

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String a = firstName.isNotEmpty ? firstName[0] : '';
    final String b = lastName.isNotEmpty ? lastName[0] : '';
    final String value = (a + b).toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  GroupMember copyWith({
    String? firstName,
    String? lastName,
    String? photoUrl,
    bool? sharingLocation,
    MemberLocation? location,
    DateTime? liveWatchUntil,
    bool clearLiveWatch = false,
    bool clearLocation = false,
  }) => GroupMember(
    uid: uid,
    groupId: groupId,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    photoUrl: photoUrl ?? this.photoUrl,
    sharingLocation: sharingLocation ?? this.sharingLocation,
    location: clearLocation ? null : (location ?? this.location),
    liveWatchUntil: clearLiveWatch
        ? null
        : (liveWatchUntil ?? this.liveWatchUntil),
    joinedAt: joinedAt,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'uid': uid,
    'groupId': groupId,
    'firstName': firstName,
    'lastName': lastName,
    'photoUrl': photoUrl,
    'sharingLocation': sharingLocation,
    'location': location?.toMap(),
    'liveWatchUntil': liveWatchUntil?.millisecondsSinceEpoch,
    'joinedAt': joinedAt.millisecondsSinceEpoch,
  };

  static GroupMember fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? loc = map.mapOrNull('location');
    return GroupMember(
      uid: map.str('uid'),
      groupId: map.str('groupId'),
      firstName: map.str('firstName'),
      lastName: map.str('lastName'),
      photoUrl: map.strOrNull('photoUrl'),
      sharingLocation: map.boolean('sharingLocation', true),
      location: loc == null ? null : MemberLocation.fromMap(loc),
      liveWatchUntil: map.timeOrNull('liveWatchUntil'),
      joinedAt: map.time('joinedAt'),
    );
  }
}
