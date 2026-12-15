abstract final class MapTokens {
  /// Token público do Mapbox (pk.*). Seguro para embutir no app; nunca use um
  /// token secreto (sk.*).
  static const String mapboxAccessToken =
      'pk.eyJ1IjoiY2hhcmxlc3NhbnRvcyIsImEiOiJjbXhsNWdsZDAxNTYwMnlwdm05cG1sYWtuIn0.dqXI0m9AtFg6fspzJpksmA';
  static const String _mapboxTiles = 'https://api.mapbox.com/styles/v1';

  /// Tiles de 512 px exibidos a 256 dp: nítidos em telas Retina com um quarto
  /// das requisições de tiles 256 px `@2x`.
  static const int tileDimension = 512;
  static const double tileZoomOffset = -1;

  /// Anéis extras de tiles pré-carregados ao redor da tela durante o arraste.
  static const int tileKeepBuffer = 4;
  static const int tilePanBuffer = 2;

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

  /// Distância em tela abaixo da qual pins se agrupam em cluster (estimado).
  static const double clusterRadiusPx = 56;

  /// A partir deste zoom, clusters pequenos abrem seus membros em leque em vez
  /// de agrupar.
  static const double fanZoom = 18;
  static const int fanMaxMembers = 6;
  static const double fanRadiusPx = 44;

  /// Membros mais distantes que isto formam grupos separados ao enquadrar o
  /// círculo (o maior grupo é enquadrado; estimado).
  static const double groupLinkMeters = 100000;

  /// Duração do deslize = mín + distância * este fator, limitada pelos
  /// extremos (estimado).
  static const double pinSlideMillisPerMeter = 2;

  /// Fallback da extensão fechada do sheet no primeiro frame, antes da medição
  /// pela altura real da tela.
  static const double sheetMinSize = 0.18;
  static const double sheetMaxSize = 0.92;
}
