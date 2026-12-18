import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/group_member.dart';
import '../models/member_location.dart';
import '../repositories/cache_repository.dart';
import 'hive_schema.dart';

class HiveCacheRepository implements CacheRepository {
  HiveCacheRepository() : _box = Hive.box<dynamic>(HiveSchema.cacheBox);

  final Box<dynamic> _box;

  String _userKey(String uid) => 'user:$uid';
  String _groupsKey(String uid) => 'groups:$uid';
  String _membersKey(String groupId) => 'members:$groupId';
  String _ownLocationKey(String groupId) => 'ownLocation:$groupId';

  List<Map<String, dynamic>> _read(String key) {
    final String? raw = _box.get(key) as String?;
    if (raw == null) return const <Map<String, dynamic>>[];
    try {
      return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    } on FormatException {
      return const <Map<String, dynamic>>[];
    }
  }

  @override
  AppUser? user(String uid) {
    final String? raw = _box.get(_userKey(uid)) as String?;
    if (raw == null) return null;
    try {
      return AppUser.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveUser(AppUser user) => _box.put(
    _userKey(user.uid),
    jsonEncode(<String, dynamic>{
      ...user.toMap(),
      if (user.userCode != null) 'userCode': user.userCode,
    }),
  );

  @override
  List<Group> groups(String uid) =>
      _read(_groupsKey(uid)).map(Group.fromMap).toList();

  @override
  Future<void> saveGroups(String uid, List<Group> groups) => _box.put(
    _groupsKey(uid),
    jsonEncode(groups.map((Group c) => c.toMap()).toList()),
  );

  @override
  List<GroupMember> members(String groupId) =>
      _read(_membersKey(groupId)).map(GroupMember.fromMap).toList();

  @override
  Future<void> saveMembers(String groupId, List<GroupMember> members) =>
      _box.put(
        _membersKey(groupId),
        jsonEncode(members.map((GroupMember m) => m.toMap()).toList()),
      );

  @override
  MemberLocation? ownLocation(String groupId) {
    final String? raw = _box.get(_ownLocationKey(groupId)) as String?;
    if (raw == null) return null;
    try {
      return MemberLocation.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveOwnLocation(String groupId, MemberLocation location) =>
      _box.put(_ownLocationKey(groupId), jsonEncode(location.toMap()));

  String _tripKey(String uid) => 'trip:$uid';

  @override
  Map<String, dynamic>? activeTrip(String uid) {
    final String? raw = _box.get(_tripKey(uid)) as String?;
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveActiveTrip(String uid, Map<String, dynamic>? trip) =>
      trip == null
      ? _box.delete(_tripKey(uid))
      : _box.put(_tripKey(uid), jsonEncode(trip));

  @override
  List<Map<String, dynamic>> schedules(String uid) => _read('schedules:$uid');

  @override
  Future<void> saveSchedules(String uid, List<Map<String, dynamic>> schedules) =>
      _box.put('schedules:$uid', jsonEncode(schedules));

  @override
  Future<void> clear() => _box.clear();
}
