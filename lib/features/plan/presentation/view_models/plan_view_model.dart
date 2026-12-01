import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/plan.dart';
import '../../data/models/plan_item.dart';
import '../../data/repositories/plan_repository.dart';
import '../../../profile/data/repositories/profile_repository.dart';

/*
 * Gestisce lo stato del piano di studio condiviso.
 *
 * Ogni istanza appartiene a un solo gruppo.
 * Le operazioni HTTP vengono delegate al Repository.
 */
class PlanViewModel extends ChangeNotifier {
  final PlanRepository _repository;
  final ProfileRepository _profileRepository;
  final int groupId;

  PlanViewModel(
    this._repository,
    this._profileRepository, {
    required this.groupId,
  });

  StudyPlan? _plan;
  List<PlanItem> _items = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _saveError;
  int? _currentUserId;

  int? get currentUserId => _currentUserId;

  StudyPlan? get plan => _plan;
  List<PlanItem> get items => List.unmodifiable(_items);

  bool get hasPlan => _plan != null;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;
  String? get saveError => _saveError;

  // Numero di attività completate.
  int get completedCount => _items.where((item) => item.completed).length;

  // Numero di attività ancora da completare.
  int get pendingCount => _items.length - completedCount;

  /*
   * Avanzamento del piano, compreso tra 0 e 1.
   *
   * Non richiede un endpoint aggiuntivo:
   * viene calcolato dalle attività già recuperate.
   */
  double get progress {
    if (_items.isEmpty) return 0;

    return completedCount / _items.length;
  }

  /*
   * Restituisce la scadenza più vicina tra
   * le attività non ancora completate.
   *
   * Comprende anche le attività scadute,
   * che devono rimanere visibili.
   */
  PlanItem? get nextDueItem {
    PlanItem? next;

    for (final item in _items) {
      if (item.completed || item.dueDate == null) {
        continue;
      }

      if (next == null || item.dueDate!.isBefore(next.dueDate!)) {
        next = item;
      }
    }

    return next;
  }

  /*
   * Carica piano e attività dal backend.
   *
   * Se il piano non esiste, il Repository
   * restituisce null: non è un errore.
   */
  Future<void> load({bool includeIdentity = true}) async {
    if (_disposed || _isLoading || _isSaving) return;

    _isLoading = true;
    _errorMessage = null;
    _saveError = null;
    notifyListeners();
    // Recupera l'identità dell'utente per i permessi UI.
    // Il fallimento non impedisce di consultare il piano.
    // Il riepilogo della Dashboard non richiede
    // un'altra chiamata per recuperare l'identità.
    if (includeIdentity) {
      try {
        final profile = await _profileRepository.getMe();

        if (_disposed) return;

        _currentUserId = profile.id;
      } catch (_) {
        if (_disposed) return;

        _currentUserId = null;
      }
    }
    try {
      final result = await _repository.getPlan(groupId);

      if (_disposed) return;

      final List<PlanItem> loadedItems;

      if (result == null) {
        loadedItems = [];
      } else {
        loadedItems = await _repository.getItems(groupId);
      }

      if (_disposed) return;

      // Aggiorniamo i dati soltanto dopo
      // aver completato entrambi i caricamenti.
      _plan = result;
      _items = loadedItems;
    } on DioException catch (error) {
      if (_disposed) return;

      _errorMessage = _handleError(error);
    } on FormatException {
      if (_disposed) return;

      _errorMessage = 'Risposta del server non valida.';
    } catch (_) {
      if (_disposed) return;

      _errorMessage = 'Impossibile caricare il piano.';
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Crea il piano di studio del gruppo.
  Future<bool> createPlan(String title) {
    if (_plan != null) return Future.value(false);

    return _executeMutation(() async {
      final created = await _repository.createPlan(
        groupId: groupId,
        title: title.trim(),
      );

      if (_disposed) return;

      _plan = created;
      _items = [];
    });
  }

  // Modifica il titolo del piano.
  Future<bool> updatePlan(String title) {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      final updated = await _repository.updatePlan(
        groupId: groupId,
        title: title.trim(),
      );

      if (_disposed) return;

      _plan = updated;
    });
  }

  /*
   * Elimina il piano e tutte le attività.
   *
   * Il backend consente questa operazione
   * soltanto al proprietario del gruppo.
   */
  Future<bool> deletePlan() {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      await _repository.deletePlan(groupId);

      if (_disposed) return;

      _plan = null;
      _items = [];
    });
  }

  // Aggiunge un'attività alla checklist condivisa.
  Future<bool> addItem({required String text, DateTime? dueDate}) {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      final created = await _repository.addItem(
        groupId: groupId,
        text: text.trim(),
        dueDate: dueDate,
      );

      if (_disposed) return;

      _items = [..._items, created]..sort((a, b) => a.id.compareTo(b.id));
    });
  }

  // Modifica il testo e la scadenza di un'attività.
  Future<bool> updateItem({
    required int itemId,
    required String text,
    DateTime? dueDate,
  }) {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      final updated = await _repository.updateItem(
        groupId: groupId,
        itemId: itemId,
        text: text.trim(),
        dueDate: dueDate,
      );

      if (_disposed) return;

      _replaceItem(updated);
    });
  }

  /*
   * Completa oppure riapre un'attività.
   *
   * Non aggiorniamo lo stato prima della
   * risposta del server, perché il completamento
   * è condiviso fra tutti i membri del gruppo.
   */
  Future<bool> setCompleted({required int itemId, required bool completed}) {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      final updated = await _repository.setCompleted(
        groupId: groupId,
        itemId: itemId,
        completed: completed,
      );

      if (_disposed) return;

      _replaceItem(updated);
    });
  }

  // Elimina una singola attività.
  Future<bool> deleteItem(int itemId) {
    if (_plan == null) return Future.value(false);

    return _executeMutation(() async {
      await _repository.deleteItem(groupId: groupId, itemId: itemId);

      if (_disposed) return;

      _items = _items.where((item) => item.id != itemId).toList();
    });
  }

  /*
   * Sostituisce un'attività con la versione
   * aggiornata restituita dal backend.
   */
  void _replaceItem(PlanItem updated) {
    final index = _items.indexWhere((item) => item.id == updated.id);

    if (index == -1) return;

    final updatedItems = List<PlanItem>.of(_items);
    updatedItems[index] = updated;

    _items = updatedItems;
  }

  /*
   * Esegue una modifica senza nascondere la schermata.
   *
   * Una sola operazione di scrittura per volta:
   * evita richieste duplicate dalla stessa interfaccia.
   *
   * Non sostituisce la sincronizzazione del backend.
   */
  Future<bool> _executeMutation(Future<void> Function() action) async {
    if (_disposed || _isLoading || _isSaving) {
      return false;
    }

    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      await action();

      return !_disposed;
    } on DioException catch (error) {
      if (!_disposed) {
        _saveError = _handleError(error);
      }

      return false;
    } on FormatException {
      if (!_disposed) {
        _saveError = 'Risposta del server non valida.';
      }

      return false;
    } catch (_) {
      if (!_disposed) {
        _saveError = 'Operazione non riuscita. Riprova.';
      }

      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  /*
   * Traduce gli errori HTTP in messaggi
   * comprensibili per l'utente.
   */
  String _handleError(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;

    final String? code = data is Map && data['code'] is String
        ? data['code'] as String
        : null;

    if (status == 401) {
      return 'Sessione non più valida.';
    }

    if (status == 403) {
      return 'Non hai i permessi necessari.';
    }

    if (status == 404) {
      return 'Il piano o l’attività non è più disponibile.';
    }

    if (status == 409) {
      if (code == 'CONCURRENT_MODIFICATION') {
        return 'Il contenuto è stato modificato da un altro '
            'utente. Aggiorna il piano e riprova.';
      }

      return 'Operazione in conflitto con i dati attuali. '
          'Aggiorna il piano e riprova.';
    }

    if (status == 400) {
      return 'Controlla i dati inseriti.';
    }

    if (error.response == null) {
      return 'Impossibile contattare il server.';
    }

    return 'Operazione non riuscita. Riprova.';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
