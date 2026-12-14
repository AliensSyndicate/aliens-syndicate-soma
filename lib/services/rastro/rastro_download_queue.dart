import 'dart:async';

import 'package:flutter/foundation.dart';

import 'rastro_performance_monitor.dart';

/// Cooperative cancellation handle given to a running download.
class RastroCancelToken {
  bool _cancelled = false;
  VoidCallback? _onCancel;

  bool get isCancelled => _cancelled;

  /// Registers the action that aborts the in-flight transfer.
  set onCancel(VoidCallback? callback) => _onCancel = callback;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancel?.call();
  }
}

enum RastroDownloadResult {
  success,

  /// Transient problem (timeout, connection error, 5xx): worth retrying.
  failure,

  /// The server answered that the file is not there / not allowed (4xx):
  /// retrying can not help, and it says nothing about the network quality.
  unavailable,
  cancelled,
}

typedef RastroDownloadRunner = Future<RastroDownloadResult> Function(
  String key,
  RastroCancelToken token,
);

enum _JobState { queued, running, waitingRetry }

class _Job {
  _Job(this.key, this.priority, this.sequence);

  final String key;
  int priority;
  final int sequence;
  int attempts = 0;
  _JobState state = _JobState.queued;
  RastroCancelToken? token;
  Timer? retryTimer;
  final Completer<bool> completer = Completer<bool>();
}

/// Priority download queue for Rastro files.
///
/// - One job per [key]: asking again returns the same future (never a
///   duplicate request) and may only raise the priority.
/// - At most [maxConcurrent] transfers at the same time; lower priority number
///   runs first, ties run in request order.
/// - [applyPriorities] re-ranks everything at once and cancels the jobs that
///   lost relevance (aborting in-flight transfers).
/// - Failures are retried a bounded number of times with growing delays; after
///   that the key is marked as failed until [retry] / [clearFailures].
class RastroDownloadQueue extends ChangeNotifier {
  RastroDownloadQueue({
    required RastroDownloadRunner runner,
    int maxConcurrent = 3,
    this.retryDelays = const <Duration>[
      Duration(seconds: 2),
      Duration(seconds: 6),
    ],
    this.urgentBelow = 100,
    RastroPerformanceMonitor? monitor,
  }) : _runner = runner,
       _maxConcurrent = maxConcurrent,
       _monitor = monitor;

  final RastroDownloadRunner _runner;
  final RastroPerformanceMonitor? _monitor;

  /// Delays between attempts; attempts = delays + 1.
  final List<Duration> retryDelays;

  /// Jobs with a priority below this are urgent (the Rastro on screen). While
  /// one is pending nothing else starts, so the whole bandwidth goes to it, and
  /// it may use one connection beyond [maxConcurrent].
  final int urgentBelow;

  int _maxConcurrent;
  int _sequence = 0;
  bool _disposed = false;
  final Map<String, _Job> _jobs = <String, _Job>{};
  final Set<String> _failed = <String>{};

  int get maxConcurrent => _maxConcurrent;
  set maxConcurrent(int value) {
    final int next = value < 1 ? 1 : value;
    if (next == _maxConcurrent) return;
    _maxConcurrent = next;
    _pump();
  }

  int get runningCount =>
      _jobs.values.where((_Job j) => j.state == _JobState.running).length;
  int get pendingCount => _jobs.length;
  bool isPending(String key) => _jobs.containsKey(key);
  bool isFailed(String key) => _failed.contains(key);
  Set<String> get failedKeys => Set<String>.unmodifiable(_failed);

  /// Queues [key]; completes `true` when the file is available, `false` when
  /// it was cancelled or failed for good.
  Future<bool> request(String key, {required int priority}) {
    if (_disposed || _failed.contains(key)) return Future<bool>.value(false);
    final _Job? existing = _jobs[key];
    if (existing != null) {
      _monitor?.duplicateRequestsAvoided++;
      if (priority < existing.priority) {
        existing.priority = priority;
        _pump();
      }
      return existing.completer.future;
    }
    final _Job job = _Job(key, priority, _sequence++);
    _jobs[key] = job;
    _pump();
    return job.completer.future;
  }

  /// Re-ranks every job. Jobs whose key is neither in [priorities] nor in
  /// [keep] lost relevance and are cancelled.
  void applyPriorities(
    Map<String, int> priorities, {
    Set<String> keep = const <String>{},
  }) {
    for (final _Job job in _jobs.values.toList()) {
      final int? next = priorities[job.key];
      if (next != null) {
        job.priority = next;
      } else if (!keep.contains(job.key)) {
        _cancel(job);
      }
    }
    _failed.removeWhere(
      (String k) => !priorities.containsKey(k) && !keep.contains(k),
    );
    _pump();
  }

  /// Manual retry after a persistent failure.
  Future<bool> retry(String key, {int priority = 0}) {
    _failed.remove(key);
    notifyListeners();
    return request(key, priority: priority);
  }

  void clearFailures() {
    if (_failed.isEmpty) return;
    _failed.clear();
    notifyListeners();
  }

  void cancelAll() {
    for (final _Job job in _jobs.values.toList()) {
      _cancel(job);
    }
    _failed.clear();
  }

  void _cancel(_Job job) {
    _jobs.remove(job.key);
    job.retryTimer?.cancel();
    job.token?.cancel();
    _monitor?.downloadsCancelled++;
    if (!job.completer.isCompleted) job.completer.complete(false);
  }

  void _pump() {
    if (_disposed) return;
    while (true) {
      final bool urgentPending = _jobs.values.any(
        (_Job j) => j.priority < urgentBelow,
      );
      final int limit = urgentPending ? _maxConcurrent + 1 : _maxConcurrent;
      if (runningCount >= limit) return;
      final _Job? next = _nextQueued(urgentOnly: urgentPending);
      if (next == null) return;
      _start(next);
    }
  }

  _Job? _nextQueued({required bool urgentOnly}) {
    _Job? best;
    for (final _Job job in _jobs.values) {
      if (job.state != _JobState.queued) continue;
      if (urgentOnly && job.priority >= urgentBelow) continue;
      if (best == null ||
          job.priority < best.priority ||
          (job.priority == best.priority && job.sequence < best.sequence)) {
        best = job;
      }
    }
    return best;
  }

  void _start(_Job job) {
    job.state = _JobState.running;
    job.attempts++;
    final RastroCancelToken token = RastroCancelToken();
    job.token = token;
    if (job.attempts == 1) _monitor?.downloadsStarted++;
    unawaited(
      _runner(job.key, token).then<void>(
        (RastroDownloadResult r) => _finish(job, token, r),
        onError: (Object _) =>
            _finish(job, token, RastroDownloadResult.failure),
      ),
    );
  }

  void _finish(_Job job, RastroCancelToken token, RastroDownloadResult result) {
    if (_jobs[job.key] != job) return; // cancelled meanwhile
    job.token = null;
    if (token.isCancelled || result == RastroDownloadResult.cancelled) {
      _jobs.remove(job.key);
      if (!job.completer.isCompleted) job.completer.complete(false);
      _pump();
      return;
    }
    if (result == RastroDownloadResult.success) {
      _jobs.remove(job.key);
      _monitor?.downloadsCompleted++;
      job.completer.complete(true);
      _pump();
      return;
    }

    // Failure: bounded, controlled retries (never for a definitive "no").
    if (result != RastroDownloadResult.unavailable &&
        job.attempts <= retryDelays.length &&
        !_disposed) {
      job.state = _JobState.waitingRetry;
      job.retryTimer = Timer(retryDelays[job.attempts - 1], () {
        if (_jobs[job.key] != job) return;
        job.state = _JobState.queued;
        _pump();
      });
      _pump();
      return;
    }
    _jobs.remove(job.key);
    _failed.add(job.key);
    _monitor?.downloadsFailed++;
    job.completer.complete(false);
    notifyListeners();
    _pump();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final _Job job in _jobs.values.toList()) {
      job.retryTimer?.cancel();
      job.token?.cancel();
      if (!job.completer.isCompleted) job.completer.complete(false);
    }
    _jobs.clear();
    super.dispose();
  }
}
