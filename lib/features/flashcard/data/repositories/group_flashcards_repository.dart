import 'package:dio/dio.dart';

import '../models/group_flashcard.dart';
import '../models/personal_flashcard.dart';

/*
 * Gestisce le API delle flashcard condivise.
 *
 * Utilizza il client Dio autenticato già
 * configurato nell'applicazione.
 */
class GroupFlashcardsRepository {
  final Dio _dio;

  GroupFlashcardsRepository(this._dio);

  String _base(int groupId) => '/groups/$groupId/flashcards';

  /*
   * Recupera tutte le flashcard condivise
   * con il gruppo indicato.
   */
  Future<List<GroupFlashcard>> getAll(int groupId) async {
    final response = await _dio.get<List<dynamic>>(_base(groupId));

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta delle flashcard non valida.');
    }

    return data.map((item) {
      return GroupFlashcard.fromJson(item as Map<String, dynamic>);
    }).toList();
  }

  /*
   * Recupera una singola flashcard condivisa,
   * comprensiva dei permessi aggiornati.
   */
  Future<GroupFlashcard> getById({
    required int groupId,
    required int cardId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '${_base(groupId)}/$cardId',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della flashcard non valida.');
    }

    return GroupFlashcard.fromJson(data);
  }

  /*
 * Modifica una flashcard condivisa.
 *
 * Il backend controlla permessi Editor,
 * versione e validità del lease.
 */
  Future<GroupFlashcard> update({
    required int groupId,
    required int cardId,
    required String question,
    required String answer,
    required int version,
    required String token,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '${_base(groupId)}/$cardId',
      data: {
        'question': question,
        'answer': answer,
        'version': version,
        'token': token,
      },
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della modifica non valida.');
    }

    return GroupFlashcard.fromJson(data);
  }

  /*
   * Duplica una flashcard del gruppo
   * in una materia personale dell'utente.
   *
   * La copia è indipendente dall'originale.
   */
  Future<PersonalFlashcard> duplicate({
    required int groupId,
    required int cardId,
    required int subjectId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '${_base(groupId)}/$cardId/duplicate',
      data: {'subjectId': subjectId},
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della duplicazione non valida.');
    }

    return PersonalFlashcard.fromJson(data);
  }
}
