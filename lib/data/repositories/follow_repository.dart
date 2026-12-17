import '../../domain/follow/trip_follow.dart';

abstract interface class FollowRepository {
  /// Pedidos em que [uid] é quem acompanha (a pessoa que pediu).
  Stream<List<TripFollow>> watchAsFollower(String groupId, String uid);

  /// Pedidos para [uid] ser acompanhado (a pessoa que decide).
  Stream<List<TripFollow>> watchAsTarget(String groupId, String uid);

  Future<void> request(String groupId, String followerUid, String targetUid);

  /// A pessoa acompanhada aceita até [expiresAt].
  Future<void> approve(TripFollow follow, DateTime expiresAt);

  /// Recusa, cancela ou encerra: qualquer um dos dois lados.
  Future<void> end(TripFollow follow);
}
