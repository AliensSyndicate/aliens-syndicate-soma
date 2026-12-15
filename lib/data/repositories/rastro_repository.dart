import 'dart:typed_data';

import '../models/rastro.dart';

abstract interface class RastroRepository {
  Stream<List<Rastro>> watchRastros(String circleId, DateTime now);

  String newRastroId(String circleId);

  Future<String> uploadVideo({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'video/mp4',
  });

  Future<String> uploadThumbnail({
    required String storagePath,
    required Uint8List bytes,
  });

  Future<void> addRastro(Rastro rastro);

  /// Remove permanentemente os metadados e os arquivos do Rastro no storage.
  Future<void> deleteRastro(Rastro rastro);
}
