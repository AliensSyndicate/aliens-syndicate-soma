import '../models/connection_profile.dart';
import '../models/connection_user.dart';

/// Who the signed-in person is connected with and how people connect. A
/// connection exists only when both people follow each other; every follow is
/// a request the other person accepts. Making and changing them goes through
/// the backend (the `connections` Cloud Function), never a direct write.
abstract interface class ConnectionRepository {
  /// The people connected with [uid], by name. Groups read this.
  Stream<List<ConnectionProfile>> watchConnections(String uid);

  /// Emits whenever a request or follow involving [uid] changes, on any device,
  /// so the lists can refresh.
  Stream<void> watchChanges(String uid);

  /// One page of [tab]: pending requests first, then approved people. With a
  /// [query] of three or more characters, searches everyone by name or code
  /// instead.
  Future<ConnectionsPage> list(
    String uid, {
    required ConnectionsTab tab,
    String query = '',
    String? cursor,
  });

  /// The person who owns [code] (`#ABCD1234`, any case), or null when nobody
  /// does, it is the signed-in person's own, or it is not a code.
  Future<ConnectionUser?> lookup(String uid, String code);

  /// Applies [action] to [user].
  Future<void> update(String uid, ConnectionUser user, ConnectionAction action);

  /// The signed-in person's own code, asking the backend to give one when the
  /// profile has none yet. Null when it cannot be had.
  Future<String?> ensureCode(String uid);
}
