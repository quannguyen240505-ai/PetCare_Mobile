import 'dart:typed_data';

import 'package:http/http.dart' as http;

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

abstract interface class PetPhotoRepository {
  Future<Pet> uploadPhoto(
    String token,
    String id,
    Uint8List bytes,
    String filename,
  );

  Future<Uint8List> readPhoto(String token, String id);

  Future<Pet> deletePhoto(String token, String id);
}

class ApiPetRepository implements PetRepository, PetPhotoRepository {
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

  @override
  Future<Pet> uploadPhoto(
    String token,
    String id,
    Uint8List bytes,
    String filename,
  ) async {
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const AppFailure('INVALID_PET_PHOTO_SIZE');
    }

    final response = await _api.request(
      'POST',
      '/api/pets/$id/photo',
      accessToken: token,
      file: http.MultipartFile.fromBytes('file', bytes, filename: filename),
      requestTimeout: const Duration(seconds: 60),
      decodeData: Pet.fromJson,
    );

    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  @override
  Future<Uint8List> readPhoto(String token, String id) =>
      _api.downloadImage('/api/pets/$id/photo', accessToken: token);

  @override
  Future<Pet> deletePhoto(String token, String id) async {
    final response = await _api.request(
      'DELETE',
      '/api/pets/$id/photo',
      accessToken: token,
      decodeData: Pet.fromJson,
    );

    return response.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }
}
