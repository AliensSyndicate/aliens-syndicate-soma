import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../services/platform/sharing_tile.dart';
import 'group_controller.dart';

class SharingTileSync with WidgetsBindingObserver {
  SharingTileSync({
    required GroupController groups,
    required SharingTile tile,
  }) : _groups = groups,
       _tile = tile {
    _groups.addListener(_onGroupsChanged);
    _tile.onRequest = () => unawaited(_applyPending());
    WidgetsFlutterBinding.ensureInitialized().addObserver(this);
    _onGroupsChanged();
  }

  final GroupController _groups;
  final SharingTile _tile;
  bool? _published;
  bool _applying = false;

  void _onGroupsChanged() {
    if (!_groups.sharingLoaded) return;
    // Aplica toque feito no tile com o app fechado assim que os círculos carregam.
    unawaited(_applyPending());
    _publish();
  }

  void _publish() {
    final bool sharing = _groups.sharingAnywhere;
    if (sharing == _published) return;
    _published = sharing;
    unawaited(_tile.publish(sharing: sharing));
  }

  Future<void> _applyPending() async {
    if (_applying || !_groups.sharingLoaded) return;
    _applying = true;
    try {
      final bool? wanted = await _tile.takePending();
      if (wanted != null && wanted != _groups.sharingAnywhere) {
        await _groups.setSharingEverywhere(wanted);
      }
    } on Object catch (e) {
      debugPrint('Sharing tile request failed: $e');
      // Reverte o estado visual do tile para o valor real em caso de erro.
      _published = null;
      _publish();
    } finally {
      _applying = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_applyPending());
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _groups.removeListener(_onGroupsChanged);
    _tile.onRequest = null;
  }
}
