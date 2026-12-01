import 'report_types.dart';

/*
 * Rappresenta una segnalazione della piattaforma.
 *
 * I campi corrispondono al DTO ReportResponse
 * restituito dal backend.
 */
class Report {
  final int id;
  final int reporterUserId;

  final int? groupId;
  final String? groupName;

  final ReportTargetType targetType;
  final int? targetId;
  final int? targetUserId;
  final String targetSummary;

  final String reason;

  final ReportStatus status;
  final ReportRoute route;
  final ReportPriority priority;

  final int? assignedToUserId;

  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? closedAt;

  const Report({
    required this.id,
    required this.reporterUserId,
    required this.groupId,
    required this.groupName,
    required this.targetType,
    required this.targetId,
    required this.targetUserId,
    required this.targetSummary,
    required this.reason,
    required this.status,
    required this.route,
    required this.priority,
    required this.assignedToUserId,
    required this.createdAt,
    required this.updatedAt,
    required this.closedAt,
  });

  // Converte il JSON restituito dal backend.
  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'] as int,
      reporterUserId: json['reporterUserId'] as int,
      groupId: json['groupId'] as int?,
      groupName: json['groupName'] as String?,
      targetType: ReportTargetType.fromJson(json['targetType'] as String),
      targetId: json['targetId'] as int?,
      targetUserId: json['targetUserId'] as int?,
      targetSummary: json['targetSummary'] as String,
      reason: json['reason'] as String,
      status: ReportStatus.fromJson(json['status'] as String),
      route: ReportRoute.fromJson(json['route'] as String),
      priority: ReportPriority.fromJson(json['priority'] as String),
      assignedToUserId: json['assignedToUserId'] as int?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      closedAt: json['closedAt'] == null
          ? null
          : DateTime.parse(json['closedAt'] as String),
    );
  }

  // Indica se la segnalazione è definitivamente chiusa.
  bool get isClosed =>
      status == ReportStatus.resolved || status == ReportStatus.rejected;
}
