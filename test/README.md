# Bộ test frontend Mobile mới — 29/10/2026

Chạy từ thư mục repo khi Flutter đã có trong PATH:

```powershell
flutter pub get
flutter test
flutter analyze
flutter build bundle --debug --no-pub
```

`flutter_test` kiểm tra widget thật và Cubit/logic frontend thật. Fake repository chỉ thay ranh giới dữ liệu; lời gọi chưa được khai báo trong fake sẽ phát sinh lỗi thay vì tự trả thành công. Không gọi DB, PayOS, AI model, Firebase hoặc dùng tài khoản thật.

Mỗi testcase có ID `MOB-...` và loại N (hợp lệ), A (bất thường), B (biên). Không áp tỷ lệ hoặc số ca cố định cho mỗi function. Một test có thể kiểm tra nhiều giá trị trong cùng một quy tắc; số testcase là số lệnh `test`/`testWidgets` do runner thực thi.

Phạm vi chỉ Business: đăng nhập, chặn bấm trùng, thông báo Web-only cho SA/AA; hồ sơ doanh nghiệp; lời mời hội viên; checkout và lọc hóa đơn; danh thiếp; gửi tin và xóa lịch sử phía mình; khảo sát, biểu quyết, phân trang; xử lý mã điểm danh; hộp hỗ trợ; đọc thông báo; trợ lý AI. Có widget test màn đăng nhập 320×640 khi bàn phím mở.

Test điểm danh cấp Cubit dùng chuỗi QR giả để kiểm tra phân loại và gọi repository; không kiểm tra camera, chữ ký QR tại server hoặc phần cứng Android. Test chat chỉ xác minh hành vi client; việc bên kia giữ lịch sử cần kiểm tra tích hợp BE riêng.

Đây là kiểm tra tự động có chọn lọc ở frontend, không phải chứng nhận phủ hết các màn hình hay 173 function. Chưa chạy E2E trên A71, PayOS thật hoặc push thật. Build bundle không phải đóng gói/cài APK. Không có test cho SavedPost hoặc BusinessPostPolicy đã bỏ.
