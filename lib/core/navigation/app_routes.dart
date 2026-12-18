import '../utils/geo.dart';

/// Rotas para telas empilhadas. A raiz (login, onboarding, home) é escolhida
/// pelo estágio da sessão, não por rota.
abstract final class AppRoutes {
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String search = '/search';
  static const String account = '/settings/account';
  static const String groupManagement = '/settings/group';
  static const String locationSharing = '/settings/location-sharing';
  static const String smartNotifications = '/settings/notifications';
  static const String privacy = '/settings/privacy';
  static const String myPlaces = '/settings/places';
  static const String trip = '/trip';
  static const String schedule = '/schedule';
  static const String subscriptions = '/settings/subscriptions';
  static const String locationPrivacy = '/settings/location-privacy';
  static const String about = '/settings/about';
  static const String createGroup = '/group/create';
  static const String joinWithInvite = '/group/join';
  static const String groupDetail = '/group';
  static const String groupEdit = '/group/edit';
  static const String groupAddMembers = '/group/add';
  static const String groupRemoveMembers = '/group/remove';
  static const String placeEditor = '/place';
  static const String memberHistory = '/member/history';
  static const String emailAuth = '/auth/email';
  static const String legalDocument = '/legal';
}

class PlaceEditorArgs {
  const PlaceEditorArgs({
    this.placeId,
    this.initialCenter,
    this.initialAddress,
    this.initialName,
  });

  final String? placeId;

  /// Pré-preenchimento ao salvar a partir de um pin temporário ou de uma busca.
  final GeoCoordinate? initialCenter;
  final String? initialAddress;
  final String? initialName;
}

class MemberHistoryArgs {
  const MemberHistoryArgs(this.memberUid);

  final String memberUid;
}

class LegalDocumentArgs {
  const LegalDocumentArgs({required this.title, required this.url});

  final String title;
  final String url;
}
