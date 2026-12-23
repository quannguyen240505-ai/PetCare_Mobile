# PetCare Mobile

- Đối chiếu contract và quyền với `PetCare_BE` và SRS. Giữ thay đổi Backend, database và migration trong phạm vi đã được giao.
- Dùng Flutter stable theo cấu hình CI, Dart null safety, Material 3 và văn bản UI tiếng Việt. Đặt feature ở `lib/features/<feature>`, phân biệt model, repository, ViewModel và view theo nhu cầu.
- Tái sử dụng `ApiClient`, `ApiResponse`, `AppFailure`, theme và widget trong `shared`. Tiêm dependency qua constructor. Chỉ thêm package hoặc lớp trung gian khi có nhu cầu cụ thể.
- Gửi OTP qua `token` dạng chuỗi 6 chữ số. Dùng cùng `VerificationCodeField` cho xác minh và reset. Cooldown trên UI chỉ hướng dẫn người dùng. Backend thực thi hạn dùng, cooldown và giới hạn nhập sai.
- Dùng DTO đúng kiểu dữ liệu và đúng case của chuỗi Backend. Role UI chỉ hỗ trợ điều hướng. Giữ tất cả route nghiệp vụ sau kiểm tra phiên và yêu cầu đổi mật khẩu.
- Gửi token bằng Bearer và giữ token ở secure storage. Tránh ghi log thông tin xác thực, mật khẩu hoặc dữ liệu nhạy cảm. Mật khẩu chuyển từ đăng ký sang xác minh chỉ giữ trong bộ nhớ của luồng này. HTTP dành cho Android debug. Dùng `API_BASE_URL` cho cấu hình môi trường.
- Đọc [kiến trúc Mobile](docs/ARCHITECTURE.md). Ghép dependency ở `app/`, giữ trạng thái theo thao tác trong ViewModel và dùng import `package:petcare_mobile/...` trong `lib/`.
- SessionManager là nguồn phiên duy nhất. API nghiệp vụ dùng `SessionAccess` và giữ lỗi riêng cho từng request. Giữ việc cập nhật phiên tại boundary theo đúng snapshot của request.
- Route giữa các feature nằm ở app. Dùng `shared/` cho widget hoặc model có nhiều nơi dùng, theo đúng trách nhiệm.
- Giữ fake và fixture trong tests. Chạy `dart format .`, `flutter analyze` và `flutter test` trước khi bàn giao. Nếu sửa tích hợp nền tảng Android, chạy thêm `flutter build apk --debug`.
- Đọc [Design System](docs/DESIGN_SYSTEM.md) và dùng AppTheme, ScreenBody, FailureNotice, EmptyState và StatusBadge. Kiểm tra text scale, theme tối, vùng chạm và SafeArea cho màn hình mới.
- Tuân thủ Premium & Warm trong `design-system/petcare/MASTER.md`. Dùng typography và màu ngữ nghĩa từ theme, tài nguyên cục bộ có ghi nguồn và điều hướng đến chức năng đang hoạt động.
- Giữ `pubspec.lock` đồng bộ. Để file build và cache ngoài Git. Giữ thay đổi có sẵn của người dùng và chỉ commit, push hoặc mở PR khi được yêu cầu.
