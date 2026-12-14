import 'dart:math' as math;

/// The 8-character code that identifies a person to others: shown as a QR
/// code and typed in the search box. The backend assigns the real ones; this
/// only formats, reads and (for the in-memory backends) generates them.
abstract final class UserCode {
  static const int length = 8;
  static const String _chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _scheme = 'bruci';
  static const String _host = 'connect';
  static final RegExp _pattern = RegExp(r'^[A-Z0-9]{8}$');
  static final math.Random _random = math.Random.secure();

  /// A new random code (in-memory backends only).
  static String generate() => String.fromCharCodes(
    Iterable<int>.generate(
      length,
      (_) => _chars.codeUnitAt(_random.nextInt(_chars.length)),
    ),
  );

  /// The code as typed or scanned: optional leading `#`, any case. Null when
  /// it is not exactly eight letters or digits.
  static String? normalize(String? value) {
    if (value == null) return null;
    final String code = value.trim().replaceFirst('#', '').toUpperCase();
    return _pattern.hasMatch(code) ? code : null;
  }

  /// `#ABCD1234`, how the code is shown to people.
  static String format(String code) => '#${code.toUpperCase()}';

  /// What the QR code holds: only the code, nothing personal.
  static String qrPayload(String code) => Uri(
    scheme: _scheme,
    host: _host,
    queryParameters: <String, String>{'code': code.toUpperCase()},
  ).toString();

  /// The code inside a scanned QR payload (`bruci://connect?code=…`) or a plain
  /// code. Null for anything else.
  static String? fromScan(String? raw) {
    if (raw == null) return null;
    final String text = raw.trim();
    final Uri? uri = Uri.tryParse(text);
    if (uri != null && uri.scheme == _scheme && uri.host == _host) {
      return normalize(uri.queryParameters['code']);
    }
    return normalize(text);
  }
}
