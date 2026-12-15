enum AuthProvider { google, apple, email, unknown }

class AuthSession {
  const AuthSession({
    required this.uid,
    required this.provider,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = true,
  });

  final String uid;
  final AuthProvider provider;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;

  (String, String) get splitName {
    final List<String> parts = (displayName ?? '').trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return ('', '');
    return (parts.first, parts.skip(1).join(' '));
  }
}
