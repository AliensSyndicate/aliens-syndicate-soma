import 'dart:math' as math;

/// Formata e lê códigos de 8 caracteres; códigos reais são atribuídos no backend.
abstract final class UserCode {
  static const int length = 8;
  static const String _chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _scheme = 'bruci';
  static const String _host = 'connect';
  static final RegExp _pattern = RegExp(r'^[A-Z0-9]{8}$');
  static final math.Random _random = math.Random.secure();

  /// Apenas para backends em memória; códigos reais vêm do backend.
  static String generate() => String.fromCharCodes(
    Iterable<int>.generate(
      length,
      (_) => _chars.codeUnitAt(_random.nextInt(_chars.length)),
    ),
  );

  static String? normalize(String? value) {
    if (value == null) return null;
    final String code = value.trim().replaceFirst('#', '').toUpperCase();
    return _pattern.hasMatch(code) ? code : null;
  }

  static String format(String code) => '#${code.toUpperCase()}';

  static String qrPayload(String code) => Uri(
    scheme: _scheme,
    host: _host,
    queryParameters: <String, String>{'code': code.toUpperCase()},
  ).toString();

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
