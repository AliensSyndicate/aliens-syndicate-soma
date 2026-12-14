import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bruci/data/local/hive_rastro_cache_repository.dart';
import 'package:bruci/data/models/rastro.dart';
import 'package:bruci/services/rastro/rastro_download_queue.dart';
import 'package:bruci/services/rastro/rastro_media_cache_service.dart';
import 'package:bruci/services/rastro/rastro_performance_monitor.dart';
import 'package:bruci/services/rastro/rastro_preload_coordinator.dart';
import 'package:bruci/services/rastro/rastro_preload_policy.dart';
import 'package:bruci/services/rastro/rastro_thumbnailer.dart';
import 'package:flutter_test/flutter_test.dart';

Rastro _rastro(
  String id, {
  String? url,
  String? thumb,
  String circleId = 'c1',
  int minutesAgo = 0,
}) {
  final DateTime created = DateTime.now().subtract(
    Duration(minutes: minutesAgo),
  );
  return Rastro(
    id: id,
    circleId: circleId,
    authorUid: 'u-$id',
    authorName: 'Pessoa $id',
    videoUrl: url ?? 'https://example.invalid/$id.mp4',
    thumbnailUrl: thumb,
    storagePath: 'rastros/$circleId/u-$id/$id.mp4',
    durationMs: 3000,
    createdAt: created,
    expiresAt: created.add(const Duration(hours: 24)),
  );
}

List<Rastro> _list(int n) => <Rastro>[
  for (int i = 0; i < n; i++) _rastro('r$i'),
];

/// Local HTTP server that serves Rastro-like payloads and counts requests.
class _Server {
  late HttpServer _server;
  final Map<String, int> hits = <String, int>{};
  int active = 0;
  int maxActive = 0;
  Duration delay = Duration.zero;
  bool failAll = false;
  int? status;
  Completer<void>? gate;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((HttpRequest req) async {
      final String path = req.uri.path;
      hits[path] = (hits[path] ?? 0) + 1;
      active++;
      if (active > maxActive) maxActive = active;
      try {
        if (gate != null) await gate!.future;
        if (delay > Duration.zero) await Future<void>.delayed(delay);
        if (status != null) {
          req.response.statusCode = status!;
        } else if (failAll) {
          req.response.statusCode = 500;
        } else {
          final int size = path.endsWith('.jpg') ? 2000 : 40000;
          req.response.add(Uint8List(size));
        }
        await req.response.close();
      } on Object {
        // Client aborted.
      } finally {
        active--;
      }
    });
  }

  String url(String name) => 'http://127.0.0.1:${_server.port}/$name';
  int get totalHits => hits.values.fold(0, (int a, int b) => a + b);
  Future<void> stop() => _server.close(force: true);
}

void main() {
  group('RastroDownloadQueue', () {
    test(
      'never runs the same key twice and honours priority + concurrency',
      () async {
        final List<String> started = <String>[];
        final Map<String, Completer<RastroDownloadResult>> gates =
            <String, Completer<RastroDownloadResult>>{};
        final RastroPerformanceMonitor monitor = RastroPerformanceMonitor();
        final RastroDownloadQueue queue = RastroDownloadQueue(
          maxConcurrent: 2,
          monitor: monitor,
          runner: (String key, RastroCancelToken token) {
            started.add(key);
            final Completer<RastroDownloadResult> c =
                Completer<RastroDownloadResult>();
            gates[key] = c;
            return c.future;
          },
        );

        final Future<bool> a1 = queue.request('a', priority: 300);
        final Future<bool> a2 = queue.request('a', priority: 300);
        queue.request('b', priority: 300);
        queue.request('c', priority: 300);

        expect(identical(a1, a2), isTrue);
        expect(monitor.duplicateRequestsAvoided, 1);
        expect(started, <String>['a', 'b']);
        expect(queue.runningCount, 2);

        gates['a']!.complete(RastroDownloadResult.success);
        await Future<void>.delayed(Duration.zero);
        expect(started.last, 'c');
        expect(await a1, isTrue);
        queue.dispose();
      },
    );

    test(
      'the Rastro on screen goes first, alone, and may exceed the limit',
      () async {
        final List<String> started = <String>[];
        final Map<String, Completer<RastroDownloadResult>> gates =
            <String, Completer<RastroDownloadResult>>{};
        final RastroDownloadQueue queue = RastroDownloadQueue(
          maxConcurrent: 2,
          runner: (String key, RastroCancelToken token) {
            started.add(key);
            return (gates[key] = Completer<RastroDownloadResult>()).future;
          },
        );
        queue.request('n1', priority: 300);
        queue.request('n2', priority: 300);
        queue.request('n3', priority: 300);
        // Limit is full, but the selected one still starts right away...
        queue.request('selected', priority: 0);
        expect(started, <String>['n1', 'n2', 'selected']);
        // ...and nothing else starts while it is pending.
        gates['n1']!.complete(RastroDownloadResult.success);
        await Future<void>.delayed(Duration.zero);
        expect(started, isNot(contains('n3')));
        gates['selected']!.complete(RastroDownloadResult.success);
        await Future<void>.delayed(Duration.zero);
        expect(started.last, 'n3');
        queue.dispose();
      },
    );

    test(
      'a definitive 4xx is not retried and is not a network problem',
      () async {
        int attempts = 0;
        final RastroDownloadQueue queue = RastroDownloadQueue(
          retryDelays: const <Duration>[Duration(milliseconds: 5)],
          runner: (String key, RastroCancelToken token) async {
            attempts++;
            return RastroDownloadResult.unavailable;
          },
        );
        expect(await queue.request('gone', priority: 0), isFalse);
        expect(attempts, 1);
        expect(queue.isFailed('gone'), isTrue);
        queue.dispose();
      },
    );

    test(
      're-ranking cancels what lost relevance, aborting in-flight work',
      () async {
        bool aborted = false;
        final RastroDownloadQueue queue = RastroDownloadQueue(
          maxConcurrent: 1,
          runner: (String key, RastroCancelToken token) {
            final Completer<RastroDownloadResult> c =
                Completer<RastroDownloadResult>();
            token.onCancel = () {
              aborted = true;
              c.complete(RastroDownloadResult.cancelled);
            };
            return c.future;
          },
        );
        final Future<bool> old = queue.request('old', priority: 300);
        final Future<bool> queued = queue.request('queued', priority: 300);
        queue.applyPriorities(<String, int>{'new': 0});
        expect(await old, isFalse);
        expect(await queued, isFalse);
        expect(aborted, isTrue);
        expect(queue.isPending('old'), isFalse);
        queue.dispose();
      },
    );

    test(
      'retries a bounded number of times then reports a persistent failure',
      () async {
        int attempts = 0;
        final RastroDownloadQueue queue = RastroDownloadQueue(
          retryDelays: const <Duration>[
            Duration(milliseconds: 5),
            Duration(milliseconds: 5),
          ],
          runner: (String key, RastroCancelToken token) async {
            attempts++;
            return RastroDownloadResult.failure;
          },
        );
        expect(await queue.request('x', priority: 0), isFalse);
        expect(attempts, 3); // first try + two retries, never infinite
        expect(queue.isFailed('x'), isTrue);
        // A failed key is not hammered again until the user retries.
        expect(await queue.request('x', priority: 0), isFalse);
        expect(attempts, 3);

        attempts = 0;
        final Future<bool> manual = queue.retry('x');
        expect(await manual, isFalse);
        expect(attempts, 3);
        queue.dispose();
      },
    );
  });

  group('RastroPreloadPlan', () {
    test('selects 20 next Rastros in priority order with protected window', () {
      final List<Rastro> list = _list(40);
      final RastroPreloadPlan plan = RastroPreloadPlan.build(
        playlist: list,
        index: 10,
        policy: RastroPreloadPolicy.normal,
        visibleIds: <String>{'r12', 'r30'},
      );
      final Map<String, int> p = <String, int>{
        for (final RastroFetchTarget t in plan.targets) t.rastro.id: t.priority,
      };
      // Selected first, next three right after it.
      expect(p['r10'], RastroPreloadPlan.tierSelected);
      expect(p['r11']! < p['r14']!, isTrue);
      expect(p['r11']! < RastroPreloadPlan.tierVisible, isTrue);
      // Visible Feed content (r12 is already "next", r30 is beyond the window).
      expect(p['r30'], isNotNull);
      expect(p['r30']! >= RastroPreloadPlan.tierVisible, isTrue);
      // 20 next ones are in the window; r31 is not (r30 is only visible).
      for (int i = 11; i <= 30; i++) {
        expect(p.containsKey('r$i'), isTrue, reason: 'r$i in window');
      }
      expect(p.containsKey('r31'), isFalse);
      // Previous Rastros are secondary.
      expect(p['r9']! >= RastroPreloadPlan.tierSecondary, isTrue);
      // Protected: selected + next 3 + previous 5.
      expect(plan.protectedIds, <String>{
        'r10', 'r11', 'r12', 'r13', //
        'r9', 'r8', 'r7', 'r6', 'r5',
      });
    });

    test('shrinks the window and drops secondary tiers on poor conditions', () {
      final RastroPreloadPlan plan = RastroPreloadPlan.build(
        playlist: _list(40),
        index: 0,
        policy: RastroPreloadPolicy.poor,
        visibleIds: <String>{'r30'},
        includeSecondary: false,
      );
      final Set<String> ids = plan.targets
          .map((RastroFetchTarget t) => t.rastro.id)
          .toSet();
      expect(ids, <String>{'r0', 'r1', 'r2', 'r3'});
    });
  });

  group('RastroNetworkMonitor', () {
    test('degrades on slow transfers and failures, recovers when fast', () {
      final RastroNetworkMonitor m = RastroNetworkMonitor();
      expect(m.policy.windowAhead, 20);
      m.recordSuccess(bytes: 400 * 1024, elapsed: const Duration(seconds: 4));
      expect(m.quality, RastroNetworkQuality.degraded);
      m.recordFailure();
      m.recordFailure();
      m.recordFailure();
      expect(m.quality, RastroNetworkQuality.poor);
      for (int i = 0; i < 8; i++) {
        m.recordSuccess(
          bytes: 400 * 1024,
          elapsed: const Duration(milliseconds: 200),
        );
      }
      expect(m.quality, RastroNetworkQuality.good);
      m.dataSaver = true;
      expect(m.policy.windowAhead, RastroPreloadPolicy.poor.windowAhead);
    });
  });

  group('RastroMediaCacheService', () {
    late _Server server;
    late Directory dir;
    late MemoryRastroCacheRepository hive;
    late RastroMediaCacheService cache;

    RastroMediaCacheService build({int maxBytes = 100 * 1024 * 1024}) =>
        RastroMediaCacheService(
          cache: hive,
          directoryProvider: () async => dir,
          maxCacheBytes: maxBytes,
        );

    setUp(() async {
      server = _Server();
      await server.start();
      dir = await Directory.systemTemp.createTemp('rastro_cache_test');
      hive = MemoryRastroCacheRepository();
      cache = build();
    });

    tearDown(() async {
      cache.dispose();
      await server.stop();
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test(
      'downloads thumbnail + video once and serves later hits from disk',
      () async {
        final Rastro r = _rastro(
          'a',
          url: server.url('a.mp4'),
          thumb: server.url('a.jpg'),
        );
        final File? first = await cache.fetch(r);
        expect(first, isNotNull);
        expect(cache.peekThumbnail(r), isNotNull);
        expect(server.hits['/a.mp4'], 1);
        expect(server.hits['/a.jpg'], 1);

        final File? second = await cache.fetch(r);
        expect(second!.path, first!.path);
        expect(server.totalHits, 2, reason: 'cache hit must not touch network');
        expect(cache.monitor.cacheHitRate, greaterThan(0));
      },
    );

    test(
      'concurrent requests for one file make a single HTTP request',
      () async {
        server.delay = const Duration(milliseconds: 80);
        final Rastro r = _rastro('b', url: server.url('b.mp4'));
        final List<File?> files = await Future.wait(<Future<File?>>[
          cache.fetch(r),
          cache.fetch(r, priority: 100),
          cache.fetch(r, priority: 300),
        ]);
        expect(files.every((File? f) => f != null), isTrue);
        expect(server.hits['/b.mp4'], 1);
        expect(cache.monitor.duplicateRequestsAvoided, greaterThanOrEqualTo(2));
      },
    );

    test(
      'plan downloads at most 3 at a time and keeps the window cached',
      () async {
        server.delay = const Duration(milliseconds: 40);
        final List<Rastro> list = <Rastro>[
          for (int i = 0; i < 25; i++)
            _rastro('w$i', url: server.url('w$i.mp4')),
        ];
        final RastroPreloadCoordinator coordinator = RastroPreloadCoordinator(
          cache: cache,
        );
        coordinator.updateFeed(list, focusIndex: 0);

        // Wait for the 21 files (selected + 20 next) to land.
        final Stopwatch watch = Stopwatch()..start();
        while (watch.elapsedMilliseconds < 8000 &&
            list.take(21).any((Rastro r) => cache.peekVideo(r) == null)) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
        expect(
          list.take(21).every((Rastro r) => cache.peekVideo(r) != null),
          isTrue,
        );
        expect(cache.peekVideo(list[22]), isNull, reason: 'outside the window');
        expect(server.maxActive, lessThanOrEqualTo(3));
        expect(
          server.hits.values.every((int n) => n == 1),
          isTrue,
          reason: 'no duplicate downloads',
        );
        coordinator.dispose();
      },
    );

    test(
      'moving the selection re-prioritises and cancels stale downloads',
      () async {
        server.gate = Completer<void>();
        final List<Rastro> list = <Rastro>[
          for (int i = 0; i < 60; i++)
            _rastro('m$i', url: server.url('m$i.mp4')),
        ];
        final RastroPreloadCoordinator coordinator = RastroPreloadCoordinator(
          cache: cache,
        );
        coordinator.updateFeed(list, focusIndex: 0);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        // The selected Rastro has the whole bandwidth until it lands.
        expect(cache.queue.runningCount, 1);
        expect(cache.queue.isPending('m0'), isTrue);

        // The user jumps far away: everything near the old position is stale.
        coordinator.focus(playlist: list, index: 50);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(cache.queue.isPending('m0'), isFalse);
        expect(cache.queue.isPending('m50'), isTrue);
        expect(cache.monitor.downloadsCancelled, greaterThan(0));
        server.gate!.complete();
        coordinator.dispose();
      },
    );

    test(
      'slow or failing downloads: bounded retries, then manual retry works',
      () async {
        server.failAll = true;
        final RastroMediaCacheService local = RastroMediaCacheService(
          cache: hive,
          directoryProvider: () async => dir,
          queue: RastroDownloadQueue(
            retryDelays: const <Duration>[Duration(milliseconds: 5)],
            runner: (String key, RastroCancelToken token) async =>
                RastroDownloadResult.failure,
          ),
        );
        final Rastro r = _rastro('f', url: server.url('f.mp4'));
        expect(await local.fetch(r), isNull);
        expect(local.isFailed('f'), isTrue);
        local.dispose();

        // Real queue: failure streak degrades the network policy.
        expect(await cache.fetch(r), isNull);
        expect(cache.network.quality, isNot(RastroNetworkQuality.good));
        server.failAll = false;
        expect(await cache.retry(r), isTrue);
        expect(cache.peekVideo(r), isNotNull);
      },
    );

    test(
      'evicts least recently used files over 100 MB but spares protected',
      () async {
        final RastroMediaCacheService small = build(maxBytes: 100000);
        final List<Rastro> list = <Rastro>[
          for (int i = 0; i < 4; i++)
            _rastro('e$i', url: server.url('e$i.mp4')),
        ];
        // e0 is protected (being played) for the whole time.
        small.applyPlan(<RastroFetchTarget>[], protectedIds: <String>{'e0'});
        for (final Rastro r in list) {
          await small.fetch(r);
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        // 4 x 40 KB = 160 KB > 100 KB.
        await small.prune();
        expect(small.peekVideo(list[0]), isNotNull, reason: 'protected');
        expect(small.peekVideo(list[1]), isNull, reason: 'oldest unprotected');
        expect(small.totalBytes, lessThanOrEqualTo(100000));
        small.dispose();
      },
    );

    test('seeded own Rastro is never downloaded; expired/removed/revoked are cleaned; sign-out wipes all', () async {
      final Rastro own = _rastro('own', url: server.url('own.mp4'));
      await cache.seedLocal(
        own,
        videoBytes: Uint8List(1000),
        thumbnailBytes: Uint8List(100),
      );
      expect(await cache.fetch(own), isNotNull);
      expect(server.totalHits, 0);

      final Rastro other = _rastro('other', url: server.url('other.mp4'));
      await cache.fetch(other);
      // `other` disappeared from the group (deleted / expired).
      await cache.reconcile('c1', <String>{'own'});
      expect(cache.peekVideo(other), isNull);
      expect(cache.peekVideo(own), isNotNull);

      // Lost access to the whole group.
      await cache.retainCircles(<String>{'another-group'});
      expect(cache.peekVideo(own), isNull);

      await cache.seedLocal(own, videoBytes: Uint8List(1000));
      await cache.clearAll();
      expect(hive.allCachedFiles(), isEmpty);
      expect(dir.existsSync(), isFalse);
    });

    test('cache key is stable when timestamps or tokens drift, and changes '
        'only when the file itself changes', () async {
      final Rastro v1 = _rastro('v', url: server.url('v.mp4'));
      await cache.fetch(v1);
      // Same file, rebuilt later (e.g. a sample generated with a new "now",
      // or a refreshed download token): still a cache hit.
      final Rastro again = Rastro(
        id: 'v',
        circleId: 'c1',
        authorUid: 'u',
        authorName: 'x',
        videoUrl: '${server.url('v.mp4')}?alt=media&token=other',
        storagePath: 'p',
        durationMs: 3000,
        createdAt: v1.createdAt.add(const Duration(minutes: 7)),
        expiresAt: v1.expiresAt.add(const Duration(minutes: 7)),
      );
      expect(cache.peekVideo(again), isNotNull);
      final int hits = server.totalHits;
      expect(await cache.fetch(again), isNotNull);
      expect(server.totalHits, hits, reason: 'no new download');

      // A different file (different storage path) is a different version.
      final Rastro replaced = Rastro(
        id: 'v',
        circleId: 'c1',
        authorUid: 'u',
        authorName: 'x',
        videoUrl: server.url('v2.mp4'),
        storagePath: 'p',
        durationMs: 3000,
        createdAt: v1.createdAt,
        expiresAt: v1.expiresAt,
      );
      expect(cache.peekVideo(replaced), isNull);
    });

    test('4xx answers are final: one request, no network penalty', () async {
      server.status = 403;
      final Rastro r = _rastro('forbidden', url: server.url('x.mp4'));
      expect(await cache.fetch(r), isNull);
      expect(server.hits['/x.mp4'], 1);
      expect(cache.isFailed('forbidden'), isTrue);
      expect(cache.network.quality, RastroNetworkQuality.good);
    });

    test(
      'builds a poster from the cached video when none was published',
      () async {
        final File poster = File('${dir.path}/poster_src.jpg')
          ..writeAsBytesSync(Uint8List(500));
        final RastroMediaCacheService withPoster = RastroMediaCacheService(
          cache: hive,
          directoryProvider: () async => dir,
          thumbnailer: _FakeThumbnailer(poster.path),
        );
        final Rastro r = _rastro('old', url: server.url('old.mp4'));
        expect(await withPoster.fetch(r), isNotNull);
        expect(withPoster.peekThumbnail(r), isNotNull);
        withPoster.dispose();
      },
    );
  });
}

class _FakeThumbnailer implements RastroThumbnailer {
  _FakeThumbnailer(this.path);

  final String path;

  @override
  Future<String?> thumbnailFor(String videoPath) async => path;
}
