import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:bruci/core/l10n/generated/app_localizations.dart';
import 'package:bruci/core/l10n/locale_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

Set<String> _keys(String file) => (jsonDecode(File('lib/core/l10n/arb/$file').readAsStringSync())
        as Map<String, dynamic>)
    .keys
    .where((String k) => !k.startsWith('@'))
    .toSet();

void main() {
  test('every language has exactly the same keys', () {
    final Set<String> en = _keys('app_en.arb');
    expect(_keys('app_pt.arb'), en);
    expect(_keys('app_es.arb'), en);
  });

  test('device language resolution', () {
    expect(AppLocales.resolve(const <Locale>[Locale('pt', 'PT')]), AppLocales.portuguese);
    expect(AppLocales.resolve(const <Locale>[Locale('es', 'MX')]), AppLocales.spanish);
    expect(AppLocales.resolve(const <Locale>[Locale('fr', 'FR'), Locale('es', 'ES')]), AppLocales.spanish);
    expect(AppLocales.resolve(const <Locale>[Locale('de', 'DE')]), AppLocales.english);
    expect(AppLocales.resolve(null), AppLocales.english);
  });

  test('translations load for the three locales', () {
    expect(lookupAppLocalizations(AppLocales.english).tabLocation, 'Location');
    expect(lookupAppLocalizations(AppLocales.portuguese).tabLocation, 'Localização');
    expect(lookupAppLocalizations(AppLocales.spanish).tabLocation, 'Ubicación');
    expect(lookupAppLocalizations(AppLocales.portuguese).membersCount(3), '3 membros');
  });
}
