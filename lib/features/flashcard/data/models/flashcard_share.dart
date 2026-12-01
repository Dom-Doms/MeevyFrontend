/*
 * Rappresenta la condivisione di una flashcard
 * personale con un gruppo.
 */
class FlashcardShare {
  final int id;
  final int flashcardId;
  final int groupId;
  final String groupName;
  final int sharedByUserId;
  final DateTime sharedAt;

  const FlashcardShare({
    required this.id,
    required this.flashcardId,
    required this.groupId,
    required this.groupName,
    required this.sharedByUserId,
    required this.sharedAt,
  });

  factory FlashcardShare.fromJson(Map<String, dynamic> json) {
    return FlashcardShare(
      id: json['id'] as int,
      flashcardId: json['flashcardId'] as int,
      groupId: json['groupId'] as int,
      groupName: json['groupName'] as String,
      sharedByUserId: json['sharedByUserId'] as int,
      sharedAt: DateTime.parse(json['sharedAt'] as String),
    );
  }
}
