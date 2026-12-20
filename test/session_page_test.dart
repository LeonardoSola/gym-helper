import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repouset/pages/session_page.dart';
import 'package:repouset/services/app_preferences.dart';
import 'package:repouset/theme/app_theme.dart';
import 'package:repouset/widgets/rest_ring.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_utils.dart';

void main() {
  late DateTime now;

  Future<void> pumpSession(
    WidgetTester tester, {
    int restSeconds = 30,
    bool phone = false,
    AppPreferences? preferences,
  }) async {
    phone ? usePhoneScreen(tester) : useWatchScreen(tester);
    now = DateTime(2026, 1, 1, 8);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        // A route below the session, so leaving it can be tested.
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open-session'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SessionPage(
                      restDuration: Duration(seconds: restSeconds),
                      preferences: preferences,
                      clock: () => now,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-session')));
    await tester.pumpAndSettle();
  }

  /// Moves both the fake wall clock and the widget test clock forward.
  Future<void> advance(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    await tester.pump(duration);
  }

  String text(Key key) {
    final widget = find.byKey(key).evaluate().single.widget as Text;
    return widget.data ?? widget.textSpan!.toPlainText();
  }

  Future<void> tapScreen(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('session-primary')));
    await tester.pump();
    // Let the side controls finish fading in.
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Swipes the watch session pager to [page] (0 = workout, 1 = auto mode).
  Future<void> swipeWatchToPage(WidgetTester tester, int page) async {
    final pager = find.byKey(const Key('session-watch-pager'));
    final offset = page == 1 ? const Offset(-300, 0) : const Offset(300, 0);
    await tester.fling(pager, offset, 1000);
    await tester.pumpAndSettle();
  }

  for (final phone in [false, true]) {
    final device = phone ? 'phone' : 'watch';

    testWidgets('$device: runs through a set, a rest and "one more"', (
      tester,
    ) async {
      await pumpSession(tester, phone: phone);
      expect(text(const Key('session-phase')), 'DESCANSO 30 s');

      await tapScreen(tester);
      await advance(tester, const Duration(seconds: 12));
      expect(text(const Key('session-phase')), 'SÉRIE 1');
      expect(text(const Key('session-timer')), '12');
      expect(text(const Key('session-sets')), '0 séries');

      await tapScreen(tester);
      await advance(tester, const Duration(milliseconds: 400));
      expect(text(const Key('session-phase')), 'DESCANSO');
      expect(text(const Key('session-timer')), '30');
      expect(text(const Key('session-sets')), '1 série');

      await advance(tester, const Duration(seconds: 10));
      expect(text(const Key('session-timer')), '20');

      await advance(tester, const Duration(seconds: 21));
      expect(text(const Key('session-phase')), 'MAIS UMA');
      expect(text(const Key('session-timer')), startsWith('+'));

      await tapScreen(tester);
      expect(text(const Key('session-phase')), 'SÉRIE 2');
    });

    testWidgets('$device: undo restores the set after an accidental tap', (
      tester,
    ) async {
      await pumpSession(tester, phone: phone);
      await tapScreen(tester);
      await advance(tester, const Duration(seconds: 5));
      await tapScreen(tester); // accidental

      await tester.tap(find.byKey(const Key('session-undo')));
      await tester.pump();

      expect(text(const Key('session-phase')), 'SÉRIE 1');
      expect(text(const Key('session-sets')), '0 séries');
    });

    testWidgets('$device: next exercise resets the sets', (tester) async {
      await pumpSession(tester, phone: phone);
      await tapScreen(tester);
      await tapScreen(tester);

      await tester.tap(find.byKey(const Key('session-exercise')));
      await tester.pump();

      expect(text(const Key('session-phase')), 'MAIS UMA');
      expect(text(const Key('session-sets')), '0 séries · exerc. 2');
    });

    testWidgets('$device: auto restart skips "one more" and is remembered', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await AppPreferences.load();
      await pumpSession(
        tester,
        restSeconds: 10,
        phone: phone,
        preferences: preferences,
      );

      if (!phone) {
        // On the watch, auto-restart lives on the second pager page.
        await swipeWatchToPage(tester, 1);
      }

      await tester.tap(find.byKey(const Key('session-auto-restart')));
      await tester.pump();
      expect(preferences.autoRestart, isTrue);

      if (!phone) {
        await swipeWatchToPage(tester, 0);
      }

      await tapScreen(tester);
      await tapScreen(tester);
      await advance(tester, const Duration(seconds: 11));

      expect(text(const Key('session-phase')), 'SÉRIE 2');
      expect(text(const Key('session-sets')), '1 série');
    });

    testWidgets('$device: leaving a started session asks first', (
      tester,
    ) async {
      await pumpSession(tester, phone: phone);
      await tapScreen(tester);
      await advance(tester, const Duration(minutes: 2));
      await tapScreen(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(text(const Key('end-summary')), '1 série · 1 exercício · 2 min');

      await tester.tap(find.byKey(const Key('end-cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(SessionPage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('end-confirm')));
      await tester.pumpAndSettle();
      expect(find.byType(SessionPage), findsNothing);
    });

    testWidgets('$device: leaving before starting does not ask', (
      tester,
    ) async {
      await pumpSession(tester, phone: phone);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SessionPage), findsNothing);
    });
  }

  group('background alert', () {
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('repouset/native'), (
            call,
          ) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('repouset/native'),
            null,
          );
    });

    Future<void> setLifecycle(
      WidgetTester tester,
      List<AppLifecycleState> states,
    ) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    testWidgets('is scheduled for the rest left when the app is hidden', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await AppPreferences.load();
      await pumpSession(tester, preferences: preferences);
      await tapScreen(tester);
      await tapScreen(tester);
      await advance(tester, const Duration(seconds: 10));

      await setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]);
      final schedule = calls.lastWhere((c) => c.method == 'scheduleRestAlert');
      final args = schedule.arguments as Map;
      expect(args['delayMs'], closeTo(20000, 300));
      expect(args['body'], 'Hora da série 2.');

      await setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(calls.last.method, 'cancelRestAlert');

      // The permission was asked once, when the first set started.
      expect(
        calls.where((c) => c.method == 'requestNotificationPermission'),
        hasLength(1),
      );
      expect(preferences.notificationsAsked, isTrue);
    });

    testWidgets('is not scheduled outside a rest', (tester) async {
      await pumpSession(tester);
      await tapScreen(tester); // working
      await setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]);
      expect(calls.where((c) => c.method == 'scheduleRestAlert'), isEmpty);
      await setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
    });
  });

  testWidgets('watch: side controls stay hidden and inert before starting', (
    tester,
  ) async {
    await pumpSession(tester);

    await tester.tap(
      find.byKey(const Key('session-exercise')),
      warnIfMissed: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // The tap went through to the main button and started the session.
    expect(text(const Key('session-phase')), 'SÉRIE 1');
    expect(text(const Key('session-sets')), '0 séries');
  });

  testWidgets('watch: swipe opens auto mode and keeps rest countdown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await AppPreferences.load();
    await pumpSession(tester, preferences: preferences);

    expect(find.byKey(const Key('session-page-indicators')), findsOneWidget);
    expect(find.byKey(const Key('session-auto-restart')), findsNothing);

    await tapScreen(tester);
    await tapScreen(tester); // start rest
    await advance(tester, const Duration(seconds: 5));
    expect(text(const Key('session-phase')), 'DESCANSO');
    expect(text(const Key('session-timer')), '25');
    expect(text(const Key('session-sets')), '1 série');

    await swipeWatchToPage(tester, 1);

    expect(find.byKey(const Key('session-auto-restart')), findsOneWidget);
    expect(text(const Key('session-auto-status')), 'Automático desligado');

    await tester.tap(find.byKey(const Key('session-auto-restart')));
    await tester.pump();
    expect(preferences.autoRestart, isTrue);
    expect(text(const Key('session-auto-status')), 'Automático ligado');

    // Swiping and toggling must not reset the rest timer or set count.
    await swipeWatchToPage(tester, 0);
    expect(text(const Key('session-phase')), 'DESCANSO');
    expect(text(const Key('session-timer')), '25');
    expect(text(const Key('session-sets')), '1 série');
  });

  testWidgets('watch: auto mode page is reachable before the first set', (
    tester,
  ) async {
    await pumpSession(tester);
    expect(find.byKey(const Key('session-auto-restart')), findsNothing);

    await swipeWatchToPage(tester, 1);

    expect(find.byKey(const Key('session-auto-restart')), findsOneWidget);
    expect(text(const Key('session-auto-status')), 'Automático desligado');
  });

  testWidgets('watch: RestRing fills the full session viewport during rest', (
    tester,
  ) async {
    await pumpSession(tester);
    await tapScreen(tester);
    await tapScreen(tester); // start rest

    final ring = tester.getSize(find.byType(RestRing));
    final pager = tester.getSize(find.byKey(const Key('session-watch-pager')));
    // Must not be shrunk by the page-dot bottom inset (0.09 * side).
    expect(ring.height, moreOrLessEquals(pager.height, epsilon: 1));
    expect(ring.width, moreOrLessEquals(pager.width, epsilon: 1));
  });

  testWidgets('watch: Back on auto page returns to workout without leaving', (
    tester,
  ) async {
    await pumpSession(tester);
    await tapScreen(tester);
    await swipeWatchToPage(tester, 1);
    expect(find.byKey(const Key('session-auto-restart')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Back animated to page 0; session still open (no end dialog).
    expect(find.byKey(const Key('session-auto-restart')), findsNothing);
    expect(find.byKey(const Key('session-primary')), findsOneWidget);
    expect(find.byKey(const Key('end-summary')), findsNothing);
    expect(text(const Key('session-phase')), 'SÉRIE 1');
  });
}
