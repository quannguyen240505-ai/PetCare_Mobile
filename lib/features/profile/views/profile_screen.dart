import 'package:flutter/material.dart';
import 'package:petcare_mobile/features/profile/view_models/profile_view_model.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/account_editor_screen.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/widgets/status_badge.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.createViewModel});
  final ProfileViewModel Function() createViewModel;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final profile = widget.createViewModel();

  @override
  void dispose() {
    profile.dispose();
    super.dispose();
  }

  Future<void> _edit(BuildContext context) async {
    final user = profile.user;
    if (user == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountEditorScreen(
          title: 'Sửa hồ sơ',
          profile: ProfileInput(
            user.identity.fullName,
            user.phoneNumber,
            user.address,
          ),
          onUpdate: profile.update,
          failure: () => profile.failure,
        ),
      ),
    );
    if (context.mounted && saved == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã lưu hồ sơ.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) {
      final user = profile.user;
      if (user == null) return const SizedBox.shrink();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Hồ sơ cá nhân'),
          actions: [
            IconButton(
              tooltip: 'Làm mới hồ sơ',
              onPressed: profile.busy ? null : profile.refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: ScreenBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.large),
                  child: Column(
                    children: [
                      const ProfileAvatar(),
                      const SizedBox(height: AppSpacing.medium),
                      Text(
                        user.identity.fullName,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      Wrap(
                        spacing: AppSpacing.small,
                        runSpacing: AppSpacing.small,
                        alignment: WrapAlignment.center,
                        children: [
                          StatusBadge(user.identity.role.label),
                          const StatusBadge(
                            'Đang hoạt động',
                            tone: BadgeTone.positive,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              if (profile.busy)
                const LinearProgressIndicator(semanticsLabel: 'Đang tải hồ sơ'),
              if (profile.failure case final failure?) ...[
                FailureNotice(failure),
                const SizedBox(height: AppSpacing.medium),
              ],
              const SectionHeader('Thông tin cá nhân'),
              const SizedBox(height: AppSpacing.small),
              Card(
                child: _field(
                  Icons.badge_outlined,
                  'Tên đăng nhập',
                  user.identity.username,
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              const SectionHeader('Liên hệ'),
              const SizedBox(height: AppSpacing.small),
              Card(
                child: Column(
                  children: [
                    _field(Icons.mail_outline_rounded, 'Email', user.email),
                    const Divider(height: 1),
                    _field(
                      Icons.phone_outlined,
                      'Số điện thoại',
                      user.phoneNumber,
                    ),
                    const Divider(height: 1),
                    _field(
                      Icons.location_on_outlined,
                      'Địa chỉ',
                      user.address ?? '',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              FilledButton.icon(
                onPressed: profile.busy ? null : () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Sửa hồ sơ'),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _field(IconData icon, String label, String data) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(data.trim().isEmpty ? 'Chưa cập nhật' : data),
  );
}
