import 'dart:async';
import 'dart:typed_data';

import '../data/models/rastro.dart';
import '../data/repositories/rastro_repository.dart';
import '../domain/rastro/rastro_rules.dart';

/// TEMPORÁRIO, para validar a UI e a mecânica de Reels. Mescla 10 Rastros de
/// exemplo ao stream do grupo usando o vídeo e a miniatura do Rastro real mais
/// recente (sem escrita no Firebase).
///
/// Remova este arquivo e o wrapper em `production_bootstrap.dart` após validar
/// a mecânica.
class FakeRastrosRepository implements RastroRepository {
  FakeRastrosRepository(this._inner);

  final RastroRepository _inner;

  static const String _prefix = 'fake-rastro-';
  static bool isFake(String id) => id.startsWith(_prefix);

  /// Fixado na inicialização para os exemplos manterem os mesmos timestamps a cada emissão.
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
        // Emite logo na inscrição para preencher a barra de Stories antes do
        // primeiro snapshot do Firestore.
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
