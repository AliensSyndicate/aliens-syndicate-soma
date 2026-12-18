import '../app/app_services.dart';
import '../data/memory/memory_auth_repository.dart';
import '../data/memory/memory_group_repository.dart';
import '../data/memory/memory_invite_repository.dart';
import '../data/memory/memory_privacy_repository.dart';
import '../data/memory/memory_connection_repository.dart';
import '../data/memory/memory_event_repository.dart';
import '../data/memory/memory_follow_repository.dart';
import '../data/memory/memory_history_repository.dart';
import '../data/memory/memory_local_repositories.dart';
import '../data/memory/memory_place_repository.dart';
import '../data/memory/memory_user_repository.dart';
import '../data/models/app_settings.dart';
import '../data/models/auth_session.dart';
import '../services/links/incoming_links.dart';
import '../services/device/battery_source.dart';
import '../services/geocoding/geocoding_service.dart';
import '../services/location/scripted_location_source.dart';
import '../services/notifications/notification_service.dart';
import '../services/permissions/permission_service.dart';
import '../services/places/nearby_places_service.dart';
import '../services/platform/external_actions.dart';
import '../services/platform/photo_picker.dart';
import '../data/memory/memory_subscription_repository.dart';
import '../data/models/group.dart';
import '../services/billing/billing_service.dart';
import '../services/push/push_service.dart';

class MemoryBackends {
  MemoryBackends({AuthSession? session, AppSettings settings = const AppSettings()})
      : auth = MemoryAuthRepository(initial: session),
        settingsRepo = MemorySettingsRepository(settings);

  final MemoryAuthRepository auth;
  final MemoryUserRepository users = MemoryUserRepository();
  late final MemoryConnectionRepository connections =
      MemoryConnectionRepository(users: users);
  final MemoryPrivacyRepository privacy = MemoryPrivacyRepository();
  late final MemoryGroupRepository groups = MemoryGroupRepository(
    connections: connections,
    privacy: privacy,
  );
  late final MemoryInviteRepository invites = MemoryInviteRepository(
    groups: groups,
    users: users,
    uid: () => auth.currentSession?.uid,
  );
  final MemorySubscriptionRepository subscriptions =
      MemorySubscriptionRepository();
  late final MemoryBillingService billing = _wireBilling();
  final MemoryPlaceRepository places = MemoryPlaceRepository();
  final MemoryHistoryRepository history = MemoryHistoryRepository();
  final MemoryFollowRepository follows = MemoryFollowRepository();
  final MemoryEventRepository events = MemoryEventRepository();
  final MemorySettingsRepository settingsRepo;
  final MemoryPendingSyncRepository pending = MemoryPendingSyncRepository();
  final MemoryCacheRepository cache = MemoryCacheRepository();
  final ScriptedLocationSource location = ScriptedLocationSource();
  final FixedBatterySource battery = FixedBatterySource(const BatteryReading(80, false));
  final RecordingNotificationService notifications = RecordingNotificationService();
  final MemoryPushService push = MemoryPushService();
  final MemoryIncomingLinks links = MemoryIncomingLinks();
  final MemoryPermissionService permissions = MemoryPermissionService();
  final RecordingExternalActions actions = RecordingExternalActions();
  final MemoryNearbyPlacesService nearbyPlaces = MemoryNearbyPlacesService();

  MemoryBillingService _wireBilling() {
    subscriptions.onCapacityChanged = (String id, int? max, String? owner) {
      if (max == null) {
        invites.capacity.remove(id);
        invites.payers.remove(id);
      } else {
        invites.capacity[id] = max;
        invites.payers[id] = owner!;
      }
    };
    groups.capacityOf = (String id) =>
        subscriptions[id]?.maxMembers ?? Group.maxMembers;
    groups.payerOf = (String id) => subscriptions[id]?.ownerUid;
    return MemoryBillingService(subscriptions);
  }

  AppBackends toBackends() => AppBackends(
        auth: auth,
        users: users,
        groups: groups,
        connections: connections,
        privacy: privacy,
        invites: invites,
        subscriptions: subscriptions,
        billing: billing,
        places: places,
        history: history,
        follows: follows,
        events: events,
        settings: settingsRepo,
        pending: pending,
        cache: cache,
        location: location,
        battery: battery,
        geocoding: const NoGeocodingService(),
        nearbyPlaces: nearbyPlaces,
        notifications: notifications,
        push: push,
        permissions: permissions,
        actions: actions,
        photos: _NoPhotoPicker(),
        links: links,
      );
}

class _NoPhotoPicker implements PhotoPicker {
  @override
  Future<Null> pick(PhotoSource source) async => null;
}
