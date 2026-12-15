import 'dart:async';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/cache_repository.dart';
import '../data/repositories/circle_repository.dart';
import '../data/repositories/connection_repository.dart';
import '../data/repositories/event_repository.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/pending_sync_repository.dart';
import '../data/repositories/place_repository.dart';
import '../data/repositories/rastro_cache_repository.dart';
import '../data/repositories/rastro_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/user_repository.dart';
import '../features/circles/circle_controller.dart';
import '../features/circles/sharing_tile_sync.dart';
import '../features/home/home_controller.dart';
import '../features/rastro/rastro_controller.dart';
import '../features/session/session_controller.dart';
import '../features/settings/settings_controller.dart';
import '../services/device/battery_source.dart';
import '../services/geocoding/geocoding_service.dart';
import '../services/location/location_source.dart';
import '../services/location/location_tracker.dart';
import '../services/notifications/alert_dispatcher.dart';
import '../services/notifications/notification_service.dart';
import '../services/permissions/permission_service.dart';
import '../services/platform/external_actions.dart';
import '../services/platform/photo_picker.dart';
import '../services/platform/sharing_tile.dart';
import '../services/rastro/rastro_media_cache_service.dart';
import '../services/rastro/rastro_player_pool.dart';
import '../services/rastro/rastro_preload_coordinator.dart';
import '../services/rastro/rastro_thumbnailer.dart';
import '../services/rastro/rastro_video_compressor.dart';

/// Backends the app runs on. Production uses Firebase + Hive + device
/// services; tests and the self-test use in-memory equivalents.
class AppBackends {
  const AppBackends({
    required this.auth,
    required this.users,
    required this.circles,
    required this.connections,
    required this.places,
    required this.history,
    required this.events,
    required this.rastros,
    required this.rastroCache,
    required this.rastroCompressor,
    this.rastroThumbnailer,
    required this.settings,
    required this.pending,
    required this.cache,
    required this.location,
    required this.battery,
    required this.geocoding,
    required this.notifications,
    required this.permissions,
    required this.actions,
    required this.photos,
  });

  final AuthRepository auth;
  final UserRepository users;
  final CircleRepository circles;
  final ConnectionRepository connections;
  final PlaceRepository places;
  final HistoryRepository history;
  final EventRepository events;
  final RastroRepository rastros;
  final RastroCacheRepository rastroCache;
  final RastroVideoCompressor rastroCompressor;

  /// First-frame poster fallback; null where the platform has none (tests).
  final RastroThumbnailer? rastroThumbnailer;
  final SettingsRepository settings;
  final PendingSyncRepository pending;
  final CacheRepository cache;
  final LocationSource location;
  final BatterySource battery;
  final GeocodingService geocoding;
  final NotificationService notifications;
  final PermissionService permissions;
  final ExternalActions actions;
  final PhotoPicker photos;
}

/// Long-lived controllers and services, created once per app run.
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
      circles: backends.circles,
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
      circles: backends.circles,
      cache: backends.cache,
      settings: settings,
    );
    circles = CircleController(
      session: session,
      settings: settings,
      circles: backends.circles,
      connections: backends.connections,
      places: backends.places,
      events: backends.events,
      cache: backends.cache,
      tracker: tracker,
      alerts: alerts,
    );
    rastroMediaCache = RastroMediaCacheService(
      cache: backends.rastroCache,
      thumbnailer: backends.rastroThumbnailer,
    );
    rastroPreload = RastroPreloadCoordinator(cache: rastroMediaCache);
    rastroPlayers = RastroPlayerPool(cache: rastroMediaCache);
    rastros = RastroController(
      circles: circles,
      repository: backends.rastros,
      cache: backends.rastroCache,
      mediaCache: rastroMediaCache,
      preload: rastroPreload,
      events: backends.events,
    );
  }

  final AppBackends backends;
  final SharingTile _sharingTile;
  SharingTileSync? _tileSync;
  late final SettingsController settings;
  late final LocationTracker tracker;
  late final AlertDispatcher alerts;
  late final SessionController session;
  late final CircleController circles;
  late final RastroMediaCacheService rastroMediaCache;
  late final RastroPreloadCoordinator rastroPreload;
  late final RastroPlayerPool rastroPlayers;
  late final RastroController rastros;
  final HomeController home = HomeController();

  void start() {
    _tileSync ??= SharingTileSync(circles: circles, tile: _sharingTile);
    // Drop files left over from a previous run that Hive no longer tracks.
    unawaited(rastroMediaCache.sweepOrphans());
    session.start();
  }

  void dispose() {
    _tileSync?.dispose();
    home.dispose();
    rastros.dispose();
    rastroPlayers.dispose();
    rastroPreload.dispose();
    rastroMediaCache.dispose();
    circles.dispose();
    session.dispose();
    tracker.dispose();
    alerts.stop();
    settings.dispose();
  }
}
