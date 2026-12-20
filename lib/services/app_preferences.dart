import 'package:shared_preferences/shared_preferences.dart';

/// Settings remembered between sessions: the last rest time, whether the
/// next set starts automatically, and whether notifications were asked for.
class AppPreferences {
  AppPreferences(this._prefs);

  static const _lastRestKey = 'last_rest_seconds';
  static const _autoRestartKey = 'auto_restart';
  static const _notificationsAskedKey = 'notifications_asked';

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

  /// Whether the notification permission was already requested once, so
  /// the app does not ask at the start of every session.
  bool get notificationsAsked =>
      _prefs.getBool(_notificationsAskedKey) ?? false;

  Future<void> setNotificationsAsked() =>
      _prefs.setBool(_notificationsAskedKey, true);
}
