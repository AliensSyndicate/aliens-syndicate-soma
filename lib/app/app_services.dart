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
import '../services/platform/sharing_tile.dart';

class AppBackends {
  const AppBackends({
    required this.auth,
    required this.users,
    required this.groups,
    required this.connections,
    required this.privacy,
    required this.invites,
    required this.places,
    required this.history,
    required this.events,
    required this.settings,
    required this.pending,
    required this.cache,
    required this.location,
    required this.battery,
    required this.geocoding,
    this.nearbyPlaces = const NoopNearbyPlacesService(),
    required this.notifications,
    required this.permissions,
    required this.actions,
    required this.photos,
  });

  final AuthRepository auth;
  final UserRepository users;
  final GroupRepository groups;
  final ConnectionRepository connections;
  final PrivacyRepository privacy;
  final InviteRepository invites;
  final PlaceRepository places;
  final HistoryRepository history;
  final EventRepository events;
  final SettingsRepository settings;
  final PendingSyncRepository pending;
  final CacheRepository cache;
  final LocationSource location;
  final BatterySource battery;
  final GeocodingService geocoding;
  final NearbyPlacesService nearbyPlaces;
  final NotificationService notifications;
  final PermissionService permissions;
  final ExternalActions actions;
  final PhotoPicker photos;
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
    groups = GroupController(
      session: session,
      settings: settings,
      groups: backends.groups,
      connections: backends.connections,
      privacy: backends.privacy,
      invites: backends.invites,
      places: backends.places,
      events: backends.events,
      cache: backends.cache,
      tracker: tracker,
      alerts: alerts,
    );
  }

  final AppBackends backends;
  final SharingTile _sharingTile;
  SharingTileSync? _tileSync;
  late final SettingsController settings;
  late final LocationTracker tracker;
  late final AlertDispatcher alerts;
  late final SessionController session;
  late final GroupController groups;
  final HomeController home = HomeController();

  void start() {
    _tileSync ??= SharingTileSync(groups: groups, tile: _sharingTile);
    session.start();
    groups.start();
  }

  void dispose() {
    _tileSync?.dispose();
    home.dispose();
    groups.dispose();
    session.dispose();
    tracker.dispose();
    alerts.stop();
    settings.dispose();
  }
}
