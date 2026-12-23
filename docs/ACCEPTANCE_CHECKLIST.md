# Checklist nghiệm thu PetCare Identity

Dùng cơ sở dữ liệu và tài khoản **thử nghiệm**. Chuẩn bị schema OTP đã được trưởng nhóm cập nhật và cấu hình khóa `AccountOtp:HmacKey` riêng. Chuẩn bị một Admin, một Manager, một Staff và một Customer đã xác minh email, thêm hộp thư thử nghiệm để nhận mã. Giữ một tài khoản đích riêng cho thao tác khóa và đổi mật khẩu. Đọc README hai repository để chạy Backend và Mobile. Cấu hình SMTP thử nghiệm nếu kiểm tra các bước gửi email thật.

| Kiểm tra | Thao tác và dữ liệu mẫu | Kết quả mong đợi |
| --- | --- | --- |
| Splash và khôi phục | Mở khi chưa có phiên. Đăng nhập, đóng toàn bộ ứng dụng rồi mở lại. | Lần đầu đến Login. Lần sau xác thực lại với API và đến Home của role nếu phiên còn hợp lệ. |
| Lỗi kết nối | Khi có token đã lưu, tắt kết nối và mở ứng dụng. Bật lại, chọn Thử lại. | Thấy lỗi và nút thử lại. Phiên còn hiệu lực được khôi phục. |
| Login form | Bỏ trống trường hoặc dùng mật khẩu sai. Thử ẩn/hiện và bấm gửi liên tiếp khi đang tải. | Báo lỗi gần trường hoặc thông báo tiếng Việt. Nút gửi bị khóa trong khi gọi API. |
| Login cũ và mới | Đăng nhập bằng username, sau đó đăng xuất và đăng nhập bằng email của cùng tài khoản. | Cả hai cách vào đúng Home của tài khoản. |
| Quyền trên Home | Đăng nhập lần lượt bốn vai trò. | Admin có Quản lý tài khoản. Manager có Tạo tài khoản nhân viên. Staff và Customer có cài đặt cá nhân. |
| Hồ sơ và ownership | Mở Cài đặt tài khoản → Hồ sơ → Sửa hồ sơ. Đổi họ tên, số điện thoại và xóa địa chỉ. Làm mới và mở lại. | Giá trị lưu và hiện đúng, địa chỉ hiện Chưa cập nhật. Email, username, role và hồ sơ tài khoản khác giữ nguyên. |
| Đổi mật khẩu | Dùng mật khẩu hiện tại sai, mật khẩu mới quá ngắn hoặc xác nhận lệch. Thử lại với mật khẩu hợp lệ. | Lỗi rõ ràng. Thành công xóa phiên và yêu cầu đăng nhập bằng mật khẩu mới. |
| Đăng xuất và Back | Từ Cài đặt tài khoản, chọn Đăng xuất. Thử Hủy rồi Xác nhận. Bấm nút Back. | Hủy giữ phiên. Xác nhận về Login, Back không khôi phục Home hoặc Hồ sơ. |
| Đăng ký khách hàng | Tạo username/email duy nhất, họ tên, số điện thoại và mật khẩu đủ chính sách. Kiểm tra hộp thư. | Tài khoản là Customer. Đăng nhập bị chặn trước khi xác minh. Hộp thư nhận OTP 6 chữ số dùng trong 5 phút, email có nhận diện PetCare, cảnh báo bảo mật và bản plaintext. |
| Xác minh và gửi lại | Thử mã sai, rồi Gửi lại mã với email và mật khẩu đăng ký. Nhập mã đúng và thử dùng lại. | Mã sai bị từ chối. Mã đúng xác minh một lần và đăng nhập được. Mã cũ không xác minh lại sau khi tài khoản đã xác minh. |
| Email chưa cấu hình | Dùng cấu hình Development không có SMTP và thử đăng ký với một email mới. | Ứng dụng báo tính năng gửi mã chưa sẵn sàng. Backend từ chối trước khi lưu. |
| Admin tạo Manager | Trong Quản lý tài khoản, chọn Tạo tài khoản quản lý, nhập email test và mật khẩu tạm. Xác minh tài khoản mới. | Tài khoản là Manager, có audit, yêu cầu đổi mật khẩu sau khi đăng nhập. |
| Manager tạo Staff | Đăng nhập Manager có mật khẩu đã đổi. Chọn Tạo tài khoản nhân viên và nhập thông tin test. | Tài khoản là Staff và cần xác minh email. Manager chỉ có thao tác tạo Staff. |
| Danh sách Admin | Tìm tên hoặc username, lọc Staff/Locked, chuyển trang khi có hơn 20 bản ghi, thử bộ lọc không khớp. | Kết quả đúng bộ lọc, phân trang ổn định, có trạng thái danh sách trống và Thử lại khi lỗi. |
| Sửa tài khoản Admin | Từ danh sách mở một Staff, sửa thông tin liên hệ rồi quay lại danh sách. Mở chi tiết một Admin. | Staff cập nhật và danh sách làm mới. Tài khoản Admin chỉ đọc. |
| Khóa/mở khóa | Mở Staff đang đăng nhập trên thiết bị khác. Chọn Khóa, thử Hủy rồi xác nhận. Làm mới hồ sơ ở thiết bị Staff, sau đó mở khóa. | Hủy giữ trạng thái. Khóa làm token cũ bị từ chối. Mở khóa cho phép đăng nhập lại với token mới. Có audit cho từng thay đổi. |
| Buộc đổi mật khẩu | Admin yêu cầu đổi mật khẩu cho Staff đang đăng nhập. Staff thực hiện gọi API xác thực, đăng nhập lại rồi thử Back. | Phiên cũ bị từ chối. Home bị chặn đến khi đổi mật khẩu và đăng nhập lại. |
| Hiển thị | Bật theme tối, tăng cỡ chữ và mở bàn phím khi nhập form trên máy nhỏ/ngang. Dùng TalkBack hoặc VoiceOver kiểm tra nút chỉ có icon. | Nội dung và nút chính cuộn đến được, có label và focus, trạng thái có chữ ngoài màu. |

## PC-IDENTITY-06

| Kiểm tra | Thao tác và dữ liệu mẫu | Kết quả mong đợi |
| --- | --- | --- |
| Giới hạn Authentication | Dùng tài khoản test và lặp lượt đăng nhập sai bằng username và email từ cùng thiết bị trong một phút. | Hai phương thức chia sẻ ngân sách 12 request. Request vượt ngân sách trả 429 và UI đề nghị thử lại sau. |
| Cooldown và thu hồi mã xác minh | Vừa nhận mã thì bấm gửi lại. Sau 60 giây gửi lại và thử dán mã cũ rồi mã mới. | Lần đầu báo cooldown, mã cũ bị từ chối sau khi gửi lại, mã mới xác minh được một lần. |
| SMTP timeout và lỗi sau khi lưu | Trong môi trường test mô phỏng SMTP phản hồi chậm hoặc từ chối xác thực. Đăng ký, khôi phục cấu hình và đợi cooldown. | App báo lỗi gửi và mở luồng xác minh với thông tin đăng ký. Gửi lại rồi xác minh thành công. Log chỉ ghi loại lỗi và mã trạng thái phù hợp. |
| Quên mật khẩu | Yêu cầu mã cho email đã đăng ký, đang khóa và email chưa đăng ký. Thử Gửi lại sau khi bộ đếm về 0. | Cùng thông báo tiếp nhận trung tính. Chỉ email đủ điều kiện nhận mã. |
| Đặt lại mật khẩu | Dùng mã hợp lệ, thử xác nhận sai, rồi sửa và gửi. Thử mã cũ lần nữa. | Xác nhận sai báo tại trường. Thành công đưa về Login. Mã đã sử dụng bị từ chối. |
| JWT và audit | Trước khi reset, đăng nhập cùng tài khoản thử trên thiết bị thứ hai. Reset ở thiết bị thứ nhất, làm mới hồ sơ ở thiết bị thứ hai. | JWT cũ không hợp lệ. JWT mới hoạt động với mật khẩu mới. Audit ghi `PASSWORD_RESET` cùng tài khoản, không chứa thông tin xác thực. |
| Tài khoản khóa hoặc mã hết hạn | Khóa tài khoản đã nhận mã reset. Thử dùng mã khi khóa, rồi thử lại sau khi mở khóa. Ở tài khoản khác, thử mã xác minh đã quá 5 phút. | Từ chối mã reset cũ và OTP hết hạn. JWT phát hành trước khi khóa bị từ chối. |
| Giới hạn OTP | Với email chờ xác minh, nhập mã sai 5 lần rồi thử mã đúng. Gửi lại sau 60 giây và nhập sai thêm 5 lần trong cùng cửa sổ 15 phút. | Mã bị thu hồi ở lượt sai thứ 5, và sau 10 lượt sai hệ thống chặn cấp mã mới trong cửa sổ giới hạn. |
| Chuyển đổi mã cũ | Dùng mã 43 ký tự đã phát hành trên app mới, sau đó dùng Gửi lại mã. | Form từ chối mã cũ. Mã 6 chữ số mới xác minh được. |
| Google Customer mới | Chuẩn bị OAuth và HTTPS, dùng Gmail/Workspace chưa có trong PetCare. Chọn Google, đăng nhập, đăng xuất rồi đăng nhập lại bằng cùng tài khoản Google. | Vào Home Customer. Lần sau nhận đúng hồ sơ đã tạo với Google `sub`. |
| Google và tài khoản có sẵn | Thử Google bằng email trùng một tài khoản PetCare đang dùng mật khẩu, gồm một tài khoản nội bộ trong môi trường test. | App yêu cầu dùng cách đăng nhập ban đầu. Quyền và liên kết cũ giữ nguyên. |
| Nhập và dán mã | Tăng cỡ chữ, mở bàn phím, xoay ngang. Dán mã có số 0 đầu và có khoảng trắng hoặc xuống dòng. Thử xóa chữ số cuối rồi gõ lại. | Nút và thông báo cuộn đến được. Sáu ô phản ánh nội dung của một trường nhập. Mã giữ số 0 ở đầu. |

