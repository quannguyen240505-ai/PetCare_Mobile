import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:petcare_mobile/features/profile/repositories/profile_repository.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/network/api_response.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

import 'support/auth_fixture.dart';

void main() {
  test('parses success data and optional envelope members', () {
    final result = ApiResponse<int>.fromJson({
      'success': true,
      'message': 'Success',
      'data': 42,
      'errorCode': null,
      'errors': null,
      'traceId': null,
    }, (data) => data as int);
    expect(
      (result.success, result.message, result.data),
      (true, 'Success', 42),
    );
    expect(
      (result.errorCode, result.errors, result.traceId),
      (null, null, null),
    );
  });

  test('parses validation details and maps them to Vietnamese', () async {
    final repo = repository(
      (_) async => envelope(
        status: 400,
        code: 'VALIDATION_ERROR',
        errors: {
          'Username': ['Required'],
        },
      ),
    );
    await expectLater(
      repo.login('', ''),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.code, 'code', 'VALIDATION_ERROR')
            .having((e) => e.traceId, 'trace', 'trace-fixture')
            .having((e) => e.fieldErrors, 'errors', {
              'Username': ['Required'],
            })
            .having(
              (e) => e.fieldMessage('username'),
              'message',
              contains('kiểm tra'),
            ),
      ),
    );
  });

  test(
    'handles wrong credentials and business failures even with HTTP 200',
    () async {
      var status = 401;
      final repo = repository(
        (_) async => envelope(status: status, code: 'INVALID_CREDENTIALS'),
      );
      for (final value in [401, 200]) {
        status = value;
        await expectLater(
          repo.login('pet_user', 'wrong'),
          throwsA(
            isA<AppFailure>()
                .having((e) => e.status, 'status', value)
                .having(
                  (e) => e.message,
                  'message',
                  'Tên đăng nhập hoặc mật khẩu không đúng.',
                ),
          ),
        );
      }
    },
  );

  test('preserves HTTP 401 when a proxy returns a non-JSON body', () async {
    final repo = ApiProfileRepository(
      testApi((_) async => http.Response('Unauthorized', 401)),
    );
    await expectLater(
      repo.getCurrentUser(testToken),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.invalidSession,
          'invalid session',
          true,
        ),
      ),
    );
  });

  test(
    'maps malformed successful response, timeouts and network errors',
    () async {
      final base = Uri.parse('https://petcare.example.test');
      final cases = <(MockClientHandler, String)>[
        ((_) async => http.Response('not JSON', 200), 'INVALID_RESPONSE'),
        ((_) async => throw http.ClientException('offline'), 'OFFLINE'),
        (
          (_) => Future<http.Response>.delayed(
            const Duration(milliseconds: 30),
            () => envelope(),
          ),
          'TIMEOUT',
        ),
      ];
      for (final (handler, code) in cases) {
        final api = ApiClient(
          base,
          MockClient(handler),
          timeout: const Duration(milliseconds: 5),
        );
        await expectLater(
          api.request('GET', '/api/users/me', decodeData: (data) => data),
          throwsA(isA<AppFailure>().having((e) => e.code, 'code', code)),
        );
      }
    },
  );

  test('auth repository sends the exact request methods, payloads and Bearer header', () async {
    final calls = <String>[];
    final api = testApi((request) async {
      final path = request.url.path;
      calls.add('${request.method} $path');
      final token = request.headers['Authorization'];
      if (path == '/api/auth/login') {
        expect(token, isNull);
        expect(jsonDecode(request.body), {
          'username': 'pet_user',
          'password': ' sample ',
        });
        return loginResponse(role: 'Staff');
      }
      expect(token, 'Bearer $testToken');
      if (path == '/api/users/me') return profileResponse(role: 'Staff');
      expect(jsonDecode(request.body), {
        'currentPassword': ' sample ',
        'newPassword': 'Example1!',
        'confirmPassword': 'Example1!',
      });
      return envelope();
    });
    final repo = ApiAuthRepository(api);
    final login = await repo.login(' pet_user ', ' sample ');
    expect(login.user.role, UserRole.staff);
    expect(login.expiresIn, const Duration(hours: 1));
    final profile = await ApiProfileRepository(api)
        .getCurrentUser(login.accessToken);
    expect(profile.identity.fullName, 'An Nguyễn');
    expect(profile.status, AccountStatus.active);
    await repo.changePassword(
      login.accessToken,
      currentPassword: ' sample ',
      newPassword: 'Example1!',
      confirmPassword: 'Example1!',
    );
    expect(calls, [
      'POST /api/auth/login',
      'GET /api/users/me',
      'POST /api/auth/change-password',
    ]);
  });

  test('unknown role fails closed', () async {
    final repo = ApiProfileRepository(
      testApi((_) async => profileResponse(role: 'ADMIN')),
    );
    await expectLater(
      repo.getCurrentUser(testToken),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
      ),
    );
  });
}
