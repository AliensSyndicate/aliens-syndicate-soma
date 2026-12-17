import 'dart:typed_data';

import '../models/app_user.dart';

abstract interface class UserRepository {
  Stream<AppUser?> watchUser(String uid);

  Future<AppUser?> fetchUser(String uid);

  Future<void> saveUser(AppUser user);

  Future<void> setActiveGroup(String uid, String? groupId);

  Future<String> uploadPhoto(String uid, Uint8List bytes);

  Future<void> deleteUserData(String uid);
}
