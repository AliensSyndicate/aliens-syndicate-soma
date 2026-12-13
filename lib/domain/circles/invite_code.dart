import 'dart:math';

/// Circle invite codes: six characters, shown as two groups of three.
abstract final class InviteCode {
  static const int length = 6;

  /// How long a generated code stays valid (estimated, see MECHANICS.md).
  static const Duration validity = Duration(days: 7);

  // No ambiguous characters (0/O, 1/I/L).
  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String generate([Random? random]) {
    final Random rng = random ?? Random.secure();
    return List<String>.generate(length, (_) => _alphabet[rng.nextInt(_alphabet.length)]).join();
  }

  static String normalize(String input) =>
      input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static bool isWellFormed(String input) => normalize(input).length == length;

  static String display(String code) {
    final String c = normalize(code);
    if (c.length != length) return c;
    return '${c.substring(0, 3)}-${c.substring(3)}';
  }
}
