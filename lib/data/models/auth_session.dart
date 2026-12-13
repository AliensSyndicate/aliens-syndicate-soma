enum AuthProvider { google, apple, unknown }

/// Identity returned by the authentication provider.
class AuthSession {
  const AuthSession({
    required this.uid,
    required this.provider,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  final String uid;
  final AuthProvider provider;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  /// Best-effort split of the provider display name into first/last name.
  (String, String) get splitName {
    final List<String> parts = (displayName ?? '').trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return ('', '');
    return (parts.first, parts.skip(1).join(' '));
  }
}
