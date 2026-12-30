import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';

abstract interface class PetRepository {
  Future<List<Pet>> list(String token);
  Future<Pet> get(String token, String id);
  Future<Pet> create(String token, PetInput input);
  Future<Pet> update(String token, String id, PetInput input);
  Future<void> delete(String token, String id);
}

class ApiPetRepository implements PetRepository {
  const ApiPetRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Pet>> list(String token) async {
    final response = await _api.request(
      'GET',
      '/api/pets',
      accessToken: token,
      decodeData: (data) => (data as List<dynamic>).map(Pet.fromJson).toList(),
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<Pet> get(String token, String id) => _read('GET', token, id);

  @override
  Future<Pet> create(String token, PetInput input) =>
      _read('POST', token, null, input);

  @override
  Future<Pet> update(String token, String id, PetInput input) =>
      _read('PUT', token, id, input);

  Future<Pet> _read(
    String method,
    String token,
    String? id, [
    PetInput? input,
  ]) async {
    final response = await _api.request(
      method,
      id == null ? '/api/pets' : '/api/pets/$id',
      accessToken: token,
      body: input?.toJson(),
      decodeData: Pet.fromJson,
    );
    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<void> delete(String token, String id) async {
    await _api.request(
      'DELETE',
      '/api/pets/$id',
      accessToken: token,
      decodeData: (_) => null,
    );
  }
}
