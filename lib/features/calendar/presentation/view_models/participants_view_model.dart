import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../profile/data/repositories/profile_repository.dart';
import '../../data/models/session_participant.dart';
import '../../data/repositories/participants_repository.dart';

/*
 * Gestisce gli iscritti a una sessione.
 *
 * La stessa classe potrà essere riutilizzata
 * nel dettaglio delle sessioni in presenza.
 */
class ParticipantsViewModel extends ChangeNotifier {
  final ParticipantsRepository _repository;
  final ProfileRepository _profileRepository;

  final int groupId;
  final int eventId;

  ParticipantsViewModel(
    this._repository,
    this._profileRepository, {
    required this.groupId,
    required this.eventId,
  });

  List<SessionParticipant> _participants = [];

  int? _currentUserId;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _loaded = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;

  List<SessionParticipant> get participants => List.unmodifiable(_participants);

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLoaded => _loaded;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  bool get isJoined =>
      _currentUserId != null &&
      _participants.any((person) => person.userId == _currentUserId);

  /*
   * Recupera l'identità dell'utente e gli iscritti.
   *
   * Non presumiamo che il primo partecipante
   * sia necessariamente l'utente corrente.
   */
  Future<void> initialize() async {
    if (_disposed || _isLoading || _loaded) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _profileRepository.getMe();

      if (_disposed) return;

      _currentUserId = profile.id;

      final result = await _repository.getParticipants(
        groupId: groupId,
        eventId: eventId,
      );

      if (_disposed) return;

      _participants = result;
      _loaded = true;
    } catch (error) {
      if (_disposed) return;

      _errorMessage = _readError(error);
    } finally {
      _isLoading = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /*
   * Aggiorna la lista senza recuperare nuovamente
   * il profilo dell'utente.
   */
  Future<void> load() async {
    if (_disposed || _isLoading || _isSaving) return;

    if (_currentUserId == null) {
      await initialize();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getParticipants(
        groupId: groupId,
        eventId: eventId,
      );

      if (_disposed) return;

      _participants = result;
      _loaded = true;
    } catch (error) {
      if (_disposed) return;

      _errorMessage = _readError(error);
    } finally {
      _isLoading = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /*
   * L'iscrizione restituisce già il partecipante.
   * Aggiorniamo la lista senza una GET obbligatoria.
   */
  Future<bool> join() async {
    if (_disposed || !_loaded || _isLoading || _isSaving || isJoined) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      final participant = await _repository.join(
        groupId: groupId,
        eventId: eventId,
      );

      if (_disposed) return false;

      _participants = [
        ..._participants.where((item) => item.userId != participant.userId),
        participant,
      ];

      return true;
    } catch (error) {
      if (!_disposed) {
        _actionError = _readError(error);
      }
      return false;
    } finally {
      _isSaving = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /*
   * L'uscita è idempotente sul backend.
   */
  Future<bool> leave() async {
    if (_disposed || !_loaded || _isLoading || _isSaving || !isJoined) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.leave(groupId: groupId, eventId: eventId);

      if (_disposed) return false;

      _participants = _participants
          .where((person) => person.userId != _currentUserId)
          .toList();

      return true;
    } catch (error) {
      if (!_disposed) {
        _actionError = _readError(error);
      }
      return false;
    } finally {
      _isSaving = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  String _readError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 401) {
        return 'Sessione di accesso non valida.';
      }

      if (status == 403 || status == 404) {
        return 'Sessione o partecipanti non disponibili.';
      }

      if (status == 409) {
        return 'Operazione non consentita: '
            'sessione terminata, posti esauriti '
            'oppure iscrizione non disponibile.';
      }

      if (error.response == null) {
        return 'Impossibile contattare il server. '
            'Aggiorna prima di riprovare.';
      }
    }

    return 'Impossibile aggiornare i partecipanti.';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
