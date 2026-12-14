import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/design/tokens/motion_durations.dart';
import '../../data/models/connection_user.dart';
import '../../data/repositories/connection_repository.dart';
import '../../domain/connections/user_code.dart';

/// Drives the Connections screen: tabs (Following / Followers), debounced
/// search by name or code, pagination, live refresh on relationship changes,
/// and relationship mutations.
class ConnectionsController extends ChangeNotifier {
  ConnectionsController({
    required ConnectionRepository repository,
    required String uid,
    ConnectionsTab initialTab = ConnectionsTab.following,
    Duration debounceDuration = MotionDurations.normal,
  }) : _repository = repository,
       _uid = uid,
       _tab = initialTab,
       _debounceDuration = debounceDuration {
    _changes = _repository.watchChanges(_uid).listen(
      (_) {
        _changesDebounce?.cancel();
        _changesDebounce = Timer(_debounceDuration, () {
          unawaited(refresh());
        });
      },
      onError: (Object exception) {
        if (_disposed) return;
        _error = exception;
        notifyListeners();
      },
    );
  }

  final ConnectionRepository _repository;
  final String _uid;
  final Duration _debounceDuration;

  StreamSubscription<void>? _changes;
  Timer? _changesDebounce;
  Timer? _searchDebounce;

  ConnectionsTab _tab;
  String _query = '';
  List<ConnectionUser> _users = const <ConnectionUser>[];
  String? _view;
  String? _nextCursor;
  bool _loaded = false;
  bool _loading = false;
  bool _refreshing = false;
  bool _loadingMore = false;
  bool _paused = false;
  bool _disposed = false;
  Object? _error;
  int _revision = 0;
  final Set<String> _updating = <String>{};

  ConnectionsTab get tab => _tab;
  String get query => _query;
  List<ConnectionUser> get users => _users;
  String? get nextCursor => _nextCursor;
  bool get loading => _loading;
  bool get refreshing => _refreshing;
  bool get loadingMore => _loadingMore;
  Object? get error => _error;
  Set<String> get updating => _updating;

  bool isPending(ConnectionUser user) => _tab == ConnectionsTab.followers
      ? user.incomingRequest
      : user.pending && !user.following;

  /// Pending requests shown at the top when not searching: sent requests on
  /// Following, received requests on Followers.
  List<ConnectionUser> get requests =>
      _query.isEmpty ? _users.where(isPending).toList() : const <ConnectionUser>[];

  /// Approved people for the active tab, or all search matches when searching.
  List<ConnectionUser> get connections => _query.isNotEmpty
      ? _users
      : _users
            .where(
              (ConnectionUser user) =>
                  !isPending(user) &&
                  (_tab == ConnectionsTab.followers
                      ? user.follower
                      : user.following),
            )
            .toList();

  void pause() {
    _paused = true;
    _revision++;
    _refreshing = false;
    _loadingMore = false;
    if (_loaded) _loading = false;
    notifyListeners();
  }

  void resume() {
    _paused = false;
    unawaited(refresh());
  }

  void selectTab(ConnectionsTab value) {
    if (_tab == value) return;
    _tab = value;
    notifyListeners();
    unawaited(refresh());
  }

  void search(String value) {
    final String text = value.trim().replaceFirst(RegExp(r'^#'), '').trim();
    final String nextQuery = text.runes.length >= 3 ? text : '';
    if (_query == nextQuery) return;
    _query = nextQuery;
    _searchDebounce?.cancel();
    _revision++;
    _users = const <ConnectionUser>[];
    _nextCursor = null;
    _loaded = false;
    _refreshing = false;
    _loadingMore = false;
    _loading = true;
    _error = null;
    notifyListeners();
    if (_query.isEmpty) {
      unawaited(refresh());
      return;
    }
    _searchDebounce = Timer(_debounceDuration, () {
      _searchDebounce = null;
      unawaited(refresh());
    });
  }

  Future<void> refresh({bool force = false}) async {
    if (_disposed || _paused || (_searchDebounce?.isActive ?? false)) return;
    final String view = '${_tab.name}:$_query';
    final int revision = ++_revision;
    if (_view != view) {
      _users = const <ConnectionUser>[];
      _loaded = false;
    }
    _view = view;
    _loading = !_loaded;
    _refreshing = true;
    _loadingMore = false;
    _error = null;
    _nextCursor = null;
    notifyListeners();
    try {
      final ConnectionsPage result = await _repository.list(
        _uid,
        tab: _tab,
        query: _query,
      );
      if (_disposed || revision != _revision) return;
      _users = result.users;
      _nextCursor = result.nextCursor;
      _loaded = true;
    } on Object catch (exception) {
      if (_disposed || revision != _revision) return;
      _error = exception;
    }
    if (_disposed || revision != _revision) return;
    _loading = false;
    _refreshing = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loading || _refreshing || _loadingMore || _nextCursor == null) return;
    final int revision = _revision;
    _loadingMore = true;
    notifyListeners();
    try {
      final ConnectionsPage result = await _repository.list(
        _uid,
        tab: _tab,
        query: _query,
        cursor: _nextCursor,
      );
      if (_disposed || revision != _revision) return;
      final Set<String> known = _users.map((ConnectionUser u) => u.id).toSet();
      _users = <ConnectionUser>[
        ..._users,
        ...result.users.where((ConnectionUser u) => !known.contains(u.id)),
      ];
      _nextCursor = result.nextCursor;
      _error = null;
    } on Object catch (exception) {
      if (_disposed || revision != _revision) return;
      _error = exception;
    }
    if (_disposed || revision != _revision) return;
    _loadingMore = false;
    notifyListeners();
  }

  Future<bool> update(ConnectionUser user, ConnectionAction action) async {
    if (!_updating.add(user.id)) return false;
    notifyListeners();
    try {
      await _repository.update(_uid, user, action);
      if (_disposed) return true;
      await refresh(force: true);
      return true;
    } on Object catch (_) {
      return false;
    } finally {
      _updating.remove(user.id);
      if (!_disposed) notifyListeners();
    }
  }

  Future<ConnectionUser?> lookupCode(String raw) {
    final String? normalized = UserCode.fromScan(raw);
    if (normalized == null) return Future<ConnectionUser?>.value(null);
    return _repository.lookup(_uid, normalized);
  }

  Future<String?> ensureCode() => _repository.ensureCode(_uid);

  @override
  void dispose() {
    _disposed = true;
    unawaited(_changes?.cancel());
    _changesDebounce?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }
}
