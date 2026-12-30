import 'package:flutter/material.dart';

import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:petcare_mobile/features/accounts/views/account_list_screen.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/features/profile/views/account_settings_screen.dart';
import 'package:petcare_mobile/features/auth/views/change_password_screen.dart';
import 'package:petcare_mobile/features/auth/views/login_screen.dart';
import 'package:petcare_mobile/features/profile/views/profile_screen.dart';
import 'package:petcare_mobile/features/home/home_screen.dart';
import 'package:petcare_mobile/features/pets/views/pet_list_screen.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

class SessionRouter extends StatelessWidget {
  const SessionRouter({super.key, required this.dependencies});
  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final session = dependencies.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, child) {
        if (session.clearPending) {
          return StatusScreen(
            title: 'Đang kết thúc phiên',
            loading: session.busy,
            failure: session.failure,
            actionLabel: session.busy ? null : 'Thử xóa phiên lại',
            onAction: session.retryClear,
          );
        }
        if (!session.ready) {
          final failure = session.failure;
          return StatusScreen(
            title: failure == null ? 'PetCare' : 'Chưa thể khôi phục phiên',
            loading: session.busy,
            failure: failure,
            actionLabel: failure == null ? null : 'Thử lại',
            onAction: session.restore,
            onLogout: failure == null ? null : session.logout,
          );
        }

        final user = session.user?.identity;
        if (user == null) return LoginScreen(auth: dependencies.auth);
        if (user.mustChangePassword) {
          return ChangePasswordScreen(
            createViewModel: dependencies.createPassword,
            requiredChange: true,
            onLogout: session.logout,
          );
        }
        return _AccountNavigator(
          key: ValueKey((user.id, user.role)),
          dependencies: dependencies,
          user: user,
        );
      },
    );
  }
}

enum _AccountPage { settings, profile, password, management, provision, pets }

class _AccountNavigator extends StatefulWidget {
  const _AccountNavigator({
    super.key,
    required this.dependencies,
    required this.user,
  });
  final AppDependencies dependencies;
  final LoginUser user;

  @override
  State<_AccountNavigator> createState() => _AccountNavigatorState();
}

class _AccountNavigatorState extends State<_AccountNavigator> {
  final _navigator = GlobalKey<NavigatorState>();
  final _stack = <_AccountPage>[];

  void _open(_AccountPage page) => setState(() => _stack.add(page));

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    final session = dependencies.session;
    final user = widget.user;
    final accounts = dependencies.accounts;
    final admin = user.role == UserRole.admin;
    final manager = user.role == UserRole.manager;
    return NavigatorPopHandler<Object?>(
      enabled: _stack.isNotEmpty,
      onPopWithResult: (result) => _navigator.currentState?.maybePop(result),
      child: Navigator(
        key: _navigator,
        pages: [
          MaterialPage<void>(
            key: ValueKey(user.role),
            name: '/home/${user.role.name}',
            child: HomeScreen(
              user: user,
              onSettings: () => _open(_AccountPage.settings),
              onProfile: () => _open(_AccountPage.profile),
              onPets:
                  user.role == UserRole.customer && dependencies.pets != null
                  ? () => _open(_AccountPage.pets)
                  : null,
              onManageAccounts: admin
                  ? () => _open(_AccountPage.management)
                  : manager
                  ? () => _open(_AccountPage.provision)
                  : null,
            ),
          ),
          for (final page in _stack)
            if ((page != _AccountPage.management || admin) &&
                (page != _AccountPage.provision || manager) &&
                (page != _AccountPage.pets || user.role == UserRole.customer))
              MaterialPage<Object?>(
                key: ValueKey(page),
                name: '/${page.name}',
                child: switch (page) {
                  _AccountPage.settings => AccountSettingsScreen(
                    user: user,
                    onProfile: () => _open(_AccountPage.profile),
                    onChangePassword: () => _open(_AccountPage.password),
                    onLogout: session.busy ? null : session.logout,
                  ),
                  _AccountPage.profile => ProfileScreen(
                    createViewModel: dependencies.createProfile,
                  ),
                  _AccountPage.password => ChangePasswordScreen(
                    createViewModel: dependencies.createPassword,
                    requiredChange: false,
                  ),
                  _AccountPage.management => AccountListScreen(
                    accounts: accounts,
                  ),
                  _AccountPage.provision => CreateInternalAccountScreen(
                    accounts: accounts,
                  ),
                  _AccountPage.pets => PetListScreen(
                    actions: dependencies.pets!,
                  ),
                },
              ),
        ],
        onDidRemovePage: (page) {
          final index = _stack.indexWhere((item) => page.key == ValueKey(item));
          if (index >= 0) {
            setState(() => _stack.removeRange(index, _stack.length));
          }
        },
      ),
    );
  }
}
