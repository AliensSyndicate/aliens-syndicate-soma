import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/clock.dart';
import '../../data/repositories/follow_repository.dart';
import '../../domain/follow/trip_follow.dart';
import '../groups/group_controller.dart';

/// "Acompanhar" (Plus): pedir para acompanhar a viagem de alguém, aceitar ou
/// recusar um pedido e encerrar a qualquer momento. Só vale no grupo ativo.
///
/// O aceite é por tempo limitado e é o servidor que o aplica: sem aceite
/// válido, as regras não liberam a posição exata, não importa o app.
class FollowController extends ChangeNotifier {
  FollowController({
    required GroupController groups,
    required FollowRepository repository,
    Clock clock = const SystemClock(),
  }) : _groups = groups,
       _repo = repository,
       _clock = clock {
    _groups.addListener(_sync);
    _sync();
  }

  final GroupController _groups;
  final FollowRepository _repo;
  final Clock _clock;

  StreamSubscription<List<TripFollow>>? _asFollowerSub;
  StreamSubscription<List<TripFollow>>? _asTargetSub;
  String? _watching;
  List<TripFollow> _asFollower = const <TripFollow>[];
  List<TripFollow> _asTarget = const <TripFollow>[];

  /// Pedidos que fiz (pendentes ou aceitos).
  List<TripFollow> get mine => _asFollower;

  /// Pessoas pedindo para me acompanhar, aguardando minha resposta.
  List<TripFollow> get incoming => <TripFollow>[
    for (final TripFollow f in _asTarget)
      if (f.isPending) f,
  ];

  /// Quem está autorizado a me acompanhar agora.
  List<TripFollow> get granted => <TripFollow>[
    for (final TripFollow f in _asTarget)
      if (f.isGranted(_clock.now())) f,
  ];

  /// Meu pedido para acompanhar [targetUid], se houver.
  TripFollow? mineFor(String targetUid) => _asFollower
      .where((TripFollow f) => f.targetUid == targetUid)
      .firstOrNull;

  bool get _plus {
    final String? id = _groups.activeGroup?.id;
    return id != null && _groups.isPlusActive(id);
  }

  void _sync() {
    final String? id = _groups.activeGroup?.id;
    final String? uid = _groups.uid;
    final String? key = id == null || uid == null ? null : '$id/$uid';
    if (key == _watching) return;
    _watching = key;
    _asFollowerSub?.cancel();
    _asTargetSub?.cancel();
    _asFollowerSub = null;
    _asTargetSub = null;
    _asFollower = const <TripFollow>[];
    _asTarget = const <TripFollow>[];
    if (id != null && uid != null) {
      _asFollowerSub = _repo.watchAsFollower(id, uid).listen((
        List<TripFollow> l,
      ) {
        _asFollower = l;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Follow stream: $e'));
      _asTargetSub = _repo.watchAsTarget(id, uid).listen((List<TripFollow> l) {
        _asTarget = l;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Follow stream: $e'));
    }
    notifyListeners();
  }

  /// Pede para acompanhar [targetUid] no grupo ativo.
  Future<void> request(String targetUid) async {
    final String? id = _groups.activeGroup?.id;
    final String? me = _groups.uid;
    if (id == null || me == null || targetUid == me || !_plus) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    await _repo.request(id, me, targetUid);
  }

  /// Aceito por [duration] (no máximo [TripFollow.maxDuration]).
  Future<void> accept(
    TripFollow follow, {
    Duration duration = const Duration(hours: 4),
  }) {
    final Duration d = duration > TripFollow.maxDuration
        ? TripFollow.maxDuration
        : duration;
    return _repo.approve(follow, _clock.now().add(d));
  }

  /// Recusa, cancela ou encerra o acompanhamento.
  Future<void> end(TripFollow follow) => _repo.end(follow);

  @override
  void dispose() {
    _groups.removeListener(_sync);
    _asFollowerSub?.cancel();
    _asTargetSub?.cancel();
    super.dispose();
  }
}
