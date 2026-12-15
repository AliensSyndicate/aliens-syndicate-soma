import 'package:flutter/foundation.dart';

import '../../data/models/rastro.dart';
import 'rastro_media_cache_service.dart';
import 'rastro_preload_policy.dart';

@immutable
class RastroPreloadPlan {
  const RastroPreloadPlan({required this.targets, required this.protectedIds});

  /// Arquivos locais com prioridade de download (menor primeiro).
  final List<RastroFetchTarget> targets;

  final Set<String> protectedIds;

  /// Níveis de prioridade com folga de 100 para ordenação interna.
  static const int tierSelected = 0;
  static const int tierNext = 100;
  static const int tierVisible = 200;
  static const int tierWindow = 300;
  static const int tierSecondary = 400;

  /// Ordem: 1. selecionado, 2. próximos 3, 3. visíveis no Feed, 4. restante da janela,
  /// 5. anteriores (apenas em rede boa). Em rede degradada pula níveis 3 e 5.
  static RastroPreloadPlan build({
    required List<Rastro> playlist,
    required int index,
    required RastroPreloadPolicy policy,
    Set<String> visibleIds = const <String>{},
    bool includeSecondary = true,
  }) {
    if (playlist.isEmpty) {
      return const RastroPreloadPlan(
        targets: <RastroFetchTarget>[],
        protectedIds: <String>{},
      );
    }
    final int current = index.clamp(0, playlist.length - 1);
    final Map<String, RastroFetchTarget> byId = <String, RastroFetchTarget>{};
    void add(Rastro r, int priority) =>
        byId.putIfAbsent(r.id, () => RastroFetchTarget(r, priority));

    add(playlist[current], tierSelected);

    final int lastAhead = (current + policy.windowAhead).clamp(
      0,
      playlist.length - 1,
    );
    for (int i = current + 1; i <= lastAhead; i++) {
      final int offset = i - current;
      if (offset <= RastroPreloadPolicy.protectedAhead) {
        add(playlist[i], tierNext + offset);
      }
    }
    if (includeSecondary) {
      int k = 0;
      for (final Rastro r in playlist) {
        if (visibleIds.contains(r.id)) add(r, tierVisible + k++);
      }
    }
    for (int i = current + 1; i <= lastAhead; i++) {
      add(playlist[i], tierWindow + (i - current));
    }
    if (includeSecondary) {
      for (int k = 1; k <= RastroPreloadPolicy.keepBehind; k++) {
        final int i = current - k;
        if (i < 0) break;
        add(playlist[i], tierSecondary + k);
      }
    }

    final Set<String> protectedIds = <String>{playlist[current].id};
    for (int k = 1; k <= RastroPreloadPolicy.protectedAhead; k++) {
      if (current + k < playlist.length) {
        protectedIds.add(playlist[current + k].id);
      }
    }
    for (int k = 1; k <= RastroPreloadPolicy.keepBehind; k++) {
      if (current - k >= 0) protectedIds.add(playlist[current - k].id);
    }
    return RastroPreloadPlan(
      targets: byId.values.toList(),
      protectedIds: protectedIds,
    );
  }
}

/// Mantém janela deslizante de Rastros pré-carregados conforme o Feed ([updateFeed]),
/// o visualizador ([focus]/[release]) e mudanças de qualidade da rede.
class RastroPreloadCoordinator extends ChangeNotifier {
  RastroPreloadCoordinator({required RastroMediaCacheService cache})
    : _cache = cache {
    _cache.network.addListener(_replan);
  }

  final RastroMediaCacheService _cache;

  List<Rastro> _feed = const <Rastro>[];
  int _feedIndex = 0;
  Set<String> _visible = const <String>{};

  List<Rastro>? _viewer;
  int _viewerIndex = 0;
  bool _disposed = false;

  RastroPreloadPlan? _lastPlan;
  RastroPreloadPlan? get lastPlan => _lastPlan;

  void updateFeed(
    List<Rastro> playlist, {
    int focusIndex = 0,
    Set<String> visibleIds = const <String>{},
  }) {
    _feed = List<Rastro>.unmodifiable(playlist);
    _feedIndex = focusIndex;
    _visible = visibleIds;
    _replan();
  }

  void focus({required List<Rastro> playlist, required int index}) {
    _viewer = List<Rastro>.unmodifiable(playlist);
    _viewerIndex = index;
    _replan();
  }

  void release() {
    if (_viewer == null) return;
    _viewer = null;
    _replan();
  }

  void _replan() {
    if (_disposed) return;
    final RastroPreloadPolicy policy = _cache.network.policy;
    _cache.queue.maxConcurrent = policy.maxConcurrentDownloads;
    final List<Rastro> list = _viewer ?? _feed;
    final int index = _viewer != null ? _viewerIndex : _feedIndex;
    final RastroPreloadPlan plan = RastroPreloadPlan.build(
      playlist: list,
      index: index,
      policy: policy,
      visibleIds: _viewer != null ? const <String>{} : _visible,
      includeSecondary: _cache.network.quality == RastroNetworkQuality.good,
    );
    _lastPlan = plan;
    _cache.applyPlan(plan.targets, protectedIds: plan.protectedIds);
  }

  @override
  void dispose() {
    _disposed = true;
    _cache.network.removeListener(_replan);
    super.dispose();
  }
}
