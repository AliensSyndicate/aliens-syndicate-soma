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
  String get welcomeSlide3Title => 'Let them know you are okay';

  @override
  String get welcomeSlide3Body =>
      'Check in with one tap so your circle knows you are okay.';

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
  String get permissionLocationTitle => 'Allow location access';

  @override
  String get permissionLocationBody =>
      'For this feature to work properly, please allow full (\"Always\") access to your location so your circle can see where you are and get alerts even when the app is closed.';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get permissionLocationDenied =>
      'Location access is off. Enable full access in your device Settings to continue.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get permissionNotificationsTitle => 'Allow notifications';

  @override
  String get permissionNotificationsBody =>
      'To receive arrival, departure, check-in and low-battery alerts, please allow full notification access on your device.';

  @override
  String get allowNotifications => 'Allow notifications';

  @override
  String get permissionNotificationsDenied =>
      'Notifications are off. Enable them in your device Settings to receive alerts.';

  @override
  String get permissionCameraTitle => 'Allow camera access';

  @override
  String get permissionCameraBody =>
      'To use this feature, please allow full access to your device camera.';

  @override
  String get allowCamera => 'Allow camera';

  @override
  String get permissionCameraDenied =>
      'Camera access is off. Enable it in your device Settings to continue.';

  @override
  String get permissionPhotosTitle => 'Allow photo access';

  @override
  String get permissionPhotosBody =>
      'To choose an image from your library, please allow access to your device photos.';

  @override
  String get allowPhotos => 'Allow photos';

  @override
  String get permissionPhotosDenied =>
      'Photo access is off. Enable it in your device Settings to continue.';

  @override
  String get tabHome => 'Home';

  @override
  String get tabLocation => 'Location';

  @override
  String get tabFeed => 'Feed';

  @override
  String get tabGroups => 'Groups';

  @override
  String get tabSearch => 'Search';

  @override
  String get tabConnections => 'Connections';

  @override
  String get tabProfile => 'Profile';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonBody =>
      'This area is being built and will be available in a future update.';

  @override
  String get feedEmptyTitle =>
      'Check-ins from people you follow will appear here';

  @override
  String get feedReact => 'React';

  @override
  String get feedLike => 'Like';

  @override
  String get feedComment => 'Comment';

  @override
  String get feedOpenRastro => 'Open rastro';

  @override
  String get feedRoute => 'Directions';

  @override
  String get feedReactionYou => 'You reacted';

  @override
  String feedReactionYouAndOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You and $count others',
      one: 'You and 1 other',
    );
    return '$_temp0';
  }

  @override
  String feedReactionOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people reacted',
      one: '1 person reacted',
    );
    return '$_temp0';
  }

  @override
  String feedCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String feedDistanceFromYou(String distance) {
    return '$distance away';
  }

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentsEmpty => 'Be the first to comment.';

  @override
  String get commentHint => 'Write a comment...';

  @override
  String get commentReply => 'Reply';

  @override
  String commentReplyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get commentSend => 'Send';

  @override
  String notifCommentReply(String name) {
    return '$name replied to your comment';
  }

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
  String get sheetPeople => 'People';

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
  String get distanceLabel => 'Distance';

  @override
  String get topSpeedLabel => 'Top speed';

  @override
  String get validationNameRequired => 'Enter a name';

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
  String get sharingToastOn => 'Location sharing is on';

  @override
  String get sharingToastOff => 'Location sharing is off';

  @override
  String get sharingOn => 'Location shared';

  @override
  String get sharingOff => 'Location not shared';

  @override
  String get sharingPauseTooltip => 'Pause location sharing';

  @override
  String get sharingResumeTooltip => 'Resume location sharing';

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

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search people or places';

  @override
  String get searchRecents => 'Recents';

  @override
  String get searchEmptyTitle => 'No results';

  @override
  String get searchEmptyBody => 'Try another name or place.';

  @override
  String get rastroTitle => 'Rastro';

  @override
  String get rastroFeedHeaderTitle => 'Check-ins';

  @override
  String get rastroYourSlot => 'Your rastro';

  @override
  String get rastroAddTooltip => 'Create rastro';

  @override
  String get rastroViewOwnOption => 'View my rastro';

  @override
  String get rastroRecordNewOption => 'Record new rastro';

  @override
  String get rastroRecordTitle => 'New rastro';

  @override
  String get rastroRecordHint => 'Silent looping video · 3 to 5 seconds';

  @override
  String get rastroDurationTooShort => 'Record at least 3 seconds.';

  @override
  String get rastroDurationTooLong => 'Video must be at most 5 seconds.';

  @override
  String get rastroHoldToRecord => 'Hold to record (3 to 5 s)';

  @override
  String get rastroStopRecording => 'Stop recording';

  @override
  String get rastroPublish => 'Publish';

  @override
  String get rastroSelectGroupTitle => 'Choose group';

  @override
  String get rastroRetake => 'Retake';

  @override
  String get rastroCompressing => 'Optimizing video...';

  @override
  String get rastroCompressionFailed =>
      'Could not compress the video. Please try again.';

  @override
  String get rastroUploading => 'Uploading rastro...';

  @override
  String get rastroPublished => 'Rastro live for 24h';

  @override
  String get rastroDeleted => 'Rastro deleted';

  @override
  String get rastroDeleteConfirmTitle => 'Delete rastro?';

  @override
  String get rastroDeleteConfirmBody =>
      'It will be removed immediately for the whole group.';

  @override
  String get rastroExpiresBadge => '24h · Muted';

  @override
  String get rastroCameraUnavailable => 'Camera unavailable on this device.';

  @override
  String get rastroSwipeHint => 'Swipe up or down';

  @override
  String get rastroVideoUnavailable => 'Video unavailable right now.';

  @override
  String get rastroOptions => 'Options';
}
