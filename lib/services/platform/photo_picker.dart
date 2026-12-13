import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

abstract interface class PhotoPicker {
  Future<Uint8List?> pick(PhotoSource source);
}

class DevicePhotoPicker implements PhotoPicker {
  final ImagePicker _picker = ImagePicker();

  /// Profile photos are downscaled before upload.
  static const double maxDimension = 512;
  static const int quality = 80;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: maxDimension,
        maxHeight: maxDimension,
        imageQuality: quality,
      );
      return file == null ? null : await file.readAsBytes();
    } on Object catch (e) {
      debugPrint('Photo picker failed: $e');
      return null;
    }
  }
}
