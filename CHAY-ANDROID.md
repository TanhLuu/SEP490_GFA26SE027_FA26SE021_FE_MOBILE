# Chạy app Android trên điện thoại thật (không dùng emulator)

Áp dụng cho máy dev Windows hiện tại:

| Thành phần | Đường dẫn |
|---|---|
| Flutter | `E:\WorkDev\flutter` |
| Android SDK | `E:\WorkDev\Android\Sdk` |
| Android Studio | `E:\WorkDev\Android\AndroidStudio` |

Lệnh bên dưới dùng Git Bash. Nếu dùng PowerShell, xem phần 6.

## 1. Chuẩn bị một lần

1. Trỏ Flutter tới SDK (đã làm trên máy này; máy khác thì chạy lại):
   ```bash
   export PATH="/e/WorkDev/flutter/bin:$PATH"
   flutter config --android-sdk "E:\WorkDev\Android\Sdk" --android-studio-dir "E:\WorkDev\Android\AndroidStudio"
   flutter doctor --android-licenses   # bấm y để chấp nhận license, nếu doctor nhắc
   ```
2. Trên điện thoại:
   - Vào **Cài đặt → Thông tin điện thoại → Thông tin phần mềm**, chạm 7 lần vào **Số hiệu bản tạo** để bật **Tùy chọn nhà phát triển**.
   - Trong **Tùy chọn nhà phát triển**, bật **Gỡ lỗi USB**.
   - Cắm cáp USB. Khi điện thoại hỏi **Cho phép gỡ lỗi USB?**, chọn **Luôn cho phép từ máy tính này**.
3. Kiểm tra máy tính đã thấy điện thoại:
   ```bash
   /e/WorkDev/Android/Sdk/platform-tools/adb.exe devices -l
   ```
   Phải có một dòng trạng thái `device`, ví dụ `R58N83ZAHZF device ... model:SM_A715F`. Nếu là `unauthorized`, mở khóa điện thoại và chấp nhận hộp thoại gỡ lỗi.

## 2. Chạy BE và Gateway

App gọi mọi API qua API Gateway. Gateway nghe tại:

| Cổng | Giao thức | Dùng cho điện thoại? |
|---|---|---|
| `5000` | HTTPS, chứng chỉ dev | Không: điện thoại không tin chứng chỉ dev |
| `5001` | HTTP | **Có, dùng cổng này** |

Kiểm tra gateway đang chạy:
```bash
curl http://127.0.0.1:5001/iam/api/system/info
# {"service":"IAM","status":"Running"}
```

## 3. Nối cổng qua cáp USB

Gateway chỉ nghe trên `127.0.0.1` của máy tính. `adb reverse` cho điện thoại gọi `127.0.0.1:5001` và đi thẳng về máy tính qua cáp:
```bash
/e/WorkDev/Android/Sdk/platform-tools/adb.exe reverse tcp:5001 tcp:5001
/e/WorkDev/Android/Sdk/platform-tools/adb.exe reverse --list   # thấy: tcp:5001 tcp:5001
```
Mỗi lần **rút cáp, khởi động lại điện thoại hoặc khởi động lại adb** thì phải chạy lại lệnh này.

## 4. Chạy app

```bash
cd /e/Project/SEP490/SEP490_GFA26SE027_FA26SE021_FE_MOBILE
export PATH="/e/WorkDev/flutter/bin:$PATH"
flutter pub get
flutter devices          # ghi lại mã thiết bị, ví dụ R58N83ZAHZF
flutter run -d R58N83ZAHZF \
  --dart-define=API_GATEWAY_URL=http://127.0.0.1:5001 \
  -P kotlin.incremental=false -P kotlin.compiler.execution.strategy=in-process
```

- `API_GATEWAY_URL` bắt buộc; app không có địa chỉ mặc định. Bản debug cho phép `http`; bản release chỉ nhận `https`.
- Hai tham số `-P kotlin...` tránh lỗi cache incremental của Kotlin trên Windows (dự án ở ổ E:, Pub cache ở ổ C:).
- Lần build đầu mất vài phút. Khi đang chạy, gõ trong terminal:
  - `r`: hot reload;
  - `R`: hot restart;
  - `q`: thoát.
- Muốn tắt push FCM thì thêm `--dart-define=FCM_ENABLED=false`. Nếu có `android/app/google-services.json`, push được build kèm (xem `FCM-ANDROID.md`).

Chỉ build APK để cài tay:
```bash
flutter build apk --debug --dart-define=API_GATEWAY_URL=http://127.0.0.1:5001 \
  -P kotlin.incremental=false -P kotlin.compiler.execution.strategy=in-process
/e/WorkDev/Android/Sdk/platform-tools/adb.exe install -r build/app/outputs/flutter-apk/app-debug.apk
```
APK này vẫn cần bước 3 (`adb reverse`) mới gọi được BE.

## 5. Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| `flutter devices` không thấy điện thoại | Kiểm tra `adb devices`. Đổi cáp hoặc cổng USB; đặt chế độ USB là **Truyền tệp**; chấp nhận hộp thoại gỡ lỗi. |
| `Unable to locate Android SDK` | Chạy lại bước 1.1 (`flutter config --android-sdk ...`). |
| `Some Android licenses not accepted` | `flutter doctor --android-licenses`. |
| App mở nhưng báo không kết nối được máy chủ | Gateway chưa chạy (kiểm tra bằng `curl` ở bước 2), hoặc mất `adb reverse` (chạy lại bước 3), hoặc đang dùng nhầm cổng 5000. |
| Lỗi Kotlin `incremental cache` hoặc `Could not close incremental caches` | Giữ hai tham số `-P kotlin...`; nếu vẫn lỗi, chạy `flutter clean` rồi build lại. |
| Lỗi `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Gỡ bản app cũ trên điện thoại (khác chữ ký) rồi chạy lại. |

## 6. PowerShell (nếu không dùng Git Bash)

```powershell
$env:Path = "E:\WorkDev\flutter\bin;E:\WorkDev\Android\Sdk\platform-tools;" + $env:Path
adb reverse tcp:5001 tcp:5001
cd E:\Project\SEP490\SEP490_GFA26SE027_FA26SE021_FE_MOBILE
flutter run -d R58N83ZAHZF --dart-define=API_GATEWAY_URL=http://127.0.0.1:5001 -P kotlin.incremental=false -P kotlin.compiler.execution.strategy=in-process
```
