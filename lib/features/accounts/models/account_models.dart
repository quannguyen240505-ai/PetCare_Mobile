import 'package:petcare_mobile/shared/models/current_user.dart';

class ManagedAccount {
  const ManagedAccount({
    required this.identity,
    required this.status,
    required this.emailVerified,
    this.email,
    this.phoneNumber,
    this.address,
  });

  factory ManagedAccount.fromJson(Object? data) {
    final json = data as Map<String, dynamic>;
    return ManagedAccount(
      identity: LoginUser.fromJson(json),
      status: AccountStatus.parse(json['status'] as String),
      emailVerified: json['emailVerified'] as bool,
      email: json['email'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      address: json['address'] as String?,
    );
  }

  final LoginUser identity;
  final AccountStatus status;
  final bool emailVerified;
  final String? email;
  final String? phoneNumber;
  final String? address;
}

class AccountPage {
  const AccountPage(this.items, this.page, this.pageSize, this.total);

  factory AccountPage.fromJson(Object? data) {
    final json = data as Map<String, dynamic>;
    return AccountPage(
      (json['items'] as List).map(ManagedAccount.fromJson).toList(),
      json['page'] as int,
      json['pageSize'] as int,
      json['total'] as int,
    );
  }

  final List<ManagedAccount> items;
  final int page;
  final int pageSize;
  final int total;
  bool get hasNext => page * pageSize < total;
}

extension AccountStatusPresentation on AccountStatus {
  String get apiValue => this == AccountStatus.active ? 'Active' : 'Locked';
  String get label =>
      this == AccountStatus.active ? 'Đang hoạt động' : 'Đã khóa';
}
