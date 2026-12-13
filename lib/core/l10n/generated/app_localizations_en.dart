// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Bruci';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionDone => 'Done';

  @override
  String get actionNotNow => 'Not now';

  @override
  String get actionOk => 'OK';

  @override
  String get actionRemove => 'Remove';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionSave => 'Save';

  @override
  String get actionSkip => 'Skip';

  @override
  String get actionSubmit => 'Submit';

  @override
  String get welcomeSlide1Title => 'Stay close to the people who matter';

  @override
  String get welcomeSlide1Body =>
      'See your circle on one private map, in real time.';

  @override
  String get welcomeSlide2Title => 'Know when they get there';

  @override
  String get welcomeSlide2Body =>
      'Get an alert when someone arrives at or leaves a saved place.';

  @override
  String get welcomeSlide3Title => 'Help when it counts';

  @override
  String get welcomeSlide3Body =>
      'Send an SOS to your circle and emergency contacts in seconds.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get welcomeTerms =>
      'By continuing you agree to the Terms of Use and Privacy Policy.';

  @override
  String get onboardingNameTitle => 'What\'s your name?';

  @override
  String get onboardingNameSubtitle =>
      'Your circle will see this name on the map.';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get validationFirstNameRequired => 'Enter your first name';

  @override
  String get onboardingPhotoTitle => 'Add a profile photo';

  @override
  String get onboardingPhotoSubtitle =>
      'A photo makes it easy for your circle to spot you on the map.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromLibrary => 'Choose from library';

  @override
  String get joinCircleTitle => 'Enter your invite code';

  @override
  String get joinCircleSubtitle =>
      'Ask the person who invited you for their six-character code.';

  @override
  String get inviteCodeHint => 'ABC-DEF';

  @override
  String get inviteCodeHelp => 'Codes are six letters or numbers.';

  @override
  String get createCircleInstead =>
      'I don\'t have a code — create a new circle';

  @override
  String get createCircleTitle => 'Name your circle';

  @override
  String get createCircleSubtitle =>
      'For example: Family, Friends or Roommates.';

  @override
  String get circleNameHint => 'Circle name';

  @override
  String get validationCircleNameRequired => 'Enter a name for the circle';

  @override
  String get roleTitle => 'What\'s your role in this circle?';

  @override
  String get roleMom => 'Mom';

  @override
  String get roleDad => 'Dad';

  @override
  String get roleSon => 'Son';

  @override
  String get roleDaughter => 'Daughter';

  @override
  String get roleGrandparent => 'Grandparent';

  @override
  String get rolePartner => 'Partner';

  @override
  String get roleFriend => 'Friend';

  @override
  String get roleOther => 'Other';

  @override
  String inviteTitle(String circle) {
    return 'Invite people to $circle';
  }

  @override
  String get inviteSubtitle =>
      'Share this code with the people you want to add.';

  @override
  String inviteValidUntil(String date) {
    return 'Code active until $date';
  }

  @override
  String get inviteExpired => 'This code has expired. Create a new one.';

  @override
  String inviteShareMessage(String circle, String code) {
    return 'Join my circle \"$circle\" on Bruci with the code $code';
  }

  @override
  String get shareCode => 'Send code';

  @override
  String get copyCode => 'Copy';

  @override
  String get codeCopied => 'Code copied';

  @override
  String get newCode => 'New code';

  @override
  String get permissionLocationTitle => 'Share your location';

  @override
  String get permissionLocationBody =>
      'Bruci needs your location \"Always\" so your circle can see where you are and get arrival alerts, even when the app is closed.';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get permissionLocationDenied =>
      'Location access is off. Turn it on in Settings so your circle can see you.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get permissionNotificationsTitle => 'Turn on notifications';

  @override
  String get permissionNotificationsBody =>
      'Get told when someone arrives or leaves, checks in, sends an SOS or runs low on battery.';

  @override
  String get allowNotifications => 'Allow notifications';

  @override
  String get tabLocation => 'Location';

  @override
  String get tabDriving => 'Driving';

  @override
  String get tabSafety => 'Safety';

  @override
  String get tabMembership => 'Membership';

  @override
  String get settings => 'Settings';

  @override
  String get mapType => 'Map type';

  @override
  String get mapTypeStandard => 'Standard';

  @override
  String get mapTypeSatellite => 'Satellite';

  @override
  String get mapAttribution => '© Mapbox © OpenStreetMap contributors';

  @override
  String get recenter => 'Recenter';

  @override
  String get checkIn => 'Check in';

  @override
  String get checkInSent => 'Check-in sent to your circle';

  @override
  String get checkInFailed => 'Your location isn\'t available yet';

  @override
  String get sos => 'SOS';

  @override
  String get locationOffBanner =>
      'Your location is off. Your circle can\'t see you.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get sheetPeople => 'People';

  @override
  String get sheetItems => 'Items';

  @override
  String get sheetPlaces => 'Places';

  @override
  String get addMember => 'Add a new member';

  @override
  String get addPlace => 'Add a new place';

  @override
  String get placesEmptyHint =>
      'Save places like home, school or work to get arrival and departure alerts.';

  @override
  String get itemsEmptyTitle => 'No items yet';

  @override
  String get itemsEmptyBody =>
      'Bluetooth item trackers aren\'t supported in this version.';

  @override
  String get circlesTitle => 'Your circles';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get createCircle => 'Create a circle';

  @override
  String get joinCircle => 'Join a circle';

  @override
  String memberYou(String name) {
    return '$name (you)';
  }

  @override
  String atPlace(String place) {
    return 'At $place';
  }

  @override
  String locationCoordinates(String coordinates) {
    return 'Near $coordinates';
  }

  @override
  String sinceTime(String time) {
    return 'Since $time';
  }

  @override
  String updatedAgo(String ago) {
    return 'Updated $ago';
  }

  @override
  String drivingAt(String speed) {
    return 'Driving · $speed';
  }

  @override
  String get locationSharingPaused => 'Location sharing paused';

  @override
  String get locationUnavailable => 'Location not available';

  @override
  String get locationUnavailableHint =>
      'Waiting for this phone to share its location';

  @override
  String get history => 'History';

  @override
  String get directions => 'Directions';

  @override
  String get timeNow => 'just now';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min ago',
      one: '1 min ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hr ago',
      one: '1 hr ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min',
      one: '1 min',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String unitFeet(String value) {
    return '$value ft';
  }

  @override
  String unitMiles(String value) {
    return '$value mi';
  }

  @override
  String unitMeters(String value) {
    return '$value m';
  }

  @override
  String unitKilometers(String value) {
    return '$value km';
  }

  @override
  String unitMph(String value) {
    return '$value mph';
  }

  @override
  String unitKmh(String value) {
    return '$value km/h';
  }

  @override
  String get editPlace => 'Edit place';

  @override
  String get placeName => 'Place name';

  @override
  String get placeNameHint => 'Home, School, Work…';

  @override
  String get placeAddress => 'Address';

  @override
  String get searchAddressHint => 'Search for an address';

  @override
  String get addressNotFound => 'No address found';

  @override
  String get placeMapHint =>
      'Move the map to put the pin in the centre of the place.';

  @override
  String get placeRadius => 'Radius';

  @override
  String get validationPlaceNameRequired => 'Enter a name for the place';

  @override
  String get validationPlaceLocationRequired =>
      'Choose where the place is on the map';

  @override
  String get placeAlertsHeader => 'Place alerts';

  @override
  String get placeAlertsLimitBanner =>
      'Your plan includes alerts for 2 places. Upgrade for unlimited place alerts.';

  @override
  String get placeAlertsNoMembers =>
      'Invite people to your circle to get alerts for them.';

  @override
  String get alertArrives => 'Arrives';

  @override
  String get alertLeaves => 'Leaves';

  @override
  String get deletePlaceTitle => 'Delete place?';

  @override
  String deletePlaceBody(String place) {
    return '$place and its alerts will be removed for everyone in the circle.';
  }

  @override
  String historyTitle(String name) {
    return '$name\'s history';
  }

  @override
  String historyLimitNote(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Your plan shows $days days of history.',
      one: 'Your plan shows 1 day of history.',
    );
    return '$_temp0';
  }

  @override
  String get historyEmptyTitle => 'No history for this day';

  @override
  String get historyEmptyBody =>
      'Places and trips appear here once location is shared.';

  @override
  String tripSummary(String distance, String duration) {
    return 'Trip · $distance · $duration';
  }

  @override
  String topSpeed(String speed) {
    return 'Top speed $speed';
  }

  @override
  String get drivingTitle => 'Driving';

  @override
  String get drivingThisWeek => 'Last 7 days';

  @override
  String get drivesLabel => 'Drives';

  @override
  String get distanceLabel => 'Distance';

  @override
  String get topSpeedLabel => 'Top speed';

  @override
  String get recentDrives => 'Recent drives';

  @override
  String get drivesEmptyTitle => 'No drives yet';

  @override
  String get drivesEmptyBody =>
      'Drives are detected automatically when drive detection is on.';

  @override
  String driveTitle(String distance, String duration) {
    return '$distance · $duration';
  }

  @override
  String get driveDetectionOffBanner => 'Drive detection is off on this phone.';

  @override
  String get driverReportsTitle => 'Driver reports';

  @override
  String get driverReportsBody =>
      'Hard braking, rapid acceleration and phone use while driving.';

  @override
  String get driverReportsLimited =>
      'Detailed driving events need motion sensors that this version doesn\'t read yet.';

  @override
  String get safetyTitle => 'Safety';

  @override
  String get sosCardTitle => 'SOS help alert';

  @override
  String get sosCardBody =>
      'Alert your circle and emergency contacts with your location.';

  @override
  String get safetyFeatures => 'Safety features';

  @override
  String get emergencyContacts => 'Emergency contacts';

  @override
  String emergencyContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contacts',
      one: '1 contact',
      zero: 'None added',
    );
    return '$_temp0';
  }

  @override
  String get crashDetection => 'Crash detection';

  @override
  String get crashDetectionBody => 'Get help automatically after a car crash.';

  @override
  String get crashDetectionUnavailable =>
      'Needs motion sensors that this version doesn\'t read yet.';

  @override
  String get driveDetection => 'Drive detection';

  @override
  String get driveDetectionBody =>
      'Detect drives on this phone to build driving summaries.';

  @override
  String get sosHoldTitle => 'Hold to send SOS';

  @override
  String get sosHoldBody =>
      'Your circle and emergency contacts will get your location.';

  @override
  String get sosCountdownTitle => 'Sending SOS';

  @override
  String get sosCountdownBody => 'Cancel now if this was a mistake.';

  @override
  String get sosSentTitle => 'SOS sent';

  @override
  String get sosSentBody => 'Your circle has been alerted with your location.';

  @override
  String get sosSendNow => 'Send now';

  @override
  String get sosImSafe => 'I\'m safe';

  @override
  String sosContactsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emergency contacts will get a text.',
      one: '1 emergency contact will get a text.',
      zero: 'Add emergency contacts in Safety to text them too.',
    );
    return '$_temp0';
  }

  @override
  String sosSms(String name, String link) {
    return '$name sent an SOS from Bruci. Location: $link';
  }

  @override
  String sosSmsNoLocation(String name) {
    return '$name sent an SOS from Bruci. Their location isn\'t available.';
  }

  @override
  String get emergencyContactsBody =>
      'These people get a text with your location when you send an SOS.';

  @override
  String get contactsEmptyTitle => 'No emergency contacts';

  @override
  String get contactsEmptyBody =>
      'Add someone outside your circle who should hear from you in an emergency.';

  @override
  String get addContact => 'Add contact';

  @override
  String get editContact => 'Edit contact';

  @override
  String get contactName => 'Name';

  @override
  String get contactPhone => 'Phone number';

  @override
  String get validationNameRequired => 'Enter a name';

  @override
  String get validationPhoneInvalid => 'Enter a valid phone number';

  @override
  String get deleteContactTitle => 'Remove this contact?';

  @override
  String get membershipTitle => 'Membership';

  @override
  String get currentPlan => 'Current plan:';

  @override
  String get tierFree => 'Free';

  @override
  String get tierSilver => 'Silver';

  @override
  String get tierGold => 'Gold';

  @override
  String get tierPlatinum => 'Platinum';

  @override
  String get featureUnlimitedPlaceAlerts => 'Unlimited place alerts';

  @override
  String featurePlaceAlertsLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alerts for $count places',
      one: 'Alerts for 1 place',
    );
    return '$_temp0';
  }

  @override
  String featureHistoryDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days of location history',
      one: '1 day of location history',
    );
    return '$_temp0';
  }

  @override
  String get featureCrashDetection => 'Crash detection';

  @override
  String get featureDriverReports => 'Driver reports';

  @override
  String get featureSos => 'SOS help alert';

  @override
  String get planIncluded => 'Included in your plan';

  @override
  String upgradeTo(String plan) {
    return 'Upgrade to $plan';
  }

  @override
  String get purchaseTitle => 'Subscriptions';

  @override
  String get membershipNote =>
      'Plan features are listed for comparison. Prices are shown by the store at purchase.';

  @override
  String circleSettingsHeader(String circle) {
    return 'Circle settings · $circle';
  }

  @override
  String get universalSettingsHeader => 'Universal settings';

  @override
  String get circleManagement => 'Circle management';

  @override
  String get smartNotifications => 'Smart notifications';

  @override
  String get locationSharing => 'Location sharing';

  @override
  String get account => 'Account';

  @override
  String get distanceUnits => 'Distance units';

  @override
  String get unitsAutomatic => 'Automatic';

  @override
  String get unitsImperial => 'Miles';

  @override
  String get unitsMetric => 'Kilometers';

  @override
  String get privacySecurity => 'Privacy & security';

  @override
  String get about => 'About';

  @override
  String get signOut => 'Log out';

  @override
  String get signOutConfirmTitle => 'Log out?';

  @override
  String get signOutConfirmBody =>
      'Your circle will keep seeing your last location until you sign in again.';

  @override
  String get accountDetails => 'Account details';

  @override
  String get email => 'Email';

  @override
  String get signInMethod => 'Sign-in method';

  @override
  String get providerGoogle => 'Google';

  @override
  String get providerApple => 'Apple';

  @override
  String get providerUnknown => 'Unknown';

  @override
  String get savedConfirmation => 'Saved';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'You\'ll leave all your circles and your data will be erased. This can\'t be undone.';

  @override
  String get circleName => 'Circle name';

  @override
  String get renameCircle => 'Rename circle';

  @override
  String membersHeader(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get adminLabel => 'Admin';

  @override
  String get makeAdmin => 'Make admin';

  @override
  String get removeAdmin => 'Remove admin status';

  @override
  String get removeFromCircle => 'Remove from circle';

  @override
  String removeMemberTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeMemberBody =>
      'They\'ll stop seeing this circle and you\'ll stop seeing their location.';

  @override
  String get leaveCircle => 'Leave circle';

  @override
  String leaveCircleTitle(String circle) {
    return 'Leave $circle?';
  }

  @override
  String get leaveCircleBody =>
      'You\'ll stop sharing your location with this circle.';

  @override
  String get locationSharingBody =>
      'Choose which circles can see your location. When sharing is off, the circle sees that your location is paused.';

  @override
  String get sharingOn => 'Sharing your location';

  @override
  String get sharingOff => 'Location paused';

  @override
  String get alertsOn => 'Alerts on';

  @override
  String get alertsOff => 'Alerts off';

  @override
  String get otherAlertsHeader => 'Other alerts';

  @override
  String get lowBatteryAlerts => 'Low battery';

  @override
  String get lowBatteryAlertsBody =>
      'When someone\'s phone battery drops to 10%';

  @override
  String get checkInAlerts => 'Check-ins';

  @override
  String get checkInAlertsBody => 'When someone checks in';

  @override
  String get sosAlerts => 'SOS alerts';

  @override
  String get sosAlertsBody => 'When someone sends or cancels an SOS';

  @override
  String get permissionsHeader => 'Permissions';

  @override
  String get locationPermission => 'Location';

  @override
  String get notificationPermission => 'Notifications';

  @override
  String get notificationPermissionBody => 'Tap to allow notifications';

  @override
  String get permissionAlways => 'Always';

  @override
  String get permissionWhileInUse => 'While using the app';

  @override
  String get permissionDenied => 'Not allowed';

  @override
  String get permissionServiceOff => 'Location services are off';

  @override
  String get dataHeader => 'Your data';

  @override
  String get privacyBody =>
      'Your location is shared only with circles you belong to and only while sharing is on. Location history is kept per circle. Deleting your account erases your profile and removes you from every circle.';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get mapDataSource => 'Map data';

  @override
  String get sessionExpiredTitle => 'Signed out';

  @override
  String notifArrived(String name, String place) {
    return '$name arrived at $place';
  }

  @override
  String notifLeft(String name, String place) {
    return '$name left $place';
  }

  @override
  String notifCheckIn(String name) {
    return '$name checked in';
  }

  @override
  String get notifCheckInNoAddress => 'Open Bruci to see where';

  @override
  String notifSos(String name) {
    return '$name sent an SOS';
  }

  @override
  String get notifSosBody => 'Open Bruci to see their location';

  @override
  String notifSosCancelled(String name) {
    return '$name is safe and cancelled the SOS';
  }

  @override
  String notifLowBattery(String name) {
    return '$name\'s battery is low';
  }

  @override
  String notifLowBatteryBody(int level) {
    return 'Battery at $level%';
  }

  @override
  String notifJoined(String name, String circle) {
    return '$name joined $circle';
  }

  @override
  String notifCircleBody(String circle) {
    return '$circle';
  }

  @override
  String get channelPlaceAlerts => 'Place alerts';

  @override
  String get channelSafety => 'Safety alerts';

  @override
  String get channelBattery => 'Battery alerts';

  @override
  String get channelCheckIns => 'Check-ins and circle updates';

  @override
  String get backgroundNotificationTitle => 'Bruci is sharing your location';

  @override
  String get backgroundNotificationText => 'Your circle can see where you are.';

  @override
  String get errorNetwork =>
      'No internet connection. Try again when you\'re back online.';

  @override
  String get errorPermissionDenied => 'You don\'t have permission to do that.';

  @override
  String get errorNotFound => 'We couldn\'t find that.';

  @override
  String get errorInvalidInviteCode =>
      'That code isn\'t valid. Check it and try again.';

  @override
  String get errorExpiredInviteCode =>
      'That code has expired. Ask for a new one.';

  @override
  String get errorAlreadyMember => 'You\'re already in this circle.';

  @override
  String get errorAuthCancelled => 'Sign-in was cancelled.';

  @override
  String get errorAuthFailed => 'We couldn\'t sign you in. Try again.';

  @override
  String get errorAuthProviderUnsupported =>
      'This sign-in method isn\'t available on this device.';

  @override
  String get errorAccountDisabled => 'This account has been disabled.';

  @override
  String get errorSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String get errorRequiresRecentLogin =>
      'For your security, sign in again and retry.';

  @override
  String get errorBackendUnavailable =>
      'Sign-in isn\'t available: the cloud service for this build isn\'t configured.';

  @override
  String get errorPurchaseUnavailable =>
      'Subscriptions aren\'t available in this version yet.';

  @override
  String get errorPlaceAlertLimit =>
      'Your plan includes alerts for 2 places. Turn off alerts for another place or upgrade.';

  @override
  String get errorNotAdmin => 'Only circle admins can do that.';

  @override
  String get errorLastAdmin => 'Make someone else an admin before you leave.';

  @override
  String get errorLocationServicesDisabled =>
      'Location services are turned off on this device.';

  @override
  String get errorLocationPermissionDenied =>
      'Location permission is needed to share your location.';

  @override
  String get errorUnknown => 'Something went wrong. Try again.';
}
