import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../profile/data/models/user_profile.dart';
import '../../data/models/admin_stats.dart';
import '../../data/models/admin_users_page.dart';
import '../../data/repositories/admin_repository.dart';

/*
 * Gestisce lo stato della schermata Amministratore.
 *
 * Il Repository esegue le richieste HTTP.
 * Il ViewModel gestisce caricamenti, ricerca,
 * paginazione, modifiche ed errori.
 */
class AdminViewModel extends ChangeNotifier {
  final AdminRepository _repository;

  AdminViewModel(this._repository);

  AdminStats? _stats;
  AdminUsersPage? _usersPage;

  String _query = '';

  bool _isLoadingStats = false;
  bool _isLoadingUsers = false;
  int? _updatingUserId;
  bool _disposed = false;

  String? _statsError;
  String? _usersError;
  String? _actionError;

  // Identificano la richiesta più recente.
  int _statsRequestId = 0;
  int _usersRequestId = 0;

  AdminStats? get stats => _stats;
  AdminUsersPage? get usersPage => _usersPage;

  String get query => _query;

  bool get isLoadingStats => _isLoadingStats;
  bool get isLoadingUsers => _isLoadingUsers;
  bool get isUpdating => _updatingUserId != null;

  int? get updatingUserId => _updatingUserId;

  String? get statsError => _statsError;
  String? get usersError => _usersError;
  String? get actionError => _actionError;

  /*
   * Carica statistiche e prima pagina degli utenti.
   * Le due richieste sono indipendenti.
   */
  Future<void> load() async {
    if (_disposed) return;

    await Future.wait([loadStats(), loadUsers()]);
  }

  // Recupera le statistiche della piattaforma.
  Future<void> loadStats() async {
    if (_disposed) return;

    final requestId = ++_statsRequestId;

    _isLoadingStats = true;
    _statsError = null;
    notifyListeners();

    try {
      final result = await _repository.getStats();

      if (_disposed || requestId != _statsRequestId) return;

      _stats = result;
    } catch (error) {
      if (_disposed || requestId != _statsRequestId) return;

      _statsError = _readError(error, 'Impossibile caricare le statistiche.');
    } finally {
      if (!_disposed && requestId == _statsRequestId) {
        _isLoadingStats = false;
        notifyListeners();
      }
    }
  }

  /*
   * Recupera una pagina di utenti.
   *
   * Se parte una nuova ricerca prima della fine
   * della precedente, ignoriamo la risposta vecchia.
   */
  Future<void> loadUsers({int page = 0}) async {
    if (_disposed) return;

    final requestId = ++_usersRequestId;

    _isLoadingUsers = true;
    _usersError = null;
    notifyListeners();

    try {
      final result = await _repository.getUsers(query: _query, page: page);

      if (_disposed || requestId != _usersRequestId) return;

      _usersPage = result;
    } catch (error) {
      if (_disposed || requestId != _usersRequestId) return;

      _usersError = _readError(error, 'Impossibile caricare gli utenti.');
    } finally {
      if (!_disposed && requestId == _usersRequestId) {
        _isLoadingUsers = false;
        notifyListeners();
      }
    }
  }

  /*
   * Avvia una ricerca per nome o email.
   * Ogni nuova ricerca riparte dalla prima pagina.
   */
  Future<void> search(String value) async {
    if (_disposed || isUpdating) return;

    _query = value.trim();

    await loadUsers();
  }

  // Passa alla pagina successiva.
  Future<void> nextPage() async {
    final current = _usersPage;

    if (_disposed ||
        isUpdating ||
        _isLoadingUsers ||
        current == null ||
        !current.hasNextPage) {
      return;
    }

    await loadUsers(page: current.page + 1);
  }

  // Torna alla pagina precedente.
  Future<void> previousPage() async {
    final current = _usersPage;

    if (_disposed ||
        isUpdating ||
        _isLoadingUsers ||
        current == null ||
        !current.hasPreviousPage) {
      return;
    }

    await loadUsers(page: current.page - 1);
  }

  /*
   * Banna oppure riammette un utente.
   *
   * La modifica diventa visibile soltanto dopo
   * la conferma del backend.
   */
  Future<bool> updateStatus({
    required int userId,
    required AccountStatus status,
  }) async {
    if (_disposed || isUpdating || _isLoadingUsers) {
      return false;
    }

    _updatingUserId = userId;
    _actionError = null;
    notifyListeners();

    try {
      final updated = await _repository.updateStatus(
        userId: userId,
        status: status,
      );

      if (_disposed) return false;

      // Aggiorniamo l'utente usando la risposta del server.
      final current = _usersPage;

      if (current != null) {
        _usersPage = AdminUsersPage(
          users: [
            for (final user in current.users)
              if (user.id == updated.id) updated else user,
          ],
          totalElements: current.totalElements,
          totalPages: current.totalPages,
          page: current.page,
          size: current.size,
        );
      }

      // Ricarichiamo i conteggi dopo la modifica.
      await loadStats();

      return !_disposed;
    } catch (error) {
      if (!_disposed) {
        _actionError = _readError(
          error,
          'Impossibile modificare lo stato dell’utente.',
        );
      }

      return false;
    } finally {
      if (!_disposed) {
        _updatingUserId = null;
        notifyListeners();
      }
    }
  }

  /*
   * Traduce gli errori in messaggi leggibili.
   * Il controllo effettivo dei permessi resta
   * responsabilità del backend.
   */
  String _readError(Object error, String fallback) {
    if (error is FormatException) {
      return 'Risposta del server non valida.';
    }

    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 401) {
        return 'Sessione scaduta. Accedi nuovamente.';
      }

      if (status == 403) {
        return 'Non hai i permessi di amministratore.';
      }

      if (status == 404) {
        return 'Utente non trovato.';
      }

      if (status == 409) {
        return 'Operazione non consentita nello stato attuale.';
      }

      if (status == 400) {
        return 'Richiesta non valida.';
      }

      if (error.response == null) {
        return 'Impossibile contattare il server. '
            'Verifica lo stato prima di riprovare.';
      }
    }

    return fallback;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
