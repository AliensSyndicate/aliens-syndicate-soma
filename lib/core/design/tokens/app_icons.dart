import 'package:hugeicons/hugeicons.dart';

/// Hugeicons glyph data type.
typedef AppIconData = List<List<dynamic>>;

/// Every interface icon used by the app. Screens reference these semantic
/// names only; the glyph behind a name can be swapped here.
abstract final class AppIcons {
  static const AppIconData tabHome = HugeIcons.strokeRoundedHome09;
  static const AppIconData tabLocation = HugeIcons.strokeRoundedLocation01;
  static const AppIconData tabFeed = HugeIcons.strokeRoundedLocationCheck01;
  static const AppIconData tabGroups = HugeIcons.strokeRoundedUserGroup02;
  static const AppIconData tabConnections = HugeIcons.strokeRoundedPlugSocket;

  // Generic actions
  static const AppIconData back = HugeIcons.strokeRoundedArrowLeft01;
  static const AppIconData forward = HugeIcons.strokeRoundedArrowRight01;
  static const AppIconData chevronDown = HugeIcons.strokeRoundedArrowDown01;
  static const AppIconData chevronUp = HugeIcons.strokeRoundedArrowUp01;
  static const AppIconData close = HugeIcons.strokeRoundedCancel01;
  static const AppIconData add = HugeIcons.strokeRoundedPlusSign;
  static const AppIconData remove = HugeIcons.strokeRoundedMinusSign;
  static const AppIconData edit = HugeIcons.strokeRoundedEdit02;
  static const AppIconData description = HugeIcons.strokeRoundedTextAlignLeft;
  static const AppIconData delete = HugeIcons.strokeRoundedDelete02;
  static const AppIconData copy = HugeIcons.strokeRoundedCopy01;
  static const AppIconData share = HugeIcons.strokeRoundedShare01;
  static const AppIconData check = HugeIcons.strokeRoundedTick02;
  static const AppIconData checkCircle =
      HugeIcons.strokeRoundedCheckmarkCircle02;
  static const AppIconData search = HugeIcons.strokeRoundedSearch01;
  static const AppIconData more = HugeIcons.strokeRoundedMoreVertical;
  static const AppIconData options = HugeIcons.strokeRoundedMenu02;
  static const AppIconData refresh = HugeIcons.strokeRoundedRefresh;
  static const AppIconData info = HugeIcons.strokeRoundedInformationCircle;
  static const AppIconData help = HugeIcons.strokeRoundedHelpCircle;
  static const AppIconData lock = HugeIcons.strokeRoundedSquareLock01;
  static const AppIconData like = HugeIcons.strokeRoundedFavourite;
  static const AppIconData comment = HugeIcons.strokeRoundedThoughtBubble;
  static const AppIconData react = HugeIcons.strokeRoundedSmile;
  static const AppIconData rastro = HugeIcons.strokeRoundedPlay;
  static const AppIconData rastroCreate = HugeIcons.strokeRoundedPlus;

  // Map
  static const AppIconData settings = HugeIcons.strokeRoundedSettings01;
  static const AppIconData layers = HugeIcons.strokeRoundedMapsGlobal01;
  static const AppIconData mapLocation = HugeIcons.strokeRoundedLocation06;
  static const AppIconData recenter = HugeIcons.strokeRoundedTarget02;
  static const AppIconData checkIn = HugeIcons.strokeRoundedCheckmarkCircle02;
  static const AppIconData place = HugeIcons.strokeRoundedMapPin;
  static const AppIconData placeHome = HugeIcons.strokeRoundedHome01;
  static const AppIconData placeSchool = HugeIcons.strokeRoundedSchool;
  static const AppIconData placeWork = HugeIcons.strokeRoundedBuilding03;
  static const AppIconData address = HugeIcons.strokeRoundedLocation05;
  static const AppIconData directions = HugeIcons.strokeRoundedNavigation03;
  static const AppIconData history = HugeIcons.strokeRoundedClock01;
  static const AppIconData route = HugeIcons.strokeRoundedRoute01;
  static const AppIconData calendar = HugeIcons.strokeRoundedCalendar03;

  // People
  static const AppIconData user = HugeIcons.strokeRoundedUserCircle;
  static const AppIconData userAdd = HugeIcons.strokeRoundedUserAdd01;
  static const AppIconData userRemove = HugeIcons.strokeRoundedUserRemove01;
  static const AppIconData group = HugeIcons.strokeRoundedUserGroup;
  static const AppIconData admin = HugeIcons.strokeRoundedShieldUser;
  static const AppIconData camera = HugeIcons.strokeRoundedCamera01;
  static const AppIconData switchCamera = HugeIcons.strokeRoundedSwitchCamera;
  static const AppIconData scan = HugeIcons.strokeRoundedScan;
  static const AppIconData qrCode = HugeIcons.strokeRoundedQrCode01;

  // Status
  static const AppIconData batteryFull = HugeIcons.strokeRoundedBatteryFull;
  static const AppIconData batteryMedium =
      HugeIcons.strokeRoundedBatteryMedium01;
  static const AppIconData batteryLow = HugeIcons.strokeRoundedBatteryLow;
  static const AppIconData batteryCharging =
      HugeIcons.strokeRoundedBatteryCharging01;
  static const AppIconData offline = HugeIcons.strokeRoundedWifiOff01;
  static const AppIconData locationOff = HugeIcons.strokeRoundedLocationShare01;
  static const AppIconData phone = HugeIcons.strokeRoundedSmartPhone01;
  static const AppIconData warning = HugeIcons.strokeRoundedAlert02;

  // Safety & driving
  static const AppIconData crash = HugeIcons.strokeRoundedAmbulance;
  static const AppIconData contacts = HugeIcons.strokeRoundedCall02;
  static const AppIconData call = HugeIcons.strokeRoundedCall;
  static const AppIconData speed = HugeIcons.strokeRoundedDashboardSpeed01;
  static const AppIconData drive = HugeIcons.strokeRoundedCar05;
  static const AppIconData phoneUsage = HugeIcons.strokeRoundedSmartphone;
  static const AppIconData security = HugeIcons.strokeRoundedSecurityCheck;

  // Membership
  static const AppIconData crown = HugeIcons.strokeRoundedCrown02;
  static const AppIconData diamond = HugeIcons.strokeRoundedDiamond01;
  static const AppIconData star = HugeIcons.strokeRoundedStar;

  // Settings
  static const AppIconData notifications =
      HugeIcons.strokeRoundedNotification01;
  static const AppIconData account = HugeIcons.strokeRoundedUserCircle;
  static const AppIconData privacy = HugeIcons.strokeRoundedLockKey;
  static const AppIconData circleManagement =
      HugeIcons.strokeRoundedUserMultiple;
  static const AppIconData locationSharing =
      HugeIcons.strokeRoundedLocationUser01;
  static const AppIconData language = HugeIcons.strokeRoundedTranslate;
  static const AppIconData about = HugeIcons.strokeRoundedInformationCircle;
  static const AppIconData support = HugeIcons.strokeRoundedHelpCircle;
  static const AppIconData logout = HugeIcons.strokeRoundedLogout01;
  static const AppIconData email = HugeIcons.strokeRoundedMail01;
  static const AppIconData key = HugeIcons.strokeRoundedKey01;

  // Sign-in providers
  static const AppIconData google = HugeIcons.strokeRoundedGoogle;
  static const AppIconData apple = HugeIcons.strokeRoundedApple;
}
