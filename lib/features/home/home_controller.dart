import 'package:flutter/foundation.dart';

enum SheetTab { people, items, places }

/// UI state of the home shell: the sheet tab and the member
/// selected on the map.
class HomeController extends ChangeNotifier {
  SheetTab _sheetTab = SheetTab.people;
  String? _selectedMemberUid;
  int _focusRequest = 0;

  SheetTab get sheetTab => _sheetTab;
  String? get selectedMemberUid => _selectedMemberUid;

  /// Increments whenever the map should re-frame (selection).
  int get focusRequest => _focusRequest;

  void selectSheetTab(SheetTab tab) {
    _sheetTab = tab;
    notifyListeners();
  }

  void selectMember(String? uid) {
    _selectedMemberUid = uid;
    _focusRequest++;
    notifyListeners();
  }
}
