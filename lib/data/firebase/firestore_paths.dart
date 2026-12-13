/// Every Firestore path used by the app. Mirrors `firebase/firestore.rules`.
abstract final class FirestorePaths {
  static const String users = 'users';
  static const String circles = 'circles';
  static const String inviteCodes = 'inviteCodes';

  static String user(String uid) => '$users/$uid';
  static String emergencyContacts(String uid) => '$users/$uid/emergencyContacts';
  static String circle(String circleId) => '$circles/$circleId';
  static String members(String circleId) => '$circles/$circleId/members';
  static String member(String circleId, String uid) => '${members(circleId)}/$uid';
  static String places(String circleId) => '$circles/$circleId/places';
  static String placeAlerts(String circleId) => '$circles/$circleId/placeAlerts';
  static String events(String circleId) => '$circles/$circleId/events';
  static String history(String circleId, String uid) => '${member(circleId, uid)}/history';
  static String drives(String circleId, String uid) => '${member(circleId, uid)}/drives';
  static String inviteCode(String code) => '$inviteCodes/$code';
  static String photo(String uid) => 'avatars/$uid.jpg';
}
