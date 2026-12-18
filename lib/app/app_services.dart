import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../core/l10n/locale_resolver.dart';
import '../core/navigation/app_routes.dart';
import '../domain/push/push_payload.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/cache_repository.dart';
import '../data/repositories/group_repository.dart';
import '../data/repositories/connection_repository.dart';
import '../data/repositories/event_repository.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/pending_sync_repository.dart';
import '../data/repositories/place_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/user_repository.dart';
import '../features/groups/group_controller.dart';
import '../features/groups/sharing_tile_sync.dart';
import '../features/home/home_controller.dart';
import '../features/session/session_controller.dart';
import '../features/settings/settings_controller.dart';
import '../services/device/battery_source.dart';
import '../services/geocoding/geocoding_service.dart';
import '../services/location/location_source.dart';
import '../services/location/location_tracker.dart';
import '../services/notifications/alert_dispatcher.dart';
import '../services/notifications/notification_service.dart';
import '../services/permissions/permission_service.dart';
import '../services/places/nearby_places_service.dart';
import '../services/platform/external_actions.dart';
import '../data/repositories/invite_repository.dart';
import '../data/repositories/privacy_repository.dart';
import '../services/platform/photo_picker.dart';
import '../services/billing/billing_service.dart';
import '../data/repositories/subscription_repository.dart';
import '../features/plus/plus_controller.dart';
import '../features/follow/follow_controller.dart';
import '../features/schedule/schedule_controller.dart';
import '../features/trips/trip_controller.dart';
import '../data/repositories/follow_repository.dart';
import '../services/push/push_service.dart';
import '../services/links/incoming_links.dart';
import '../services/platform/sharing_tile.dart';
import '../domain/invites/invite_link.dart';

class AppBackends {
  const AppBackends({
    required this.auth,
    required this.users,
    required this.groups,
    required this.connections,
    required this.privacy,
    required this.invites,
    required this.subscriptions,
    required this.billing,
    required this.places,
    required this.history,
    required this.follows,
    required this.events,
    required this.settings,
    required this.pending,
    required this.cache,
    required this.location,
    required this.battery,
    required this.geocoding,
    this.nearbyPlaces = const NoopNearbyPlacesService(),
    required this.notifications,
    required this.push,
    required this.permissions,
    required this.actions,
    required this.photos,
    this.links = const NoIncomingLinks(),
  });

  final AuthRepository auth;
  final UserRepository users;
  final GroupRepository groups;
  final ConnectionRepository connections;
  final PrivacyRepository privacy;
  final InviteRepository invites;
  final SubscriptionRepository subscriptions;
  final BillingService billing;
  final PlaceRepository places;
  final HistoryRepository history;
  final FollowRepository follows;
  final EventRepository events;
  final SettingsRepository settings;
  final PendingSyncRepository pending;
  final CacheRepository cache;
  final LocationSource location;
  final BatterySource battery;
  final GeocodingService geocoding;
  final NearbyPlacesService nearbyPlaces;
  final NotificationService notifications;
  final PushService push;
  final PermissionService permissions;
  final ExternalActions actions;
  final PhotoPicker photos;
  final IncomingLinks links;
}

class AppServices {
  AppServices(
    this.backends, {
    required AlertTexts Function() alertTexts,
    SharingTile sharingTile = const NoopSharingTile(),
  }) : _sharingTile = sharingTile {
    settings = SettingsController(backends.settings);
    tracker = LocationTracker(
      source: backends.location,
      battery: backends.battery,
      groups: backends.groups,
      history: backends.history,
      events: backends.events,
      pending: backends.pending,
      geocoding: backends.geocoding,
    );
    alerts = AlertDispatcher(
      events: backends.events,
      places: backends.places,
      notifications: backends.notifications,
      texts: alertTexts,
      settings: () => settings.value,
      onDelivered: () => home.setHasUnreadNotifications(true),
    );
    session = SessionController(
      auth: backends.auth,
      users: backends.users,
      groups: backends.groups,
      cache: backends.cache,
      settings: settings,
    );
    plus = PlusController(
      subscriptions: backends.subscriptions,
      billing: backends.billing,
      uid: () => groups.uid,
    );
    session.beforeSignOut = (String uid) {
      if (_pushUid == uid) _pushUid = null;
      return backends.push.unregister(uid);
    };
    groups = GroupController(
      session: session,
      settings: settings,
      groups: backends.groups,
      connections: backends.connections,
      privacy: backends.privacy,
      invites: backends.invites,
      subscriptions: backends.subscriptions,
      places: backends.places,
      events: backends.events,
      cache: backends.cache,
      tracker: tracker,
      alerts: alerts,
    );
    trips = TripController(
      groups: groups,
      cache: backends.cache,
      events: backends.events,
    );
    tracker.onFix = trips.onFix;
    follow = FollowController(groups: groups, repository: backends.follows);
    schedule = ScheduleController(groups: groups, cache: backends.cache);
  }

  final AppBackends backends;
  final SharingTile _sharingTile;
  SharingTileSync? _tileSync;
  late final SettingsController settings;
  late final LocationTracker tracker;
  late final AlertDispatcher alerts;
  late final SessionController session;
  late final GroupController groups;
  late final PlusController plus;
  late final TripController trips;
  late final FollowController follow;
  late final ScheduleController schedule;
  final HomeController home = HomeController();

  /// Navegador do app: usado para abrir a tela certa ao tocar em uma notificação.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final List<StreamSubscription<Object?>> _pushSubs = <StreamSubscription<Object?>>[];
  String? _pushUid;
  PushPayload? _pendingTap;
  String? _pendingInviteLink;

  /// Link de convite recebido (App Link/Universal Link): guarda e abre a tela de
  /// entrada já preenchida assim que o app estiver pronto. Nunca entra sozinho.
  void _onLink(Uri uri) {
    if (InviteLink.parse(uri.toString()) == null) return;
    _pendingInviteLink = uri.toString();
    _openPendingTap();
  }

  void start() {
    _tileSync ??= SharingTileSync(groups: groups, tile: _sharingTile);
    session.start();
    groups.start();
    if (_pushSubs.isEmpty) {
      session.addListener(_syncPush);
      _pushSubs
        ..add(backends.push.taps.listen(_onPushTap))
        ..add(backends.push.foreground.listen(_onPushForeground))
        ..add(backends.links.stream.listen(_onLink));
      unawaited(backends.links.initial().then((Uri? u) {
        if (u != null) _onLink(u);
      }));
      _syncPush();
    }
  }

  /// Registra o aparelho para a conta atual e o remove quando ela sai.
  void _syncPush() {
    final String? uid = session.stage == SessionStage.ready ? groups.uid : null;
    if (uid == _pushUid) {
      _openPendingTap();
      return;
    }
    final String? previous = _pushUid;
    _pushUid = uid;
    trips.bind(uid);
    if (previous != null) unawaited(backends.push.unregister(previous));
    if (uid != null) {
      final Locale locale = AppLocales.resolve(
        PlatformDispatcher.instance.locales,
      );
      unawaited(
        backends.push.register(
          uid: uid,
          locale: '${locale.languageCode}-${locale.countryCode}',
        ),
      );
      _openPendingTap();
    }
  }

  void _onPushTap(PushPayload payload) {
    _pendingTap = payload;
    _openPendingTap();
  }

  /// Abre a tela da notificação assim que o app estiver pronto (logado e com o
  /// navegador montado); antes disso a intenção fica guardada.
  void _openPendingTap() {
    final NavigatorState? nav = navigatorKey.currentState;
    final String? invite = _pendingInviteLink;
    if (invite != null && nav != null && session.stage == SessionStage.ready) {
      _pendingInviteLink = null;
      nav.pushNamed(AppRoutes.joinWithInvite, arguments: invite);
    }
    final PushPayload? payload = _pendingTap;
    if (payload == null || nav == null || session.stage != SessionStage.ready) {
      return;
    }
    _pendingTap = null;
    switch (payload.type) {
      case PushType.joinRequest:
        final String? id = payload.groupId;
        if (id != null && groups.groupById(id) != null) {
          nav.pushNamed(AppRoutes.groupDetail, arguments: id);
        }
      case PushType.arrivedSafe:
        home.selectTab(HomeTab.home);
        final String? from = payload.fromUid;
        if (from != null) home.selectMember(from);
      case PushType.followRequest:
        nav.pushNamed(AppRoutes.trip);
      case PushType.event:
        home.selectTab(HomeTab.home);
      case PushType.unknown:
        break;
    }
  }

  /// Com o app aberto o sistema não mostra a notificação: mostramos nós.
  void _onPushForeground(PushMessage message) {
    home.setHasUnreadNotifications(true);
    // Eventos de grupo (chegada/saída/viagem) já são mostrados pelo AlertDispatcher.
    if (message.payload.type == PushType.event) return;
    unawaited(
      backends.notifications.show(
        channel: message.payload.type == PushType.joinRequest ||
                message.payload.type == PushType.followRequest
            ? NotificationChannel.requests
            : NotificationChannel.checkIns,
        title: message.title,
        body: message.body,
      ),
    );
  }

  void dispose() {
    session.removeListener(_syncPush);
    for (final StreamSubscription<Object?> s in _pushSubs) {
      s.cancel();
    }
    _pushSubs.clear();
    _tileSync?.dispose();
    home.dispose();
    schedule.dispose();
    trips.dispose();
    follow.dispose();
    groups.dispose();
    session.dispose();
    tracker.dispose();
    alerts.stop();
    settings.dispose();
  }
}
