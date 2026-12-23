import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

class AccountListViewModel extends ChangeNotifier {
  AccountListViewModel(this._actions);

  final AccountActions _actions;
  AccountPage? _page;
  UserRole? _role;
  AccountStatus? _status;
  AppFailure? _failure;
  String _search = '';
  int _requestedPage = 1;
  bool _busy = false;
  bool _started = false;
  bool _disposed = false;

  AccountPage? get page => _page;
  UserRole? get role => _role;
  AccountStatus? get status => _status;
  AppFailure? get failure => _failure;
  bool get busy => !_started || _busy;

  Future<void> refresh() => load(_requestedPage);

  Future<void> search(
    String query,
    UserRole? role,
    AccountStatus? status,
  ) async {
    if (_busy || _disposed) return;
    _search = query.trim();
    _role = role;
    _status = status;
    await load(1);
  }

  Future<void> load(int page) async {
    if (_busy || _disposed) return;
    _started = true;
    _busy = true;
    _failure = null;
    _requestedPage = page;
    notifyListeners();
    try {
      final result = await _actions.list(page, _search, _role, _status);
      _page = result.data;
      _failure = result.failure;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
