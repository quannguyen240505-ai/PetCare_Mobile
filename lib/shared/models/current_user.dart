enum UserRole {
  admin('Admin', 'Quản trị viên', 'Quản trị hệ thống'),
  manager('Manager', 'Quản lý', 'Không gian quản lý'),
  staff('Staff', 'Nhân viên', 'Không gian nhân viên'),
  customer('Customer', 'Khách hàng', 'Không gian khách hàng');

  const UserRole(this.apiValue, this.label, this.homeTitle);
  final String apiValue;
  final String label;
  final String homeTitle;

  static UserRole parse(String value) => values.firstWhere(
    (role) => role.apiValue == value,
    orElse: () => throw const FormatException('role'),
  );
}

enum AccountStatus {
  active,
  locked;

  static AccountStatus parse(String value) => switch (value) {
    'Active' => active,
    'Locked' => locked,
    _ => throw const FormatException('status'),
  };
}

class LoginUser {
  const LoginUser(
    this.id,
    this.username,
    this.fullName,
    this.role,
    this.mustChangePassword,
  );

  factory LoginUser.fromJson(Map<String, dynamic> json) => LoginUser(
    json['id'] as String,
    json['username'] as String,
    json['fullName'] as String,
    UserRole.parse(json['role'] as String),
    json['mustChangePassword'] as bool,
  );

  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final bool mustChangePassword;
}

class CurrentUser {
  const CurrentUser({
    required this.identity,
    required this.email,
    required this.phoneNumber,
    required this.status,
    this.address,
    this.avatarUrl,
    this.emailVerifiedAt,
  });

  factory CurrentUser.fromJson(Object? data) {
    final json = data as Map<String, dynamic>;
    final verifiedAt = json['emailVerifiedAt'] as String?;
    return CurrentUser(
      identity: LoginUser.fromJson(json),
      email: json['email'] as String,
      phoneNumber: json['phoneNumber'] as String,
      address: json['address'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      status: AccountStatus.parse(json['status'] as String),
      emailVerifiedAt: verifiedAt == null ? null : DateTime.parse(verifiedAt),
    );
  }

  final LoginUser identity;
  final String email;
  final String phoneNumber;
  final String? address;
  final String? avatarUrl;
  final AccountStatus status;
  final DateTime? emailVerifiedAt;
}
