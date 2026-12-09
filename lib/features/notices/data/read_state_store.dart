import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the ids of read notices on the device, so read state survives a
/// restart even though the mock server's memory does not.
class ReadStateStore {
  ReadStateStore(this._prefs);

  static const _key = 'notice_read_ids';

  final SharedPreferences _prefs;

  Set<String> readIds() =>
      (_prefs.getStringList(_key) ?? const <String>[]).toSet();

  Future<void> addAll(Iterable<String> ids) async {
    final merged = readIds()..addAll(ids);
    await _prefs.setStringList(_key, merged.toList());
  }
}
