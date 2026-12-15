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
  static String comments(String circleId, String eventId) =>
      '${events(circleId)}/$eventId/comments';
  static String rastros(String circleId) => '$circles/$circleId/rastros';
  static String rastro(String circleId, String rastroId) =>
      '${rastros(circleId)}/$rastroId';
  static String rastroVideo(
    String circleId,
    String authorUid,
    String rastroId,
  ) => 'rastros/$circleId/$authorUid/$rastroId.mp4';
  static String rastroThumbnail(
    String circleId,
    String authorUid,
    String rastroId,
  ) => 'rastros/$circleId/$authorUid/$rastroId.jpg';
  static String checkInPhoto(
    String circleId,
    String authorUid,
    String eventId,
  ) => 'checkins/$circleId/$authorUid/$eventId.jpg';
  static String history(String circleId, String uid) =>
      '${member(circleId, uid)}/history';
  static String photo(String uid) => 'avatars/$uid.jpg';
}
