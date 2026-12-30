import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile/app/app.dart';
import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:petcare_mobile/core/config/app_config.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/accounts/repositories/account_repository.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:petcare_mobile/features/auth/services/google_sign_in_provider.dart';
import 'package:petcare_mobile/features/profile/repositories/profile_repository.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(_AppRoot(baseUrl: AppConfig.apiBaseUrl()));
  } on FormatException {
    runApp(const PetCareApp());
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot({required this.baseUrl});
  final Uri baseUrl;

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  final _client = http.Client();
  late final AppDependencies _dependencies;

  @override
  void initState() {
    super.initState();
    final api = ApiClient(widget.baseUrl, _client);
    _dependencies = AppDependencies(
      authRepository: ApiAuthRepository(api),
      profileRepository: ApiProfileRepository(api),
      accountRepository: ApiAccountRepository(api),
      petRepository: ApiPetRepository(api),
      petRecordRepository: PetRecordRepository(api),
      store: SecureSessionStore(const FlutterSecureStorage(), widget.baseUrl),
      googleIdToken: googleSignInFor(widget.baseUrl),
    );
    unawaited(_dependencies.session.restore());
  }

  @override
  void dispose() {
    _dependencies.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PetCareApp(dependencies: _dependencies);
}
