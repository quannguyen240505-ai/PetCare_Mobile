import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:petcare_mobile/app/app.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/accounts/repositories/account_repository.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

import '../../support/auth_fixture.dart';

const _accountId = '00000000-0000-0000-0000-000000000001';

void main() {
  test(
    'email login, registration and verification use the new contracts',
    () async {
      final calls = <String>[];
      final repo = repository((request) async {
        final path = request.url.path;
        calls.add(path);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'pet@example.test');
        expect(body['password'], 'Password1!');
        expect(body.containsKey('role'), isFalse);
        if (path.endsWith('/email')) return loginResponse();
        if (path.endsWith('/verify-email')) {
          expect(body['token'], 'sample-code');
        }
        if (path.endsWith('/register')) expect(body['fullName'], 'An Nguyễn');
        return envelope();
      });
      const input = NewAccountInput(
        ProfileInput('An Nguyễn', '0900000000', null),
        'pet_user',
        'pet@example.test',
        'Password1!',
      );
      await repo.login(' pet@example.test ', 'Password1!', email: true);
      await repo.register(input);
      await repo.resendVerification(input.email, input.password);
      await repo.verifyEmail(input.email, input.password, 'sample-code');
      expect(calls, [
        '/api/auth/login/email',
        '/api/auth/register',
        '/api/auth/resend-verification',
        '/api/auth/verify-email',
      ]);
    },
  );

  test('account list encodes search, role, status and pagination', () async {
    final repo = ApiAccountRepository(
      ApiClient(
        Uri.parse('https://test.example'),
        MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/accounts');
          expect(request.url.queryParameters, {
            'page': '2',
            'search': 'An & B',
            'role': 'Staff',
            'status': 'Locked',
          });
          expect(request.headers['Authorization'], 'Bearer $testToken');
          return envelope(
            data: {
              'items': [_accountJson(status: 'Locked')],
              'page': 2,
              'pageSize': 20,
              'total': 24,
            },
          );
        }),
      ),
    );
    final page = await repo.list(
      testToken,
      page: 2,
      search: 'An & B',
      role: UserRole.staff,
      status: AccountStatus.locked,
    );
    expect(page.items.single.status, AccountStatus.locked);
    expect(page.hasNext, isFalse);
  });

  test('profile update refreshes the session user and a management 401 ends the session', () async {
    final store = _activeStore();
    final auth = testDependencies(
      testApi((request) async {
        if (request.method == 'PUT') {
          expect(request.url.path, '/api/users/me');
          expect(jsonDecode(request.body), {
            'fullName': 'Nguyễn An',
            'phoneNumber': '0900000000',
            'address': null,
          });
          final original = jsonDecode(
            profileResponse(role: 'Admin').body,
          ) as Map<String, dynamic>;
          final originalData = original['data'] as Map<String, dynamic>;
          return envelope(data: {...originalData, 'fullName': 'Nguyễn An'});
        }
        return profileResponse(role: 'Admin');
      }),
      store,
      now: () => testNow,
    );
    addTearDown(auth.dispose);
    await auth.session.restore();
    final profile = auth.createProfile();
    addTearDown(profile.dispose);
    expect(
      await profile.update(const ProfileInput('Nguyễn An', '0900000000', null)),
      isTrue,
    );
    expect(auth.session.user?.identity.fullName, 'Nguyễn An');
    final accounts = AccountActions(
      ApiAccountRepository(
        ApiClient(
          Uri.parse('https://test.example'),
          MockClient((_) async => envelope(status: 401, code: 'UNAUTHORIZED')),
        ),
      ),
      auth.session,
    );
    expect((await accounts.get(_accountId)).data, isNull);
    expect(auth.session.user, isNull);
    expect(store.value, isNull);
  });

  for (final role in UserRole.values) {
    testWidgets('${role.apiValue} sees only its account actions', (
      tester,
    ) async {
      final auth = testDependencies(
        testApi(
          (request) async => request.url.path == '/api/accounts'
              ? envelope(
                  data: {'items': [], 'page': 1, 'pageSize': 20, 'total': 0},
                )
              : profileResponse(role: role.apiValue),
        ),
        _activeStore(),
        now: () => testNow,
      );
      await auth.session.restore();
      await tester.pumpWidget(PetCareApp(dependencies: auth));
      await tester.pumpAndSettle();
      expect(
        find.text('Quản lý tài khoản'),
        role == UserRole.admin ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Tạo tài khoản nhân viên'),
        role == UserRole.manager ? findsOneWidget : findsNothing,
      );
      if (role == UserRole.admin) {
        await tester.tap(find.text('Quản lý tài khoản'));
        await tester.pumpAndSettle();
        expect(find.text('Không tìm thấy tài khoản'), findsOneWidget);
      }
      if (role == UserRole.manager) {
        await tester.tap(find.text('Tạo tài khoản nhân viên'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(FilledButton, 'Tạo tài khoản'),
          findsOneWidget,
        );
      }
      auth.dispose();
    });
  }

  testWidgets(
    'small landscape login with enlarged text scrolls to the primary action',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(650, 375));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.75;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final auth = testDependencies(
        testApi((_) async => loginResponse()),
        MemorySessionStore(),
      );
      await auth.session.restore();
      await tester.pumpWidget(PetCareApp(dependencies: auth));
      final button = find.widgetWithText(FilledButton, 'Đăng nhập');
      await tester.scrollUntilVisible(
        button,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(Theme.of(tester.element(button)).brightness, Brightness.dark);
      expect(tester.takeException(), isNull);
      auth.dispose();
    },
  );
}

Map<String, Object?> _accountJson({String status = 'Active'}) => {
  ...userJson(role: 'Staff'),
  'status': status,
  'emailVerified': true,
};

MemorySessionStore _activeStore() =>
    MemorySessionStore()
      ..value = StoredSession(testToken, testNow.add(const Duration(hours: 1)));
