import 'package:flutter/painting.dart';

abstract final class MapTokens {
  /// Mapa padrão no visual escuro do Uber, só nos tiles: terreno ~#1C1C1C,
  /// vias ~#363636, água ~#0F0F0F e rótulos cinza-claros; tudo neutro, e só a
  /// rota e os pins do app (lima) têm cor.
  ///
  /// A base é o `dark-v11` (terreno 0,16, vias 0,24, água 0,12, medidos em um
  /// tile real). O filtro tira o leve tom de cor e dá mais contraste
  /// (`saída = 1,3 * luminância - 0,10`), com o terreno indo a #1C1C1C. O
  /// satélite não passa por ele.
  static const double _uberGain = 1.3;
  static const double _uberOffset = -0.10 * 255;
  static const ColorFilter tileTone = ColorFilter.matrix(<double>[
    _uberGain * 0.2126, _uberGain * 0.7152, _uberGain * 0.0722, 0, _uberOffset, //
    _uberGain * 0.2126, _uberGain * 0.7152, _uberGain * 0.0722, 0, _uberOffset,
    _uberGain * 0.2126, _uberGain * 0.7152, _uberGain * 0.0722, 0, _uberOffset,
    0, 0, 0, 1, 0,
  ]);

  /// Tom claro (paleta oficial) da imagem de fundo da tela de boas-vindas, que
  /// segue com a interface clara: inverte a luminância do mapa escuro
  /// (`saída = 1,29 - 3 * luminância`), terreno ~#CECECE e rótulos pretos.
  static const double _welcomeGain = 3;
  static const double _welcomeOffset = 1.29 * 255;
  static const ColorFilter welcomeTone = ColorFilter.matrix(<double>[
    -_welcomeGain * 0.2126, -_welcomeGain * 0.7152, -_welcomeGain * 0.0722, 0, _welcomeOffset, //
    -_welcomeGain * 0.2126, -_welcomeGain * 0.7152, -_welcomeGain * 0.0722, 0, _welcomeOffset,
    -_welcomeGain * 0.2126, -_welcomeGain * 0.7152, -_welcomeGain * 0.0722, 0, _welcomeOffset,
    0, 0, 0, 1, 0,
  ]);

  /// Token público do Mapbox (pk.*). Seguro para embutir no app; nunca use um
  /// token secreto (sk.*).
  static const String mapboxAccessToken =
      'pk.eyJ1IjoiY2hhcmxlc3NhbnRvcyIsImEiOiJjbXhxdWs0aXcwcnBsMnlweDFsbzMzODAxIn0.zVF7EJW7RxfLtIFv7PuelQ';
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
