import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/password_requirements.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/features/auth/view_models/change_password_view_model.dart';
import 'package:petcare_mobile/shared/widgets/password_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    super.key,
    required this.createViewModel,
    this.onLogout,
    required this.requiredChange,
  });
  final ChangePasswordViewModel Function() createViewModel;
  final VoidCallback? onLogout;
  final bool requiredChange;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  late final _password = widget.createViewModel();
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _showFailure = false;

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Vui lòng nhập mật khẩu.' : null;

  void _edited(String _) {
    if (_showFailure) setState(() => _showFailure = false);
  }

  void _submit() {
    if (_password.busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _showFailure = true);
    _password.changePassword(
      currentPassword: _current.text,
      newPassword: _new.text,
      confirmPassword: _confirm.text,
    );
  }

  @override
  void dispose() {
    _password.dispose();
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _password,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final password = _password;
    final failure = _showFailure ? password.failure : null;
    return Scaffold(
      appBar: AppBar(),
      body: ScreenBody(
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FeatureIllustration(
                  icon: Icons.shield_outlined,
                  accent: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: AppSpacing.medium),
                SectionHeader(
                  'Đổi mật khẩu',
                  center: true,
                  subtitle: widget.requiredChange
                      ? 'Bạn cần đổi mật khẩu để tiếp tục.'
                      : 'Sau khi đổi mật khẩu, bạn cần đăng nhập lại.',
                ),

                const SizedBox(height: AppSpacing.large),
                PasswordField(
                  label: 'Mật khẩu hiện tại',
                  controller: _current,
                  autofillHints: const [AutofillHints.password],
                  enabled: !password.busy,
                  validator: _required,
                  onChanged: _edited,
                  error: failure?.code == 'INVALID_CURRENT_PASSWORD'
                      ? failure?.message
                      : failure?.fieldMessage('currentPassword'),
                ),
                const SizedBox(height: AppSpacing.medium),
                PasswordField(
                  label: 'Mật khẩu mới',
                  controller: _new,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !password.busy,
                  validator: (value) {
                    final requiredError = _required(value);
                    if (requiredError != null) return requiredError;
                    if (value!.length < 8) return 'Dùng ít nhất 8 ký tự.';
                    if (value == _current.text) {
                      return 'Mật khẩu mới phải khác mật khẩu hiện tại.';
                    }
                    return null;
                  },
                  onChanged: _edited,
                  error: failure?.fieldMessage('newPassword'),
                ),
                const SizedBox(height: AppSpacing.medium),
                ValueListenableBuilder(
                  valueListenable: _new,
                  builder: (context, _, child) => PasswordField(
                    label: 'Xác nhận mật khẩu mới',
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _confirm,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !password.busy,
                    validator: (value) =>
                        _required(value) ??
                        (value != _new.text
                            ? 'Mật khẩu xác nhận không khớp.'
                            : null),
                    onChanged: _edited,
                    onSubmitted: (_) => _submit(),
                    error: failure?.fieldMessage('confirmPassword'),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                PasswordRequirements(controller: _new),
                if (failure != null) ...[
                  const SizedBox(height: AppSpacing.medium),
                  FailureNotice(failure),
                ],
                const SizedBox(height: AppSpacing.large),
                FilledButton(
                  onPressed: password.busy ? null : _submit,
                  child: Text(password.busy ? 'Đang lưu…' : 'Lưu mật khẩu'),
                ),
                if (password.busy)
                  const LinearProgressIndicator(semanticsLabel: 'Đang lưu'),
                if (widget.requiredChange)
                  TextButton(
                    onPressed: password.busy ? null : widget.onLogout,
                    child: const Text('Đăng xuất'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
