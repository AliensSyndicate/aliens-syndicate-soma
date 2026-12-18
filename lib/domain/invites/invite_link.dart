/// Link de convite de grupo: `{base}/invite/{token}`. O token é aleatório de
/// 256 bits em base64url (43 caracteres); quem lê o banco só vê o hash.
abstract final class InviteLink {
  /// Domínio dos links. Configurável em build: `--dart-define=INVITE_BASE_URL=...`.
  /// O padrão é o domínio do Firebase Hosting do projeto (ver `firebase/hosting`); ao
  /// ter domínio próprio, troque aqui e em `assetlinks.json`/`apple-app-site-association`.
  static const String baseUrl = String.fromEnvironment(
    'INVITE_BASE_URL',
    defaultValue: 'https://bruci-edc57.web.app',
  );

  static final RegExp _token = RegExp(r'^[A-Za-z0-9_-]{43}$');

  static bool isToken(String? value) => value != null && _token.hasMatch(value);

  static String build(String token, {String base = baseUrl}) {
    final String clean = base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
    return '$clean/invite/$token';
  }

  /// Extrai o token de um link colado, do conteúdo de um QR ou do próprio
  /// token. Devolve null quando não parece um convite.
  static String? parse(String? input) {
    if (input == null) return null;
    final String text = input.trim();
    if (text.isEmpty) return null;
    if (isToken(text)) return text;
    final Uri? uri = Uri.tryParse(text);
    if (uri == null) return null;
    final String? query = uri.queryParameters['token'] ?? uri.queryParameters['invite'];
    if (isToken(query)) return query;
    final List<String> segments = uri.pathSegments
        .where((String s) => s.isNotEmpty)
        .toList();
    final int at = segments.indexOf('invite');
    if (at >= 0 && at + 1 < segments.length && isToken(segments[at + 1])) {
      return segments[at + 1];
    }
    return null;
  }
}
