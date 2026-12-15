import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';
import '../repositories/cache_repository.dart';
import '../repositories/pending_sync_repository.dart';
import '../repositories/settings_repository.dart';

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  AppSettings load() => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}

class MemoryPendingSyncRepository implements PendingSyncRepository {
  final Map<String, PendingPoint> _items = <String, PendingPoint>{};

  @override
  List<PendingPoint> pending() => _items.values.toList();

  @override
  Future<void> enqueue(PendingPoint point) async => _items[point.key] = point;

  @override
  Future<void> remove(Iterable<String> ids) async => ids.forEach(_items.remove);
}

class MemoryCacheRepository implements CacheRepository {
  final Map<String, AppUser> _users = <String, AppUser>{};
  final Map<String, List<Circle>> _circles = <String, List<Circle>>{};
  final Map<String, List<CircleMember>> _members =
      <String, List<CircleMember>>{};
  final Map<String, MemberLocation> _ownLocations = <String, MemberLocation>{};

  @override
  AppUser? user(String uid) => _users[uid];

  @override
  Future<void> saveUser(AppUser user) async => _users[user.uid] = user;

  @override
  List<Circle> circles(String uid) => _circles[uid] ?? const <Circle>[];

  @override
  Future<void> saveCircles(String uid, List<Circle> circles) async =>
      _circles[uid] = circles;

  @override
  List<CircleMember> members(String circleId) =>
      _members[circleId] ?? const <CircleMember>[];

  @override
  Future<void> saveMembers(String circleId, List<CircleMember> members) async =>
      _members[circleId] = members;

  @override
  MemberLocation? ownLocation(String circleId) => _ownLocations[circleId];

  @override
  Future<void> saveOwnLocation(
    String circleId,
    MemberLocation location,
  ) async => _ownLocations[circleId] = location;

  @override
  Future<void> clear() async {
    _users.clear();
    _circles.clear();
    _members.clear();
    _ownLocations.clear();
  }
}
