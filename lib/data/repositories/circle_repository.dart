import '../models/app_user.dart';
import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_location.dart';
import '../models/member_role.dart';

abstract interface class CircleRepository {
  Stream<List<Circle>> watchCircles(String uid);

  Stream<List<CircleMember>> watchMembers(String circleId);

  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
    required MemberRole role,
  });

  /// Joins the circle that currently owns [code]. Throws
  /// `AppErrorCode.invalidInviteCode` / `expiredInviteCode` / `alreadyMember`.
  Future<Circle> joinWithCode({
    required String code,
    required AppUser user,
    required MemberRole role,
  });

  Future<void> renameCircle(String circleId, String name);

  Future<Circle> regenerateInviteCode(String circleId);

  Future<void> leaveCircle(String circleId, String uid);

  Future<void> removeMember(String circleId, String uid);

  Future<void> setAdmin(String circleId, String uid, {required bool isAdmin});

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
  Future<void> setLiveWatch(
    String circleId,
    String uid, {
    DateTime? until,
  });
}
