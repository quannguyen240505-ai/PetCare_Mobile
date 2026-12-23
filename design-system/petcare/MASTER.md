# PetCare Design System

## Premium & Warm

PetCare dùng Material 3 trên Android và iOS. Logo ghép dấu chân với trái tim. Slogan là “Chăm sóc yêu thương, mỗi ngày.” Ảnh chó mèo dùng cho Login và Home khách hàng. Bố cục nội bộ dùng thẻ rõ ràng, trạng thái có nhãn chữ và tác vụ chính dễ tìm.

UI/UX Pro Max gợi ý Soft UI Evolution và mẫu hero. PetCare áp dụng phân cấp của hero, bề mặt ấm và tương phản rõ, theo bảng màu và typography trong brief đã duyệt. Hướng dẫn Flutter được áp dụng qua Form, focus, cuộn, vùng chạm và Semantics.

## Màu và typography

| Token | Light | Sử dụng |
| --- | --- | --- |
| Primary | `#245B48` | Hành động chính, icon và focus |
| Primary Light | `#E6F4EE` | Badge, minh họa và trạng thái tích cực |
| Accent | `#88CC3A` | Chi tiết nhận diện nhỏ |
| Background | `#FFF9F3` | Nền màn hình |
| Text Primary | `#172D24` | Chữ chính trên bề mặt sáng |

Theme tối dùng nền `#151E19`, primary `#A8D9C3` và chữ `#EDF4ED`, cùng các cặp surface, outline và semantic container trong AppTheme. Ảnh hero ở cả hai theme dùng bề mặt kem và chữ rừng xanh trong vùng ảnh. Hổ phách dùng cho trạng thái cần chú ý. Error dùng cho lỗi và thao tác khóa.

Nunito dùng cho tiêu đề 28, 22 và 18. Inter dùng cho nội dung 16 và 14. Google Sans Medium dùng riêng cho nút Google. Các font đóng gói cục bộ, có glyph tiếng Việt và tôn trọng cỡ chữ hệ thống.

## Bố cục và component

- Nhịp spacing 4, 8, 16, 24 và 32 dp. Góc input/nút 14 dp, card/dialog 22 dp. Form tối đa 480 dp. Màn hình quản lý tối đa 600 dp. Dùng viền nhẹ thay cho shadow dày.
- `ScreenBody` giữ SafeArea và cuộn dọc khi bật bàn phím. Hero chuyển sang ảnh và chữ xếp dọc khi chiều rộng hoặc text scale cần thêm chỗ.
- `PetCareLogo`, `PetCareHero`, `FeatureIllustration` và `SectionHeader` tạo cấp bậc tiêu đề và nhận diện. Ảnh trang trí bị loại khỏi cây semantics.
- Dùng FilledButton cho thao tác chính, OutlinedButton cho thao tác phụ, TextButton cho lối đi ngắn. Vùng tương tác tối thiểu 48 dp cho nút. Nút Google dùng logo chính thức và chỉ xuất hiện khi Mobile có cấu hình Google phù hợp với HTTPS.
- Input có label, icon chức năng và lỗi gần trường. `PasswordField` hỗ trợ password manager, dán và hiện/ẩn. `PasswordRequirements` hiển thị tiêu chí đạt/chưa đạt bằng icon và nhãn trợ năng.
- `VerificationCodeField` biểu diễn sáu ô cân đều từ một trường nhập số có nhãn trợ năng, tự điền, hỗ trợ dán và lỗi tại trường. Xác minh và reset hiển thị 5 phút hiệu lực và 60 giây chờ gửi lại. Backend quyết định thời điểm chấp nhận yêu cầu. Forgot Password dùng thông báo tiếp nhận trung tính.
- `ProfileAvatar`, `SettingsMenuItem`, Card và `StatusBadge` dùng cho hồ sơ và quản trị. Trạng thái luôn có nhãn. `ConfirmationDialog` dùng cho đăng xuất và thao tác quản trị quan trọng.
- `FailureNotice` và `EmptyState` biểu đạt lỗi hoặc không có kết quả. Dùng progress indicator kèm nhãn khi đang tải. Thông báo xác minh thành công được thông báo qua live region.
- `NavigationBar` có hai điểm đến đang hoạt động là Trang chủ và Tài khoản. Admin mở Quản lý tài khoản, Manager mở Tạo tài khoản nhân viên. Các màn hình tài khoản đi qua guard và stack hiện tại.

## Assets

| Asset | Nguồn |
| --- | --- |
| `assets/images/petcare-hero.webp` | Ảnh chó mèo tạo riêng cho dự án bằng OpenAI ImageGen. |
| `assets/images/sleeping-cat.webp` | Minh họa mèo ngủ tạo riêng bằng OpenAI ImageGen, có alpha. |
| `assets/images/google-g.png` | Google G từ [hướng dẫn nhận diện Google Identity](https://developers.google.com/identity/branding-guidelines). Dùng trong nút Google Sign-In. |
| `assets/fonts/Nunito.ttf`, `Inter.ttf` | [Nunito](https://fonts.google.com/specimen/Nunito) và [Inter](https://fonts.google.com/specimen/Inter) từ Google Fonts, giấy phép SIL OFL 1.1 đi kèm. |
| `assets/fonts/GoogleSans.ttf` | [Google Sans](https://fonts.google.com/specimen/Google+Sans) từ Google Fonts, bản Medium cục bộ dùng tập glyph Latin và tiếng Việt, SIL OFL 1.1 đi kèm. |
| Dấu chân trái tim, icon xác minh | Dấu chân vẽ trong Flutter. Icon chức năng dùng Material Icons. |

Xem [hướng dẫn áp dụng và đối chiếu ảnh tham chiếu](../../docs/DESIGN_SYSTEM.md).
