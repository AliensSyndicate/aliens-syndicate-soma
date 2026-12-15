import '../app/app_services.dart';
import '../data/local/hive_rastro_cache_repository.dart';
import '../data/memory/memory_auth_repository.dart';
import '../data/memory/memory_circle_repository.dart';
import '../data/memory/memory_connection_repository.dart';
import '../data/memory/memory_event_repository.dart';
import '../data/memory/memory_history_repository.dart';
import '../data/memory/memory_local_repositories.dart';
import '../data/memory/memory_place_repository.dart';
import '../data/memory/memory_rastro_repository.dart';
import '../data/memory/memory_user_repository.dart';
import '../data/models/app_settings.dart';
import '../data/models/auth_session.dart';
import '../services/device/battery_source.dart';
import '../services/geocoding/geocoding_service.dart';
import '../services/location/scripted_location_source.dart';
import '../services/notifications/notification_service.dart';
import '../services/permissions/permission_service.dart';
import '../services/places/nearby_places_service.dart';
import '../services/platform/external_actions.dart';
import '../services/platform/photo_picker.dart';
import '../services/rastro/rastro_video_compressor.dart';

class MemoryBackends {
  MemoryBackends({AuthSession? session, AppSettings settings = const AppSettings()})
      : auth = MemoryAuthRepository(initial: session),
        settingsRepo = MemorySettingsRepository(settings);

  final MemoryAuthRepository auth;
  final MemoryUserRepository users = MemoryUserRepository();
  late final MemoryConnectionRepository connections =
      MemoryConnectionRepository(users: users);
  late final MemoryCircleRepository circles = MemoryCircleRepository(
    connections: connections,
  );
  final MemoryPlaceRepository places = MemoryPlaceRepository();
  final MemoryHistoryRepository history = MemoryHistoryRepository();
  final MemoryEventRepository events = MemoryEventRepository();
  final MemoryRastroRepository rastros = MemoryRastroRepository();
  final MemoryRastroCacheRepository rastroCache = MemoryRastroCacheRepository();
  final MemoryRastroVideoCompressor rastroCompressor =
      MemoryRastroVideoCompressor();
  final MemorySettingsRepository settingsRepo;
  final MemoryPendingSyncRepository pending = MemoryPendingSyncRepository();
  final MemoryCacheRepository cache = MemoryCacheRepository();
  final ScriptedLocationSource location = ScriptedLocationSource();
  final FixedBatterySource battery = FixedBatterySource(const BatteryReading(80, false));
  final RecordingNotificationService notifications = RecordingNotificationService();
  final MemoryPermissionService permissions = MemoryPermissionService();
  final RecordingExternalActions actions = RecordingExternalActions();
  final MemoryNearbyPlacesService nearbyPlaces = MemoryNearbyPlacesService();

  AppBackends toBackends() => AppBackends(
        auth: auth,
        users: users,
        circles: circles,
        connections: connections,
        places: places,
        history: history,
        events: events,
        rastros: rastros,
        rastroCache: rastroCache,
        rastroCompressor: rastroCompressor,
        settings: settingsRepo,
        pending: pending,
        cache: cache,
        location: location,
        battery: battery,
        geocoding: const NoGeocodingService(),
        nearbyPlaces: nearbyPlaces,
        notifications: notifications,
        permissions: permissions,
        actions: actions,
        photos: _NoPhotoPicker(),
      );
}

class _NoPhotoPicker implements PhotoPicker {
  @override
  Future<Null> pick(PhotoSource source) async => null;
}
