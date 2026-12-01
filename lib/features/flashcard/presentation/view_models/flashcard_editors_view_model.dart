import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../group/data/models/group_member.dart';
import '../../../group/data/repositories/groups_repository.dart';
import '../../data/repositories/flashcard_shares_repository.dart';

/*
 * Gestisce i permessi Editor di una flashcard
 * condivisa con uno specifico gruppo.
 */
class FlashcardEditorsViewModel extends ChangeNotifier {
  final FlashcardSharesRepository _repository;
  final GroupsRepository _groupsRepository;

  final int cardId;
  final int groupId;
  final int ownerId;

  FlashcardEditorsViewModel(
    this._repository,
    this._groupsRepository, {
    required this.cardId,
    required this.groupId,
    required this.ownerId,
  });

  List<GroupMember> _members = [];
  Set<int> _editorIds = {};

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;

  // Il proprietario può già modificare la flashcard.
  // Non deve ricevere un permesso Editor.
  List<GroupMember> get members =>
      List.unmodifiable(_members.where((member) => member.userId != ownerId));

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  bool isEditor(int userId) => _editorIds.contains(userId);

  /*
   * Recupera i membri del gruppo e i permessi
   * realmente presenti sul backend.
   */
  Future<void> load() async {
    if (_disposed || _isLoading || _isSaving) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final members = await _groupsRepository.getMembers(groupId);

      final editors = await _repository.getEditors(
        cardId: cardId,
        groupId: groupId,
      );

      if (_disposed) return;

      _members = members;
      _editorIds = editors;
    } catch (_) {
      if (!_disposed) {
        _errorMessage = 'Impossibile caricare i permessi Editor.';
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Concede o revoca il permesso Editor.
   *
   * L'interfaccia viene aggiornata soltanto
   * dopo che il backend conferma l'operazione.
   */
  Future<bool> setEditor({required int userId, required bool enabled}) async {
    if (_disposed || _isLoading || _isSaving) {
      return false;
    }

    // Evita operazioni sul proprietario o su
    // utenti non presenti nell'elenco del gruppo.
    if (userId == ownerId ||
        !_members.any((member) => member.userId == userId)) {
      _actionError = 'Membro non valido.';
      notifyListeners();
      return false;
    }

    if (_editorIds.contains(userId) == enabled) {
      return true;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      if (enabled) {
        await _repository.grantEditor(
          cardId: cardId,
          groupId: groupId,
          userId: userId,
        );
      } else {
        await _repository.revokeEditor(
          cardId: cardId,
          groupId: groupId,
          userId: userId,
        );
      }

      if (_disposed) return false;

      // Crea un nuovo insieme per mantenere
      // esplicito l'aggiornamento dello stato.
      final updated = {..._editorIds};

      if (enabled) {
        updated.add(userId);
      } else {
        updated.remove(userId);
      }

      _editorIds = updated;
      return true;
    } on DioException catch (error) {
      if (_disposed) return false;

      final status = error.response?.statusCode;

      if (status == 403 || status == 404) {
        _actionError = 'Non puoi modificare questo permesso.';
      } else if (status == 409) {
        _actionError = 'Permesso già aggiornato. Ricarica l’elenco.';
      } else if (error.response == null) {
        _actionError = 'Impossibile contattare il server.';
      } else {
        _actionError = 'Impossibile aggiornare il permesso.';
      }

      return false;
    } catch (_) {
      if (!_disposed) {
        _actionError = 'Errore durante l’aggiornamento.';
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
