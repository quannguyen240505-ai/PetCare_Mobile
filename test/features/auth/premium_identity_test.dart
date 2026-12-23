import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app.dart';
import 'package:petcare_mobile/app/theme/app_theme.dart';
import 'package:petcare_mobile/features/auth/models/login_identifier.dart';
import 'package:petcare_mobile/features/auth/views/verify_email_screen.dart';
import 'package:petcare_mobile/features/auth/widgets/verification_code_field.dart';
import 'package:petcare_mobile/shared/widgets/password_requirements.dart';

import '../../support/auth_fixture.dart';

void main() {
  test('login preserves the backend username and email length limits', () {
    expect(
      LoginIdentifier(' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa ')
          .validationError,
      isNull,
    );
    expect(LoginIdentifier('a'.padRight(51, 'a')).validationError, isNotNull);
    expect(
      LoginIdentifier('${'a'.padRight(250, 'a')}@a.test').validationError,
      isNotNull,
    );
    expect(LoginIdentifier('hello@').usesEmail, isFalse);
  });

  for (final (identifier, useUsername, expectedPath, key) in [
    ('pet_user', false, '/api/auth/login', 'username'),
    ('pet@example.test', false, '/api/auth/login/email', 'email'),
    ('pet@example.test', true, '/api/auth/login', 'username'),
  ]) {
    testWidgets(
      'one login field sends $key for $identifier, override=$useUsername',
      (tester) async {
        final requests = <String>[];
        final dependencies = testDependencies(
          testApi((request) async {
            requests.add(request.url.path);
            if (request.method == 'POST') {
              expect(jsonDecode(request.body), {
                key: identifier,
                'password': 'fixture-password',
              });
              return loginResponse();
            }
            return profileResponse();
          }),
          MemorySessionStore(),
        );
        await dependencies.session.restore();
        await tester.pumpWidget(PetCareApp(dependencies: dependencies));
        expect(find.text('Đăng nhập bằng Google'), findsNothing);
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.first, ' $identifier ');
        await tester.pumpAndSettle();
        if (useUsername) {
          await tester.ensureVisible(find.text('Dùng tên đăng nhập'));
          await tester.tap(find.text('Dùng tên đăng nhập'));
          await tester.pumpAndSettle();
        }
        await tester.enterText(fields.last, 'fixture-password');
        final login = find.widgetWithText(FilledButton, 'Đăng nhập');
        await tester.scrollUntilVisible(
          login,
          140,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(login);
        await tester.pumpAndSettle();
        expect(requests, [expectedPath, '/api/users/me']);
        expect(find.text('Xin chào, An Nguyễn'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        dependencies.dispose();
      },
    );
  }

  testWidgets(
    'verify enforces resend cooldown and submits a code with a leading zero',
    (tester) async {
      const code = '012345';
      final calls = <String>[];
      final dependencies = testDependencies(
        testApi((request) async {
          calls.add(request.url.path);
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data['email'], 'pet@example.test');
          if (request.url.path.endsWith('/verify-email')) {
            expect(data['token'], code);
          }
          return envelope();
        }),
        MemorySessionStore(),
      );
      addTearDown(dependencies.dispose);
      await dependencies.session.restore();
      await tester.pumpWidget(
        MaterialApp(
          theme: petCareTheme(),
          home: VerifyEmailScreen(
            auth: dependencies.auth,
            initialEmail: 'pet@example.test',
            initialCooldown: true,
            mailSent: true,
            takeInitialPassword: () => 'fixture-password',
          ),
        ),
      );
      expect(find.text('Mã xác minh đã được gửi đến'), findsOneWidget);
      final cooldown = find.widgetWithText(TextButton, 'Gửi lại sau 60s');
      expect(tester.widget<TextButton>(cooldown).onPressed, isNull);
      await tester.pump(const Duration(seconds: 60));
      final resend = find.widgetWithText(TextButton, 'Gửi lại mã');
      expect(tester.widget<TextButton>(resend).onPressed, isNotNull);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).at(1))
            .controller
            ?.text,
        'fixture-password',
      );
      final codeField = find.descendant(
        of: find.byType(VerificationCodeField),
        matching: find.byType(TextField),
      );
      await tester.enterText(codeField, code);
      final verify = find.widgetWithText(FilledButton, 'Xác minh');
      await tester.scrollUntilVisible(
        verify,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(calls, ['/api/auth/verify-email']);
      expect(find.text('Xác minh thành công!'), findsOneWidget);
      expect(find.text('Về đăng nhập'), findsOneWidget);
    },
  );

  testWidgets(
    'OTP has a single editor with paste, backspace and six-digit validation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final form = GlobalKey<FormState>();
      final platform = tester.binding.defaultBinaryMessenger;
      platform.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': ' 01 2345\n'} : null,
      );
      addTearDown(
        () => platform.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: petCareTheme(),
          home: Scaffold(
            body: Form(
              key: form,
              child: VerificationCodeField(
                controller: controller,
                enabled: true,
                label: 'Mã xác minh',
              ),
            ),
          ),
        ),
      );
      final input = find.byType(TextField);
      expect(input, findsOneWidget);
      expect(
        tester.widget<TextField>(input).keyboardType,
        TextInputType.number,
      );
      expect(tester.widget<TextField>(input).autofillHints, [
        AutofillHints.oneTimeCode,
      ]);
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Nhập đủ 6 chữ số.'), findsOneWidget);

      await tester.tap(find.byTooltip('Dán mã'));
      await tester.pumpAndSettle();
      expect(controller.text, '012345');
      expect(form.currentState!.validate(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, '01234');
      await tester.enterText(input, 'abcd123456');
      expect(controller.text, '01234');
      await tester.enterText(input, '0123456');
      expect(controller.text, '01234');
      await tester.enterText(input, '012345');
      expect(controller.text, '012345');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('password checklist updates Unicode categories while typing', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final handles = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: petCareTheme(),
        home: Scaffold(body: PasswordRequirements(controller: controller)),
      ),
    );
    expect(find.bySemanticsLabel('Chữ hoa, chưa đạt'), findsOneWidget);
    controller.text = 'ĐáAa123!';
    await tester.pump();
    for (final criterion in [
      'Ít nhất 8 ký tự',
      'Chữ hoa',
      'Chữ thường',
      'Chữ số',
      'Dấu câu hoặc ký hiệu',
    ]) {
      expect(find.bySemanticsLabel('$criterion, đã đạt'), findsOneWidget);
    }
    handles.dispose();
  });

  testWidgets(
    'small portrait login can reach submit with enlarged text and keyboard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final dependencies = testDependencies(
        testApi((_) async => loginResponse()),
        MemorySessionStore(),
      );
      await dependencies.session.restore();
      await tester.pumpWidget(PetCareApp(dependencies: dependencies));
      final input = find.byType(TextFormField).first;
      await tester.scrollUntilVisible(
        input,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(input, 'pet_user');
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, 'Đăng nhập');
      await tester.scrollUntilVisible(
        button,
        125,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      dependencies.dispose();
    },
  );
}
