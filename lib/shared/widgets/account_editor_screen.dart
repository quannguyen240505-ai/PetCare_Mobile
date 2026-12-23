import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/password_requirements.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';
import 'package:petcare_mobile/shared/utils/email_validation.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';
import 'package:petcare_mobile/shared/widgets/password_field.dart';

class AccountEditorScreen extends StatefulWidget {
  const AccountEditorScreen({
    super.key,
    required this.title,
    this.profile,
    this.onUpdate,
    this.onCreate,
    this.subtitle,
    this.failure,
  });

  final String title;
  final String? subtitle;
  final ProfileInput? profile;
  final Future<bool> Function(ProfileInput)? onUpdate;
  final Future<bool> Function(NewAccountInput)? onCreate;
  final AppFailure? Function()? failure;

  @override
  State<AccountEditorScreen> createState() => _AccountEditorScreenState();
}

class _AccountEditorScreenState extends State<AccountEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  AppFailure? _failure;

  bool get _creating => widget.onCreate != null;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    if (profile != null) {
      _fullName.text = profile.fullName;
      _phone.text = profile.phoneNumber;
      _address.text = profile.address ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _phone,
      _address,
      _username,
      _email,
      _password,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _failure = null;
    });
    final profile = ProfileInput(
      _fullName.text.trim(),
      _phone.text.trim(),
      _address.text.trim().isEmpty ? null : _address.text.trim(),
    );
    final ok = _creating
        ? await widget.onCreate!(
            NewAccountInput(
              profile,
              _username.text.trim(),
              _email.text.trim(),
              _password.text,
            ),
          )
        : await widget.onUpdate!(profile);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _failure = widget.failure?.call();
    });
  }

  void _edited() {
    if (_failure != null) setState(() => _failure = null);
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
              if (_creating)
                const Center(child: PetCareLogo())
              else
                const FeatureIllustration(icon: Icons.edit_outlined),
              const SizedBox(height: AppSpacing.small),
              SectionHeader(
                widget.title,
                subtitle: widget.subtitle,
                center: true,
              ),
              const SizedBox(height: AppSpacing.large),
              if (_creating) ...[
                Text(
                  '* Trường bắt buộc',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              if (_creating) ...[
                _field('Tên đăng nhập', 'username', _username, 50),
                _field(
                  'Email',
                  'email',
                  _email,
                  256,
                  type: TextInputType.emailAddress,
                ),
              ],
              _field('Họ và tên', 'fullName', _fullName, 100),
              _field(
                'Số điện thoại',
                'phoneNumber',
                _phone,
                15,
                type: TextInputType.phone,
              ),
              _field('Địa chỉ', 'address', _address, 500, requiredValue: false),
              if (_creating) ...[
                PasswordField(
                  label: 'Mật khẩu *',
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _password,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newPassword],
                  error: _failure?.fieldMessage('password'),
                  validator: (value) =>
                      value == null || value.length < 8 || value.length > 128
                      ? 'Nhập từ 8 đến 128 ký tự.'
                      : null,
                  onChanged: (_) => _edited(),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: AppSpacing.small),
                PasswordRequirements(controller: _password),
                const SizedBox(height: AppSpacing.medium),
              ],
              if (_failure case final failure?) ...[
                FailureNotice(failure),
                const SizedBox(height: AppSpacing.medium),
              ],
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(
                  _busy
                      ? 'Đang gửi…'
                      : _creating
                      ? 'Tạo tài khoản'
                      : 'Lưu thay đổi',
                ),
              ),
              if (_busy)
                const LinearProgressIndicator(semanticsLabel: 'Đang gửi'),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    String field,
    TextEditingController controller,
    int max, {
    bool requiredValue = true,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: type,
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (_) => _edited(),
      decoration: InputDecoration(
        labelText: requiredValue
            ? (_creating ? '$label *' : label)
            : '$label (tùy chọn)',
        prefixIcon: Icon(switch (field) {
          'email' => Icons.mail_outline_rounded,
          'phoneNumber' => Icons.phone_outlined,
          'address' => Icons.location_on_outlined,
          'username' => Icons.badge_outlined,
          _ => Icons.person_outline_rounded,
        }),
        errorText: _failure?.fieldMessage(field),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (requiredValue && text.isEmpty) return 'Vui lòng nhập thông tin.';
        if (text.length > max) return 'Tối đa $max ký tự.';
        if (type == TextInputType.emailAddress && !looksLikeEmail(text)) {
          return 'Nhập địa chỉ email hợp lệ.';
        }
        return null;
      },
    ),
  );
}
