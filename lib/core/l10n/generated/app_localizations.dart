import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Bruci'**
  String get appName;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get actionCreate;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get actionNotNow;

  /// No description provided for @actionOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get actionOk;

  /// No description provided for @actionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get actionRemove;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get actionSkip;

  /// No description provided for @actionSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get actionSubmit;

  /// No description provided for @welcomeSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Stay close to the people who matter'**
  String get welcomeSlide1Title;

  /// No description provided for @welcomeSlide1Body.
  ///
  /// In en, this message translates to:
  /// **'See your group on one private map, in real time.'**
  String get welcomeSlide1Body;

  /// No description provided for @welcomeSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Know when they get there'**
  String get welcomeSlide2Title;

  /// No description provided for @welcomeSlide2Body.
  ///
  /// In en, this message translates to:
  /// **'Get an alert when someone arrives at or leaves a saved place.'**
  String get welcomeSlide2Body;

  /// No description provided for @welcomeSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Let them know you are okay'**
  String get welcomeSlide3Title;

  /// No description provided for @welcomeSlide3Body.
  ///
  /// In en, this message translates to:
  /// **'Check in with one tap so your group knows you are okay.'**
  String get welcomeSlide3Body;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @welcomeTerms.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the Terms of Use and Privacy Policy.'**
  String get welcomeTerms;

  /// No description provided for @onboardingNameTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s your name?'**
  String get onboardingNameTitle;

  /// No description provided for @onboardingNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your group will see this name on the map.'**
  String get onboardingNameSubtitle;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @validationFirstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your first name'**
  String get validationFirstNameRequired;

  /// No description provided for @onboardingPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo'**
  String get onboardingPhotoTitle;

  /// No description provided for @onboardingPhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A photo makes it easy for your group to spot you on the map.'**
  String get onboardingPhotoSubtitle;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get chooseFromLibrary;

  /// No description provided for @createGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your group'**
  String get createGroupTitle;

  /// No description provided for @createGroupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For example: Family, Friends or Roommates.'**
  String get createGroupSubtitle;

  /// No description provided for @groupNameHint.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupNameHint;

  /// No description provided for @validationGroupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the group'**
  String get validationGroupNameRequired;

  /// No description provided for @permissionLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow location access'**
  String get permissionLocationTitle;

  /// No description provided for @permissionLocationBody.
  ///
  /// In en, this message translates to:
  /// **'For this feature to work properly, please allow full (\"Always\") access to your location so your group can see where you are and get alerts even when the app is closed.'**
  String get permissionLocationBody;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @permissionLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access is off. Enable full access in your device Settings to continue.'**
  String get permissionLocationDenied;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @permissionNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get permissionNotificationsTitle;

  /// No description provided for @permissionNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'To receive arrival, departure, check-in and low-battery alerts, please allow full notification access on your device.'**
  String get permissionNotificationsBody;

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allowNotifications;

  /// No description provided for @permissionNotificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Enable them in your device Settings to receive alerts.'**
  String get permissionNotificationsDenied;

  /// No description provided for @permissionCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access'**
  String get permissionCameraTitle;

  /// No description provided for @permissionCameraBody.
  ///
  /// In en, this message translates to:
  /// **'To use this feature, please allow full access to your device camera.'**
  String get permissionCameraBody;

  /// No description provided for @allowCamera.
  ///
  /// In en, this message translates to:
  /// **'Allow camera'**
  String get allowCamera;

  /// No description provided for @permissionCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Enable it in your device Settings to continue.'**
  String get permissionCameraDenied;

  /// No description provided for @permissionPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow photo access'**
  String get permissionPhotosTitle;

  /// No description provided for @permissionPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'To choose an image from your library, please allow access to your device photos.'**
  String get permissionPhotosBody;

  /// No description provided for @allowPhotos.
  ///
  /// In en, this message translates to:
  /// **'Allow photos'**
  String get allowPhotos;

  /// No description provided for @permissionPhotosDenied.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. Enable it in your device Settings to continue.'**
  String get permissionPhotosDenied;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get tabLocation;

  /// No description provided for @tabGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get tabGroups;

  /// No description provided for @tabSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tabSearch;

  /// No description provided for @tabConnections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get tabConnections;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @comingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'This area is being built and will be available in a future update.'**
  String get comingSoonBody;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @mapType.
  ///
  /// In en, this message translates to:
  /// **'Map type'**
  String get mapType;

  /// No description provided for @mapTypeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get mapTypeStandard;

  /// No description provided for @mapTypeSatellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite'**
  String get mapTypeSatellite;

  /// No description provided for @mapAttribution.
  ///
  /// In en, this message translates to:
  /// **'© Mapbox © OpenStreetMap contributors'**
  String get mapAttribution;

  /// No description provided for @recenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter'**
  String get recenter;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkIn;

  /// No description provided for @checkInSent.
  ///
  /// In en, this message translates to:
  /// **'Check-in sent to your group'**
  String get checkInSent;

  /// No description provided for @checkInFailed.
  ///
  /// In en, this message translates to:
  /// **'Your location isn\'t available yet'**
  String get checkInFailed;

  /// No description provided for @sheetPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sheetPeople;

  /// No description provided for @sheetPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get sheetPlaces;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add a new member'**
  String get addMember;

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a new place'**
  String get addPlace;

  /// No description provided for @placesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Save places like home, school or work to get arrival and departure alerts.'**
  String get placesEmptyHint;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get groupsTitle;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersCount(int count);

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get createGroup;

  /// No description provided for @memberYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String memberYou(String name);

  /// No description provided for @atPlace.
  ///
  /// In en, this message translates to:
  /// **'At {place}'**
  String atPlace(String place);

  /// No description provided for @locationCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Near {coordinates}'**
  String locationCoordinates(String coordinates);

  /// No description provided for @sinceTime.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String sinceTime(String time);

  /// No description provided for @updatedAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {ago}'**
  String updatedAgo(String ago);

  /// No description provided for @locationSharingPaused.
  ///
  /// In en, this message translates to:
  /// **'Location sharing paused'**
  String get locationSharingPaused;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location not available'**
  String get locationUnavailable;

  /// No description provided for @locationUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Waiting for this phone to share its location'**
  String get locationUnavailableHint;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// No description provided for @timeNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timeNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 min ago} other{{count} min ago}}'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hr ago} other{{count} hr ago}}'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 min} other{{count} min}}'**
  String durationMinutes(int count);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @unitFeet.
  ///
  /// In en, this message translates to:
  /// **'{value} ft'**
  String unitFeet(String value);

  /// No description provided for @unitMiles.
  ///
  /// In en, this message translates to:
  /// **'{value} mi'**
  String unitMiles(String value);

  /// No description provided for @unitMeters.
  ///
  /// In en, this message translates to:
  /// **'{value} m'**
  String unitMeters(String value);

  /// No description provided for @unitKilometers.
  ///
  /// In en, this message translates to:
  /// **'{value} km'**
  String unitKilometers(String value);

  /// No description provided for @unitMph.
  ///
  /// In en, this message translates to:
  /// **'{value} mph'**
  String unitMph(String value);

  /// No description provided for @unitKmh.
  ///
  /// In en, this message translates to:
  /// **'{value} km/h'**
  String unitKmh(String value);

  /// No description provided for @editPlace.
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get editPlace;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get placeName;

  /// No description provided for @placeNameHint.
  ///
  /// In en, this message translates to:
  /// **'Home, School, Work…'**
  String get placeNameHint;

  /// No description provided for @placeAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get placeAddress;

  /// No description provided for @searchAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Search for an address'**
  String get searchAddressHint;

  /// No description provided for @addressNotFound.
  ///
  /// In en, this message translates to:
  /// **'No address found'**
  String get addressNotFound;

  /// No description provided for @placeMapHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map to put the pin in the centre of the place.'**
  String get placeMapHint;

  /// No description provided for @placeRadius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get placeRadius;

  /// No description provided for @validationPlaceNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the place'**
  String get validationPlaceNameRequired;

  /// No description provided for @validationPlaceLocationRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose where the place is on the map'**
  String get validationPlaceLocationRequired;

  /// No description provided for @placeAlertsHeader.
  ///
  /// In en, this message translates to:
  /// **'Place alerts'**
  String get placeAlertsHeader;

  /// No description provided for @placeAlertsNoMembers.
  ///
  /// In en, this message translates to:
  /// **'Invite people to your group to get alerts for them.'**
  String get placeAlertsNoMembers;

  /// No description provided for @alertArrives.
  ///
  /// In en, this message translates to:
  /// **'Arrives'**
  String get alertArrives;

  /// No description provided for @alertLeaves.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get alertLeaves;

  /// No description provided for @deletePlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete place?'**
  String get deletePlaceTitle;

  /// No description provided for @deletePlaceBody.
  ///
  /// In en, this message translates to:
  /// **'{place} and its alerts will be removed for everyone in the group.'**
  String deletePlaceBody(String place);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s history'**
  String historyTitle(String name);

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No history for this day'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Places and trips appear here once location is shared.'**
  String get historyEmptyBody;

  /// No description provided for @tripSummary.
  ///
  /// In en, this message translates to:
  /// **'Trip · {distance} · {duration}'**
  String tripSummary(String distance, String duration);

  /// No description provided for @topSpeed.
  ///
  /// In en, this message translates to:
  /// **'Top speed {speed}'**
  String topSpeed(String speed);

  /// No description provided for @distanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distanceLabel;

  /// No description provided for @topSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Top speed'**
  String get topSpeedLabel;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get validationNameRequired;

  /// No description provided for @groupSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Group settings · {group}'**
  String groupSettingsHeader(String group);

  /// No description provided for @universalSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Universal settings'**
  String get universalSettingsHeader;

  /// No description provided for @groupManagement.
  ///
  /// In en, this message translates to:
  /// **'Group management'**
  String get groupManagement;

  /// No description provided for @smartNotifications.
  ///
  /// In en, this message translates to:
  /// **'Smart notifications'**
  String get smartNotifications;

  /// No description provided for @locationSharing.
  ///
  /// In en, this message translates to:
  /// **'Location sharing'**
  String get locationSharing;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @distanceUnits.
  ///
  /// In en, this message translates to:
  /// **'Distance units'**
  String get distanceUnits;

  /// No description provided for @unitsAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get unitsAutomatic;

  /// No description provided for @unitsImperial.
  ///
  /// In en, this message translates to:
  /// **'Miles'**
  String get unitsImperial;

  /// No description provided for @unitsMetric.
  ///
  /// In en, this message translates to:
  /// **'Kilometers'**
  String get unitsMetric;

  /// No description provided for @privacySecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy & security'**
  String get privacySecurity;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get signOut;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your group will keep seeing your last location until you sign in again.'**
  String get signOutConfirmBody;

  /// No description provided for @accountDetails.
  ///
  /// In en, this message translates to:
  /// **'Account details'**
  String get accountDetails;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @signInMethod.
  ///
  /// In en, this message translates to:
  /// **'Sign-in method'**
  String get signInMethod;

  /// No description provided for @providerGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get providerGoogle;

  /// No description provided for @providerApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get providerApple;

  /// No description provided for @providerUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get providerUnknown;

  /// No description provided for @savedConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedConfirmation;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll leave all your groups and your data will be erased. This can\'t be undone.'**
  String get deleteAccountBody;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @membersHeader.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersHeader(int count);

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @leaveGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {group}?'**
  String leaveGroupTitle(String group);

  /// No description provided for @leaveGroupBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll stop sharing your location with this group.'**
  String get leaveGroupBody;

  /// No description provided for @locationSharingBody.
  ///
  /// In en, this message translates to:
  /// **'Choose which groups can see your location. When sharing is off, the group sees that your location is paused.'**
  String get locationSharingBody;

  /// No description provided for @sharingToastOn.
  ///
  /// In en, this message translates to:
  /// **'Location sharing is on'**
  String get sharingToastOn;

  /// No description provided for @sharingToastOff.
  ///
  /// In en, this message translates to:
  /// **'Location sharing is off'**
  String get sharingToastOff;

  /// No description provided for @sharingOn.
  ///
  /// In en, this message translates to:
  /// **'Location shared'**
  String get sharingOn;

  /// No description provided for @sharingOff.
  ///
  /// In en, this message translates to:
  /// **'Location not shared'**
  String get sharingOff;

  /// No description provided for @sharingPauseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause location sharing'**
  String get sharingPauseTooltip;

  /// No description provided for @sharingResumeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resume location sharing'**
  String get sharingResumeTooltip;

  /// No description provided for @alertsOn.
  ///
  /// In en, this message translates to:
  /// **'Alerts on'**
  String get alertsOn;

  /// No description provided for @alertsOff.
  ///
  /// In en, this message translates to:
  /// **'Alerts off'**
  String get alertsOff;

  /// No description provided for @otherAlertsHeader.
  ///
  /// In en, this message translates to:
  /// **'Other alerts'**
  String get otherAlertsHeader;

  /// No description provided for @lowBatteryAlerts.
  ///
  /// In en, this message translates to:
  /// **'Low battery'**
  String get lowBatteryAlerts;

  /// No description provided for @lowBatteryAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'When someone\'s phone battery drops to 10%'**
  String get lowBatteryAlertsBody;

  /// No description provided for @checkInAlerts.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get checkInAlerts;

  /// No description provided for @checkInAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'When someone checks in'**
  String get checkInAlertsBody;

  /// No description provided for @permissionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionsHeader;

  /// No description provided for @locationPermission.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationPermission;

  /// No description provided for @notificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationPermission;

  /// No description provided for @notificationPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow notifications'**
  String get notificationPermissionBody;

  /// No description provided for @permissionAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get permissionAlways;

  /// No description provided for @permissionWhileInUse.
  ///
  /// In en, this message translates to:
  /// **'While using the app'**
  String get permissionWhileInUse;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get permissionDenied;

  /// No description provided for @permissionServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are off'**
  String get permissionServiceOff;

  /// No description provided for @dataHeader.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get dataHeader;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your location is shared only with groups you belong to and only while sharing is on. Location history is kept per group. Deleting your account erases your profile and removes you from every group.'**
  String get privacyBody;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @mapDataSource.
  ///
  /// In en, this message translates to:
  /// **'Map data'**
  String get mapDataSource;

  /// No description provided for @sessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get sessionExpiredTitle;

  /// No description provided for @notifArrived.
  ///
  /// In en, this message translates to:
  /// **'{name} arrived at {place}'**
  String notifArrived(String name, String place);

  /// No description provided for @notifLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} left {place}'**
  String notifLeft(String name, String place);

  /// No description provided for @notifCheckIn.
  ///
  /// In en, this message translates to:
  /// **'{name} checked in'**
  String notifCheckIn(String name);

  /// No description provided for @notifCheckInNoAddress.
  ///
  /// In en, this message translates to:
  /// **'Open Bruci to see where'**
  String get notifCheckInNoAddress;

  /// No description provided for @notifLowBattery.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s battery is low'**
  String notifLowBattery(String name);

  /// No description provided for @notifLowBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Battery at {level}%'**
  String notifLowBatteryBody(int level);

  /// No description provided for @notifJoined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined {group}'**
  String notifJoined(String name, String group);

  /// No description provided for @notifGroupBody.
  ///
  /// In en, this message translates to:
  /// **'{group}'**
  String notifGroupBody(String group);

  /// No description provided for @channelPlaceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Place alerts'**
  String get channelPlaceAlerts;

  /// No description provided for @channelBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery alerts'**
  String get channelBattery;

  /// No description provided for @channelCheckIns.
  ///
  /// In en, this message translates to:
  /// **'Check-ins and group updates'**
  String get channelCheckIns;

  /// No description provided for @backgroundNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Bruci is sharing your location'**
  String get backgroundNotificationTitle;

  /// No description provided for @backgroundNotificationText.
  ///
  /// In en, this message translates to:
  /// **'Your group can see where you are.'**
  String get backgroundNotificationText;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Try again when you\'re back online.'**
  String get errorNetwork;

  /// No description provided for @errorPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that.'**
  String get errorPermissionDenied;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that.'**
  String get errorNotFound;

  /// No description provided for @errorAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in this group.'**
  String get errorAlreadyMember;

  /// No description provided for @errorAuthCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get errorAuthCancelled;

  /// No description provided for @errorAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t sign you in. Try again.'**
  String get errorAuthFailed;

  /// No description provided for @errorAuthProviderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method isn\'t available on this device.'**
  String get errorAuthProviderUnsupported;

  /// No description provided for @errorAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get errorAccountDisabled;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorRequiresRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'For your security, sign in again and retry.'**
  String get errorRequiresRecentLogin;

  /// No description provided for @errorBackendUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn\'t available: the cloud service for this build isn\'t configured.'**
  String get errorBackendUnavailable;

  /// No description provided for @errorLocationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off on this device.'**
  String get errorLocationServicesDisabled;

  /// No description provided for @errorLocationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is needed to share your location.'**
  String get errorLocationPermissionDenied;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorUnknown;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search people or places'**
  String get searchHint;

  /// No description provided for @searchRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get searchRecents;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name or place.'**
  String get searchEmptyBody;

  /// No description provided for @groupsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You are not in any group yet'**
  String get groupsEmptyTitle;

  /// No description provided for @groupsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a group. Then you can add members from your connections.'**
  String get groupsEmptyBody;

  /// No description provided for @groupDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupDetailTitle;

  /// No description provided for @groupEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get groupEditTitle;

  /// No description provided for @groupDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get groupDescription;

  /// No description provided for @groupDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this group about? (optional)'**
  String get groupDescriptionHint;

  /// No description provided for @groupLocationHeader.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get groupLocationHeader;

  /// No description provided for @groupShareLocation.
  ///
  /// In en, this message translates to:
  /// **'Share my location'**
  String get groupShareLocation;

  /// No description provided for @groupShareLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Applies to this group only. When off, the group sees that your location is paused.'**
  String get groupShareLocationBody;

  /// No description provided for @groupAddPeople.
  ///
  /// In en, this message translates to:
  /// **'Add members'**
  String get groupAddPeople;

  /// No description provided for @groupAddConnectionsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only your connections can be added to a group. To add someone new, connect with them first. Members you add start with location sharing off.'**
  String get groupAddConnectionsOnly;

  /// No description provided for @groupAddNoConnectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No connections yet'**
  String get groupAddNoConnectionsTitle;

  /// No description provided for @groupAddNoConnectionsBody.
  ///
  /// In en, this message translates to:
  /// **'Only your connections can be added to a group. Connect with someone first, then add them here.'**
  String get groupAddNoConnectionsBody;

  /// No description provided for @groupAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get groupAddAction;

  /// No description provided for @groupAddAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'Already in the group'**
  String get groupAddAlreadyIn;

  /// No description provided for @groupMemberAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} was added to the group'**
  String groupMemberAdded(String name);

  /// No description provided for @errorNotConnected.
  ///
  /// In en, this message translates to:
  /// **'You can only add people you are connected with.'**
  String get errorNotConnected;

  /// No description provided for @groupAddDescription.
  ///
  /// In en, this message translates to:
  /// **'Add a description'**
  String get groupAddDescription;

  /// No description provided for @groupShareLocationShort.
  ///
  /// In en, this message translates to:
  /// **'Share in this group'**
  String get groupShareLocationShort;

  /// No description provided for @groupAddPeopleSub.
  ///
  /// In en, this message translates to:
  /// **'members'**
  String get groupAddPeopleSub;

  /// No description provided for @groupYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get groupYou;

  /// No description provided for @groupRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get groupRemoveMember;

  /// No description provided for @groupRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the group?'**
  String groupRemoveTitle(String name);

  /// No description provided for @groupRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They leave the group right away and stop seeing everyone\'s location.'**
  String get groupRemoveBody;

  /// No description provided for @groupRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get groupRemoveAction;

  /// No description provided for @groupMemberRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} was removed from the group'**
  String groupMemberRemoved(String name);

  /// No description provided for @groupRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Any member can remove another. The person leaves the group right away.'**
  String get groupRemoveHint;

  /// No description provided for @groupRemoveNoMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'No one else in the group'**
  String get groupRemoveNoMembersTitle;

  /// No description provided for @groupRemoveNoMembersBody.
  ///
  /// In en, this message translates to:
  /// **'You are the only member, so there is no one to remove. To close the group, leave it.'**
  String get groupRemoveNoMembersBody;

  /// No description provided for @groupLeaveLastBody.
  ///
  /// In en, this message translates to:
  /// **'You are the last member: the group and everything in it will be deleted.'**
  String get groupLeaveLastBody;

  /// No description provided for @errorGroupFull.
  ///
  /// In en, this message translates to:
  /// **'This group is full: it holds up to {max} members.'**
  String errorGroupFull(int max);

  /// No description provided for @groupCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupCreateTitle;

  /// No description provided for @groupCreateNoConnections.
  ///
  /// In en, this message translates to:
  /// **'You can create the group now and add members later, once you have connections.'**
  String get groupCreateNoConnections;

  /// No description provided for @groupCreateWithMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Create with 1 member} other{Create with {count} members}}'**
  String groupCreateWithMembers(int count);

  /// No description provided for @groupCreateWithoutMembers.
  ///
  /// In en, this message translates to:
  /// **'Create without members'**
  String get groupCreateWithoutMembers;

  /// No description provided for @connectionsTabFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get connectionsTabFollowing;

  /// No description provided for @connectionsTabFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get connectionsTabFollowers;

  /// No description provided for @connectionsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or code'**
  String get connectionsSearchHint;

  /// No description provided for @connectionsScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR Code'**
  String get connectionsScan;

  /// No description provided for @connectionsMyQr.
  ///
  /// In en, this message translates to:
  /// **'My QR Code'**
  String get connectionsMyQr;

  /// No description provided for @connectionsFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get connectionsFollow;

  /// No description provided for @connectionsFollowBack.
  ///
  /// In en, this message translates to:
  /// **'Follow back'**
  String get connectionsFollowBack;

  /// No description provided for @connectionsRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get connectionsRequested;

  /// No description provided for @connectionsCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get connectionsCancelRequest;

  /// No description provided for @connectionsUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get connectionsUnfollow;

  /// No description provided for @connectionsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get connectionsRemove;

  /// No description provided for @connectionsRemoveFollower.
  ///
  /// In en, this message translates to:
  /// **'Remove follower'**
  String get connectionsRemoveFollower;

  /// No description provided for @connectionsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get connectionsAccept;

  /// No description provided for @connectionsReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get connectionsReject;

  /// No description provided for @connectionsRejected.
  ///
  /// In en, this message translates to:
  /// **'Request declined.'**
  String get connectionsRejected;

  /// No description provided for @connectionsMutual.
  ///
  /// In en, this message translates to:
  /// **'Mutual connection'**
  String get connectionsMutual;

  /// No description provided for @connectionsFollowedBy.
  ///
  /// In en, this message translates to:
  /// **'Follows you'**
  String get connectionsFollowedBy;

  /// No description provided for @connectionsIncomingRequest.
  ///
  /// In en, this message translates to:
  /// **'Incoming request'**
  String get connectionsIncomingRequest;

  /// No description provided for @connectionsPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending requests'**
  String get connectionsPendingRequests;

  /// No description provided for @connectionsFollowingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re not following anyone yet'**
  String get connectionsFollowingEmptyTitle;

  /// No description provided for @connectionsFollowingEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Find people by name, code, or QR Code.'**
  String get connectionsFollowingEmptyBody;

  /// No description provided for @connectionsFollowersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No followers yet'**
  String get connectionsFollowersEmptyTitle;

  /// No description provided for @connectionsFollowersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Share your QR Code to start connecting.'**
  String get connectionsFollowersEmptyBody;

  /// No description provided for @connectionsNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No people found'**
  String get connectionsNoResultsTitle;

  /// No description provided for @connectionsNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name or Bruci code.'**
  String get connectionsNoResultsBody;

  /// No description provided for @connectionsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load connections'**
  String get connectionsLoadErrorTitle;

  /// No description provided for @connectionsLoadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get connectionsLoadErrorBody;

  /// No description provided for @connectionsActionError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update this connection. Try again.'**
  String get connectionsActionError;

  /// No description provided for @connectionsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get connectionsLoadMore;

  /// No description provided for @connectionsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get connectionsRetry;

  /// No description provided for @connectionsCameraErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get connectionsCameraErrorTitle;

  /// No description provided for @connectionsCameraErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in settings to scan QR Codes.'**
  String get connectionsCameraErrorBody;

  /// No description provided for @connectionsInvalidQr.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a valid Bruci code. Scan another QR Code.'**
  String get connectionsInvalidQr;

  /// No description provided for @connectionsScanBody.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a Bruci QR Code.'**
  String get connectionsScanBody;

  /// No description provided for @connectionsQrBody.
  ///
  /// In en, this message translates to:
  /// **'Show this QR Code so people can find your profile.'**
  String get connectionsQrBody;

  /// No description provided for @connectionsQrUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Code unavailable'**
  String get connectionsQrUnavailableTitle;

  /// No description provided for @connectionsQrUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet and try again.'**
  String get connectionsQrUnavailableBody;

  /// No description provided for @connectionsCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get connectionsCopyCode;

  /// No description provided for @connectionsCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get connectionsCodeCopied;

  /// No description provided for @connectionsShareCode.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get connectionsShareCode;

  /// No description provided for @connectionsShareText.
  ///
  /// In en, this message translates to:
  /// **'Connect with me on Bruci using code {code}'**
  String connectionsShareText(String code);

  /// No description provided for @connectionsUserFallbackName.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get connectionsUserFallbackName;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your notifications will appear here.'**
  String get notificationsEmptyBody;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'Is always sniffing out people, pets, belongings, and everything that matters to you.'**
  String get welcomeTagline;

  /// No description provided for @authOrDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailHint;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordHint;

  /// No description provided for @continueWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get continueWithEmail;

  /// No description provided for @validationInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get validationInvalidEmail;

  /// No description provided for @validationPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get validationPasswordTooShort;

  /// No description provided for @welcomeTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get welcomeTermsPrefix;

  /// No description provided for @welcomeTermsAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get welcomeTermsAnd;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUse;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'The email address is not valid.'**
  String get errorInvalidEmail;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Try signing in instead.'**
  String get errorEmailAlreadyInUse;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password with at least 8 characters.'**
  String get errorWeakPassword;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errorTooManyRequests;

  /// No description provided for @orTryWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Or try with your email'**
  String get orTryWithEmail;

  /// No description provided for @orTryWithEmailPrefix.
  ///
  /// In en, this message translates to:
  /// **'Or try with your '**
  String get orTryWithEmailPrefix;

  /// No description provided for @orTryWithEmailHighlight.
  ///
  /// In en, this message translates to:
  /// **'email'**
  String get orTryWithEmailHighlight;

  /// No description provided for @emailAuthTitle.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailAuthTitle;

  /// No description provided for @emailAuthSignInTab.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get emailAuthSignInTab;

  /// No description provided for @emailAuthSignUpTab.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get emailAuthSignUpTab;

  /// No description provided for @emailPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailPlaceholder;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordHint;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @passwordResetSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a password reset link to your email.'**
  String get passwordResetSent;

  /// No description provided for @passwordRuleMinLength.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordRuleMinLength;

  /// No description provided for @passwordRuleUppercase.
  ///
  /// In en, this message translates to:
  /// **'At least one uppercase letter'**
  String get passwordRuleUppercase;

  /// No description provided for @passwordRuleLowercase.
  ///
  /// In en, this message translates to:
  /// **'At least one lowercase letter'**
  String get passwordRuleLowercase;

  /// No description provided for @passwordRuleNumber.
  ///
  /// In en, this message translates to:
  /// **'At least one number'**
  String get passwordRuleNumber;

  /// No description provided for @validationPasswordRequirements.
  ///
  /// In en, this message translates to:
  /// **'Password must meet all requirements above'**
  String get validationPasswordRequirements;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get validationPasswordMismatch;

  /// No description provided for @validationAcceptTerms.
  ///
  /// In en, this message translates to:
  /// **'Accept the Terms of Use and Privacy Policy to continue'**
  String get validationAcceptTerms;

  /// No description provided for @emailAuthSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get emailAuthSignInAction;

  /// No description provided for @emailAuthCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get emailAuthCreateAccount;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification link to {email}. Open the link in your inbox, then tap below to continue.'**
  String verifyEmailBody(String email);

  /// No description provided for @verifyEmailCheckAction.
  ///
  /// In en, this message translates to:
  /// **'I\'ve verified my email'**
  String get verifyEmailCheckAction;

  /// No description provided for @verifyEmailResend.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get verifyEmailResend;

  /// No description provided for @verifyEmailResendCooldown.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String verifyEmailResendCooldown(int seconds);

  /// No description provided for @verifyEmailResent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent again. Check your inbox and spam folder.'**
  String get verifyEmailResent;

  /// No description provided for @verifyEmailNotYet.
  ///
  /// In en, this message translates to:
  /// **'Your email is not verified yet. Open the link we sent and try again.'**
  String get verifyEmailNotYet;

  /// No description provided for @verifyEmailUseAnother.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get verifyEmailUseAnother;

  /// No description provided for @placeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get placeCategory;

  /// No description provided for @placeCategoryHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get placeCategoryHome;

  /// No description provided for @placeCategorySchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get placeCategorySchool;

  /// No description provided for @placeCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get placeCategoryWork;

  /// No description provided for @placeCategoryGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get placeCategoryGym;

  /// No description provided for @placeCategoryCollege.
  ///
  /// In en, this message translates to:
  /// **'College'**
  String get placeCategoryCollege;

  /// No description provided for @placeCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get placeCategoryOther;

  /// No description provided for @placeScheduleHeader.
  ///
  /// In en, this message translates to:
  /// **'Days & schedule (optional)'**
  String get placeScheduleHeader;

  /// No description provided for @placeScheduleToggle.
  ///
  /// In en, this message translates to:
  /// **'Limit days and hours'**
  String get placeScheduleToggle;

  /// No description provided for @placeScheduleStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get placeScheduleStart;

  /// No description provided for @placeScheduleEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get placeScheduleEnd;

  /// No description provided for @placeScheduleAlways.
  ///
  /// In en, this message translates to:
  /// **'Every day, all day'**
  String get placeScheduleAlways;

  /// No description provided for @placeMemberNotSharing.
  ///
  /// In en, this message translates to:
  /// **'Location paused'**
  String get placeMemberNotSharing;

  /// No description provided for @mapTypeAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get mapTypeAutomatic;

  /// No description provided for @tempPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Selected location'**
  String get tempPinTitle;

  /// No description provided for @tempPinSavePlace.
  ///
  /// In en, this message translates to:
  /// **'Save place'**
  String get tempPinSavePlace;

  /// No description provided for @tempPinRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get tempPinRoute;

  /// No description provided for @routeStaleWarning.
  ///
  /// In en, this message translates to:
  /// **'This position is out of date (updated {time}). The route goes to the last known location.'**
  String routeStaleWarning(String time);

  /// No description provided for @searchAddressesSection.
  ///
  /// In en, this message translates to:
  /// **'Addresses and places'**
  String get searchAddressesSection;

  /// No description provided for @locationNotShared.
  ///
  /// In en, this message translates to:
  /// **'Location not shared'**
  String get locationNotShared;

  /// No description provided for @lastUpdateAt.
  ///
  /// In en, this message translates to:
  /// **'Last update {time}'**
  String lastUpdateAt(String time);

  /// No description provided for @locationPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Who sees my location'**
  String get locationPrivacyTitle;

  /// No description provided for @locationPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Choose, person by person, what each connection sees. This applies even when you are in the same group.'**
  String get locationPrivacyBody;

  /// No description provided for @sharingLevelExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get sharingLevelExact;

  /// No description provided for @sharingLevelApproximate.
  ///
  /// In en, this message translates to:
  /// **'Approximate'**
  String get sharingLevelApproximate;

  /// No description provided for @sharingLevelNone.
  ///
  /// In en, this message translates to:
  /// **'Don\'t share'**
  String get sharingLevelNone;

  /// No description provided for @sharingLevelApproximateHint.
  ///
  /// In en, this message translates to:
  /// **'Shows only the area (about 1 km), with no address or place.'**
  String get sharingLevelApproximateHint;

  /// No description provided for @sharingDefaultLevel.
  ///
  /// In en, this message translates to:
  /// **'Everyone else'**
  String get sharingDefaultLevel;

  /// No description provided for @sharingTemporaryHeader.
  ///
  /// In en, this message translates to:
  /// **'Share for a while'**
  String get sharingTemporaryHeader;

  /// No description provided for @sharingTemporaryBody.
  ///
  /// In en, this message translates to:
  /// **'Turns sharing on in all your groups and returns to what it was when time is up.'**
  String get sharingTemporaryBody;

  /// No description provided for @sharingFor1h.
  ///
  /// In en, this message translates to:
  /// **'Share for 1 hour'**
  String get sharingFor1h;

  /// No description provided for @sharingFor8h.
  ///
  /// In en, this message translates to:
  /// **'Share for 8 hours'**
  String get sharingFor8h;

  /// No description provided for @sharingStopNow.
  ///
  /// In en, this message translates to:
  /// **'Stop now'**
  String get sharingStopNow;

  /// No description provided for @sharingTemporaryUntil.
  ///
  /// In en, this message translates to:
  /// **'Sharing until {time}'**
  String sharingTemporaryUntil(String time);

  /// No description provided for @sharingConnectionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get sharingConnectionsHeader;

  /// No description provided for @locationPrivacyEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no connections yet.'**
  String get locationPrivacyEmpty;

  /// No description provided for @errorInviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite link isn\'t valid.'**
  String get errorInviteInvalid;

  /// No description provided for @errorInviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite link has expired. Ask for a new one.'**
  String get errorInviteExpired;

  /// No description provided for @errorInviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'This invite link was cancelled.'**
  String get errorInviteRevoked;

  /// No description provided for @errorGroupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This group isn\'t available right now.'**
  String get errorGroupUnavailable;

  /// No description provided for @errorRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Your request was declined. Try again later.'**
  String get errorRequestRejected;

  /// No description provided for @inviteByLink.
  ///
  /// In en, this message translates to:
  /// **'Invite by link'**
  String get inviteByLink;

  /// No description provided for @inviteByLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can ask to join. A member must approve before they get in.'**
  String get inviteByLinkBody;

  /// No description provided for @inviteCreateLink.
  ///
  /// In en, this message translates to:
  /// **'Create link'**
  String get inviteCreateLink;

  /// No description provided for @inviteLinkReady.
  ///
  /// In en, this message translates to:
  /// **'Link ready'**
  String get inviteLinkReady;

  /// No description provided for @inviteLinkOnce.
  ///
  /// In en, this message translates to:
  /// **'Copy or share it now: for your safety it is shown only once.'**
  String get inviteLinkOnce;

  /// No description provided for @inviteLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get inviteLinkCopied;

  /// No description provided for @inviteShareText.
  ///
  /// In en, this message translates to:
  /// **'Join my group on Bruci: {link}'**
  String inviteShareText(String link);

  /// No description provided for @inviteActiveHeader.
  ///
  /// In en, this message translates to:
  /// **'Active links'**
  String get inviteActiveHeader;

  /// No description provided for @inviteExpiresAt.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String inviteExpiresAt(String date);

  /// No description provided for @inviteRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get inviteRevoke;

  /// No description provided for @inviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'Link revoked'**
  String get inviteRevoked;

  /// No description provided for @inviteExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get inviteExpired;

  /// No description provided for @joinRequestsHeader.
  ///
  /// In en, this message translates to:
  /// **'Requests to join'**
  String get joinRequestsHeader;

  /// No description provided for @joinRequestApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get joinRequestApprove;

  /// No description provided for @joinRequestReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get joinRequestReject;

  /// No description provided for @joinRequestApproved.
  ///
  /// In en, this message translates to:
  /// **'{name} joined the group'**
  String joinRequestApproved(String name);

  /// No description provided for @joinRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request declined'**
  String get joinRequestRejected;

  /// No description provided for @joinWithInvite.
  ///
  /// In en, this message translates to:
  /// **'Join with an invite'**
  String get joinWithInvite;

  /// No description provided for @joinPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the invite link'**
  String get joinPasteHint;

  /// No description provided for @joinScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get joinScanQr;

  /// No description provided for @joinCheck.
  ///
  /// In en, this message translates to:
  /// **'Check invite'**
  String get joinCheck;

  /// No description provided for @joinPreviewMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} members · invited by {inviter}'**
  String joinPreviewMembers(int count, String inviter);

  /// No description provided for @joinAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask to join'**
  String get joinAsk;

  /// No description provided for @joinSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. A member needs to approve it.'**
  String get joinSent;

  /// No description provided for @joinPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get joinPending;

  /// No description provided for @joinCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get joinCancelRequest;

  /// No description provided for @joinAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You are already in this group.'**
  String get joinAlreadyMember;

  /// No description provided for @joinGroupFull.
  ///
  /// In en, this message translates to:
  /// **'This group is full right now.'**
  String get joinGroupFull;

  /// No description provided for @joinNoSharingNote.
  ///
  /// In en, this message translates to:
  /// **'You will share nothing until you choose to.'**
  String get joinNoSharingNote;

  /// No description provided for @placeVisibilityHeader.
  ///
  /// In en, this message translates to:
  /// **'Visible to'**
  String get placeVisibilityHeader;

  /// No description provided for @placeVisibilityOnlyMe.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get placeVisibilityOnlyMe;

  /// No description provided for @placeVisibilityShared.
  ///
  /// In en, this message translates to:
  /// **'Shared with {count} group(s)'**
  String placeVisibilityShared(int count);

  /// No description provided for @placeSharedWith.
  ///
  /// In en, this message translates to:
  /// **'Shared with {groups}'**
  String placeSharedWith(String groups);

  /// No description provided for @myPlaces.
  ///
  /// In en, this message translates to:
  /// **'My places'**
  String get myPlaces;

  /// No description provided for @myPlacesHeader.
  ///
  /// In en, this message translates to:
  /// **'Your places'**
  String get myPlacesHeader;

  /// No description provided for @myPlacesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no saved places. They stay private until you share them.'**
  String get myPlacesEmpty;

  /// No description provided for @placesSharedWithMeHeader.
  ///
  /// In en, this message translates to:
  /// **'Shared in {group}'**
  String placesSharedWithMeHeader(String group);

  /// No description provided for @channelRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get channelRequests;

  /// No description provided for @arrivedSafe.
  ///
  /// In en, this message translates to:
  /// **'I arrived safely'**
  String get arrivedSafe;

  /// No description provided for @arrivedSafeSent.
  ///
  /// In en, this message translates to:
  /// **'Your groups were notified'**
  String get arrivedSafeSent;

  /// No description provided for @errorNotGroupAdmin.
  ///
  /// In en, this message translates to:
  /// **'Only the person who pays for this Plus group can do that.'**
  String get errorNotGroupAdmin;

  /// No description provided for @errorPurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase could not be completed. Please try again.'**
  String get errorPurchaseFailed;

  /// No description provided for @errorBillingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Purchases are not available right now.'**
  String get errorBillingUnavailable;

  /// No description provided for @plusTitle.
  ///
  /// In en, this message translates to:
  /// **'Plus group'**
  String get plusTitle;

  /// No description provided for @plusMakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Make this a Plus group'**
  String get plusMakeTitle;

  /// No description provided for @plusUpgradeTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade this group'**
  String get plusUpgradeTitle;

  /// No description provided for @plusDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Family group'**
  String get plusDefaultName;

  /// No description provided for @plusCommonGroupBody.
  ///
  /// In en, this message translates to:
  /// **'A common group is free and has no administrator. A Plus group has one payer who manages the members.'**
  String get plusCommonGroupBody;

  /// No description provided for @plusPayerNote.
  ///
  /// In en, this message translates to:
  /// **'You become the only administrator: you add and remove members. Anyone can leave on their own. The plan covers everyone in the group.'**
  String get plusPayerNote;

  /// No description provided for @plusBenefitAdmin.
  ///
  /// In en, this message translates to:
  /// **'One administrator manages who is in the group'**
  String get plusBenefitAdmin;

  /// No description provided for @plusBenefitLink.
  ///
  /// In en, this message translates to:
  /// **'Invite links add people straight away, with no approval step'**
  String get plusBenefitLink;

  /// No description provided for @plusTierPeople.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} people'**
  String plusTierPeople(int count);

  /// No description provided for @plusPricePerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} per month'**
  String plusPricePerMonth(String price);

  /// No description provided for @plusSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get plusSubscribe;

  /// No description provided for @plusConfirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming your purchase…'**
  String get plusConfirming;

  /// No description provided for @plusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Done! Your group is now Plus.'**
  String get plusConfirmed;

  /// No description provided for @plusPending.
  ///
  /// In en, this message translates to:
  /// **'Purchase made. It is still being confirmed and the group will update by itself in a moment.'**
  String get plusPending;

  /// No description provided for @plusRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get plusRestore;

  /// No description provided for @plusRestored.
  ///
  /// In en, this message translates to:
  /// **'Purchases restored'**
  String get plusRestored;

  /// No description provided for @plusManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get plusManage;

  /// No description provided for @plusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Purchases are not available in this version of the app.'**
  String get plusUnavailable;

  /// No description provided for @plusNoLargerPlan.
  ///
  /// In en, this message translates to:
  /// **'This group is already on the largest plan (100 people).'**
  String get plusNoLargerPlan;

  /// No description provided for @plusAskPayer.
  ///
  /// In en, this message translates to:
  /// **'Only the person who pays for this group can add people or change the plan. Ask them.'**
  String get plusAskPayer;

  /// No description provided for @plusGroupSummary.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} people · paid until {date}'**
  String plusGroupSummary(int count, String date);

  /// No description provided for @plusBillingIssue.
  ///
  /// In en, this message translates to:
  /// **'We could not renew the subscription. The group stays active until {date}; after that it is hidden and later deleted.'**
  String plusBillingIssue(String date);

  /// No description provided for @plusCancelledUntil.
  ///
  /// In en, this message translates to:
  /// **'Subscription cancelled. The group stays active until {date}.'**
  String plusCancelledUntil(String date);

  /// No description provided for @groupCreatePlus.
  ///
  /// In en, this message translates to:
  /// **'Plus group'**
  String get groupCreatePlus;

  /// No description provided for @groupCreatePlusBody.
  ///
  /// In en, this message translates to:
  /// **'Paid. You administer it and pick how many people it holds.'**
  String get groupCreatePlusBody;

  /// No description provided for @groupCreatePlusFailed.
  ///
  /// In en, this message translates to:
  /// **'The group was created as a common group because the purchase was not completed. You can make it Plus later, from the group page.'**
  String get groupCreatePlusFailed;

  /// No description provided for @subscriptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Plus subscriptions'**
  String get subscriptionsTitle;

  /// No description provided for @subscriptionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You don\'t pay for any Plus group.'**
  String get subscriptionsEmpty;

  /// No description provided for @subscriptionActive.
  ///
  /// In en, this message translates to:
  /// **'Active · up to {count} people · paid until {date}'**
  String subscriptionActive(int count, String date);

  /// No description provided for @subscriptionInactive.
  ///
  /// In en, this message translates to:
  /// **'Hidden until payment is fixed. Deleted on {date} if nothing changes.'**
  String subscriptionInactive(String date);

  /// No description provided for @subscriptionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get subscriptionDeleted;

  /// No description provided for @subscriptionUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Plus group'**
  String get subscriptionUnnamed;

  /// No description provided for @joinJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined {group}'**
  String joinJoined(String group);

  /// No description provided for @joinAutoNote.
  ///
  /// In en, this message translates to:
  /// **'This is a Plus group: the link adds you straight away.'**
  String get joinAutoNote;

  /// No description provided for @historyPlusTitle.
  ///
  /// In en, this message translates to:
  /// **'History is a Plus feature'**
  String get historyPlusTitle;

  /// No description provided for @historyPlusBody.
  ///
  /// In en, this message translates to:
  /// **'Plus groups keep the last 30 days of location history and show travel reports. Older points are deleted automatically.'**
  String get historyPlusBody;

  /// No description provided for @historyPlusAction.
  ///
  /// In en, this message translates to:
  /// **'See Plus options'**
  String get historyPlusAction;

  /// No description provided for @historyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'History is not available for this person. They do not share their exact location with you.'**
  String get historyUnavailable;

  /// No description provided for @historyRetentionNote.
  ///
  /// In en, this message translates to:
  /// **'History keeps up to 30 days. Gaps mean the phone had no signal or sharing was paused.'**
  String get historyRetentionNote;

  /// No description provided for @historyDaySummary.
  ///
  /// In en, this message translates to:
  /// **'{distance} traveled · {moving} moving · {places} saved places'**
  String historyDaySummary(String distance, String moving, int places);

  /// No description provided for @historyPeriodButton.
  ///
  /// In en, this message translates to:
  /// **'Summary of the last days'**
  String get historyPeriodButton;

  /// No description provided for @historyPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel report'**
  String get historyPeriodTitle;

  /// No description provided for @historyPeriodDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String historyPeriodDays(int days);

  /// No description provided for @historyReportDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get historyReportDistance;

  /// No description provided for @historyReportMoving.
  ///
  /// In en, this message translates to:
  /// **'Time moving'**
  String get historyReportMoving;

  /// No description provided for @historyReportStill.
  ///
  /// In en, this message translates to:
  /// **'Time stopped'**
  String get historyReportStill;

  /// No description provided for @historyReportTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get historyReportTrips;

  /// No description provided for @historyReportTopSpeed.
  ///
  /// In en, this message translates to:
  /// **'Top speed'**
  String get historyReportTopSpeed;

  /// No description provided for @historyReportPlaces.
  ///
  /// In en, this message translates to:
  /// **'Saved places visited'**
  String get historyReportPlaces;

  /// No description provided for @historyReportOtherStops.
  ///
  /// In en, this message translates to:
  /// **'Other stops: {count}'**
  String historyReportOtherStops(int count);

  /// No description provided for @historyReportVisits.
  ///
  /// In en, this message translates to:
  /// **'{count} visits · {duration}'**
  String historyReportVisits(int count, String duration);

  /// No description provided for @historyReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded in this period.'**
  String get historyReportEmpty;

  /// No description provided for @historyReportDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Based only on what was recorded; it may not show everything.'**
  String get historyReportDisclaimer;

  /// No description provided for @historyDeleteMine.
  ///
  /// In en, this message translates to:
  /// **'Delete my history'**
  String get historyDeleteMine;

  /// No description provided for @historyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes all your recorded history in this group. It cannot be undone.'**
  String get historyDeleteBody;

  /// No description provided for @historyDeleted.
  ///
  /// In en, this message translates to:
  /// **'History deleted'**
  String get historyDeleted;

  /// No description provided for @errorTripNeedsSharing.
  ///
  /// In en, this message translates to:
  /// **'Turn on location sharing in a Plus group to use Destination mode.'**
  String get errorTripNeedsSharing;

  /// No description provided for @notifDestDeparted.
  ///
  /// In en, this message translates to:
  /// **'{name} left for {place}'**
  String notifDestDeparted(String name, String place);

  /// No description provided for @notifDestArrived.
  ///
  /// In en, this message translates to:
  /// **'{name} arrived at {place}'**
  String notifDestArrived(String name, String place);

  /// No description provided for @notifDestEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} ended the trip to {place}'**
  String notifDestEnded(String name, String place);

  /// No description provided for @tripTitle.
  ///
  /// In en, this message translates to:
  /// **'Destination mode'**
  String get tripTitle;

  /// No description provided for @tripIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick where you are going. People in the Plus groups you choose are told when you leave and when you arrive. It only uses your location while it is on, and you can end it anytime.'**
  String get tripIntro;

  /// No description provided for @tripDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get tripDestination;

  /// No description provided for @tripPickPlace.
  ///
  /// In en, this message translates to:
  /// **'Saved place'**
  String get tripPickPlace;

  /// No description provided for @tripSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search an address'**
  String get tripSearchHint;

  /// No description provided for @tripNoResults.
  ///
  /// In en, this message translates to:
  /// **'No address found.'**
  String get tripNoResults;

  /// No description provided for @tripNotify.
  ///
  /// In en, this message translates to:
  /// **'Who is told'**
  String get tripNotify;

  /// No description provided for @tripStart.
  ///
  /// In en, this message translates to:
  /// **'Start trip'**
  String get tripStart;

  /// No description provided for @tripEnd.
  ///
  /// In en, this message translates to:
  /// **'End trip'**
  String get tripEnd;

  /// No description provided for @tripStarted.
  ///
  /// In en, this message translates to:
  /// **'Trip started'**
  String get tripStarted;

  /// No description provided for @tripEnded.
  ///
  /// In en, this message translates to:
  /// **'Trip ended'**
  String get tripEnded;

  /// No description provided for @tripActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Heading to {place}'**
  String tripActiveTitle(String place);

  /// No description provided for @tripActiveWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to leave. People are told when you do.'**
  String get tripActiveWaiting;

  /// No description provided for @tripActiveMoving.
  ///
  /// In en, this message translates to:
  /// **'On the way. People are told when you arrive.'**
  String get tripActiveMoving;

  /// No description provided for @tripNoEligible.
  ///
  /// In en, this message translates to:
  /// **'Destination mode needs a Plus group with your location sharing on.'**
  String get tripNoEligible;

  /// No description provided for @tripNote.
  ///
  /// In en, this message translates to:
  /// **'Arrival is detected from your location and may be late or miss if the signal is poor. It is not an emergency alert.'**
  String get tripNote;

  /// No description provided for @tripOpen.
  ///
  /// In en, this message translates to:
  /// **'Destination mode'**
  String get tripOpen;

  /// No description provided for @tripOpenActive.
  ///
  /// In en, this message translates to:
  /// **'On a trip to {place}'**
  String tripOpenActive(String place);

  /// No description provided for @followAsk.
  ///
  /// In en, this message translates to:
  /// **'Follow trip'**
  String get followAsk;

  /// No description provided for @followRequested.
  ///
  /// In en, this message translates to:
  /// **'Request sent · cancel'**
  String get followRequested;

  /// No description provided for @followFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following · stop'**
  String get followFollowing;

  /// No description provided for @followSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to {name}. They have to accept.'**
  String followSent(String name);

  /// No description provided for @followSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Following my trip'**
  String get followSectionTitle;

  /// No description provided for @followIncoming.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to follow your trip'**
  String followIncoming(String name);

  /// No description provided for @followIncomingBody.
  ///
  /// In en, this message translates to:
  /// **'If you accept, they see your exact location for 4 hours, even if you restricted them. You can stop it anytime.'**
  String get followIncomingBody;

  /// No description provided for @followAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get followAccept;

  /// No description provided for @followDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get followDecline;

  /// No description provided for @followGranted.
  ///
  /// In en, this message translates to:
  /// **'{name} is following you until {time}'**
  String followGranted(String name, String time);

  /// No description provided for @followStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get followStop;

  /// No description provided for @followEnded.
  ///
  /// In en, this message translates to:
  /// **'Following ended'**
  String get followEnded;

  /// No description provided for @followAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted for 4 hours'**
  String get followAccepted;

  /// No description provided for @notifDestStopped.
  ///
  /// In en, this message translates to:
  /// **'{name} has been stopped for a while on the way to {place}'**
  String notifDestStopped(String name, String place);

  /// No description provided for @scheduleOpen.
  ///
  /// In en, this message translates to:
  /// **'Sharing schedule'**
  String get scheduleOpen;

  /// No description provided for @scheduleIntro.
  ///
  /// In en, this message translates to:
  /// **'Share your location with this group only on chosen days and times. Outside them it is turned off. It runs on this phone, so it needs the app to be running to switch at the right time.'**
  String get scheduleIntro;

  /// No description provided for @scheduleToggle.
  ///
  /// In en, this message translates to:
  /// **'Use a schedule'**
  String get scheduleToggle;

  /// No description provided for @scheduleStart.
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String scheduleStart(String time);

  /// No description provided for @scheduleEnd.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String scheduleEnd(String time);

  /// No description provided for @scheduleOvernight.
  ///
  /// In en, this message translates to:
  /// **'Ends the next day'**
  String get scheduleOvernight;

  /// No description provided for @scheduleSave.
  ///
  /// In en, this message translates to:
  /// **'Save schedule'**
  String get scheduleSave;

  /// No description provided for @scheduleSaved.
  ///
  /// In en, this message translates to:
  /// **'Schedule saved'**
  String get scheduleSaved;

  /// No description provided for @scheduleRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove schedule'**
  String get scheduleRemove;

  /// No description provided for @scheduleRemoved.
  ///
  /// In en, this message translates to:
  /// **'Schedule removed'**
  String get scheduleRemoved;

  /// No description provided for @scheduleNeedsPlus.
  ///
  /// In en, this message translates to:
  /// **'The schedule is a Plus feature. It is paused while this group is not on an active Plus plan.'**
  String get scheduleNeedsPlus;

  /// No description provided for @scheduleSummary.
  ///
  /// In en, this message translates to:
  /// **'Sharing on a schedule'**
  String get scheduleSummary;

  /// No description provided for @leavePlusPayerBody.
  ///
  /// In en, this message translates to:
  /// **'If you leave, this Plus group ends: it becomes inactive for everyone now and is deleted on its usual retention schedule. Ownership cannot be transferred. Leaving does NOT cancel your subscription in the store; cancel it there to stop charges.'**
  String get leavePlusPayerBody;

  /// No description provided for @leavePlusPayerManage.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get leavePlusPayerManage;

  /// No description provided for @subscriptionEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended because you left · deleted on {date}'**
  String subscriptionEnded(String date);

  /// No description provided for @plusBenefitHistory.
  ///
  /// In en, this message translates to:
  /// **'30-day location history and travel reports'**
  String get plusBenefitHistory;

  /// No description provided for @plusBenefitTrips.
  ///
  /// In en, this message translates to:
  /// **'Destination mode, trip follow (with the person\'s consent), delay notice and long-stop notice'**
  String get plusBenefitTrips;

  /// No description provided for @plusBenefitSchedule.
  ///
  /// In en, this message translates to:
  /// **'Recurring sharing schedule by day and time'**
  String get plusBenefitSchedule;

  /// No description provided for @notifDestDelayed.
  ///
  /// In en, this message translates to:
  /// **'{name} has not arrived at {place} yet'**
  String notifDestDelayed(String name, String place);

  /// No description provided for @tripExpectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected arrival (optional)'**
  String get tripExpectedLabel;

  /// No description provided for @tripExpectedNone.
  ///
  /// In en, this message translates to:
  /// **'No estimate'**
  String get tripExpectedNone;

  /// No description provided for @tripExpectedMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String tripExpectedMinutes(int count);

  /// No description provided for @tripExpectedHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String tripExpectedHours(int count);

  /// No description provided for @tripExpectedNote.
  ///
  /// In en, this message translates to:
  /// **'If you have not arrived by then, the people notified get a neutral notice. It only works while this phone is on.'**
  String get tripExpectedNote;

  /// No description provided for @tripExpectedAt.
  ///
  /// In en, this message translates to:
  /// **'Expected by {time}'**
  String tripExpectedAt(String time);

  /// No description provided for @searchConnectionsSection.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get searchConnectionsSection;

  /// No description provided for @searchConnectionNotInGroup.
  ///
  /// In en, this message translates to:
  /// **'Not in this group'**
  String get searchConnectionNotInGroup;

  /// No description provided for @placePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get placePhotoRemove;

  /// No description provided for @placePhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Place photo'**
  String get placePhotoLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
