import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/features/auth/models/auth_models.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

abstract interface class AuthRepository {
  Future<LoginResult> login(
    String username,
    String password, {
    bool email = false,
  });
  Future<LoginResult> loginWithGoogle(String idToken);
  Future<void> register(NewAccountInput input);
  Future<void> resendVerification(String email, String password);
  Future<void> verifyEmail(String email, String password, String code);
  Future<void> forgotPassword(String email);
  Future<void> resetPassword(
    String email,
    String token,
    String password,
    String confirmation,
  );
  Future<void> changePassword(
    String accessToken, {
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  });
}

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<LoginResult> login(
    String username,
    String password, {
    bool email = false,
  }) async {
    final response = await _api.request(
      'POST',
      email ? '/api/auth/login/email' : '/api/auth/login',
      body: {
        email ? 'email' : 'username': username.trim(),
        'password': password,
      },
      decodeData: LoginResult.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<LoginResult> loginWithGoogle(String idToken) async {
    final response = await _api.request(
      'POST',
      '/api/auth/login/google',
      body: {'idToken': idToken},
      decodeData: LoginResult.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<void> forgotPassword(String email) =>
      _submit('/api/auth/forgot-password', {'email': email});

  @override
  Future<void> resetPassword(
    String email,
    String token,
    String password,
    String confirmation,
  ) => _submit('/api/auth/reset-password', {
    'email': email,
    'token': token,
    'newPassword': password,
    'confirmPassword': confirmation,
  });

  @override
  Future<void> register(NewAccountInput input) => _submit(
    '/api/auth/register',
    input.toJson(),
    requestTimeout: ApiClient.accountEmailTimeout,
  );

  @override
  Future<void> resendVerification(String email, String password) => _submit(
    '/api/auth/resend-verification',
    {'email': email, 'password': password},
    requestTimeout: ApiClient.accountEmailTimeout,
  );

  @override
  Future<void> verifyEmail(String email, String password, String code) =>
      _submit('/api/auth/verify-email', {
        'email': email,
        'password': password,
        'token': code,
      });

  Future<void> _submit(
    String path,
    Map<String, Object?> body, {
    Duration? requestTimeout,
  }) async {
    await _api.request<Object?>(
      'POST',
      path,
      body: body,
      requestTimeout: requestTimeout,
      decodeData: (data) => data,
    );
  }

  @override
  Future<void> changePassword(
    String accessToken, {
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _api.request<Object?>(
      'POST',
      '/api/auth/change-password',
      accessToken: accessToken,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
      decodeData: (data) => data,
    );
  }
}
