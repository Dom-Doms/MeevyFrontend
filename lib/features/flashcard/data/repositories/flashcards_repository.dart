import 'package:dio/dio.dart';

import '../models/personal_flashcard.dart';

/*
 * Gestisce le API delle flashcard personali.
 */
class FlashcardsRepository {
  final Dio _dio;

  FlashcardsRepository(this._dio);

  // Recupera le flashcard associate alla materia.
  Future<List<PersonalFlashcard>> getBySubject(int subjectId) async {
    final response = await _dio.get<List<dynamic>>(
      '/flashcards/subject/$subjectId',
    );

    return (response.data ?? [])
        .map((json) => PersonalFlashcard.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<PersonalFlashcard> create({
    required int subjectId,
    required String question,
    required String answer,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/flashcards',
      data: {'subjectId': subjectId, 'question': question, 'answer': answer},
    );

    return PersonalFlashcard.fromJson(response.data!);
  }

  Future<PersonalFlashcard> update({
    required int id,
    required String question,
    required String answer,
    required int version,
    required String token,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/flashcards/$id',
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

    return PersonalFlashcard.fromJson(data);
  }

  // Duplica una flashcard personale nella stessa materia.
  // La copia è indipendente dall'originale.
  Future<PersonalFlashcard> duplicate(int id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/flashcards/$id/duplicate',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della duplicazione non valida.');
    }

    return PersonalFlashcard.fromJson(data);
  }

  // Recupera la versione più recente prima della modifica.
  Future<PersonalFlashcard> getById(int id) async {
    final response = await _dio.get<Map<String, dynamic>>('/flashcards/$id');

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della flashcard non valida.');
    }

    return PersonalFlashcard.fromJson(data);
  }

  Future<void> delete(int id) async {
    await _dio.delete<void>('/flashcards/$id');
  }
}
