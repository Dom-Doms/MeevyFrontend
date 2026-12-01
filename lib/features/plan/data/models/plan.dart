/*
 * Piano di studio condiviso di un gruppo.
 *
 * Ogni gruppo può possedere un solo piano.
 * Le scadenze appartengono alle attività,
 * non al piano stesso.
 */
class StudyPlan {
  final int id;
  final int groupId;
  final int createdByUserId;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StudyPlan({
    required this.id,
    required this.groupId,
    required this.createdByUserId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  // Converte il DTO PlanResponse del backend.
  factory StudyPlan.fromJson(Map<String, dynamic> json) {
    return StudyPlan(
      id: json['id'] as int,
      groupId: json['groupId'] as int,
      createdByUserId: json['createdByUserId'] as int,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
