import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../data/models/circle_member.dart';
import '../../data/models/member_location.dart';
import '../../domain/presence/member_status.dart';

/// The two text lines shown for a member (where, and since when).
class MemberStatusText {
  const MemberStatusText(this.primary, this.secondary);

  final String primary;
  final String? secondary;

  static MemberStatusText of(CircleMember member, AppLocalizations l10n, Formatters fmt, DateTime now) {
    final MemberPresence presence = MemberStatusRules.presenceOf(member, now);
    final MemberLocation? loc = member.location;
    switch (presence) {
      case MemberPresence.sharingPaused:
        return MemberStatusText(l10n.locationSharingPaused, null);
      case MemberPresence.noLocation:
        return MemberStatusText(l10n.locationUnavailable, l10n.locationUnavailableHint);
      case MemberPresence.live:
      case MemberPresence.stale:
        final String where = loc!.placeName != null
            ? l10n.atPlace(loc.placeName!)
            : (loc.address ?? l10n.locationCoordinates(loc.coordinate.toString()));
        final String when;
        if (presence == MemberPresence.stale) {
          when = l10n.updatedAgo(fmt.relative(loc.timestamp, now));
        } else if (loc.isDriving) {
          when = l10n.drivingAt(fmt.speed(loc.speedMps));
        } else {
          when = l10n.sinceTime(fmt.time(loc.since));
        }
        return MemberStatusText(where, when);
    }
  }
}
