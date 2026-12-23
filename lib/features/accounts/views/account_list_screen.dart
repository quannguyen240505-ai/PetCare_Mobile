import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/shared/widgets/empty_state.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';
import 'package:petcare_mobile/shared/widgets/status_badge.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/widgets/account_editor_screen.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';
import 'package:petcare_mobile/features/accounts/view_models/account_list_view_model.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';
import 'package:petcare_mobile/features/accounts/views/account_details_screen.dart';

class AccountListScreen extends StatefulWidget {
  const AccountListScreen({super.key, required this.accounts});
  final AccountActions accounts;

  @override
  State<AccountListScreen> createState() => _AccountListScreenState();
}

class _AccountListScreenState extends State<AccountListScreen> {
  final _search = TextEditingController();
  late final _model = AccountListViewModel(widget.accounts);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _model.refresh();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _model.dispose();
    super.dispose();
  }

  void _searchNow() => _model.search(_search.text, _model.role, _model.status);

  Future<void> _create() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateInternalAccountScreen(accounts: widget.accounts),
      ),
    );
    if (!mounted || created != true) return;
    await _model.load(1);
  }

  Future<void> _details(ManagedAccount account) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountDetailsScreen(
          accounts: widget.accounts,
          id: account.identity.id,
        ),
      ),
    );
    if (mounted && changed == true) await _model.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => _buildPage(),
  );

  Widget _buildPage() {
    final page = _model.page;
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý tài khoản')),
      body: ScreenBody(
        maxWidth: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _model.busy ? null : _create,
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Tạo tài khoản quản lý'),
            ),
            const SizedBox(height: AppSpacing.large),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tìm kiếm và bộ lọc',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    TextField(
                      controller: _search,
                      enabled: !_model.busy,
                      maxLength: 100,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchNow(),
                      decoration: InputDecoration(
                        labelText: 'Tên hoặc tên đăng nhập',
                        prefixIcon: const Icon(Icons.manage_search_outlined),
                        suffixIcon: IconButton(
                          onPressed: _model.busy ? null : _searchNow,
                          tooltip: 'Tìm tài khoản',
                          icon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                    DropdownButtonFormField<UserRole?>(
                      initialValue: _model.role,
                      isExpanded: true,
                      itemHeight: null,
                      decoration: const InputDecoration(
                        labelText: 'Vai trò',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Tất cả vai trò'),
                        ),
                        for (final role in UserRole.values)
                          DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                      ],
                      onChanged: _model.busy
                          ? null
                          : (role) => _model.search(
                              _search.text,
                              role,
                              _model.status,
                            ),
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    DropdownButtonFormField<AccountStatus?>(
                      initialValue: _model.status,
                      isExpanded: true,
                      itemHeight: null,
                      decoration: const InputDecoration(
                        labelText: 'Trạng thái',
                        prefixIcon: Icon(Icons.tune_rounded),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Tất cả trạng thái'),
                        ),
                        for (final status in AccountStatus.values)
                          DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                      ],
                      onChanged: _model.busy
                          ? null
                          : (status) => _model.search(
                              _search.text,
                              _model.role,
                              status,
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            if (_model.busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Đang tải tài khoản',
              )
            else if (_model.failure case final failure?) ...[
              FailureNotice(failure),
              TextButton(
                onPressed: _model.refresh,
                child: const Text('Thử lại'),
              ),
            ] else if (page != null) ...[
              if (page.items.isNotEmpty) ...[
                Semantics(
                  header: true,
                  child: Text(
                    'Kết quả · ${page.total} tài khoản',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              if (page.items.isEmpty)
                const EmptyState(
                  title: 'Không tìm thấy tài khoản',
                  message: 'Thử đổi từ khóa hoặc bỏ bớt bộ lọc.',
                ),
              for (final account in page.items) ...[
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const ProfileAvatar(radius: 18),
                    title: Text(account.identity.fullName),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(account.identity.username),
                        const SizedBox(height: AppSpacing.tiny),
                        Wrap(
                          spacing: AppSpacing.small,
                          runSpacing: AppSpacing.tiny,
                          children: [
                            StatusBadge(account.identity.role.label),
                            StatusBadge(
                              account.status.label,
                              tone: account.status == AccountStatus.active
                                  ? BadgeTone.positive
                                  : BadgeTone.critical,
                            ),
                            if (!account.emailVerified)
                              const StatusBadge(
                                'Chờ xác minh',
                                tone: BadgeTone.attention,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.small),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _details(account),
                  ),
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              if (page.page > 1 || page.hasNext)
                Wrap(
                  spacing: AppSpacing.small,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: page.page > 1
                          ? () => _model.load(page.page - 1)
                          : null,
                      child: const Text('‹ Trang trước'),
                    ),
                    Text('Trang ${page.page}'),
                    OutlinedButton(
                      onPressed: page.hasNext
                          ? () => _model.load(page.page + 1)
                          : null,
                      child: const Text('Trang sau ›'),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class CreateInternalAccountScreen extends StatelessWidget {
  const CreateInternalAccountScreen({super.key, required this.accounts});
  final AccountActions accounts;

  @override
  Widget build(BuildContext context) {
    final role = accounts.provisionedRole;
    if (role == null) {
      return const StatusScreen(title: 'Bạn không có quyền tạo tài khoản.');
    }
    AppFailure? failure;
    return AccountEditorScreen(
      title: role == UserRole.manager
          ? 'Tạo tài khoản quản lý'
          : 'Tạo tài khoản nhân viên',
      subtitle: 'Tài khoản cần xác minh email và đổi mật khẩu ở lần đăng nhập đầu tiên.',
      onCreate: (input) async {
        final created = await accounts.create(input);
        failure = created.failure;
        if (created.data != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã tạo tài khoản. Hãy xác minh email.'),
            ),
          );
        }
        return created.data != null;
      },
      failure: () => failure,
    );
  }
}
