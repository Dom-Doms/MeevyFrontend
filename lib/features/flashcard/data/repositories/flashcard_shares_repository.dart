import 'package:dio/dio.dart';

import '../models/flashcard_share.dart';

/*
 * Gestisce le API delle condivisioni.
 *
 * Non modifica direttamente la flashcard originale.
 */
class FlashcardSharesRepository {
  final Dio _dio;

  FlashcardSharesRepository(this._dio);

  // Recupera i gruppi con cui è condivisa la flashcard.
  Future<List<FlashcardShare>> getShares(int cardId) async {
    final response = await _dio.get<List<dynamic>>(
      '/flashcards/$cardId/shares',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta delle condivisioni non valida.');
    }

    return data
        .map((item) => FlashcardShare.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // Rimuove la condivisione da un gruppo.
  // La flashcard personale rimane invariata.
  Future<void> removeShare({required int cardId, required int groupId}) async {
    await _dio.delete<void>('/flashcards/$cardId/shares/$groupId');
  }

  /*
 * Recupera gli ID dei membri autorizzati
 * a modificare la flashcard in un gruppo.
 */
  Future<Set<int>> getEditors({
    required int cardId,
    required int groupId,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/flashcards/$cardId/shares/$groupId/editors',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta degli Editor non valida.');
    }

    return data.map((item) {
      final json = item as Map<String, dynamic>;
      return json['userId'] as int;
    }).toSet();
  }

  /*
 * Concede il permesso Editor a un membro.
 * Solo il proprietario può eseguire l'operazione.
 */
  Future<void> grantEditor({
    required int cardId,
    required int groupId,
    required int userId,
  }) async {
    await _dio.post<void>(
      '/flashcards/$cardId/shares/$groupId/editors/$userId',
    );
  }

  /*
 * Revoca il permesso Editor.
 * Non elimina la flashcard né la condivisione.
 */
  Future<void> revokeEditor({
    required int cardId,
    required int groupId,
    required int userId,
  }) async {
    await _dio.delete<void>(
      '/flashcards/$cardId/shares/$groupId/editors/$userId',
    );
  }

  /*
   * Condivide una flashcard con uno o più gruppi.
   *
   * Il backend accetta anche più flashcard;
   * questa schermata lavora su una sola alla volta.
   */
  Future<List<FlashcardShare>> share({
    required int cardId,
    required List<int> groupIds,
  }) async {
    final response = await _dio.post<List<dynamic>>(
      '/flashcards/shares',
      data: {
        'flashcardIds': [cardId],
        'groupIds': groupIds,
      },
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta della condivisione non valida.');
    }

    return data
        .map((item) => FlashcardShare.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
