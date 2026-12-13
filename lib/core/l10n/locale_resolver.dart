import 'dart:ui';

/// Supported locales and how the device language maps onto them.
abstract final class AppLocales {
  static const Locale english = Locale('en', 'US');
  static const Locale portuguese = Locale('pt', 'BR');
  static const Locale spanish = Locale('es', 'ES');

  static const Locale fallback = english;
  static const List<Locale> supported = <Locale>[english, portuguese, spanish];

  /// Picks the supported locale for the device's preferred languages: the
  /// first preferred language we translate wins (any region of Portuguese
  /// uses pt-BR, any region of Spanish uses es-ES); otherwise en-US.
  static Locale resolve(List<Locale>? preferred) {
    for (final Locale locale in preferred ?? const <Locale>[]) {
      for (final Locale candidate in supported) {
        if (candidate.languageCode == locale.languageCode) return candidate;
      }
    }
    return fallback;
  }
}
