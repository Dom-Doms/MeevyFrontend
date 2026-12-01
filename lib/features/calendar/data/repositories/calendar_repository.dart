import 'package:dio/dio.dart';

import '../models/calendar_event.dart';
import '../models/group_calendar.dart';

/*
 * Gestisce le richieste HTTP del calendario di gruppo.
 *
 * Non mantiene lo stato della UI.
 * Utilizza il client Dio autenticato già configurato.
 */
class CalendarRepository {
  final Dio _dio;

  CalendarRepository(this._dio);

  String _base(int groupId) => '/groups/$groupId/calendar';

  /*
   * Recupera sessioni e attività con scadenza
   * comprese nell'intervallo richiesto.
   *
   * Il giorno iniziale è incluso.
   * Il giorno finale è escluso.
   *
   * zoneId deve essere un identificativo riconosciuto
   * da Java ZoneId, ad esempio Europe/Rome.
   */
  Future<GroupCalendar> getCalendar({
    required int groupId,
    required DateTime from,
    required DateTime to,
    required String zoneId,
  }) async {
    if (!from.isBefore(to)) {
      throw ArgumentError('Intervallo del calendario non valido.');
    }

    if (zoneId.trim().isEmpty) {
      throw ArgumentError('Fuso orario obbligatorio.');
    }

    final response = await _dio.get<Map<String, dynamic>>(
      _base(groupId),
      queryParameters: {
        'from': _formatDate(from),
        'to': _formatDate(to),
        'zone': zoneId,
      },
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta del calendario non valida.');
    }

    return GroupCalendar.fromJson(data);
  }

  /*
   * Recupera il dettaglio di una sessione.
   *
   * Non recupera le attività del Piano.
   */
  Future<CalendarEvent> getEvent({
    required int groupId,
    required int eventId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${_base(groupId)}/events/$eventId',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della sessione non valida.');
    }

    return CalendarEvent.fromJson(data);
  }

  /*
   * Converte DateTime in LocalDate ISO (YYYY-MM-DD).
   *
   * Non convertiamo in UTC: il backend deve
   * ricevere i giorni selezionati dall'utente.
   */
  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}
