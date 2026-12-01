/*
 * Percorsi principali dell'applicazione.
 *
 * Centralizzare i percorsi evita di ripetere
 * stringhe nelle diverse schermate.
 */
abstract final class AppRoutes {
  static const root = '/';
  static const loading = '/loading';
  static const sessionError = '/session-error';
  static const login = '/login';
  static const guest = '/guest';
  static const subjects = '/subjects';
  static const groups = '/groups';
  static const pomodoro = '/pomodoro';
  static const profile = '/profile';
  static const admin = '$profile/admin';
  // Segnalazioni personali.
  static const myReports = '$profile/reports';
  static const newReport = '$myReports/new';
// Dettaglio di una segnalazione.
  static String myReport(int reportId) => '$myReports/$reportId';
  static const register = '/register';
  // Piano di studio condiviso del gruppo.
  static String groupPlan(int groupId) => '${groupDashboard(groupId)}/plan';

  // Calendario del gruppo.
  static String groupCalendar(int groupId) =>
      '${groupDashboard(groupId)}/calendar';

  // Flashcard condivise del gruppo.
  static String groupFlashcards(int groupId) =>
      '${groupDashboard(groupId)}/flashcards';

  // Dettaglio della flashcard condivisa.
  static String groupFlashcard(int groupId, int cardId) =>
      '${groupFlashcards(groupId)}/$cardId';

  // Pagina autonoma con le sessioni Pomodoro del gruppo.
  static String groupPomodoros(int groupId) =>
      '${groupDashboard(groupId)}/pomodoros';

  // Timer condiviso associato a un evento del Calendario.
  static String groupPomodoro(int groupId, int eventId) =>
      '${groupCalendar(groupId)}/pomodoro/$eventId';

  // Navigazione delle materie.
  static String subject(int subjectId) => '$subjects/$subjectId';

  static String flashcard(int subjectId, int flashcardId) =>
      '${subject(subjectId)}/flashcards/$flashcardId';

  static String review(int subjectId) => '${subject(subjectId)}/review';

  // Navigazione dei gruppi.
  static String group(int groupId) => '$groups/$groupId';

  static String groupDashboard(int groupId) => '${group(groupId)}/dashboard';

  static String groupMembers(int groupId) =>
      '${groupDashboard(groupId)}/members';

  static String groupSettings(int groupId) =>
      '${groupDashboard(groupId)}/settings';

  // Ripasso delle flashcard condivise.
  static String groupFlashcardsReview(int groupId) =>
      '${groupFlashcards(groupId)}/review';
}
