import '../../data/models/rastro.dart';

enum RastroDurationStatus { valid, tooShort, tooLong }

class RastroAuthorGroup {
  const RastroAuthorGroup({
    required this.authorUid,
    required this.authorName,
    required this.authorFirstName,
    required this.authorInitials,
    required this.rastros,
    required this.hasUnseen,
    this.authorPhotoUrl,
  });

  final String authorUid;
  final String authorName;
  final String authorFirstName;
  final String authorInitials;
  final String? authorPhotoUrl;

  /// Ordenados do mais antigo ao mais recente para reprodução cronológica.
  final List<Rastro> rastros;
  final bool hasUnseen;

  DateTime get latestCreatedAt => rastros.last.createdAt;
}

abstract final class RastroRules {
  /// Mínimo inclusivo; soltar antes cancela a gravação.
  static const Duration minDuration = Duration(seconds: 3);

  /// Máximo inclusivo; a gravação para automaticamente ao atingir este limite.
  static const Duration maxDuration = Duration(seconds: 5);

  static const Duration targetDuration = Duration(seconds: 3);

  static const Duration ttl = Duration(hours: 24);

  /// Especificações da captura original antes da compressão local.
  static const int captureWidth = 1080;
  static const int captureHeight = 1920;
  static const int captureFps = 30;
  static const double aspectRatio = 9 / 16;

  /// Especificações do arquivo comprimido enviado ao Storage.
  static const int outputWidth = 720;
  static const int outputHeight = 1280;
  static const int outputFps = 15;
  static const int minVideoBitrateBps = 600000;
  static const int defaultVideoBitrateBps = 900000;
  static const int maxVideoBitrateBps = 1200000;

  /// Teto rígido de 3 MB acomoda pisos de bitrate OEM (ex.: VQApply em alguns
  /// Samsung Android 12) enquanto ainda rejeita clipes Full HD sem compressão.
  static const int targetMinFileSizeBytes = 225 * 1024;
  static const int targetMaxFileSizeBytes = 450 * 1024;
  static const int maxFileSizeBytes = 3 * 1024 * 1024;

  static int targetMaxFileSizeBytesFor(Duration duration) {
    final double seconds = (duration.inMilliseconds / 1000.0).clamp(3.0, 5.0);
    return (150 * 1024 * seconds).round();
  }

  /// Estima o bitrate alvo (600-1200 kbps) a partir da complexidade visual
  /// inferida pelo tamanho VBR do vídeo Full HD capturado pela câmera.
  static int selectAdaptiveBitrateBps({
    required int sourceSizeBytes,
    required Duration duration,
  }) {
    if (sourceSizeBytes <= 0 || duration.inMilliseconds <= 0) {
      return defaultVideoBitrateBps;
    }
    final double seconds = duration.inMilliseconds / 1000.0;
    final double sourceBps = (sourceSizeBytes * 8) / seconds;
    // Saída VBR 1080p@30fps típica varia de ~4 Mbps (estático/pouca luz)
    // a ~14 Mbps (claro/muito movimento); mapeia linearmente para 600-1200 kbps.
    const double lowComplexityBps = 4000000;
    const double highComplexityBps = 14000000;
    final double t = ((sourceBps - lowComplexityBps) /
            (highComplexityBps - lowComplexityBps))
        .clamp(0.0, 1.0);
    return (minVideoBitrateBps +
            (maxVideoBitrateBps - minVideoBitrateBps) * t)
        .round();
  }

  static RastroDurationStatus validateDuration(Duration duration) {
    if (duration < minDuration) return RastroDurationStatus.tooShort;
    if (duration > maxDuration) return RastroDurationStatus.tooLong;
    return RastroDurationStatus.valid;
  }

  static bool isValidDuration(Duration duration) =>
      validateDuration(duration) == RastroDurationStatus.valid;

  static DateTime computeExpiresAt(DateTime createdAt) => createdAt.add(ttl);

  static bool isActive(Rastro rastro, DateTime now) =>
      rastro.expiresAt.isAfter(now);

  /// Não vistos primeiro (mais recentes no topo), depois vistos.
  /// Quando [excludeUid] é informado, separa os rastros do próprio usuário para o slot inicial ("Seu rastro").
  static List<RastroAuthorGroup> groupByAuthor(
    Iterable<Rastro> rastros, {
    required Set<String> seenIds,
    required DateTime now,
    String? excludeUid,
  }) {
    final Map<String, List<Rastro>> byAuthor = <String, List<Rastro>>{};
    for (final Rastro r in rastros) {
      if (!isActive(r, now)) continue;
      if (excludeUid != null && r.authorUid == excludeUid) continue;
      byAuthor.putIfAbsent(r.authorUid, () => <Rastro>[]).add(r);
    }
    final List<RastroAuthorGroup> groups = <RastroAuthorGroup>[];
    for (final List<Rastro> list in byAuthor.values) {
      list.sort(
        (Rastro a, Rastro b) => a.createdAt.compareTo(b.createdAt),
      );
      final Rastro latest = list.last;
      final bool hasUnseen = list.any((Rastro r) => !seenIds.contains(r.id));
      groups.add(
        RastroAuthorGroup(
          authorUid: latest.authorUid,
          authorName: latest.authorName,
          authorFirstName: latest.authorFirstName,
          authorInitials: latest.authorInitials,
          authorPhotoUrl: latest.authorPhotoUrl,
          rastros: List<Rastro>.unmodifiable(list),
          hasUnseen: hasUnseen,
        ),
      );
    }
    groups.sort((RastroAuthorGroup a, RastroAuthorGroup b) {
      if (a.hasUnseen != b.hasUnseen) return a.hasUnseen ? -1 : 1;
      return b.latestCreatedAt.compareTo(a.latestCreatedAt);
    });
    return groups;
  }

  static ({List<Rastro> playlist, int initialIndex}) buildReelsPlaylist({
    required List<RastroAuthorGroup> groups,
    required String startingAuthorUid,
    required Set<String> seenIds,
  }) {
    final List<Rastro> playlist = <Rastro>[];
    int initialIndex = 0;
    for (final RastroAuthorGroup group in groups) {
      final int groupStart = playlist.length;
      playlist.addAll(group.rastros);
      if (group.authorUid == startingAuthorUid) {
        final int firstUnseenOffset = group.rastros.indexWhere(
          (Rastro r) => !seenIds.contains(r.id),
        );
        initialIndex =
            groupStart + (firstUnseenOffset >= 0 ? firstUnseenOffset : 0);
      }
    }
    return (playlist: playlist, initialIndex: initialIndex);
  }
}
