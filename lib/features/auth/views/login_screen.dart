import 'package:flutter/material.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/auth/models/login_identifier.dart';
import 'package:petcare_mobile/features/auth/view_models/auth_view_model.dart';
import 'package:petcare_mobile/features/auth/views/password_recovery_screen.dart';
import 'package:petcare_mobile/features/auth/views/verify_email_screen.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/theme/petcare_colors.dart';
import 'package:petcare_mobile/shared/widgets/account_editor_screen.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/password_field.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthViewModel auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _showFailure = false;
  bool _forceUsername = false;

  LoginIdentifier get _input =>
      LoginIdentifier(_identifier.text, forceUsername: _forceUsername);

  void _submit() {
    if (widget.auth.busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final input = _input;
    setState(() => _showFailure = true);
    widget.auth.login(input.value, _password.text, email: input.usesEmail);
  }

  Future<void> _register() async {
    var email = '';
    String? password;
    AppFailure? deliveryFailure;
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountEditorScreen(
          title: 'Tạo tài khoản',
          subtitle: 'Bạn sẽ cần xác minh email trước khi đăng nhập.',
          onCreate: (input) async {
            email = input.email;
            final created = await widget.auth.register(input);
            final failure = widget.auth.failure;
            if (failure?.otpDeliveryFailed == true) {
              deliveryFailure = failure;
            }
            if (created || deliveryFailure != null) password = input.password;
            return created || deliveryFailure != null;
          },
          failure: () => widget.auth.failure,
        ),
      ),
    );
    if (mounted && created == true) {
      await _verify(
        email: email,
        deliveryFailure: deliveryFailure,
        justRegistered: true,
        takePassword: () {
          final value = password;
          password = null;
          return value;
        },
      );
    }
  }

  Future<void> _verify({
    String? email,
    AppFailure? deliveryFailure,
    bool justRegistered = false,
    String? Function()? takePassword,
  }) async {
    final auth = widget.auth;
    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VerifyEmailScreen(
          auth: auth,
          initialEmail: email ?? '',
          initialFailure: deliveryFailure,
          takeInitialPassword: takePassword,
          initialCooldown: justRegistered,
          mailSent: justRegistered && deliveryFailure == null,
        ),
      ),
    );
    if (mounted && verified == true) {
      setState(() {
        _showFailure = false;
        _password.clear();
        if (email != null) {
          _identifier.text = email;
          _forceUsername = false;
        }
      });
    }
  }

  void _recover() {
    final email = _input.usesEmail ? _input.value : '';
    setState(() => _showFailure = false);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/forgot-password'),
        builder: (_) =>
            PasswordRecoveryScreen(auth: widget.auth, initialEmail: email),
      ),
    );
  }

  void _google() {
    if (widget.auth.busy) return;
    setState(() => _showFailure = true);
    widget.auth.loginWithGoogle();
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.auth,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final auth = widget.auth;
    final input = _input;
    final failure = _showFailure ? auth.failure : null;
    final type = Theme.of(context).textTheme;
    return Scaffold(
      body: ScreenBody(
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PetCareHero(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PetCareLogo(color: PetCareColors.forest),
                      const SizedBox(height: AppSpacing.tiny),
                      Text(
                        'PetCare',
                        style: type.headlineMedium?.copyWith(
                          color: PetCareColors.ink,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.tiny),
                      const Text(
                        'Chăm sóc yêu thương, mỗi ngày.',
                        style: TextStyle(color: PetCareColors.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.large),
                const SectionHeader(
                  'Chào mừng trở lại!',
                  subtitle: 'Đăng nhập để tiếp tục với PetCare.',
                ),
                const SizedBox(height: AppSpacing.medium),
                if (auth.notice case final notice?) ...[
                  FailureNotice(
                    notice,
                    informational:
                        notice.code == 'PASSWORD_CHANGED' ||
                        notice.code == 'PASSWORD_RESET',
                  ),
                  const SizedBox(height: AppSpacing.medium),
                ],
                TextFormField(
                  controller: _identifier,
                  enabled: !auth.busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username],
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {
                    _showFailure = false;
                    _forceUsername = false;
                  }),
                  decoration: InputDecoration(
                    labelText: 'Email hoặc tên đăng nhập',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    errorText: failure?.fieldMessage(
                      input.usesEmail ? 'email' : 'username',
                    ),
                  ),
                  validator: (value) => LoginIdentifier(
                    value ?? '',
                    forceUsername: _forceUsername,
                  ).validationError,
                ),
                if (input.canChooseUsername)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: auth.busy
                          ? null
                          : () => setState(() {
                              _forceUsername = !_forceUsername;
                              _showFailure = false;
                            }),
                      child: Text(
                        _forceUsername
                            ? 'Đang dùng tên đăng nhập · Đổi sang email'
                            : 'Dùng tên đăng nhập',
                      ),
                    ),
                  )
                else
                  const SizedBox(height: AppSpacing.medium),
                PasswordField(
                  label: 'Mật khẩu',
                  controller: _password,
                  enabled: !auth.busy,
                  autofillHints: const [AutofillHints.password],
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nhập mật khẩu.'
                      : null,
                  error: failure?.fieldMessage('password'),
                  onChanged: (_) {
                    if (_showFailure) setState(() => _showFailure = false);
                  },
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: auth.busy ? null : _recover,
                    child: const Text('Quên mật khẩu?'),
                  ),
                ),
                if (failure != null) ...[
                  FailureNotice(failure),
                  const SizedBox(height: AppSpacing.medium),
                ],
                FilledButton(
                  onPressed: auth.busy ? null : _submit,
                  child: Text(auth.busy ? 'Đang đăng nhập…' : 'Đăng nhập'),
                ),
                if (auth.busy)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Đang đăng nhập',
                  ),
                if (auth.canUseGoogle) ...[
                  const SizedBox(height: AppSpacing.medium),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Flexible(
                        flex: 3,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.small,
                          ),
                          child: Text(
                            'Hoặc tiếp tục với',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  GoogleSignInButton(onPressed: auth.busy ? null : _google),
                ],
                const SizedBox(height: AppSpacing.small),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Chưa có tài khoản?'),
                    TextButton(
                      onPressed: auth.busy ? null : _register,
                      child: const Text('Đăng ký ngay'),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: auth.busy
                      ? null
                      : () => _verify(
                          email: input.usesEmail ? input.value : null,
                        ),
                  child: const Text('Xác minh email'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
