import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';

void main() {
  const token = 'qa-test-token';
  const petId = 'test-pet-id';

  ApiPetRepository repository(MockClient client) {
    return ApiPetRepository(
      ApiClient(Uri.parse('https://example.test'), client),
    );
  }

  test('Photo download uses JWT and correct endpoint', () async {
    final bytes = Uint8List.fromList([
      82,
      73,
      70,
      70,
      4,
      0,
      0,
      0,
      87,
      69,
      66,
      80,
    ]);

    final repo = repository(
      MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/pets/$petId/photo');
        expect(request.headers['authorization'], 'Bearer $token');
        expect(request.headers['accept'], 'image/webp');
        expect(request.followRedirects, isFalse);

        return http.Response.bytes(
          bytes,
          200,
          headers: {'content-type': 'image/webp'},
        );
      }),
    );

    expect(await repo.readPhoto(token, petId), bytes);
  });

  test('Photo download rejects unauthorized request', () async {
    final repo = repository(
      MockClient((_) async {
        return http.Response('', 401);
      }),
    );

    await expectLater(
      repo.readPhoto(token, petId),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.invalidSession,
          'invalidSession',
          true,
        ),
      ),
    );
  });

  test('Photo download rejects missing photo', () async {
    final repo = repository(
      MockClient((_) async {
        return http.Response('', 404);
      }),
    );

    await expectLater(
      repo.readPhoto(token, petId),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'PET_PHOTO_NOT_FOUND'),
      ),
    );
  });

  test('Photo download rejects wrong content type', () async {
    final repo = repository(
      MockClient((_) async {
        return http.Response(
          'not an image',
          200,
          headers: {'content-type': 'text/html'},
        );
      }),
    );

    await expectLater(repo.readPhoto(token, petId), throwsA(isA<AppFailure>()));
  });

  test('Photo download rejects oversized response', () async {
    final repo = repository(
      MockClient((_) async {
        return http.Response.bytes(
          Uint8List(5 * 1024 * 1024 + 1),
          200,
          headers: {'content-type': 'image/webp'},
        );
      }),
    );

    await expectLater(repo.readPhoto(token, petId), throwsA(isA<AppFailure>()));
  });

  test('Empty upload rejected before network request', () async {
    final repo = repository(
      MockClient((_) async {
        fail('Network must not be called');
      }),
    );

    await expectLater(
      repo.uploadPhoto(token, petId, Uint8List(0), 'pet.jpg'),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.code,
          'code',
          'INVALID_PET_PHOTO_SIZE',
        ),
      ),
    );
  });

  test('Oversized upload rejected before network request', () async {
    final repo = repository(
      MockClient((_) async {
        fail('Network must not be called');
      }),
    );

    await expectLater(
      repo.uploadPhoto(token, petId, Uint8List(5 * 1024 * 1024 + 1), 'pet.jpg'),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.code,
          'code',
          'INVALID_PET_PHOTO_SIZE',
        ),
      ),
    );
  });

  test('Photo upload uses multipart and bearer token', () async {
    final repo = repository(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/pets/$petId/photo');
        expect(request.headers['authorization'], 'Bearer $token');
        expect(request.followRedirects, isFalse);

        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data;'),
        );

        expect(request.body, contains('name="file"'));
        expect(request.body, contains('filename="pet.jpg"'));

        return http.Response(
          '{"success":false,"errorCode":"INVALID_PET_PHOTO"}',
          400,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await expectLater(
      repo.uploadPhoto(token, petId, Uint8List.fromList([1, 2, 3]), 'pet.jpg'),
      throwsA(isA<AppFailure>()),
    );
  });
}
