/// Map presentation properties (tiles, zoom levels, sheet snap points).
abstract final class MapTokens {
  static const String tileUrlStandard = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String tileUrlSatellite =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
  static const String userAgentPackage = 'com.alienssyndicate.bruci';
  static const double defaultZoom = 15;
  static const double memberFocusZoom = 16;
  static const double circleOverviewMaxZoom = 16;
  static const double minZoom = 3;
  static const double maxZoom = 19;
  static const double worldZoom = 3;
  static const double fitPadding = 72;
  static const double sheetMinSize = 0.18;
  static const double sheetInitialSize = 0.40;
  static const double sheetMaxSize = 0.92;
  static const List<double> sheetSnapSizes = <double>[0.18, 0.40, 0.92];
}
