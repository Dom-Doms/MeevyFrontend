/*
 * Tipologie di sessione supportate dal backend.
 *
 * I valori API devono coincidere con EventType Java.
 */
enum CalendarEventType {
  inPresence('IN_PRESENCE_SESSION'),
  pomodoro('POMODORO_SESSION');

  const CalendarEventType(this.apiValue);

  final String apiValue;

  static CalendarEventType fromApi(String value) {
    for (final type in values) {
      if (type.apiValue == value) return type;
    }

    throw FormatException('Tipo di sessione sconosciuto: $value');
  }
}

/*
 * Evento del calendario di un gruppo.
 *
 * Rappresenta EventResponse del backend.
 * Le scadenze del Piano NON sono CalendarEvent:
 * restano oggetti PlanItem.
 */
class CalendarEvent {
  final int id;
  final int groupId;
  final int createdByUserId;
  final CalendarEventType type;

  final String title;
  final String? description;
  final String? location;

  final DateTime? scheduledStartAt;
  final DateTime? scheduledEndAt;
  final int? participantLimit;

  final DateTime createdAt;
  final DateTime updatedAt;

  const CalendarEvent({
    required this.id,
    required this.groupId,
    required this.createdByUserId,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.scheduledStartAt,
    required this.scheduledEndAt,
    required this.participantLimit,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    DateTime? parseOptionalDate(Object? value) {
      if (value == null) return null;
      return DateTime.parse(value as String);
    }

    return CalendarEvent(
      id: json['id'] as int,
      groupId: json['groupId'] as int,
      createdByUserId: json['createdByUserId'] as int,
      type: CalendarEventType.fromApi(json['type'] as String),
      title: json['title'] as String,
      description: json['description'] as String?,
      location: json['location'] as String?,
      scheduledStartAt: parseOptionalDate(json['scheduledStartAt']),
      scheduledEndAt: parseOptionalDate(json['scheduledEndAt']),
      participantLimit: json['participantLimit'] as int?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
