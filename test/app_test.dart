import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repouset/main.dart';
import 'package:repouset/pages/rest_picker_page.dart';
import 'package:repouset/pages/session_page.dart';
import 'package:repouset/services/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_utils.dart';

void main() {
  late AppPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await AppPreferences.load();
  });

  Future<void> pumpApp(WidgetTester tester, {bool phone = false}) async {
    phone ? usePhoneScreen(tester) : useWatchScreen(tester);
    await tester.pumpWidget(RepousetApp(preferences: preferences));
  }

  testWidgets('watch home shows three presets and a custom option', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final seconds in [45, 60, 90]) {
      expect(find.byKey(Key('preset-$seconds')), findsOneWidget);
    }
    expect(find.byKey(const Key('preset-120')), findsNothing);
    expect(find.byKey(const Key('preset-custom')), findsOneWidget);
  });

  testWidgets('phone home shows four presets and a custom option', (
    tester,
  ) async {
    await pumpApp(tester, phone: true);
    for (final seconds in [45, 60, 90, 120]) {
      expect(find.byKey(Key('preset-$seconds')), findsOneWidget);
    }
    expect(find.text('Quanto de descanso?'), findsOneWidget);
    expect(find.byKey(const Key('privacy-link')), findsOneWidget);
    expect(find.byKey(const Key('preset-custom')), findsOneWidget);
  });

  testWidgets('a preset opens a session and is remembered as the last rest', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('preset-90')));
    await tester.pumpAndSettle();

    final page = tester.widget<SessionPage>(find.byType(SessionPage));
    expect(page.restDuration, const Duration(seconds: 90));
    expect(preferences.lastRest, const Duration(seconds: 90));

    // Back on the home screen the preset is marked as the last one used.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('último'), findsOneWidget);
  });

  testWidgets(
    'the custom picker starts at the last rest and covers 10 s to 5 min',
    (tester) async {
      await preferences.setLastRest(const Duration(seconds: 75));
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('preset-custom')));
      await tester.pumpAndSettle();
      expect(find.byType(RestPickerPage), findsOneWidget);
      expect(RestPickerPage.values.first, const Duration(seconds: 10));
      expect(RestPickerPage.values.last, const Duration(minutes: 5));

      await tester.tap(find.byKey(const Key('rest-picker-start')));
      await tester.pumpAndSettle();

      final page = tester.widget<SessionPage>(find.byType(SessionPage));
      expect(page.restDuration, const Duration(seconds: 75));

      // The picker is replaced, so going back returns to the home screen.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('preset-45')), findsOneWidget);
    },
  );

  testWidgets('turning the watch crown moves the picker wheel', (tester) async {
    await preferences.setLastRest(const Duration(seconds: 60));
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('preset-custom')));
    await tester.pumpAndSettle();

    Future<void> rotate(double delta) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'repouset/native',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('rotary', delta),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    await rotate(40); // one notch clockwise: +5 s
    await rotate(40);
    await rotate(-40); // and one back
    await tester.tap(find.byKey(const Key('rest-picker-start')));
    await tester.pumpAndSettle();

    final page = tester.widget<SessionPage>(find.byType(SessionPage));
    expect(page.restDuration, const Duration(seconds: 65));
  });

  test('the picker snaps any rest to its 5 second steps and limits', () {
    expect(RestPickerPage.indexOf(const Duration(seconds: 3)), 0);
    expect(
      RestPickerPage.values[RestPickerPage.indexOf(
        const Duration(seconds: 62),
      )],
      const Duration(seconds: 60),
    );
    expect(
      RestPickerPage.indexOf(const Duration(minutes: 9)),
      RestPickerPage.values.length - 1,
    );
  });
}
