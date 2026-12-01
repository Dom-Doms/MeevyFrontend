import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../group/data/models/study_group.dart';
import '../../../group/data/repositories/groups_repository.dart';
import '../../data/models/flashcard_share.dart';
import '../../data/repositories/flashcard_shares_repository.dart';


/*
 * Gestisce la condivisione di una flashcard personale.
 *
 * Recupera sia i gruppi dell'utente sia
 * le condivisioni già esistenti.
 */
class FlashcardSharesViewModel extends ChangeNotifier {
  final FlashcardSharesRepository _repository;
  final GroupsRepository _groupsRepository;
  final int cardId;

  FlashcardSharesViewModel(
    this._repository,
    this._groupsRepository, {
    required this.cardId,
  });

  List<StudyGroup> _groups = [];
  List<FlashcardShare> _shares = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;

  List<FlashcardShare> get shares => List.unmodifiable(_shares);

  List<StudyGroup> get groups => List.unmodifiable(_groups);

  // Esclude i gruppi con cui la flashcard è già condivisa.
  List<StudyGroup> get availableGroups {
    final sharedIds = _shares.map((share) => share.groupId).toSet();

    return List.unmodifiable(
      _groups.where((group) => !sharedIds.contains(group.id)),
    );
  }

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  Future<void> load() async {
    if (_disposed || _isLoading || _isSaving) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final groups = await _groupsRepository.getAll();
      final shares = await _repository.getShares(cardId);

      if (_disposed) return;

      _groups = groups;
      _shares = shares;
    } catch (_) {
      if (!_disposed) {
        _errorMessage = 'Impossibile caricare le condivisioni.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Condivide la flashcard con i gruppi selezionati.
   *
   * Aggiorna lo stato locale soltanto dopo
   * la conferma del backend.
   */
  Future<bool> share(List<int> groupIds) async {
    if (_disposed || _isLoading || _isSaving) {
      return false;
    }

    final selected = groupIds.toSet();

    final allowed = availableGroups.map((group) => group.id).toSet();

    if (selected.isEmpty || !allowed.containsAll(selected)) {
      _actionError = 'Seleziona gruppi validi.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      final created = await _repository.share(
        cardId: cardId,
        groupIds: selected.toList(),
      );

      if (_disposed) return false;

      _shares = [..._shares, ...created];
      return true;
    } on DioException catch (error) {
      if (_disposed) return false;

      final status = error.response?.statusCode;

      if (status == 409) {
        _actionError =
            'La flashcard è già condivisa con uno '
            'dei gruppi selezionati.';
      } else if (status == 403 || status == 404) {
        _actionError =
            'Non puoi condividere la flashcard '
            'con uno dei gruppi selezionati.';
      } else if (status == 400) {
        _actionError = 'Selezione non valida.';
      } else {
        _actionError = 'Condivisione non riuscita.';
      }

      return false;
    } catch (_) {
      if (!_disposed) {
        _actionError = 'Condivisione non riuscita.';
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
 * Revoca la condivisione con un singolo gruppo.
 * Aggiorna l'elenco soltanto dopo la conferma del server.
 */
  Future<bool> removeShare(int groupId) async {
    if (_disposed || _isLoading || _isSaving) {
      return false;
    }

    if (!_shares.any((share) => share.groupId == groupId)) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.removeShare(cardId: cardId, groupId: groupId);

      if (_disposed) return false;

      _shares = _shares.where((share) => share.groupId != groupId).toList();

      return true;
    } on DioException catch (error) {
      if (_disposed) return false;

      _actionError = error.response?.statusCode == 404
          ? 'Condivisione non più disponibile.'
          : 'Impossibile rimuovere la condivisione.';

      return false;
    } catch (_) {
      if (!_disposed) {
        _actionError = 'Errore durante la revoca.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
