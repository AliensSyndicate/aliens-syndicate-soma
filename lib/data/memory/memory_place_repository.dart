import 'dart:typed_data';

import '../models/place.dart';
import '../models/place_alert.dart';
import '../repositories/place_repository.dart';
import 'memory_store.dart';

class MemoryPlaceRepository implements PlaceRepository {
  /// Locais dos donos (`groupId` vazio).
  final MemoryCollection<Place> owned = MemoryCollection<Place>();

  /// Cópias por grupo, com chave `groupId/placeId`.
  final MemoryCollection<Place> shares = MemoryCollection<Place>();
  final MemoryCollection<PlaceAlert> alerts = MemoryCollection<PlaceAlert>();

  @override
  Stream<List<Place>> watchPlaces(String groupId) => shares.watch(
    (Iterable<Place> all) =>
        all.where((Place p) => p.groupId == groupId).toList()
          ..sort((Place a, Place b) => a.createdAt.compareTo(b.createdAt)),
  );

  @override
  Stream<List<Place>> watchOwnPlaces(String uid) => owned.watch(
    (Iterable<Place> all) =>
        all.where((Place p) => p.createdBy == uid).toList()
          ..sort((Place a, Place b) => a.createdAt.compareTo(b.createdAt)),
  );

  @override
  String newPlaceId(String uid) => owned.newId('place');

  @override
  Future<String> uploadPlacePhoto(String uid, String placeId, Uint8List bytes) async =>
      'memory://place/$uid/$placeId/${bytes.length}';

  @override
  Future<Place> saveOwnPlace(
    Place place, {
    List<String> previousShared = const <String>[],
  }) async {
    final Place master = place.copyWith(groupId: '');
    owned.put(master.id, master);
    for (final String g in master.sharedGroupIds) {
      shares.put(
        '$g/${master.id}',
        master.copyWith(groupId: g, sharedGroupIds: const <String>[]),
      );
    }
    for (final String g in previousShared) {
      if (master.sharedGroupIds.contains(g)) continue;
      shares.remove('$g/${master.id}');
      alerts.removeWhere(
        (String _, PlaceAlert a) => a.placeId == master.id && a.groupId == g,
      );
    }
    return master;
  }

  @override
  Future<void> deleteOwnPlace(Place place) async {
    owned.remove(place.id);
    shares.removeWhere((String _, Place p) => p.id == place.id);
    alerts.removeWhere((String _, PlaceAlert a) => a.placeId == place.id);
  }

  @override
  Stream<List<PlaceAlert>> watchAlerts(String groupId) => alerts.watch(
    (Iterable<PlaceAlert> all) =>
        all.where((PlaceAlert a) => a.groupId == groupId).toList(),
  );

  @override
  Future<void> saveAlert(PlaceAlert alert) async => alerts.put(alert.id, alert);
}
