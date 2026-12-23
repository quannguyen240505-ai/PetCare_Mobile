import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/features/home/home_screen.dart';

import 'support/auth_fixture.dart';

void main() {
  testWidgets('login validates empty input and can reveal the password', (
    tester,
  ) async {
    var requests = 0;
    final auth = testDependencies(
      testApi((_) async {
        requests++;
        return loginResponse();
      }),
      MemorySessionStore(),
    );
    await auth.session.restore();
    await tester.pumpWidget(PetCareApp(dependencies: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập email hoặc tên đăng nhập.'), findsOneWidget);
    expect(find.text('Nhập mật khẩu.'), findsOneWidget);
    expect(requests, 0);
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .last
          .obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .last
          .obscureText,
      isFalse,
    );
    auth.dispose();
  });

  for (final role in UserRole.values) {
    testWidgets(
      'routes ${role.apiValue} to the correct home and clears it on logout',
      (tester) async {
        final store = MemorySessionStore()
          ..value = StoredSession(
            testToken,
            testNow.add(const Duration(hours: 1)),
          );
        final auth = testDependencies(
          testApi((_) async => profileResponse(role: role.apiValue)),
          store,
          now: () => testNow,
        );
        await auth.session.restore();
        await tester.pumpWidget(PetCareApp(dependencies: auth));
        await tester.pumpAndSettle();
        expect(find.text(role.homeTitle), findsOneWidget);
        expect(
          ModalRoute.of(tester.element(find.byType(HomeScreen)))?.settings.name,
          '/home/${role.name}',
        );
        await tester.tap(find.text('Tài khoản'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hồ sơ'));
        await tester.pumpAndSettle();
        expect(find.text('pet@example.test'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Cài đặt tài khoản'), findsOneWidget);
        await tester.tap(find.text('Đăng xuất'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
        await tester.pumpAndSettle();
        expect(store.value, isNull);
        expect(find.widgetWithText(FilledButton, 'Đăng nhập'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsNothing);
        expect(find.text('pet@example.test'), findsNothing);
        auth.dispose();
      },
    );
  }

  testWidgets('mandatory password change blocks Home and Back', (tester) async {
    final store = MemorySessionStore()
      ..value = StoredSession(testToken, testNow.add(const Duration(hours: 1)));
    final auth = testDependencies(
      testApi((_) async => profileResponse(mustChange: true)),
      store,
      now: () => testNow,
    );
    await auth.session.restore();
    await tester.pumpWidget(PetCareApp(dependencies: auth));
    await tester.pumpAndSettle();
    expect(find.text('Bạn cần đổi mật khẩu để tiếp tục.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsNothing);
    final logout = find.text('Đăng xuất');
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Đăng nhập'), findsOneWidget);
    auth.dispose();
  });
}
