import 'dart:typed_data';

import 'package:petcare_mobile/core/errors/app_failure.dart';

import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

class PetActions {
  const PetActions(this._repository, this._session, {this.records});
  final PetRepository _repository;
  final SessionAccess _session;
  final PetRecordActions? records;

  bool get canManage => _session.role == UserRole.customer;

  Future<AuthenticatedResult<List<Pet>>> list() =>
      _session.runAuthenticated(_repository.list);
  Future<AuthenticatedResult<Pet>> get(String id) =>
      _session.runAuthenticated((token) => _repository.get(token, id));
  Future<AuthenticatedResult<Pet>> create(PetInput input) =>
      _session.runAuthenticated((token) => _repository.create(token, input));
  Future<AuthenticatedResult<Pet>> update(String id, PetInput input) => _session
      .runAuthenticated((token) => _repository.update(token, id, input));
  Future<AuthenticatedResult<bool>> delete(String id) =>
      _session.runAuthenticated((token) async {
        await _repository.delete(token, id);
        return true;
      });

  bool get supportsPhotos => _repository is PetPhotoRepository;

  PetPhotoRepository get _photos {
    final repository = _repository;
    if (repository is PetPhotoRepository) {
      return repository as PetPhotoRepository;
    }
    throw const AppFailure('INVALID_RESPONSE');
  }

  Future<AuthenticatedResult<Pet>> uploadPhoto(
    String id,
    Uint8List bytes,
    String filename,
  ) => _session.runAuthenticated(
    (token) => _photos.uploadPhoto(token, id, bytes, filename),
  );

  Future<AuthenticatedResult<Uint8List>> readPhoto(String id) =>
      _session.runAuthenticated((token) => _photos.readPhoto(token, id));

  Future<AuthenticatedResult<Pet>> deletePhoto(String id) =>
      _session.runAuthenticated((token) => _photos.deletePhoto(token, id));
}
