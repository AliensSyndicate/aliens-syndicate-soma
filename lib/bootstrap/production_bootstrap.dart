import 'dart:ui';

import '../app/app_services.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/l10n/locale_resolver.dart';
import '../core/l10n/localized_alert_texts.dart';
import '../data/firebase/firebase_auth_repository.dart';
import '../data/firebase/firebase_bootstrap.dart';
import '../data/firebase/firestore_circle_repository.dart';
import '../data/firebase/firestore_connection_repository.dart';
import '../data/firebase/firestore_event_repository.dart';
import '../data/firebase/firestore_history_repository.dart';
import '../data/firebase/firestore_place_repository.dart';
import '../data/firebase/firestore_rastro_repository.dart';
import '../data/firebase/firestore_user_repository.dart';
import '../data/firebase/unavailable_auth_repository.dart';
import '../data/local/hive_bootstrap.dart';
import '../data/local/hive_cache_repository.dart';
import '../data/local/hive_pending_sync_repository.dart';
import '../data/local/hive_rastro_cache_repository.dart';
import '../data/local/hive_settings_repository.dart';
import '../data/memory/memory_circle_repository.dart';
import '../data/memory/memory_connection_repository.dart';
import '../data/memory/memory_event_repository.dart';
import '../data/memory/memory_history_repository.dart';
import '../data/memory/memory_place_repository.dart';
import '../data/memory/memory_rastro_repository.dart';
import '../data/memory/memory_user_repository.dart';
import '../services/device/battery_source.dart';
import '../services/geocoding/geocoding_service.dart';
import '../services/location/geolocator_location_source.dart';
import '../services/notifications/notification_service.dart';
import '../services/permissions/permission_service.dart';
import '../services/platform/external_actions.dart';
import '../services/platform/photo_picker.dart';
import '../services/platform/sharing_tile.dart';
import '../services/rastro/rastro_thumbnailer.dart';
import '../services/rastro/rastro_video_compressor.dart';
import 'temporary_fake_members.dart';
import 'temporary_fake_rastros.dart';

/// Wires the real backends: Hive, Firebase and device services.
abstract final class ProductionBootstrap {
  /// Translations for code that runs outside the widget tree.
  static AppLocalizations deviceL10n() =>
      lookupAppLocalizations(AppLocales.resolve(PlatformDispatcher.instance.locales));

  static Future<AppServices> create() async {
    await HiveBootstrap.initialize();
    final bool firebaseReady = await FirebaseBootstrap.initialize();
    final AppLocalizations l10n = deviceL10n();

    final GeolocatorLocationSource locationSource = GeolocatorLocationSource(
      backgroundNotificationTitle: l10n.backgroundNotificationTitle,
      backgroundNotificationText: l10n.backgroundNotificationText,
    );
    final LocalNotificationService notificationService = LocalNotificationService(
      channelNames: <NotificationChannel, String>{
        NotificationChannel.placeAlerts: l10n.channelPlaceAlerts,
        NotificationChannel.battery: l10n.channelBattery,
        NotificationChannel.checkIns: l10n.channelCheckIns,
      },
    );

    final AppBackends backends = AppBackends(
      auth: firebaseReady ? FirebaseAuthRepository() : const UnavailableAuthRepository(),
      // Without Firebase nobody can sign in, so these are never reached; the
      // in-memory versions only keep the object graph valid.
      users: firebaseReady ? FirestoreUserRepository() : MemoryUserRepository(),
      // TEMPORARY: fictional members on this phone for layout checks.
      circles: firebaseReady
          ? FakeMembersCircleRepository(FirestoreCircleRepository())
          : MemoryCircleRepository(),
      connections: firebaseReady
          ? FirestoreConnectionRepository()
          : MemoryConnectionRepository(),
      places: firebaseReady ? FirestorePlaceRepository() : MemoryPlaceRepository(),
      history: firebaseReady ? FirestoreHistoryRepository() : MemoryHistoryRepository(),
      events: firebaseReady ? FirestoreEventRepository() : MemoryEventRepository(),
      // TEMPORARY: 10 sample Rastros for UI & Reels mechanics validation.
      rastros: FakeRastrosRepository(
        firebaseReady ? FirestoreRastroRepository() : MemoryRastroRepository(),
      ),
      rastroCache: HiveRastroCacheRepository(),
      rastroCompressor: const PlatformRastroVideoCompressor(),
      rastroThumbnailer: const PlatformRastroThumbnailer(),
      settings: HiveSettingsRepository(),
      pending: HivePendingSyncRepository(),
      cache: HiveCacheRepository(),
      location: locationSource,
      battery: DeviceBatterySource(),
      geocoding: PlatformGeocodingService(),
      notifications: notificationService,
      permissions: DevicePermissionService(
        location: locationSource,
        notifications: notificationService,
      ),
      actions: const PlatformExternalActions(),
      photos: DevicePhotoPicker(),
    );
    await backends.notifications.initialize();
    return AppServices(
      backends,
      alertTexts: () => LocalizedAlertTexts(deviceL10n()),
      sharingTile: createSharingTile(),
    );
  }
}
