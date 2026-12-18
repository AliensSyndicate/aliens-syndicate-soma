import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/clock.dart';
import '../../data/repositories/cache_repository.dart';
import '../../domain/schedule/sharing_schedule.dart';
import '../groups/group_controller.dart';

/// Agenda recorrente de compartilhamento (Plus). Roda no aparelho: a cada
/// minuto (e quando os grupos mudam) liga ou desliga o compartilhamento do
/// grupo conforme a janela. Só age quando o estado desejado MUDA, então uma
/// escolha manual no meio da janela vale até a próxima virada. Sem Plus ativo
/// ou durante um compartilhamento temporário, a agenda não mexe em nada.
///
/// Limite: sem o app em execução (nem o serviço de localização no Android),
/// a virada só é aplicada na próxima vez que o app rodar.
class ScheduleController extends ChangeNotifier {
  ScheduleController({
    required GroupController groups,
    required CacheRepository cache,
    Clock clock = const SystemClock(),
    Duration tick = const Duration(minutes: 1),
  }) : _groups = groups,
       _cache = cache,
       _clock = clock,
       _tick = tick {
    _groups.addListener(_onGroupsChanged);
    _onGroupsChanged();
  }

  final GroupController _groups;
  final CacheRepository _cache;
  final Clock _clock;
  final Duration _tick;
  Timer? _timer;
  String? _uid;
  Map<String, SharingSchedule> _schedules = <String, SharingSchedule>{};
  final Map<String, bool> _applied = <String, bool>{};
  bool _evaluating = false;

  SharingSchedule? of(String groupId) => _schedules[groupId];

  void _onGroupsChanged() {
    final String? uid = _groups.uid;
    if (uid != _uid) {
      _uid = uid;
      _applied.clear();
      _schedules = <String, SharingSchedule>{
        if (uid != null)
          for (final Map<String, dynamic> m in _cache.schedules(uid))
            if (SharingSchedule.fromMap(m) case final SharingSchedule s) s.groupId: s,
      };
      notifyListeners();
    }
    _rearm();
    unawaited(evaluate());
  }

  /// O relógio só corre enquanto houver alguma agenda ligada.
  void _rearm() {
    final bool needed = _schedules.values.any((SharingSchedule s) => s.enabled);
    if (!needed) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(_tick, (_) => unawaited(evaluate()));
    }
  }

  Future<void> save(SharingSchedule schedule) async {
    final String? uid = _uid;
    if (uid == null || !_groups.isPlusActive(schedule.groupId)) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    _schedules = <String, SharingSchedule>{..._schedules, schedule.groupId: schedule};
    _applied.remove(schedule.groupId);
    await _persist(uid);
    _rearm();
    notifyListeners();
    await evaluate();
  }

  Future<void> remove(String groupId) async {
    final String? uid = _uid;
    if (uid == null) return;
    _schedules = <String, SharingSchedule>{..._schedules}..remove(groupId);
    _applied.remove(groupId);
    await _persist(uid);
    _rearm();
    notifyListeners();
  }

  Future<void> _persist(String uid) => _cache.saveSchedules(uid, <Map<String, dynamic>>[
    for (final SharingSchedule s in _schedules.values) s.toMap(),
  ]);

  /// Aplica as agendas em [now] (padrão: agora).
  Future<void> evaluate({DateTime? now}) async {
    if (_evaluating || _uid == null) return;
    _evaluating = true;
    try {
      final DateTime t = now ?? _clock.now();
      for (final SharingSchedule s in _schedules.values) {
        if (!s.enabled || _groups.groupById(s.groupId) == null) continue;
        if (!_groups.isPlusActive(s.groupId)) {
          _applied.remove(s.groupId);
          continue;
        }
        if (_groups.hasTemporarySharing) continue;
        final bool open = s.isOpenAt(t);
        if (_applied[s.groupId] == open) continue;
        _applied[s.groupId] = open;
        if (_groups.sharingIn(s.groupId) != open) {
          try {
            await _groups.setLocationSharing(s.groupId, enabled: open);
          } on Object catch (e) {
            debugPrint('Schedule failed: $e');
            _applied.remove(s.groupId);
          }
        }
      }
    } finally {
      _evaluating = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _groups.removeListener(_onGroupsChanged);
    super.dispose();
  }
}
