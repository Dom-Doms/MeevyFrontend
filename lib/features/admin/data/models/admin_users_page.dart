import 'admin_user.dart';

/*
 * Rappresenta una pagina di utenti restituita dal backend.
 *
 * Contiene sia gli utenti trovati sia le informazioni
 * necessarie per gestire la paginazione.
 */
class AdminUsersPage {
  final List<AdminUser> users;
  final int totalElements;
  final int totalPages;
  final int page;
  final int size;

  const AdminUsersPage({
    required this.users,
    required this.totalElements,
    required this.totalPages,
    required this.page,
    required this.size,
  });

  // Converte la risposta di GET /admin/users.
  factory AdminUsersPage.fromJson(Map<String, dynamic> json) {
    return AdminUsersPage(
      users: (json['users'] as List<dynamic>)
          .map((item) => AdminUser.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalElements: json['totalElements'] as int,
      totalPages: json['totalPages'] as int,
      page: json['page'] as int,
      size: json['size'] as int,
    );
  }

  // Indica se esiste una pagina successiva.
  bool get hasNextPage => page + 1 < totalPages;

  // Indica se è possibile tornare alla pagina precedente.
  bool get hasPreviousPage => page > 0;
}
