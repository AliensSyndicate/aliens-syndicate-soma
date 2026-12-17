import 'dart:async';

import '../../domain/plus/group_subscription.dart';
import '../repositories/subscription_repository.dart';

/// Assinaturas em memória. [grant] faz o papel do webhook de cobrança.
class MemorySubscriptionRepository implements SubscriptionRepository {
  final Map<String, GroupSubscription> _subs = <String, GroupSubscription>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Chamado quando a capacidade de um grupo muda (liga o convite em memória).
  void Function(String groupId, int? maxMembers, String? ownerUid)?
  onCapacityChanged;

  GroupSubscription? operator [](String groupId) => _subs[groupId];

  void grant(GroupSubscription sub) {
    _subs[sub.groupId] = sub;
    onCapacityChanged?.call(sub.groupId, sub.maxMembers, sub.ownerUid);
    _changes.add(null);
  }

  void remove(String groupId) {
    _subs.remove(groupId);
    onCapacityChanged?.call(groupId, null, null);
    _changes.add(null);
  }

  Stream<T> _watch<T>(T Function() read) => Stream<T>.multi((
    StreamController<T> c,
  ) {
    c.add(read());
    final StreamSubscription<void> sub = _changes.stream.listen(
      (_) => c.add(read()),
    );
    c.onCancel = sub.cancel;
  });

  @override
  Stream<GroupSubscription?> watchForGroup(String groupId) =>
      _watch<GroupSubscription?>(() => _subs[groupId]);

  @override
  Stream<List<GroupSubscription>> watchOwned(String uid) =>
      _watch<List<GroupSubscription>>(
        () => <GroupSubscription>[
          for (final GroupSubscription s in _subs.values)
            if (s.ownerUid == uid) s,
        ],
      );
}
