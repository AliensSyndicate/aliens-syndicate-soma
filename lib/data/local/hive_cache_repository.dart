import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';
import '../repositories/cache_repository.dart';
import 'hive_schema.dart';

class HiveCacheRepository implements CacheRepository {
  HiveCacheRepository() : _box = Hive.box<dynamic>(HiveSchema.cacheBox);

  final Box<dynamic> _box;

  String _userKey(String uid) => 'user:$uid';
  String _circlesKey(String uid) => 'circles:$uid';
  String _membersKey(String circleId) => 'members:$circleId';
  String _ownLocationKey(String circleId) => 'ownLocation:$circleId';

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
  List<Circle> circles(String uid) =>
      _read(_circlesKey(uid)).map(Circle.fromMap).toList();

  @override
  Future<void> saveCircles(String uid, List<Circle> circles) => _box.put(
    _circlesKey(uid),
    jsonEncode(circles.map((Circle c) => c.toMap()).toList()),
  );

  @override
  List<CircleMember> members(String circleId) =>
      _read(_membersKey(circleId)).map(CircleMember.fromMap).toList();

  @override
  Future<void> saveMembers(String circleId, List<CircleMember> members) =>
      _box.put(
        _membersKey(circleId),
        jsonEncode(members.map((CircleMember m) => m.toMap()).toList()),
      );

  @override
  MemberLocation? ownLocation(String circleId) {
    final String? raw = _box.get(_ownLocationKey(circleId)) as String?;
    if (raw == null) return null;
    try {
      return MemberLocation.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveOwnLocation(String circleId, MemberLocation location) =>
      _box.put(_ownLocationKey(circleId), jsonEncode(location.toMap()));

  @override
  Future<void> clear() => _box.clear();
}
