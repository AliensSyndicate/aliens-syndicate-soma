/// Map presentation properties (tiles, zoom levels, sheet snap points).
abstract final class MapTokens {
  /// Public Mapbox token (pk.*). Safe to ship in the app; never put a secret (sk.*) token here.
  static const String mapboxAccessToken =
      'pk.eyJ1IjoiY2hhcmxlc3NhbnRvcyIsImEiOiJjbXhsNWdsZDAxNTYwMnlwdm05cG1sYWtuIn0.dqXI0m9AtFg6fspzJpksmA';
  static const String _mapboxTiles = 'https://api.mapbox.com/styles/v1';

  /// Raster tiles are 512 px, shown at 256 dp (see [tileDimension] and
  /// [tileZoomOffset]): sharp on retina screens with a quarter of the requests
  /// of 256 px `@2x` tiles, so the map fills in much faster while dragging.
  static const int tileDimension = 512;
  static const double tileZoomOffset = -1;

  /// Extra rings of tiles kept loaded around the screen while panning, so the
  /// edge is already drawn when the finger gets there.
  static const int tileKeepBuffer = 4;
  static const int tilePanBuffer = 2;

  /// Dark map (mapbox/dark-v11) used for the standard view.
  static const String tileUrlStandard =
      '$_mapboxTiles/mapbox/dark-v11/tiles/512/{z}/{x}/{y}?access_token=$mapboxAccessToken';
  static const String tileUrlSatellite =
      '$_mapboxTiles/mapbox/satellite-streets-v12/tiles/512/{z}/{x}/{y}?access_token=$mapboxAccessToken';
  static const String userAgentPackage = 'com.alienssyndicate.bruci';
  static const double defaultZoom = 15;
  static const double memberFocusZoom = 16;
  static const double circleOverviewMaxZoom = 16;
  static const double minZoom = 3;
  static const double maxZoom = 19;
  static const double worldZoom = 3;
  static const double fitPadding = 72;

  /// Pins closer than this on screen merge into a cluster (estimated).
  static const double clusterRadiusPx = 56;

  /// From this zoom a small cluster fans its members out instead of merging.
  static const double fanZoom = 18;
  static const int fanMaxMembers = 6;
  static const double fanRadiusPx = 44;

  /// Members farther apart than this are different groups when framing the
  /// whole circle: the biggest group is framed (estimated).
  static const double groupLinkMeters = 100000;

  /// Sliding duration = min + distance * this, clamped (estimated).
  static const double pinSlideMillisPerMeter = 2;

  /// Fallback for the closed stage's extent, used only for the first frame
  /// before [MapTokens] can be measured against the real screen height.
  static const double sheetMinSize = 0.18;
  static const double sheetMaxSize = 0.92;
}
