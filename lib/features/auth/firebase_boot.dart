import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

const _testEmail = String.fromEnvironment('TEST_EMAIL');
const _testPassword = String.fromEnvironment('TEST_PASSWORD');

bool get hasTestCredentials =>
    _testEmail.isNotEmpty && _testPassword.isNotEmpty;

Future<void> initFirebase() => Firebase.initializeApp();

Future<void> activateAppCheck() => FirebaseAppCheck.instance.activate(
  providerAndroid: kDebugMode
      ? const AndroidDebugProvider()
      : const AndroidPlayIntegrityProvider(),
  providerApple: kDebugMode
      ? const AppleDebugProvider()
      : const AppleAppAttestWithDeviceCheckFallbackProvider(),
);

// Usuário de teste, sem tela de login: as credenciais vêm de --dart-define
// na hora de rodar o app e nunca ficam gravadas no código.
Future<void> signInTestUser() async {
  if (FirebaseAuth.instance.currentUser == null && hasTestCredentials) {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _testEmail,
      password: _testPassword,
    );
  }
}

Future<void> bootFirebase() async {
  await initFirebase();
  await activateAppCheck();
  await signInTestUser();
}
