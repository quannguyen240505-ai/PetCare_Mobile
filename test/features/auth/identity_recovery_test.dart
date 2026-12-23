import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/auth/widgets/verification_code_field.dart';

import '../../support/auth_fixture.dart';

void main() {
  const email = 'pet@example.test';
  const code = '012345';

  test(
    'OTP pasted from email accepts whitespace and preserves the leading zero',
    () {
      final wrapped = '  ${code.substring(0, 2)}\n${code.substring(2)} ';
      expect(VerificationCodeField.normalize(wrapped), code);
      expect(VerificationCodeField.isValid(wrapped), isTrue);
      expect(
        VerificationCodeField.isValid(code.replaceFirst('0', '/')),
        isFalse,
      );
    },
  );

  test(
    'independent protected requests complete and keep separate errors',
    () async {
      final store = MemorySessionStore()
        ..value = StoredSession(
          testToken,
          testNow.add(const Duration(hours: 1)),
        );
      final auth = testDependencies(
        testApi((_) async => profileResponse()),
        store,
        now: () => testNow,
      );
      addTearDown(auth.dispose);
      await auth.session.restore();
      final first = Completer<String>();
      final pending = auth.session.runAuthenticated((token) {
        expect(token, testToken);
        return first.future;
      });
      final outcome = await auth.session.runAuthenticated<String>(
        (_) async => throw const AppFailure('OFFLINE'),
      );
      expect(outcome.failure?.code, 'OFFLINE');
      expect(auth.session.busy, isFalse);
      expect(auth.session.failure, isNull);
      first.complete('loaded');
      expect((await pending).data, 'loaded');
    },
  );

  test(
    'a delayed 401 from a logged-out session cannot clear a newer session',
    () async {
      final store = MemorySessionStore()
        ..value = StoredSession(
          testToken,
          testNow.add(const Duration(hours: 1)),
        );
      final auth = testDependencies(
        testApi(
          (request) async =>
              request.method == 'POST' ? loginResponse() : profileResponse(),
        ),
        store,
        now: () => testNow,
      );
      addTearDown(auth.dispose);
      await auth.session.restore();
      final delayed = Completer<String>();
      final pending = auth.session.runAuthenticated((_) => delayed.future);
      await auth.session.logout();
      await auth.auth.login('pet_user', 'fixture');
      delayed.completeError(const AppFailure('UNAUTHORIZED', status: 401));
      expect((await pending).data, isNull);
      expect(auth.session.user, isNotNull);
      expect(store.value, isNotNull);
    },
  );

  test(
    'Google posts only the ID token and uses the existing session flow',
    () async {
      final store = MemorySessionStore();
      final paths = <String>[];
      final auth = testDependencies(
        testApi((request) async {
          paths.add(request.url.path);
          if (request.method == 'GET') return profileResponse();
          expect(jsonDecode(request.body), {'idToken': 'fixture-id-token'});
          return loginResponse();
        }),
        store,
        googleIdToken: () async => 'fixture-id-token',
      );
      addTearDown(auth.dispose);
      await auth.session.restore();
      await auth.auth.loginWithGoogle();
      expect(paths, ['/api/auth/login/google', '/api/users/me']);
      expect(store.value?.accessToken, testToken);
    },
  );

  testWidgets('request reset then submit code and return to login', (
    tester,
  ) async {
    final paths = <String>[];
    final auth = testDependencies(
      testApi((request) async {
        paths.add(request.url.path);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], email);
        if (request.url.path.endsWith('/reset-password')) {
          expect(body['token'], code);
          expect(body['newPassword'], body['confirmPassword']);
        }
        return envelope(
          status: request.url.path.endsWith('/forgot-password') ? 202 : 200,
        );
      }),
      MemorySessionStore(),
    );
    await auth.session.restore();
    await tester.pumpWidget(PetCareApp(dependencies: auth));
    final forgot = find.text('Quên mật khẩu?');
    await tester.ensureVisible(forgot);
    await tester.tap(forgot);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, email);
    await tester.tap(find.text('Yêu cầu mã đặt lại'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nếu tài khoản đủ điều kiện, bạn sẽ nhận được mã qua email.'),
      findsOneWidget,
    );
    final cooldown = find.widgetWithText(TextButton, 'Gửi lại sau 60s');
    expect(tester.widget<TextButton>(cooldown).onPressed, isNull);
    await tester.pump(const Duration(seconds: 61));
    final resend = find.widgetWithText(TextButton, 'Gửi lại mã');
    await tester.ensureVisible(resend);
    await tester.pumpAndSettle();
    await tester.tap(resend);
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(cooldown).onPressed, isNull);
    final codeField = find.descendant(
      of: find.byType(VerificationCodeField),
      matching: find.byType(TextField),
    );
    final fields = find.byType(TextFormField);
    await tester.ensureVisible(codeField);
    await tester.pumpAndSettle();
    await tester.enterText(codeField, code);
    await tester.enterText(fields.at(1), 'TestReset!123');
    await tester.enterText(fields.at(2), 'TestReset!123');
    final submit = find.widgetWithText(FilledButton, 'Lưu mật khẩu mới');
    await tester.scrollUntilVisible(
      submit,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(paths, [
      '/api/auth/forgot-password',
      '/api/auth/forgot-password',
      '/api/auth/reset-password',
    ]);
    expect(
      find.text('Đã đặt lại mật khẩu. Hãy đăng nhập bằng mật khẩu mới.'),
      findsOneWidget,
    );
    auth.dispose();
  });
}
