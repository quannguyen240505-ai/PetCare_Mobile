# Design System PetCare

[Quy chuẩn Premium & Warm](../design-system/petcare/MASTER.md) là nguồn duy nhất cho palette, font, spacing, radius, icon và nguồn assets. [AppTheme](../lib/app/theme/app_theme.dart) áp dụng các token Material 3. [Shared widgets](../lib/shared/widgets/) chứa các thành phần tái sử dụng. [Kiến trúc Mobile](ARCHITECTURE.md) mô tả cách nối ViewModel và route.

## Áp dụng vào màn hình mới

Giữ một hành động chính cho mỗi form. Đặt thông tin tài khoản, lỗi và trạng thái sát mục liên quan. Dùng label thật, icon Material và nút có tooltip cho hành động chỉ dùng icon. Cho phép dán và autofill. Kiểm tra bàn phím, SafeArea, chữ phóng lớn, dark mode và trạng thái tải trước khi bàn giao.

## Đối chiếu reference

- Login dùng hình chó mèo, dấu chân trái tim và slogan trong hero. Một trường đăng nhập ưu tiên email khi định dạng phù hợp, với lựa chọn rõ ràng khi Backend cũng chấp nhận chuỗi đó làm username. Mỗi lượt gửi gọi đúng một endpoint.
- Xác minh và reset dùng chung sáu ô OTP với một trường nhập, bàn phím số, tự điền và nút dán. Email đăng ký được điền sẵn. Trạng thái thành công dẫn về Login.
- Quên mật khẩu nhận email theo contract và hiển thị trạng thái tiếp nhận trung tính. Đặt lại mật khẩu giữ email, mã, checklist mật khẩu và xác nhận mật khẩu. Đổi mật khẩu giữ mật khẩu hiện tại và chuyển về Login khi thành công.
- Home khách hàng giữ banner ảnh và hai mục điều hướng đang hoạt động. Hồ sơ chỉ hiển thị thông tin thực và avatar mặc định. Các chức năng đặt lịch, thú cưng, dịch vụ và tải ảnh thuộc phạm vi khác.
- Home nội bộ ưu tiên thao tác theo vai trò. Danh sách và chi tiết quản trị dùng bộ lọc và phân trang hiện có, thẻ trạng thái và xác nhận hành động.

## File chính trong PC-MOBILE-DESIGN-02

| Nhóm | File |
| --- | --- |
| Theme và component | `lib/app/theme/app_theme.dart`, `lib/shared/theme/petcare_colors.dart`, `petcare_brand.dart`, `design_components.dart`, `password_requirements.dart`, `confirmation_dialog.dart`, `password_field.dart`, `account_editor_screen.dart`, `screen_body.dart` và `empty_state.dart` trong shared widgets. |
| Authentication | `login_identifier.dart`, `login_screen.dart`, `verify_email_screen.dart`, `verification_code_field.dart`, `password_recovery_screen.dart`, `change_password_screen.dart`. |
| Home và hồ sơ | `session_router.dart`, `home_screen.dart`, `profile_screen.dart`, `account_settings_screen.dart`. |
| Quản trị | `account_list_screen.dart`, `account_details_screen.dart` và form thao tác tài khoản dùng chung. |
| Assets và kiểm thử | `pubspec.yaml`, `assets/fonts/`, `assets/images/`, `premium_identity_test.dart`, `widget_test.dart`. |
| Tài liệu | `README.md`, `AGENTS.md`, `docs/DESIGN_SYSTEM.md` và `design-system/petcare/MASTER.md`. |
