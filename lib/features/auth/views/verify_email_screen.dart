import 'package:flutter/material.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/auth/view_models/auth_view_model.dart';
import 'package:petcare_mobile/features/auth/view_models/otp_resend_cooldown.dart';
import 'package:petcare_mobile/features/auth/widgets/verification_code_field.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/utils/email_validation.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/password_field.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.auth,
    this.initialEmail = '',
    this.initialFailure,
    this.takeInitialPassword,
    this.initialCooldown = false,
    this.mailSent = false,
  });

  final AuthViewModel auth;
  final String initialEmail;
  final AppFailure? initialFailure;
  final String? Function()? takeInitialPassword;
  final bool initialCooldown;
  final bool mailSent;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  late final _password = TextEditingController(
    text: widget.takeInitialPassword?.call(),
  );
  final _code = TextEditingController();
  bool _busy = false;
  bool _verified = false;
  String? _sentTo;
  final _cooldown = OtpResendCooldown();
  String? _codeError;
  late AppFailure? _failure = widget.initialFailure;

  String get _normalizedEmail => _email.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    if (widget.mailSent) _sentTo = widget.initialEmail;
    if (widget.initialCooldown) _cooldown.start(_normalizedEmail);
  }

  @override
  void dispose() {
    _cooldown.dispose();
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool resend}) async {
    if (_busy ||
        (resend && _cooldown.remainingFor(_normalizedEmail) > 0) ||
        !_form.currentState!.validate()) {
      return;
    }
    if (!resend && !VerificationCodeField.isValid(_code.text)) {
      setState(() => _codeError = 'Nhập đủ 6 chữ số.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _failure = null;
      _codeError = null;
    });
    final email = _email.text.trim();
    final success = resend
        ? await widget.auth.resendVerification(email, _password.text)
        : await widget.auth.verifyEmail(
            email,
            _password.text,
            VerificationCodeField.normalize(_code.text),
          );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failure = success ? null : widget.auth.failure;
      if (success && resend) {
        _sentTo = email;
        _code.clear();
        _cooldown.start(email);
      } else if (success) {
        _verified = true;
        _password.clear();
        _code.clear();
      } else if (resend &&
          (_failure?.code == 'EMAIL_COOLDOWN' ||
              _failure?.otpDeliveryFailed == true)) {
        _cooldown.start(email);
      }
    });
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: !_verified,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _verified) Navigator.of(context).pop(true);
    },
    child: Scaffold(
      appBar: AppBar(),
      body: ScreenBody(child: _verified ? _success(context) : _formBody()),
    ),
  );

  Widget _success(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FeatureIllustration(icon: Icons.check_circle_rounded, large: true),
      const SizedBox(height: AppSpacing.large),
      Semantics(
        liveRegion: true,
        child: const SectionHeader(
          'Xác minh thành công!',
          center: true,
          subtitle: 'Email đã được xác minh. Bạn có thể đăng nhập vào PetCare.',
        ),
      ),
      const SizedBox(height: AppSpacing.large),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: const Text('Về đăng nhập'),
      ),
      const SizedBox(height: AppSpacing.extraLarge),
      const Image(
        image: AssetImage(PetCareAssets.sleepingCat),
        height: 112,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ],
  );

  Widget _formBody() {
    final sentTo = _sentTo;
    final showSentTo =
        sentTo != null && sentTo.toLowerCase() == _normalizedEmail;
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FeatureIllustration(
              icon: Icons.mail_outline_rounded,
              accent: Icons.check_rounded,
              large: true,
            ),
            const SizedBox(height: AppSpacing.medium),
            SectionHeader(
              'Xác minh email',
              center: true,
              subtitle: showSentTo
                  ? null
                  : 'Dán mã từ email PetCare để xác minh tài khoản.',
            ),
            if (showSentTo) ...[
              const SizedBox(height: AppSpacing.small),
              const Text(
                'Mã xác minh đã được gửi đến',
                textAlign: TextAlign.center,
              ),
              Text(
                sentTo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: AppSpacing.large),
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (value) => looksLikeEmail(value?.trim() ?? '')
                  ? null
                  : 'Nhập email hợp lệ.',
            ),
            const SizedBox(height: AppSpacing.medium),
            PasswordField(
              label: 'Mật khẩu tài khoản',
              controller: _password,
              enabled: !_busy,
              autofillHints: const [AutofillHints.password],
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nhập mật khẩu.'
                  : null,
            ),
            const SizedBox(height: AppSpacing.medium),
            VerificationCodeField(
              controller: _code,
              enabled: !_busy,
              label: 'Mã xác minh',
              validate: false,
              errorText: _codeError,
              onChanged: (_) {
                if (_codeError != null) setState(() => _codeError = null);
              },
              onSubmitted: (_) => _submit(resend: false),
            ),
            const SizedBox(height: AppSpacing.small),
            const Text('Mã có hiệu lực 5 phút kể từ khi cấp.'),
            if (_failure case final failure?) ...[
              const SizedBox(height: AppSpacing.medium),
              FailureNotice(failure),
            ],
            const SizedBox(height: AppSpacing.large),
            FilledButton(
              onPressed: _busy ? null : () => _submit(resend: false),
              child: const Text('Xác minh'),
            ),
            if (_busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Đang xử lý xác minh',
              ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Chưa nhận được mã?'),
                ListenableBuilder(
                  listenable: _cooldown,
                  builder: (context, _) => TextButton(
                    onPressed:
                        _busy || _cooldown.remainingFor(_normalizedEmail) > 0
                        ? null
                        : () => _submit(resend: true),
                    child: Text(_cooldown.labelFor(_normalizedEmail)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
