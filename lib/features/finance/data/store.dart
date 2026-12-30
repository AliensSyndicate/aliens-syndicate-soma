import 'dart:async';
import 'dart:convert';

import '../../auth/account.dart';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../domain/ledger.dart';
import '../../notifications/reminders.dart';

class Store extends ChangeNotifier {
  final Box<String> box;
  final Reminders? reminders;
  Ledger book;
  SyncState _status = SyncState.local;
  SyncState get status => _status;
  set status(SyncState value) {
    _status = value;
    notifyListeners();
  }

  void Function()? afterSave;
  bool writing = false;
  int _remoteVersion = 0;
  Future<bool> accept(String expected, Ledger incoming) async {
    if (writing || book.encode() != expected) return false;
    writing = true;
    try {
      await box.put('ledger', incoming.encode());
      _remoteVersion++;
      book = incoming;
      notifyListeners();
    } finally {
      writing = false;
    }
    await schedule();
    return true;
  }

  Store(this.box, {this.reminders})
    : book = Ledger.decode(
        box.get('ledger', defaultValue: Ledger().encode())!,
      ) {
    reminders?.onSettle = settle;
  }

  Future<void> settle(String id) async {
    if (book.occurrence(id)?.done ?? true) return;
    await write((next) => next.settle(id, DateTime.now()));
  }

  Future<void> write(
    void Function(Ledger) operation, {
    bool clearing = false,
    bool clearRecords = false,
    Iterable<String> removeRecords = const [],
  }) async {
    if (writing) throw StateError('busy');
    writing = true;
    try {
      final next = Ledger.decode(book.encode());
      operation(next);
      final removed = {
        if (clearRecords) ...[
          for (final card in book.cards)
            if (card['id'] != null) 'creditCards/${card['id']}',
          for (final account in book.accounts)
            if (account['id'] != null) 'accounts/${account['id']}',
        ],
        ...removeRecords,
      };
      await box.putAll({
        'ledger': next.encode(),
        if (removed.isNotEmpty && afterSave != null)
          'clearRecords': jsonEncode(
            {
              ...List<String>.from(jsonDecode(box.get('clearRecords') ?? '[]')),
              ...removed,
            }.toList(),
          ),
      });
      if (clearing) _remoteVersion++;
      book = next;
      notifyListeners();
    } finally {
      writing = false;
    }
    afterSave?.call();
    // Reagendar os lembretes é lento e não pode segurar a tela que salvou.
    unawaited(schedule());
  }

  Future<void> schedule() async {
    if (reminders == null) return;
    try {
      // Sobras do antigo "Adiar 1 hora"; as chaves entram na sincronização.
      for (final key
          in box.keys
              .whereType<String>()
              .where((k) => k.startsWith('later/'))
              .toList()) {
        await box.delete(key);
      }
      await reminders!.schedule(book);
    } catch (_) {}
  }

  Future<void> Function() removalUndo(Occurrence item) {
    final original = book.find(item);
    final version = _remoteVersion;
    return () async {
      if (version != _remoteVersion) throw StateError("stale");
      await write((next) {
        final position = next.series.indexWhere((s) => s.id == original.id);
        if (position < 0) {
          next.series.add(original);
          return;
        }
        final latest = next.series[position];
        // Mantém alterações posteriores em outras ocorrências da série.
        if (latest.at(item.index) != null) throw StateError('changed');
        if (latest.end != original.end && latest.end != item.index) {
          throw StateError('changed');
        }
        final restored = Series(
          original.base,
          id: original.id,
          frequency: original.frequency,
          every: original.every,
          unit: original.unit,
          end: original.end,
          exceptions: {...original.exceptions, ...latest.exceptions},
          history: {...original.history, ...latest.history},
        );
        if (!original.exceptions.containsKey(item.index)) {
          restored.exceptions.remove(item.index);
        } else {
          restored.exceptions[item.index] = original.exceptions[item.index];
        }
        next.series[position] = restored;
      });
    };
  }
}

bool hasLedgerData(Ledger book) =>
    book.series.isNotEmpty ||
    book.categories.isNotEmpty ||
    book.cards.isNotEmpty ||
    book.accounts.isNotEmpty;

bool _sameRecord(Json a, Json b, String extraKey) {
  final idA = a['id'], idB = b['id'];
  if (idA != null && idB != null) return idA == idB;
  return a['name'] == b['name'] &&
      a['bank'] == b['bank'] &&
      a[extraKey] == b[extraKey];
}

void mergeLedgerInto(Ledger target, Ledger source) {
  final seriesIds = {for (final s in target.series) s.id};
  for (final s in source.series) {
    if (seriesIds.add(s.id)) target.series.add(s);
  }
  for (final e in source.categories.entries) {
    target.categories.putIfAbsent(e.key, () => e.value);
  }
  for (final card in source.cards) {
    if (!target.cards.any((c) => _sameRecord(c, card, 'last'))) {
      target.cards.add(card);
    }
  }
  for (final account in source.accounts) {
    if (!target.accounts.any((a) => _sameRecord(a, account, 'agency'))) {
      target.accounts.add(account);
    }
  }
}

/// Move dados criados sem login (box 'local') para a conta autenticada.
Future<bool> importLocalLedger(Store target, Box<String> localBox) async {
  final raw = localBox.get('ledger');
  if (raw == null) return false;
  final source = Ledger.decode(raw);
  if (!hasLedgerData(source)) {
    await localBox.delete('ledger');
    return false;
  }
  await target.write((next) => mergeLedgerInto(next, source));
  await localBox.delete('ledger');
  return true;
}
