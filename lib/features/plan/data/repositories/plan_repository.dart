import 'package:dio/dio.dart';

import '../models/plan.dart';
import '../models/plan_item.dart';

/*
 * Gestisce le API del piano di studio condiviso.
 *
 * Non contiene stato della schermata o logica UI.
 * Utilizza il client Dio già configurato da Meevy.
 */
class PlanRepository {
  final Dio _dio;

  PlanRepository(this._dio);

  String _base(int groupId) => '/groups/$groupId/plan';

  /*
   * Recupera il piano del gruppo.
   *
   * PLAN_NOT_FOUND indica che il piano non è ancora
   * stato creato: in questo caso restituiamo null.
   *
   * Gli altri errori, inclusi GROUP_NOT_FOUND
   * e GROUP_ACCESS_DENIED, vengono propagati.
   */
  Future<StudyPlan?> getPlan(int groupId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(_base(groupId));

      return _parsePlan(response.data);
    } on DioException catch (error) {
      final data = error.response?.data;

      if (error.response?.statusCode == 404 &&
          data is Map &&
          data['code'] == 'PLAN_NOT_FOUND') {
        return null;
      }

      rethrow;
    }
  }

  // Crea il piano del gruppo.
  Future<StudyPlan> createPlan({
    required int groupId,
    required String title,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _base(groupId),
      data: {'title': title},
    );

    return _parsePlan(response.data);
  }

  // Modifica il titolo del piano.
  Future<StudyPlan> updatePlan({
    required int groupId,
    required String title,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      _base(groupId),
      data: {'title': title},
    );

    return _parsePlan(response.data);
  }

  // Elimina il piano e tutte le attività associate.
  Future<void> deletePlan(int groupId) async {
    await _dio.delete<void>(_base(groupId));
  }

  // Recupera le attività della checklist condivisa.
  Future<List<PlanItem>> getItems(int groupId) async {
    final response = await _dio.get<List<dynamic>>('${_base(groupId)}/items');

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta delle attività non valida.');
    }

    return data.map((item) {
      return PlanItem.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  // Aggiunge un'attività con scadenza facoltativa.
  Future<PlanItem> addItem({
    required int groupId,
    required String text,
    DateTime? dueDate,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_base(groupId)}/items',
      data: {'text': text, 'dueDate': _formatDate(dueDate)},
    );

    return _parseItem(response.data);
  }

  /*
   * Modifica testo e scadenza.
   *
   * Inviando dueDate: null è possibile
   * rimuovere una scadenza precedentemente impostata.
   */
  Future<PlanItem> updateItem({
    required int groupId,
    required int itemId,
    required String text,
    DateTime? dueDate,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '${_base(groupId)}/items/$itemId',
      data: {'text': text, 'dueDate': _formatDate(dueDate)},
    );

    return _parseItem(response.data);
  }

  /*
   * Completa oppure riapre un'attività.
   * Il backend restituisce il nuovo stato condiviso.
   */
  Future<PlanItem> setCompleted({
    required int groupId,
    required int itemId,
    required bool completed,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '${_base(groupId)}/items/$itemId/completed',
      data: {'completed': completed},
    );

    return _parseItem(response.data);
  }

  // Elimina un'attività dal piano.
  Future<void> deleteItem({required int groupId, required int itemId}) async {
    await _dio.delete<void>('${_base(groupId)}/items/$itemId');
  }

  // Converte la risposta del piano.
  StudyPlan _parsePlan(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta del piano non valida.');
    }

    return StudyPlan.fromJson(data);
  }

  // Converte la risposta di una singola attività.
  PlanItem _parseItem(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta dell’attività non valida.');
    }

    return PlanItem.fromJson(data);
  }

  /*
   * Converte una data in YYYY-MM-DD.
   *
   * Non utilizziamo toUtc(): il backend
   * richiede una LocalDate, non un Instant.
   */
  String? _formatDate(DateTime? date) {
    if (date == null) return null;

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}
