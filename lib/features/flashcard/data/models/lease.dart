/*
 * Token rilasciato dal backend quando un utente
 * acquisisce una sessione di modifica.
 *
 * Il token deve restare in memoria e non deve
 * essere mostrato nell'interfaccia.
 */
class LeaseToken {
  final String token;
  final DateTime expiresAt;

  const LeaseToken({required this.token, required this.expiresAt});

  factory LeaseToken.fromJson(Map<String, dynamic> json) {
    return LeaseToken(
      token: json['token'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }
}

/*
 * Stato della sessione di modifica.
 *
 * editorUserId può essere null quando il lease
 * non è attivo oppure quando il backend
 * nasconde l'identità dell'Editor.
 */
class LeaseStatus {
  final int flashcardId;
  final int? editorUserId;
  final bool active;
  final DateTime? acquiredAt;
  final DateTime? expiresAt;

  const LeaseStatus({
    required this.flashcardId,
    required this.editorUserId,
    required this.active,
    required this.acquiredAt,
    required this.expiresAt,
  });

  factory LeaseStatus.fromJson(Map<String, dynamic> json) {
    final acquired = json['acquiredAt'] as String?;
    final expires = json['expiresAt'] as String?;

    return LeaseStatus(
      flashcardId: json['flashcardId'] as int,
      editorUserId: json['editorUserId'] as int?,
      active: json['active'] as bool,
      acquiredAt: acquired == null ? null : DateTime.parse(acquired),
      expiresAt: expires == null ? null : DateTime.parse(expires),
    );
  }
}
