import 'package:petcare_mobile/shared/models/current_user.dart';

class LoginResult {
  const LoginResult(this.accessToken, this.expiresIn, this.user);

  factory LoginResult.fromJson(Object? data) {
    final json = data as Map<String, dynamic>;
    final token = json['accessToken'] as String;
    final expiresIn = json['expiresIn'] as int;
    if (json['tokenType'] != 'Bearer' ||
        token.trim().isEmpty ||
        expiresIn <= 0 ||
        expiresIn > 2147483647) {
      throw const FormatException('login session');
    }
    return LoginResult(
      token,
      Duration(seconds: expiresIn),
      LoginUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  final String accessToken;
  final Duration expiresIn;
  final LoginUser user;
}
