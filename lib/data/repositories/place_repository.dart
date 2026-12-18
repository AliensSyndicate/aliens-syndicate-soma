import 'dart:typed_data';

import '../models/place.dart';
import '../models/place_alert.dart';

/// Locais pertencem a quem os criou (privados por padrão: "Somente eu"). O dono
/// escolhe os grupos que também os enxergam; cada grupo guarda uma cópia
/// (`placeShares`) que o dono mantém em dia.
abstract interface class PlaceRepository {
  /// Locais compartilhados com [groupId] (as cópias do grupo).
  Stream<List<Place>> watchPlaces(String groupId);

  /// Todos os locais do próprio usuário, compartilhados ou não.
  Stream<List<Place>> watchOwnPlaces(String uid);

  /// Grava o local do dono e ajusta as cópias: cria/atualiza nos grupos de
  /// [Place.sharedGroupIds] e remove (com os alertas) dos que saíram em
  /// relação a [previousShared].
  Future<Place> saveOwnPlace(
    Place place, {
    List<String> previousShared = const <String>[],
  });

  /// Apaga o local do dono e todas as suas cópias.
  Future<void> deleteOwnPlace(Place place);

  Stream<List<PlaceAlert>> watchAlerts(String groupId);

  Future<void> saveAlert(PlaceAlert alert);

  String newPlaceId(String uid);

  /// Envia a foto do local e devolve a URL (o chamador grava no local).
  Future<String> uploadPlacePhoto(String uid, String placeId, Uint8List bytes);
}
