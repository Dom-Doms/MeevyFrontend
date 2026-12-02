import 'package:dio/dio.dart';

import '../models/report.dart';
import '../models/report_history.dart';
import '../models/report_page.dart';
import '../models/report_types.dart';

/*
 * Gestisce le API delle Segnalazioni.
 *
 * Utilizza il client Dio autenticato già configurato
 * dall'applicazione Meevy.
 *
 * Non mantiene lo stato delle schermate.
 * Le autorizzazioni e le transizioni di stato
 * vengono verificate dal backend.
 */
class ReportRepository {
  final Dio _dio;

  ReportRepository(this._dio);

  /*
   * Crea una nuova segnalazione.
   *
   * groupId e targetId sono facoltativi per
   * supportare anche le segnalazioni generali.
   */
  Future<Report> create({
    required ReportTargetType targetType,
    required String reason,
    int? groupId,
    int? targetId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports',
      data: {
        'targetType': targetType.name.toUpperCase(),
        'groupId': groupId,
        'targetId': targetId,
        'reason': reason,
      },
    );

    return _parseReport(response.data);
  }

  // Recupera le segnalazioni inviate dall'utente.
  Future<ReportPage> getMine({
    ReportStatus? status,
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/reports/mine',
      queryParameters: _pageParams(status, page, size),
    );

    return _parsePage(response.data);
  }

  /*
   * Recupera la coda di moderazione di un gruppo.
   * Il backend controlla il ruolo dell'utente.
   */
  Future<ReportPage> getGroupReports({
    required int groupId,
    ReportStatus? status,
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/groups/$groupId/reports',
      queryParameters: _pageParams(status, page, size),
    );

    return _parsePage(response.data);
  }

  // Recupera la coda delle segnalazioni amministrative.
  Future<ReportPage> getAdminReports({
    ReportStatus? status,
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/reports',
      queryParameters: _pageParams(status, page, size),
    );

    return _parsePage(response.data);
  }

  // Recupera il dettaglio di una segnalazione.
  Future<Report> getById(int reportId) async {
    final response = await _dio.get<Map<String, dynamic>>('/reports/$reportId');

    return _parseReport(response.data);
  }

  /*
   * Recupera lo storico delle operazioni.
   *
   * L'accesso è riservato ai moderatori
   * autorizzati e agli amministratori competenti.
   */
  Future<List<ReportHistory>> getHistory(int reportId) async {
    final response = await _dio.get<List<dynamic>>(
      '/reports/$reportId/history',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Risposta dello storico non valida.');
    }

    return data.map((item) {
      return ReportHistory.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  /*
   * Prende in carico una segnalazione.
   *
   * Il backend verifica che sia disponibile
   * e che l'utente possa gestirla.
   */
  Future<Report> take(int reportId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports/$reportId/take',
    );

    return _parseReport(response.data);
  }

  // Inoltra una segnalazione all'amministrazione.
  Future<Report> escalate({required int reportId, required String note}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports/$reportId/escalate',
      data: {'note': note},
    );

    return _parseReport(response.data);
  }

  /*
   * Risolve una segnalazione.
   *
   * L'azione può essere NONE oppure REMOVE_MEMBER.
   * L'espulsione è soggetta ai controlli del backend.
   */
  Future<Report> resolve({
    required int reportId,
    required ReportResolutionAction action,
    required String note,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports/$reportId/resolve',
      data: {'action': _resolutionValue(action), 'note': note},
    );

    return _parseReport(response.data);
  }

  // Rifiuta una segnalazione con motivazione.
  Future<Report> reject({required int reportId, required String note}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reports/$reportId/reject',
      data: {'note': note},
    );

    return _parseReport(response.data);
  }

  // Prepara i parametri comuni agli elenchi paginati.
  Map<String, dynamic> _pageParams(ReportStatus? status, int page, int size) {
    return {
      if (status != null) 'status': _statusValue(status),
      'page': page,
      'size': size,
    };
  }

  /*
   * Converte gli stati Dart nei valori Java.
   *
   * IN_PROGRESS contiene un underscore:
   * non basta usare name.toUpperCase().
   */
  String _statusValue(ReportStatus status) {
    return switch (status) {
      ReportStatus.open => 'OPEN',
      ReportStatus.inProgress => 'IN_PROGRESS',
      ReportStatus.escalated => 'ESCALATED',
      ReportStatus.resolved => 'RESOLVED',
      ReportStatus.rejected => 'REJECTED',
    };
  }

  // Converte l'azione nel valore previsto dal backend.
  String _resolutionValue(ReportResolutionAction action) {
    return switch (action) {
      ReportResolutionAction.none => 'NONE',
      ReportResolutionAction.removeMember => 'REMOVE_MEMBER',
      ReportResolutionAction.banUser => 'BAN_USER',
    };
  }

  Report _parseReport(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta della segnalazione non valida.');
    }

    return Report.fromJson(data);
  }

  ReportPage _parsePage(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Risposta delle segnalazioni non valida.');
    }

    return ReportPage.fromJson(data);
  }
}
