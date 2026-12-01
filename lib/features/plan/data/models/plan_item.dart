/*
 * Attività appartenente al piano di studio condiviso.
 *
 * Se dueDate è null, l'attività rimane nella checklist
 * ma non viene mostrata nel calendario del gruppo.
 *
 * Lo stato completed è condiviso fra tutti i membri.
 */
class PlanItem {
  final int id;
  final int planId;
  final int createdByUserId;
  final String text;
  final DateTime? dueDate;
  final bool completed;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PlanItem({
    required this.id,
    required this.planId,
    required this.createdByUserId,
    required this.text,
    required this.dueDate,
    required this.completed,
    required this.createdAt,
    required this.updatedAt,
  });

  /*
   * Converte ItemResponse del backend.
   *
   * dueDate è una LocalDate Java serializzata
   * come YYYY-MM-DD, senza orario.
   */
  factory PlanItem.fromJson(Map<String, dynamic> json) {
    final date = json['dueDate'] as String?;

    return PlanItem(
      id: json['id'] as int,
      planId: json['planId'] as int,
      createdByUserId: json['createdByUserId'] as int,
      text: json['text'] as String,
      dueDate: date == null ? null : DateTime.parse(date),
      completed: json['completed'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
