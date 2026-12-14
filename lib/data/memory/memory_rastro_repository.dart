import 'dart:typed_data';

import '../models/rastro.dart';
import '../repositories/rastro_repository.dart';
import 'memory_store.dart';

class MemoryRastroRepository implements RastroRepository {
  final MemoryCollection<Rastro> rastros = MemoryCollection<Rastro>();

  /// Stored video payloads keyed by [Rastro.storagePath] so tests can assert
  /// upload and deletion cleanup.
  final Map<String, Uint8List> videos = <String, Uint8List>{};

  @override
  Stream<List<Rastro>> watchRastros(String circleId, DateTime now) =>
      rastros.watch(
        (Iterable<Rastro> all) =>
            all
                .where(
                  (Rastro r) =>
                      r.circleId == circleId && r.expiresAt.isAfter(now),
                )
                .toList()
              ..sort(
                (Rastro a, Rastro b) => b.createdAt.compareTo(a.createdAt),
              ),
      );

  @override
  String newRastroId(String circleId) => rastros.newId('rastro');

  @override
  Future<String> uploadVideo({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'video/mp4',
  }) async {
    videos[storagePath] = bytes;
    return 'memory://$storagePath';
  }

  @override
  Future<String> uploadThumbnail({
    required String storagePath,
    required Uint8List bytes,
  }) async {
    videos[storagePath] = bytes;
    return 'memory://$storagePath';
  }

  @override
  Future<void> addRastro(Rastro rastro) async => rastros.put(rastro.id, rastro);

  @override
  Future<void> deleteRastro(Rastro rastro) async {
    rastros.remove(rastro.id);
    videos.remove(rastro.storagePath);
    if (rastro.thumbnailPath != null) videos.remove(rastro.thumbnailPath);
  }
}
