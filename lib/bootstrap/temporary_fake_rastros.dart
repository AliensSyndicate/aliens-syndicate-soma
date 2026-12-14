import 'dart:async';
import 'dart:typed_data';

import '../data/models/rastro.dart';
import '../data/repositories/rastro_repository.dart';
import '../domain/rastro/rastro_rules.dart';

/// TEMPORARY, for UI & Reels mechanics validation. Merges 10 sample Rastros
/// into the active group's stream alongside any real Rastros from [_inner].
/// Every sample plays the newest real (published) Rastro's video and
/// thumbnail, so what is tested is the real production file; with no real
/// Rastro there are no samples. Nothing is written to Firebase for them.
///
/// Remove this file and its wrapper in `production_bootstrap.dart` once the
/// Rastro mechanics are validated.
class FakeRastrosRepository implements RastroRepository {
  FakeRastrosRepository(this._inner);

  final RastroRepository _inner;

  static const String _prefix = 'fake-rastro-';
  static bool isFake(String id) => id.startsWith(_prefix);

  /// Fixed for the whole run: samples keep the same timestamps on every emit.
  final DateTime _startedAt = DateTime.now();
  final Set<String> _deletedFakeIds = <String>{};
  final StreamController<void> _localChanges =
      StreamController<void>.broadcast();

  @override
  Stream<List<Rastro>> watchRastros(String circleId, DateTime now) {
    late StreamController<List<Rastro>> controller;
    StreamSubscription<List<Rastro>>? innerSub;
    StreamSubscription<void>? localSub;
    List<Rastro> latestReal = const <Rastro>[];

    void emit() {
      if (controller.isClosed) return;
      final Rastro? source = latestReal
          .where((Rastro r) => !isFake(r.id))
          .firstOrNull;
      final List<Rastro> samples = _sampleRastros(
        circleId,
        _startedAt,
        source,
      ).where((Rastro r) => !_deletedFakeIds.contains(r.id)).toList();
      final List<Rastro> merged = <Rastro>[...latestReal, ...samples]
        ..sort((Rastro a, Rastro b) => b.createdAt.compareTo(a.createdAt));
      controller.add(merged);
    }

    controller = StreamController<List<Rastro>>(
      onListen: () {
        // Emit samples right away so the Stories strip populates even before
        // the first Firestore snapshot arrives.
        emit();
        innerSub = _inner.watchRastros(circleId, now).listen((
          List<Rastro> real,
        ) {
          latestReal = real;
          emit();
        }, onError: (_) => emit());
        localSub = _localChanges.stream.listen((_) => emit());
      },
      onCancel: () async {
        await innerSub?.cancel();
        await localSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  String newRastroId(String circleId) => _inner.newRastroId(circleId);

  @override
  Future<String> uploadVideo({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'video/mp4',
  }) => _inner.uploadVideo(
    storagePath: storagePath,
    bytes: bytes,
    contentType: contentType,
  );

  @override
  Future<String> uploadThumbnail({
    required String storagePath,
    required Uint8List bytes,
  }) => _inner.uploadThumbnail(storagePath: storagePath, bytes: bytes);

  @override
  Future<void> addRastro(Rastro rastro) => _inner.addRastro(rastro);

  @override
  Future<void> deleteRastro(Rastro rastro) async {
    if (isFake(rastro.id)) {
      _deletedFakeIds.add(rastro.id);
      _localChanges.add(null);
      return;
    }
    await _inner.deleteRastro(rastro);
  }

  List<Rastro> _sampleRastros(String circleId, DateTime now, Rastro? source) {
    if (source == null) return const <Rastro>[];
    const List<
      ({String uid, String name, String place, int minutesAgo, int durationMs})
    >
    seeds =
        <
          ({
            String uid,
            String name,
            String place,
            int minutesAgo,
            int durationMs,
          })
        >[
          (
            uid: 'fake-mariana',
            name: 'Mariana Costa',
            place: 'Parque Ibirapuera',
            minutesAgo: 8,
            durationMs: 3000,
          ),
          (
            uid: 'fake-rodrigo',
            name: 'Rodrigo Alves',
            place: 'Avenida Paulista',
            minutesAgo: 21,
            durationMs: 3000,
          ),
          (
            uid: 'fake-lucas',
            name: 'Lucas Barros',
            place: 'Pinheiros',
            minutesAgo: 35,
            durationMs: 3000,
          ),
          (
            uid: 'fake-pedro',
            name: 'Pedro Andrade',
            place: 'Vila Madalena',
            minutesAgo: 52,
            durationMs: 3000,
          ),
          (
            uid: 'fake-duda',
            name: 'Duda Ferreira',
            place: 'Faria Lima',
            minutesAgo: 74,
            durationMs: 3000,
          ),
          (
            uid: 'fake-ana',
            name: 'Ana Paula',
            place: 'Beco do Batman',
            minutesAgo: 105,
            durationMs: 3000,
          ),
          (
            uid: 'fake-bruno',
            name: 'Bruno Lima',
            place: 'Moema',
            minutesAgo: 140,
            durationMs: 3000,
          ),
          (
            uid: 'fake-camila',
            name: 'Camila Rocha',
            place: 'Liberdade',
            minutesAgo: 195,
            durationMs: 3000,
          ),
          (
            uid: 'fake-rafael',
            name: 'Rafael Mendes',
            place: 'Jardins',
            minutesAgo: 260,
            durationMs: 3000,
          ),
          (
            uid: 'fake-tiago',
            name: 'Tiago Souza',
            place: 'Parque Villa-Lobos',
            minutesAgo: 320,
            durationMs: 3000,
          ),
        ];

    return <Rastro>[
      for (int i = 0; i < seeds.length; i++)
        () {
          final s = seeds[i];
          final DateTime createdAt = now.subtract(
            Duration(minutes: s.minutesAgo),
          );
          final String id = '$_prefix${i + 1}';
          return Rastro(
            id: id,
            circleId: circleId,
            authorUid: s.uid,
            authorName: s.name,
            videoUrl: source.videoUrl,
            thumbnailUrl: source.thumbnailUrl,
            width: source.width,
            height: source.height,
            fps: source.fps,
            sizeBytes: source.sizeBytes,
            storagePath: 'rastros/$circleId/${s.uid}/$id.mp4',
            durationMs: s.durationMs,
            createdAt: createdAt,
            expiresAt: RastroRules.computeExpiresAt(createdAt),
            placeName: s.place,
          );
        }(),
    ];
  }
}
