import 'package:flutter/foundation.dart';

enum HomeTab { location, feed, search, connections, profile }

enum SheetTab { people, items, places }

/// UI state of the home shell: current tab, the sheet tab and the member
/// selected on the map.
class HomeController extends ChangeNotifier {
  HomeTab _tab = HomeTab.location;
  SheetTab _sheetTab = SheetTab.people;
  String? _selectedMemberUid;
  int _focusRequest = 0;

  HomeTab get tab => _tab;
  SheetTab get sheetTab => _sheetTab;
  String? get selectedMemberUid => _selectedMemberUid;

  /// Increments whenever the map should re-frame (selection, recenter).
  int get focusRequest => _focusRequest;

  void selectTab(HomeTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }

  void selectSheetTab(SheetTab tab) {
    _sheetTab = tab;
    notifyListeners();
  }

  void selectMember(String? uid) {
    _selectedMemberUid = uid;
    _focusRequest++;
    notifyListeners();
  }

  void requestRecenter() {
    _focusRequest++;
    notifyListeners();
  }
}
