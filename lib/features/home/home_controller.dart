import 'package:flutter/foundation.dart';

/// Abas da barra principal, na ordem exibida.
enum HomeTab { home, connections, groups, notifications, profile }

enum SheetTab { people, places }

class HomeController extends ChangeNotifier {
  HomeTab _tab = HomeTab.home;
  SheetTab _sheetTab = SheetTab.people;
  String? _selectedMemberUid;
  int _focusRequest = 0;
  int _expandSheetRequest = 0;
  bool _hasUnreadNotifications = false;
  final Set<String> _readNotificationIds = <String>{};
  final List<String> _recentMemberUids = <String>[];
  final List<String> _recentPlaceIds = <String>[];

  static const int maxRecentItems = 5;

  HomeTab get tab => _tab;
  SheetTab get sheetTab => _sheetTab;
  String? get selectedMemberUid => _selectedMemberUid;
  bool get hasUnreadNotifications => _hasUnreadNotifications;
  List<String> get recentMemberUids =>
      List<String>.unmodifiable(_recentMemberUids);
  List<String> get recentPlaceIds => List<String>.unmodifiable(_recentPlaceIds);

  int get focusRequest => _focusRequest;

  int get expandSheetRequest => _expandSheetRequest;

  void selectTab(HomeTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    // Abrir a aba de notificações equivale a ver o que chegou.
    if (tab == HomeTab.notifications) _hasUnreadNotifications = false;
    notifyListeners();
  }

  void selectSheetTab(SheetTab tab) {
    _sheetTab = tab;
    notifyListeners();
  }

  void requestExpandSheet() {
    _expandSheetRequest++;
    notifyListeners();
  }

  void setHasUnreadNotifications(bool value) {
    // Com a aba aberta, o que chega já aparece na lista: sem bolinha.
    if (value && _tab == HomeTab.notifications) return;
    if (_hasUnreadNotifications == value) return;
    _hasUnreadNotifications = value;
    notifyListeners();
  }

  bool isNotificationRead(String eventId) =>
      _readNotificationIds.contains(eventId);

  void markNotificationRead(String eventId) {
    if (!_readNotificationIds.add(eventId)) return;
    notifyListeners();
  }

  /// Limpar a seleção (uid nulo) fecha o painel sem mover o mapa.
  void selectMember(String? uid) {
    _selectedMemberUid = uid;
    if (uid != null) _focusRequest++;
    notifyListeners();
  }

  void recordRecentMember(String uid) {
    _recentMemberUids
      ..remove(uid)
      ..insert(0, uid);
    if (_recentMemberUids.length > maxRecentItems) {
      _recentMemberUids.removeRange(maxRecentItems, _recentMemberUids.length);
    }
    notifyListeners();
  }

  void recordRecentPlace(String placeId) {
    _recentPlaceIds
      ..remove(placeId)
      ..insert(0, placeId);
    if (_recentPlaceIds.length > maxRecentItems) {
      _recentPlaceIds.removeRange(maxRecentItems, _recentPlaceIds.length);
    }
    notifyListeners();
  }
}
