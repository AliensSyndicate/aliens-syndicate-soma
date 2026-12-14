import '../models/connection_profile.dart';

/// Who the signed-in person is connected with. A connection exists only when
/// both people follow each other; making one is the Connections feature (not
/// built yet). Groups only read it: nobody can be added to a group without
/// one.
abstract interface class ConnectionRepository {
  /// The people connected with [uid], by name.
  Stream<List<ConnectionProfile>> watchConnections(String uid);
}
