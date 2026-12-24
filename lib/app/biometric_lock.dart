import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';

import '../design/ui.dart';

/// Bloqueio opcional do app com biometria/credencial do aparelho.
abstract final class BiometricLock {
  static const _boxName = 'soma_device_prefs';
  static const _key = 'biometric_lock';
  static final _localAuth = LocalAuthentication();

  static final enabled = ValueNotifier<bool>(false);

  /// Trocado nos testes para simular suporte biométrico sem hardware.
  static Future<bool> Function() checkAvailable = _defaultCheckAvailable;

  /// Trocado nos testes para simular o prompt biométrico.
  static Future<bool> Function() prompt = _defaultPrompt;

  static Future<void> init() async {
    try {
      final box = Hive.isBoxOpen(_boxName)
          ? Hive.box<String>(_boxName)
          : await Hive.openBox<String>(_boxName);
      enabled.value = box.get(_key) == '1';
    } catch (_) {
      enabled.value = false;
    }
  }

  static Future<bool> _defaultCheckAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _defaultPrompt() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: S.biometricReason,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Altera a preferência; ao ativar, exige confirmação biométrica antes.
  /// Retorna `null` se o aparelho não suporta biometria.
  static Future<bool?> setEnabled(bool value) async {
    if (value) {
      if (!await checkAvailable()) return null;
      if (!await prompt()) return false;
    }
    try {
      final box = Hive.isBoxOpen(_boxName)
          ? Hive.box<String>(_boxName)
          : await Hive.openBox<String>(_boxName);
      await box.put(_key, value ? '1' : '0');
    } catch (_) {}
    enabled.value = value;
    return true;
  }
}

/// Cobre o app até a biometria ser confirmada na abertura ou ao voltar do fundo.
class BiometricGate extends StatefulWidget {
  final Widget child;
  const BiometricGate({super.key, required this.child});

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate>
    with WidgetsBindingObserver {
  bool locked = BiometricLock.enabled.value;
  bool prompting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    BiometricLock.enabled.addListener(_onSettingChanged);
    if (locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    BiometricLock.enabled.removeListener(_onSettingChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onSettingChanged() {
    if (!BiometricLock.enabled.value && locked && mounted) {
      setState(() => locked = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!BiometricLock.enabled.value) return;
    if (state == AppLifecycleState.paused && !prompting) {
      setState(() => locked = true);
    } else if (state == AppLifecycleState.resumed && locked && !prompting) {
      unawaited(_unlock());
    }
  }

  Future<void> _unlock() async {
    if (prompting || !mounted) return;
    prompting = true;
    try {
      final ok = await BiometricLock.prompt();
      if (mounted && ok) setState(() => locked = false);
    } finally {
      prompting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!locked) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: Pad.page,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: Gap.m,
              children: [
                AppText(S.title, style: Type.heading),
                AppText(
                  S.biometricReason,
                  muted: true,
                  textAlign: TextAlign.center,
                ),
                primary(S.biometricRetry, _unlock),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
