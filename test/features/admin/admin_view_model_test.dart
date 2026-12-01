
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meevy_app/features/admin/data/models/admin_stats.dart';
import 'package:meevy_app/features/admin/data/models/admin_user.dart';
import 'package:meevy_app/features/admin/data/models/admin_users_page.dart';
import 'package:meevy_app/features/admin/data/repositories/admin_repository.dart';
import 'package:meevy_app/features/admin/presentation/view_models/admin_view_model.dart';
import 'package:meevy_app/features/profile/data/models/user_profile.dart';

// Crea un utente sintetico per i test.
AdminUser user({
  int id = 1,
  AccountStatus status = AccountStatus.active,
}) {
  return AdminUser(
    id: id,
    email: 'test$id@example.com',
    firstName: 'Test',
    lastName: '$id',
    accountStatus: status,
    createdAt: null,
  );
}

// Crea una pagina di utenti senza contattare il backend.
AdminUsersPage usersPage({
  int page = 0,
  int totalPages = 1,
  List<AdminUser>? users,
}) {
  return AdminUsersPage(
    users: users ?? [user()],
    totalElements: users?.length ?? 1,
    totalPages: totalPages,
    page: page,
    size: 10,
  );
}

// Repository finto, come negli altri test del progetto.
class FakeAdminRepository extends AdminRepository {
  FakeAdminRepository() : super(Dio());

  Future<AdminStats> Function()? onStats;
  Future<AdminUsersPage> Function(
      String query,
      int page,
      int size,
      )? onUsers;
  Future<AdminUser> Function(
      int userId,
      AccountStatus status,
      )? onUpdate;

  int statsCalls = 0;
  int updateCalls = 0;

  final List<String> queries = [];
  final List<int> pages = [];

  @override
  Future<AdminStats> getStats() {
    statsCalls++;

    return onStats?.call() ??
        Future.value(
          const AdminStats(
            registeredUsers: 5,
            activeUsers: 4,
            bannedUsers: 1,
            suspendedUsers: 0,
          ),
        );
  }

  @override
  Future<AdminUsersPage> getUsers({
    String query = '',
    int page = 0,
    int size = 10,
  }) {
    queries.add(query);
    pages.add(page);

    return onUsers?.call(query, page, size) ??
        Future.value(
          usersPage(page: page, totalPages: 3),
        );
  }

  @override
  Future<AdminUser> updateStatus({
    required int userId,
    required AccountStatus status,
  }) {
    updateCalls++;

    return onUpdate?.call(userId, status) ??
        Future.value(
          user(id: userId, status: status),
        );
  }
}

// Simula un errore HTTP restituito dal backend.
DioException httpError(int status) {
  final request = RequestOptions(path: '/admin/users/1/status');

  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: request,
      statusCode: status,
    ),
  );
}

void main() {
  late FakeAdminRepository repository;
  late AdminViewModel viewModel;

  setUp(() {
    repository = FakeAdminRepository();
    viewModel = AdminViewModel(repository);
  });

  tearDown(() {
    viewModel.dispose();
  });

  test('load', () async {
    await viewModel.load();

    expect(viewModel.stats?.registeredUsers, 5);
    expect(viewModel.usersPage?.users.length, 1);

    expect(repository.statsCalls, 1);
    expect(repository.pages, [0]);

    expect(viewModel.isLoadingStats, isFalse);
    expect(viewModel.isLoadingUsers, isFalse);
  });

  test('search', () async {
    await viewModel.search('  mario  ');

    expect(viewModel.query, 'mario');
    expect(repository.queries, ['mario']);
    expect(repository.pages, [0]);
  });

  test('pagination', () async {
    await viewModel.loadUsers();

    await viewModel.nextPage();

    expect(viewModel.usersPage?.page, 1);

    await viewModel.previousPage();

    expect(viewModel.usersPage?.page, 0);
    expect(repository.pages, [0, 1, 0]);
  });

  test('staleSearch', () async {
    final oldRequest = Completer<AdminUsersPage>();

    repository.onUsers = (query, page, size) {
      if (query == 'vecchia') {
        return oldRequest.future;
      }

      return Future.value(
        usersPage(users: [user(id: 2)]),
      );
    };

    // La prima ricerca resta in attesa.
    final first = viewModel.search('vecchia');

    // La seconda termina prima della prima.
    await viewModel.search('nuova');

    expect(viewModel.usersPage?.users.first.id, 2);

    // La risposta vecchia non deve sovrascrivere quella nuova.
    oldRequest.complete(
      usersPage(users: [user(id: 1)]),
    );

    await first;

    expect(viewModel.usersPage?.users.first.id, 2);
    expect(viewModel.query, 'nuova');
    expect(viewModel.isLoadingUsers, isFalse);
  });

  test('ban', () async {
    await viewModel.loadUsers();

    final success = await viewModel.updateStatus(
      userId: 1,
      status: AccountStatus.banned,
    );

    expect(success, isTrue);
    expect(repository.updateCalls, 1);
    expect(repository.statsCalls, 1);

    expect(
      viewModel.usersPage?.users.first.accountStatus,
      AccountStatus.banned,
    );

    expect(viewModel.isUpdating, isFalse);
    expect(viewModel.actionError, isNull);
  });

  test('banConflict', () async {
    await viewModel.loadUsers();

    repository.onUpdate = (id, status) async {
      throw httpError(409);
    };

    final success = await viewModel.updateStatus(
      userId: 1,
      status: AccountStatus.banned,
    );

    expect(success, isFalse);

    expect(
      viewModel.usersPage?.users.first.accountStatus,
      AccountStatus.active,
    );

    expect(
      viewModel.actionError,
      'Operazione non consentita nello stato attuale.',
    );

    expect(viewModel.isUpdating, isFalse);
  });

  test('duplicateUpdate', () async {
    await viewModel.loadUsers();

    final pending = Completer<AdminUser>();

    repository.onUpdate = (id, status) {
      return pending.future;
    };

    // La prima modifica resta in attesa della risposta.
    final first = viewModel.updateStatus(
      userId: 1,
      status: AccountStatus.banned,
    );

    expect(viewModel.isUpdating, isTrue);

    // Non deve partire una seconda modifica concorrente.
    final second = await viewModel.updateStatus(
      userId: 1,
      status: AccountStatus.banned,
    );

    expect(second, isFalse);
    expect(repository.updateCalls, 1);

    pending.complete(
      user(status: AccountStatus.banned),
    );

    expect(await first, isTrue);
    expect(viewModel.isUpdating, isFalse);
  });

  test('statsError', () async {
    repository.onStats = () async {
      throw httpError(403);
    };

    await viewModel.loadStats();

    expect(viewModel.stats, isNull);
    expect(
      viewModel.statsError,
      'Non hai i permessi di amministratore.',
    );
    expect(viewModel.isLoadingStats, isFalse);
  });
}
