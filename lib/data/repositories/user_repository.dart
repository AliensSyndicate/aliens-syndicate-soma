import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/emergency_contact.dart';

abstract interface class UserRepository {
  Stream<AppUser?> watchUser(String uid);

  Future<AppUser?> fetchUser(String uid);

  Future<void> saveUser(AppUser user);

  Future<void> setActiveCircle(String uid, String? circleId);

  /// Uploads a profile photo and returns its URL.
  Future<String> uploadPhoto(String uid, Uint8List bytes);

  Stream<List<EmergencyContact>> watchEmergencyContacts(String uid);

  Future<void> saveEmergencyContact(String uid, EmergencyContact contact);

  Future<void> deleteEmergencyContact(String uid, String contactId);

  Future<void> deleteUserData(String uid);
}
