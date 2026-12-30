import 'package:petcare_mobile/core/session/session_manager.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/accounts/repositories/account_repository.dart';
import 'package:petcare_mobile/features/accounts/services/account_actions.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:petcare_mobile/features/auth/view_models/auth_view_model.dart';
import 'package:petcare_mobile/features/auth/view_models/change_password_view_model.dart';
import 'package:petcare_mobile/features/profile/repositories/profile_repository.dart';
import 'package:petcare_mobile/features/profile/view_models/profile_view_model.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';

class AppDependencies {
  AppDependencies({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required AccountRepository accountRepository,
    PetRepository? petRepository,
    PetRecordRepository? petRecordRepository,
    required SessionStore store,
    DateTime Function()? now,
    Future<String?> Function()? googleIdToken,
  }) : _authRepository = authRepository,
       _profileRepository = profileRepository,
       session = SessionManager(
         store,
         profileRepository.getCurrentUser,
         now: now,
       ) {
    auth = AuthViewModel(authRepository, session, googleIdToken);
    accounts = AccountActions(accountRepository, session);
    pets = petRepository == null
        ? null
        : PetActions(
            petRepository,
            session,
            records: petRecordRepository == null
                ? null
                : PetRecordActions(petRecordRepository, session),
          );
  }

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;
  final SessionManager session;
  late final AuthViewModel auth;
  late final AccountActions accounts;
  late final PetActions? pets;

  ChangePasswordViewModel createPassword() =>
      ChangePasswordViewModel(_authRepository, session);
  ProfileViewModel createProfile() =>
      ProfileViewModel(_profileRepository, session);

  void dispose() {
    auth.dispose();
    session.dispose();
  }
}
