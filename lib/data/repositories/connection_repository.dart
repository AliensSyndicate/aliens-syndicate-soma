import '../models/connection_profile.dart';
import '../models/connection_user.dart';

/// Mutações de conexões passam pela Cloud Function `connections`, nunca por escrita direta.
abstract interface class ConnectionRepository {
  Stream<List<ConnectionProfile>> watchConnections(String uid);

  /// Emite quando qualquer solicitação ou vínculo de [uid] muda em outro dispositivo, permitindo atualizar as listas.
  Stream<void> watchChanges(String uid);

  /// Com [query] de 3+ caracteres, busca globalmente por nome ou código; caso contrário, lista [tab] (pendentes primeiro).
  Future<ConnectionsPage> list(
    String uid, {
    required ConnectionsTab tab,
    String query = '',
    String? cursor,
  });

  /// Retorna null se o código for inválido, não existir ou pertencer ao próprio usuário.
  Future<ConnectionUser?> lookup(String uid, String code);

  Future<void> update(String uid, ConnectionUser user, ConnectionAction action);

  /// Retorna o código do usuário, solicitando geração ao backend caso ainda não exista (ou null se falhar).
  Future<String?> ensureCode(String uid);
}
