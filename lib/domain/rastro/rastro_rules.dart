import '../../data/models/rastro.dart';

/// Result of validating a Rastro video duration against the 3-second rule.
enum RastroDurationStatus { valid, tooShort, tooLong }

/// Group of active Rastros belonging to one author, rendered as a single avatar
/// in the Feed Stories strip.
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

  /// Active Rastros for this author, ordered chronologically (oldest first so
  /// the viewer plays them in the order they were recorded).
  final List<Rastro> rastros;
  final bool hasUnseen;

  DateTime get latestCreatedAt => rastros.last.createdAt;
}

/// Pure business rules for Rastro capture, local compression, expiration,
/// grouping, and Reels ordering.
///
/// Specification:
/// - Capture: 1080x1920 (Full HD), 9:16 vertical, 30 fps, 3 s auto-stop,
///   no audio, native camera bitrate.
/// - Final compressed MP4: 720x1280 (720p), 9:16 vertical, 15 fps, H.264,
///   no audio track, adaptive 600-1200 kbps bitrate (~225-450 KB target).
abstract final class RastroRules {
  /// Shortest allowed video length (inclusive). Releasing before 3 s cancels.
  static const Duration minDuration = Duration(seconds: 3);

  /// Longest allowed video length (inclusive). Recording auto-stops at 5 s.
  static const Duration maxDuration = Duration(seconds: 5);

  /// Default target duration reference (3 s).
  static const Duration targetDuration = Duration(seconds: 3);

  /// Time before a Rastro expires and is deleted from Firebase.
  static const Duration ttl = Duration(hours: 24);

  /// Capture specs (original camera recording before local compression).
  static const int captureWidth = 1080;
  static const int captureHeight = 1920;
  static const int captureFps = 30;
  static const double aspectRatio = 9 / 16;

  /// Compressed output specs (uploaded to Firebase Storage).
  static const int outputWidth = 720;
  static const int outputHeight = 1280;
  static const int outputFps = 15;
  static const int minVideoBitrateBps = 600000;
  static const int defaultVideoBitrateBps = 900000;
  static const int maxVideoBitrateBps = 1200000;

  /// Target size range for 3 s (~225-450 KB + MP4 container overhead) and hard
  /// upload ceiling (3 MB for up to 5 s, accommodating OEM VQApply floors on
  /// devices like Samsung Android 12 while still rejecting raw Full HD clips).
  static const int targetMinFileSizeBytes = 225 * 1024;
  static const int targetMaxFileSizeBytes = 450 * 1024;
  static const int maxFileSizeBytes = 3 * 1024 * 1024;

  /// Proportional target size ceiling (~150 KB/s: ~450 KB for 3 s, ~750 KB for 5 s).
  static int targetMaxFileSizeBytesFor(Duration duration) {
    final double seconds = (duration.inMilliseconds / 1000.0).clamp(3.0, 5.0);
    return (150 * 1024 * seconds).round();
  }

  /// Selects an adaptive H.264 target bitrate in [600 kbps, 1200 kbps] based on
  /// the visual complexity implied by the camera's VBR Full HD output size.
  static int selectAdaptiveBitrateBps({
    required int sourceSizeBytes,
    required Duration duration,
  }) {
    if (sourceSizeBytes <= 0 || duration.inMilliseconds <= 0) {
      return defaultVideoBitrateBps;
    }
    final double seconds = duration.inMilliseconds / 1000.0;
    final double sourceBps = (sourceSizeBytes * 8) / seconds;
    // Typical 1080p@30fps VBR camera output spans ~4 Mbps (static/low-light)
    // to ~14 Mbps (bright/high-motion). Map linearly to 600-1200 kbps.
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

  /// Groups active Rastros by author for the horizontal Stories strip.
  ///
  /// Authors with unseen Rastros appear first (newest activity first), followed
  /// by already-seen authors (newest activity first). The current user's own
  /// Rastros are kept in a separate bucket when [excludeUid] is provided so the
  /// first slot ("Seu rastro") can represent them directly.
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

  /// Flattens author groups into a single vertical Reels playlist and returns
  /// the index to open when tapping [startingAuthorUid].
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
