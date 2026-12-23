import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/confirmation_dialog.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/widgets/status_badge.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';
import 'package:petcare_mobile/shared/widgets/account_editor_screen.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';
import 'package:petcare_mobile/features/accounts/view_models/account_details_view_model.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({
    super.key,
    required this.accounts,
    required this.id,
  });
  final AccountActions accounts;
  final String id;

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  late final _model = AccountDetailsViewModel(widget.accounts, widget.id);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _model.load();
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _edit(ManagedAccount account) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountEditorScreen(
          title: 'Sửa thông tin tài khoản',
          profile: ProfileInput(
            account.identity.fullName,
            account.phoneNumber ?? '',
            account.address,
          ),
          onUpdate: _model.update,
          failure: () => _model.failure,
        ),
      ),
    );
  }

  Future<void> _confirm(
    String title,
    String message,
    Future<bool> Function() action, {
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (_) => ConfirmationDialog(
        title: title,
        message: message,
        icon: destructive ? Icons.lock_outline_rounded : Icons.shield_outlined,
        destructive: destructive,
      ),
    );
    if (mounted && confirmed == true) await action();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => _buildDetails(),
  );

  Widget _buildDetails() {
    final account = _model.account;
    return PopScope<bool>(
      canPop: !_model.changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _model.changed) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Chi tiết tài khoản')),
        body: ScreenBody(
          maxWidth: 600,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_model.busy)
                const LinearProgressIndicator(
                  semanticsLabel: 'Đang xử lý tài khoản',
                ),
              if (_model.failure case final failure?) ...[
                FailureNotice(failure),
                if (account == null)
                  TextButton(
                    onPressed: _model.load,
                    child: const Text('Thử lại'),
                  ),
              ],
              if (account != null) ..._content(account),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(ManagedAccount account) {
    final isLocked = account.status == AccountStatus.locked;
    final canEdit = _model.canEdit;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            children: [
              const ProfileAvatar(radius: 32),
              const SizedBox(height: AppSpacing.medium),
              SectionHeader(account.identity.fullName, center: true),
              const SizedBox(height: AppSpacing.medium),
              Wrap(
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                alignment: WrapAlignment.center,
                children: [
                  StatusBadge(account.identity.role.label),
                  StatusBadge(
                    account.status.label,
                    tone: isLocked ? BadgeTone.critical : BadgeTone.positive,
                  ),
                  if (!account.emailVerified)
                    const StatusBadge(
                      'Chờ xác minh email',
                      tone: BadgeTone.attention,
                    ),
                  if (account.identity.mustChangePassword)
                    const StatusBadge(
                      'Cần đổi mật khẩu',
                      tone: BadgeTone.attention,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.large),
      const SectionHeader('Thông tin tài khoản'),
      const SizedBox(height: AppSpacing.small),
      Card(
        child: Column(
          children: [
            _information(
              Icons.badge_outlined,
              'Tên đăng nhập',
              account.identity.username,
            ),
            const Divider(height: 1),
            _information(Icons.mail_outline_rounded, 'Email', account.email),
            const Divider(height: 1),
            _information(
              Icons.phone_outlined,
              'Số điện thoại',
              account.phoneNumber,
            ),
            const Divider(height: 1),
            _information(
              Icons.location_on_outlined,
              'Địa chỉ',
              account.address,
            ),
          ],
        ),
      ),
      if (canEdit) ...[
        const SizedBox(height: AppSpacing.large),
        const SectionHeader('Thao tác quản trị'),
        const SizedBox(height: AppSpacing.small),
        FilledButton(
          onPressed: _model.busy ? null : () => _edit(account),
          child: const Text('Sửa thông tin'),
        ),
        const SizedBox(height: AppSpacing.small),
        OutlinedButton.icon(
          icon: Icon(
            isLocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
          ),
          style: isLocked
              ? null
              : OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
          onPressed: _model.busy
              ? null
              : () => _confirm(
                  isLocked ? 'Mở khóa tài khoản?' : 'Khóa tài khoản?',
                  isLocked
                      ? 'Người dùng có thể đăng nhập lại nếu đã xác minh email.'
                      : 'Người dùng sẽ mất quyền truy cập và phiên hiện tại bị vô hiệu hóa.',
                  () => _model.setStatus(
                    isLocked ? AccountStatus.active : AccountStatus.locked,
                  ),
                  destructive: !isLocked,
                ),
          label: Text(isLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản'),
        ),
        if (!account.identity.mustChangePassword)
          TextButton(
            onPressed: _model.busy
                ? null
                : () => _confirm(
                    'Yêu cầu đổi mật khẩu?',
                    'Phiên hiện tại sẽ kết thúc. Người dùng phải đổi mật khẩu sau khi đăng nhập lại.',
                    _model.requirePasswordChange,
                  ),
            child: const Text('Yêu cầu đổi mật khẩu'),
          ),
      ],
    ];
  }

  Widget _information(IconData icon, String label, String? value) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(value?.trim().isNotEmpty == true ? value! : 'Chưa cập nhật'),
  );
}
