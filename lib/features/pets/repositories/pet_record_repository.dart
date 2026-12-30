import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_records.dart';

class PetRecordRepository {
  const PetRecordRepository(this._api);
  final ApiClient _api;

  Future<PetRecords> load(String token, String pet) async {
    final docs = await _list(token, '$pet/documents', PetDocument.fromJson);
    final vaccines = await _list(
      token,
      '$pet/vaccinations',
      Vaccination.fromJson,
    );
    return (documents: docs, vaccinations: vaccines);
  }

  Future<List<T>> _list<T>(
    String token,
    String path,
    T Function(Object?) decode,
  ) async {
    final result = await _api.request(
      'GET',
      '/api/pets/$path',
      accessToken: token,
      decodeData: (value) => (value as List).map(decode).toList(),
    );
    return result.data ?? (throw const AppFailure('INVALID_RESPONSE'));
  }

  Future<bool> document(
    String token,
    String pet,
    Map<String, String> metadata, {
    PetDocument? previous,
    SelectedPetDocument? file,
  }) async {
    final root = '/api/pets/$pet/documents';
    if (previous == null) {
      await _api.request(
        'POST',
        root,
        accessToken: token,
        decodeData: PetDocument.fromJson,
        formFields: metadata,
        file: _multipart(file!),
        requestTimeout: const Duration(seconds: 60),
      );
    } else {
      await _api.request(
        'PUT',
        '$root/${previous.id}',
        accessToken: token,
        decodeData: PetDocument.fromJson,
        body: metadata,
        recordVersion: previous.version,
      );
    }
    return true;
  }

  Future<bool> replace(
    String token,
    String pet,
    PetDocument document,
    SelectedPetDocument file,
  ) async {
    await _api.request(
      'PUT',
      '/api/pets/$pet/documents/${document.id}/content',
      accessToken: token,
      decodeData: PetDocument.fromJson,
      recordVersion: document.version,
      file: _multipart(file),
      requestTimeout: const Duration(seconds: 60),
    );
    return true;
  }

  http.MultipartFile _multipart(SelectedPetDocument file) =>
      http.MultipartFile.fromBytes('file', file.bytes, filename: file.name);

  Future<bool> vaccination(
    String token,
    String pet,
    Map<String, Object?> body,
    Vaccination? previous,
  ) async {
    final root = '/api/pets/$pet/vaccinations';
    await _api.request(
      previous == null ? 'POST' : 'PUT',
      previous == null ? root : '$root/${previous.id}',
      accessToken: token,
      decodeData: Vaccination.fromJson,
      body: body,
      recordVersion: previous?.version,
    );
    return true;
  }

  Future<bool> delete(
    String token,
    String pet,
    String resource,
    String id,
    String version,
  ) async {
    await _api.request(
      'DELETE',
      '/api/pets/$pet/$resource/$id',
      accessToken: token,
      recordVersion: version,
      decodeData: (_) => null,
    );
    return true;
  }

  Future<Uint8List> download(String token, String pet, PetDocument document) =>
      _api.downloadDocument(
        '/api/pets/$pet/documents/${document.id}/content',
        accessToken: token,
        contentType: document.contentType,
      );
}

class PetRecordActions {
  const PetRecordActions(this.repo, this.session);
  final PetRecordRepository repo;
  final SessionAccess session;

  Future<AuthenticatedResult<T>> run<T>(
    Future<T> Function(PetRecordRepository, String) action,
  ) => session.runAuthenticated((token) => action(repo, token));
}
