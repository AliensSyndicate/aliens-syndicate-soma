import 'dart:async';

import '../../core/errors/app_exception.dart';
import '../../domain/connections/user_code.dart';
import '../models/app_user.dart';
import '../models/connection_profile.dart';
import '../models/connection_user.dart';
import '../repositories/connection_repository.dart';
import 'memory_store.dart';
import 'memory_user_repository.dart';

/// In-memory stand-in for the `connections` Cloud Function and the documents it
/// keeps (tests and the self-test run), with the same rules: every follow is a
/// request, accepting it makes the follow, and two people who follow each
/// other are a connection.
class MemoryConnectionRepository implements ConnectionRepository {
  /// [users] is the directory people are found in; without it nobody can be
  /// found by name or code. [pageSize] is how many people one page holds.
  MemoryConnectionRepository({MemoryUserRepository? users, this.pageSize = 30})
    : _directory = users;

  final MemoryUserRepository? _directory;
  final int pageSize;

  /// Keyed by the two uids in order, so a pair is stored once.
  final MemoryCollection<_Pair> _pairs = MemoryCollection<_Pair>();

  /// `requester_target` → still waiting for an answer.
  final Map<String, _Request> _requests = <String, _Request>{};

  /// `follower_following` of every approved follow.
  final Set<String> _relations = <String>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  static String _key(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  static String _directed(String from, String to) => '${from}_$to';

  /// Connects two people (tests and the self-test; the real flow is the
  /// Connections screen, where both follow each other).
  void connect(AppUser a, AppUser b) {
    _relations
      ..add(_directed(a.uid, b.uid))
      ..add(_directed(b.uid, a.uid));
    _pairs.put(_key(a.uid, b.uid), _Pair(a, b));
    _changes.add(null);
  }

  bool areConnected(String a, String b) => _pairs[_key(a, b)] != null;

  @override
  Stream<List<ConnectionProfile>> watchConnections(String uid) => _pairs.watch(
    (Iterable<_Pair> all) =>
        all
            .where((_Pair p) => p.a.uid == uid || p.b.uid == uid)
            .map((_Pair p) => p.other(uid))
            .map(ConnectionProfile.of)
            .toList()
          ..sort(
            (ConnectionProfile x, ConnectionProfile y) =>
                x.fullName.toLowerCase().compareTo(y.fullName.toLowerCase()),
          ),
  );

  @override
  Stream<void> watchChanges(String uid) => _changes.stream;

  @override
  Future<ConnectionsPage> list(
    String uid, {
    required ConnectionsTab tab,
    String query = '',
    String? cursor,
  }) async {
    final String text = query.trim().replaceFirst('#', '');
    final List<AppUser> people;
    if (text.isNotEmpty) {
      if (text.runes.length < 3) return const ConnectionsPage(<ConnectionUser>[], null);
      final String code = text.toUpperCase();
      final String name = text.toLowerCase();
      people = _all
          .where(
            (AppUser u) =>
                u.uid != uid &&
                ((u.userCode ?? '').startsWith(code) ||
                    u.fullName.toLowerCase().startsWith(name)),
          )
          .toList();
      return ConnectionsPage(
        people.take(pageSize).map((AppUser u) => _profile(uid, u)).toList(),
        null,
      );
    }
    final bool incoming = tab == ConnectionsTab.followers;
    final List<String> ids = <String>[
      for (final _Request r in _requests.values)
        if (r.pending && (incoming ? r.target : r.requester) == uid)
          incoming ? r.requester : r.target,
      for (final String relation in _relations)
        if (_split(relation) case (final String from, final String to)
            when (incoming ? to : from) == uid)
          incoming ? from : to,
    ];
    final int start = int.tryParse(cursor ?? '') ?? 0;
    final List<String> page = ids.skip(start).take(pageSize).toList();
    final String? next = start + pageSize < ids.length
        ? '${start + pageSize}'
        : null;
    return ConnectionsPage(<ConnectionUser>[
      for (final String id in page)
        if (_find(id) case final AppUser user) _profile(uid, user),
    ], next);
  }

  @override
  Future<ConnectionUser?> lookup(String uid, String code) async {
    final String? normalized = UserCode.normalize(code);
    if (normalized == null) return null;
    for (final AppUser user in _all) {
      if (user.userCode == normalized && user.uid != uid) {
        return _profile(uid, user);
      }
    }
    return null;
  }

  @override
  Future<void> update(
    String uid,
    ConnectionUser user,
    ConnectionAction action,
  ) async {
    final String other = user.id;
    if (other == uid || _find(other) == null || _find(uid) == null) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
    final String outgoing = _directed(uid, other);
    final String incoming = _directed(other, uid);
    switch (action) {
      case ConnectionAction.follow:
        if (_relations.contains(outgoing) || _requests[outgoing]?.pending == true) {
          return;
        }
        _requests[outgoing] = _Request(uid, other);
      case ConnectionAction.cancel:
        _requests[outgoing]?.status = _Status.cancelled;
      case ConnectionAction.unfollow:
        _relations.remove(outgoing);
        _requests[outgoing]?.status = _Status.cancelled;
        _pairs.remove(_key(uid, other));
      case ConnectionAction.removeFollower:
        _relations.remove(incoming);
        _requests[incoming]?.status = _Status.cancelled;
        _pairs.remove(_key(uid, other));
      case ConnectionAction.accept || ConnectionAction.reject:
        final _Request? request = _requests[incoming];
        if (request == null || !request.pending) {
          throw const AppException(AppErrorCode.notFound);
        }
        if (action == ConnectionAction.reject) {
          request.status = _Status.rejected;
        } else {
          request.status = _Status.accepted;
          _relations.add(incoming);
          if (_relations.contains(outgoing)) {
            _pairs.put(_key(uid, other), _Pair(_find(uid)!, _find(other)!));
          }
        }
    }
    _changes.add(null);
  }

  @override
  Future<String?> ensureCode(String uid) async => _find(uid)?.userCode;

  Iterable<AppUser> get _all =>
      _directory?.users.values ?? const <AppUser>[];

  AppUser? _find(String uid) => _directory?.users[uid];

  static (String, String) _split(String relation) {
    final int at = relation.lastIndexOf('_');
    return (relation.substring(0, at), relation.substring(at + 1));
  }

  ConnectionUser _profile(String viewer, AppUser user) {
    final _Request? sent = _requests[_directed(viewer, user.uid)];
    final _Request? received = _requests[_directed(user.uid, viewer)];
    final bool isIncoming = received?.pending == true;
    return ConnectionUser(
      id: user.uid,
      firstName: user.firstName,
      lastName: user.lastName,
      photoUrl: user.photoUrl,
      userCode: user.userCode,
      following: _relations.contains(_directed(viewer, user.uid)),
      follower: _relations.contains(_directed(user.uid, viewer)),
      pending: sent?.pending == true,
      incomingRequest: isIncoming,
      requestId: isIncoming ? _directed(user.uid, viewer) : null,
    );
  }
}

enum _Status { pending, accepted, rejected, cancelled }

class _Request {
  _Request(this.requester, this.target);

  final String requester;
  final String target;
  _Status status = _Status.pending;

  bool get pending => status == _Status.pending;
}

class _Pair {
  const _Pair(this.a, this.b);

  final AppUser a;
  final AppUser b;

  AppUser other(String uid) => a.uid == uid ? b : a;
}
