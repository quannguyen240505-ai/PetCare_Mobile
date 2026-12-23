import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/features/accounts/view_models/account_list_view_model.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

import '../../support/auth_fixture.dart';

void main() {
  test('filters, paging and retry reuse the applied query', () async {
    final queries = <Map<String, String>>[];
    final pending = Completer<http.Response>();
    final dependencies = testDependencies(
      testApi((request) async {
        if (request.url.path == '/api/users/me') {
          return profileResponse(role: 'Admin');
        }
        queries.add(request.url.queryParameters);
        if (queries.length == 1) return pending.future;
        if (queries.length == 2) {
          return envelope(status: 503, code: 'SERVICE_UNAVAILABLE');
        }
        return envelope(
          data: {'items': [], 'page': 2, 'pageSize': 20, 'total': 21},
        );
      }),
      MemorySessionStore()
        ..value = StoredSession(
          testToken,
          testNow.add(const Duration(hours: 1)),
        ),
      now: () => testNow,
    );
    addTearDown(dependencies.dispose);
    await dependencies.session.restore();
    final model = AccountListViewModel(dependencies.accounts);
    addTearDown(model.dispose);

    final first = model.search(
      '  Tên thử  ',
      UserRole.staff,
      AccountStatus.active,
    );
    expect(model.busy, isTrue);
    await model.search('không gửi lần nữa', null, null);
    pending.complete(
      envelope(data: {'items': [], 'page': 1, 'pageSize': 20, 'total': 21}),
    );
    await first;
    expect(model.page?.hasNext, isTrue);
    await model.load(2);
    expect(model.failure?.code, 'SERVICE_UNAVAILABLE');
    await model.refresh();
    expect(model.failure, isNull);
    expect(model.page?.page, 2);
    expect(queries, [
      {'search': 'Tên thử', 'role': 'Staff', 'status': 'Active', 'page': '1'},
      {'search': 'Tên thử', 'role': 'Staff', 'status': 'Active', 'page': '2'},
      {'search': 'Tên thử', 'role': 'Staff', 'status': 'Active', 'page': '2'},
    ]);
  });
}
