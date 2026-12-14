import '../../core/utils/map_reader.dart';
import 'app_user.dart';

/// Someone the signed-in person is connected with: they follow each other.
/// Only connections can be added to a group.
class ConnectionProfile {
  const ConnectionProfile({
    required this.uid,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
  });

  factory ConnectionProfile.of(AppUser user) => ConnectionProfile(
    uid: user.uid,
    firstName: user.firstName,
    lastName: user.lastName,
    photoUrl: user.photoUrl,
  );

  final String uid;
  final String firstName;
  final String lastName;
  final String? photoUrl;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String a = firstName.isNotEmpty ? firstName[0] : '';
    final String b = lastName.isNotEmpty ? lastName[0] : '';
    final String value = (a + b).toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'uid': uid,
    'firstName': firstName,
    'lastName': lastName,
    'photoUrl': photoUrl,
  };

  static ConnectionProfile fromMap(Map<String, dynamic> map) =>
      ConnectionProfile(
        uid: map.str('uid'),
        firstName: map.str('firstName'),
        lastName: map.str('lastName'),
        photoUrl: map.strOrNull('photoUrl'),
      );
}
