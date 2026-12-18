import '../../services/notifications/alert_dispatcher.dart';
import 'generated/app_localizations.dart';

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
  String lowBatteryTitle(String name) => l10n.notifLowBattery(name);

  @override
  String lowBatteryBody(int level) => l10n.notifLowBatteryBody(level);

  @override
  String joinedTitle(String name, String group) => l10n.notifJoined(name, group);

  @override

  @override
  String destDepartedTitle(String name, String place) => l10n.notifDestDeparted(name, place);

  @override
  String destArrivedTitle(String name, String place) => l10n.notifDestArrived(name, place);

  @override
  String destEndedTitle(String name, String place) => l10n.notifDestEnded(name, place);

  @override
  String destStoppedTitle(String name, String place) => l10n.notifDestStopped(name, place);

  @override
  String destDelayedTitle(String name, String place) => l10n.notifDestDelayed(name, place);

  @override
  String groupBody(String group) => l10n.notifGroupBody(group);
}
