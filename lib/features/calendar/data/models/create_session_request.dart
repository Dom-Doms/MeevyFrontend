import 'calendar_event.dart';

/*
 * Modalità di avvio del Pomodoro condiviso.
 * I valori coincidono con StartMode del backend.
 */
enum SessionStartMode {
  now('NOW'),
  scheduled('SCHEDULED');

  const SessionStartMode(this.apiValue);

  final String apiValue;
}

/*
 * Richiesta di creazione di una sessione.
 *
 * I costruttori distinguono i due tipi supportati
 * dal backend, evitando configurazioni mescolate.
 */
class CreateSessionRequest {
  final CalendarEventType type;
  final String title;
  final String? description;
  final String? location;
  final DateTime? scheduledStartAt;
  final DateTime? scheduledEndAt;
  final int participantLimit;

  final int? studyDurationSeconds;
  final int? breakDurationSeconds;
  final int? cycleCount;
  final SessionStartMode? startMode;

  const CreateSessionRequest._({
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.scheduledStartAt,
    required this.scheduledEndAt,
    required this.participantLimit,
    required this.studyDurationSeconds,
    required this.breakDurationSeconds,
    required this.cycleCount,
    required this.startMode,
  });

  factory CreateSessionRequest.inPresence({
    required String title,
    String? description,
    required String location,
    required DateTime start,
    required DateTime end,
    required int participantLimit,
  }) {
    return CreateSessionRequest._(
      type: CalendarEventType.inPresence,
      title: title,
      description: description,
      location: location,
      scheduledStartAt: start,
      scheduledEndAt: end,
      participantLimit: participantLimit,
      studyDurationSeconds: null,
      breakDurationSeconds: null,
      cycleCount: null,
      startMode: null,
    );
  }

  factory CreateSessionRequest.pomodoro({
    required String title,
    String? description,
    required int participantLimit,
    required int studyMinutes,
    required int breakMinutes,
    required int cycleCount,
    required SessionStartMode startMode,
    DateTime? scheduledStartAt,
  }) {
    return CreateSessionRequest._(
      type: CalendarEventType.pomodoro,
      title: title,
      description: description,
      location: null,
      scheduledStartAt: startMode == SessionStartMode.scheduled
          ? scheduledStartAt
          : null,
      // Il server calcola automaticamente la fine.
      scheduledEndAt: null,
      participantLimit: participantLimit,
      studyDurationSeconds: studyMinutes * 60,
      breakDurationSeconds: breakMinutes * 60,
      cycleCount: cycleCount,
      startMode: startMode,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.apiValue,
      'title': title.trim(),
      'description': description?.trim(),
      'location': location?.trim(),
      'scheduledStartAt': scheduledStartAt?.toUtc().toIso8601String(),
      'scheduledEndAt': scheduledEndAt?.toUtc().toIso8601String(),
      'participantLimit': participantLimit,

      if (type == CalendarEventType.pomodoro) ...{
        'studyDurationSeconds': studyDurationSeconds,
        'breakDurationSeconds': breakDurationSeconds,
        'cycleCount': cycleCount,
        'startMode': startMode?.apiValue,
      },
    };
  }
}
