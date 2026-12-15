import 'dart:ui';

abstract final class AppLocales {
  static const Locale english = Locale('en', 'US');
  static const Locale portuguese = Locale('pt', 'BR');
  static const Locale spanish = Locale('es', 'ES');

  static const Locale fallback = english;
  static const List<Locale> supported = <Locale>[english, portuguese, spanish];

  /// Seleciona o primeiro idioma preferido suportado comparando apenas
  /// `languageCode` (qualquer variante de pt usa pt-BR e de es usa es-ES);
  /// caso contrário, retorna en-US.
  static Locale resolve(List<Locale>? preferred) {
    for (final Locale locale in preferred ?? const <Locale>[]) {
      for (final Locale candidate in supported) {
        if (candidate.languageCode == locale.languageCode) return candidate;
      }
    }
    return fallback;
  }
}
