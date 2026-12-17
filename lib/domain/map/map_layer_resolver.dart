import '../../data/models/app_settings.dart';

/// Camada de tiles efetivamente exibida.
enum ResolvedMapLayer { street, satellite }

/// Decide a camada do modo [MapStyle.automatic] com histerese: entra no
/// satélite acima de [enterSatelliteZoom] e só volta para a rua abaixo de
/// [exitSatelliteZoom]. Os limiares são parâmetros configuráveis, não valores
/// definitivos (ver spec, seção 13).
class MapLayerResolver {
  const MapLayerResolver({
    this.enterSatelliteZoom = 17.5,
    this.exitSatelliteZoom = 16.5,
  }) : assert(exitSatelliteZoom < enterSatelliteZoom);

  final double enterSatelliteZoom;
  final double exitSatelliteZoom;

  /// Camada para [style] no [zoom] atual, dado o [previous] resolvido.
  ResolvedMapLayer resolve(
    MapStyle style,
    double zoom,
    ResolvedMapLayer previous,
  ) => switch (style) {
    MapStyle.standard => ResolvedMapLayer.street,
    MapStyle.satellite => ResolvedMapLayer.satellite,
    // Automático começa em Rua e só troca ao cruzar os limiares.
    MapStyle.automatic =>
      previous == ResolvedMapLayer.street
          ? (zoom >= enterSatelliteZoom
                ? ResolvedMapLayer.satellite
                : ResolvedMapLayer.street)
          : (zoom <= exitSatelliteZoom
                ? ResolvedMapLayer.street
                : ResolvedMapLayer.satellite),
  };
}
