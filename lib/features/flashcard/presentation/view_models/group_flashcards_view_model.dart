import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/group_flashcard.dart';
import '../../data/repositories/group_flashcards_repository.dart';

/*
 * Gestisce le flashcard condivise di un gruppo.
 *
 * La View osserva questo ViewModel.
 * Le richieste HTTP sono delegate al Repository.
 */
class GroupFlashcardsViewModel extends ChangeNotifier {
  final GroupFlashcardsRepository _repository;
  final int groupId;

  GroupFlashcardsViewModel(this._repository, {required this.groupId});

  List<GroupFlashcard> _cards = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;

  List<GroupFlashcard> get cards => List.unmodifiable(_cards);

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  /*
   * Carica le flashcard condivise.
   *
   * Il backend controlla che l'utente
   * appartenga al gruppo richiesto.
   */
  Future<void> load() async {
    if (_disposed || _isLoading || _isSaving) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getAll(groupId);

      if (_disposed) return;

      _cards = result;
    } on DioException catch (error) {
      if (_disposed) return;

      if (error.response?.statusCode == 403) {
        _errorMessage = 'Non puoi accedere alle flashcard di questo gruppo.';
      } else if (error.response?.statusCode == 404) {
        _errorMessage = 'Gruppo non disponibile.';
      } else if (error.response == null) {
        _errorMessage = 'Impossibile contattare il server.';
      } else {
        _errorMessage = 'Impossibile caricare le flashcard.';
      }
    } catch (_) {
      if (_disposed) return;

      _errorMessage = 'Errore durante il caricamento.';
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Duplica una flashcard condivisa
   * nella materia personale selezionata.
   */
  Future<bool> duplicate({required int cardId, required int subjectId}) async {
    if (_disposed || _isLoading || _isSaving) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.duplicate(
        groupId: groupId,
        cardId: cardId,
        subjectId: subjectId,
      );

      return !_disposed;
    } on DioException catch (error) {
      if (_disposed) return false;

      if (error.response?.statusCode == 404) {
        _actionError = 'Flashcard o materia non disponibile.';
      } else if (error.response?.statusCode == 403) {
        _actionError = 'Operazione non autorizzata.';
      } else if (error.response == null) {
        _actionError = 'Impossibile contattare il server.';
      } else {
        _actionError = 'Impossibile duplicare la flashcard.';
      }

      return false;
    } catch (_) {
      if (!_disposed) {
        _actionError = 'Errore durante la duplicazione.';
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
