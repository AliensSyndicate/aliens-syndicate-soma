import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app/app_services.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/l10n/locale_resolver.dart';
import '../core/l10n/localized_alert_texts.dart';
import '../data/firebase/firebase_auth_repository.dart';
import '../data/firebase/firebase_bootstrap.dart';
import '../data/firebase/firestore_group_repository.dart';
import '../data/firebase/firestore_connection_repository.dart';
import '../data/firebase/firestore_event_repository.dart';
import '../data/firebase/firestore_follow_repository.dart';
import '../data/firebase/firestore_history_repository.dart';
import '../data/firebase/firestore_invite_repository.dart';
import '../data/firebase/firestore_subscription_repository.dart';
import '../data/memory/memory_subscription_repository.dart';
import '../services/links/incoming_links.dart';
import '../services/billing/billing_service.dart';
import '../services/billing/revenuecat_billing_service.dart';
import '../services/push/fcm_push_service.dart';
import '../services/push/push_service.dart';
import '../data/firebase/firestore_place_repository.dart';
import '../data/firebase/firestore_privacy_repository.dart';
import '../data/firebase/firestore_user_repository.dart';
import '../data/firebase/unavailable_auth_repository.dart';
import '../data/local/hive_bootstrap.dart';
import '../data/local/hive_cache_repository.dart';
import '../data/local/hive_pending_sync_repository.dart';
import '../data/local/hive_settings_repository.dart';
import '../data/memory/memory_group_repository.dart';
import '../data/memory/memory_invite_repository.dart';
import '../data/memory/memory_privacy_repository.dart';
import '../data/memory/memory_connection_repository.dart';
import '../data/memory/memory_event_repository.dart';
import '../data/memory/memory_follow_repository.dart';
import '../data/memory/memory_history_repository.dart';
import '../data/memory/memory_place_repository.dart';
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
import 'layout_samples.dart';
import 'temporary_fake_members.dart';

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
        NotificationChannel.requests: l10n.channelRequests,
      },
    );

    const String androidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
    const String iosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
    final String billingKey = defaultTargetPlatform == TargetPlatform.iOS ? iosKey : androidKey;
    // Sem a chave pública do RevenueCat neste build, não há compra (só leitura).
    final BillingService billing = billingKey.isEmpty
        ? const UnavailableBillingService()
        : RevenueCatBillingService(
            apiKey: billingKey,
            actions: const PlatformExternalActions(),
          );

    final PlatformGeocodingService geocodingService = PlatformGeocodingService();
    final AppBackends backends = AppBackends(
      auth: firebaseReady ? FirebaseAuthRepository() : const UnavailableAuthRepository(),
      // Sem Firebase não há login, então estes fluxos nunca são alcançados; os
      // repositórios em memória apenas mantêm o grafo de objetos válido.
      users: firebaseReady ? FirestoreUserRepository() : MemoryUserRepository(),
      // Membros fictícios só com --dart-define=LAYOUT_SAMPLES=true (validação de layout).
      groups: firebaseReady
          ? (kLayoutSamples
                ? FakeMembersGroupRepository(FirestoreGroupRepository())
                : FirestoreGroupRepository())
          : MemoryGroupRepository(),
      connections: firebaseReady
          ? FirestoreConnectionRepository()
          : MemoryConnectionRepository(),
      privacy: firebaseReady ? FirestorePrivacyRepository() : MemoryPrivacyRepository(),
      invites: firebaseReady
          ? FirestoreInviteRepository()
          : MemoryInviteRepository(
              groups: MemoryGroupRepository(),
              users: MemoryUserRepository(),
              uid: () => null,
            ),
      subscriptions: firebaseReady
          ? FirestoreSubscriptionRepository()
          : MemorySubscriptionRepository(),
      billing: billing,
      places: firebaseReady ? FirestorePlaceRepository() : MemoryPlaceRepository(),
      history: firebaseReady ? FirestoreHistoryRepository() : MemoryHistoryRepository(),
      follows: firebaseReady ? FirestoreFollowRepository() : MemoryFollowRepository(),
      events: firebaseReady ? FirestoreEventRepository() : MemoryEventRepository(),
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
      push: firebaseReady ? FcmPushService() : const NoopPushService(),
      permissions: DevicePermissionService(
        location: locationSource,
        notifications: notificationService,
      ),
      actions: const PlatformExternalActions(),
      photos: DevicePhotoPicker(),
      links: PlatformIncomingLinks(),
    );
    unawaited(backends.notifications.initialize());
    return AppServices(
      backends,
      alertTexts: () => LocalizedAlertTexts(deviceL10n()),
      sharingTile: createSharingTile(),
    );
  }
}
