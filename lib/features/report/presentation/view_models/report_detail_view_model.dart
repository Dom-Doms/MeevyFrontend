import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/report.dart';
import '../../data/models/report_history.dart';
import '../../data/models/report_types.dart';
import '../../data/repositories/report_repository.dart';

/*
 * Gestisce il dettaglio di una segnalazione.
 *
 * Il dettaglio può essere consultato anche dall'autore.
 * Le operazioni di moderazione e lo storico interno
 * sono disponibili soltanto nella modalità moderation.
 *
 * Il backend rimane responsabile delle autorizzazioni
 * e delle transizioni di stato.
 */
class ReportDetailViewModel extends ChangeNotifier {
  final ReportRepository _repository;

  final int reportId;
  final bool moderation;

  ReportDetailViewModel(
    this._repository, {
    required this.reportId,
    this.moderation = false,
  }) {
    if (reportId <= 0) {
      throw ArgumentError.value(
        reportId,
        'reportId',
        'Identificativo non valido.',
      );
    }
  }

  Report? _report;
  List<ReportHistory> _history = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _errorMessage;
  String? _actionError;
  String? _historyError;

  // Identifica il caricamento più recente.
  int _requestId = 0;

  Report? get report => _report;

  List<ReportHistory> get history => List.unmodifiable(_history);

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;
  String? get historyError => _historyError;

  /*
   * Recupera il dettaglio dal server.
   *
   * Lo storico viene richiesto soltanto
   * nelle schermate di moderazione.
   */
  Future<void> load() async {
    if (_disposed || _isSaving) return;

    final requestId = ++_requestId;

    _isLoading = true;
    _errorMessage = null;
    _actionError = null;
    _historyError = null;
    notifyListeners();

    try {
      final result = await _repository.getById(reportId);

      if (_disposed || requestId != _requestId) {
        return;
      }

      _report = result;

      if (moderation) {
        await _loadHistory(requestId);
      } else {
        _history = [];
      }
    } catch (error) {
      if (_disposed || requestId != _requestId) {
        return;
      }

      _report = null;
      _history = [];

      _errorMessage = _readError(
        error,
        'Impossibile caricare la segnalazione.',
      );
    } finally {
      if (!_disposed && requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Recupera lo storico indipendentemente
   * dal caricamento del dettaglio.
   *
   * Se fallisce, il dettaglio resta consultabile.
   */
  Future<void> _loadHistory(int requestId) async {
    try {
      final result = await _repository.getHistory(reportId);

      if (_disposed || requestId != _requestId) {
        return;
      }

      _history = result;
      _historyError = null;
    } catch (error) {
      if (_disposed || requestId != _requestId) {
        return;
      }

      _history = [];
      _historyError = _readError(error, 'Impossibile caricare lo storico.');
    }
  }

  // Prende in carico una segnalazione disponibile.
  Future<bool> take() {
    return _execute(
      () => _repository.take(reportId),
      fallback: 'Impossibile prendere in carico la segnalazione.',
    );
  }

  // Inoltra la segnalazione all'amministrazione.
  Future<bool> escalate(String note) {
    if (note.trim().isEmpty || note.trim().length > 500) {
      return _invalidNote();
    }

    return _execute(
      () => _repository.escalate(reportId: reportId, note: note.trim()),
      fallback: 'Impossibile inoltrare la segnalazione.',
    );
  }

  /*
   * Risolve una segnalazione.
   *
   * NONE chiude senza sanzione.
   * REMOVE_MEMBER richiede i permessi previsti
   * dal backend per espellere un membro.
   */
  Future<bool> resolve({
    required ReportResolutionAction action,
    required String note,
  }) {
    if (note.trim().isEmpty || note.trim().length > 500) {
      return _invalidNote();
    }

    return _execute(
      () => _repository.resolve(
        reportId: reportId,
        action: action,
        note: note.trim(),
      ),
      fallback: 'Impossibile risolvere la segnalazione.',
    );
  }

  // Rifiuta una segnalazione con motivazione.
  Future<bool> reject(String note) {
    if (note.trim().isEmpty || note.trim().length > 500) {
      return _invalidNote();
    }

    return _execute(
      () => _repository.reject(reportId: reportId, note: note.trim()),
      fallback: 'Impossibile rifiutare la segnalazione.',
    );
  }

  // Segnala una motivazione non valida.
  Future<bool> _invalidNote() async {
    if (_disposed || _isSaving || _isLoading) {
      return false;
    }

    _actionError = 'Inserisci una motivazione da 1 a 500 caratteri.';
    notifyListeners();

    return false;
  }

  /*
   * Esegue una sola operazione di moderazione per volta.
   *
   * Aggiorna la segnalazione solo dopo la risposta
   * positiva del server e ricarica lo storico.
   *
   * Un errore nello storico non annulla un'operazione
   * già completata correttamente.
   */
  Future<bool> _execute(
    Future<Report> Function() operation, {
    required String fallback,
  }) async {
    if (_disposed ||
        !moderation ||
        _report == null ||
        _isLoading ||
        _isSaving) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      final updated = await operation();

      if (_disposed) return false;

      _report = updated;

      // Recupera gli interventi dopo la modifica.
      await _loadHistory(_requestId);

      return !_disposed;
    } catch (error) {
      if (!_disposed) {
        _actionError = _readError(error, fallback);
      }

      return false;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  // Traduce gli errori HTTP in messaggi leggibili.
  String _readError(Object error, String fallback) {
    if (error is FormatException) {
      return 'Risposta del server non valida.';
    }

    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 400) {
        return 'Dati della richiesta non validi.';
      }

      if (status == 401) {
        return 'Sessione scaduta. Accedi nuovamente.';
      }

      if (status == 403) {
        debugPrint(
          'REPORT 403: ${error.requestOptions.method} '
              '${error.requestOptions.path}',
        );

        return 'Non hai i permessi per questa operazione.';
      }
      if (status == 404) {
        return 'Segnalazione non disponibile.';
      }

      if (status == 409) {
        return 'Lo stato della segnalazione è cambiato. '
            'Aggiorna i dati prima di riprovare.';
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
    _requestId++;
    super.dispose();
  }
}
