import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/group_pomodoro.dart';
import '../../data/repositories/group_pomodoro_repository.dart';

/*
 * Gestisce lo stato del Pomodoro condiviso.
 *
 * Il backend è la fonte autorevole.
 * Stopwatch serve soltanto per visualizzare
 * il countdown tra due sincronizzazioni.
 */
class GroupPomodoroViewModel extends ChangeNotifier {
  final GroupPomodoroRepository _repository;

  final int groupId;
  final int eventId;

  GroupPomodoroViewModel(
    this._repository, {
    required this.groupId,
    required this.eventId,
  });

  GroupPomodoro? _session;

  bool _isLoading = false;
  bool _isActing = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;

  Timer? _ticker;
  final Stopwatch _clock = Stopwatch();

  GroupPomodoro? get session => _session;

  bool get isLoading => _isLoading;
  bool get isActing => _isActing;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  /*
   * Tempo totale residuo mostrato all'utente.
   *
   * In RUNNING sottrae i secondi trascorsi
   * dall'ultimo snapshot del server.
   *
   * In READY e PAUSED il tempo resta fermo.
   */
  int get displayRemainingSessionSeconds {
    final current = _session;

    if (current == null) return 0;

    if (current.status != GroupPomodoroStatus.running) {
      return current.remainingSessionSeconds;
    }

    return max(0, current.remainingSessionSeconds - _clock.elapsed.inSeconds);
  }

  /*
   * Individua la fase corrente.
   *
   * Considera i cicli completi, evitando che
   * il countdown si blocchi alla fine di una fase.
   */
  GroupPomodoroPhase? get displayPhase {
    final current = _session;

    if (current == null || current.isFinished) {
      return null;
    }

    if (current.status != GroupPomodoroStatus.running) {
      return current.phase;
    }

    final remaining = displayRemainingSessionSeconds;

    if (remaining == 0) return null;

    final elapsed = current.totalDurationSeconds - remaining;

    final cycleDuration =
        current.studyDurationSeconds + current.breakDurationSeconds;

    final position = elapsed % cycleDuration;

    return position < current.studyDurationSeconds
        ? GroupPomodoroPhase.study
        : GroupPomodoroPhase.breakTime;
  }

  /*
   * Calcola i secondi mancanti al termine
   * della fase visualizzata.
   */
  int get displayRemainingPhaseSeconds {
    final current = _session;

    if (current == null || current.isFinished) {
      return 0;
    }

    if (current.status != GroupPomodoroStatus.running) {
      return current.remainingPhaseSeconds;
    }

    final remaining = displayRemainingSessionSeconds;

    if (remaining == 0) return 0;

    final elapsed = current.totalDurationSeconds - remaining;

    final cycleDuration =
        current.studyDurationSeconds + current.breakDurationSeconds;

    final position = elapsed % cycleDuration;

    final phaseRemaining = position < current.studyDurationSeconds
        ? current.studyDurationSeconds - position
        : cycleDuration - position;

    return min(remaining, phaseRemaining);
  }

  /*
   * Numero del ciclo visualizzato.
   */
  int get displayCycleNumber {
    final current = _session;

    if (current == null) return 0;

    if (current.status != GroupPomodoroStatus.running) {
      return current.cycleNumber;
    }

    final cycleDuration =
        current.studyDurationSeconds + current.breakDurationSeconds;

    final elapsed =
        current.totalDurationSeconds - displayRemainingSessionSeconds;

    return min(current.cycleCount, elapsed ~/ cycleDuration + 1);
  }

  /*
   * Progresso della fase corrente,
   * utilizzato dal timer circolare.
   */
  double get phaseProgress {
    final current = _session;
    final phase = displayPhase;

    if (current == null) return 0;

    if (current.isFinished) return 1;

    if (current.status == GroupPomodoroStatus.ready) {
      return 0;
    }

    if (phase == null) return 1;

    final duration = phase == GroupPomodoroPhase.study
        ? current.studyDurationSeconds
        : current.breakDurationSeconds;

    return (1 - displayRemainingPhaseSeconds / duration)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  String get statusLabel {
    return switch (_session?.status) {
      GroupPomodoroStatus.ready => 'Da avviare',
      GroupPomodoroStatus.running => 'In corso',
      GroupPomodoroStatus.paused => 'In pausa',
      GroupPomodoroStatus.completed => 'Completato',
      GroupPomodoroStatus.cancelled => 'Annullato',
      null => 'Caricamento',
    };
  }

  String get phaseLabel {
    return switch (displayPhase) {
      GroupPomodoroPhase.study => 'Studio',
      GroupPomodoroPhase.breakTime => 'Pausa',
      null => 'Sessione terminata',
    };
  }

  String get formattedPhaseRemaining =>
      _formatDuration(displayRemainingPhaseSeconds);

  String get formattedSessionRemaining =>
      _formatDuration(displayRemainingSessionSeconds);

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remaining = seconds % 60;

    String two(int value) => value.toString().padLeft(2, '0');

    if (hours > 0) {
      return '$hours:${two(minutes)}:${two(remaining)}';
    }

    return '${two(minutes)}:${two(remaining)}';
  }

  /*
   * Recupera lo stato autorevole dal backend.
   */
  Future<void> load() async {
    if (_disposed || _isLoading || _isActing) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getState(
        groupId: groupId,
        eventId: eventId,
      );

      if (_disposed) return;

      _applySnapshot(result);
    } on DioException catch (error) {
      if (_disposed) return;

      _errorMessage = _readError(error);
    } catch (_) {
      if (_disposed) return;

      _errorMessage = 'Impossibile aggiornare il Pomodoro.';
    } finally {
      _isLoading = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /*
   * Sincronizza il countdown con una nuova
   * risposta ricevuta dal server.
   */
  void _applySnapshot(GroupPomodoro result) {
    _ticker?.cancel();
    _ticker = null;

    _clock.stop();
    _clock.reset();

    _session = result;

    if (result.status != GroupPomodoroStatus.running ||
        result.remainingSessionSeconds <= 0) {
      notifyListeners();
      return;
    }

    _clock.start();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;

      if (displayRemainingSessionSeconds == 0) {
        _ticker?.cancel();
        _ticker = null;

        // Il backend verifica il completamento.
        unawaited(load());
        return;
      }

      notifyListeners();
    });

    notifyListeners();
  }

  /*
   * Esegue una transizione richiesta dall'utente.
   *
   * La risposta contiene già lo stato aggiornato:
   * non serve eseguire un'altra GET dopo ogni POST.
   */
  Future<void> _execute(Future<GroupPomodoro> Function() action) async {
    if (_disposed || _isLoading || _isActing) return;

    _isActing = true;
    _actionError = null;
    notifyListeners();

    try {
      final result = await action();

      if (_disposed) return;

      _applySnapshot(result);
    } on DioException catch (error) {
      if (_disposed) return;

      _actionError = _readError(error);
    } catch (_) {
      if (_disposed) return;

      _actionError =
          'Esito non confermato. Aggiorna lo stato '
          'prima di riprovare.';
    } finally {
      _isActing = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  String _readError(DioException error) {
    final status = error.response?.statusCode;

    if (status == 401) {
      return 'Sessione di accesso non valida.';
    }

    if (status == 403) {
      return 'Non hai i permessi necessari. '
          'Per controllare il timer devi essere iscritto.';
    }

    if (status == 404) {
      return 'Sessione Pomodoro non disponibile.';
    }

    if (status == 409) {
      return 'Operazione non consentita nello stato attuale. '
          'Aggiorna il timer.';
    }

    if (error.response == null) {
      return 'Connessione non disponibile. '
          'Aggiorna lo stato prima di riprovare.';
    }

    return 'Operazione non riuscita.';
  }

  Future<void> start() {
    return _execute(
      () => _repository.start(groupId: groupId, eventId: eventId),
    );
  }

  Future<void> pause() {
    return _execute(
      () => _repository.pause(groupId: groupId, eventId: eventId),
    );
  }

  Future<void> resume() {
    return _execute(
      () => _repository.resume(groupId: groupId, eventId: eventId),
    );
  }

  Future<void> cancel() {
    return _execute(
      () => _repository.cancel(groupId: groupId, eventId: eventId),
    );
  }

  @override
  void dispose() {
    _disposed = true;

    _ticker?.cancel();
    _clock.stop();

    super.dispose();
  }
}
