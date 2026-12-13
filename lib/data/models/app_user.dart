import '../../core/utils/map_reader.dart';
import 'membership_tier.dart';

/// The signed-in person's profile document.
class AppUser {
  const AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.photoUrl,
    this.activeCircleId,
    this.tier = MembershipTier.free,
    required this.createdAt,
    required this.updatedAt,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String? photoUrl;
  final String? activeCircleId;
  final MembershipTier tier;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get fullName => '$firstName $lastName'.trim();
  bool get hasName => firstName.trim().isNotEmpty;

  AppUser copyWith({
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? activeCircleId,
    bool clearActiveCircle = false,
    MembershipTier? tier,
    DateTime? updatedAt,
  }) =>
      AppUser(
        uid: uid,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        activeCircleId: clearActiveCircle ? null : (activeCircleId ?? this.activeCircleId),
        tier: tier ?? this.tier,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'uid': uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'photoUrl': photoUrl,
        'activeCircleId': activeCircleId,
        'tier': tier.name,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  static AppUser fromMap(Map<String, dynamic> map) => AppUser(
        uid: map.str('uid'),
        firstName: map.str('firstName'),
        lastName: map.str('lastName'),
        email: map.str('email'),
        photoUrl: map.strOrNull('photoUrl'),
        activeCircleId: map.strOrNull('activeCircleId'),
        tier: MembershipTier.parse(map.strOrNull('tier')),
        createdAt: map.time('createdAt'),
        updatedAt: map.time('updatedAt'),
      );
}
