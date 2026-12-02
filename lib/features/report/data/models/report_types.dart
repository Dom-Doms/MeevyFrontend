/*
 * Enumerazioni del modulo Segnalazioni.
 *
 * I valori corrispondono agli enum Java del backend.
 * Le etichette sono utilizzate nell'interfaccia.
 */

enum ReportTargetType {
  user,
  message,
  file,
  group,
  other;

  static ReportTargetType fromJson(String value) => switch (value) {
    'USER' => user,
    'MESSAGE' => message,
    'FILE' => file,
    'GROUP' => group,
    'OTHER' => other,
    _ => throw FormatException('Tipo segnalazione non valido: $value'),
  };

  String get label => switch (this) {
    user => 'Utente',
    message => 'Messaggio',
    file => 'File',
    group => 'Gruppo',
    other => 'Altro',
  };
}

enum ReportStatus {
  open,
  inProgress,
  escalated,
  resolved,
  rejected;

  static ReportStatus fromJson(String value) => switch (value) {
    'OPEN' => open,
    'IN_PROGRESS' => inProgress,
    'ESCALATED' => escalated,
    'RESOLVED' => resolved,
    'REJECTED' => rejected,
    _ => throw FormatException('Stato segnalazione non valido: $value'),
  };

  String get label => switch (this) {
    open => 'Aperta',
    inProgress => 'In lavorazione',
    escalated => 'Inoltrata',
    resolved => 'Risolta',
    rejected => 'Rifiutata',
  };
}

enum ReportRoute {
  group,
  owner,
  admin;

  static ReportRoute fromJson(String value) => switch (value) {
    'GROUP' => group,
    'OWNER' => owner,
    'ADMIN' => admin,
    _ => throw FormatException('Destinazione non valida: $value'),
  };

  String get label => switch (this) {
    group => 'Moderazione gruppo',
    owner => 'Proprietario',
    admin => 'Amministrazione',
  };
}

enum ReportPriority {
  normal,
  high;

  static ReportPriority fromJson(String value) => switch (value) {
    'NORMAL' => normal,
    'HIGH' => high,
    _ => throw FormatException('Priorità non valida: $value'),
  };

  String get label => switch (this) {
    normal => 'Normale',
    high => 'Alta',
  };
}

// Azione scelta quando una segnalazione viene risolta.

enum ReportResolutionAction {
  none,
  removeMember,
  banUser;

  static ReportResolutionAction fromJson(String value) => switch (value) {
    'NONE' => none,
    'REMOVE_MEMBER' => removeMember,
    'BAN_USER' => banUser,
    _ => throw FormatException('Azione non valida: $value'),
  };

  String get label => switch (this) {
    none => 'Nessuna sanzione',
    removeMember => 'Espelli dal gruppo',
    banUser => 'Banna utente',
  };
}

// Operazioni registrate nello storico di moderazione.

enum ReportHistoryAction {
  created,
  takenInCharge,
  escalated,
  memberRemoved,
  userBanned,
  resolved,
  rejected;

  static ReportHistoryAction fromJson(String value) => switch (value) {
    'CREATED' => created,
    'TAKEN_IN_CHARGE' => takenInCharge,
    'ESCALATED' => escalated,
    'MEMBER_REMOVED' => memberRemoved,
    'USER_BANNED' => userBanned,
    'RESOLVED' => resolved,
    'REJECTED' => rejected,
    _ => throw FormatException('Operazione non valida: $value'),
  };

  String get label => switch (this) {
    created => 'Segnalazione creata',
    takenInCharge => 'Presa in carico',
    escalated => 'Inoltrata',
    memberRemoved => 'Membro espulso',
    userBanned => 'Utente bannato',
    resolved => 'Risolta',
    rejected => 'Rifiutata',
  };
}
