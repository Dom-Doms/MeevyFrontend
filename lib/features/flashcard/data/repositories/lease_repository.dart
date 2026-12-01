import 'package:dio/dio.dart';

import '../models/lease.dart';

/*
 * Gestisce le API delle sessioni di modifica.
 *
 * È condiviso tra l'editor personale
 * e quello delle flashcard di gruppo.
 */
class LeaseRepository {
  final Dio _dio;

  LeaseRepository(this._dio);

  /*
   * Il proprietario acquisisce il lease
   * della propria flashcard.
   */
  Future<LeaseToken> acquireOwner(int cardId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/flashcards/$cardId/lease',
    );

    return _parseToken(response.data);
  }

  /*
   * Un membro Editor acquisisce il lease
   * tramite il gruppo in cui ha il permesso.
   *
   * Funziona anche per il proprietario.
   */
  Future<LeaseToken> acquireGroup({
    required int groupId,
    required int cardId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/groups/$groupId/flashcards/$cardId/lease',
    );

    return _parseToken(response.data);
  }

  /*
   * Rinnova il lease prima della scadenza.
   *
   * Il backend richiede il token
   * nell'header X-Edit-Token.
   */
  Future<LeaseToken> renew({required int cardId, required String token}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/flashcards/$cardId/lease/renew',
      options: Options(headers: {'X-Edit-Token': token}),
    );

    return _parseToken(response.data);
  }

  /*
   * Rilascia il lease quando l'utente
   * termina o annulla la modifica.
   */
  Future<void> release({required int cardId, required String token}) async {
    await _dio.delete<void>(
      '/flashcards/$cardId/lease',
      options: Options(headers: {'X-Edit-Token': token}),
    );
  }

  /*
   * Il proprietario controlla se
   * la flashcard è già in modifica.
   */
  Future<LeaseStatus> getOwnerStatus(int cardId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/flashcards/$cardId/lease',
    );

    return _parseStatus(response.data);
  }

  /*
   * Un membro del gruppo controlla
   * se la flashcard è occupata.
   */
  Future<LeaseStatus> getGroupStatus({
    required int groupId,
    required int cardId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/groups/$groupId/flashcards/$cardId/lease',
    );

    return _parseStatus(response.data);
  }

  LeaseToken _parseToken(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta del lease non valida.');
    }

    return LeaseToken.fromJson(data);
  }

  LeaseStatus _parseStatus(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Stato del lease non valido.');
    }

    return LeaseStatus.fromJson(data);
  }
}
