import 'package:dio/dio.dart';

import '../models/group_pomodoro.dart';

/*
 * Gestisce le API REST del Pomodoro condiviso.
 *
 * Non mantiene lo stato della schermata.
 * Utilizza il Dio autenticato già configurato.
 */
class GroupPomodoroRepository {
  final Dio _dio;

  GroupPomodoroRepository(this._dio);

  String _base(int groupId, int eventId) =>
      '/groups/$groupId/calendar/events/$eventId/pomodoro';

  Future<GroupPomodoro> getState({
    required int groupId,
    required int eventId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      _base(groupId, eventId),
    );

    return _parse(response.data);
  }

  Future<GroupPomodoro> start({required int groupId, required int eventId}) {
    return _command(groupId, eventId, 'start');
  }

  Future<GroupPomodoro> pause({required int groupId, required int eventId}) {
    return _command(groupId, eventId, 'pause');
  }

  Future<GroupPomodoro> resume({required int groupId, required int eventId}) {
    return _command(groupId, eventId, 'resume');
  }

  Future<GroupPomodoro> cancel({required int groupId, required int eventId}) {
    return _command(groupId, eventId, 'cancel');
  }

  /*
   * Tutte le transizioni utilizzano lo stesso
   * endpoint di base e restituiscono lo stato aggiornato.
   */
  Future<GroupPomodoro> _command(
    int groupId,
    int eventId,
    String action,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_base(groupId, eventId)}/$action',
    );

    return _parse(response.data);
  }

  GroupPomodoro _parse(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta del Pomodoro non valida.');
    }

    return GroupPomodoro.fromJson(data);
  }
}
