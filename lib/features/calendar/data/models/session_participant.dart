/*
 * Partecipante iscritto a una sessione del Calendario.
 *
 * Corrisponde a ParticipantResponse del backend.
 */
class SessionParticipant {
  final int eventId;
  final int userId;
  final String? firstName;
  final String? lastName;
  final DateTime joinedAt;

  const SessionParticipant({
    required this.eventId,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.joinedAt,
  });

  String get displayName {
    final name = [
      firstName?.trim() ?? '',
      lastName?.trim() ?? '',
    ].where((part) => part.isNotEmpty).join(' ');

    return name.isEmpty ? 'Utente #$userId' : name;
  }

  factory SessionParticipant.fromJson(Map<String, dynamic> json) {
    return SessionParticipant(
      eventId: json['eventId'] as int,
      userId: json['userId'] as int,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      joinedAt: DateTime.parse(json['joinedAt'] as String),
    );
  }
}
