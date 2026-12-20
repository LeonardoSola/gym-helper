import 'package:material_ui/material_ui.dart';
import 'package:repouset/l10n/strings.dart';
import 'package:repouset/models/workout_session.dart';
import 'package:repouset/pages/rest_picker_page.dart';
import 'package:repouset/pages/session_page.dart';
import 'package:repouset/services/app_preferences.dart';
import 'package:repouset/theme/app_theme.dart';
import 'package:repouset/theme/form_factor.dart';
import 'package:repouset/widgets/circle_button.dart';
import 'package:repouset/widgets/watch_scaffold.dart';
import 'package:url_launcher/url_launcher.dart';

/// First screen: pick how long to rest between sets.
///
/// The rest used last time is highlighted, so most sessions start with a
/// single tap on the same button.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.preferences});

  /// Remembered settings. Optional so widgets can be tested without storage.
  final AppPreferences? preferences;

  /// Common rests in strength training. The watch shows the first three plus
  /// a custom option; the phone has room for all four.
  /// Privacy policy and terms on the Slimes site (Google Play requires an
  /// in-app link).
  static final Uri privacyUrl = Uri.parse(
    'https://slimes.com.br/repouset/privacidade',
  );

  static const List<Duration> presets = [
    Duration(seconds: 45),
    Duration(seconds: 60),
    Duration(seconds: 90),
    Duration(minutes: 2),
  ];

  static const int watchPresetCount = 3;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Duration? get _lastRest => widget.preferences?.lastRest;

  Future<void> _start(Duration rest) async {
    await widget.preferences?.setLastRest(rest);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SessionPage(restDuration: rest, preferences: widget.preferences),
      ),
    );
    // The last rest may have changed; refresh the highlight.
    if (mounted) setState(() {});
  }

  Future<void> _openPicker() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RestPickerPage(
          initialRest: _lastRest ?? const Duration(seconds: 60),
          preferences: widget.preferences,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Opens the privacy policy in an external browser when one is available.
  ///
  /// Wear OS and other devices without a browser must not throw; failures
  /// are swallowed so the home screen stays usable.
  Future<void> _openPrivacyAndTerms() => openPrivacyAndTerms();

  @override
  Widget build(BuildContext context) {
    return WatchScaffold(
      body: FormFactor.isWatch(context) ? _buildWatch() : _buildPhone(),
    );
  }

  Widget _buildWatch() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the grid inside the square inscribed in a round screen.
        final side = constraints.biggest.shortestSide * 0.74;
        final gap = side * 0.06;
        final buttonSize = (side - gap) / 2;
        final presets = HomePage.presets.take(HomePage.watchPresetCount);
        final cells = <Widget>[
          for (final rest in presets)
            CircleButton(
              key: Key('preset-${rest.inSeconds}'),
              semanticLabel: Strings.restPreset(rest),
              highlighted: rest == _lastRest,
              onPressed: () => _start(rest),
              child: _PresetLabel(
                rest: rest,
                caption: rest == _lastRest
                    ? Strings.lastUsed
                    : rest.inSeconds < 60
                    ? Strings.seconds
                    : Strings.minutes,
                size: buttonSize,
              ),
            ),
          CircleButton(
            key: const Key('preset-custom'),
            semanticLabel: Strings.otherTime,
            tonal: true,
            onPressed: _openPicker,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tune_rounded, size: buttonSize * 0.32),
                Text(
                  Strings.other,
                  style: TextStyle(
                    fontSize: buttonSize * 0.13,
                    color: AppTheme.grey,
                  ),
                ),
              ],
            ),
          ),
        ];

        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var row = 0; row < 2; row++)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var col = 0; col < 2; col++)
                        SizedBox.square(
                          dimension: buttonSize,
                          child: cells[row * 2 + col],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhone() {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          children: [
            const _Wordmark(),
            const SizedBox(height: 28),
            Text(
              Strings.homeTitle,
              style: textTheme.headlineMedium?.copyWith(
                fontFamily: AppTheme.displayFont,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                for (final rest in HomePage.presets)
                  _PresetCard(
                    key: Key('preset-${rest.inSeconds}'),
                    rest: rest,
                    isLast: rest == _lastRest,
                    onTap: () => _start(rest),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('preset-custom'),
              onPressed: _openPicker,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                foregroundColor: AppTheme.chalk,
                side: const BorderSide(color: Color(0xFF3A322E), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _lastRest != null && !HomePage.presets.contains(_lastRest)
                    ? '${Strings.otherTime} (${Strings.lastUsed}: ${formatTimer(_lastRest!)})'
                    : Strings.otherTime,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              Strings.homeHint,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppTheme.grey),
            ),

            const SizedBox(height: 8),
            TextButton(
              key: const Key('privacy-link'),
              onPressed: _openPrivacyAndTerms,
              style: TextButton.styleFrom(foregroundColor: AppTheme.grey),
              child: const Text(Strings.privacyAndTerms),
            ),
          ],
        ),
      ),
    );
  }
}

/// Launches [HomePage.privacyUrl] without letting a missing browser crash.
///
/// [launcher] is injectable for tests. Returns whether a browser was opened.
Future<bool> openPrivacyAndTerms({
  Future<bool> Function(Uri url, {required LaunchMode mode})? launcher,
}) async {
  final launch =
      launcher ??
      ((Uri url, {required LaunchMode mode}) => launchUrl(url, mode: mode));
  try {
    return await launch(
      HomePage.privacyUrl,
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: Strings.appName,
      excludeSemantics: true,
      child: const Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'repouset',
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontWeight: FontWeight.w700,
            fontSize: 24,
            letterSpacing: -0.5,
            color: AppTheme.chalk,
          ),
        ),
      ),
    );
  }
}

/// "45 / seg" inside a round watch button.
class _PresetLabel extends StatelessWidget {
  const _PresetLabel({
    required this.rest,
    required this.caption,
    required this.size,
  });

  final Duration rest;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatTimer(rest),
          style: AppTheme.timerStyle(size * 0.34).copyWith(letterSpacing: 0),
        ),
        Text(
          caption,
          style: TextStyle(
            fontSize: size * 0.13,
            color: color?.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}

/// Large preset card on the phone home screen.
class _PresetCard extends StatelessWidget {
  const _PresetCard({
    super.key,
    required this.rest,
    required this.isLast,
    required this.onTap,
  });

  final Duration rest;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = isLast ? AppTheme.orange : AppTheme.surface;
    final foreground = isLast ? AppTheme.ink : AppTheme.chalk;
    final caption = isLast
        ? Strings.lastUsedLong
        : rest.inSeconds < 60
        ? Strings.secondsLong
        : Strings.minutesLong;

    return Semantics(
      button: true,
      label: Strings.restPreset(rest),
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatTimer(rest),
                  style: AppTheme.timerStyle(
                    34,
                  ).copyWith(color: foreground, letterSpacing: 0),
                ),
                const SizedBox(height: 4),
                Text(
                  caption,
                  style: TextStyle(
                    fontSize: 12,
                    color: foreground.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
