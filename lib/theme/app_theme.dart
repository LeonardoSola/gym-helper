import 'package:material_ui/material_ui.dart';
import 'package:repouset/models/workout_session.dart';

/// Visual identity of the app (see docs/branding/repouset).
///
/// One brand colour: orange means "act now" (a set is running, or rest is
/// over). Everything else is black, white and warm greys. The background is
/// pure black because watches and most phones used at the gym have OLED
/// screens, where black pixels are off.
abstract final class AppTheme {
  /// Brand orange: sets in progress and the "one more" screen.
  static const Color orange = Color(0xFFFF6B1A);

  /// Darker orange for filled buttons with white text (5.18:1).
  static const Color orangeStrong = Color(0xFFC2410C);

  /// Near-black used for text on orange (6.79:1).
  static const Color ink = Color(0xFF140C08);

  /// Warm grey for secondary text on black (7.87:1).
  static const Color grey = Color(0xFFA99C94);

  /// Off-white for large text and the rest ring.
  static const Color chalk = Color(0xFFF2EFEC);

  /// Dark surface for cards and buttons on black.
  static const Color surface = Color(0xFF1F1916);

  /// Display font for numbers and titles, bundled in assets/fonts.
  static const String displayFont = 'Outfit';

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: orange,
      onPrimary: ink,
      secondary: grey,
      onSecondary: ink,
      surface: Colors.black,
      onSurface: chalk,
      onSurfaceVariant: grey,
      surfaceContainerHighest: surface,
      secondaryContainer: surface,
      onSecondaryContainer: chalk,
      outline: Color(0xFF5A514C),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.black,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
    );
  }

  /// Numbers that change every second. Tabular figures keep the digits from
  /// jumping around as they update.
  static TextStyle timerStyle(double fontSize) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1,
      letterSpacing: -1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Short uppercase phase labels ("SÉRIE 3", "DESCANSO").
  static TextStyle labelStyle(double fontSize, Color color) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: fontSize * 0.14,
      color: color,
    );
  }
}

/// Colours used to render each [SessionPhase].
///
/// Work is orange and rest is neutral, so the phase can be told apart from
/// the corner of the eye; the full orange screen marks the end of a rest.
@immutable
class PhaseColors {
  const PhaseColors({
    required this.background,
    required this.foreground,
    required this.accent,
    required this.secondary,
    required this.ring,
  });

  factory PhaseColors.of(SessionPhase phase) {
    return switch (phase) {
      SessionPhase.idle || SessionPhase.working => const PhaseColors(
        background: Colors.black,
        foreground: AppTheme.chalk,
        accent: AppTheme.orange,
        secondary: AppTheme.grey,
        ring: AppTheme.orange,
      ),
      SessionPhase.resting => const PhaseColors(
        background: Colors.black,
        foreground: AppTheme.chalk,
        accent: AppTheme.grey,
        secondary: AppTheme.grey,
        ring: AppTheme.chalk,
      ),
      SessionPhase.ready => const PhaseColors(
        background: AppTheme.orange,
        foreground: AppTheme.ink,
        accent: AppTheme.ink,
        secondary: Color(0xFF3B1D0C),
        ring: AppTheme.ink,
      ),
    };
  }

  final Color background;

  /// Timer digits and icons.
  final Color foreground;

  /// Phase label and set markers.
  final Color accent;

  /// Supporting text (set count, hints).
  final Color secondary;

  /// Rest countdown ring.
  final Color ring;
}
