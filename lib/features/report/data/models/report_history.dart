import 'report_types.dart';

/*
 * Singola operazione nello storico di moderazione.
 *
 * Corrisponde al DTO ReportHistoryResponse.
 */
class ReportHistory {
  final int id;
  final int actorUserId;

  final ReportHistoryAction action;

  final ReportStatus? previousStatus;
  final ReportStatus newStatus;

  final String? note;
  final DateTime createdAt;

  const ReportHistory({
    required this.id,
    required this.actorUserId,
    required this.action,
    required this.previousStatus,
    required this.newStatus,
    required this.note,
    required this.createdAt,
  });

  factory ReportHistory.fromJson(Map<String, dynamic> json) {
    return ReportHistory(
      id: json['id'] as int,
      actorUserId: json['actorUserId'] as int,
      action: ReportHistoryAction.fromJson(json['action'] as String),
      previousStatus: json['previousStatus'] == null
          ? null
          : ReportStatus.fromJson(json['previousStatus'] as String),
      newStatus: ReportStatus.fromJson(json['newStatus'] as String),
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
