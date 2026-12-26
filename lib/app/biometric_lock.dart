import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';

import '../design/ui.dart';

/// Bloqueio opcional do app com biometria/credencial do aparelho.
abstract final class BiometricLock {
  static const _boxName = 'soma_device_prefs';
  static const _key = 'biometric_lock';
  static final _localAuth = LocalAuthentication();

  static final enabled = ValueNotifier<bool>(false);

  /// Pede desbloqueio na abertura: a preferência só é lida depois que o
  /// [BiometricGate] já está na tela.
  static final startLocked = ValueNotifier<bool>(false);

  static bool _prompting = false;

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
    startLocked.value = enabled.value;
  }

  static Future<bool> _authenticate() async {
    _prompting = true;
    try {
      return await prompt();
    } finally {
      _prompting = false;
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

  /// Altera a preferência; ativar ou desativar exige confirmação biométrica.
  /// Retorna `null` se o aparelho não suporta biometria.
  static Future<bool?> setEnabled(bool value) async {
    if (value && !await checkAvailable()) return null;
    if (!await _authenticate()) return false;
    try {
      final box = Hive.isBoxOpen(_boxName)
          ? Hive.box<String>(_boxName)
          : await Hive.openBox<String>(_boxName);
      await box.put(_key, value ? '1' : '0');
    } catch (_) {}
    enabled.value = value;
    if (!value) startLocked.value = false;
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
  bool locked = BiometricLock.startLocked.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    BiometricLock.enabled.addListener(_onSettingChanged);
    BiometricLock.startLocked.addListener(_onStartLock);
    if (locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    BiometricLock.enabled.removeListener(_onSettingChanged);
    BiometricLock.startLocked.removeListener(_onStartLock);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onSettingChanged() {
    if (!BiometricLock.enabled.value && locked && mounted) {
      setState(() => locked = false);
    }
  }

  void _onStartLock() {
    if (!BiometricLock.startLocked.value || !mounted) return;
    setState(() => locked = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  // Sem isto o voltar do Android navegaria nas telas escondidas.
  @override
  Future<bool> didPopRoute() async {
    if (!locked) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!BiometricLock.enabled.value || BiometricLock._prompting) return;
    if (state == AppLifecycleState.paused) {
      setState(() => locked = true);
    } else if (state == AppLifecycleState.resumed && locked) {
      unawaited(_unlock());
    }
  }

  Future<void> _unlock() async {
    if (BiometricLock._prompting || !mounted) return;
    final ok = await BiometricLock._authenticate();
    if (!ok || !mounted) return;
    BiometricLock.startLocked.value = false;
    setState(() => locked = false);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      // O app continua montado para voltar à mesma tela após o desbloqueio.
      Offstage(
        offstage: locked,
        child: ExcludeFocus(excluding: locked, child: widget.child),
      ),
      if (locked) _lockScreen(),
    ],
  );

  Widget _lockScreen() => MaterialApp(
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
