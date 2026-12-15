/// Tamanhos genéricos de componentes (dimensões quadradas, salvo indicação).
abstract final class Sizes {
  static const double avatarXs = 24;
  static const double avatarSm = 32;
  static const double avatarMd = 44;
  static const double avatarLg = 64;
  static const double avatarXl = 96;

  /// Pin de membro: 56 / 52 dp (8 dp menor que a referência, com moldura de
  /// 2 dp ao redor da foto).
  static const double markerAvatar = 52;
  static const double markerBody = 56;
  static const double markerTip = 8;
  static const double markerBox = 96;
  static const double markerSelectedScale = 1.2;

  /// Fotos no pin de grupo: 30 dp com recuo de 8 dp da área interna de 52 dp
  /// para não vazar dos cantos arredondados.
  static const double clusterAvatar = 30;
  static const double clusterInset = 8;
  static const double clusterCountBadge = 22;

  /// Pin de membro fora da tela: metade da altura do pin do mapa (32 dp);
  /// a caixa de 48 dp reserva espaço para a seta.
  static const double edgeMarker = 48;
  static const double edgeBody = 32;
  static const double edgeAvatar = 28;
  static const double placeMarker = 34;
  static const double floatingButton = 40;
  static const double navGap = 20;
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
