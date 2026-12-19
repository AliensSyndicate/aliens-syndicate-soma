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
  Future<bool> accept(String expected, String remote) async {
    if (writing || book.encode() != expected) return false;
    writing = true;
    try {
      final incoming = Ledger.decode(remote);
      await box.putAll({'ledger': remote, 'base': remote});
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
    : book = Ledger.decode(box.get('ledger', defaultValue: Ledger().encode())!);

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
    await schedule();
  }

  Future<void> postpone(Occurrence item) async {
    await box.put(
      'later/${item.id}',
      DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
    );
    await schedule();
  }

  Future<void> schedule() async {
    if (reminders == null) return;
    try {
      final postponed = <String, DateTime>{};
      for (final key
          in box.keys
              .whereType<String>()
              .where((k) => k.startsWith('later/'))
              .toList()) {
        final when = DateTime.tryParse(box.get(key) ?? '');
        if (when != null && when.isAfter(DateTime.now())) {
          postponed[key.substring(6)] = when;
        } else {
          await box.delete(key);
        }
      }
      await reminders!.schedule(book, postponed);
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
