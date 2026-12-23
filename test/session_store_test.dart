import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';

import 'support/auth_fixture.dart';

void main() {
  final api = Uri.parse('https://petcare.example.test');
  const platformStorage = FlutterSecureStorage();

  test(
    'secure store round-trips token and expiry per API environment',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final store = SecureSessionStore(platformStorage, api);
      final other = SecureSessionStore(
        platformStorage,
        Uri.parse('https://other.example.test'),
      );
      final expiresAt = testNow.add(const Duration(hours: 1));
      expect(await store.read(), isNull);
      await store.write(StoredSession(testToken, expiresAt));
      final reopened = SecureSessionStore(platformStorage, api);
      final restored = await reopened.read();
      expect(restored?.accessToken, testToken);
      expect(restored?.expiresAt, expiresAt);
      expect(await other.read(), isNull);
      await reopened.clear();
      expect(await store.read(), isNull);
    },
  );

  test('secure store clears invalid persisted data', () async {
    FlutterSecureStorage.setMockInitialValues({
      'petcare.session.v1:$api': 'broken',
    });
    final store = SecureSessionStore(platformStorage, api);
    expect(await store.read(), isNull);
    expect(await platformStorage.readAll(), isEmpty);
  });
}
