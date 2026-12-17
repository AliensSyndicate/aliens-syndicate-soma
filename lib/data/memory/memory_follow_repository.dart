import 'dart:async';

import '../../domain/follow/trip_follow.dart';
import '../repositories/follow_repository.dart';

class MemoryFollowRepository implements FollowRepository {
  final Map<String, TripFollow> _items = <String, TripFollow>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  List<TripFollow> get all => _items.values.toList();

  String _key(String groupId, String id) => '$groupId/$id';

  Stream<List<TripFollow>> _watch(bool Function(TripFollow f) test) async* {
    List<TripFollow> now() => _items.values.where(test).toList();
    yield now();
    await for (final _ in _changes.stream) {
      yield now();
    }
  }

  @override
  Stream<List<TripFollow>> watchAsFollower(String groupId, String uid) =>
      _watch((TripFollow f) => f.groupId == groupId && f.followerUid == uid);

  @override
  Stream<List<TripFollow>> watchAsTarget(String groupId, String uid) =>
      _watch((TripFollow f) => f.groupId == groupId && f.targetUid == uid);

  @override
  Future<void> request(String groupId, String followerUid, String targetUid) async {
    final TripFollow f = TripFollow(
      groupId: groupId,
      followerUid: followerUid,
      targetUid: targetUid,
      status: TripFollowStatus.pending,
      createdAt: DateTime.now(),
    );
    _items[_key(groupId, f.id)] = f;
    _changes.add(null);
  }

  @override
  Future<void> approve(TripFollow follow, DateTime expiresAt) async {
    _items[_key(follow.groupId, follow.id)] = TripFollow(
      groupId: follow.groupId,
      followerUid: follow.followerUid,
      targetUid: follow.targetUid,
      status: TripFollowStatus.approved,
      createdAt: follow.createdAt,
      expiresAt: expiresAt,
    );
    _changes.add(null);
  }

  @override
  Future<void> end(TripFollow follow) async {
    _items.remove(_key(follow.groupId, follow.id));
    _changes.add(null);
  }
}
