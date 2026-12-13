import 'dart:async';

/// A tiny reactive key/value collection used by the in-memory repositories
/// (unit tests and the `--self-test` run; never used for real users).
class MemoryCollection<T> {
  final Map<String, T> _items = <String, T>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _sequence = 0;

  String newId(String prefix) => '$prefix${++_sequence}';

  Iterable<T> get values => _items.values;

  T? operator [](String id) => _items[id];

  void put(String id, T value) {
    _items[id] = value;
    _changes.add(null);
  }

  void remove(String id) {
    _items.remove(id);
    _changes.add(null);
  }

  void removeWhere(bool Function(String id, T value) test) {
    _items.removeWhere(test);
    _changes.add(null);
  }

  /// Emits the current projection immediately, then after every change.
  Stream<R> watch<R>(R Function(Iterable<T> values) project) async* {
    yield project(_items.values);
    yield* _changes.stream.map((_) => project(_items.values));
  }
}
