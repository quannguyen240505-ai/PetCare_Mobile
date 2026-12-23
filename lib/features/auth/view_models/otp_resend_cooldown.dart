import 'dart:async';

import 'package:flutter/foundation.dart';

class OtpResendCooldown extends ChangeNotifier {
  static const seconds = 60;

  Timer? _timer;
  String? _email;
  int _remaining = 0;

  int remainingFor(String email) =>
      email.trim().toLowerCase() == _email ? _remaining : 0;

  String labelFor(String email) {
    final remaining = remainingFor(email);
    return remaining > 0 ? 'Gửi lại sau ${remaining}s' : 'Gửi lại mã';
  }

  void start(String email) {
    _timer?.cancel();
    _email = email.trim().toLowerCase();
    _remaining = seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _remaining = (seconds - timer.tick).clamp(0, seconds);
      if (_remaining == 0) timer.cancel();
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
