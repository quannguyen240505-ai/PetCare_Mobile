import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:petcare_mobile/features/accounts/repositories/account_repository.dart';
import 'package:petcare_mobile/features/profile/repositories/profile_repository.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/auth/repositories/auth_repository.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';

const testToken = 'fixture-token';
final testNow = DateTime.utc(2026, 1, 1);

class MemorySessionStore implements SessionStore {
  StoredSession? value;
  int clears = 0;
  bool failClear = false;

  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async {
    clears++;
    if (failClear) throw const AppFailure('STORAGE');
    value = null;
  }
}

Map<String, Object?> userJson({
  String role = 'Customer',
  bool mustChange = false,
}) => {
  'id': '00000000-0000-0000-0000-000000000001',
  'username': 'pet_user',
  'fullName': 'An Nguyễn',
  'role': role,
  'mustChangePassword': mustChange,
};

http.Response envelope({
  Object? data,
  int status = 200,
  String? code,
  Map<String, List<String>>? errors,
}) => http.Response(
  jsonEncode({
    'success': code == null,
    'message': code == null ? 'Success' : 'Request failed.',
    'data': data,
    'errorCode': code,
    'errors': errors,
    'traceId': code == null ? null : 'trace-fixture',
  }),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

http.Response loginResponse({
  String role = 'Customer',
  bool mustChange = false,
  int expiresIn = 3600,
}) => envelope(
  data: {
    'accessToken': testToken,
    'tokenType': 'Bearer',
    'expiresIn': expiresIn,
    'user': userJson(role: role, mustChange: mustChange),
  },
);

http.Response profileResponse({
  String role = 'Customer',
  bool mustChange = false,
  String status = 'Active',
  bool verified = true,
}) => envelope(
  data: {
    ...userJson(role: role, mustChange: mustChange),
    'email': 'pet@example.test',
    'phoneNumber': '0000000000',
    'address': null,
    'avatarUrl': null,
    'status': status,
    'emailVerifiedAt': verified ? '2025-12-01T12:00:00Z' : null,
  },
);

ApiClient testApi(MockClientHandler handler) =>
    ApiClient(Uri.parse('https://petcare.example.test'), MockClient(handler));

AuthRepository repository(MockClientHandler handler) =>
    ApiAuthRepository(testApi(handler));

AppDependencies testDependencies(
  ApiClient api,
  SessionStore store, {
  DateTime Function()? now,
  Future<String?> Function()? googleIdToken,
  AccountRepository? accountRepository,
  PetRepository? petRepository,
}) => AppDependencies(
  authRepository: ApiAuthRepository(api),
  profileRepository: ApiProfileRepository(api),
  accountRepository: accountRepository ?? ApiAccountRepository(api),
  petRepository: petRepository,
  store: store,
  now: now,
  googleIdToken: googleIdToken,
);
