import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

typedef AuthenticatedResult<T> = ({T? data, AppFailure? failure});

abstract interface class SessionAccess {
  UserRole? get role;

  Future<AuthenticatedResult<T>> runAuthenticated<T>(
    Future<T> Function(String accessToken) action,
  );
}
