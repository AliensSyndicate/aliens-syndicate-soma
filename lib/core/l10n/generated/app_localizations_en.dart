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
      'See your group on one private map, in real time.';

  @override
  String get welcomeSlide2Title => 'Know when they get there';

  @override
  String get welcomeSlide2Body =>
      'Get an alert when someone arrives at or leaves a saved place.';

  @override
  String get welcomeSlide3Title => 'Let them know you are okay';

  @override
  String get welcomeSlide3Body =>
      'Check in with one tap so your group knows you are okay.';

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
      'Your group will see this name on the map.';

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
      'A photo makes it easy for your group to spot you on the map.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromLibrary => 'Choose from library';

  @override
  String get createGroupTitle => 'Name your group';

  @override
  String get createGroupSubtitle =>
      'For example: Family, Friends or Roommates.';

  @override
  String get groupNameHint => 'Group name';

  @override
  String get validationGroupNameRequired => 'Enter a name for the group';

  @override
  String get permissionLocationTitle => 'Allow location access';

  @override
  String get permissionLocationBody =>
      'For this feature to work properly, please allow full (\"Always\") access to your location so your group can see where you are and get alerts even when the app is closed.';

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
  String get checkInSent => 'Check-in sent to your group';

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
  String get groupsTitle => 'Your groups';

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
  String get createGroup => 'Create a group';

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
      'Invite people to your group to get alerts for them.';

  @override
  String get alertArrives => 'Arrives';

  @override
  String get alertLeaves => 'Leaves';

  @override
  String get deletePlaceTitle => 'Delete place?';

  @override
  String deletePlaceBody(String place) {
    return '$place and its alerts will be removed for everyone in the group.';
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
  String groupSettingsHeader(String group) {
    return 'Group settings · $group';
  }

  @override
  String get universalSettingsHeader => 'Universal settings';

  @override
  String get groupManagement => 'Group management';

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
      'Your group will keep seeing your last location until you sign in again.';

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
      'You\'ll leave all your groups and your data will be erased. This can\'t be undone.';

  @override
  String get groupName => 'Group name';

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
  String get leaveGroup => 'Leave group';

  @override
  String leaveGroupTitle(String group) {
    return 'Leave $group?';
  }

  @override
  String get leaveGroupBody =>
      'You\'ll stop sharing your location with this group.';

  @override
  String get locationSharingBody =>
      'Choose which groups can see your location. When sharing is off, the group sees that your location is paused.';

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
      'Your location is shared only with groups you belong to and only while sharing is on. Location history is kept per group. Deleting your account erases your profile and removes you from every group.';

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
  String notifJoined(String name, String group) {
    return '$name joined $group';
  }

  @override
  String notifGroupBody(String group) {
    return '$group';
  }

  @override
  String get channelPlaceAlerts => 'Place alerts';

  @override
  String get channelBattery => 'Battery alerts';

  @override
  String get channelCheckIns => 'Check-ins and group updates';

  @override
  String get backgroundNotificationTitle => 'Bruci is sharing your location';

  @override
  String get backgroundNotificationText => 'Your group can see where you are.';

  @override
  String get errorNetwork =>
      'No internet connection. Try again when you\'re back online.';

  @override
  String get errorPermissionDenied => 'You don\'t have permission to do that.';

  @override
  String get errorNotFound => 'We couldn\'t find that.';

  @override
  String get errorAlreadyMember => 'You\'re already in this group.';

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
  String get groupsEmptyTitle => 'You are not in any group yet';

  @override
  String get groupsEmptyBody =>
      'Create a group. Then you can add members from your connections.';

  @override
  String get groupDetailTitle => 'Group';

  @override
  String get groupEditTitle => 'Edit group';

  @override
  String get groupDescription => 'Description';

  @override
  String get groupDescriptionHint => 'What is this group about? (optional)';

  @override
  String get groupLocationHeader => 'Location';

  @override
  String get groupShareLocation => 'Share my location';

  @override
  String get groupShareLocationBody =>
      'Applies to this group only. When off, the group sees that your location is paused.';

  @override
  String get groupAddPeople => 'Add members';

  @override
  String get groupAddConnectionsOnly =>
      'Only your connections can be added to a group. To add someone new, connect with them first. Members you add start with location sharing off.';

  @override
  String get groupAddNoConnectionsTitle => 'No connections yet';

  @override
  String get groupAddNoConnectionsBody =>
      'Only your connections can be added to a group. Connect with someone first, then add them here.';

  @override
  String get groupAddAction => 'Add';

  @override
  String get groupAddAlreadyIn => 'Already in the group';

  @override
  String groupMemberAdded(String name) {
    return '$name was added to the group';
  }

  @override
  String get errorNotConnected =>
      'You can only add people you are connected with.';

  @override
  String get groupAddDescription => 'Add a description';

  @override
  String get groupShareLocationShort => 'Share in this group';

  @override
  String get groupAddPeopleSub => 'members';

  @override
  String get groupYou => 'You';

  @override
  String get groupRemoveMember => 'Remove member';

  @override
  String groupRemoveTitle(String name) {
    return 'Remove $name from the group?';
  }

  @override
  String get groupRemoveBody =>
      'They leave the group right away and stop seeing everyone\'s location.';

  @override
  String get groupRemoveAction => 'Remove';

  @override
  String groupMemberRemoved(String name) {
    return '$name was removed from the group';
  }

  @override
  String get groupRemoveHint =>
      'Any member can remove another. The person leaves the group right away.';

  @override
  String get groupRemoveNoMembersTitle => 'No one else in the group';

  @override
  String get groupRemoveNoMembersBody =>
      'You are the only member, so there is no one to remove. To close the group, leave it.';

  @override
  String get groupLeaveLastBody =>
      'You are the last member: the group and everything in it will be deleted.';

  @override
  String errorGroupFull(int max) {
    return 'This group is full: it holds up to $max members.';
  }

  @override
  String get groupCreateTitle => 'New group';

  @override
  String get groupCreateNoConnections =>
      'You can create the group now and add members later, once you have connections.';

  @override
  String groupCreateWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create with $count members',
      one: 'Create with 1 member',
    );
    return '$_temp0';
  }

  @override
  String get groupCreateWithoutMembers => 'Create without members';

  @override
  String get connectionsTabFollowing => 'Following';

  @override
  String get connectionsTabFollowers => 'Followers';

  @override
  String get connectionsSearchHint => 'Search by name or code';

  @override
  String get connectionsScan => 'Scan QR Code';

  @override
  String get connectionsMyQr => 'My QR Code';

  @override
  String get connectionsFollow => 'Follow';

  @override
  String get connectionsFollowBack => 'Follow back';

  @override
  String get connectionsRequested => 'Requested';

  @override
  String get connectionsCancelRequest => 'Cancel';

  @override
  String get connectionsUnfollow => 'Unfollow';

  @override
  String get connectionsRemove => 'Remove';

  @override
  String get connectionsRemoveFollower => 'Remove follower';

  @override
  String get connectionsAccept => 'Accept';

  @override
  String get connectionsReject => 'Decline';

  @override
  String get connectionsRejected => 'Request declined.';

  @override
  String get connectionsMutual => 'Mutual connection';

  @override
  String get connectionsFollowedBy => 'Follows you';

  @override
  String get connectionsIncomingRequest => 'Incoming request';

  @override
  String get connectionsPendingRequests => 'Pending requests';

  @override
  String get connectionsFollowingEmptyTitle =>
      'You\'re not following anyone yet';

  @override
  String get connectionsFollowingEmptyBody =>
      'Find people by name, code, or QR Code.';

  @override
  String get connectionsFollowersEmptyTitle => 'No followers yet';

  @override
  String get connectionsFollowersEmptyBody =>
      'Share your QR Code to start connecting.';

  @override
  String get connectionsNoResultsTitle => 'No people found';

  @override
  String get connectionsNoResultsBody => 'Try another name or Bruci code.';

  @override
  String get connectionsLoadErrorTitle => 'Couldn\'t load connections';

  @override
  String get connectionsLoadErrorBody => 'Check your connection and try again.';

  @override
  String get connectionsActionError =>
      'Couldn\'t update this connection. Try again.';

  @override
  String get connectionsLoadMore => 'Load more';

  @override
  String get connectionsRetry => 'Try again';

  @override
  String get connectionsCameraErrorTitle => 'Camera unavailable';

  @override
  String get connectionsCameraErrorBody =>
      'Allow camera access in settings to scan QR Codes.';

  @override
  String get connectionsInvalidQr =>
      'This isn\'t a valid Bruci code. Scan another QR Code.';

  @override
  String get connectionsScanBody => 'Point the camera at a Bruci QR Code.';

  @override
  String get connectionsQrBody =>
      'Show this QR Code so people can find your profile.';

  @override
  String get connectionsQrUnavailableTitle => 'Code unavailable';

  @override
  String get connectionsQrUnavailableBody =>
      'Connect to the internet and try again.';

  @override
  String get connectionsCopyCode => 'Copy code';

  @override
  String get connectionsCodeCopied => 'Code copied.';

  @override
  String get connectionsShareCode => 'Share';

  @override
  String connectionsShareText(String code) {
    return 'Connect with me on Bruci using code $code';
  }

  @override
  String get connectionsUserFallbackName => 'User';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptyBody => 'Your notifications will appear here.';

  @override
  String get welcomeTagline =>
      'Is always sniffing out people, pets, belongings, and everything that matters to you.';

  @override
  String get authOrDivider => 'or';

  @override
  String get emailHint => 'Email';

  @override
  String get passwordHint => 'Password';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get validationInvalidEmail => 'Enter a valid email address';

  @override
  String get validationPasswordTooShort =>
      'Password must be at least 6 characters';

  @override
  String get welcomeTermsPrefix => 'By continuing, you agree to our ';

  @override
  String get welcomeTermsAnd => ' and ';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get errorInvalidEmail => 'The email address is not valid.';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password.';

  @override
  String get errorEmailAlreadyInUse =>
      'This email is already registered. Try signing in instead.';

  @override
  String get errorWeakPassword =>
      'Choose a stronger password with at least 8 characters.';

  @override
  String get errorTooManyRequests =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get orTryWithEmail => 'Or try with your email';

  @override
  String get orTryWithEmailPrefix => 'Or try with your ';

  @override
  String get orTryWithEmailHighlight => 'email';

  @override
  String get emailAuthTitle => 'Email';

  @override
  String get emailAuthSignInTab => 'Sign in';

  @override
  String get emailAuthSignUpTab => 'Create account';

  @override
  String get emailPlaceholder => 'name@example.com';

  @override
  String get confirmPasswordHint => 'Confirm password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get passwordResetSent =>
      'We sent a password reset link to your email.';

  @override
  String get passwordRuleMinLength => 'At least 8 characters';

  @override
  String get passwordRuleUppercase => 'At least one uppercase letter';

  @override
  String get passwordRuleLowercase => 'At least one lowercase letter';

  @override
  String get passwordRuleNumber => 'At least one number';

  @override
  String get validationPasswordRequirements =>
      'Password must meet all requirements above';

  @override
  String get validationPasswordMismatch => 'Passwords do not match';

  @override
  String get validationAcceptTerms =>
      'Accept the Terms of Use and Privacy Policy to continue';

  @override
  String get emailAuthSignInAction => 'Sign in';

  @override
  String get emailAuthCreateAccount => 'Create account';

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String verifyEmailBody(String email) {
    return 'We sent a verification link to $email. Open the link in your inbox, then tap below to continue.';
  }

  @override
  String get verifyEmailCheckAction => 'I\'ve verified my email';

  @override
  String get verifyEmailResend => 'Resend verification email';

  @override
  String verifyEmailResendCooldown(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get verifyEmailResent =>
      'Verification email sent again. Check your inbox and spam folder.';

  @override
  String get verifyEmailNotYet =>
      'Your email is not verified yet. Open the link we sent and try again.';

  @override
  String get verifyEmailUseAnother => 'Use another account';

  @override
  String get placeCategory => 'Category';

  @override
  String get placeCategoryHome => 'Home';

  @override
  String get placeCategorySchool => 'School';

  @override
  String get placeCategoryWork => 'Work';

  @override
  String get placeCategoryGym => 'Gym';

  @override
  String get placeCategoryCollege => 'College';

  @override
  String get placeCategoryOther => 'Other';

  @override
  String get placeScheduleHeader => 'Days & schedule (optional)';

  @override
  String get placeScheduleToggle => 'Limit days and hours';

  @override
  String get placeScheduleStart => 'Start';

  @override
  String get placeScheduleEnd => 'End';

  @override
  String get placeScheduleAlways => 'Every day, all day';

  @override
  String get placeMemberNotSharing => 'Location paused';

  @override
  String get mapTypeAutomatic => 'Automatic';

  @override
  String get tempPinTitle => 'Selected location';

  @override
  String get tempPinSavePlace => 'Save place';

  @override
  String get tempPinRoute => 'Route';

  @override
  String routeStaleWarning(String time) {
    return 'This position is out of date (updated $time). The route goes to the last known location.';
  }

  @override
  String get searchAddressesSection => 'Addresses and places';

  @override
  String get locationNotShared => 'Location not shared';

  @override
  String lastUpdateAt(String time) {
    return 'Last update $time';
  }

  @override
  String get locationPrivacyTitle => 'Who sees my location';

  @override
  String get locationPrivacyBody =>
      'Choose, person by person, what each connection sees. This applies even when you are in the same group.';

  @override
  String get sharingLevelExact => 'Exact';

  @override
  String get sharingLevelApproximate => 'Approximate';

  @override
  String get sharingLevelNone => 'Don\'t share';

  @override
  String get sharingLevelApproximateHint =>
      'Shows only the area (about 1 km), with no address or place.';

  @override
  String get sharingDefaultLevel => 'Everyone else';

  @override
  String get sharingTemporaryHeader => 'Share for a while';

  @override
  String get sharingTemporaryBody =>
      'Turns sharing on in all your groups and returns to what it was when time is up.';

  @override
  String get sharingFor1h => 'Share for 1 hour';

  @override
  String get sharingFor8h => 'Share for 8 hours';

  @override
  String get sharingStopNow => 'Stop now';

  @override
  String sharingTemporaryUntil(String time) {
    return 'Sharing until $time';
  }

  @override
  String get sharingConnectionsHeader => 'Connections';

  @override
  String get locationPrivacyEmpty => 'You have no connections yet.';

  @override
  String get errorInviteInvalid => 'This invite link isn\'t valid.';

  @override
  String get errorInviteExpired =>
      'This invite link has expired. Ask for a new one.';

  @override
  String get errorInviteRevoked => 'This invite link was cancelled.';

  @override
  String get errorGroupUnavailable => 'This group isn\'t available right now.';

  @override
  String get errorRequestRejected =>
      'Your request was declined. Try again later.';

  @override
  String get inviteByLink => 'Invite by link';

  @override
  String get inviteByLinkBody =>
      'Anyone with the link can ask to join. A member must approve before they get in.';

  @override
  String get inviteCreateLink => 'Create link';

  @override
  String get inviteLinkReady => 'Link ready';

  @override
  String get inviteLinkOnce =>
      'Copy or share it now: for your safety it is shown only once.';

  @override
  String get inviteLinkCopied => 'Link copied';

  @override
  String inviteShareText(String link) {
    return 'Join my group on Bruci: $link';
  }

  @override
  String get inviteActiveHeader => 'Active links';

  @override
  String inviteExpiresAt(String date) {
    return 'Expires $date';
  }

  @override
  String get inviteRevoke => 'Revoke';

  @override
  String get inviteRevoked => 'Link revoked';

  @override
  String get inviteExpired => 'Expired';

  @override
  String get joinRequestsHeader => 'Requests to join';

  @override
  String get joinRequestApprove => 'Approve';

  @override
  String get joinRequestReject => 'Decline';

  @override
  String joinRequestApproved(String name) {
    return '$name joined the group';
  }

  @override
  String get joinRequestRejected => 'Request declined';

  @override
  String get joinWithInvite => 'Join with an invite';

  @override
  String get joinPasteHint => 'Paste the invite link';

  @override
  String get joinScanQr => 'Scan QR code';

  @override
  String get joinCheck => 'Check invite';

  @override
  String joinPreviewMembers(int count, String inviter) {
    return '$count members · invited by $inviter';
  }

  @override
  String get joinAsk => 'Ask to join';

  @override
  String get joinSent => 'Request sent. A member needs to approve it.';

  @override
  String get joinPending => 'Waiting for approval';

  @override
  String get joinCancelRequest => 'Cancel request';

  @override
  String get joinAlreadyMember => 'You are already in this group.';

  @override
  String get joinGroupFull => 'This group is full right now.';

  @override
  String get joinNoSharingNote => 'You will share nothing until you choose to.';

  @override
  String get placeVisibilityHeader => 'Visible to';

  @override
  String get placeVisibilityOnlyMe => 'Only me';

  @override
  String placeVisibilityShared(int count) {
    return 'Shared with $count group(s)';
  }

  @override
  String placeSharedWith(String groups) {
    return 'Shared with $groups';
  }

  @override
  String get myPlaces => 'My places';

  @override
  String get myPlacesHeader => 'Your places';

  @override
  String get myPlacesEmpty =>
      'You have no saved places. They stay private until you share them.';

  @override
  String placesSharedWithMeHeader(String group) {
    return 'Shared in $group';
  }

  @override
  String get channelRequests => 'Requests';

  @override
  String get arrivedSafe => 'I arrived safely';

  @override
  String get arrivedSafeSent => 'Your groups were notified';

  @override
  String get errorNotGroupAdmin =>
      'Only the person who pays for this Plus group can do that.';

  @override
  String get errorPurchaseFailed =>
      'The purchase could not be completed. Please try again.';

  @override
  String get errorBillingUnavailable =>
      'Purchases are not available right now.';

  @override
  String get plusTitle => 'Plus group';

  @override
  String get plusMakeTitle => 'Make this a Plus group';

  @override
  String get plusUpgradeTitle => 'Upgrade this group';

  @override
  String get plusDefaultName => 'Family group';

  @override
  String get plusCommonGroupBody =>
      'A common group is free and has no administrator. A Plus group has one payer who manages the members.';

  @override
  String get plusPayerNote =>
      'You become the only administrator: you add and remove members. Anyone can leave on their own. The plan covers everyone in the group.';

  @override
  String get plusBenefitAdmin =>
      'One administrator manages who is in the group';

  @override
  String get plusBenefitLink =>
      'Invite links add people straight away, with no approval step';

  @override
  String plusTierPeople(int count) {
    return 'Up to $count people';
  }

  @override
  String plusPricePerMonth(String price) {
    return '$price per month';
  }

  @override
  String get plusSubscribe => 'Subscribe';

  @override
  String get plusConfirming => 'Confirming your purchase…';

  @override
  String get plusConfirmed => 'Done! Your group is now Plus.';

  @override
  String get plusPending =>
      'Purchase made. It is still being confirmed and the group will update by itself in a moment.';

  @override
  String get plusRestore => 'Restore purchases';

  @override
  String get plusRestored => 'Purchases restored';

  @override
  String get plusManage => 'Manage subscription';

  @override
  String get plusUnavailable =>
      'Purchases are not available in this version of the app.';

  @override
  String get plusNoLargerPlan =>
      'This group is already on the largest plan (100 people).';

  @override
  String get plusAskPayer =>
      'Only the person who pays for this group can add people or change the plan. Ask them.';

  @override
  String plusGroupSummary(int count, String date) {
    return 'Up to $count people · paid until $date';
  }

  @override
  String plusBillingIssue(String date) {
    return 'We could not renew the subscription. The group stays active until $date; after that it is hidden and later deleted.';
  }

  @override
  String plusCancelledUntil(String date) {
    return 'Subscription cancelled. The group stays active until $date.';
  }

  @override
  String get groupCreatePlus => 'Plus group';

  @override
  String get groupCreatePlusBody =>
      'Paid. You administer it and pick how many people it holds.';

  @override
  String get groupCreatePlusFailed =>
      'The group was created as a common group because the purchase was not completed. You can make it Plus later, from the group page.';

  @override
  String get subscriptionsTitle => 'Plus subscriptions';

  @override
  String get subscriptionsEmpty => 'You don\'t pay for any Plus group.';

  @override
  String subscriptionActive(int count, String date) {
    return 'Active · up to $count people · paid until $date';
  }

  @override
  String subscriptionInactive(String date) {
    return 'Hidden until payment is fixed. Deleted on $date if nothing changes.';
  }

  @override
  String get subscriptionDeleted => 'Deleted';

  @override
  String get subscriptionUnnamed => 'Plus group';

  @override
  String joinJoined(String group) {
    return 'You joined $group';
  }

  @override
  String get joinAutoNote =>
      'This is a Plus group: the link adds you straight away.';

  @override
  String get historyPlusTitle => 'History is a Plus feature';

  @override
  String get historyPlusBody =>
      'Plus groups keep the last 30 days of location history and show travel reports. Older points are deleted automatically.';

  @override
  String get historyPlusAction => 'See Plus options';

  @override
  String get historyUnavailable =>
      'History is not available for this person. They do not share their exact location with you.';

  @override
  String get historyRetentionNote =>
      'History keeps up to 30 days. Gaps mean the phone had no signal or sharing was paused.';

  @override
  String historyDaySummary(String distance, String moving, int places) {
    return '$distance traveled · $moving moving · $places saved places';
  }

  @override
  String get historyPeriodButton => 'Summary of the last days';

  @override
  String get historyPeriodTitle => 'Travel report';

  @override
  String historyPeriodDays(int days) {
    return 'Last $days days';
  }

  @override
  String get historyReportDistance => 'Distance';

  @override
  String get historyReportMoving => 'Time moving';

  @override
  String get historyReportStill => 'Time stopped';

  @override
  String get historyReportTrips => 'Trips';

  @override
  String get historyReportTopSpeed => 'Top speed';

  @override
  String get historyReportPlaces => 'Saved places visited';

  @override
  String historyReportOtherStops(int count) {
    return 'Other stops: $count';
  }

  @override
  String historyReportVisits(int count, String duration) {
    return '$count visits · $duration';
  }

  @override
  String get historyReportEmpty => 'Nothing recorded in this period.';

  @override
  String get historyReportDisclaimer =>
      'Based only on what was recorded; it may not show everything.';

  @override
  String get historyDeleteMine => 'Delete my history';

  @override
  String get historyDeleteBody =>
      'This deletes all your recorded history in this group. It cannot be undone.';

  @override
  String get historyDeleted => 'History deleted';

  @override
  String get errorTripNeedsSharing =>
      'Turn on location sharing in a Plus group to use Destination mode.';

  @override
  String notifDestDeparted(String name, String place) {
    return '$name left for $place';
  }

  @override
  String notifDestArrived(String name, String place) {
    return '$name arrived at $place';
  }

  @override
  String notifDestEnded(String name, String place) {
    return '$name ended the trip to $place';
  }

  @override
  String get tripTitle => 'Destination mode';

  @override
  String get tripIntro =>
      'Pick where you are going. People in the Plus groups you choose are told when you leave and when you arrive. It only uses your location while it is on, and you can end it anytime.';

  @override
  String get tripDestination => 'Destination';

  @override
  String get tripPickPlace => 'Saved place';

  @override
  String get tripSearchHint => 'Search an address';

  @override
  String get tripNoResults => 'No address found.';

  @override
  String get tripNotify => 'Who is told';

  @override
  String get tripStart => 'Start trip';

  @override
  String get tripEnd => 'End trip';

  @override
  String get tripStarted => 'Trip started';

  @override
  String get tripEnded => 'Trip ended';

  @override
  String tripActiveTitle(String place) {
    return 'Heading to $place';
  }

  @override
  String get tripActiveWaiting =>
      'Waiting for you to leave. People are told when you do.';

  @override
  String get tripActiveMoving => 'On the way. People are told when you arrive.';

  @override
  String get tripNoEligible =>
      'Destination mode needs a Plus group with your location sharing on.';

  @override
  String get tripNote =>
      'Arrival is detected from your location and may be late or miss if the signal is poor. It is not an emergency alert.';

  @override
  String get tripOpen => 'Destination mode';

  @override
  String tripOpenActive(String place) {
    return 'On a trip to $place';
  }

  @override
  String get followAsk => 'Follow trip';

  @override
  String get followRequested => 'Request sent · cancel';

  @override
  String get followFollowing => 'Following · stop';

  @override
  String followSent(String name) {
    return 'Request sent to $name. They have to accept.';
  }

  @override
  String get followSectionTitle => 'Following my trip';

  @override
  String followIncoming(String name) {
    return '$name wants to follow your trip';
  }

  @override
  String get followIncomingBody =>
      'If you accept, they see your exact location for 4 hours, even if you restricted them. You can stop it anytime.';

  @override
  String get followAccept => 'Accept';

  @override
  String get followDecline => 'Decline';

  @override
  String followGranted(String name, String time) {
    return '$name is following you until $time';
  }

  @override
  String get followStop => 'Stop';

  @override
  String get followEnded => 'Following ended';

  @override
  String get followAccepted => 'Accepted for 4 hours';

  @override
  String notifDestStopped(String name, String place) {
    return '$name has been stopped for a while on the way to $place';
  }

  @override
  String get scheduleOpen => 'Sharing schedule';

  @override
  String get scheduleIntro =>
      'Share your location with this group only on chosen days and times. Outside them it is turned off. It runs on this phone, so it needs the app to be running to switch at the right time.';

  @override
  String get scheduleToggle => 'Use a schedule';

  @override
  String scheduleStart(String time) {
    return 'From $time';
  }

  @override
  String scheduleEnd(String time) {
    return 'Until $time';
  }

  @override
  String get scheduleOvernight => 'Ends the next day';

  @override
  String get scheduleSave => 'Save schedule';

  @override
  String get scheduleSaved => 'Schedule saved';

  @override
  String get scheduleRemove => 'Remove schedule';

  @override
  String get scheduleRemoved => 'Schedule removed';

  @override
  String get scheduleNeedsPlus =>
      'The schedule is a Plus feature. It is paused while this group is not on an active Plus plan.';

  @override
  String get scheduleSummary => 'Sharing on a schedule';

  @override
  String get leavePlusPayerBody =>
      'If you leave, this Plus group ends: it becomes inactive for everyone now and is deleted on its usual retention schedule. Ownership cannot be transferred. Leaving does NOT cancel your subscription in the store; cancel it there to stop charges.';

  @override
  String get leavePlusPayerManage => 'Manage subscription';

  @override
  String subscriptionEnded(String date) {
    return 'Ended because you left · deleted on $date';
  }

  @override
  String get plusBenefitHistory => '30-day location history and travel reports';

  @override
  String get plusBenefitTrips =>
      'Destination mode, trip follow (with the person\'s consent), delay notice and long-stop notice';

  @override
  String get plusBenefitSchedule =>
      'Recurring sharing schedule by day and time';

  @override
  String notifDestDelayed(String name, String place) {
    return '$name has not arrived at $place yet';
  }

  @override
  String get tripExpectedLabel => 'Expected arrival (optional)';

  @override
  String get tripExpectedNone => 'No estimate';

  @override
  String tripExpectedMinutes(int count) {
    return '$count min';
  }

  @override
  String tripExpectedHours(int count) {
    return '$count h';
  }

  @override
  String get tripExpectedNote =>
      'If you have not arrived by then, the people notified get a neutral notice. It only works while this phone is on.';

  @override
  String tripExpectedAt(String time) {
    return 'Expected by $time';
  }

  @override
  String get searchConnectionsSection => 'Connections';

  @override
  String get searchConnectionNotInGroup => 'Not in this group';

  @override
  String get placePhotoRemove => 'Remove photo';

  @override
  String get placePhotoLabel => 'Place photo';
}
