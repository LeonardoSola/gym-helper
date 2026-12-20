import 'dart:async';

import 'package:flutter/services.dart';

/// Talks to the Android side (see MainActivity.kt): rotary input and the
/// "rest is over" alert while the app is in the background.
///
/// Every call is best effort. Where there is no native side (tests, other
/// platforms) the calls do nothing and no rotary events arrive.
abstract final class NativeBridge {
  static const MethodChannel _channel = MethodChannel('repouset/native');

  static final StreamController<double> _rotary =
      StreamController<double>.broadcast(
        onListen: () => _channel.setMethodCallHandler(_handle),
      );

  /// Rotations of the watch crown or bezel, in logical pixels. Positive is
  /// clockwise.
  static Stream<double> get rotaryEvents => _rotary.stream;

  static Future<void> _handle(MethodCall call) async {
    if (call.method == 'rotary' && call.arguments is num) {
      _rotary.add((call.arguments as num).toDouble());
    }
  }

  /// Vibrates and shows a notification after [delay], unless cancelled
  /// first with [cancelRestAlert].
  static Future<void> scheduleRestAlert({
    required Duration delay,
    required String title,
    required String body,
    required String channelName,
  }) => _invoke('scheduleRestAlert', {
    'delayMs': delay.inMilliseconds,
    'title': title,
    'body': body,
    'channelName': channelName,
  });

  /// Cancels a pending alert and removes one already shown.
  static Future<void> cancelRestAlert() => _invoke('cancelRestAlert');

  /// Asks for the notification permission (Android 13 and later), which
  /// the background alert needs.
  static Future<void> requestNotificationPermission() =>
      _invoke('requestNotificationPermission');

  static Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // No native side here.
    } on PlatformException {
      // Best effort: the alert is a convenience.
    }
  }
}
