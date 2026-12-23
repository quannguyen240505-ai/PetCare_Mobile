import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/password_requirements.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/features/auth/view_models/auth_view_model.dart';
import 'package:petcare_mobile/features/auth/view_models/otp_resend_cooldown.dart';
import 'package:petcare_mobile/shared/utils/email_validation.dart';
import 'package:petcare_mobile/shared/widgets/password_field.dart';
import 'package:petcare_mobile/features/auth/widgets/verification_code_field.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({
    super.key,
    required this.auth,
    this.initialEmail = '',
    this.reset = false,
    this.requested = false,
  });
  final AuthViewModel auth;
  final String initialEmail;
  final bool reset;
  final bool requested;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  final _cooldown = OtpResendCooldown();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  AppFailure? _failure;
  String? _requestedFor;

  String get _normalizedEmail => _email.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    if (widget.requested) {
      _requestedFor = _normalizedEmail;
      _cooldown.start(_normalizedEmail);
    }
  }

  @override
  void dispose() {
    _cooldown.dispose();
    for (final controller in [_email, _code, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _openReset({required bool requested}) {
    final email = _email.text.trim();
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/reset-password'),
        builder: (_) => PasswordRecoveryScreen(
          auth: widget.auth,
          initialEmail: email,
          reset: true,
          requested: requested,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _failure = null;
    });
    final email = _email.text.trim();
    final saved = widget.reset
        ? await widget.auth.resetPassword(
            email,
            VerificationCodeField.normalize(_code.text),
            _password.text,
            _confirm.text,
          )
        : await widget.auth.forgotPassword(email);
    if (!mounted) return;
    if (saved) {
      if (widget.reset) {
        Navigator.of(context).pop();
      } else {
        _openReset(requested: true);
      }
      return;
    }
    setState(() {
      _busy = false;
      _failure = widget.auth.failure;
    });
  }

  Future<void> _resend() async {
    if (_busy ||
        _cooldown.remainingFor(_normalizedEmail) > 0 ||
        !_emailField.currentState!.validate()) {
      return;
    }
    final email = _normalizedEmail;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _failure = null;
    });
    final accepted = await widget.auth.forgotPassword(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (accepted) {
        _requestedFor = email;
        _cooldown.start(email);
      } else {
        _failure = widget.auth.failure;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ScreenBody(
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FeatureIllustration(icon: Icons.key_outlined, large: true),
              const SizedBox(height: AppSpacing.medium),
              SectionHeader(
                widget.reset ? 'Đặt lại mật khẩu' : 'Quên mật khẩu',
                center: true,
                subtitle: widget.reset
                    ? 'Nhập mã từ email và chọn mật khẩu mới.'
                    : 'Nhập email để yêu cầu mã đặt lại mật khẩu.',
              ),
              const SizedBox(height: AppSpacing.large),
              if (_requestedFor == _normalizedEmail) ...[
                const FailureNotice(
                  AppFailure('PASSWORD_RESET_REQUESTED'),
                  informational: true,
                ),
                const SizedBox(height: AppSpacing.large),
              ],
              TextFormField(
                key: _emailField,
                controller: _email,
                onChanged: (_) {
                  if (widget.reset) setState(() {});
                },
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: widget.reset
                    ? TextInputAction.next
                    : TextInputAction.done,
                onFieldSubmitted: widget.reset ? null : (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: (value) =>
                    looksLikeEmail(value?.trim() ?? '') &&
                        value!.trim().length <= 256
                    ? null
                    : 'Nhập email hợp lệ.',
              ),
              if (widget.reset) ...[
                const SizedBox(height: AppSpacing.medium),
                VerificationCodeField(
                  controller: _code,
                  enabled: !_busy,
                  label: 'Mã đặt lại mật khẩu',
                ),
                const SizedBox(height: AppSpacing.small),
                const Text('Mã có hiệu lực 5 phút kể từ khi cấp.'),
                const SizedBox(height: AppSpacing.medium),
                PasswordField(
                  label: 'Mật khẩu mới',
                  controller: _password,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (value) =>
                      value == null || value.length < 8 || value.length > 128
                      ? 'Nhập từ 8 đến 128 ký tự.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
                PasswordRequirements(controller: _password),
                const SizedBox(height: AppSpacing.medium),
                ValueListenableBuilder(
                  valueListenable: _password,
                  builder: (context, _, child) => PasswordField(
                    label: 'Xác nhận mật khẩu mới',
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _confirm,
                    enabled: !_busy,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (value) => value != _password.text
                        ? 'Mật khẩu xác nhận không khớp.'
                        : null,
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
              if (_failure case final failure?) ...[
                const SizedBox(height: AppSpacing.medium),
                FailureNotice(failure),
              ],
              const SizedBox(height: AppSpacing.large),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(
                  widget.reset ? 'Lưu mật khẩu mới' : 'Yêu cầu mã đặt lại',
                ),
              ),
              if (widget.reset)
                ListenableBuilder(
                  listenable: _cooldown,
                  builder: (context, _) => TextButton(
                    onPressed:
                        _busy || _cooldown.remainingFor(_normalizedEmail) > 0
                        ? null
                        : _resend,
                    child: Text(_cooldown.labelFor(_normalizedEmail)),
                  ),
                )
              else
                TextButton(
                  onPressed: _busy ? null : () => _openReset(requested: false),
                  child: const Text('Tôi đã có mã'),
                ),
              if (_busy)
                const LinearProgressIndicator(semanticsLabel: 'Đang xử lý'),
              if (!widget.reset) ...[
                const SizedBox(height: AppSpacing.large),
                const Image(
                  image: AssetImage(PetCareAssets.sleepingCat),
                  height: 110,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
