import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Starts Firebase.
///
/// Configuration comes from the native files produced by `flutterfire
/// configure` (google-services.json / GoogleService-Info.plist) or, when those
/// are absent, from `--dart-define` values. Returns false when no
/// configuration is available so the app can show a clear error instead of
/// crashing.
abstract final class FirebaseBootstrap {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const String _iosClientId = String.fromEnvironment(
    'FIREBASE_IOS_CLIENT_ID',
  );
  static const String _iosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
  );

  static FirebaseOptions? get _definedOptions {
    if (_apiKey.isEmpty || _appId.isEmpty || _projectId.isEmpty) return null;
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _senderId,
      projectId: _projectId,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      iosClientId: _iosClientId.isEmpty ? null : _iosClientId,
      iosBundleId: _iosBundleId.isEmpty ? null : _iosBundleId,
    );
  }

  static Future<bool> initialize() async {
    try {
      if (Firebase.apps.isNotEmpty) return true;
      await Firebase.initializeApp(options: _definedOptions)
          .timeout(const Duration(seconds: 10));
      return true;
    } on Object catch (error) {
      debugPrint('Firebase unavailable: $error');
      return false;
    }
  }
}
