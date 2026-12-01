/*
 * Statistiche generali della piattaforma.
 *
 * Corrisponde al DTO AdminStatsResponse del backend.
 */
class AdminStats {
  final int registeredUsers;
  final int activeUsers;
  final int bannedUsers;
  final int suspendedUsers;

  const AdminStats({
    required this.registeredUsers,
    required this.activeUsers,
    required this.bannedUsers,
    required this.suspendedUsers,
  });

  // Converte la risposta di GET /admin/stats.
  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      registeredUsers: json['registeredUsers'] as int,
      activeUsers: json['activeUsers'] as int,
      bannedUsers: json['bannedUsers'] as int,
      suspendedUsers: json['suspendedUsers'] as int,
    );
  }
}
