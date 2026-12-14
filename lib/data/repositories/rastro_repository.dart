import 'dart:typed_data';

import '../models/rastro.dart';

/// Persistence contract for ephemeral 24-hour Rastro videos.
abstract interface class RastroRepository {
  /// Streams active (non-expired) Rastros for [circleId].
  Stream<List<Rastro>> watchRastros(String circleId, DateTime now);

  String newRastroId(String circleId);

  /// Uploads a compressed silent MP4 video to cloud storage and returns its
  /// streaming download URL.
  Future<String> uploadVideo({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'video/mp4',
  });

  /// Uploads the first-frame JPEG of a Rastro and returns its download URL.
  Future<String> uploadThumbnail({
    required String storagePath,
    required Uint8List bytes,
  });

  Future<void> addRastro(Rastro rastro);

  /// Permanently removes the Rastro metadata and its video file from cloud
  /// storage.
  Future<void> deleteRastro(Rastro rastro);
}
