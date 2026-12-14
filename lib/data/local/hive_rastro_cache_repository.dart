import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/rastro.dart';
import '../repositories/rastro_cache_repository.dart';
import 'hive_schema.dart';

/// Hive-backed local cache for Rastro metadata, seen IDs, and cached video
/// file descriptors.
class HiveRastroCacheRepository implements RastroCacheRepository {
  HiveRastroCacheRepository() : _box = Hive.box<dynamic>(HiveSchema.cacheBox);

  final Box<dynamic> _box;

  static const String _seenKey = 'rastro:seen';
  static const String _fileIndexKey = 'rastro:file_index';
  static const int _maxSeenIds = 500;

  String _itemsKey(String circleId) => 'rastro:items:$circleId';
  String _fileKey(String rastroId) => 'rastro:file:$rastroId';

  @override
  List<Rastro> cachedRastros(String circleId) {
    final String? raw = _box.get(_itemsKey(circleId)) as String?;
    if (raw == null) return const <Rastro>[];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Rastro.fromMap)
          .toList();
    } on Object {
      return const <Rastro>[];
    }
  }

  @override
  Future<void> saveRastros(String circleId, List<Rastro> rastros) => _box.put(
    _itemsKey(circleId),
    jsonEncode(rastros.map((Rastro r) => r.toMap()).toList()),
  );

  @override
  Set<String> seenIds() {
    final String? raw = _box.get(_seenKey) as String?;
    if (raw == null) return <String>{};
    try {
      return (jsonDecode(raw) as List<dynamic>).whereType<String>().toSet();
    } on Object {
      return <String>{};
    }
  }

  @override
  Future<void> markSeen(String rastroId) async {
    final List<String> list = seenIds().toList();
    if (list.contains(rastroId)) return;
    list.add(rastroId);
    if (list.length > _maxSeenIds) {
      list.removeRange(0, list.length - _maxSeenIds);
    }
    await _box.put(_seenKey, jsonEncode(list));
  }

  List<String> _readFileIndex() {
    final String? raw = _box.get(_fileIndexKey) as String?;
    if (raw == null) return <String>[];
    try {
      return (jsonDecode(raw) as List<dynamic>).whereType<String>().toList();
    } on Object {
      return <String>[];
    }
  }

  @override
  CachedRastroFile? cachedFile(String rastroId) {
    final String? raw = _box.get(_fileKey(rastroId)) as String?;
    if (raw == null) return null;
    try {
      return CachedRastroFile.fromMap(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object {
      return null;
    }
  }

  @override
  List<CachedRastroFile> allCachedFiles() {
    final List<CachedRastroFile> out = <CachedRastroFile>[];
    for (final String id in _readFileIndex()) {
      final CachedRastroFile? entry = cachedFile(id);
      if (entry != null) out.add(entry);
    }
    return out;
  }

  @override
  Future<void> saveCachedFile(CachedRastroFile entry) async {
    await _box.put(_fileKey(entry.rastroId), jsonEncode(entry.toMap()));
    final List<String> index = _readFileIndex();
    if (!index.contains(entry.rastroId)) {
      index.add(entry.rastroId);
      await _box.put(_fileIndexKey, jsonEncode(index));
    }
  }

  @override
  Future<void> removeCachedFile(String rastroId) async {
    await _box.delete(_fileKey(rastroId));
    final List<String> index = _readFileIndex()..remove(rastroId);
    await _box.put(_fileIndexKey, jsonEncode(index));
  }

  @override
  Future<void> clear() async {
    final List<String> index = _readFileIndex();
    for (final String id in index) {
      await _box.delete(_fileKey(id));
    }
    await _box.delete(_fileIndexKey);
    await _box.delete(_seenKey);
    final List<dynamic> itemKeys = _box.keys
        .where((dynamic k) => k is String && k.startsWith('rastro:items:'))
        .toList();
    await _box.deleteAll(itemKeys);
  }
}

/// In-memory Rastro cache for tests.
class MemoryRastroCacheRepository implements RastroCacheRepository {
  final Map<String, List<Rastro>> _items = <String, List<Rastro>>{};
  final Set<String> _seen = <String>{};
  final Map<String, CachedRastroFile> _files = <String, CachedRastroFile>{};

  @override
  List<Rastro> cachedRastros(String circleId) =>
      List<Rastro>.of(_items[circleId] ?? const <Rastro>[]);

  @override
  Future<void> saveRastros(String circleId, List<Rastro> rastros) async {
    _items[circleId] = List<Rastro>.of(rastros);
  }

  @override
  Set<String> seenIds() => Set<String>.of(_seen);

  @override
  Future<void> markSeen(String rastroId) async {
    _seen.add(rastroId);
  }

  @override
  CachedRastroFile? cachedFile(String rastroId) => _files[rastroId];

  @override
  List<CachedRastroFile> allCachedFiles() => _files.values.toList();

  @override
  Future<void> saveCachedFile(CachedRastroFile entry) async {
    _files[entry.rastroId] = entry;
  }

  @override
  Future<void> removeCachedFile(String rastroId) async {
    _files.remove(rastroId);
  }

  @override
  Future<void> clear() async {
    _items.clear();
    _seen.clear();
    _files.clear();
  }
}
