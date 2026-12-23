import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile/core/storage/session_store.dart';

import '../../support/auth_fixture.dart';

void main() {
  late MemorySessionStore store;
  setUp(() => store = MemorySessionStore());

  AppDependencies create(Future<http.Response> Function(http.Request) handler) {
    final auth = testDependencies(testApi(handler), store, now: () => testNow);
    addTearDown(auth.dispose);
    return auth;
  }

  StoredSession activeSession() =>
      StoredSession(testToken, testNow.add(const Duration(hours: 1)));

  test('login checks current user, prevents duplicate requests and persists session', () async {
    final reply = Completer<http.Response>();
    var loginCalls = 0;
    final auth = create((request) async {
      if (request.url.path.endsWith('/login')) {
        loginCalls++;
        return reply.future;
      }
      return profileResponse(mustChange: true);
    });
    await auth.session.restore();
    final login = auth.auth.login('pet_user', 'password');
    expect(auth.auth.busy, isTrue);
    await auth.auth.login('pet_user', 'password');
    reply.complete(loginResponse());
    await login;
    expect(loginCalls, 1);
    expect(auth.session.user!.identity.mustChangePassword, isTrue);
    expect(store.value!.accessToken, testToken);
    expect(store.value!.expiresAt, activeSession().expiresAt);
  });

  test('invalid credentials stay on login without clearing storage', () async {
    final auth = create(
      (_) async => envelope(status: 401, code: 'INVALID_CREDENTIALS'),
    );
    await auth.session.restore();
    await auth.auth.login('pet_user', 'wrong');
    expect(auth.session.user, isNull);
    expect(auth.auth.failure?.code, 'INVALID_CREDENTIALS');
    expect(store.clears, 0);
  });
}
