import 'dart:async';

class MemoryCollection<T> {
  final Map<String, T> _items = <String, T>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _sequence = 0;

  String newId(String prefix) => '$prefix${++_sequence}';

  /// Emite a cada mudança (para repositórios que combinam coleções).
  Stream<void> get changes => _changes.stream;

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

  Stream<R> watch<R>(R Function(Iterable<T> values) project) async* {
    yield project(_items.values);
    yield* _changes.stream.map((_) => project(_items.values));
  }
}
