import '../../core/utils/map_reader.dart';
import 'member_location.dart';
import 'member_role.dart';

/// A person inside a circle, with the location they share with it.
class CircleMember {
  const CircleMember({
    required this.uid,
    required this.circleId,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.role = MemberRole.other,
    this.isAdmin = false,
    this.sharingLocation = true,
    this.location,
    required this.joinedAt,
  });

  final String uid;
  final String circleId;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final MemberRole role;
  final bool isAdmin;
  final bool sharingLocation;
  final MemberLocation? location;
  final DateTime joinedAt;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String a = firstName.isNotEmpty ? firstName[0] : '';
    final String b = lastName.isNotEmpty ? lastName[0] : '';
    final String value = (a + b).toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  CircleMember copyWith({
    String? firstName,
    String? lastName,
    String? photoUrl,
    MemberRole? role,
    bool? isAdmin,
    bool? sharingLocation,
    MemberLocation? location,
  }) =>
      CircleMember(
        uid: uid,
        circleId: circleId,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        photoUrl: photoUrl ?? this.photoUrl,
        role: role ?? this.role,
        isAdmin: isAdmin ?? this.isAdmin,
        sharingLocation: sharingLocation ?? this.sharingLocation,
        location: location ?? this.location,
        joinedAt: joinedAt,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'uid': uid,
        'circleId': circleId,
        'firstName': firstName,
        'lastName': lastName,
        'photoUrl': photoUrl,
        'role': role.name,
        'isAdmin': isAdmin,
        'sharingLocation': sharingLocation,
        'location': location?.toMap(),
        'joinedAt': joinedAt.millisecondsSinceEpoch,
      };

  static CircleMember fromMap(Map<String, dynamic> map) {
    final Map<String, dynamic>? loc = map.mapOrNull('location');
    return CircleMember(
      uid: map.str('uid'),
      circleId: map.str('circleId'),
      firstName: map.str('firstName'),
      lastName: map.str('lastName'),
      photoUrl: map.strOrNull('photoUrl'),
      role: MemberRole.parse(map.strOrNull('role')),
      isAdmin: map.boolean('isAdmin'),
      sharingLocation: map.boolean('sharingLocation', true),
      location: loc == null ? null : MemberLocation.fromMap(loc),
      joinedAt: map.time('joinedAt'),
    );
  }
}
