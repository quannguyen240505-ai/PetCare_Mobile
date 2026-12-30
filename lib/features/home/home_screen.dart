import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/theme/petcare_colors.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/widgets/status_badge.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.onSettings,
    required this.onProfile,
    this.onPets,
    this.onManageAccounts,
  });

  final LoginUser user;
  final VoidCallback onSettings;
  final VoidCallback onProfile;
  final VoidCallback? onPets;
  final VoidCallback? onManageAccounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final customer = user.role == UserRole.customer;
    final (icon, accountAction, actionDescription) = switch (user.role) {
      UserRole.admin => (
        Icons.admin_panel_settings_outlined,
        'Quản lý tài khoản',
        'Tìm kiếm và quản lý quyền truy cập',
      ),
      UserRole.manager => (
        Icons.groups_outlined,
        'Tạo tài khoản nhân viên',
        'Cấp tài khoản Staff và gửi xác minh email',
      ),
      UserRole.staff => (Icons.badge_outlined, null, null),
      UserRole.customer => (Icons.pets_rounded, null, null),
    };
    return Scaffold(
      appBar: AppBar(
        title: customer ? const Text('Trang chủ') : const Text('PetCare'),
        leading: customer ? null : const Center(child: PetCareLogo(size: 28)),
        actions: [
          IconButton(
            tooltip: 'Mở hồ sơ cá nhân',
            onPressed: onProfile,
            icon: const ProfileAvatar(radius: 16),
          ),
          const SizedBox(width: AppSpacing.small),
        ],
      ),
      body: ScreenBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (customer) ...[
              SectionHeader(
                'Xin chào, ${user.fullName}',
                subtitle: user.role.homeTitle,
              ),
              const SizedBox(height: AppSpacing.large),
              PetCareHero(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PetCareLogo(size: 32, color: PetCareColors.forest),
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      'Chăm sóc yêu thương, mỗi ngày.',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: PetCareColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ] else
              Card(
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.large),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: colors.onPrimaryContainer, size: 34),
                      const SizedBox(height: AppSpacing.medium),
                      Text(
                        user.role.homeTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        'Xin chào, ${user.fullName}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      StatusBadge(user.role.label),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.large),
            if (accountAction != null && onManageAccounts != null) ...[
              SettingsMenuItem(
                icon: Icons.manage_accounts_outlined,
                title: accountAction,
                subtitle: actionDescription,
                onTap: onManageAccounts,
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            if (customer && onPets != null) ...[
              SettingsMenuItem(
                icon: Icons.pets_outlined,
                title: 'Thú cưng của tôi',
                subtitle: 'Xem và cập nhật hồ sơ thú cưng',
                onTap: onPets,
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            SettingsMenuItem(
              icon: Icons.person_outline_rounded,
              title: 'Hồ sơ cá nhân',
              subtitle: 'Xem và cập nhật thông tin của bạn',
              onTap: onProfile,
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (index) {
            if (index == 1) onSettings();
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Trang chủ',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Tài khoản',
            ),
          ],
        ),
      ),
    );
  }
}
