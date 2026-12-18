/// Espelha os caminhos definidos em `firebase/firestore.rules`.
abstract final class FirestorePaths {
  static const String users = 'users';
  static const String groups = 'groups';
  static const String connections = 'connections';
  static const String followRequests = 'follow_requests';
  static const String followRelations = 'follow_relations';

  static String sharingPrefs(String uid) => 'sharingPrefs/$uid';
  static String locationDoc(String groupId, String uid, String level) =>
      '${member(groupId, uid)}/locations/$level';
  static String user(String uid) => '$users/$uid';
  static String group(String groupId) => '$groups/$groupId';
  static String members(String groupId) => '$groups/$groupId/members';
  static String member(String groupId, String uid) =>
      '${members(groupId)}/$uid';
  static String groupPhoto(String groupId) => 'groups/$groupId.jpg';
  /// Cópias de locais que o dono compartilhou com o grupo.
  static String places(String groupId) => '$groups/$groupId/placeShares';

  /// Locais do dono (privados por padrão).
  static String userPlaces(String uid) => 'users/$uid/places';
  static String placeAlerts(String groupId) => '$groups/$groupId/placeAlerts';
  static String events(String groupId) => '$groups/$groupId/events';
  /// "Acompanhar": pedidos e aceites para seguir a viagem de alguém (Plus).
  static String tripFollows(String groupId) => '$groups/$groupId/follows';
  static String history(String groupId, String uid) =>
      '${member(groupId, uid)}/history';
  static String placePhoto(String uid, String placeId) =>
      'placePhotos/$uid/$placeId.jpg';
  static String photo(String uid) => 'avatars/$uid.jpg';
}
