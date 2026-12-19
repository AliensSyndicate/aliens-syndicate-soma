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

const _weekdays = {1, 2, 3, 4, 5};
const _weekends = {6, 7};

/// Quantidade de dias com `weekday` em `wd` dentro de [from, from + days).
int _countMatching(DateTime from, int days, Set<int> wd) {
  final full = days ~/ 7;
  var count = full * wd.length;
  for (var i = 0; i < days % 7; i++) {
    if (wd.contains(addDays(from, full * 7 + i).weekday)) count++;
  }
  return count;
}

/// O j-ésimo dia (0 = primeiro) estritamente depois de [after] cujo weekday está em [wd].
DateTime _nthMatch(DateTime after, Set<int> wd, int j) {
  var first = addDays(after, 1);
  while (!wd.contains(first.weekday)) {
    first = addDays(first, 1);
  }
  final offsets = [for (final w in wd) (w - first.weekday + 7) % 7]..sort();
  return addDays(first, 7 * (j ~/ wd.length) + offsets[j % wd.length]);
}

enum Frequency {
  once,
  daily,
  weekdays,
  weekends,
  weekly,
  monthly,
  quarterly,
  yearly,
  installment,
  custom;

  /// Data da ocorrência [index]. Em [custom], avança [every] passos de [unit].
  DateTime at(DateTime start, int index, {int every = 1, Frequency? unit}) {
    if (this == custom) return unit!.at(start, index * every);
    return switch (this) {
      once => start,
      custom => start,
      daily => addDays(start, index),
      weekdays => index == 0 ? start : _nthMatch(start, _weekdays, index - 1),
      weekends => index == 0 ? start : _nthMatch(start, _weekends, index - 1),
      weekly => addDays(start, index * 7),
      monthly => addMonths(start, index),
      quarterly => addMonths(start, index * 3),
      yearly => addMonths(start, index * 12),
      installment => addMonths(start, index),
    };
  }

  int firstIndex(
    DateTime start,
    DateTime from, {
    int every = 1,
    Frequency? unit,
  }) {
    if (this == custom) {
      final k = unit!.firstIndex(start, from);
      return (k + every - 1) ~/ every;
    }
    if (from.isBefore(start) || this == once) return 0;
    final months = (from.year - start.year) * 12 + from.month - start.month;
    final days = DateTime.utc(
      from.year,
      from.month,
      from.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return switch (this) {
      once => 0,
      custom => 0,
      daily => days,
      // Índice 0 é o próprio início; depois, cada dia correspondente.
      weekdays =>
        days == 0
            ? 0
            : 1 + _countMatching(addDays(start, 1), days - 1, _weekdays),
      weekends =>
        days == 0
            ? 0
            : 1 + _countMatching(addDays(start, 1), days - 1, _weekends),
      weekly => days ~/ 7,
      monthly => months,
      quarterly => months ~/ 3,
      yearly => months ~/ 12,
      installment => months,
    };
  }
}
