import 'dart:async';

import '../../domain/privacy/sharing_level.dart';
import '../repositories/privacy_repository.dart';

class MemoryPrivacyRepository implements PrivacyRepository {
  final Map<String, SharingPrefs> _prefs = <String, SharingPrefs>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Emite quando qualquer preferência muda (usado pelo repositório de grupos).
  Stream<void> get changes => _changes.stream;

  SharingPrefs current(String uid) => _prefs[uid] ?? const SharingPrefs();

  @override
  Stream<SharingPrefs> watch(String uid) async* {
    yield current(uid);
    yield* _changes.stream.map((_) => current(uid));
  }

  @override
  Future<void> save(String uid, SharingPrefs prefs) async {
    _prefs[uid] = prefs;
    _changes.add(null);
  }
}
