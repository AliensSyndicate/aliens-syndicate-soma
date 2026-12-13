import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/emergency_contact.dart';
import '../../data/repositories/user_repository.dart';
import '../session/session_controller.dart';

/// Emergency contacts.
class SafetyController extends ChangeNotifier {
  SafetyController({
    required SessionController session,
    required UserRepository users,
  })  : _session = session,
        _users = users {
    _session.addListener(_sync);
    _sync();
  }

  final SessionController _session;
  final UserRepository _users;

  StreamSubscription<List<EmergencyContact>>? _contactsSub;
  String? _uid;
  List<EmergencyContact> _contacts = const <EmergencyContact>[];

  List<EmergencyContact> get contacts => _contacts;

  void _sync() {
    final String? uid = _session.session?.uid;
    if (uid == _uid) return;
    _uid = uid;
    _contactsSub?.cancel();
    _contacts = const <EmergencyContact>[];
    if (uid != null) {
      _contactsSub = _users.watchEmergencyContacts(uid).listen((List<EmergencyContact> list) {
        _contacts = list;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Contacts stream: $e'));
    }
    notifyListeners();
  }

  Future<void> saveContact(EmergencyContact contact) async {
    final String? uid = _uid;
    if (uid != null) await _users.saveEmergencyContact(uid, contact);
  }

  Future<void> deleteContact(String id) async {
    final String? uid = _uid;
    if (uid != null) await _users.deleteEmergencyContact(uid, id);
  }

  @override
  void dispose() {
    _contactsSub?.cancel();
    _session.removeListener(_sync);
    super.dispose();
  }
}
