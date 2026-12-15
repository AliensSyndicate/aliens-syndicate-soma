/// Route names for pushed screens. The root (sign-in, onboarding, home) is
/// chosen from the session stage, not by route.
abstract final class AppRoutes {
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String search = '/search';
  static const String feed = '/feed';
  static const String account = '/settings/account';
  static const String circleManagement = '/settings/circle';
  static const String locationSharing = '/settings/location-sharing';
  static const String smartNotifications = '/settings/notifications';
  static const String privacy = '/settings/privacy';
  static const String about = '/settings/about';
  static const String createCircle = '/circle/create';
  static const String groupDetail = '/group';
  static const String groupEdit = '/group/edit';
  static const String groupAddMembers = '/group/add';
  static const String groupRemoveMembers = '/group/remove';
  static const String placeEditor = '/place';
  static const String memberHistory = '/member/history';
}

/// Arguments for [AppRoutes.placeEditor].
class PlaceEditorArgs {
  const PlaceEditorArgs({this.placeId});

  final String? placeId;
}

/// Arguments for [AppRoutes.memberHistory].
class MemberHistoryArgs {
  const MemberHistoryArgs(this.memberUid);

  final String memberUid;
}
