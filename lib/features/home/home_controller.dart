import 'package:flutter/foundation.dart';

enum SheetTab { people, places }

/// UI state of the home shell: the sheet tab and the member
/// selected on the map.
class HomeController extends ChangeNotifier {
  SheetTab _sheetTab = SheetTab.people;
  String? _selectedMemberUid;
  int _focusRequest = 0;
  int _expandSheetRequest = 0;

  SheetTab get sheetTab => _sheetTab;
  String? get selectedMemberUid => _selectedMemberUid;

  /// Increments whenever the map should re-frame (selection).
  int get focusRequest => _focusRequest;

  /// Increments whenever the connections sheet should open fully (the
  /// Connections button of the bottom nav).
  int get expandSheetRequest => _expandSheetRequest;

  void selectSheetTab(SheetTab tab) {
    _sheetTab = tab;
    notifyListeners();
  }

  void requestExpandSheet() {
    _expandSheetRequest++;
    notifyListeners();
  }

  /// Selects a person and frames the map on them. Clearing the selection
  /// (uid null) only drops the panel; the map stays where it is.
  void selectMember(String? uid) {
    _selectedMemberUid = uid;
    if (uid != null) _focusRequest++;
    notifyListeners();
  }
}
