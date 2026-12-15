import 'dart:async';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/rastro.dart';
import 'rastro_media_cache_service.dart';
import 'rastro_performance_monitor.dart';
import 'rastro_preload_coordinator.dart';
import 'rastro_preload_policy.dart';

enum RastroSlotStatus {
  preparing,

  /// Inicializado e pausado no primeiro frame para início imediato.
  ready,

  failed,
}

class RastroPlayerSlot {
  RastroPlayerSlot(this.rastro);

  final Rastro rastro;
  VideoPlayerController? controller;
  RastroSlotStatus status = RastroSlotStatus.preparing;

  /// Verdadeiro após o primeiro frame ser exibido (posição > 0), liberando a
  /// troca da thumbnail pelo vídeo sem salto visual.
  bool started = false;
  bool disposed = false;
  DateTime? selectedAt;
  bool startRecorded = false;
  bool wasBuffering = false;

  bool get isReady => status == RastroSlotStatus.ready && controller != null;
}

typedef RastroControllerFactory = VideoPlayerController Function(File file);

VideoPlayerController _defaultControllerFactory(File file) =>
    VideoPlayerController.file(
      file,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );

/// Gerencia todos os [VideoPlayerController] do visualizador de Rastros.
///
/// - Apenas o slot selecionado reproduz; os próximos [RastroPreloadPolicy.playersAhead]
///   ficam pré-inicializados no primeiro frame (reduzido sob pressão de memória/rede).
/// - Slots fora da janela são liberados e tudo pausa em segundo plano.
class RastroPlayerPool extends ChangeNotifier with WidgetsBindingObserver {
  RastroPlayerPool({
    required RastroMediaCacheService cache,
    RastroPerformanceMonitor? monitor,
    RastroControllerFactory? controllerFactory,
  }) : _cache = cache,
       _monitor = monitor ?? cache.monitor,
       _factory = controllerFactory ?? _defaultControllerFactory;

  final RastroMediaCacheService _cache;
  final RastroPerformanceMonitor _monitor;
  final RastroControllerFactory _factory;

  final Map<String, RastroPlayerSlot> _slots = <String, RastroPlayerSlot>{};
  String? _currentId;
  bool _paused = false;
  bool _foreground = true;
  bool _memoryPressure = false;
  bool _observing = false;
  bool _disposed = false;
  List<Rastro> _playlist = const <Rastro>[];
  int _index = 0;

  int get activePlayers => _slots.length;
  RastroPlayerSlot? slotFor(String rastroId) => _slots[rastroId];

  void update(List<Rastro> playlist, int index) {
    if (_disposed || playlist.isEmpty) return;
    _observe();
    _playlist = playlist;
    _index = index.clamp(0, playlist.length - 1);
    final Rastro current = playlist[_index];
    final bool switched = _currentId != current.id;
    _currentId = current.id;

    // Inclui o item anterior para que voltar seja tão instantâneo quanto avançar.
    final int ahead = _aheadCount();
    final int behind = _behindCount();
    final Set<String> wanted = <String>{current.id};
    for (int k = 1; k <= ahead && _index + k < playlist.length; k++) {
      wanted.add(playlist[_index + k].id);
    }
    for (int k = 1; k <= behind && _index - k >= 0; k++) {
      wanted.add(playlist[_index - k].id);
    }
    for (final String id in _slots.keys.toList()) {
      if (!wanted.contains(id)) _release(id);
    }
    final List<int> order = <int>[
      0,
      for (int k = 1; k <= ahead; k++) k,
      for (int k = 1; k <= behind; k++) -k,
    ];
    for (final int k in order) {
      final int i = _index + k;
      if (i < 0 || i >= playlist.length) continue;
      final Rastro r = playlist[i];
      if (_slots.containsKey(r.id)) continue;
      final RastroPlayerSlot slot = RastroPlayerSlot(r);
      _slots[r.id] = slot;
      _monitor.playerCreated();
      // Usa os mesmos níveis de prioridade do plano de download para não competir com o Rastro em tela.
      final int priority = k == 0
          ? RastroPreloadPlan.tierSelected
          : k > 0
          ? RastroPreloadPlan.tierNext + k
          : RastroPreloadPlan.tierSecondary - k;
      unawaited(_prepare(slot, priority: priority));
    }
    final RastroPlayerSlot? slot = _slots[current.id];
    if (slot != null && switched) {
      slot.selectedAt = DateTime.now();
      slot.startRecorded = false;
    }
    _applyPlayback();
    _notify();
  }

  void setPaused(bool paused) {
    if (_paused == paused) return;
    _paused = paused;
    _applyPlayback();
  }

  Future<void> retry(Rastro rastro) async {
    final RastroPlayerSlot? slot = _slots[rastro.id];
    if (slot == null) return;
    await _disposeController(slot);
    slot.status = RastroSlotStatus.preparing;
    slot.started = false;
    _notify();
    await _cache.retry(rastro);
    await _prepare(slot, priority: 0);
  }

  void release() {
    for (final String id in _slots.keys.toList()) {
      _release(id);
    }
    _currentId = null;
    _paused = false;
    _memoryPressure = false;
    _playlist = const <Rastro>[];
    _unobserve();
    _monitor.logSummary('viewer closed');
    // Adiado porque release costuma ocorrer durante o dispose da rota.
    scheduleMicrotask(_notify);
  }

  int _aheadCount() {
    RastroPreloadPolicy policy = _cache.network.policy;
    if (_memoryPressure) policy = policy.withMemoryPressure();
    return policy.playersAhead;
  }

  int _behindCount() =>
      _memoryPressure || _cache.network.quality == RastroNetworkQuality.poor
      ? 0
      : 1;

  Future<void> _prepare(RastroPlayerSlot slot, {required int priority}) async {
    final Stopwatch watch = Stopwatch()..start();
    try {
      final File? file =
          _cache.peekVideo(slot.rastro) ??
          await _cache.fetch(slot.rastro, priority: priority);
      if (slot.disposed) return;
      if (file == null) {
        slot.status = RastroSlotStatus.failed;
        _notify();
        return;
      }
      final VideoPlayerController controller = _factory(file);
      slot.controller = controller;
      await controller.initialize();
      if (slot.disposed) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(0);
      await controller.setPlaybackSpeed(1.0);
      await controller.setLooping(true);
      await controller.seekTo(Duration.zero);
      if (slot.disposed) return;
      controller.addListener(() => _onControllerValue(slot));
      slot.status = RastroSlotStatus.ready;
      _monitor.recordFirstFrame(watch.elapsed);
      _applyPlayback();
      _notify();
    } on Object {
      if (slot.disposed) return;
      await _disposeController(slot);
      // Arquivo rejeitado pelo decoder está corrompido: remove do cache para forçar novo download.
      await _cache.evict(slot.rastro.id);
      slot.status = RastroSlotStatus.failed;
      _notify();
    }
  }

  void _onControllerValue(RastroPlayerSlot slot) {
    final VideoPlayerController? c = slot.controller;
    if (c == null || slot.disposed) return;
    final VideoPlayerValue v = c.value;
    bool changed = false;
    if (!slot.started && v.isPlaying && v.position > Duration.zero) {
      slot.started = true;
      changed = true;
      final DateTime? at = slot.selectedAt;
      if (at != null && !slot.startRecorded) {
        slot.startRecorded = true;
        final Duration d = DateTime.now().difference(at);
        _monitor.recordPlayStart(d);
        _monitor.recordTransition(d);
      }
    }
    final bool buffering = v.isPlaying && v.isBuffering;
    if (buffering && !slot.wasBuffering) _monitor.playbackInterruptions++;
    slot.wasBuffering = buffering;
    if (changed) _notify();
  }

  void _applyPlayback() {
    for (final RastroPlayerSlot slot in _slots.values) {
      final VideoPlayerController? c = slot.controller;
      if (c == null || !slot.isReady) continue;
      final bool shouldPlay =
          slot.rastro.id == _currentId && !_paused && _foreground;
      if (shouldPlay) {
        if (!c.value.isPlaying) unawaited(c.play());
      } else if (c.value.isPlaying) {
        unawaited(c.pause());
      }
    }
  }

  void _release(String id) {
    final RastroPlayerSlot? slot = _slots.remove(id);
    if (slot == null) return;
    slot.disposed = true;
    _monitor.playerReleased();
    unawaited(_disposeController(slot));
  }

  Future<void> _disposeController(RastroPlayerSlot slot) async {
    final VideoPlayerController? c = slot.controller;
    slot.controller = null;
    if (c != null) {
      try {
        await c.dispose();
      } on Object {
        // Já liberado pela plataforma.
      }
    }
  }

  void _observe() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void _unobserve() {
    if (!_observing) return;
    _observing = false;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _applyPlayback();
  }

  @override
  void didHaveMemoryPressure() {
    if (_memoryPressure || _slots.isEmpty) return;
    _memoryPressure = true;
    update(_playlist, _index);
  }

  void _notify() {
    if (_disposed) return;
    // update pode ser chamado em initState/build; evita notificar listeners durante o build.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      scheduleMicrotask(() {
        if (!_disposed) notifyListeners();
      });
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final String id in _slots.keys.toList()) {
      _release(id);
    }
    _unobserve();
    super.dispose();
  }
}
