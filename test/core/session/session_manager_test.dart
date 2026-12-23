import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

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

  test('restores a valid session using current server state', () async {
    store.value = activeSession();
    final auth = create((_) async => profileResponse(mustChange: true));
    await auth.session.restore();
    expect(auth.session.ready, isTrue);
    expect(auth.session.user?.identity.mustChangePassword, isTrue);
  });

  test('expired saved session never requests the profile', () async {
    store.value = StoredSession(testToken, testNow);
    final auth = create((_) async => throw StateError('unexpected request'));
    await auth.session.restore();
    expect(auth.session.ready, isTrue);
    expect(auth.session.user, isNull);
    expect(auth.session.notice?.code, 'SESSION_EXPIRED');
    expect(store.value, isNull);
  });

  test('temporary restore error preserves session for retry', () async {
    store.value = activeSession();
    var available = false;
    final auth = create(
      (_) async =>
          available ? profileResponse() : throw http.ClientException('offline'),
    );
    await auth.session.restore();
    expect(auth.session.ready, isFalse);
    expect(auth.session.failure?.code, 'OFFLINE');
    expect(store.value, isNotNull);
    available = true;
    await auth.session.restore();
    expect(auth.session.user, isNotNull);
  });

  test('server can invalidate an active session via HTTP 401', () async {
    store.value = activeSession();
    var invalid = false;
    final auth = create(
      (_) async => invalid
          ? envelope(status: 401, code: 'UNAUTHORIZED')
          : profileResponse(),
    );
    await auth.session.restore();
    invalid = true;
    final profile = auth.createProfile();
    addTearDown(profile.dispose);
    await profile.refresh();
    expect(auth.session.notice?.code, 'SESSION_EXPIRED');
    expect(auth.session.user, isNull);
    expect(store.value, isNull);
  });

  test('locked and unverified accounts cannot restore a session', () async {
    var locked = true;
    final auth = create(
      (_) async => locked
          ? profileResponse(status: 'Locked')
          : profileResponse(verified: false),
    );
    store.value = activeSession();
    await auth.session.restore();
    expect(auth.session.user, isNull);
    expect(store.value, isNull);
    expect(auth.session.notice?.code, 'ACCOUNT_LOCKED');
    locked = false;
    final another = create((_) async => profileResponse(verified: false));
    store.value = activeSession();
    await another.session.restore();
    expect(another.session.user, isNull);
    expect(store.value, isNull);
    expect(another.session.notice?.code, 'EMAIL_NOT_VERIFIED');
  });

  test('change password failure preserves mandatory gate and success clears session', () async {
    store.value = activeSession();
    var correct = false;
    final auth = create(
      (request) async => request.method == 'GET'
          ? profileResponse(mustChange: true)
          : correct
          ? envelope()
          : envelope(status: 400, code: 'INVALID_CURRENT_PASSWORD'),
    );
    await auth.session.restore();
    final password = auth.createPassword();
    addTearDown(password.dispose);
    Future<void> change() => password.changePassword(
      currentPassword: 'Current1!',
      newPassword: 'Example1!',
      confirmPassword: 'Example1!',
    );
    await change();
    expect(auth.session.user?.identity.mustChangePassword, isTrue);
    expect(password.failure?.code, 'INVALID_CURRENT_PASSWORD');
    correct = true;
    await change();
    expect(auth.session.notice?.code, 'PASSWORD_CHANGED');
    expect(auth.session.user, isNull);
    expect(store.value, isNull);
  });

  test('logout immediately locks protected screens and retries failed secure deletion', () async {
    store.value = activeSession();
    final auth = create((_) async => profileResponse());
    await auth.session.restore();
    store.failClear = true;
    final logout = auth.session.logout();
    expect(auth.session.user, isNull);
    await logout;
    expect(auth.session.clearPending, isTrue);
    expect(auth.session.failure?.code, 'STORAGE');
    store.failClear = false;
    await auth.session.retryClear();
    expect(auth.session.clearPending, isFalse);
    expect(store.value, isNull);
  });

  testWidgets('live session expires and clears secure storage', (tester) async {
    var now = testNow;
    store.value = StoredSession(testToken, now.add(const Duration(seconds: 1)));
    final dependencies = testDependencies(
      testApi((_) async => profileResponse()),
      store,
      now: () => now,
    );
    await dependencies.session.restore();
    expect(dependencies.session.user, isNotNull);
    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(dependencies.session.user, isNull);
    expect(dependencies.session.notice?.code, 'SESSION_EXPIRED');
    expect(store.value, isNull);
    dependencies.dispose();
  });

  test('successful update from an earlier session cannot replace the current profile', () async {
    store.value = activeSession();
    final oldUpdate = Completer<http.Response>();
    final dependencies = create((request) async {
      if (request.method == 'PUT') return oldUpdate.future;
      if (request.method == 'POST') return loginResponse();
      return profileResponse();
    });
    await dependencies.session.restore();
    final profile = dependencies.createProfile();
    addTearDown(profile.dispose);
    final pending = profile.update(
      const ProfileInput('Old profile', '012345', null),
    );
    await dependencies.session.logout();
    await dependencies.auth.login('pet_user', 'fixture');
    final current = dependencies.session.user;
    expect(current, isNotNull);

    oldUpdate.complete(profileResponse(role: 'Staff'));
    expect(await pending, isFalse);
    expect(identical(dependencies.session.user, current), isTrue);
  });

  test('required change blocks generic authenticated callbacks', () async {
    store.value = activeSession();
    final dependencies = create((_) async => profileResponse(mustChange: true));
    await dependencies.session.restore();
    final result = await dependencies.session.runAuthenticated(
      (_) async => throw StateError('Protected callback must not run'),
    );
    expect(result.data, isNull);
    expect(dependencies.session.user?.identity.mustChangePassword, isTrue);
  });
}
