import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/emergency_contact.dart';
import '../repositories/user_repository.dart';
import 'memory_store.dart';

class MemoryUserRepository implements UserRepository {
  final MemoryCollection<AppUser> users = MemoryCollection<AppUser>();
  final MemoryCollection<(String, EmergencyContact)> contacts =
      MemoryCollection<(String, EmergencyContact)>();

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
    users.put(uid, user.copyWith(activeCircleId: circleId, clearActiveCircle: circleId == null));
  }

  @override
  Future<String> uploadPhoto(String uid, Uint8List bytes) async => 'memory://photo/$uid';

  @override
  Stream<List<EmergencyContact>> watchEmergencyContacts(String uid) => contacts.watch(
        (Iterable<(String, EmergencyContact)> all) => all
            .where(((String, EmergencyContact) e) => e.$1 == uid)
            .map(((String, EmergencyContact) e) => e.$2)
            .toList(),
      );

  @override
  Future<void> saveEmergencyContact(String uid, EmergencyContact contact) async {
    final String id = contact.id.isEmpty ? contacts.newId('contact') : contact.id;
    contacts.put(id, (uid, EmergencyContact(id: id, name: contact.name, phone: contact.phone)));
  }

  @override
  Future<void> deleteEmergencyContact(String uid, String contactId) async => contacts.remove(contactId);

  @override
  Future<void> deleteUserData(String uid) async {
    users.remove(uid);
    contacts.removeWhere((String _, (String, EmergencyContact) e) => e.$1 == uid);
  }
}
