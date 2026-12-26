import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'dates.dart';
import 'money.dart';

typedef Json = Map<String, dynamic>;

enum Scope { current, future, all }

enum Status { paid, received, partial, overdue, pending }

/// Arquivo anexado a uma conta. O conteúdo fica no aparelho, em [id].
class Attachment {
  final String id, name;
  const Attachment(this.id, this.name);
  Json toJson() => {'id': id, 'name': name};
  factory Attachment.read(Json j) => Attachment(j['id'], j['name']);
}

class Bill {
  final String name, currency, category, bank, method;
  final String description, notes, card, account;
  final List<Attachment> attachments;
  final int amount;
  final bool income;
  final DateTime due;
  final int? reminder;
  const Bill(
    this.name,
    this.amount,
    this.due, {
    this.income = false,
    this.currency = 'BRL',
    this.category = '',
    this.bank = '',
    this.method = '',
    this.card = '',
    this.account = '',
    this.description = '',
    this.notes = '',
    this.attachments = const [],
    this.reminder,
  });

  Bill dated(
    DateTime date, {
    int? value,
    String? title,
    bool clearReminder = false,
  }) => Bill(
    title ?? name,
    value ?? amount,
    date,
    income: income,
    currency: currency,
    category: category,
    bank: bank,
    method: method,
    card: card,
    account: account,
    description: description,
    notes: notes,
    attachments: attachments,
    reminder: clearReminder ? null : reminder,
  );
  void validate() {
    if (name.trim().isEmpty || amount < 0 || !currencies.contains(currency)) {
      throw ArgumentError();
    }
  }

  Json toJson() => {
    'name': name,
    'amount': amount,
    'due': due.toIso8601String(),
    'income': income,
    'currency': currency,
    'category': category,
    'bank': bank,
    'method': method,
    'card': card,
    'account': account,
    'description': description,
    'notes': notes,
    'attachments': [for (final a in attachments) a.toJson()],
    'reminder': reminder,
  };
  factory Bill.read(Json j) => Bill(
    j['name'],
    j['amount'],
    DateTime.parse(j['due']),
    income: j['income'],
    currency: j['currency'],
    category: j['category'],
    bank: j['bank'],
    method: j['method'],
    card: j['card'] ?? '',
    account: j['account'] ?? '',
    description: j['description'] ?? '',
    notes: j['notes'] ?? '',
    attachments: [
      for (final a in (j['attachments'] as List? ?? const []))
        Attachment.read(a as Json),
    ],
    reminder: j['reminder'],
  );
}

class Payment {
  final String id;
  final int amount;
  final DateTime date;
  Payment(this.amount, this.date, {String? id}) : id = id ?? const Uuid().v4();
  Json toJson() => {'id': id, 'amount': amount, 'date': date.toIso8601String()};
  factory Payment.read(Json j) =>
      Payment(j['amount'], DateTime.parse(j['date']), id: j['id']);
}

class Series {
  final String id;
  final Bill base;
  final Frequency frequency;
  final int every;
  final Frequency unit;
  final int? end;
  final Map<int, Bill?> exceptions;
  final Map<int, List<Payment>> history;
  Series(
    this.base, {
    this.frequency = Frequency.once,
    this.every = 1,
    this.unit = Frequency.monthly,
    String? id,
    int? end,
    Map<int, Bill?>? exceptions,
    Map<int, List<Payment>>? history,
  }) : id = id ?? const Uuid().v4(),
       end = frequency == Frequency.once ? 1 : end,
       exceptions = exceptions ?? {},
       history = history ?? {} {
    base.validate();
  }

  Series withoutReminders() => Series(
    base.dated(base.due, clearReminder: true),
    id: id,
    frequency: frequency,
    every: every,
    unit: unit,
    end: end,
    history: history,
    exceptions: exceptions.map(
      (index, bill) =>
          MapEntry(index, bill?.dated(bill.due, clearReminder: true)),
    ),
  );

  Occurrence? at(int i) {
    if (i < 0 || (end != null && i >= end!)) return null;
    final bill = exceptions.containsKey(i)
        ? exceptions[i]
        : base.dated(frequency.at(base.due, i, every: every, unit: unit));
    return bill == null ? null : Occurrence(this, i, bill);
  }

  Iterable<Occurrence> between(DateTime from, DateTime until) sync* {
    for (
      var i = frequency.firstIndex(base.due, from, every: every, unit: unit);
      end == null || i < end!;
      i++
    ) {
      final date = frequency.at(base.due, i, every: every, unit: unit);
      if (!date.isBefore(until)) break;
      if (!date.isBefore(from) && !exceptions.containsKey(i)) yield at(i)!;
    }
    for (final i in exceptions.keys) {
      final item = at(i);
      if (item != null &&
          !item.bill.due.isBefore(from) &&
          item.bill.due.isBefore(until)) {
        yield item;
      }
    }
  }

  Json toJson() => {
    'id': id,
    'base': base,
    'frequency': frequency.name,
    'every': every,
    'unit': unit.name,
    'end': end,
    'exceptions': exceptions.map((i, b) => MapEntry('$i', b)),
    'history': history.map((i, p) => MapEntry('$i', p)),
  };
  factory Series.read(Json j) => Series(
    Bill.read(j['base']),
    id: j['id'],
    end: j['end'],
    frequency: Frequency.values.byName(j['frequency']),
    every: j['every'] ?? 1,
    unit: Frequency.values.byName(j['unit'] ?? 'monthly'),
    exceptions: (j['exceptions'] as Json).map(
      (i, b) => MapEntry(int.parse(i), b == null ? null : Bill.read(b)),
    ),
    history: (j['history'] as Json).map(
      (i, p) => MapEntry(int.parse(i), [for (final v in p) Payment.read(v)]),
    ),
  );
}

class Occurrence {
  final Series series;
  final int index;
  final Bill bill;
  Occurrence(this.series, this.index, this.bill);
  String get id => '${series.id}/$index';
  List<Payment> get payments => series.history[index] ?? const [];
  int get paid => payments.fold(0, (v, p) => v + p.amount);
  int get remaining => bill.amount - paid;
  // Sem valor, só um pagamento (mesmo de zero) marca a conclusão.
  bool get done => remaining == 0 && (bill.amount > 0 || payments.isNotEmpty);
  bool overdue(DateTime today) => !done && bill.due.isBefore(day(today));
  Status status(DateTime today) => done
      ? (bill.income ? Status.received : Status.paid)
      : paid > 0
      ? Status.partial
      : overdue(today)
      ? Status.overdue
      : Status.pending;
}

class Ledger {
  final List<Series> series;
  final Map<String, int> categories;
  final List<Json> cards, accounts;
  Ledger({
    List<Series>? series,
    Map<String, int>? categories,
    List<Json>? cards,
    List<Json>? accounts,
  }) : series = series ?? [],
       categories = categories ?? {},
       cards = cards ?? [],
       accounts = accounts ?? [];

  String encode() => jsonEncode({
    'version': 1,
    'series': series,
    'categories': categories,
    'cards': cards,
    'accounts': accounts,
  });
  factory Ledger.decode(String data) {
    final j = jsonDecode(data) as Json;
    if (j['version'] != 1) throw const FormatException();
    return Ledger(
      series: [for (final s in j['series']) Series.read(s)],
      categories: Map<String, int>.from(j['categories']),
      cards: List<Json>.from(j['cards'] ?? const []),
      accounts: List<Json>.from(j['accounts'] ?? const []),
    );
  }
  List<Occurrence> range(DateTime start, DateTime end, {String? currency}) => [
    for (final s in series)
      for (final o in s.between(start, end))
        if (currency == null || o.bill.currency == currency) o,
  ]..sort((a, b) => a.bill.due.compareTo(b.bill.due));

  Series find(Occurrence item) =>
      series.singleWhere((s) => s.id == item.series.id);

  /// Procura pelo id `série/índice`, o mesmo gravado no payload das notificações.
  Occurrence? occurrence(String id) {
    final cut = id.lastIndexOf('/');
    final index = cut < 0 ? null : int.tryParse(id.substring(cut + 1));
    if (index == null) return null;
    final owner = id.substring(0, cut);
    return series.where((s) => s.id == owner).firstOrNull?.at(index);
  }

  /// Quita o que falta da ocorrência; false se não existe ou já está quitada.
  bool settle(String id, DateTime date) {
    final item = occurrence(id);
    if (item == null || item.done) return false;
    pay(item, item.remaining, date);
    return true;
  }

  void create(
    Bill bill, {
    String? sourceId,
    Frequency frequency = Frequency.once,
    int every = 1,
    Frequency unit = Frequency.monthly,
    int parts = 1,
    bool settled = false,
    DateTime? today,
  }) {
    bill.validate();
    if (parts != 1 && (bill.income || frequency != Frequency.installment)) {
      throw ArgumentError();
    }
    final amounts = parts == 1
        ? [bill.amount]
        : splitAmount(bill.amount, parts);
    if (sourceId != null && series.any((s) => s.id == sourceId)) {
      throw StateError('duplicate');
    }
    final s = Series(
      bill,
      id: sourceId,
      frequency: frequency,
      every: every,
      unit: unit,
      end: parts == 1 ? null : parts,
    );
    if (parts > 1) {
      for (int i = 0; i < parts; i++) {
        s.exceptions[i] = bill.dated(
          frequency.at(bill.due, i, every: every, unit: unit),
          value: amounts[i],
          title: '${bill.name} · ${i + 1}/$parts',
        );
      }
    }
    series.add(s);
    if (settled) pay(s.at(0)!, amounts.first, today ?? DateTime.now());
  }

  /// Leva o novo total e o nome de um carrinho ao lançamento criado a partir
  /// dele. Nome editado à mão no lançamento é mantido.
  void retotal(String sourceId, int total, String oldName, String name) {
    final position = series.indexWhere((s) => s.id == sourceId);
    if (position < 0) return;
    final s = series[position];
    String renamed(String current) => current == oldName
        ? name
        : current.startsWith('$oldName · ')
        ? '$name${current.substring(oldName.length)}'
        : current;
    Bill updated(Bill bill, int amount) =>
        bill.dated(bill.due, value: amount, title: renamed(bill.name));
    // No parcelado cada parcela é uma exceção, e o total é repartido entre elas.
    final parts = s.frequency == Frequency.installment && s.end != null
        ? [
            for (final e in s.exceptions.entries)
              if (e.value != null) e.key,
          ]
        : <int>[];
    final amounts = parts.length > 1 ? splitAmount(total, parts.length) : null;
    final next = Series(
      updated(s.base, total),
      id: s.id,
      frequency: s.frequency,
      every: s.every,
      unit: s.unit,
      end: s.end,
      history: s.history,
      exceptions: {
        for (final e in s.exceptions.entries)
          e.key: e.value == null
              ? null
              : amounts != null
              ? updated(e.value!, amounts[parts.indexOf(e.key)])
              : s.frequency == Frequency.once
              ? updated(e.value!, total)
              : e.value,
      },
    );
    for (final i in next.history.keys) {
      final item = next.at(i);
      if (item != null && item.paid > item.bill.amount) {
        throw StateError('paid');
      }
    }
    series[position] = next;
  }

  Series _unchanged(Occurrence item) {
    final current = find(item);
    if (!identical(current, item.series) &&
        jsonEncode(current) != jsonEncode(item.series)) {
      throw StateError('stale');
    }
    return current;
  }

  void pay(Occurrence item, int value, DateTime date) {
    final s = _unchanged(item);
    final current = s.at(item.index)!;
    if (current.done ||
        value < 0 ||
        value > current.remaining ||
        value == 0 && current.remaining > 0) {
      throw ArgumentError();
    }
    (s.history[item.index] ??= []).add(Payment(value, date));
  }

  void reopen(Occurrence item) {
    _unchanged(item).history.remove(item.index);
  }

  /// Leva a todas as ocorrências só os campos alterados em [item].
  /// As já quitadas mantêm o valor pago.
  void _changeAll(Series s, Occurrence item, Bill after) {
    final before = item.bill;
    if (s.history.isNotEmpty &&
        (after.currency != before.currency || after.income != before.income)) {
      throw ArgumentError();
    }
    final number = RegExp(r' · \d+/\d+$');
    T pick<T>(T old, T next, T current) => old == next ? current : next;
    DateTime dated(int i, DateTime current) {
      if (after.due == before.due) return current;
      if (s.frequency != Frequency.weekdays &&
          s.frequency != Frequency.weekends) {
        return s.frequency.at(
          after.due,
          i - item.index,
          every: s.every,
          unit: s.unit,
        );
      }
      final days = DateTime.utc(after.due.year, after.due.month, after.due.day)
          .difference(
            DateTime.utc(before.due.year, before.due.month, before.due.day),
          )
          .inDays;
      return addDays(current, days);
    }

    Bill merged(int i, Bill b, int amount) => Bill(
      after.name == before.name
          ? b.name
          : '${after.name.replaceFirst(number, '')}'
                '${number.stringMatch(b.name) ?? ''}',
      amount,
      dated(i, b.due),
      income: pick(before.income, after.income, b.income),
      currency: pick(before.currency, after.currency, b.currency),
      category: pick(before.category, after.category, b.category),
      bank: pick(before.bank, after.bank, b.bank),
      method: pick(before.method, after.method, b.method),
      card: pick(before.card, after.card, b.card),
      account: pick(before.account, after.account, b.account),
      description: pick(before.description, after.description, b.description),
      notes: pick(before.notes, after.notes, b.notes),
      attachments: pick(before.attachments, after.attachments, b.attachments),
      reminder: pick(before.reminder, after.reminder, b.reminder),
    );

    int amountOf(int i, Bill b) {
      if (after.amount == before.amount) return b.amount;
      if (i == item.index) return after.amount;
      final current = s.at(i);
      if (current != null && current.done) return b.amount;
      if (current != null && current.paid > after.amount) throw ArgumentError();
      return after.amount;
    }

    final exceptions = <int, Bill?>{
      for (final i in {...s.exceptions.keys, ...s.history.keys, item.index})
        i: switch (s.at(i)?.bill) {
          null => null,
          final b => merged(i, b, amountOf(i, b)),
        },
    };
    final position = series.indexOf(s);
    series[position] = Series(
      merged(
        0,
        s.base,
        after.amount == before.amount ? s.base.amount : after.amount,
      ),
      id: s.id,
      frequency: s.frequency,
      every: s.every,
      unit: s.unit,
      end: s.end,
      exceptions: exceptions,
      history: s.history,
    );
  }

  void change(Occurrence item, Scope scope, Bill? replacement) {
    final s = _unchanged(item);
    final i = item.index;
    replacement?.validate();
    if (replacement != null) {
      if (item.paid > 0 &&
          (replacement.amount < item.paid ||
              replacement.currency != item.bill.currency ||
              replacement.income != item.bill.income)) {
        throw ArgumentError();
      }
      if (scope == Scope.all) {
        _changeAll(s, item, replacement);
        return;
      }
      if (scope == Scope.current) {
        s.exceptions[i] = replacement;
        return;
      }
      if (s.end != null || s.history.keys.any((k) => k > i)) {
        throw ArgumentError();
      }
      final next = Series(
        replacement,
        frequency: s.frequency,
        every: s.every,
        unit: s.unit,
      );
      if (s.history.containsKey(i)) next.history[0] = s.history[i]!;
      for (final e in s.exceptions.entries) {
        if (e.key > i && e.value == null) next.exceptions[e.key - i] = null;
      }
      series.add(next);
    }
    if (scope == Scope.current && s.frequency != Frequency.once) {
      s.exceptions[i] = null;
      s.history.remove(i);
      return;
    }
    series.remove(s);
    if (scope == Scope.future && i > 0) {
      series.add(
        Series(
          s.base,
          id: s.id,
          frequency: s.frequency,
          every: s.every,
          unit: s.unit,
          end: i,
          exceptions: Map.of(s.exceptions)..removeWhere((k, v) => k >= i),
          history: Map.of(s.history)..removeWhere((k, v) => k >= i),
        ),
      );
    }
  }
}

class Report {
  int received = 0,
      paid = 0,
      expectedIncome = 0,
      expectedExpense = 0,
      openIncome = 0,
      openExpense = 0;
  final byCategory = <String, int>{};
  final List<Occurrence> entries;
  int get realized => received - paid;
  int get projected => realized + openIncome - openExpense;
  Report(Ledger book, DateTime date, String currency)
    : entries = book.range(month(date), month(date, 1), currency: currency) {
    for (final o in entries) {
      final b = o.bill;
      if (b.income) {
        expectedIncome += b.amount;
        openIncome += o.remaining;
      } else {
        expectedExpense += b.amount;
        openExpense += o.remaining;
        byCategory.update(
          b.category,
          (v) => v + b.amount,
          ifAbsent: () => b.amount,
        );
      }
    }
    for (final s in book.series) {
      for (final e in s.history.entries) {
        final b = s.at(e.key)!.bill;
        if (b.currency != currency) continue;
        for (final p in e.value) {
          if (month(p.date) != month(date)) continue;
          if (b.income) {
            received += p.amount;
          } else {
            paid += p.amount;
          }
        }
      }
    }
  }
}
