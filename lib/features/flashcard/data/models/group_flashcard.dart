import 'flashcard_content.dart';

/*
 * Rappresenta una flashcard condivisa con un gruppo.
 *
 * I campi corrispondono al GroupFlashcardResponse
 * restituito dal backend.
 */
class GroupFlashcard implements FlashcardContent {
  final int id;
  final int ownerId;

  @override
  final String question;

  @override
  final String answer;

  final int version;
  final bool isOwner;
  final bool canEdit;
  final DateTime updatedAt;

  const GroupFlashcard({
    required this.id,
    required this.ownerId,
    required this.question,
    required this.answer,
    required this.version,
    required this.isOwner,
    required this.canEdit,
    required this.updatedAt,
  });

  factory GroupFlashcard.fromJson(Map<String, dynamic> json) {
    return GroupFlashcard(
      id: json['flashcardId'] as int,
      ownerId: json['ownerId'] as int,
      question: json['question'] as String,
      answer: json['answer'] as String,
      version: json['version'] as int,
      isOwner: json['owner'] as bool,
      canEdit: json['canEdit'] as bool,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
