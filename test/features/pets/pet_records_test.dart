import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_records.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';
import 'package:petcare_mobile/features/pets/services/pet_document_device.dart';
import 'package:petcare_mobile/features/pets/views/pet_records_screen.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

class _Customer implements SessionAccess {
  @override
  UserRole get role => UserRole.customer;

  @override
  Future<AuthenticatedResult<T>> runAuthenticated<T>(
    Future<T> Function(String) action,
  ) async {
    try {
      return (data: await action('qa-token'), failure: null);
    } on AppFailure catch (error) {
      return (data: null, failure: error);
    }
  }
}

class _Picker extends PetDocumentDevice {
  int picks = 0;
  @override
  Future<SelectedPetDocument?> pick() async => ++picks == 1
      ? SelectedPetDocument('qa.pdf', Uint8List.fromList([1, 2, 3]))
      : null;
}

http.Response _reply(Object? data, {int status = 200, String? code}) =>
    http.Response(
      jsonEncode({
        'success': status < 300,
        'message': 'QA',
        'data': data,
        'errorCode': code,
      }),
      status,
      headers: {'content-type': 'application/json'},
    );

final _file = {
  'id': 'file-id',
  'title': 'Chứng nhận QA',
  'kind': 'VaccinationCertificate',
  'fileName': 'qa.pdf',
  'contentType': 'application/pdf',
  'sizeBytes': 3,
  'uploadedAt': '2026-12-30T00:00:00Z',
  'version': 'AAAA',
};

void main() {
  testWidgets('loading, network retry and vaccination history', (tester) async {
    final first = Completer<http.Response>();
    var attempts = 0;
    final api = ApiClient(
      Uri.parse('https://petcare.example.test'),
      MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer qa-token');
        if (request.url.path.endsWith('documents')) {
          return ++attempts == 1 ? first.future : _reply([]);
        }
        return _reply([
          {
            'id': 'v1',
            'vaccineName': 'Vaccine QA',
            'administeredOn': '2026-04-02',
            'nextDueOn': '2027-04-02',
            'version': 'AAAA',
          },
        ]);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PetRecordsScreen(
          petId: 'pet-id',
          actions: PetRecordActions(PetRecordRepository(api), _Customer()),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    first.complete(_reply(null, status: 500, code: 'TEST_FAILURE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thử tải lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có giấy tờ'), findsOneWidget);
    await tester.tap(find.text('Tiêm phòng'));
    await tester.pumpAndSettle();
    expect(find.text('Vaccine QA'), findsOneWidget);
    expect(find.textContaining('Nhắc lại 02/04/2027'), findsOneWidget);
  });

  testWidgets(
    'cancel and failed upload keep the selected file and title for retry',
    (tester) async {
      var uploads = 0;
      final api = ApiClient(
        Uri.parse('https://petcare.example.test'),
        MockClient((request) async {
          if (request.method == 'POST') {
            expect(request.body, contains('qa.pdf'));
            expect(request.body, contains('QA Title'));
            return ++uploads == 1
                ? _reply(null, status: 503, code: 'HTTP_ERROR')
                : _reply(_file, status: 201);
          }
          return _reply(
            uploads == 2 && request.url.path.endsWith('documents')
                ? [_file]
                : [],
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: PetRecordsScreen(
            petId: 'pet-id',
            actions: PetRecordActions(PetRecordRepository(api), _Customer()),
            device: _Picker(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm giấy tờ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'QA Title');
      await tester.tap(find.text('Chọn tệp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi tệp đã chọn'));
      await tester.pumpAndSettle();
      expect(find.text('qa.pdf'), findsOneWidget);
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('qa.pdf'), findsOneWidget);
      expect(find.text('QA Title'), findsOneWidget);
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Chứng nhận QA'), findsOneWidget);
      expect(uploads, 2);
    },
  );

  test(
    'document download remains on the API origin and refuses redirect',
    () async {
      var calls = 0;
      final api = ApiClient(
        Uri.parse('https://petcare.example.test'),
        MockClient((request) async {
          calls++;
          expect(request.url.host, 'petcare.example.test');
          expect(request.headers['Authorization'], 'Bearer qa-token');
          expect(request.followRedirects, false);
          return http.Response(
            '',
            302,
            headers: {'location': 'https://external.example.test/file'},
          );
        }),
      );
      await expectLater(
        PetRecordRepository(api)
            .download('qa-token', 'pet-id', PetDocument.fromJson(_file)),
        throwsA(isA<AppFailure>()),
      );
      expect(calls, 1);
    },
  );
}
