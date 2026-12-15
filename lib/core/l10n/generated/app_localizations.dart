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

  /// No description provided for @createCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your group'**
  String get createCircleTitle;

  /// No description provided for @createCircleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For example: Family, Friends or Roommates.'**
  String get createCircleSubtitle;

  /// No description provided for @circleNameHint.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get circleNameHint;

  /// No description provided for @validationCircleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the group'**
  String get validationCircleNameRequired;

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

  /// No description provided for @tabFeed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get tabFeed;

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

  /// No description provided for @feedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-ins from people you follow will appear here'**
  String get feedEmptyTitle;

  /// No description provided for @feedReact.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get feedReact;

  /// No description provided for @feedLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get feedLike;

  /// No description provided for @feedComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get feedComment;

  /// No description provided for @feedOpenRastro.
  ///
  /// In en, this message translates to:
  /// **'Open rastro'**
  String get feedOpenRastro;

  /// No description provided for @feedRoute.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get feedRoute;

  /// No description provided for @feedReactionYou.
  ///
  /// In en, this message translates to:
  /// **'You reacted'**
  String get feedReactionYou;

  /// No description provided for @feedReactionYouAndOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You and 1 other} other{You and {count} others}}'**
  String feedReactionYouAndOthers(int count);

  /// No description provided for @feedReactionOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person reacted} other{{count} people reacted}}'**
  String feedReactionOthers(int count);

  /// No description provided for @feedCommentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String feedCommentsCount(int count);

  /// No description provided for @feedDistanceFromYou.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String feedDistanceFromYou(String distance);

  /// No description provided for @commentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsTitle;

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Be the first to comment.'**
  String get commentsEmpty;

  /// No description provided for @commentHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment...'**
  String get commentHint;

  /// No description provided for @commentReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get commentReply;

  /// No description provided for @commentReplyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String commentReplyingTo(String name);

  /// No description provided for @commentSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get commentSend;

  /// No description provided for @notifCommentReply.
  ///
  /// In en, this message translates to:
  /// **'{name} replied to your comment'**
  String notifCommentReply(String name);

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

  /// No description provided for @circlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get circlesTitle;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersCount(int count);

  /// No description provided for @createCircle.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get createCircle;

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

  /// No description provided for @circleSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Group settings · {circle}'**
  String circleSettingsHeader(String circle);

  /// No description provided for @universalSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Universal settings'**
  String get universalSettingsHeader;

  /// No description provided for @circleManagement.
  ///
  /// In en, this message translates to:
  /// **'Group management'**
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

  /// No description provided for @circleName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get circleName;

  /// No description provided for @membersHeader.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String membersHeader(int count);

  /// No description provided for @leaveCircle.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveCircle;

  /// No description provided for @leaveCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {circle}?'**
  String leaveCircleTitle(String circle);

  /// No description provided for @leaveCircleBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll stop sharing your location with this group.'**
  String get leaveCircleBody;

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

  /// No description provided for @rastroTitle.
  ///
  /// In en, this message translates to:
  /// **'Rastro'**
  String get rastroTitle;

  /// No description provided for @rastroFeedHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get rastroFeedHeaderTitle;

  /// No description provided for @rastroYourSlot.
  ///
  /// In en, this message translates to:
  /// **'Your rastro'**
  String get rastroYourSlot;

  /// No description provided for @rastroAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Create rastro'**
  String get rastroAddTooltip;

  /// No description provided for @rastroViewOwnOption.
  ///
  /// In en, this message translates to:
  /// **'View my rastro'**
  String get rastroViewOwnOption;

  /// No description provided for @rastroRecordNewOption.
  ///
  /// In en, this message translates to:
  /// **'Record new rastro'**
  String get rastroRecordNewOption;

  /// No description provided for @rastroRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'New rastro'**
  String get rastroRecordTitle;

  /// No description provided for @rastroRecordHint.
  ///
  /// In en, this message translates to:
  /// **'Silent looping video · 3 to 5 seconds'**
  String get rastroRecordHint;

  /// No description provided for @rastroDurationTooShort.
  ///
  /// In en, this message translates to:
  /// **'Record at least 3 seconds.'**
  String get rastroDurationTooShort;

  /// No description provided for @rastroDurationTooLong.
  ///
  /// In en, this message translates to:
  /// **'Video must be at most 5 seconds.'**
  String get rastroDurationTooLong;

  /// No description provided for @rastroHoldToRecord.
  ///
  /// In en, this message translates to:
  /// **'Hold to record (3 to 5 s)'**
  String get rastroHoldToRecord;

  /// No description provided for @rastroStopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get rastroStopRecording;

  /// No description provided for @rastroPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get rastroPublish;

  /// No description provided for @rastroSelectGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose group'**
  String get rastroSelectGroupTitle;

  /// No description provided for @rastroRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get rastroRetake;

  /// No description provided for @rastroCompressing.
  ///
  /// In en, this message translates to:
  /// **'Optimizing video...'**
  String get rastroCompressing;

  /// No description provided for @rastroCompressionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not compress the video. Please try again.'**
  String get rastroCompressionFailed;

  /// No description provided for @rastroUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading rastro...'**
  String get rastroUploading;

  /// No description provided for @rastroPublished.
  ///
  /// In en, this message translates to:
  /// **'Rastro live for 24h'**
  String get rastroPublished;

  /// No description provided for @rastroDeleted.
  ///
  /// In en, this message translates to:
  /// **'Rastro deleted'**
  String get rastroDeleted;

  /// No description provided for @rastroDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete rastro?'**
  String get rastroDeleteConfirmTitle;

  /// No description provided for @rastroDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed immediately for the whole group.'**
  String get rastroDeleteConfirmBody;

  /// No description provided for @rastroExpiresBadge.
  ///
  /// In en, this message translates to:
  /// **'24h · Muted'**
  String get rastroExpiresBadge;

  /// No description provided for @rastroCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable on this device.'**
  String get rastroCameraUnavailable;

  /// No description provided for @rastroSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up or down'**
  String get rastroSwipeHint;

  /// No description provided for @rastroVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video unavailable right now.'**
  String get rastroVideoUnavailable;

  /// No description provided for @rastroOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get rastroOptions;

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

  /// No description provided for @checkInSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkInSheetTitle;

  /// No description provided for @checkInSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places or addresses'**
  String get checkInSearchHint;

  /// No description provided for @checkInNearbyPlaces.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get checkInNearbyPlaces;

  /// No description provided for @checkInCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get checkInCurrentLocation;

  /// No description provided for @checkInCustomPlaceAction.
  ///
  /// In en, this message translates to:
  /// **'Use custom name'**
  String get checkInCustomPlaceAction;

  /// No description provided for @checkInCustomPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Place name (e.g. Corner Cafe)'**
  String get checkInCustomPlaceHint;

  /// No description provided for @checkInLocationError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your current location.'**
  String get checkInLocationError;

  /// No description provided for @checkInNoPlacesFound.
  ///
  /// In en, this message translates to:
  /// **'No places found. You can use a custom name.'**
  String get checkInNoPlacesFound;

  /// No description provided for @checkInCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment (optional)'**
  String get checkInCommentHint;

  /// No description provided for @checkInAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get checkInAddPhoto;

  /// No description provided for @checkInAddRastro.
  ///
  /// In en, this message translates to:
  /// **'Rastro'**
  String get checkInAddRastro;

  /// No description provided for @checkInRastroAttached.
  ///
  /// In en, this message translates to:
  /// **'Rastro attached'**
  String get checkInRastroAttached;

  /// No description provided for @checkInShareWith.
  ///
  /// In en, this message translates to:
  /// **'Share with'**
  String get checkInShareWith;

  /// No description provided for @checkInPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish check-in'**
  String get checkInPublish;

  /// No description provided for @checkInPublishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing...'**
  String get checkInPublishing;

  /// No description provided for @checkInViewOnMap.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get checkInViewOnMap;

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

  /// No description provided for @rastroCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment'**
  String get rastroCommentHint;

  /// No description provided for @notifPublishingCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Publishing check-in'**
  String get notifPublishingCheckInTitle;

  /// No description provided for @notifPublishingRastroTitle.
  ///
  /// In en, this message translates to:
  /// **'Publishing rastro'**
  String get notifPublishingRastroTitle;

  /// No description provided for @notifPublishingBody.
  ///
  /// In en, this message translates to:
  /// **'Your post is being generated...'**
  String get notifPublishingBody;

  /// No description provided for @notifCheckInPublishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in published'**
  String get notifCheckInPublishedTitle;

  /// No description provided for @notifCheckInPublishedBody.
  ///
  /// In en, this message translates to:
  /// **'Your check-in is now live on the feed.'**
  String get notifCheckInPublishedBody;

  /// No description provided for @notifRastroPublishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Rastro published'**
  String get notifRastroPublishedTitle;

  /// No description provided for @notifRastroPublishedBody.
  ///
  /// In en, this message translates to:
  /// **'Your rastro is now live on the feed.'**
  String get notifRastroPublishedBody;

  /// No description provided for @notifPublishFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Publishing failed'**
  String get notifPublishFailedTitle;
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
