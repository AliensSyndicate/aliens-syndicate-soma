import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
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
  final Map<String, List<Group>> _groups = <String, List<Group>>{};
  final Map<String, List<GroupMember>> _members =
      <String, List<GroupMember>>{};
  final Map<String, MemberLocation> _ownLocations = <String, MemberLocation>{};

  @override
  AppUser? user(String uid) => _users[uid];

  @override
  Future<void> saveUser(AppUser user) async => _users[user.uid] = user;

  @override
  List<Group> groups(String uid) => _groups[uid] ?? const <Group>[];

  @override
  Future<void> saveGroups(String uid, List<Group> groups) async =>
      _groups[uid] = groups;

  @override
  List<GroupMember> members(String groupId) =>
      _members[groupId] ?? const <GroupMember>[];

  @override
  Future<void> saveMembers(String groupId, List<GroupMember> members) async =>
      _members[groupId] = members;

  @override
  MemberLocation? ownLocation(String groupId) => _ownLocations[groupId];

  @override
  Future<void> saveOwnLocation(
    String groupId,
    MemberLocation location,
  ) async => _ownLocations[groupId] = location;

  final Map<String, List<Map<String, dynamic>>> _schedules = <String, List<Map<String, dynamic>>>{};

  @override
  List<Map<String, dynamic>> schedules(String uid) => _schedules[uid] ?? const <Map<String, dynamic>>[];

  @override
  Future<void> saveSchedules(String uid, List<Map<String, dynamic>> schedules) async =>
      _schedules[uid] = schedules;

  final Map<String, Map<String, dynamic>> _trips = <String, Map<String, dynamic>>{};

  @override
  Map<String, dynamic>? activeTrip(String uid) => _trips[uid];

  @override
  Future<void> saveActiveTrip(String uid, Map<String, dynamic>? trip) async {
    if (trip == null) {
      _trips.remove(uid);
    } else {
      _trips[uid] = trip;
    }
  }

  @override
  Future<void> clear() async {
    _trips.clear();
    _schedules.clear();
    _users.clear();
    _groups.clear();
    _members.clear();
    _ownLocations.clear();
  }
}
