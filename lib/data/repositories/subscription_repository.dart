import '../../domain/plus/group_subscription.dart';

/// Leitura das assinaturas Plus (a escrita é só do servidor).
abstract interface class SubscriptionRepository {
  /// Assinatura do grupo, ou `null` se for um grupo comum (ou se o acesso for negado).
  Stream<GroupSubscription?> watchForGroup(String groupId);

  /// Assinaturas pagas por [uid], inclusive de grupos inativos (que somem da lista de grupos).
  Stream<List<GroupSubscription>> watchOwned(String uid);
}
