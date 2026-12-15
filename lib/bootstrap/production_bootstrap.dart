import 'dart:async';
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
import '../services/places/nearby_places_service.dart';
import '../services/platform/external_actions.dart';
import '../services/platform/photo_picker.dart';
import '../services/platform/sharing_tile.dart';
import '../services/rastro/rastro_thumbnailer.dart';
import '../services/rastro/rastro_video_compressor.dart';
import 'temporary_fake_members.dart';
import 'temporary_fake_rastros.dart';

abstract final class ProductionBootstrap {
  /// Traduções para código executado fora da árvore de widgets.
  static AppLocalizations deviceL10n() =>
      lookupAppLocalizations(AppLocales.resolve(PlatformDispatcher.instance.locales));

  static Future<AppServices> create() async {
    final Future<void> hiveInit = HiveBootstrap.initialize();
    final Future<bool> firebaseInit = FirebaseBootstrap.initialize();
    await hiveInit;
    final bool firebaseReady = await firebaseInit;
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

    final PlatformGeocodingService geocodingService = PlatformGeocodingService();
    final AppBackends backends = AppBackends(
      auth: firebaseReady ? FirebaseAuthRepository() : const UnavailableAuthRepository(),
      // Sem Firebase não há login, então estes fluxos nunca são alcançados; os
      // repositórios em memória apenas mantêm o grafo de objetos válido.
      users: firebaseReady ? FirestoreUserRepository() : MemoryUserRepository(),
      // TEMPORÁRIO: membros fictícios apenas neste dispositivo para validar o layout.
      circles: firebaseReady
          ? FakeMembersCircleRepository(FirestoreCircleRepository())
          : MemoryCircleRepository(),
      connections: firebaseReady
          ? FirestoreConnectionRepository()
          : MemoryConnectionRepository(),
      places: firebaseReady ? FirestorePlaceRepository() : MemoryPlaceRepository(),
      history: firebaseReady ? FirestoreHistoryRepository() : MemoryHistoryRepository(),
      events: firebaseReady ? FirestoreEventRepository() : MemoryEventRepository(),
      // TEMPORÁRIO: 10 Rastros de exemplo para validar a UI e a mecânica de Reels.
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
      geocoding: geocodingService,
      nearbyPlaces: OpenStreetMapNearbyPlacesService(
        geocoding: geocodingService,
      ),
      notifications: notificationService,
      permissions: DevicePermissionService(
        location: locationSource,
        notifications: notificationService,
      ),
      actions: const PlatformExternalActions(),
      photos: DevicePhotoPicker(),
    );
    unawaited(backends.notifications.initialize());
    return AppServices(
      backends,
      alertTexts: () => LocalizedAlertTexts(deviceL10n()),
      sharingTile: createSharingTile(),
    );
  }
}
