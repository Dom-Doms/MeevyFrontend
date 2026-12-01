/*
 * Stati del Pomodoro condiviso.
 * Corrispondono a PomodoroStatus del backend.
 */
enum GroupPomodoroStatus { ready, running, paused, completed, cancelled }

enum GroupPomodoroPhase { study, breakTime }

enum GroupPomodoroStartMode { now, scheduled }

/*
 * Snapshot dello stato restituito dal server.
 *
 * Il timer è associato a un evento del Calendario:
 * eventId identifica entrambi.
 */
class GroupPomodoro {
  final int eventId;
  final GroupPomodoroStatus status;
  final GroupPomodoroStartMode startMode;

  final int studyDurationSeconds;
  final int breakDurationSeconds;
  final int cycleCount;

  final GroupPomodoroPhase? phase;
  final int cycleNumber;

  final int remainingPhaseSeconds;
  final int remainingSessionSeconds;
  final int studiedSeconds;

  final DateTime? startedAt;
  final DateTime? pausedAt;
  final DateTime? endedAt;
  final DateTime serverTime;

  const GroupPomodoro({
    required this.eventId,
    required this.status,
    required this.startMode,
    required this.studyDurationSeconds,
    required this.breakDurationSeconds,
    required this.cycleCount,
    required this.phase,
    required this.cycleNumber,
    required this.remainingPhaseSeconds,
    required this.remainingSessionSeconds,
    required this.studiedSeconds,
    required this.startedAt,
    required this.pausedAt,
    required this.endedAt,
    required this.serverTime,
  });

  int get totalDurationSeconds =>
      (studyDurationSeconds + breakDurationSeconds) * cycleCount;

  bool get isFinished =>
      status == GroupPomodoroStatus.completed ||
      status == GroupPomodoroStatus.cancelled;

  factory GroupPomodoro.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(Object? value) {
      if (value == null) return null;
      return DateTime.parse(value as String);
    }

    return GroupPomodoro(
      eventId: json['eventId'] as int,

      status: GroupPomodoroStatus.values.byName(
        (json['status'] as String).toLowerCase(),
      ),

      startMode: GroupPomodoroStartMode.values.byName(
        (json['startMode'] as String).toLowerCase(),
      ),

      studyDurationSeconds: json['studyDurationSeconds'] as int,
      breakDurationSeconds: json['breakDurationSeconds'] as int,
      cycleCount: json['cycleCount'] as int,

      phase: switch (json['phase']) {
        'STUDY' => GroupPomodoroPhase.study,
        'BREAK' => GroupPomodoroPhase.breakTime,
        null => null,
        _ => throw const FormatException('Fase del Pomodoro non valida.'),
      },

      cycleNumber: (json['cycleNumber'] as num).toInt(),
      remainingPhaseSeconds: (json['remainingPhaseSeconds'] as num).toInt(),
      remainingSessionSeconds: (json['remainingSessionSeconds'] as num).toInt(),
      studiedSeconds: (json['studiedSeconds'] as num).toInt(),

      startedAt: parseDate(json['startedAt']),
      pausedAt: parseDate(json['pausedAt']),
      endedAt: parseDate(json['endedAt']),
      serverTime: DateTime.parse(json['serverTime'] as String),
    );
  }
}
