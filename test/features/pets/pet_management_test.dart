import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile/app/app.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_client.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_repository.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';
import 'package:petcare_mobile/features/pets/view_models/pet_list_view_model.dart';
import 'package:petcare_mobile/features/pets/views/pet_list_screen.dart';
import 'package:petcare_mobile/features/pets/views/pet_editor_screen.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

import '../../support/auth_fixture.dart';

const _id = '11111111-1111-1111-1111-111111111111';
const _owner = '22222222-2222-2222-2222-222222222222';

Map<String, Object?> _petJson({String name = 'Luna'}) => {
  'id': _id,
  'ownerUserId': _owner,
  'name': name,
  'species': 'Dog',
  'breed': 'Mixed',
  'sex': null,
  'dateOfBirth': null,
  'estimatedAgeMonths': 18,
  'weightKg': 7.25,
  'photoUrl': null,
  'color': null,
  'identifyingMarks': null,
  'microchipNumber': null,
  'isNeutered': null,
  'dietaryRequirements': 'No chicken',
  'allergies': null,
  'vaccinationNotes': null,
  'documentUrl': null,
  'healthNotes': null,
  'behaviorNotes': null,
  'medications': null,
  'parasitePrevention': null,
  'veterinaryContact': null,
  'careInstructions': null,
  'createdAt': '2026-12-30T00:00:00Z',
  'updatedAt': '2026-12-30T00:00:00Z',
};

http.Response _ok(Object? data, {int status = 200}) => http.Response(
  jsonEncode({'success': true, 'message': 'OK', 'data': data}),
  status,
  headers: {'content-type': 'application/json'},
);

class _Session implements SessionAccess {
  @override
  UserRole? get role => UserRole.customer;

  @override
  Future<AuthenticatedResult<T>> runAuthenticated<T>(
    Future<T> Function(String accessToken) action,
  ) async {
    try {
      return (data: await action('pet-token'), failure: null);
    } on AppFailure catch (error) {
      return (data: null, failure: error);
    }
  }
}

class _FakePets implements PetRepository {
  final items = <Pet>[];
  PetInput? lastInput;
  @override
  Future<List<Pet>> list(String token) async => List.of(items);
  @override
  Future<Pet> get(String token, String id) async =>
      items.singleWhere((pet) => pet.id == id);
  @override
  Future<Pet> create(String token, PetInput input) async {
    lastInput = input;
    final pet = Pet.fromJson({..._petJson(), ...input.toJson()});
    items.add(pet);
    return pet;
  }

  @override
  Future<Pet> update(String token, String id, PetInput input) async {
    lastInput = input;
    final pet = Pet.fromJson({..._petJson(), ...input.toJson()});
    items[items.indexWhere((item) => item.id == id)] = pet;
    return pet;
  }

  @override
  Future<void> delete(String token, String id) async {
    items.removeWhere((pet) => pet.id == id);
  }
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _age(WidgetTester tester, String label) async {
  await _tapVisible(tester, find.byKey(const ValueKey('pet-age-mode')));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens the date picker for a stored birth date before 1980', (
    tester,
  ) async {
    final repo = _FakePets()
      ..items.add(Pet.fromJson({..._petJson(), 'dateOfBirth': '1979-12-01'}));
    await tester.pumpWidget(
      MaterialApp(home: PetListScreen(actions: PetActions(repo, _Session()))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luna'));
    await tester.pumpAndSettle();
    final field = find.text('01/12/1979');
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'age modes validate selection and clear inactive values on save',
    (tester) async {
      final repo = _FakePets()
        ..items.add(
          Pet.fromJson({
            ..._petJson(),
            'dateOfBirth': '2024-03-09',
            'estimatedAgeMonths': null,
          }),
        );
      await tester.pumpWidget(
        MaterialApp(home: PetListScreen(actions: PetActions(repo, _Session()))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luna'));
      await tester.pumpAndSettle();
      expect(find.text('09/03/2024'), findsOneWidget);
      await _age(tester, 'Biết tuổi ước lượng');
      expect(find.text('09/03/2024'), findsNothing);
      final ageInput = find.widgetWithText(
        TextFormField,
        'Tuổi ước lượng (tháng) *',
      );
      await tester.ensureVisible(ageInput);
      await tester.enterText(ageInput, '2');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Lưu hồ sơ'));
      expect(repo.lastInput!.estimatedAgeMonths, 2);
      expect(repo.lastInput!.dateOfBirth, isNull);
      await tester.tap(find.text('Luna'));
      await tester.pumpAndSettle();
      await _age(tester, 'Biết ngày sinh');
      await _tapVisible(tester, find.text('Lưu hồ sơ'));
      expect(find.text('Chọn ngày sinh'), findsWidgets);
      expect(repo.lastInput!.estimatedAgeMonths, 2);
      await _age(tester, 'Chưa rõ độ tuổi');
      await _tapVisible(tester, find.text('Lưu hồ sơ'));
      expect(repo.lastInput!.estimatedAgeMonths, isNull);
      expect(repo.lastInput!.dateOfBirth, isNull);
    },
  );

  testWidgets(
    'small form supports species search, keyboard, large text and gram precision',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final repo = _FakePets();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.7)),
            child: child!,
          ),
          home: PetEditorScreen(actions: PetActions(repo, _Session())),
        ),
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Chọn loài'));
      final search = find.widgetWithText(TextField, 'Tìm loài');
      tester.view.viewInsets = const FakeViewPadding(bottom: 245);
      await tester.enterText(search, 'rua');
      await tester.pumpAndSettle();
      expect(find.text('Rùa'), findsOneWidget);
      expect(find.text('Chó'), findsNothing);
      await tester.enterText(search, 'nhim kieng');
      await tester.pumpAndSettle();
      expect(find.textContaining('Không tìm thấy loài'), findsOneWidget);
      await _tapVisible(tester, find.text('Loài khác'));
      final lengths = <String, String>{
        'Tên thú cưng *': List.filled(95, 'a').join(),
        'Tên loài khác *': List.filled(79, 'b').join(),
        'Giống': List.filled(100, 'g').join(),
        'Cân nặng (kg)': '0,005',
        'Màu sắc': List.filled(100, 'm').join(),
        'Dấu hiệu nhận dạng': List.filled(490, 'd').join(),
        'Mã microchip': List.filled(90, '1').join(),
        'Chế độ ăn': List.filled(990, 'a').join(),
        'Dị ứng': List.filled(990, 'u').join(),
        'Thông tin tiêm phòng': List.filled(1900, 't').join(),
        'Lưu ý sức khỏe': List.filled(1900, 'c').join(),
        'Hành vi': List.filled(990, 'h').join(),
        'Thuốc đang dùng': List.filled(990, 't').join(),
        'Tẩy giun / phòng ký sinh': List.filled(990, 'p').join(),
        'Phòng khám liên hệ': List.filled(490, 'k').join(),
        'Hướng dẫn chăm sóc': List.filled(1900, 's').join(),
        'Đường dẫn ảnh HTTPS':
            'https://example.test/${List.filled(460, 'a').join()}',
        'Đường dẫn giấy tờ HTTPS':
            'https://example.test/${List.filled(460, 'd').join()}',
      };
      for (final entry in lengths.entries) {
        final field = find.widgetWithText(TextFormField, entry.key);
        await tester.ensureVisible(field);
        await tester.enterText(field, entry.value);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: entry.key);
      }
      tester.view.resetViewInsets();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Lưu hồ sơ'));
      expect(repo.lastInput!.species, 'Other');
      expect(repo.lastInput!.customSpecies, lengths['Tên loài khác *']);
      expect(repo.lastInput!.weightKg, 0.005);
    },
  );

  test('pet repository uses Bearer and CRUD contract', () async {
    final seen = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer pet-token');
      seen.add('${request.method} ${request.url.path}');
      if (request.method == 'POST' || request.method == 'PUT') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['name'], 'Luna');
        expect(body['species'], 'Dog');
        expect(body['weightKg'], 7.25);
      }
      return _ok(switch (request.method) {
        'GET' when request.url.path == '/api/pets' => [_petJson()],
        'DELETE' => null,
        _ => _petJson(),
      }, status: request.method == 'POST' ? 201 : 200);
    });
    final repo = ApiPetRepository(
      ApiClient(Uri.parse('https://example.test'), client),
    );
    final input = PetInput(name: ' Luna ', species: 'Dog', weightKg: 7.25);
    expect((await repo.list('pet-token')).single.name, 'Luna');
    expect((await repo.get('pet-token', _id)).ownerUserId, _owner);
    expect((await repo.create('pet-token', input)).id, _id);
    expect((await repo.update('pet-token', _id, input)).name, 'Luna');
    await repo.delete('pet-token', _id);
    expect(seen, [
      'GET /api/pets',
      'GET /api/pets/$_id',
      'POST /api/pets',
      'PUT /api/pets/$_id',
      'DELETE /api/pets/$_id',
    ]);
    client.close();
  });

  test('list model keeps retryable failure and then shows data', () async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'fail',
            'errorCode': 'HTTP_ERROR',
          }),
          500,
        );
      }
      return _ok([_petJson()]);
    });
    final model = PetListViewModel(
      PetActions(
        ApiPetRepository(ApiClient(Uri.parse('https://example.test'), client)),
        _Session(),
      ),
    );
    await model.load();
    expect(model.failure, isNotNull);
    fail = false;
    await model.load();
    expect(model.failure, isNull);
    expect(model.pets?.single.name, 'Luna');
    model.dispose();
    client.close();
  });

  testWidgets('customer creates, edits and deletes a pet from the list', (
    tester,
  ) async {
    final repo = _FakePets();
    await tester.pumpWidget(
      MaterialApp(home: PetListScreen(actions: PetActions(repo, _Session()))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có thú cưng'), findsOneWidget);
    await tester.tap(find.text('Thêm thú cưng'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên thú cưng *'),
      'Luna',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Chọn loài'));
    await _tapVisible(tester, find.text('Chó'));
    final editorScroll = find.ancestor(
      of: find.text('Lưu hồ sơ'),
      matching: find.byType(Scrollable),
    );
    final scrollState = tester.state<ScrollableState>(editorScroll);
    scrollState.position.jumpTo(scrollState.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    expect(repo.items.single.name, 'Luna');
    expect(find.text('Luna'), findsOneWidget);

    await tester.tap(find.text('Luna'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên thú cưng *'),
      'Milo',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final editScroll = tester.state<ScrollableState>(
      find.ancestor(
        of: find.text('Lưu hồ sơ'),
        matching: find.byType(Scrollable),
      ),
    );
    editScroll.position.jumpTo(editScroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    expect(repo.items.single.name, 'Milo');
    await tester.tap(find.text('Milo'));
    await tester.pumpAndSettle();
    final deleteScroll = tester.state<ScrollableState>(
      find.ancestor(
        of: find.text('Xóa hồ sơ').last,
        matching: find.byType(Scrollable),
      ),
    );
    deleteScroll.position.jumpTo(deleteScroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa hồ sơ'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa hồ sơ'));
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(find.text('Chưa có thú cưng'), findsOneWidget);
  });

  for (final role in ['Customer', 'Staff', 'Manager', 'Admin']) {
    testWidgets('pet route visibility for $role', (tester) async {
      final store = MemorySessionStore()
        ..value = StoredSession(
          testToken,
          testNow.add(const Duration(hours: 1)),
        );
      final dependencies = testDependencies(
        testApi((_) async => profileResponse(role: role)),
        store,
        now: () => testNow,
        petRepository: _FakePets(),
      );
      await dependencies.session.restore();
      await tester.pumpWidget(PetCareApp(dependencies: dependencies));
      await tester.pumpAndSettle();
      if (role == 'Customer') {
        await tester.tap(find.text('Thú cưng của tôi'));
        await tester.pumpAndSettle();
        expect(find.text('Chưa có thú cưng'), findsOneWidget);
      } else {
        expect(find.text('Thú cưng của tôi'), findsNothing);
      }
      dependencies.dispose();
    });
  }
}
