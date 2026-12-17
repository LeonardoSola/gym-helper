import 'package:shared_preferences/shared_preferences.dart';

/// Settings remembered between sessions: the last rest time and whether the
/// next set starts automatically.
class AppPreferences {
  AppPreferences(this._prefs);

  static const _lastRestKey = 'last_rest_seconds';
  static const _autoRestartKey = 'auto_restart';

  final SharedPreferences _prefs;

  static Future<AppPreferences> load() async =>
      AppPreferences(await SharedPreferences.getInstance());

  /// The rest time used last, or `null` before the first session.
  Duration? get lastRest {
    final seconds = _prefs.getInt(_lastRestKey);
    return seconds == null ? null : Duration(seconds: seconds);
  }

  Future<void> setLastRest(Duration rest) =>
      _prefs.setInt(_lastRestKey, rest.inSeconds);

  bool get autoRestart => _prefs.getBool(_autoRestartKey) ?? false;

  Future<void> setAutoRestart(bool value) =>
      _prefs.setBool(_autoRestartKey, value);
}
