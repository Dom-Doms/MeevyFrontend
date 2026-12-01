import 'package:dio/dio.dart';

import '../models/session_participant.dart';

/*
 * Gestisce le iscrizioni alle sessioni del Calendario.
 *
 * Gli endpoint sono condivisi tra sessioni
 * in presenza e Pomodoro di gruppo.
 */
class ParticipantsRepository {
  final Dio _dio;

  ParticipantsRepository(this._dio);

  String _base(int groupId, int eventId) =>
      '/groups/$groupId/calendar/events/$eventId/participants';

  Future<List<SessionParticipant>> getParticipants({
    required int groupId,
    required int eventId,
  }) async {
    final response = await _dio.get<List<dynamic>>(_base(groupId, eventId));

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta dei partecipanti non valida.');
    }

    return data.map((item) {
      return SessionParticipant.fromJson(item as Map<String, dynamic>);
    }).toList();
  }

  /*
   * PUT /me è idempotente:
   * iscriversi due volte non crea due partecipazioni.
   */
  Future<SessionParticipant> join({
    required int groupId,
    required int eventId,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '${_base(groupId, eventId)}/me',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta dell’iscrizione non valida.');
    }

    return SessionParticipant.fromJson(data);
  }

  /*
   * Abbandona personalmente la sessione.
   * Non elimina l'utente dal gruppo.
   */
  Future<void> leave({required int groupId, required int eventId}) async {
    await _dio.delete<void>('${_base(groupId, eventId)}/me');
  }
}
