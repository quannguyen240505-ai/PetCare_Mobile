import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

class AccountDetailsViewModel extends ChangeNotifier {
  AccountDetailsViewModel(this._actions, this._id);

  final AccountActions _actions;
  final String _id;
  ManagedAccount? _account;
  AppFailure? _failure;
  bool _busy = false;
  bool _started = false;
  bool _changed = false;
  bool _disposed = false;

  ManagedAccount? get account => _account;
  AppFailure? get failure => _failure;
  bool get busy => !_started || _busy;
  bool get changed => _changed;
  bool get canEdit =>
      _actions.canManage &&
      _account != null &&
      _account!.identity.role != UserRole.admin;

  Future<bool> load() => _request(() => _actions.get(_id), changed: false);
  Future<bool> update(ProfileInput input) =>
      _request(() => _actions.update(_id, input));
  Future<bool> setStatus(AccountStatus status) =>
      _request(() => _actions.setStatus(_id, status));
  Future<bool> requirePasswordChange() =>
      _request(() => _actions.requirePasswordChange(_id));

  Future<bool> _request(
    Future<AuthenticatedResult<ManagedAccount>> Function() action, {
    bool changed = true,
  }) async {
    if (_busy || _disposed) return false;
    _started = true;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      final result = await action();
      _failure = result.failure;
      if (result.data == null || _disposed) return false;
      _account = result.data;
      _changed |= changed;
      return true;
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
