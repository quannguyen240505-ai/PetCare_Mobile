import 'package:petcare_mobile/shared/models/current_user.dart';
import 'package:petcare_mobile/shared/models/profile_input.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/accounts/models/account_models.dart';
import 'package:petcare_mobile/features/accounts/repositories/account_repository.dart';

class AccountActions {
  AccountActions(this._repository, this._session);
  final AccountRepository _repository;
  final SessionAccess _session;

  bool get canManage => _session.role == UserRole.admin;

  UserRole? get provisionedRole => switch (_session.role) {
    UserRole.admin => UserRole.manager,
    UserRole.manager => UserRole.staff,
    _ => null,
  };

  Future<AuthenticatedResult<AccountPage>> list(
    int page,
    String search,
    UserRole? role,
    AccountStatus? status,
  ) => _session.runAuthenticated(
    (token) => _repository.list(
      token,
      page: page,
      search: search,
      role: role,
      status: status,
    ),
  );

  Future<AuthenticatedResult<ManagedAccount>> get(String id) =>
      _session.runAuthenticated((token) => _repository.get(token, id));

  Future<AuthenticatedResult<ManagedAccount>> create(NewAccountInput input) =>
      _session.runAuthenticated((token) => _repository.create(token, input));

  Future<AuthenticatedResult<ManagedAccount>> update(
    String id,
    ProfileInput input,
  ) => _session.runAuthenticated(
    (token) => _repository.update(token, id, input),
  );

  Future<AuthenticatedResult<ManagedAccount>> setStatus(
    String id,
    AccountStatus status,
  ) => _session.runAuthenticated(
    (token) => _repository.setStatus(token, id, status),
  );

  Future<AuthenticatedResult<ManagedAccount>> requirePasswordChange(
    String id,
  ) => _session.runAuthenticated(
    (token) => _repository.requirePasswordChange(token, id),
  );
}
