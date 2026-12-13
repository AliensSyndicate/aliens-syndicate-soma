import 'dart:typed_data';

import '../models/app_user.dart';

abstract interface class UserRepository {
  Stream<AppUser?> watchUser(String uid);

  Future<AppUser?> fetchUser(String uid);

  Future<void> saveUser(AppUser user);

  Future<void> setActiveCircle(String uid, String? circleId);

  /// Uploads a profile photo and returns its URL.
  Future<String> uploadPhoto(String uid, Uint8List bytes);

  Future<void> deleteUserData(String uid);
}
