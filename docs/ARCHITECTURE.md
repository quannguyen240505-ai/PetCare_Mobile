# Kiến trúc PetCare Mobile

PetCare dùng Feature-first MVVM, Repository Pattern, ChangeNotifier và constructor injection. Flutter Material 3 và luồng Identity hiện tại là nền tảng cho các feature tiếp theo.

## Cấu trúc thư mục

Trước đợt refactor, `main.dart` tạo dependency và quản lý lifecycle. `features/auth` chứa cả phiên, hồ sơ và cài đặt. `features/accounts` lấy phiên trực tiếp từ AuthViewModel. Trạng thái tải, lọc và phân trang nằm trong các màn hình quản trị.

```text
lib/
  main.dart
  app/                       app, router, theme
  core/                      config, network, errors, storage
  shared/                    widgets
  features/
    auth/                    models, repositories, view_models, views
    accounts/                models, repositories, view_models, views
    home/
test/                        test chung và support/
```

```text
lib/
  main.dart                   Gọi bootstrap
  app/
    bootstrap.dart            Vòng đời HTTP client và lần khôi phục phiên đầu
    app_dependencies.dart    Ghép repository, session và ViewModel
    router/
    theme/
  core/
    config/
    network/
    errors/
    storage/
    session/                 SessionManager và SessionAccess
  shared/
    models/
    theme/
    utils/
    widgets/
  features/
    auth/                    models, repositories, services, view_models, views, widgets
    profile/                 repositories, view_models, views
    accounts/                models, repositories, services, view_models, views
    home/
test/
  core/session/
  features/accounts/
  features/auth/
  support/
  api_client_test.dart
  session_store_test.dart
  widget_test.dart
```

## Trách nhiệm và dependency

| Thành phần | Trách nhiệm |
| --- | --- |
| View | Hiển thị model, gửi sự kiện, xử lý focus, text controller, dialog và điều hướng. Form dùng validator cho phản hồi tại trường. |
| ViewModel | Điều phối thao tác và giữ loading, dữ liệu, lỗi và kết quả của màn hình. Dùng ChangeNotifier và tránh phụ thuộc vào Widget hoặc BuildContext. |
| Repository | Gọi API tập trung, ánh xạ DTO và trả kiểu dữ liệu đã định nghĩa. Implementation dùng ApiClient và không tham chiếu View hoặc ViewModel. |
| Core | Cung cấp cấu hình, HTTP, lỗi, lưu trữ và phiên chung. Session hướng tới mô hình người dùng dùng chung và callback đọc tài khoản do app tiêm. |
| Shared | Chứa mô hình, widget, quy tắc nhập liệu và token bố cục có bên dùng thực tế. AppTheme áp dụng token bố cục chung. |
| App | Tạo dependency, quản lý lifecycle và dựng stack theo phiên và vai trò. |

```mermaid
flowchart LR
  Main["main.dart"] --> App["Bootstrap, AppDependencies, SessionRouter"]
  App --> Auth["AuthViewModel / ChangePasswordViewModel"]
  App --> Profile["ProfileViewModel"]
  App --> Accounts["AccountListViewModel / AccountDetailsViewModel"]
  App --> Session["SessionManager"]
  Auth --> AuthRepo["AuthRepository"]
  Auth --> Session
  Profile --> ProfileRepo["ProfileRepository"]
  Profile --> Session
  Accounts --> Actions["AccountActions"]
  Actions --> AccountsRepo["AccountRepository"]
  Actions --> Access["SessionAccess"]
  Session -. implements .-> Access
  Session --> Store["SessionStore"]
  AuthRepo --> HTTP["ApiClient qua ApiAuthRepository"]
  ProfileRepo --> HTTP
  AccountsRepo --> HTTP
```

Mỗi feature tự sở hữu View và ViewModel. Tái sử dụng phần tử thực sự dùng chung từ `shared/` thay vì import View của feature khác. Điều hướng qua nhiều feature đi qua `SessionRouter`. Trong `lib/`, dùng import `package:petcare_mobile/...` cho mã nội bộ. `test/` dùng import tương đối cho fixture chung.

## Session và trạng thái

`SessionManager` giữ access token, thời hạn và snapshot người dùng xác định bằng `/api/users/me`. `SecureSessionStore` tiếp tục lưu phiên theo URL Backend bằng khóa lưu trữ hiện hành. Lúc mở app, router đợi kiểm tra phiên. Lỗi tạm thời cho phép thử lại. Tài khoản khóa, chưa xác minh hoặc phiên không còn hợp lệ không vào Home.

`SessionAccess` cung cấp role và `runAuthenticated` cho thao tác nghiệp vụ. Mỗi request trả một record chứa dữ liệu hoặc `AppFailure` riêng. Request đồng thời giữ cùng snapshot phiên lúc gửi. Kết quả hoặc 401 về sau chỉ tác động nếu snapshot vẫn là phiên hiện hành. Timer và kiểm tra thời hạn khi gọi API xử lý token hết hạn. Đăng xuất và đổi mật khẩu thành công gỡ phiên hoạt động ngay, sau đó xóa Secure Storage. Lỗi xóa hiển thị hành động thử lại.

`MustChangePassword` được kiểm tra ở router và boundary của request thường. `ChangePasswordViewModel` dùng luồng đổi mật khẩu riêng để hoàn tất yêu cầu. `ProfileViewModel` đọc snapshot từ SessionManager và chỉ cập nhật snapshot từ response thuộc phiên hiện tại. Mỗi ViewModel có trạng thái bận và lỗi theo thao tác. Widget chỉ giữ trạng thái nhập liệu, focus hoặc chuyển cảnh cục bộ. Route hồ sơ, đổi mật khẩu, danh sách và chi tiết tài khoản sở hữu và giải phóng ViewModel của màn hình.

`VerificationCodeField` giữ logic nhập, focus và dán của một trường OTP. `OtpResendCooldown` giữ countdown hiển thị theo email của màn hình. `AuthViewModel` gọi repository theo contract. `ApiClient` vẫn có timeout mặc định 15 giây và repository chọn 75 giây cho thao tác gửi SMTP đồng bộ.

## Constructor injection và SOLID

- **SRP**. SessionManager quản lý phiên. AuthViewModel quản lý đăng nhập và các thao tác trước đăng nhập. ProfileViewModel và ChangePasswordViewModel theo dõi phần việc của từng màn hình. AccountListViewModel giữ truy vấn, bộ lọc và phân trang, AccountDetailsViewModel giữ chi tiết và kết quả thao tác.
- **OCP**. Một API nghiệp vụ mới đi qua repository của feature và SessionAccess, rồi được nối ở composition root. Một cách đăng nhập mới đưa kết quả phiên về cùng đường mở phiên.
- **LSP**. Interface repository và SessionStore dùng kiểu kết quả nhất quán. Tests thay HTTP bằng MockClient và dùng bộ nhớ thử nghiệm qua SessionStore, giữ contract DTO và lỗi chạy cùng code production.
- **ISP**. AccountActions dùng SessionAccess và không lấy trạng thái form đăng nhập. App và phần quản lý hồ sơ dùng SessionManager khi cần theo dõi hoặc cập nhật phiên.
- **DIP**. Composition root tiêm ApiAuthRepository, ApiProfileRepository, ApiAccountRepository và SecureSessionStore qua constructor. View biết ViewModel hoặc callback của màn hình. Interface dành cho boundary đã có người dùng hoặc một lý do kiểm thử cụ thể.

## Lỗi và cách thêm feature

1. Xác nhận API, DTO và quyền từ Backend. Đặt model và repository trong feature. Dùng ApiClient và ánh xạ `ApiResponse<T>`.
2. Với route có xác thực, nhận SessionAccess qua constructor và giữ lỗi theo request. Lỗi 401 của phiên hiện tại được xử lý tại SessionManager. Thông báo UI dùng AppFailure và widget dùng chung.
3. Đưa loading, dữ liệu, lỗi, hành động thử lại và quy tắc trình bày vào ViewModel. Tạo quản lý lifecycle theo route cho model chỉ dùng ở route đó.
4. Nối dependency tại AppDependencies hoặc route sở hữu dependency. Kiểm tra guard trước khi đưa màn hình lên stack. Backend quyết định quyền truy cập dữ liệu.
5. Viết kiểm thử contract và các chuyển đổi trạng thái quan trọng. Chạy format, analyze, test và build debug trước bàn giao.

### Ví dụ từ Quản lý tài khoản

Admin nhập tên hoặc chọn bộ lọc ở AccountListScreen. AccountListViewModel lưu truy vấn đã áp dụng và số trang cần tải. AccountActions gọi ApiAccountRepository qua SessionAccess. Khi máy chủ lỗi, View hiển thị Thử lại và ViewModel tải lại đúng trang với cùng bộ lọc. Khi đóng route, View giải phóng controller và ViewModel. [Kiểm thử phân trang và retry](../test/features/accounts/account_list_view_model_test.dart)

## File thay đổi trong PC-MOBILE-FOUNDATION-04

### File mới hoặc đường dẫn đích sau khi di chuyển

- `docs/ARCHITECTURE.md`
- `lib/app/app_dependencies.dart`
- `lib/app/bootstrap.dart`
- `lib/core/session/session_access.dart`
- `lib/core/session/session_manager.dart`
- `lib/features/accounts/services/account_actions.dart`
- `lib/features/accounts/view_models/account_details_view_model.dart`
- `lib/features/accounts/view_models/account_list_view_model.dart`
- `lib/features/auth/services/google_sign_in_provider.dart`
- `lib/features/auth/view_models/change_password_view_model.dart`
- `lib/features/auth/widgets/verification_code_field.dart`
- `lib/features/profile/repositories/profile_repository.dart`
- `lib/features/profile/view_models/profile_view_model.dart`
- `lib/features/profile/views/account_settings_screen.dart`
- `lib/features/profile/views/profile_screen.dart`
- `lib/shared/models/current_user.dart`
- `lib/shared/models/profile_input.dart`
- `lib/shared/theme/layout_tokens.dart`
- `lib/shared/utils/email_validation.dart`
- `lib/shared/widgets/account_editor_screen.dart`
- `lib/shared/widgets/password_field.dart`
- `test/core/session/session_manager_test.dart`
- `test/features/accounts/account_list_view_model_test.dart`
- `test/features/accounts/account_management_test.dart`
- `test/features/auth/auth_view_model_test.dart`
- `test/features/auth/identity_recovery_test.dart`

### File chỉnh sửa tại chỗ

- `AGENTS.md`
- `README.md`
- `lib/app/app.dart`
- `lib/app/router/session_router.dart`
- `lib/app/theme/app_theme.dart`
- `lib/core/network/api_client.dart`
- `lib/core/storage/session_store.dart`
- `lib/features/accounts/models/account_models.dart`
- `lib/features/accounts/repositories/account_repository.dart`
- `lib/features/accounts/views/account_details_screen.dart`
- `lib/features/accounts/views/account_list_screen.dart`
- `lib/features/auth/models/auth_models.dart`
- `lib/features/auth/repositories/auth_repository.dart`
- `lib/features/auth/view_models/auth_view_model.dart`
- `lib/features/auth/views/change_password_screen.dart`
- `lib/features/auth/views/login_screen.dart`
- `lib/features/auth/views/password_recovery_screen.dart`
- `lib/features/auth/views/verify_email_screen.dart`
- `lib/features/home/home_screen.dart`
- `lib/main.dart`
- `lib/shared/widgets/empty_state.dart`
- `lib/shared/widgets/screen_body.dart`
- `lib/shared/widgets/status_badge.dart`
- `test/api_client_test.dart`
- `test/support/auth_fixture.dart`
- `test/widget_test.dart`

### Đường dẫn cũ đã di chuyển hoặc tách

- `lib/features/accounts/view_models/account_view_model.dart`
- `lib/features/auth/models/profile_input.dart`
- `lib/features/auth/repositories/google_sign_in_provider.dart`
- `lib/features/auth/views/account_editor_screen.dart`
- `lib/features/auth/views/account_settings_screen.dart`
- `lib/features/auth/views/password_field.dart`
- `lib/features/auth/views/profile_screen.dart`
- `lib/features/auth/views/verification_code_field.dart`
- `test/account_management_test.dart`
- `test/auth_view_model_test.dart`
- `test/identity_recovery_test.dart`
