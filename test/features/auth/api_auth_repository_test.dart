import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:eventpass/features/auth/data/api_auth_repository.dart';
import 'package:eventpass/features/auth/domain/auth_exception.dart';
import 'package:eventpass/features/auth/domain/auth_tokens.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

class _InMemoryVault extends SecureVault {
  AuthTokens? _tokens;

  @override
  Future<String?> readAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> readRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> clearTokens() async {
    _tokens = null;
  }

  @override
  Future<bool> hasSession() async => _tokens != null;
}

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late _InMemoryVault vault;
  late ApiAuthRepository repository;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    vault = _InMemoryVault();
    repository = ApiAuthRepository(dio: dio, vault: vault);
  });

  test('login stores tokens securely and returns parsed User', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(200, {
        'access_token': 'acc-1',
        'refresh_token': 'ref-1',
        'user': {
          'id': 'u-42',
          'name': 'Zara Ahmed',
          'email': 'zara@campus.edu',
          'role': 'organizer',
          'department': 'Computer Science',
          'created_at': '2026-10-01T08:00:00Z',
        },
      }),
      data: {'email': 'zara@campus.edu', 'password': 'secret'},
    );

    final user = await repository.login(
      email: 'zara@campus.edu',
      password: 'secret',
    );

    expect(user.id, 'u-42');
    expect(user.role, Role.organizer);
    expect(user.department, 'Computer Science');
    expect(
      await vault.readTokens(),
      const AuthTokens(accessToken: 'acc-1', refreshToken: 'ref-1'),
    );
  });

  test('login maps server error payload into AuthException', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(401, {'message': 'Wrong credentials'}),
      data: {'email': 'bad@campus.edu', 'password': 'wrong'},
    );

    await expectLater(
      repository.login(email: 'bad@campus.edu', password: 'wrong'),
      throwsA(
        isA<AuthException>()
            .having((e) => e.message, 'message', 'Wrong credentials')
            .having((e) => e.statusCode, 'statusCode', 401),
      ),
    );
  });

  test('register persists tokens and supports attendee/organizer roles', () async {
    adapter.onPost(
      '/auth/register',
      (server) => server.reply(201, {
        'access_token': 'acc-2',
        'refresh_token': 'ref-2',
        'user': {
          'id': 'u-99',
          'name': 'Karim Ali',
          'email': 'karim@campus.edu',
          'role': 'attendee',
          'department': 'Engineering',
        },
      }),
      data: {
        'name': 'Karim Ali',
        'email': 'karim@campus.edu',
        'password': 'password123',
        'role': 'attendee',
        'department': 'Engineering',
      },
    );

    final user = await repository.register(
      name: 'Karim Ali',
      email: 'karim@campus.edu',
      password: 'password123',
      role: Role.attendee,
      department: 'Engineering',
    );

    expect(user.id, 'u-99');
    expect(user.role, Role.attendee);
    expect(await vault.hasSession(), isTrue);
  });

  test('restoreSession returns null when vault has no tokens', () async {
    final user = await repository.restoreSession();
    expect(user, isNull);
  });

  test('updateProfile patches /auth/me and returns updated User', () async {
    adapter.onPatch(
      '/auth/me',
      (server) => server.reply(200, {
        'id': 'u-99',
        'name': 'Karim A.',
        'email': 'karim@campus.edu',
        'role': 'attendee',
        'department': 'Software Eng',
      }),
      data: {'name': 'Karim A.', 'department': 'Software Eng'},
    );

    final updated = await repository.updateProfile(
      name: 'Karim A.',
      department: 'Software Eng',
    );

    expect(updated.name, 'Karim A.');
    expect(updated.department, 'Software Eng');
  });

  test('logout clears local tokens even if server call fails', () async {
    await vault.saveTokens(
      const AuthTokens(accessToken: 'acc-x', refreshToken: 'ref-x'),
    );
    adapter.onPost(
      '/auth/logout',
      (server) => server.reply(503, {'message': 'Down'}),
      data: {'refresh_token': 'ref-x'},
    );

    await repository.logout();

    expect(await vault.readTokens(), isNull);
  });
}
