import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/core/session/session_manager.dart';
import 'package:petcare_mobile/features/profile/repositories/profile_repository.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repository, this._session);

  final ProfileRepository _repository;
  final SessionManager _session;
  bool _busy = false;
  bool _disposed = false;
  AppFailure? _failure;

  CurrentUser? get user => _session.user;
  bool get busy => _busy;
  AppFailure? get failure => _failure;

  Future<void> refresh() async {
    await _run(_session.refreshUser);
  }

  Future<bool> update(ProfileInput input) => _run(
    () =>
        _session.updateUser((token) => _repository.updateProfile(token, input)),
  );

  Future<bool> _run(
    Future<AuthenticatedResult<CurrentUser>> Function() action,
  ) async {
    if (_busy || _disposed) return false;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      final result = await action();
      _failure = result.failure;
      return !_disposed && result.data != null;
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
