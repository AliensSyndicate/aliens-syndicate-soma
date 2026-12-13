import '../../services/notifications/alert_dispatcher.dart';
import 'generated/app_localizations.dart';

/// Notification texts backed by the app's translations.
class LocalizedAlertTexts implements AlertTexts {
  const LocalizedAlertTexts(this.l10n);

  final AppLocalizations l10n;

  @override
  String arrivedTitle(String name, String place) => l10n.notifArrived(name, place);

  @override
  String leftTitle(String name, String place) => l10n.notifLeft(name, place);

  @override
  String checkInTitle(String name) => l10n.notifCheckIn(name);

  @override
  String checkInBody(String? address) => address ?? l10n.notifCheckInNoAddress;

  @override
  String sosTitle(String name) => l10n.notifSos(name);

  @override
  String sosBody(String? address) => address ?? l10n.notifSosBody;

  @override
  String sosCancelledTitle(String name) => l10n.notifSosCancelled(name);

  @override
  String lowBatteryTitle(String name) => l10n.notifLowBattery(name);

  @override
  String lowBatteryBody(int level) => l10n.notifLowBatteryBody(level);

  @override
  String joinedTitle(String name, String circle) => l10n.notifJoined(name, circle);

  @override
  String circleBody(String circle) => l10n.notifCircleBody(circle);
}
