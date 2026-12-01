
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meevy_app/features/admin/data/repositories/admin_repository.dart';
import 'package:meevy_app/features/profile/data/models/user_profile.dart';

// Risposta sintetica equivalente al DTO AdminUserResponse.
Map<String, dynamic> userJson({
  String status = 'ACTIVE',
}) {
  return {
    'id': 7,
    'email': 'test@example.com',
    'firstName': 'Mario',
    'lastName': 'Rossi',
    'accountStatus': status,
    'createdAt': '2026-11-30T12:00:00Z',
  };
}

void main() {
  late Dio dio;
  late AdminRepository repository;

  late List<RequestOptions> requests;
  Map<String, dynamic>? responseData;

  setUp(() {
    requests = [];
    responseData = null;

    dio = Dio(
      BaseOptions(baseUrl: 'https://meevy.test'),
    );

    // Intercetta le richieste e restituisce risposte finte.
    // Nessuna chiamata raggiunge il server.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);

          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: responseData,
            ),
          );
        },
      ),
    );

    repository = AdminRepository(dio);
  });

  test('stats', () async {
    responseData = {
      'registeredUsers': 10,
      'activeUsers': 7,
      'bannedUsers': 2,
      'suspendedUsers': 1,
    };

    final stats = await repository.getStats();

    expect(stats.registeredUsers, 10);
    expect(stats.activeUsers, 7);
    expect(stats.bannedUsers, 2);
    expect(stats.suspendedUsers, 1);

    expect(requests.length, 1);
    expect(requests.first.method, 'GET');
    expect(requests.first.path, '/admin/stats');
  });

  test('users', () async {
    responseData = {
      'users': [userJson()],
      'totalElements': 21,
      'totalPages': 5,
      'page': 2,
      'size': 5,
    };

    final result = await repository.getUsers(
      query: 'mario',
      page: 2,
      size: 5,
    );

    expect(requests.length, 1);
    expect(requests.first.method, 'GET');
    expect(requests.first.path, '/admin/users');

    expect(
      requests.first.queryParameters,
      {'q': 'mario', 'page': 2, 'size': 5},
    );

    expect(result.totalElements, 21);
    expect(result.totalPages, 5);
    expect(result.page, 2);
    expect(result.size, 5);
    expect(result.users.length, 1);

    final user = result.users.first;

    expect(user.id, 7);
    expect(user.email, 'test@example.com');
    expect(user.displayName, 'Mario Rossi');
    expect(user.accountStatus, AccountStatus.active);
    expect(
      user.createdAt,
      DateTime.utc(2026, 11, 30, 12),
    );
  });

  test('emptyPage', () async {
    responseData = {
      'users': <dynamic>[],
      'totalElements': 0,
      'totalPages': 0,
      'page': 0,
      'size': 10,
    };

    final result = await repository.getUsers();

    expect(result.users, isEmpty);
    expect(result.hasNextPage, isFalse);
    expect(result.hasPreviousPage, isFalse);
  });

  test('ban', () async {
    responseData = userJson(status: 'BANNED');

    final result = await repository.updateStatus(
      userId: 7,
      status: AccountStatus.banned,
    );

    expect(requests.length, 1);
    expect(requests.first.method, 'PATCH');
    expect(requests.first.path, '/admin/users/7/status');
    expect(requests.first.data, {'status': 'BANNED'});

    expect(result.id, 7);
    expect(result.accountStatus, AccountStatus.banned);
    expect(result.statusLabel, 'Bannato');
  });

  test('unban', () async {
    responseData = userJson(status: 'ACTIVE');

    final result = await repository.updateStatus(
      userId: 7,
      status: AccountStatus.active,
    );

    expect(requests.length, 1);
    expect(requests.first.method, 'PATCH');
    expect(requests.first.path, '/admin/users/7/status');
    expect(requests.first.data, {'status': 'ACTIVE'});

    expect(result.accountStatus, AccountStatus.active);
  });

  test('rejectSuspended', () async {
    await expectLater(
      repository.updateStatus(
        userId: 7,
        status: AccountStatus.suspended,
      ),
      throwsA(isA<ArgumentError>()),
    );

    // L'operazione non deve raggiungere il backend.
    expect(requests, isEmpty);
  });

  test('nullResponse', () async {
    responseData = null;

    await expectLater(
      repository.getStats(),
      throwsA(isA<FormatException>()),
    );
  });

  test('invalidStatus', () async {
    responseData = userJson(status: 'UNKNOWN');

    await expectLater(
      repository.updateStatus(
        userId: 7,
        status: AccountStatus.banned,
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
