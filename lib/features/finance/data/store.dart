import 'dart:async';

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

  bool scheduleError = false;
  Store(this.box, {this.reminders})
    : book = Ledger.decode(
        box.get('ledger', defaultValue: Ledger().encode())!,
      ) {
    reminders?.onSettle = settle;
  }

  Future<void> settle(String id) async {
    if ((book.occurrence(id)?.remaining ?? 0) <= 0) return;
    await write((next) => next.settle(id, DateTime.now()));
  }

  Future<void> write(void Function(Ledger) operation) async {
    if (writing) throw StateError('busy');
    writing = true;
    try {
      final next = Ledger.decode(book.encode());
      operation(next);
      await box.put('ledger', next.encode());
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
      scheduleError = false;
    } catch (_) {
      scheduleError = true;
    }
    notifyListeners();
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
