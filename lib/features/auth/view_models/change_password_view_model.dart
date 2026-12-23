import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_manager.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';

class ChangePasswordViewModel extends ChangeNotifier {
  ChangePasswordViewModel(this._repository, this._session);

  final AuthRepository _repository;
  final SessionManager _session;
  bool _busy = false;
  bool _disposed = false;
  AppFailure? _failure;
  bool get busy => _busy;
  AppFailure? get failure => _failure;

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (_busy || _disposed) return;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      _failure = await _session.endAfterPasswordChange(
        (token) => _repository.changePassword(
          token,
          currentPassword: currentPassword,
          newPassword: newPassword,
          confirmPassword: confirmPassword,
        ),
      );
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
