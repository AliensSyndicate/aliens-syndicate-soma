import '../models/app_user.dart';
import '../models/connection_profile.dart';
import '../repositories/connection_repository.dart';
import 'memory_store.dart';

class MemoryConnectionRepository implements ConnectionRepository {
  /// Keyed by the two uids in order, so a pair is stored once.
  final MemoryCollection<_Pair> _pairs = MemoryCollection<_Pair>();

  static String _key(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  /// Connects two people (tests and the self-test; the real flow is the
  /// Connections feature, where both follow each other).
  void connect(AppUser a, AppUser b) =>
      _pairs.put(_key(a.uid, b.uid), _Pair(a, b));

  bool areConnected(String a, String b) => _pairs[_key(a, b)] != null;

  @override
  Stream<List<ConnectionProfile>> watchConnections(String uid) => _pairs.watch(
    (Iterable<_Pair> all) =>
        all
            .where((_Pair p) => p.a.uid == uid || p.b.uid == uid)
            .map((_Pair p) => p.other(uid))
            .map(ConnectionProfile.of)
            .toList()
          ..sort(
            (ConnectionProfile x, ConnectionProfile y) =>
                x.fullName.toLowerCase().compareTo(y.fullName.toLowerCase()),
          ),
  );
}

class _Pair {
  const _Pair(this.a, this.b);

  final AppUser a;
  final AppUser b;

  AppUser other(String uid) => a.uid == uid ? b : a;
}
