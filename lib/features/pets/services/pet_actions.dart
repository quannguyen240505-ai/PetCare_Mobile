import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

class PetActions {
  const PetActions(this._repository, this._session);
  final PetRepository _repository;
  final SessionAccess _session;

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
}
