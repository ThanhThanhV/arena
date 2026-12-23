# Client Android (vỏ WebView)

App mở client classic từ server trong WebView toàn màn hình. Logic, dữ liệu và ảnh vẫn nằm ở server: sửa game không cần build lại APK.

## Cài và chạy thử trong mạng nhà
1. Trên PC: chạy `.\run-local.ps1`, rồi dùng `ipconfig` xem "IPv4 Address" của Wi-Fi/LAN (vd `192.168.1.5`).
2. Cho điện thoại kết nối cổng 8080, chỉ với mạng Private (PowerShell quyền Administrator, một lần):
   `New-NetFirewallRule -DisplayName "Academy Arena 8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Profile Private -Action Allow`
3. Chép `dist/HocVienChienDau.apk` sang điện thoại, mở file và cho phép cài từ nguồn này.
4. Mở app, gõ IP ở bước 1. App nhớ địa chỉ; muốn đổi thì bấm Back ở Thành Chính → "Đổi server".

## Cấu trúc
| File | Việc |
|---|---|
| `app/src/main/java/.../MainActivity.java` | Kết nối, WebView, màn lỗi, vòng đời |
| `app/src/main/java/.../ServerAddress.java` | Chuẩn hóa địa chỉ server người chơi gõ |
| `app/src/main/assets/back.js` | Nút Back: đóng màn trên cùng → về Thành Chính → hỏi thoát |
| `stubs/` | Lớp chỉ dùng lúc biên dịch, không vào APK |
| `signing/` | Khóa ký, git bỏ qua. **Giữ bản sao:** mất khóa thì bản mới không cài đè được |

## Build
`./build.sh` trên Ubuntu/WSL (gói cần cài ghi ở đầu file). Trước mỗi lần phát hành, tăng `versionCode` trong `AndroidManifest.xml`.

## Lưu ý
- `usesCleartextTraffic="true"` để dùng `http://` trong mạng nhà. Khi server đã có HTTPS thì bỏ đi.
- Màn mới có nút lùi tự gắn thì đặt `data-n="Button_back"` để nút Back của Android nhận ra.
