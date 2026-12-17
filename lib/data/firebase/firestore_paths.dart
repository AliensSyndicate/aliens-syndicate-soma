/// Espelha os caminhos definidos em `firebase/firestore.rules`.
abstract final class FirestorePaths {
  static const String users = 'users';
  static const String circles = 'circles';
  static const String connections = 'connections';
  static const String followRequests = 'follow_requests';
  static const String followRelations = 'follow_relations';

  static String user(String uid) => '$users/$uid';
  static String circle(String circleId) => '$circles/$circleId';
  static String members(String circleId) => '$circles/$circleId/members';
  static String member(String circleId, String uid) =>
      '${members(circleId)}/$uid';
  static String groupPhoto(String circleId) => 'groups/$circleId.jpg';
  static String places(String circleId) => '$circles/$circleId/places';
  static String placeAlerts(String circleId) =>
      '$circles/$circleId/placeAlerts';
  static String events(String circleId) => '$circles/$circleId/events';
  static String history(String circleId, String uid) =>
      '${member(circleId, uid)}/history';
  static String photo(String uid) => 'avatars/$uid.jpg';
}
