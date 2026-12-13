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
  /// **'See your circle on one private map, in real time.'**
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
  /// **'Help when it counts'**
  String get welcomeSlide3Title;

  /// No description provided for @welcomeSlide3Body.
  ///
  /// In en, this message translates to:
  /// **'Send an SOS to your circle and emergency contacts in seconds.'**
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
  /// **'Your circle will see this name on the map.'**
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
  /// **'A photo makes it easy for your circle to spot you on the map.'**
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

  /// No description provided for @joinCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your invite code'**
  String get joinCircleTitle;

  /// No description provided for @joinCircleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask the person who invited you for their six-character code.'**
  String get joinCircleSubtitle;

  /// No description provided for @inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'ABC-DEF'**
  String get inviteCodeHint;

  /// No description provided for @inviteCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Codes are six letters or numbers.'**
  String get inviteCodeHelp;

  /// No description provided for @createCircleInstead.
  ///
  /// In en, this message translates to:
  /// **'I don\'t have a code — create a new circle'**
  String get createCircleInstead;

  /// No description provided for @createCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your circle'**
  String get createCircleTitle;

  /// No description provided for @createCircleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For example: Family, Friends or Roommates.'**
  String get createCircleSubtitle;

  /// No description provided for @circleNameHint.
  ///
  /// In en, this message translates to:
  /// **'Circle name'**
  String get circleNameHint;

  /// No description provided for @validationCircleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the circle'**
  String get validationCircleNameRequired;

  /// No description provided for @roleTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s your role in this circle?'**
  String get roleTitle;

  /// No description provided for @roleMom.
  ///
  /// In en, this message translates to:
  /// **'Mom'**
  String get roleMom;

  /// No description provided for @roleDad.
  ///
  /// In en, this message translates to:
  /// **'Dad'**
  String get roleDad;

  /// No description provided for @roleSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get roleSon;

  /// No description provided for @roleDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get roleDaughter;

  /// No description provided for @roleGrandparent.
  ///
  /// In en, this message translates to:
  /// **'Grandparent'**
  String get roleGrandparent;

  /// No description provided for @rolePartner.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get rolePartner;

  /// No description provided for @roleFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get roleFriend;

  /// No description provided for @roleOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get roleOther;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite people to {circle}'**
  String inviteTitle(String circle);

  /// No description provided for @inviteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share this code with the people you want to add.'**
  String get inviteSubtitle;

  /// No description provided for @inviteValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Code active until {date}'**
  String inviteValidUntil(String date);

  /// No description provided for @inviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Create a new one.'**
  String get inviteExpired;

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Join my circle \"{circle}\" on Bruci with the code {code}'**
  String inviteShareMessage(String circle, String code);

  /// No description provided for @shareCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get shareCode;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @newCode.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get newCode;

  /// No description provided for @permissionLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your location'**
  String get permissionLocationTitle;

  /// No description provided for @permissionLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Bruci needs your location \"Always\" so your circle can see where you are and get arrival alerts, even when the app is closed.'**
  String get permissionLocationBody;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @permissionLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access is off. Turn it on in Settings so your circle can see you.'**
  String get permissionLocationDenied;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @permissionNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get permissionNotificationsTitle;

  /// No description provided for @permissionNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Get told when someone arrives or leaves, checks in, sends an SOS or runs low on battery.'**
  String get permissionNotificationsBody;

  /// No description provided for @allowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allowNotifications;

  /// No description provided for @tabLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get tabLocation;

  /// No description provided for @tabDriving.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get tabDriving;

  /// No description provided for @tabSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get tabSafety;

  /// No description provided for @tabMembership.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get tabMembership;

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
  /// **'Check-in sent to your circle'**
  String get checkInSent;

  /// No description provided for @checkInFailed.
  ///
  /// In en, this message translates to:
  /// **'Your location isn\'t available yet'**
  String get checkInFailed;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// No description provided for @locationOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Your location is off. Your circle can\'t see you.'**
  String get locationOffBanner;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @sheetPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sheetPeople;

  /// No description provided for @sheetItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get sheetItems;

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

  /// No description provided for @itemsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get itemsEmptyTitle;

  /// No description provided for @itemsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth item trackers aren\'t supported in this version.'**
  String get itemsEmptyBody;

  /// No description provided for @circlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your circles'**
  String get circlesTitle;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersCount(int count);

  /// No description provided for @createCircle.
  ///
  /// In en, this message translates to:
  /// **'Create a circle'**
  String get createCircle;

  /// No description provided for @joinCircle.
  ///
  /// In en, this message translates to:
  /// **'Join a circle'**
  String get joinCircle;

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

  /// No description provided for @drivingAt.
  ///
  /// In en, this message translates to:
  /// **'Driving · {speed}'**
  String drivingAt(String speed);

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

  /// No description provided for @placeAlertsLimitBanner.
  ///
  /// In en, this message translates to:
  /// **'Your plan includes alerts for 2 places. Upgrade for unlimited place alerts.'**
  String get placeAlertsLimitBanner;

  /// No description provided for @placeAlertsNoMembers.
  ///
  /// In en, this message translates to:
  /// **'Invite people to your circle to get alerts for them.'**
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
  /// **'{place} and its alerts will be removed for everyone in the circle.'**
  String deletePlaceBody(String place);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s history'**
  String historyTitle(String name);

  /// No description provided for @historyLimitNote.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Your plan shows 1 day of history.} other{Your plan shows {days} days of history.}}'**
  String historyLimitNote(int days);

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

  /// No description provided for @drivingTitle.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get drivingTitle;

  /// No description provided for @drivingThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get drivingThisWeek;

  /// No description provided for @drivesLabel.
  ///
  /// In en, this message translates to:
  /// **'Drives'**
  String get drivesLabel;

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

  /// No description provided for @recentDrives.
  ///
  /// In en, this message translates to:
  /// **'Recent drives'**
  String get recentDrives;

  /// No description provided for @drivesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No drives yet'**
  String get drivesEmptyTitle;

  /// No description provided for @drivesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Drives are detected automatically when drive detection is on.'**
  String get drivesEmptyBody;

  /// No description provided for @driveTitle.
  ///
  /// In en, this message translates to:
  /// **'{distance} · {duration}'**
  String driveTitle(String distance, String duration);

  /// No description provided for @driveDetectionOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Drive detection is off on this phone.'**
  String get driveDetectionOffBanner;

  /// No description provided for @driverReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver reports'**
  String get driverReportsTitle;

  /// No description provided for @driverReportsBody.
  ///
  /// In en, this message translates to:
  /// **'Hard braking, rapid acceleration and phone use while driving.'**
  String get driverReportsBody;

  /// No description provided for @driverReportsLimited.
  ///
  /// In en, this message translates to:
  /// **'Detailed driving events need motion sensors that this version doesn\'t read yet.'**
  String get driverReportsLimited;

  /// No description provided for @safetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get safetyTitle;

  /// No description provided for @sosCardTitle.
  ///
  /// In en, this message translates to:
  /// **'SOS help alert'**
  String get sosCardTitle;

  /// No description provided for @sosCardBody.
  ///
  /// In en, this message translates to:
  /// **'Alert your circle and emergency contacts with your location.'**
  String get sosCardBody;

  /// No description provided for @safetyFeatures.
  ///
  /// In en, this message translates to:
  /// **'Safety features'**
  String get safetyFeatures;

  /// No description provided for @emergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get emergencyContacts;

  /// No description provided for @emergencyContactsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None added} =1{1 contact} other{{count} contacts}}'**
  String emergencyContactsCount(int count);

  /// No description provided for @crashDetection.
  ///
  /// In en, this message translates to:
  /// **'Crash detection'**
  String get crashDetection;

  /// No description provided for @crashDetectionBody.
  ///
  /// In en, this message translates to:
  /// **'Get help automatically after a car crash.'**
  String get crashDetectionBody;

  /// No description provided for @crashDetectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Needs motion sensors that this version doesn\'t read yet.'**
  String get crashDetectionUnavailable;

  /// No description provided for @driveDetection.
  ///
  /// In en, this message translates to:
  /// **'Drive detection'**
  String get driveDetection;

  /// No description provided for @driveDetectionBody.
  ///
  /// In en, this message translates to:
  /// **'Detect drives on this phone to build driving summaries.'**
  String get driveDetectionBody;

  /// No description provided for @sosHoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Hold to send SOS'**
  String get sosHoldTitle;

  /// No description provided for @sosHoldBody.
  ///
  /// In en, this message translates to:
  /// **'Your circle and emergency contacts will get your location.'**
  String get sosHoldBody;

  /// No description provided for @sosCountdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Sending SOS'**
  String get sosCountdownTitle;

  /// No description provided for @sosCountdownBody.
  ///
  /// In en, this message translates to:
  /// **'Cancel now if this was a mistake.'**
  String get sosCountdownBody;

  /// No description provided for @sosSentTitle.
  ///
  /// In en, this message translates to:
  /// **'SOS sent'**
  String get sosSentTitle;

  /// No description provided for @sosSentBody.
  ///
  /// In en, this message translates to:
  /// **'Your circle has been alerted with your location.'**
  String get sosSentBody;

  /// No description provided for @sosSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sosSendNow;

  /// No description provided for @sosImSafe.
  ///
  /// In en, this message translates to:
  /// **'I\'m safe'**
  String get sosImSafe;

  /// No description provided for @sosContactsNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add emergency contacts in Safety to text them too.} =1{1 emergency contact will get a text.} other{{count} emergency contacts will get a text.}}'**
  String sosContactsNote(int count);

  /// No description provided for @sosSms.
  ///
  /// In en, this message translates to:
  /// **'{name} sent an SOS from Bruci. Location: {link}'**
  String sosSms(String name, String link);

  /// No description provided for @sosSmsNoLocation.
  ///
  /// In en, this message translates to:
  /// **'{name} sent an SOS from Bruci. Their location isn\'t available.'**
  String sosSmsNoLocation(String name);

  /// No description provided for @emergencyContactsBody.
  ///
  /// In en, this message translates to:
  /// **'These people get a text with your location when you send an SOS.'**
  String get emergencyContactsBody;

  /// No description provided for @contactsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No emergency contacts'**
  String get contactsEmptyTitle;

  /// No description provided for @contactsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add someone outside your circle who should hear from you in an emergency.'**
  String get contactsEmptyBody;

  /// No description provided for @addContact.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get addContact;

  /// No description provided for @editContact.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get editContact;

  /// No description provided for @contactName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get contactName;

  /// No description provided for @contactPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get contactPhone;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get validationNameRequired;

  /// No description provided for @validationPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get validationPhoneInvalid;

  /// No description provided for @deleteContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this contact?'**
  String get deleteContactTitle;

  /// No description provided for @membershipTitle.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get membershipTitle;

  /// No description provided for @currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan:'**
  String get currentPlan;

  /// No description provided for @tierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierFree;

  /// No description provided for @tierSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get tierSilver;

  /// No description provided for @tierGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get tierGold;

  /// No description provided for @tierPlatinum.
  ///
  /// In en, this message translates to:
  /// **'Platinum'**
  String get tierPlatinum;

  /// No description provided for @featureUnlimitedPlaceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Unlimited place alerts'**
  String get featureUnlimitedPlaceAlerts;

  /// No description provided for @featurePlaceAlertsLimited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Alerts for 1 place} other{Alerts for {count} places}}'**
  String featurePlaceAlertsLimited(int count);

  /// No description provided for @featureHistoryDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day of location history} other{{days} days of location history}}'**
  String featureHistoryDays(int days);

  /// No description provided for @featureCrashDetection.
  ///
  /// In en, this message translates to:
  /// **'Crash detection'**
  String get featureCrashDetection;

  /// No description provided for @featureDriverReports.
  ///
  /// In en, this message translates to:
  /// **'Driver reports'**
  String get featureDriverReports;

  /// No description provided for @featureSos.
  ///
  /// In en, this message translates to:
  /// **'SOS help alert'**
  String get featureSos;

  /// No description provided for @planIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included in your plan'**
  String get planIncluded;

  /// No description provided for @upgradeTo.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to {plan}'**
  String upgradeTo(String plan);

  /// No description provided for @purchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get purchaseTitle;

  /// No description provided for @membershipNote.
  ///
  /// In en, this message translates to:
  /// **'Plan features are listed for comparison. Prices are shown by the store at purchase.'**
  String get membershipNote;

  /// No description provided for @circleSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Circle settings · {circle}'**
  String circleSettingsHeader(String circle);

  /// No description provided for @universalSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Universal settings'**
  String get universalSettingsHeader;

  /// No description provided for @circleManagement.
  ///
  /// In en, this message translates to:
  /// **'Circle management'**
  String get circleManagement;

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
  /// **'Your circle will keep seeing your last location until you sign in again.'**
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
  /// **'You\'ll leave all your circles and your data will be erased. This can\'t be undone.'**
  String get deleteAccountBody;

  /// No description provided for @circleName.
  ///
  /// In en, this message translates to:
  /// **'Circle name'**
  String get circleName;

  /// No description provided for @renameCircle.
  ///
  /// In en, this message translates to:
  /// **'Rename circle'**
  String get renameCircle;

  /// No description provided for @membersHeader.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersHeader(int count);

  /// No description provided for @adminLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminLabel;

  /// No description provided for @makeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get makeAdmin;

  /// No description provided for @removeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Remove admin status'**
  String get removeAdmin;

  /// No description provided for @removeFromCircle.
  ///
  /// In en, this message translates to:
  /// **'Remove from circle'**
  String get removeFromCircle;

  /// No description provided for @removeMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeMemberTitle(String name);

  /// No description provided for @removeMemberBody.
  ///
  /// In en, this message translates to:
  /// **'They\'ll stop seeing this circle and you\'ll stop seeing their location.'**
  String get removeMemberBody;

  /// No description provided for @leaveCircle.
  ///
  /// In en, this message translates to:
  /// **'Leave circle'**
  String get leaveCircle;

  /// No description provided for @leaveCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {circle}?'**
  String leaveCircleTitle(String circle);

  /// No description provided for @leaveCircleBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll stop sharing your location with this circle.'**
  String get leaveCircleBody;

  /// No description provided for @locationSharingBody.
  ///
  /// In en, this message translates to:
  /// **'Choose which circles can see your location. When sharing is off, the circle sees that your location is paused.'**
  String get locationSharingBody;

  /// No description provided for @sharingOn.
  ///
  /// In en, this message translates to:
  /// **'Sharing your location'**
  String get sharingOn;

  /// No description provided for @sharingOff.
  ///
  /// In en, this message translates to:
  /// **'Location paused'**
  String get sharingOff;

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

  /// No description provided for @sosAlerts.
  ///
  /// In en, this message translates to:
  /// **'SOS alerts'**
  String get sosAlerts;

  /// No description provided for @sosAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'When someone sends or cancels an SOS'**
  String get sosAlertsBody;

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
  /// **'Your location is shared only with circles you belong to and only while sharing is on. Location history is kept per circle. Deleting your account erases your profile and removes you from every circle.'**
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

  /// No description provided for @notifSos.
  ///
  /// In en, this message translates to:
  /// **'{name} sent an SOS'**
  String notifSos(String name);

  /// No description provided for @notifSosBody.
  ///
  /// In en, this message translates to:
  /// **'Open Bruci to see their location'**
  String get notifSosBody;

  /// No description provided for @notifSosCancelled.
  ///
  /// In en, this message translates to:
  /// **'{name} is safe and cancelled the SOS'**
  String notifSosCancelled(String name);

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
  /// **'{name} joined {circle}'**
  String notifJoined(String name, String circle);

  /// No description provided for @notifCircleBody.
  ///
  /// In en, this message translates to:
  /// **'{circle}'**
  String notifCircleBody(String circle);

  /// No description provided for @channelPlaceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Place alerts'**
  String get channelPlaceAlerts;

  /// No description provided for @channelSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety alerts'**
  String get channelSafety;

  /// No description provided for @channelBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery alerts'**
  String get channelBattery;

  /// No description provided for @channelCheckIns.
  ///
  /// In en, this message translates to:
  /// **'Check-ins and circle updates'**
  String get channelCheckIns;

  /// No description provided for @backgroundNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Bruci is sharing your location'**
  String get backgroundNotificationTitle;

  /// No description provided for @backgroundNotificationText.
  ///
  /// In en, this message translates to:
  /// **'Your circle can see where you are.'**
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

  /// No description provided for @errorInvalidInviteCode.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t valid. Check it and try again.'**
  String get errorInvalidInviteCode;

  /// No description provided for @errorExpiredInviteCode.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Ask for a new one.'**
  String get errorExpiredInviteCode;

  /// No description provided for @errorAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in this circle.'**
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

  /// No description provided for @errorPurchaseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions aren\'t available in this version yet.'**
  String get errorPurchaseUnavailable;

  /// No description provided for @errorPlaceAlertLimit.
  ///
  /// In en, this message translates to:
  /// **'Your plan includes alerts for 2 places. Turn off alerts for another place or upgrade.'**
  String get errorPlaceAlertLimit;

  /// No description provided for @errorNotAdmin.
  ///
  /// In en, this message translates to:
  /// **'Only circle admins can do that.'**
  String get errorNotAdmin;

  /// No description provided for @errorLastAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make someone else an admin before you leave.'**
  String get errorLastAdmin;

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
