/// Generic component sizes (square dimensions unless noted).
abstract final class Sizes {
  static const double avatarXs = 24;
  static const double avatarSm = 32;
  static const double avatarMd = 44;
  static const double avatarLg = 64;
  static const double avatarXl = 96;
  /// Member pin. Reference app: 64 dp body, 56 dp picture, 78 dp halo; this
  /// app uses 8 dp less than those (56 / 52 / 70): a 2 dp frame around the
  /// picture, per the owner's request.
  static const double markerAvatar = 52;
  static const double markerBody = 56;
  static const double markerTip = 8;
  static const double markerBox = 96;
  static const double markerSelectedScale = 1.2;
  /// Pictures in a group pin: 30 dp, set 8 dp in from the corners of the
  /// 52 dp inner area so their corners stay inside the rounded frame.
  static const double clusterAvatar = 30;
  static const double clusterInset = 8;
  static const double clusterCountBadge = 22;

  /// Off-screen member pin on the screen border: same squircle shape as the
  /// map pin at half its height (32 dp). Box (room for the arrow), frame and
  /// picture.
  static const double edgeMarker = 48;
  static const double edgeBody = 32;
  static const double edgeAvatar = 28;
  static const double placeMarker = 34;
  static const double floatingButton = 44;
  /// Round button of the bottom bar.
  static const double navButton = 56;
  static const double checkbox = 22;
  static const double batteryBadgeWidth = 24;
  static const double batteryBadgeHeight = 12;
  static const double batteryTipWidth = 2;
  static const double batteryTipHeight = 5;
  static const double loader = 28;
  static const double loaderSmall = 18;
  static const double loaderStroke = 3;
  static const double emptyIllustration = 88;
  static const double brandMark = 72;
  static const double statusDot = 10;
  static const double carouselDot = 8;
  static const double carouselDotActive = 20;
  static const double routeDot = 10;
  static const double routeStroke = 4;
  static const double accuracyStroke = 1;
  static const double placeCenterPin = 40;
}
