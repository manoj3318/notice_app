import 'package:flutter/foundation.dart';

/// Debug switches that make the mock API misbehave on demand.
///
/// `failNextLoad` and `failNextSave` fire once and reset themselves, so a
/// Retry afterwards succeeds. `emptyResponse` stays on until switched off.
class DebugFailureSwitch extends ChangeNotifier {
  bool _failNextLoad = false;
  bool _failNextSave = false;
  bool _emptyResponse = false;

  bool get failNextLoad => _failNextLoad;
  bool get failNextSave => _failNextSave;
  bool get emptyResponse => _emptyResponse;

  set failNextLoad(bool value) {
    if (_failNextLoad == value) return;
    _failNextLoad = value;
    notifyListeners();
  }

  set failNextSave(bool value) {
    if (_failNextSave == value) return;
    _failNextSave = value;
    notifyListeners();
  }

  set emptyResponse(bool value) {
    if (_emptyResponse == value) return;
    _emptyResponse = value;
    notifyListeners();
  }

  /// Returns true (once) if the next load should fail.
  bool consumeLoadFailure() {
    if (!_failNextLoad) return false;
    _failNextLoad = false;
    notifyListeners();
    return true;
  }

  /// Returns true (once) if the next save should fail.
  bool consumeSaveFailure() {
    if (!_failNextSave) return false;
    _failNextSave = false;
    notifyListeners();
    return true;
  }
}
