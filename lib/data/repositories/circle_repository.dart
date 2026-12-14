import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/connection_profile.dart';
import '../models/member_location.dart';

abstract interface class CircleRepository {
  Stream<List<Circle>> watchCircles(String uid);

  Stream<List<CircleMember>> watchMembers(String circleId);

  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
  });

  /// Adds [person], who must be connected with [adder] (both follow each
  /// other) and the circle must include [adder]. The person starts with
  /// location sharing off: they turn it on themselves. Throws
  /// `AppErrorCode.notConnected` / `alreadyMember`.
  Future<void> addMember(
    String circleId, {
    required AppUser adder,
    required ConnectionProfile person,
  });

  /// Changes the fields that are not null. Every member may do this.
  Future<void> updateGroup(
    String circleId, {
    String? name,
    String? description,
  });

  /// Uploads the group picture and returns its URL.
  Future<String> uploadGroupPhoto(String circleId, Uint8List bytes);

  /// The person leaves. The group is deleted only when the last member has
  /// left, together with everything inside it.
  Future<void> leaveCircle(String circleId, String uid);

  /// Takes [uid] out of the group. Any member can do it, no approval needed.
  Future<void> removeMember(String circleId, String uid);

  Future<void> setLocationSharing(
    String circleId,
    String uid, {
    required bool enabled,
  });

  Future<void> updateMemberProfile(String circleId, AppUser user);

  /// Writes the latest location for [uid] in [circleId]. Older fixes than the
  /// stored one are rejected (last-writer-wins by fix time).
  Future<void> publishLocation(
    String circleId,
    String uid,
    MemberLocation location,
  );

  /// Requests (or clears when [until] is null) high-frequency live tracking
  /// for [uid] in [circleId] until [until].
  Future<void> setLiveWatch(String circleId, String uid, {DateTime? until});
}
