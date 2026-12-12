import 'dart:math';

DateTime day(DateTime date) => DateTime(date.year, date.month, date.day);
DateTime month(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month + offset);
DateTime addDays(DateTime date, int count) =>
    DateTime(date.year, date.month, date.day + count);
DateTime addMonths(DateTime date, int count) {
  final end = DateTime(date.year, date.month + count + 1, 0);
  return DateTime(end.year, end.month, min(date.day, end.day));
}

enum Frequency {
  once,
  daily,
  weekly,
  monthly,
  quarterly,
  yearly;

  DateTime at(DateTime start, int index) => switch (this) {
    once => start,
    daily => addDays(start, index),
    weekly => addDays(start, index * 7),
    monthly => addMonths(start, index),
    quarterly => addMonths(start, index * 3),
    yearly => addMonths(start, index * 12),
  };

  int firstIndex(DateTime start, DateTime from) {
    if (from.isBefore(start) || this == once) return 0;
    final months = (from.year - start.year) * 12 + from.month - start.month;
    final days = DateTime.utc(
      from.year,
      from.month,
      from.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return switch (this) {
      once => 0,
      daily => days,
      weekly => days ~/ 7,
      monthly => months,
      quarterly => months ~/ 3,
      yearly => months ~/ 12,
    };
  }
}
