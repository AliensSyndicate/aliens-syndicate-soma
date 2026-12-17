import '../models/group_invite.dart';

/// Convites por link/QR e solicitações de entrada. Tudo que altera estado passa
/// pelo servidor (token com hash, capacidade e cobrança revalidadas ali).
///
/// Erros: `AppErrorCode.inviteInvalid`, `inviteExpired`, `inviteRevoked`,
/// `groupUnavailable`, `groupFull`, `alreadyMember`, `requestRejected`,
/// `tooManyRequests`, `permissionDenied`, `notGroupAdmin`.
abstract interface class InviteRepository {
  Future<CreatedInvite> createInvite(String groupId, {Duration? ttl});

  Future<void> revokeInvite(String groupId, String inviteId);

  Stream<List<GroupInvite>> watchInvites(String groupId);

  Future<InvitePreview> preview(String token);

  /// Pede para entrar. Em grupo comum fica `pending` até um membro aprovar; em
  /// grupo Plus o link já vale como autorização e a resposta é `approved`.
  Future<JoinRequestStatus> requestJoin(String token);

  /// Cancela o próprio pedido pendente feito com [token].
  Future<void> cancelRequest(String token);

  Stream<List<JoinRequest>> watchPendingRequests(String groupId);

  /// Grupo comum: qualquer membro aprova ou recusa. Grupo Plus: só o titular.
  Future<void> decide(String groupId, String requesterUid, {required bool approve});
}
