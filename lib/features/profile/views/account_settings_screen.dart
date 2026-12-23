import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/confirmation_dialog.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/widgets/status_badge.dart';

class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({
    super.key,
    required this.user,
    required this.onProfile,
    required this.onChangePassword,
    required this.onLogout,
  });

  final LoginUser user;
  final VoidCallback onProfile;
  final VoidCallback onChangePassword;
  final VoidCallback? onLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (_) => const ConfirmationDialog(
        title: 'Đăng xuất?',
        message: 'Bạn sẽ cần đăng nhập lại để tiếp tục trên thiết bị này.',
        icon: Icons.logout_rounded,
        confirmLabel: 'Đăng xuất',
      ),
    );
    if (context.mounted && confirmed == true) onLogout?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt tài khoản')),
      body: ScreenBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: Column(
                  children: [
                    const ProfileAvatar(radius: 32),
                    const SizedBox(height: AppSpacing.medium),
                    Text(
                      user.fullName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.small),
                    StatusBadge(user.role.label),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            const SectionHeader('Thông tin cá nhân'),
            const SizedBox(height: AppSpacing.small),
            SettingsMenuItem(
              icon: Icons.person_outline_rounded,
              title: 'Hồ sơ',
              subtitle: 'Thông tin và liên hệ',
              onTap: onProfile,
            ),
            const SizedBox(height: AppSpacing.large),
            const SectionHeader('Bảo mật'),
            const SizedBox(height: AppSpacing.small),
            SettingsMenuItem(
              icon: Icons.lock_outline_rounded,
              title: 'Đổi mật khẩu',
              onTap: onChangePassword,
            ),
            const SizedBox(height: AppSpacing.large),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: colors.error),
              onPressed: onLogout == null
                  ? null
                  : () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Đăng xuất'),
            ),
          ],
        ),
      ),
    );
  }
}
