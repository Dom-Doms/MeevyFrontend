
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
}
