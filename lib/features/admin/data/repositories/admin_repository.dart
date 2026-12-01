import 'package:dio/dio.dart';

import '../../../profile/data/models/user_profile.dart';
import '../models/admin_stats.dart';
import '../models/admin_user.dart';
import '../models/admin_users_page.dart';

/*
 * Gestisce le API riservate all'amministratore.
 *
 * Utilizza il Dio autenticato già configurato
 * dall'applicazione Meevy.
 *
 * Non contiene stato o logica della schermata.
 */
class AdminRepository {
  final Dio _dio;

  AdminRepository(this._dio);

  // Recupera le statistiche generali della piattaforma.
  Future<AdminStats> getStats() async {
    final response = await _dio.get<Map<String, dynamic>>('/admin/stats');

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta delle statistiche non valida.');
    }

    return AdminStats.fromJson(data);
  }

  /*
   * Cerca gli utenti della piattaforma.
   *
   * Il backend gestisce ricerca e paginazione.
   * Le pagine iniziano dall'indice 0.
   */
  Future<AdminUsersPage> getUsers({
    String query = '',
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/users',
      queryParameters: {'q': query, 'page': page, 'size': size},
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta degli utenti non valida.');
    }

    return AdminUsersPage.fromJson(data);
  }

  /*
   * Banna oppure riammette un utente.
   *
   * L'amministratore può impostare soltanto
   * ACTIVE o BANNED, come previsto dal backend.
   *
   * Restituisce i dati aggiornati dell'utente.
   */
  Future<AdminUser> updateStatus({
    required int userId,
    required AccountStatus status,
  }) async {
    if (status == AccountStatus.suspended) {
      throw ArgumentError(
        'La sospensione non è gestibile dall’amministratore.',
      );
    }

    final response = await _dio.patch<Map<String, dynamic>>(
      '/admin/users/$userId/status',
      data: {'status': status.name.toUpperCase()},
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta dell’aggiornamento non valida.');
    }

    return AdminUser.fromJson(data);
  }
}
