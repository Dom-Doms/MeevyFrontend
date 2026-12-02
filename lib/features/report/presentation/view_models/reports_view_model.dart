import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/report.dart';
import '../../data/models/report_page.dart';
import '../../data/models/report_types.dart';
import '../../data/repositories/report_repository.dart';

/*
 * Identifica l'elenco di segnalazioni da caricare.
 *
 * Non rappresenta il ruolo dell'utente:
 * le autorizzazioni vengono verificate dal backend.
 */
enum ReportListScope { mine, group, admin }

/*
 * Gestisce gli elenchi delle segnalazioni.
 *
 * Lo stesso ViewModel viene utilizzato per:
 * - segnalazioni personali;
 * - coda di moderazione di un gruppo;
 * - coda amministrativa.
 *
 * Il Repository gestisce le richieste HTTP.
 */
class ReportsViewModel extends ChangeNotifier {
  final ReportRepository _repository;

  final ReportListScope scope;
  final int? groupId;

  ReportsViewModel(this._repository, {required this.scope, this.groupId}) {
    if (scope == ReportListScope.group && (groupId == null || groupId! <= 0)) {
      throw ArgumentError.value(
        groupId,
        'groupId',
        'Identificativo del gruppo non valido.',
      );
    }
  }

  ReportPage? _reportsPage;
  ReportStatus? _status;

  bool _isLoading = false;
  bool _disposed = false;

  String? _errorMessage;

  // Permette di ignorare risposte HTTP obsolete.
  int _requestId = 0;

  ReportPage? get reportsPage => _reportsPage;

  List<Report> get reports =>
      List.unmodifiable(_reportsPage?.reports ?? <Report>[]);

  ReportStatus? get status => _status;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get hasNextPage => _reportsPage?.hasNextPage ?? false;

  bool get hasPreviousPage => _reportsPage?.hasPreviousPage ?? false;

  /*
   * Carica una pagina di segnalazioni.
   *
   * Se parte una nuova richiesta prima della fine
   * della precedente, utilizza solo l'ultima risposta.
   */
  Future<void> load({int page = 0}) async {
    if (_disposed || page < 0) return;

    final requestId = ++_requestId;
    final selectedStatus = _status;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _getPage(page, selectedStatus);

      if (_disposed || requestId != _requestId) {
        return;
      }

      _reportsPage = result;
    } catch (error) {
      if (_disposed || requestId != _requestId) {
        return;
      }

      _errorMessage = _readError(error);
    } finally {
      if (!_disposed && requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /*
   * Cambia il filtro per stato.
   *
   * null indica che devono essere mostrate
   * tutte le segnalazioni.
   *
   * Ogni cambio filtro riparte dalla pagina zero.
   */
  Future<void> setStatus(ReportStatus? status) async {
    if (_disposed || _status == status) return;

    _status = status;
    _reportsPage = null;

    await load();
  }

  // Passa alla pagina successiva.
  Future<void> nextPage() async {
    if (_disposed || _isLoading || !hasNextPage) {
      return;
    }

    await load(page: _reportsPage!.page + 1);
  }

  // Torna alla pagina precedente.
  Future<void> previousPage() async {
    if (_disposed || _isLoading || !hasPreviousPage) {
      return;
    }

    await load(page: _reportsPage!.page - 1);
  }

  // Aggiorna la pagina attualmente visualizzata.
  Future<void> refresh() async {
    if (_disposed) return;

    await load(page: _reportsPage?.page ?? 0);
  }

  /*
   * Seleziona l'endpoint corretto in base
   * alla schermata che utilizza il ViewModel.
   */
  Future<ReportPage> _getPage(int page, ReportStatus? status) {
    return switch (scope) {
      ReportListScope.mine => _repository.getMine(status: status, page: page),

      ReportListScope.group => _repository.getGroupReports(
        groupId: groupId!,
        status: status,
        page: page,
      ),

      ReportListScope.admin => _repository.getAdminReports(
        status: status,
        page: page,
      ),
    };
  }

  // Traduce gli errori in messaggi per la UI.
  String _readError(Object error) {
    if (error is FormatException) {
      return 'Risposta del server non valida.';
    }

    if (error is DioException) {
      final status = error.response?.statusCode;

      if (status == 401) {
        return 'Sessione scaduta. Accedi nuovamente.';
      }

      if (status == 403) {
        return 'Non hai i permessi per vedere queste segnalazioni.';
      }

      if (status == 404) {
        return 'Risorsa non disponibile.';
      }

      if (status == 400) {
        return 'Parametri di ricerca non validi.';
      }

      if (error.response == null) {
        return 'Impossibile contattare il server.';
      }
    }

    return 'Impossibile caricare le segnalazioni.';
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    super.dispose();
  }
}
