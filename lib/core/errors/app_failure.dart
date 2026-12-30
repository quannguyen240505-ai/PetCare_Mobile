class AppFailure implements Exception {
  const AppFailure(this.code, {this.status, this.fieldErrors, this.traceId});

  final String code;
  final int? status;
  final Map<String, List<String>>? fieldErrors;
  final String? traceId;

  bool get otpDeliveryFailed =>
      code == 'ACCOUNT_EMAIL_DELIVERY_FAILED' ||
      code == 'ACCOUNT_EMAIL_TIMEOUT';

  bool get invalidSession =>
      status == 401 ||
      code == 'UNAUTHORIZED' ||
      code == 'SESSION_EXPIRED' ||
      code == 'ACCOUNT_LOCKED' ||
      code == 'EMAIL_NOT_VERIFIED';

  String get message => switch (code) {
    'INVALID_CREDENTIALS' => 'Tên đăng nhập hoặc mật khẩu không đúng.',
    'ACCOUNT_LOCKED' => 'Tài khoản đã bị khóa. Vui lòng liên hệ quản trị viên.',
    'EMAIL_NOT_VERIFIED' => 'Email của tài khoản chưa được xác minh.',
    'ACCOUNT_CHANGED' || 'ACCOUNT_VERSION_CONFLICT' =>
      'Thông tin tài khoản đã thay đổi. Vui lòng thử lại.',
    'ACCOUNT_ALREADY_EXISTS' => 'Tên đăng nhập hoặc email đã được sử dụng.',
    'ACCOUNT_NOT_FOUND' => 'Không tìm thấy tài khoản.',
    'INVALID_PET_PHOTO_SIZE' =>
      'Ảnh phải có dung lượng lớn hơn 0 và không vượt quá 5 MB.',
    'INVALID_PET_PHOTO' =>
      'Ảnh không hợp lệ. Hãy chọn ảnh JPG, PNG hoặc WebP khác.',
    'PET_PHOTO_NOT_FOUND' => 'Không tìm thấy ảnh thú cưng.',
    'PET_PHOTO_PICK_FAILED' => 'Không thể mở camera hoặc thư viện ảnh. Vui lòng kiểm tra quyền truy cập.',
    'PET_NOT_FOUND' => 'Không tìm thấy hồ sơ thú cưng.',
    'PET_DOCUMENT_NOT_FOUND' => 'Không tìm thấy tài liệu.',
    'PET_VACCINATION_NOT_FOUND' => 'Không tìm thấy lần tiêm phòng.',
    'PET_RECORD_CHANGED' =>
      'Dữ liệu đã thay đổi. Hãy tải lại trước khi chỉnh sửa.',
    'INVALID_PET_DOCUMENT_SIZE' => 'Tệp phải có dung lượng từ 1 byte đến 5 MB.',
    'INVALID_PET_DOCUMENT_NAME' =>
      'Tên tệp không hợp lệ. Hãy đổi tên rồi chọn lại.',
    'INVALID_PET_DOCUMENT' =>
      'Kiểm tra loại, nội dung tệp và thông tin giấy tờ.',
    'INVALID_PET_VACCINATION' =>
      'Kiểm tra tên vaccine, ngày tiêm và ngày nhắc lại.',
    'PET_DOCUMENT_LIMIT' => 'Mỗi thú cưng có thể lưu tối đa 12 tài liệu.',
    'PET_VACCINATION_LIMIT' => 'Mỗi thú cưng có thể lưu tối đa 100 lần tiêm.',
    'PET_DOCUMENT_IO' => 'Không thể đọc hoặc lưu tệp trên thiết bị.',
    'PET_DOCUMENT_SELECT_FILE' => 'Hãy chọn tệp cần tải lên.',
    'PET_CHANGED' =>
      'Hồ sơ thú cưng đã thay đổi. Hãy mở lại hồ sơ trước khi thử lại.',
    'INVALID_PET' => 'Thông tin thú cưng không hợp lệ. Vui lòng kiểm tra lại.',
    'ACCOUNT_EMAIL_UNAVAILABLE' =>
      'Gửi mã qua email hiện chưa sẵn sàng. Vui lòng thử lại sau.',
    'ACCOUNT_EMAIL_DELIVERY_FAILED' =>
      'Chưa gửi được email. Hãy thử gửi lại mã.',
    'ACCOUNT_EMAIL_TIMEOUT' =>
      'Gửi email mất quá nhiều thời gian. Hãy thử gửi lại mã.',
    'OTP_EXPIRED' => 'Mã đã hết hạn. Hãy yêu cầu mã mới.',
    'OTP_ATTEMPTS_EXCEEDED' =>
      'Bạn đã nhập sai quá nhiều lần. Hãy yêu cầu mã mới khi có thể.',
    'OTP_RATE_LIMITED' =>
      'Đã đạt giới hạn gửi hoặc nhập mã. Hãy thử lại sau 15 phút.',
    'EMAIL_COOLDOWN' => 'Vui lòng chờ một phút trước khi gửi lại mã.',
    'INVALID_RESET_TOKEN' => 'Mã đặt lại mật khẩu sai hoặc đã hết hiệu lực. Hãy yêu cầu mã mới nếu cần.',
    'PASSWORD_RESET' => 'Đã đặt lại mật khẩu. Hãy đăng nhập bằng mật khẩu mới.',
    'PASSWORD_RESET_REQUESTED' =>
      'Nếu tài khoản đủ điều kiện, bạn sẽ nhận được mã qua email.',
    'GOOGLE_SIGN_IN_UNAVAILABLE' => 'Đăng nhập Google hiện chưa sẵn sàng.',
    'INVALID_GOOGLE_TOKEN' =>
      'Không thể xác minh phiên Google. Vui lòng thử lại.',
    'GOOGLE_EMAIL_NOT_AUTHORITATIVE' =>
      'Hãy dùng tài khoản Gmail hoặc Google Workspace.',
    'GOOGLE_ACCOUNT_CONFLICT' =>
      'Hãy đăng nhập bằng phương thức đã dùng cho tài khoản này.',
    'INVALID_VERIFICATION_TOKEN' =>
      'Mã hoặc thông tin xác minh sai, hoặc mã đã hết hạn.',
    'VERIFICATION_NOT_PENDING' => 'Tài khoản hiện không chờ xác minh email.',
    'PASSWORD_NOT_SET' => 'Tài khoản này chưa có mật khẩu.',
    'INVALID_ACCOUNT_FILTER' => 'Bộ lọc tài khoản không hợp lệ.',
    'INVALID_CURRENT_PASSWORD' => 'Mật khẩu hiện tại không đúng.',
    'PASSWORD_CONFIRMATION_MISMATCH' => 'Mật khẩu xác nhận không khớp.',
    'PASSWORD_POLICY_VIOLATION' => 'Mật khẩu mới cần ít nhất 8 ký tự, gồm chữ hoa, chữ thường, chữ số và ký tự đặc biệt.',
    'PASSWORD_UNCHANGED' => 'Mật khẩu mới phải khác mật khẩu hiện tại.',
    'VALIDATION_ERROR' => 'Vui lòng kiểm tra lại thông tin đã nhập.',
    'SESSION_EXPIRED' || 'UNAUTHORIZED' => 'Phiên đăng nhập đã hết hạn hoặc không còn hợp lệ. Vui lòng đăng nhập lại.',
    'PASSWORD_CHANGED' =>
      'Đã đổi mật khẩu. Hãy đăng nhập lại bằng mật khẩu mới.',
    'OFFLINE' => 'Không thể kết nối máy chủ. Vui lòng kiểm tra kết nối.',
    'TIMEOUT' => 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
    'INVALID_RESPONSE' => 'Máy chủ trả về dữ liệu không hợp lệ.',
    'STORAGE' => 'Không thể truy cập bộ nhớ bảo mật. Vui lòng thử lại.',
    _ => switch (status ?? 0) {
      401 => 'Phiên đăng nhập không còn hợp lệ. Vui lòng đăng nhập lại.',
      403 => 'Bạn không có quyền thực hiện thao tác này.',
      429 => 'Bạn đã gửi quá nhiều yêu cầu. Vui lòng thử lại sau.',
      >= 500 => 'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.',
      _ => 'Không thể thực hiện yêu cầu. Vui lòng thử lại.',
    },
  };

  String? fieldMessage(String field) {
    for (final entry
        in fieldErrors?.entries ?? const <MapEntry<String, List<String>>>[]) {
      if (entry.key.split('.').last.toLowerCase() == field.toLowerCase() &&
          entry.value.isNotEmpty) {
        return 'Giá trị không hợp lệ. Vui lòng kiểm tra lại.';
      }
    }
    return null;
  }
}
