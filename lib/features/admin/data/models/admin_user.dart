import '../../../profile/data/models/user_profile.dart';

/*
 * Rappresenta un utente gestibile dall'amministratore.
 *
 * I campi corrispondono al DTO AdminUserResponse restituito dal backend.
 */
class AdminUser {
  final int id;
  final String email;
  final String? firstName;
  final String? lastName;
  final AccountStatus accountStatus;
  final DateTime? createdAt;

  const AdminUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.accountStatus,
    required this.createdAt,
  });

  // Converte il JSON restituito dal backend.
  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] as int,
      email: json['email'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      accountStatus: switch (json['accountStatus']) {
        'ACTIVE' => AccountStatus.active,
        'SUSPENDED' => AccountStatus.suspended,
        'BANNED' => AccountStatus.banned,
        _ => throw const FormatException('Stato account non riconosciuto.'),
      },
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );
  }

  // Compone il nome e il cognome dell'utente.
  String get displayName {
    final first = firstName?.trim() ?? '';
    final last = lastName?.trim() ?? '';

    final name = [first, last].where((part) => part.isNotEmpty).join(' ');

    return name.isEmpty ? email : name;
  }

  // Restituisce una descrizione leggibile dello stato.
  String get statusLabel => switch (accountStatus) {
    AccountStatus.active => 'Attivo',
    AccountStatus.suspended => 'Sospeso',
    AccountStatus.banned => 'Bannato',
  };
}
