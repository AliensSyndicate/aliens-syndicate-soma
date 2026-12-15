import 'package:flutter/foundation.dart';

enum HomeTab { home, feed, groups, connections, profile }

enum SheetTab { people, places }

/// UI state of the home shell: the active navigation tab, the sheet tab and
/// the member selected on the map.
class HomeController extends ChangeNotifier {
  HomeTab _tab = HomeTab.home;
  SheetTab _sheetTab = SheetTab.people;
  String? _selectedMemberUid;
  int _focusRequest = 0;
  int _expandSheetRequest = 0;
  bool _hasUnreadNotifications = false;
  final List<String> _recentMemberUids = <String>[];
  final List<String> _recentPlaceIds = <String>[];

  static const int maxRecentItems = 5;

  HomeTab get tab => _tab;
  SheetTab get sheetTab => _sheetTab;
  String? get selectedMemberUid => _selectedMemberUid;
  bool get hasUnreadNotifications => _hasUnreadNotifications;
  List<String> get recentMemberUids => List<String>.unmodifiable(_recentMemberUids);
  List<String> get recentPlaceIds => List<String>.unmodifiable(_recentPlaceIds);

  /// Increments whenever the map should re-frame (selection).
  int get focusRequest => _focusRequest;

  /// Increments whenever the connections sheet should open fully (the
  /// Connections button of the bottom nav).
  int get expandSheetRequest => _expandSheetRequest;

  void selectTab(HomeTab tab) {
    if (_tab == tab) return;
    _tab = tab;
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
    if (_hasUnreadNotifications == value) return;
    _hasUnreadNotifications = value;
    notifyListeners();
  }

  /// Selects a person and frames the map on them. Clearing the selection
  /// (uid null) only drops the panel; the map stays where it is.
  void selectMember(String? uid) {
    _selectedMemberUid = uid;
    if (uid != null) _focusRequest++;
    notifyListeners();
  }

  /// Records a member picked from search so they appear under Recents -> People.
  void recordRecentMember(String uid) {
    _recentMemberUids
      ..remove(uid)
      ..insert(0, uid);
    if (_recentMemberUids.length > maxRecentItems) {
      _recentMemberUids.removeRange(maxRecentItems, _recentMemberUids.length);
    }
    notifyListeners();
  }

  /// Records a place picked from search so it appears under Recents -> Places.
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
