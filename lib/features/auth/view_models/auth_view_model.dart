import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_manager.dart';
import 'package:petcare_mobile/features/auth/models/auth_models.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository, this._session, [this._googleIdToken]);

  final AuthRepository _repository;
  final SessionManager _session;
  final Future<String?> Function()? _googleIdToken;
  bool _busy = false;
  bool _disposed = false;
  AppFailure? _failure;
  AppFailure? _notice;

  bool get busy => _busy;
  bool get canUseGoogle => _googleIdToken != null;
  AppFailure? get failure => _failure;
  AppFailure? get notice => _notice ?? _session.notice;

  Future<void> login(String username, String password, {bool email = false}) =>
      _login(() => _repository.login(username, password, email: email));

  Future<void> loginWithGoogle() => _login(() async {
    final token = await _googleIdToken?.call();
    return token == null ? null : _repository.loginWithGoogle(token);
  });

  Future<void> _login(Future<LoginResult?> Function() authenticate) async {
    await _run(() async {
      _notice = null;
      await _session.open(() async {
        final result = await authenticate();
        return result == null
            ? null
            : (
                token: result.accessToken,
                expiresIn: result.expiresIn,
                userId: result.user.id,
              );
      });
    });
  }

  Future<bool> register(NewAccountInput input) =>
      _run(() => _repository.register(input));

  Future<bool> resendVerification(String email, String password) =>
      _run(() => _repository.resendVerification(email, password));

  Future<bool> verifyEmail(String email, String password, String code) =>
      _run(() => _repository.verifyEmail(email, password, code));

  Future<bool> forgotPassword(String email) =>
      _run(() => _repository.forgotPassword(email));

  Future<bool> resetPassword(
    String email,
    String token,
    String password,
    String confirmation,
  ) => _run(() async {
    await _repository.resetPassword(email, token, password, confirmation);
    _notice = const AppFailure('PASSWORD_RESET');
  });

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy || _disposed || !_session.canAuthenticate) return false;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      await action();
      return !_disposed;
    } on AppFailure catch (error) {
      _failure = error;
      return false;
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
