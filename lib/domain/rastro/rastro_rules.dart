import '../../data/models/rastro.dart';

/// Result of validating a Rastro video duration against the strict 3–5 s rule.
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

/// Pure business rules for Rastro recording, expiration, grouping, and Reels
/// ordering.
abstract final class RastroRules {
  /// Shortest allowed video length (inclusive).
  static const Duration minDuration = Duration(seconds: 3);

  /// Longest allowed video length (inclusive).
  static const Duration maxDuration = Duration(seconds: 5);

  /// Time before a Rastro expires and is deleted from Firebase.
  static const Duration ttl = Duration(hours: 24);

  /// Target encoding parameters: 720p @ 30 fps, ~2 Mbps, silent MP4 (~0.7–1.4 MB
  /// for 3–5 seconds).
  static const int targetFps = 30;
  static const int targetVideoBitrate = 2000000;
  static const int maxFileSizeBytes = 6 * 1024 * 1024;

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
