import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';

abstract interface class ProfileRepository {
  Future<CurrentUser> getCurrentUser(String accessToken);
  Future<CurrentUser> updateProfile(String accessToken, ProfileInput input);
}

class ApiProfileRepository implements ProfileRepository {
  const ApiProfileRepository(this._api);
  final ApiClient _api;

  @override
  Future<CurrentUser> getCurrentUser(String accessToken) async {
    final response = await _api.request(
      'GET',
      '/api/users/me',
      accessToken: accessToken,
      decodeData: CurrentUser.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<CurrentUser> updateProfile(
    String accessToken,
    ProfileInput input,
  ) async {
    final response = await _api.request(
      'PUT',
      '/api/users/me',
      accessToken: accessToken,
      body: input.toJson(),
      decodeData: CurrentUser.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }
}
