import 'dart:typed_data';

import '../models/app_user.dart';
import '../repositories/user_repository.dart';
import 'memory_store.dart';

class MemoryUserRepository implements UserRepository {
  final MemoryCollection<AppUser> users = MemoryCollection<AppUser>();

  @override
  Stream<AppUser?> watchUser(String uid) => users.watch((_) => users[uid]);

  @override
  Future<AppUser?> fetchUser(String uid) async => users[uid];

  @override
  Future<void> saveUser(AppUser user) async => users.put(user.uid, user);

  @override
  Future<void> setActiveCircle(String uid, String? circleId) async {
    final AppUser? user = users[uid];
    if (user == null) return;
    users.put(
      uid,
      user.copyWith(
        activeCircleId: circleId,
        clearActiveCircle: circleId == null,
      ),
    );
  }

  @override
  Future<String> uploadPhoto(String uid, Uint8List bytes) async =>
      'memory://photo/$uid';

  @override
  Future<void> deleteUserData(String uid) async {
    users.remove(uid);
  }
}
