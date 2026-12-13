import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/geo.dart';
import '../../data/models/emergency_contact.dart';
import '../../data/repositories/user_repository.dart';
import '../../services/location/location_tracker.dart';
import '../../services/platform/external_actions.dart';
import '../session/session_controller.dart';

enum SosPhase { idle, countingDown, sent }

/// SOS (help alert) flow and emergency contacts.
class SafetyController extends ChangeNotifier {
  SafetyController({
    required SessionController session,
    required UserRepository users,
    required LocationTracker tracker,
    required ExternalActions actions,
  })  : _session = session,
        _users = users,
        _tracker = tracker,
        _actions = actions {
    _session.addListener(_sync);
    _sync();
  }

  /// Seconds between pressing SOS and the alert going out, during which it
  /// can be cancelled (estimated, see MECHANICS.md).
  static const int countdownSeconds = 10;

  final SessionController _session;
  final UserRepository _users;
  final LocationTracker _tracker;
  final ExternalActions _actions;

  StreamSubscription<List<EmergencyContact>>? _contactsSub;
  String? _uid;
  List<EmergencyContact> _contacts = const <EmergencyContact>[];
  SosPhase _phase = SosPhase.idle;
  int _remaining = countdownSeconds;
  Timer? _timer;
  GeoCoordinate? _sentFrom;

  List<EmergencyContact> get contacts => _contacts;
  SosPhase get phase => _phase;
  int get remainingSeconds => _remaining;
  GeoCoordinate? get sentFrom => _sentFrom;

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

  void startCountdown({required String Function(GeoCoordinate?) smsBody}) {
    if (_phase != SosPhase.idle) return;
    _phase = SosPhase.countingDown;
    _remaining = countdownSeconds;
    notifyListeners();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      _remaining--;
      if (_remaining <= 0) {
        t.cancel();
        unawaited(sendNow(smsBody: smsBody));
      } else {
        notifyListeners();
      }
    });
  }

  Future<void> sendNow({required String Function(GeoCoordinate?) smsBody}) async {
    _timer?.cancel();
    _phase = SosPhase.sent;
    notifyListeners();
    _sentFrom = await _tracker.sendSos(_session.circles.map((c) => c.id).toList());
    if (_contacts.isNotEmpty) {
      await _actions.sendSms(_contacts.map((EmergencyContact c) => c.phone).toList(), smsBody(_sentFrom));
    }
    notifyListeners();
  }

  Future<void> cancel() async {
    final bool wasSent = _phase == SosPhase.sent;
    _timer?.cancel();
    _phase = SosPhase.idle;
    _remaining = countdownSeconds;
    notifyListeners();
    if (wasSent) await _tracker.sendSos(_session.circles.map((c) => c.id).toList(), cancel: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _contactsSub?.cancel();
    _session.removeListener(_sync);
    super.dispose();
  }
}
