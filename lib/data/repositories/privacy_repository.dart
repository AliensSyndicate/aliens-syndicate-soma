import '../../domain/privacy/sharing_level.dart';

/// Preferências de privacidade da própria pessoa (nível por conexão, pausa
/// temporária). Só ela lê e grava; quem enxerga o quê é imposto pelas regras.
abstract interface class PrivacyRepository {
  Stream<SharingPrefs> watch(String uid);

  Future<void> save(String uid, SharingPrefs prefs);
}
