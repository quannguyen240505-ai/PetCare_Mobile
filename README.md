# PetCare Mobile

Ứng dụng Flutter của PetCare dành cho quản trị viên, quản lý, nhân viên và khách hàng. Bản hiện tại hỗ trợ đăng ký và xác minh email, đăng nhập bằng tên hoặc email, khôi phục phiên, sửa hồ sơ, đổi mật khẩu và quản trị tài khoản theo vai trò.

## Môi trường

- Flutter stable 3.47.9 và Dart 3.13.7. CI dùng cùng phiên bản Flutter.
- Android SDK và thiết bị Android API 23 trở lên. Kiểm tra công cụ bằng `flutter doctor -v` và thiết bị bằng `flutter devices`.
- iOS có runner và cấu hình Keychain. Cần macOS, Xcode và cấu hình ký cho thiết bị thật.

Ứng dụng nhận URL gốc qua `--dart-define=API_BASE_URL=...`. Các ví dụ dưới đây dùng URL gốc của Backend. Ứng dụng tự thêm tiền tố endpoint `/api`.

| Môi trường | URL ví dụ |
| --- | --- |
| Android Emulator debug | `http://10.0.2.2:5091` mặc định |
| Android thật qua USB, debug | `http://127.0.0.1:5091` với `adb reverse` |
| Android thật qua mạng nội bộ, debug | URL của máy chạy Backend mà điện thoại truy cập được |
| Android profile/release hoặc iOS | URL HTTPS có chứng chỉ được thiết bị tin cậy |

Android chỉ cho phép HTTP ở bản debug. Dùng tài khoản thử nghiệm cho môi trường HTTP. Cấp URL HTTPS trực tiếp cho môi trường dùng TLS vì ứng dụng không theo redirect API.

## Chạy với Backend

Trong repository `PetCare_BE`, với cấu hình Development và cơ sở dữ liệu test đã sẵn sàng, chạy cấu hình `http` trên cổng 5091.

```powershell
dotnet run --project .\src\PetCare.API\PetCare.API.csproj --launch-profile http
```

Kiểm tra `/api/health` và dùng tài khoản test đã được cấp. Xem README Backend để biết quy trình cấu hình máy chủ và tài khoản test.

Trong repository `PetCare_Mobile`, mở Android Emulator rồi chạy:

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5091
```

Với Android kết nối USB, bật USB debugging và chuyển tiếp cổng:

```powershell
adb reverse tcp:5091 tcp:5091
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5091
```

Với mạng nội bộ, máy chủ phải lắng nghe trên giao diện mạng mà điện thoại truy cập được. Khi có nhiều thiết bị, chọn đích của `flutter run` bằng `-d <device-id>`.

## Kiến trúc

Feature-first MVVM, Repository Pattern và constructor injection. `main.dart` gọi bootstrap trong `app/`. Composition root tạo API client, repository, secure storage, session và ViewModel. Giao diện dùng Material 3 và tiếng Việt.

```text
lib/
  main.dart
  app/               Bootstrap, dependency, router và theme
  core/              Cấu hình, HTTP, lỗi, lưu trữ và session
  shared/            Model, widget, utility và token bố cục dùng chung
  features/
    auth/            Đăng nhập, đăng ký, xác minh, khôi phục mật khẩu
    profile/         Hồ sơ và cài đặt tài khoản
    accounts/        Quản lý tài khoản
    home/            Home theo vai trò
test/                Kiểm thử phiên, feature, hợp đồng API và điều hướng
```

- `SessionManager` quản lý secure storage, khôi phục, thời hạn, 401 và xóa phiên. Feature cần gọi API xác thực dùng `SessionAccess`. Kết quả đến muộn từ phiên cũ được bỏ qua.
- `AuthViewModel`, `ChangePasswordViewModel` và `ProfileViewModel` giữ trạng thái thao tác riêng. Danh sách và chi tiết tài khoản có ViewModel theo route.
- `ApiClient`, `ApiResponse<T>` và `AppFailure` dùng chung giữa các repository. `ScreenBody`, `StatusScreen` và `FailureNotice` dùng chung giữa các màn hình.

Xem [kiến trúc, dependency và cách thêm feature](docs/ARCHITECTURE.md).

### Contract Authentication

| Method và endpoint | Dữ liệu |
| --- | --- |
| `POST /api/auth/login` | Gửi `username`, `password`. Nhận `accessToken`, `tokenType` là `Bearer`, `expiresIn` tính bằng giây và `user`. |
| `GET /api/users/me` | Gửi Bearer token. Nhận thông tin định danh, liên hệ, `role`, `status`, `mustChangePassword`, `emailVerifiedAt`. |
| `POST /api/auth/change-password` | Gửi Bearer token và `currentPassword`, `newPassword`, `confirmPassword`. Thành công trả `data: null` và Backend vô hiệu hóa token hiện tại. |

Backend trả đúng các chuỗi role `Admin`, `Manager`, `Staff`, `Customer`. Phiên hoạt động đòi hỏi tài khoản `Active` và email đã xác minh. Khi API xác thực trả 401 hoặc phiên hết hạn, ứng dụng xóa phiên và yêu cầu đăng nhập lại. Logout thực hiện ở thiết bị. Backend quyết định quyền đối với mọi API.

### Identity và quản trị tài khoản

| Endpoint | Thao tác Mobile |
| --- | --- |
| `POST /api/auth/login/email` | Đăng nhập bằng `email`, `password`. Dùng cùng DTO phiên với đăng nhập bằng tên. |
| `POST /api/auth/register` | Đăng ký bằng tên đăng nhập, email, mật khẩu, họ tên, điện thoại và địa chỉ tùy chọn. Role được Backend gán Customer. |
| `POST /api/auth/verify-email`, `POST /api/auth/resend-verification` | Gửi `email` và `password`. Xác minh gửi thêm `token` là chuỗi 6 chữ số từ hộp thư. |
| `PUT /api/users/me` | Lưu `fullName`, `phoneNumber`, `address` của phiên hiện tại. |
| `GET /api/accounts`, `GET /api/accounts/{id}` | Admin tìm theo tên, lọc role/trạng thái, phân trang và mở chi tiết. |
| `POST /api/accounts` | Admin tạo Manager. Manager tạo Staff. Backend gán role, gửi mã xác minh và đánh dấu cần đổi mật khẩu. |
| `PUT /api/accounts/{id}`, `PUT /api/accounts/{id}/status`, `POST /api/accounts/{id}/require-password-change` | Admin sửa thông tin, khóa/mở khóa và yêu cầu đổi mật khẩu tài khoản đích được phép. |

Đăng ký, gửi lại mã xác minh và tạo tài khoản nội bộ đợi SMTP đồng bộ, với timeout HTTP 75 giây dành riêng cho các request này. Backend mặc định đợi SMTP 30 giây và có thể cấu hình đến 60 giây. Khi gửi lỗi sau lúc lưu, mở Xác minh email → Gửi lại mã bằng thông tin tài khoản vừa tạo. Mobile điền lại email và dùng mật khẩu đăng ký trong bộ nhớ của màn hình xác minh. Mật khẩu được xóa khỏi trường nhập khi xác minh thành công hoặc rời màn hình.

Quên mật khẩu trả 202 khi Backend tiếp nhận yêu cầu. Kiểm tra hộp thư nếu tài khoản đủ điều kiện hoặc dùng Gửi lại mã sau cooldown. UI hiển thị 5 phút hiệu lực kể từ lúc cấp và 60 giây chờ gửi lại. Backend quyết định mã còn hiệu lực, số lần nhập sai và thời điểm cho gửi lại.

### PC-IDENTITY-06 · OTP

| Endpoint | Dữ liệu |
| --- | --- |
| `POST /api/auth/forgot-password` | `email`. HTTP 202 dùng thông báo trung tính cho mọi kết quả tra cứu. |
| `POST /api/auth/reset-password` | `email`, `token` là chuỗi 6 chữ số, `newPassword`, `confirmPassword`. Về Login với thông báo thành công. |
| `POST /api/auth/login/google` | Chỉ gửi `idToken`. Backend xác minh và trả phiên PetCare. |

Để nghiệm thu email, thiết lập `AccountOtp:HmacKey` và SMTP ở Backend theo README Backend. Backend cần schema hỗ trợ `AccountTokens.FailedAttempts` trước khi chạy với app mới. Với mã 43 ký tự đã phát hành, dùng Gửi lại mã xác minh hoặc gửi lại yêu cầu Quên mật khẩu để nhận OTP mới. Dùng [checklist nghiệm thu](docs/ACCEPTANCE_CHECKLIST.md) với tài khoản thử nghiệm.

Với Google Sign-In, tạo **Web application OAuth client ID** và **Android OAuth client** trong cùng dự án Google Cloud. Android client phải khớp package và SHA-1 chứng chỉ ký APK, xem README Backend. Dùng Web client ID cho cả cấu hình `GoogleSignIn:ClientId` ở Backend và tham số Mobile dưới đây. Cổng HTTPS phải dùng chứng chỉ được thiết bị tin cậy.

```powershell
flutter run --dart-define=API_BASE_URL=<https-backend> --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
```

Trên iOS, tạo thêm OAuth client khớp bundle ID `vn.edu.qnu.petcare.petcareMobile`. Cấu hình reversed iOS client ID làm URL scheme trong Runner theo [hướng dẫn plugin iOS](https://pub.dev/packages/google_sign_in_ios) và truyền thêm `--dart-define=GOOGLE_IOS_CLIENT_ID=<ios-client-id>`. Dùng [plugin chính thức của Flutter](https://pub.dev/packages/google_sign_in) để mở màn hình chọn tài khoản Google. Backend quản lý phiên, role và quyền truy cập PetCare.

### Design System

Premium & Warm dùng bảng màu xanh rừng và kem, Nunito/Inter cục bộ và ảnh thú cưng trong `assets/`. Login dùng một trường email hoặc tên đăng nhập. Nếu tên đăng nhập có hình thức giống email, chọn **Dùng tên đăng nhập** để gửi endpoint username. Xác minh và đặt lại mật khẩu dùng cùng trường OTP sáu ô hỗ trợ dán, tự điền và giữ số 0 đầu mã. Xem [nguồn assets và quy chuẩn](docs/DESIGN_SYSTEM.md).

Dùng cùng Material 3 và thành phần ngữ nghĩa cho bốn vai trò. `SessionRouter` tạo stack tài khoản sau khi phiên hợp lệ, `SessionManager` xử lý 401 cho cả API hồ sơ và quản trị. [Quy chuẩn giao diện](docs/DESIGN_SYSTEM.md) và [checklist nghiệm thu](docs/ACCEPTANCE_CHECKLIST.md) nằm trong `docs/`.

### Thêm feature

1. Xác nhận endpoint, DTO, mã lỗi và quyền từ source Backend.
2. Tạo thư mục trong `lib/features/` và thêm những phần thực sự cần. Đặt giao tiếp API trong repository, trạng thái giao diện trong ViewModel và widget trong view.
3. Truyền dependency từ nơi khởi tạo. Tái sử dụng `ApiClient` và `AppFailure`. Mở rộng xử lý phiên hiện có khi thêm thao tác yêu cầu xác thực.
4. Đặt màn hình cần đăng nhập sau `SessionRouter`. Với route giới hạn vai trò, kiểm tra role trước khi đưa page vào stack.
5. Thêm unit hoặc widget test cho hành vi mới.

## Kiểm thử

```powershell
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

APK debug nằm ở `build/app/outputs/flutter-apk/app-debug.apk`. Unit tests và widget tests dùng HTTP mock và bộ nhớ thử nghiệm, chạy độc lập với SQL Server. CI chạy phân tích và tests trên PR vào `dev` hoặc `main`.

Để kiểm thử thủ công, dùng tài khoản thử nghiệm riêng. Kiểm tra form trống, mật khẩu sai, từng vai trò, hồ sơ, khôi phục phiên sau khi đóng ứng dụng, đăng xuất và nút Back. Với tài khoản được yêu cầu đổi mật khẩu, thử chuyển hướng vào Home và xác nhận ứng dụng yêu cầu đăng nhập lại bằng mật khẩu mới sau khi đổi thành công.

## Git workflow

Sau khi nhóm tạo commit khởi tạo, tạo nhánh `feature/*` từ `dev`, kiểm thử, commit và mở PR vào `dev`. Dùng PR từ `dev` vào `main` để đưa bản ổn định lên nhánh phát hành. Giữ hai repository độc lập. Chỉ đưa source, cấu hình dự án và `pubspec.lock` vào Git. Giữ secrets, URL nội bộ cá nhân và file build ngoài repository.
