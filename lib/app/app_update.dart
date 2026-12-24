import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';

import '../design/ui.dart';

const String somaAndroidPackageName = 'com.alienssyndicate.soma';
const _storeChannel = MethodChannel('soma/store');

/// Verificação de atualização na loja e atalho para a página do app.
abstract class AppUpdateService {
  /// Verdadeiro quando a loja informa uma versão mais nova; nunca lança.
  Future<bool> isUpdateAvailable();

  /// Abre a página do Soma na loja; falso se nenhuma loja pôde ser aberta.
  Future<bool> openStorePage();
}

class UnsupportedAppUpdateService implements AppUpdateService {
  const UnsupportedAppUpdateService();

  @override
  Future<bool> isUpdateAvailable() async => false;

  @override
  Future<bool> openStorePage() async => false;
}

class PlayStoreAppUpdateService implements AppUpdateService {
  PlayStoreAppUpdateService({
    Future<AppUpdateInfo> Function()? checkForUpdate,
    Future<bool> Function(String packageName)? openPlayStore,
    this.timeout = const Duration(seconds: 15),
    this.packageName = somaAndroidPackageName,
  }) : _checkForUpdate = checkForUpdate ?? InAppUpdate.checkForUpdate,
       _openPlayStore = openPlayStore ?? _openPlayStoreNatively;

  final Future<AppUpdateInfo> Function() _checkForUpdate;
  final Future<bool> Function(String packageName) _openPlayStore;
  final Duration timeout;
  final String packageName;

  static Future<bool> _openPlayStoreNatively(String packageName) async {
    final opened = await _storeChannel.invokeMethod<bool>('openPlayStore', {
      'packageName': packageName,
    });
    return opened ?? false;
  }

  @override
  Future<bool> isUpdateAvailable() async {
    try {
      final info = await _checkForUpdate().timeout(timeout);
      return info.updateAvailability == UpdateAvailability.updateAvailable;
    } catch (error) {
      debugPrint('Verificação de atualização (Play Store) ignorada: $error');
      return false;
    }
  }

  @override
  Future<bool> openStorePage() async {
    try {
      return await _openPlayStore(packageName);
    } catch (error) {
      debugPrint('Não foi possível abrir a Play Store: $error');
      return false;
    }
  }
}

/// Serviço simulado para validar o botão sem Play Store em builds não-release.
class SimulatedAppUpdateService implements AppUpdateService {
  SimulatedAppUpdateService({
    required this.updateAvailable,
    AppUpdateService? store,
  }) : _store = store ?? PlayStoreAppUpdateService();

  final bool updateAvailable;
  final AppUpdateService _store;

  @override
  Future<bool> isUpdateAvailable() async => updateAvailable;

  @override
  Future<bool> openStorePage() => _store.openStorePage();
}

AppUpdateService resolveAppUpdateService({
  required bool isAndroid,
  String simulation = const String.fromEnvironment('SOMA_UPDATE_SIM'),
  bool isRelease = kReleaseMode,
}) {
  if (!isAndroid) return const UnsupportedAppUpdateService();
  // Temporário para validar o botão em produção; remover após o teste.
  if (simulation.isEmpty) {
    return SimulatedAppUpdateService(updateAvailable: true);
  }
  return switch (simulation) {
    'available' => SimulatedAppUpdateService(updateAvailable: true),
    'uptodate' => SimulatedAppUpdateService(updateAvailable: false),
    'offline' => PlayStoreAppUpdateService(
      checkForUpdate: () async =>
          throw const SocketException('Sem conexão (simulado)'),
    ),
    'failure' => PlayStoreAppUpdateService(
      checkForUpdate: () async => throw PlatformException(
        code: 'TASK_FAILURE',
        message: 'Falha na Play Store (simulado)',
      ),
    ),
    _ => PlayStoreAppUpdateService(),
  };
}

/// Estado do aviso de atualização na tela inicial.
class AppUpdateTracker extends ChangeNotifier {
  AppUpdateTracker(this._service);

  final AppUpdateService _service;
  bool _available = false;
  bool _checking = false;
  bool _recheckQueued = false;
  bool _disposed = false;

  bool get isAvailable => _available;

  Future<void> refresh() async {
    if (_disposed) return;
    if (_checking) {
      _recheckQueued = true;
      return;
    }
    _checking = true;
    try {
      do {
        _recheckQueued = false;
        bool available;
        try {
          available = await _service.isUpdateAvailable();
        } catch (_) {
          available = false;
        }
        if (_disposed) return;
        if (available != _available) {
          _available = available;
          notifyListeners();
        }
      } while (_recheckQueued && !_disposed);
    } finally {
      _checking = false;
    }
  }

  Future<void> openStore() async {
    try {
      await _service.openStorePage();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Barra pulsante flutuante no topo quando há nova versão na loja.
class UpdateAvailableButton extends StatefulWidget {
  const UpdateAvailableButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  static const Duration pulseDuration = Duration(milliseconds: 1100);

  static String twoLines(String label) =>
      label.replaceFirstMapped(RegExp(r'\.\s+'), (m) => '.\n');

  @override
  State<UpdateAvailableButton> createState() => _UpdateAvailableButtonState();
}

class _UpdateAvailableButtonState extends State<UpdateAvailableButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: UpdateAvailableButton.pulseDuration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _pulse,
    curve: Curves.easeInOut,
  );
  bool _pulsing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && _pulsing) {
      _pulse
        ..stop()
        ..value = 0;
      _pulsing = false;
    } else if (!reduce && !_pulsing) {
      _pulse.repeat(reverse: true);
      _pulsing = true;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) {
          final t = _curve.value;
          final color = Color.lerp(InkTone.green, InkTone.lime, 0.35 * t)!;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: Corners.card,
            ),
            child: child,
          );
        },
        child: SizedBox(
          width: double.infinity,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: Corners.card,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    UpdateAvailableButton.twoLines(widget.label),
                    textAlign: TextAlign.center,
                    style: Type.body.copyWith(
                      color: InkTone.canvas,
                      fontSize: 13,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
