import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repouset/l10n/strings.dart';
import 'package:repouset/models/workout_session.dart';
import 'package:repouset/services/app_preferences.dart';
import 'package:repouset/services/native_bridge.dart';
import 'package:repouset/theme/app_theme.dart';
import 'package:repouset/theme/form_factor.dart';
import 'package:repouset/utils/haptics.dart';
import 'package:repouset/widgets/rest_ring.dart';
import 'package:repouset/widgets/round_icon_button.dart';
import 'package:repouset/widgets/set_marks.dart';
import 'package:repouset/widgets/watch_scaffold.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The training screen. The whole display is one big button that alternates
/// between "set" and "rest".
///
/// On a watch the sides hold "next exercise" and "undo"; swipe left for a
/// second page that toggles auto-restart at any time (including mid-rest)
/// without resetting the timer or set counter. On a phone the three controls
/// sit in a labelled bottom bar. Leaving a session that has started asks for
/// confirmation and shows a summary, so an accidental back swipe does not
/// lose the counters.
class SessionPage extends StatefulWidget {
  const SessionPage({
    super.key,
    required this.restDuration,
    this.preferences,
    this.clock,
  });

  final Duration restDuration;

  /// Remembered settings (auto-restart). Optional for tests.
  final AppPreferences? preferences;

  /// Time source, overridable in tests.
  final DateTime Function()? clock;

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  /// How often the display refreshes. Shorter than a second so the countdown
  /// never visibly lags behind the real time.
  static const Duration _refreshInterval = Duration(milliseconds: 200);

  /// Watch pager: session controls, then the auto-restart toggle.
  static const int _watchPageCount = 2;

  late final WorkoutSession _session;
  late final PageController _watchPager;
  Timer? _ticker;
  late final AppLifecycleListener _lifecycle;
  bool _leaving = false;
  int _watchPage = 0;

  /// Whether the app is on screen. When it is not, the native side gives
  /// the "rest is over" alert instead.
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _session = WorkoutSession(
      restDuration: widget.restDuration,
      autoRestart: widget.preferences?.autoRestart ?? false,
      clock: widget.clock,
    );
    _watchPager = PageController();
    _ticker = Timer.periodic(_refreshInterval, (_) => _onTick());
    _lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    // Keep the screen on for the whole session. Not supported everywhere
    // (for example in tests), which is fine.
    WakelockPlus.enable().catchError((Object _) {});
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle.dispose();
    _watchPager.dispose();
    NativeBridge.cancelRestAlert();
    _session.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    if (_session.tick() && _visible) Haptics.restFinished();
    setState(() {});
  }

  /// The app left the screen (wrist down, home button, another app). If a
  /// rest is running, have the system alert when it ends.
  void _onHide() {
    _visible = false;
    if (_session.phase != SessionPhase.resting) return;
    NativeBridge.scheduleRestAlert(
      delay: _session.restRemaining,
      title: Strings.restOverTitle,
      body: Strings.restOverBody(_session.sets + 1),
      channelName: Strings.restOverChannel,
    );
  }

  void _onShow() {
    _visible = true;
    NativeBridge.cancelRestAlert();
  }

  void _onPrimary() {
    if (_session.phase == SessionPhase.idle) _askForNotificationsOnce();
    _run(_session.primaryAction);
  }

  /// The background alert needs the notification permission on Android 13
  /// and later. Ask when the first set starts, where the reason is clear,
  /// and only once: Android remembers the answer.
  void _askForNotificationsOnce() {
    final preferences = widget.preferences;
    if (preferences == null || preferences.notificationsAsked) return;
    preferences.setNotificationsAsked();
    NativeBridge.requestNotificationPermission();
  }

  void _run(VoidCallback action) {
    Haptics.tap();
    setState(action);
  }

  void _toggleAutoRestart() {
    _run(_session.toggleAutoRestart);
    widget.preferences?.setAutoRestart(_session.autoRestart);
  }

  Future<void> _onPopBlocked() async {
    final end = await showEndSessionDialog(context, _session);
    if (end != true || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PhaseColors.of(_session.phase);
    final isWatch = FormFactor.isWatch(context);

    return PopScope(
      // On page 1 (auto mode), Back returns to the workout page instead of
      // leaving the session — even when the session has not started yet.
      canPop: _leaving ||
          (_watchPage == 0 && _session.phase == SessionPhase.idle),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_watchPage == 1) {
          _watchPager.animateToPage(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
          return;
        }
        _onPopBlocked();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        color: colors.background,
        child: WatchScaffold(
          backgroundColor: Colors.transparent,
          clockColor: colors.foreground.withValues(alpha: 0.7),
          body: isWatch ? _buildWatch(colors) : _buildPhone(colors),
        ),
      ),
    );
  }

  Widget _primaryButton() {
    return Semantics(
      button: true,
      label: Strings.primaryAction(_session.phase),
      child: InkWell(
        key: const Key('session-primary'),
        hoverColor: Colors.transparent,
        onTap: _onPrimary,
        child: const SizedBox.expand(),
      ),
    );
  }

  // ------------------------------------------------------------------ watch

  Widget _buildWatch(PhaseColors colors) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        // Leave room under the set marks for the pager dots.
        final indicatorPad = side * 0.09;

        return Stack(
          fit: StackFit.expand,
          children: [
            PageView(
              key: const Key('session-watch-pager'),
              controller: _watchPager,
              onPageChanged: (page) => setState(() => _watchPage = page),
              children: [
                // No bottom inset here: RestRing and the primary tap target
                // must fill the full round viewport. Dot clearance lives on
                // the content Row inside _buildWatchSession.
                _buildWatchSession(colors, side, indicatorPad),
                Padding(
                  padding: EdgeInsets.only(bottom: indicatorPad),
                  child: _buildWatchAutoPage(colors, side),
                ),
              ],
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: side * 0.035),
                child: _PageIndicators(
                  count: _watchPageCount,
                  index: _watchPage,
                  color: colors.accent == AppTheme.grey
                      ? AppTheme.orange
                      : colors.accent,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Main session page: rest ring, primary tap target, side controls, timer.
  ///
  /// [indicatorPad] is applied only to the content Row so the Stack (and thus
  /// RestRing / primary button) still fill the full watch face.
  Widget _buildWatchSession(
    PhaseColors colors,
    double side,
    double indicatorPad,
  ) {
    final controlSize = (side * 0.22).clamp(48.0, 64.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_session.phase == SessionPhase.resting)
          RestRing(
            progress: _session.restProgress,
            color: colors.ring,
            strokeWidth: (side * 0.03).clamp(4.0, 8.0),
          ),
        _primaryButton(),
        Padding(
          padding: EdgeInsets.fromLTRB(
            side * 0.05,
            0,
            side * 0.05,
            indicatorPad,
          ),
          child: Row(
            children: [
              _sideSlot(
                controlSize,
                _nextExerciseButton(colors, controlSize),
              ),
              Expanded(
                child: IgnorePointer(
                  child: _SessionDisplay(
                    session: _session,
                    colors: colors,
                    size: side,
                  ),
                ),
              ),
              _sideSlot(controlSize, _undoButton(colors, controlSize)),
            ],
          ),
        ),
      ],
    );
  }

  /// Second watch page: turn auto-restart on or off without leaving the
  /// session. Toggling only flips the mode; the timer and counters stay put.
  Widget _buildWatchAutoPage(PhaseColors colors, double side) {
    final on = _session.autoRestart;
    final toggleSize = (side * 0.28).clamp(56.0, 72.0);
    final labelStyle = AppTheme.labelStyle(side * 0.055, colors.accent);
    final statusStyle = TextStyle(
      fontSize: side * 0.065,
      fontWeight: FontWeight.w600,
      color: colors.foreground,
    );
    final hintStyle = TextStyle(fontSize: side * 0.048, color: colors.secondary);
    // Match rest_picker: leave room under TopClock on round faces.
    final topClockPad = side * 0.1;

    return Semantics(
      label: Strings.autoRestartHint,
      child: Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            side * 0.12,
            topClockPad,
            side * 0.12,
            0,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Strings.autoRestart.toUpperCase(), style: labelStyle),
                SizedBox(height: side * 0.04),
                RoundIconButton(
                  key: const Key('session-auto-restart'),
                  tooltip: Strings.autoRestartHint,
                  size: toggleSize,
                  // Follow phase colours so the control stays visible on the
                  // orange "MAIS UMA" screen as well as on black rest/set pages.
                  color: on && colors.background == Colors.black
                      ? AppTheme.orange
                      : colors.foreground,
                  selected: on,
                  onPressed: _toggleAutoRestart,
                  child: const Icon(Icons.repeat_rounded),
                ),
                SizedBox(height: side * 0.04),
                Text(
                  on ? Strings.autoOn : Strings.autoOff,
                  key: const Key('session-auto-status'),
                  textAlign: TextAlign.center,
                  style: statusStyle,
                ),
                SizedBox(height: side * 0.015),
                Text(
                  Strings.autoRestartHint,
                  textAlign: TextAlign.center,
                  style: hintStyle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Side controls are hidden until the session starts, but keep their space
  /// so the centre content does not jump.
  Widget _sideSlot(double size, Widget child) {
    final visible = _session.phase != SessionPhase.idle;
    return SizedBox(
      width: size,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(ignoring: !visible, child: child),
      ),
    );
  }

  Widget _nextExerciseButton(PhaseColors colors, double size) {
    return RoundIconButton(
      key: const Key('session-exercise'),
      tooltip: Strings.nextExercise,
      size: size,
      color: colors.foreground,
      onPressed: () => _run(_session.completeExercise),
      child: const Icon(Icons.skip_next_rounded),
    );
  }

  Widget _undoButton(PhaseColors colors, double size) {
    return RoundIconButton(
      key: const Key('session-undo'),
      tooltip: Strings.undo,
      size: size,
      color: colors.foreground,
      onPressed: _session.canUndo ? () => _run(_session.undo) : null,
      child: const Icon(Icons.undo_rounded),
    );
  }

  // ------------------------------------------------------------------ phone

  Widget _buildPhone(PhaseColors colors) {
    final phase = _session.phase;
    final started = phase != SessionPhase.idle;
    final hint = switch (phase) {
      SessionPhase.idle => Strings.tapToStart,
      SessionPhase.working => Strings.tapWhenDone,
      SessionPhase.resting => Strings.tapToSkipRest,
      SessionPhase.ready => Strings.tapForSet(_session.sets + 1),
    };

    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _primaryButton(),
              IgnorePointer(
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: _PhoneDisplay(session: _session, colors: colors),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        hint,
                        style: TextStyle(fontSize: 13, color: colors.secondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colors.foreground.withValues(alpha: 0.12)),
            ),
          ),
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                _BarButton(
                  key: const Key('session-undo'),
                  icon: Icons.undo_rounded,
                  label: Strings.undo,
                  color: colors.foreground,
                  onPressed: _session.canUndo
                      ? () => _run(_session.undo)
                      : null,
                ),
                _BarButton(
                  key: const Key('session-auto-restart'),
                  icon: Icons.repeat_rounded,
                  label: Strings.autoRestart,
                  color: colors.foreground,
                  selectedColor: phase == SessionPhase.ready
                      ? AppTheme.ink
                      : AppTheme.orange,
                  selected: _session.autoRestart,
                  isToggle: true,
                  onPressed: _toggleAutoRestart,
                ),
                _BarButton(
                  key: const Key('session-exercise'),
                  icon: Icons.skip_next_rounded,
                  label: Strings.nextExercise,
                  color: colors.foreground,
                  onPressed: started
                      ? () => _run(_session.completeExercise)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Small dots under the watch PageView. Kept round and tiny so they are not
/// confused with the wider set-mark capsules above.
class _PageIndicators extends StatelessWidget {
  const _PageIndicators({
    required this.count,
    required this.index,
    required this.color,
  });

  final int count;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Página ${index + 1} de $count',
      child: Row(
        key: const Key('session-page-indicators'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              key: Key('session-page-dot-$i'),
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == index ? color : null,
                border: i == index
                    ? null
                    : Border.all(color: color, width: 1.25),
              ),
            ),
        ],
      ),
    );
  }
}

/// Labelled control in the phone's bottom bar.
class _BarButton extends StatelessWidget {
  const _BarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.selected = false,
    this.isToggle = false,
    this.selectedColor = AppTheme.orange,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color selectedColor;
  final bool selected;

  /// Announce the button as an on/off switch to screen readers.
  final bool isToggle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final tint = !enabled
        ? color.withValues(alpha: 0.3)
        : selected
        ? selectedColor
        : color;

    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        toggled: isToggle ? selected : null,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: tint, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: tint,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

(String label, String time) _labelAndTime(WorkoutSession session) {
  return switch (session.phase) {
    SessionPhase.idle => (
      Strings.restOf(session.restDuration),
      formatTimer(Duration.zero),
    ),
    SessionPhase.working => (
      Strings.setNumber(session.sets + 1),
      formatTimer(session.elapsed),
    ),
    SessionPhase.resting => (
      Strings.resting,
      formatTimer(ceilToSecond(session.restRemaining)),
    ),
    SessionPhase.ready => (Strings.ready, '+${formatTimer(session.elapsed)}'),
  };
}

/// Centre of the watch session screen: phase label, timer, set count and set
/// marks.
class _SessionDisplay extends StatelessWidget {
  const _SessionDisplay({
    required this.session,
    required this.colors,
    required this.size,
  });

  final WorkoutSession session;
  final PhaseColors colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppTheme.labelStyle(size * 0.06, colors.accent);
    final metaStyle = TextStyle(
      fontSize: size * 0.065,
      color: colors.secondary,
    );
    final (label, time) = _labelAndTime(session);

    if (session.phase == SessionPhase.idle) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, key: const Key('session-phase'), style: labelStyle),
            Icon(
              Icons.play_arrow_rounded,
              size: size * 0.28,
              color: colors.accent,
            ),
            Text(Strings.tapToStart, style: metaStyle),
          ],
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, key: const Key('session-phase'), style: labelStyle),
          SizedBox(height: size * 0.02),
          Text(
            time,
            key: const Key('session-timer'),
            style: AppTheme.timerStyle(
              size * 0.24,
            ).copyWith(color: colors.foreground),
          ),
          SizedBox(height: size * 0.03),
          Text(
            Strings.setsAndExercise(session.sets, session.exercises + 1),
            key: const Key('session-sets'),
            style: metaStyle,
          ),
          SizedBox(height: size * 0.03),
          SetMarks(
            done: session.sets,
            color: colors.accent == AppTheme.grey
                ? AppTheme.orange
                : colors.accent,
            markWidth: size * 0.065,
          ),
        ],
      ),
    );
  }
}

/// Centre of the phone session screen. During rest the countdown sits inside
/// a large ring.
class _PhoneDisplay extends StatelessWidget {
  const _PhoneDisplay({required this.session, required this.colors});

  final WorkoutSession session;
  final PhaseColors colors;

  @override
  Widget build(BuildContext context) {
    final (label, time) = _labelAndTime(session);
    final phase = session.phase;
    final labelStyle = AppTheme.labelStyle(15, colors.accent);
    final metaStyle = TextStyle(fontSize: 14, color: colors.secondary);
    final markColor = colors.accent == AppTheme.grey
        ? AppTheme.orange
        : colors.accent;

    if (phase == SessionPhase.idle) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, key: const Key('session-phase'), style: labelStyle),
          Icon(Icons.play_arrow_rounded, size: 120, color: colors.accent),
        ],
      );
    }

    final timer = Text(
      time,
      key: const Key('session-timer'),
      style: AppTheme.timerStyle(
        phase == SessionPhase.resting ? 76 : 104,
      ).copyWith(color: colors.foreground),
    );

    final core = phase == SessionPhase.resting
        ? SizedBox.square(
            dimension: 260,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RestRing(
                  progress: session.restProgress,
                  color: colors.ring,
                  strokeWidth: 10,
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        key: const Key('session-phase'),
                        style: labelStyle,
                      ),
                      const SizedBox(height: 8),
                      timer,
                    ],
                  ),
                ),
              ],
            ),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, key: const Key('session-phase'), style: labelStyle),
              const SizedBox(height: 8),
              timer,
            ],
          );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          core,
          const SizedBox(height: 16),
          Text(
            Strings.setsAndExercise(session.sets, session.exercises + 1),
            key: const Key('session-sets'),
            style: metaStyle,
          ),
          const SizedBox(height: 14),
          SetMarks(done: session.sets, color: markColor, markWidth: 22),
        ],
      ),
    );
  }
}

/// Asks whether to end the session, showing what was done. Returns `true`
/// to end it.
Future<bool?> showEndSessionDialog(
  BuildContext context,
  WorkoutSession session,
) {
  final summary = Strings.summary(
    session.totalSets,
    session.exercisesTouched,
    session.sessionElapsed,
  );

  if (!FormFactor.isWatch(context)) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text(Strings.endTitle),
        content: Text(summary, key: const Key('end-summary')),
        actions: [
          TextButton(
            key: const Key('end-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Strings.keepGoing),
          ),
          FilledButton(
            key: const Key('end-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.orangeStrong,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Strings.end),
          ),
        ],
      ),
    );
  }

  // On a round watch a regular dialog would be clipped: use a full screen.
  return Navigator.of(context).push<bool>(
    PageRouteBuilder<bool>(
      opaque: true,
      pageBuilder: (context, _, _) => WatchScaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            return Center(
              child: SizedBox(
                width: side * 0.72,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Strings.endTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontWeight: FontWeight.w700,
                        fontSize: side * 0.085,
                      ),
                    ),
                    SizedBox(height: side * 0.03),
                    Text(
                      summary,
                      key: const Key('end-summary'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: side * 0.058,
                        color: AppTheme.grey,
                      ),
                    ),
                    SizedBox(height: side * 0.06),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        RoundIconButton(
                          key: const Key('end-cancel'),
                          tooltip: Strings.keepGoing,
                          size: 52,
                          color: AppTheme.chalk,
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Icon(Icons.close_rounded),
                        ),
                        RoundIconButton(
                          key: const Key('end-confirm'),
                          tooltip: Strings.end,
                          size: 52,
                          color: AppTheme.orange,
                          selected: true,
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Icon(Icons.check_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
