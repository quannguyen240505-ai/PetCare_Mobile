import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';

abstract interface class AccountRepository {
  Future<AccountPage> list(
    String token, {
    required int page,
    String? search,
    UserRole? role,
    AccountStatus? status,
  });
  Future<ManagedAccount> get(String token, String id);
  Future<ManagedAccount> create(String token, NewAccountInput input);
  Future<ManagedAccount> update(String token, String id, ProfileInput input);
  Future<ManagedAccount> setStatus(
    String token,
    String id,
    AccountStatus status,
  );
  Future<ManagedAccount> requirePasswordChange(String token, String id);
}

class ApiAccountRepository implements AccountRepository {
  const ApiAccountRepository(this._api);
  final ApiClient _api;

  @override
  Future<AccountPage> list(
    String token, {
    required int page,
    String? search,
    UserRole? role,
    AccountStatus? status,
  }) async {
    final response = await _api.request(
      'GET',
      '/api/accounts',
      accessToken: token,
      query: {
        'page': page.toString(),
        if (search != null && search.isNotEmpty) 'search': search,
        if (role != null) 'role': role.apiValue,
        if (status != null) 'status': status.apiValue,
      },
      decodeData: AccountPage.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<ManagedAccount> get(String token, String id) =>
      _account('GET', '/api/accounts/$id', token);

  @override
  Future<ManagedAccount> create(String token, NewAccountInput input) =>
      _account(
        'POST',
        '/api/accounts',
        token,
        body: input.toJson(),
        requestTimeout: ApiClient.accountEmailTimeout,
      );

  @override
  Future<ManagedAccount> update(String token, String id, ProfileInput input) =>
      _account('PUT', '/api/accounts/$id', token, body: input.toJson());

  @override
  Future<ManagedAccount> setStatus(
    String token,
    String id,
    AccountStatus status,
  ) => _account(
    'PUT',
    '/api/accounts/$id/status',
    token,
    body: {'status': status.apiValue},
  );

  @override
  Future<ManagedAccount> requirePasswordChange(String token, String id) =>
      _account('POST', '/api/accounts/$id/require-password-change', token);

  Future<ManagedAccount> _account(
    String method,
    String path,
    String token, {
    Map<String, Object?>? body,
    Duration? requestTimeout,
  }) async {
    final response = await _api.request(
      method,
      path,
      accessToken: token,
      body: body,
      requestTimeout: requestTimeout,
      decodeData: ManagedAccount.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }
}
