import 'package:petcare_mobile/shared/utils/email_validation.dart';

class LoginIdentifier {
  LoginIdentifier(String input, {this.forceUsername = false})
    : value = input.trim();

  final String value;
  final bool forceUsername;

  bool get resemblesEmail => looksLikeEmail(value);
  bool get canChooseUsername => resemblesEmail && value.length <= 50;
  bool get usesEmail => resemblesEmail && !forceUsername;

  String? get validationError {
    if (value.isEmpty) return 'Nhập email hoặc tên đăng nhập.';
    if (usesEmail && value.length > 256) return 'Email tối đa 256 ký tự.';
    if (!usesEmail && value.length > 50) {
      return 'Tên đăng nhập tối đa 50 ký tự.';
    }
    return null;
  }
}
