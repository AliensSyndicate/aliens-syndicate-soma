import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../data/models/app_settings.dart';
import 'generated/app_localizations.dart';

/// Locale-aware formatting of dates, times, numbers, distances and speeds.
class Formatters {
  Formatters(this.locale, this.l10n, DistanceUnit unit) : _imperial = _usesImperial(locale, unit);

  final Locale locale;
  final AppLocalizations l10n;
  final bool _imperial;

  static const double _metersPerMile = 1609.344;
  static const double _feetPerMeter = 3.28084;

  static bool _usesImperial(Locale locale, DistanceUnit unit) => switch (unit) {
        DistanceUnit.imperial => true,
        DistanceUnit.metric => false,
        DistanceUnit.automatic => const <String>{'US', 'LR', 'MM'}.contains(locale.countryCode),
      };

  String get _tag => locale.toLanguageTag();

  String number(num value, {int decimals = 0}) =>
      NumberFormat.decimalPatternDigits(locale: _tag, decimalDigits: decimals).format(value);

  String percent(int value) => NumberFormat.percentPattern(_tag).format(value / 100);

  String distance(double meters) {
    if (_imperial) {
      final double miles = meters / _metersPerMile;
      if (miles < 0.1) return l10n.unitFeet(number(meters * _feetPerMeter));
      return l10n.unitMiles(number(miles, decimals: miles < 10 ? 1 : 0));
    }
    if (meters < 1000) return l10n.unitMeters(number(meters));
    final double km = meters / 1000;
    return l10n.unitKilometers(number(km, decimals: km < 10 ? 1 : 0));
  }

  String speed(double metersPerSecond) => _imperial
      ? l10n.unitMph(number(metersPerSecond * 2.236936))
      : l10n.unitKmh(number(metersPerSecond * 3.6));

  String time(DateTime t) => DateFormat.jm(_tag).format(t);

  String date(DateTime t) => DateFormat.MMMEd(_tag).format(t);

  String day(DateTime t, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime d = DateTime(t.year, t.month, t.day);
    final int diff = today.difference(d).inDays;
    if (diff == 0) return l10n.today;
    if (diff == 1) return l10n.yesterday;
    return date(t);
  }

  String relative(DateTime t, DateTime now) {
    final Duration ago = now.difference(t);
    if (ago.inMinutes < 1) return l10n.timeNow;
    if (ago.inMinutes < 60) return l10n.minutesAgo(ago.inMinutes);
    if (ago.inHours < 24) return l10n.hoursAgo(ago.inHours);
    return l10n.daysAgo(ago.inDays);
  }

  String duration(Duration d) {
    if (d.inHours >= 1) return l10n.durationHoursMinutes(d.inHours, d.inMinutes % 60);
    return l10n.durationMinutes(d.inMinutes < 1 ? 1 : d.inMinutes);
  }
}
