import 'package:bruci/data/models/app_settings.dart';
import 'package:bruci/domain/map/map_layer_resolver.dart';
import 'package:bruci/domain/map/overlay_visibility.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MapLayerResolver', () {
    const MapLayerResolver r = MapLayerResolver();

    test('manual styles ignore zoom', () {
      expect(r.resolve(MapStyle.standard, 19, ResolvedMapLayer.satellite),
          ResolvedMapLayer.street);
      expect(r.resolve(MapStyle.satellite, 3, ResolvedMapLayer.street),
          ResolvedMapLayer.satellite);
    });

    test('automatic starts on street and switches above the enter threshold', () {
      expect(r.resolve(MapStyle.automatic, 15, ResolvedMapLayer.street),
          ResolvedMapLayer.street);
      expect(r.resolve(MapStyle.automatic, 17.4, ResolvedMapLayer.street),
          ResolvedMapLayer.street);
      expect(r.resolve(MapStyle.automatic, 17.5, ResolvedMapLayer.street),
          ResolvedMapLayer.satellite);
    });

    test('hysteresis: between thresholds the previous layer is kept', () {
      expect(r.resolve(MapStyle.automatic, 17, ResolvedMapLayer.satellite),
          ResolvedMapLayer.satellite);
      expect(r.resolve(MapStyle.automatic, 17, ResolvedMapLayer.street),
          ResolvedMapLayer.street);
      expect(r.resolve(MapStyle.automatic, 16.5, ResolvedMapLayer.satellite),
          ResolvedMapLayer.street);
    });
  });

  group('OverlayVisibility', () {
    test('hides on gesture and restores one delay after the last gesture', () async {
      final OverlayVisibility v =
          OverlayVisibility(restoreDelay: const Duration(milliseconds: 60));
      addTearDown(v.dispose);
      expect(v.visible, isTrue);
      v.gesture();
      expect(v.visible, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      v.gesture(); // novo gesto reinicia a contagem
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(v.visible, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(v.visible, isTrue);
    });

    test('notifies only on real changes', () {
      final OverlayVisibility v = OverlayVisibility();
      addTearDown(v.dispose);
      int n = 0;
      v.addListener(() => n++);
      v.gesture();
      v.gesture();
      expect(n, 1);
    });
  });
}
