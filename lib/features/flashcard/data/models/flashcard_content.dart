/*
 * Contratto comune delle flashcard utilizzabili
 * durante una sessione di ripasso.
 *
 * Il ripasso non deve conoscere la provenienza
 * personale o condivisa della flashcard.
 */
abstract interface class FlashcardContent {
  String get question;
  String get answer;
}
