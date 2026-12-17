import 'package:repouset/models/workout_session.dart';

/// Every user-facing text, in Brazilian Portuguese.
///
/// Kept in one place so another language can be added later without hunting
/// through the widgets.
abstract final class Strings {
  static const appName = 'Repouset';

  // Home
  static const homeTitle = 'Quanto de descanso?';
  static const restLabel = 'DESCANSO';
  static const seconds = 'seg';
  static const minutes = 'min';
  static const secondsLong = 'segundos';
  static const minutesLong = 'minutos';
  static const lastUsed = 'último';
  static const lastUsedLong = 'último usado';
  static const otherTime = 'Outro tempo';
  static const other = 'outro';
  static const homeHint = 'Durante o treino, a tela inteira vira o botão.';
  static const privacyAndTerms = 'Privacidade e termos';
  static String restPreset(Duration rest) =>
      'Descanso de ${spokenDuration(rest)}';

  // Picker
  static const pickerTitle = 'TEMPO DE DESCANSO';
  static const start = 'Começar';
  static String startWith(Duration rest) =>
      'Começar com ${spokenDuration(rest)} de descanso';

  // Session
  static String setNumber(int n) => 'SÉRIE $n';
  static const resting = 'DESCANSO';
  static const ready = 'MAIS UMA';
  static String restOf(Duration rest) => 'DESCANSO ${shortDuration(rest)}';

  /// "45 s" below one minute, "1:30" from one minute on.
  static String shortDuration(Duration d) =>
      d.inSeconds < 60 ? '${d.inSeconds} s' : formatTimer(d);
  static const tapToStart = 'Toque para começar';
  static const tapWhenDone = 'Terminou? Toque em qualquer lugar.';
  static const tapToSkipRest = 'Toque para pular o descanso.';
  static String tapForSet(int n) => 'Toque para começar a série $n.';
  static String setsDone(int n) => n == 1 ? '1 série' : '$n séries';
  static String exercise(int n) => 'exercício $n';
  static String setsAndExercise(int sets, int exercise) =>
      exercise <= 1 ? setsDone(sets) : '${setsDone(sets)} · exerc. $exercise';

  // Controls
  static const undo = 'Desfazer';
  static const autoRestart = 'Automático';
  static const autoRestartHint = 'Começar a próxima série sozinho';
  static const autoOn = 'Automático ligado';
  static const autoOff = 'Automático desligado';
  static const nextExercise = 'Próximo exercício';

  // Primary action, for screen readers
  static String primaryAction(SessionPhase phase) => switch (phase) {
    SessionPhase.idle => 'Começar a primeira série',
    SessionPhase.working => 'Terminar a série e descansar',
    SessionPhase.resting => 'Pular o descanso e começar a próxima série',
    SessionPhase.ready => 'Começar a próxima série',
  };

  // End of session
  static const endTitle = 'Encerrar o treino?';
  static const keepGoing = 'Continuar';
  static const end = 'Encerrar';
  static String summary(int sets, int exercises, Duration elapsed) {
    final minutes = elapsed.inMinutes;
    final exercisesText = exercises == 1
        ? '1 exercício'
        : '$exercises exercícios';
    return '${setsDone(sets)} · $exercisesText · $minutes min';
  }

  // Alert when rest ends with the app in the background
  static const restOverChannel = 'Fim do descanso';
  static const restOverTitle = 'Fim do descanso';
  static String restOverBody(int nextSet) => 'Hora da série $nextSet.';

  /// "45 segundos", "1 minuto e 30 segundos", "2 minutos".
  static String spokenDuration(Duration d) {
    final m = d.inMinutes, s = d.inSeconds % 60;
    final mins = m == 1 ? '1 minuto' : '$m minutos';
    final secs = s == 1 ? '1 segundo' : '$s segundos';
    if (m == 0) return secs;
    if (s == 0) return mins;
    return '$mins e $secs';
  }
}
