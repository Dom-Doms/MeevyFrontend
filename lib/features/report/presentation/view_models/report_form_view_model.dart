import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/report.dart';
import '../../data/models/report_types.dart';
import '../../data/repositories/report_repository.dart';

/*
 * Gestisce il form di creazione di una segnalazione.
 *
 * Il tipo e il contenuto segnalato vengono
 * stabiliti dalla schermata di provenienza.
 *
 * L'utente deve inserire soltanto la motivazione.
 */
class ReportFormViewModel extends ChangeNotifier {
  final ReportRepository _repository;

  final ReportTargetType targetType;
  final int? groupId;
  final int? targetId;

  ReportFormViewModel(
    this._repository, {
    required this.targetType,
    this.groupId,
    this.targetId,
  });

  String _reason = '';

  bool _isSubmitting = false;
  bool _disposed = false;

  String? _errorMessage;
  Report? _createdReport;

  String get reason => _reason;

  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Report? get createdReport => _createdReport;

  bool get canSubmit =>
      !_disposed &&
      !_isSubmitting &&
      _createdReport == null &&
      _validate() == null;

  // Aggiorna la motivazione inserita dall'utente.
  void setReason(String value) {
    if (_disposed || _isSubmitting || _createdReport != null) {
      return;
    }

    _reason = value;
    _errorMessage = null;
    notifyListeners();
  }

  /*
   * Crea la segnalazione.
   *
   * Restituisce la risposta del backend in caso
   * di successo, altrimenti null.
   *
   * Evita richieste duplicate dalla stessa schermata.
   */
  Future<Report?> submit() async {
    if (_disposed || _isSubmitting || _createdReport != null) {
      return null;
    }

    final validationError = _validate();

    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.create(
        targetType: targetType,
        reason: _reason.trim(),
        groupId: groupId,
        targetId: targetId,
      );

      if (_disposed) return null;

      _createdReport = result;
      return result;
    } catch (error) {
      if (!_disposed) {
        _errorMessage = _readError(error);
      }

      return null;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  /*
   * Controlla i dati prima dell'invio.
   *
   * Il backend ripete le verifiche e applica
   * le autorizzazioni effettive.
   */
  String? _validate() {
    final text = _reason.trim();

    if (text.isEmpty) {
      return 'Inserisci una motivazione.';
    }

    if (text.length > 1500) {
      return 'La motivazione non può superare 1500 caratteri.';
    }

    if (groupId != null && groupId! <= 0) {
      return 'Gruppo non valido.';
    }

    if (targetId != null && targetId! <= 0) {
      return 'Contenuto da segnalare non valido.';
    }

    if (targetType != ReportTargetType.other && groupId == null) {
      return 'Gruppo obbligatorio per questa segnalazione.';
    }

    switch (targetType) {
      case ReportTargetType.user:
      case ReportTargetType.message:
      case ReportTargetType.file:
        if (targetId == null) {
          return 'Contenuto da segnalare obbligatorio.';
        }

      case ReportTargetType.group:
        if (targetId != null && targetId != groupId) {
          return 'Gruppo segnalato non valido.';
        }

      case ReportTargetType.other:
        if (targetId != null) {
          return 'La segnalazione generale non prevede un contenuto.';
        }
    }

    return null;
  }

  // Traduce gli errori HTTP in messaggi leggibili.
  String _readError(Object error) {
    if (error is FormatException) {
      return 'Risposta del server non valida.';
    }

    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 400) {
        return 'Controlla i dati della segnalazione.';
      }

      if (status == 401) {
        return 'Sessione scaduta. Accedi nuovamente.';
      }

      if (status == 403) {
        return 'Non hai i permessi necessari.';
      }

      if (status == 404) {
        return 'Il contenuto non è più disponibile.';
      }

      if (status == 409) {
        return 'Operazione in conflitto con lo stato attuale.';
      }

      if (error.response == null) {
        return 'Connessione interrotta. Verifica nelle tue '
            'segnalazioni prima di riprovare.';
      }
    }

    return 'Impossibile inviare la segnalazione.';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
