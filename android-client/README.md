# Client Android (vỏ WebView)

App mở client classic từ server trong WebView toàn màn hình. Logic và dữ liệu nằm ở server; hình ảnh, âm thanh và bố cục đóng sẵn trong APK (`HocVienChienDau.apk`, ~860 MB). Bản `HocVienChienDau-lite.apk` (~100 KB) thì tải tất cả từ server.

Sửa game không cần build lại APK. Khi mở, app so CRC từng file với `/client/files.txt`; có file mới hoặc file đã sửa (kể cả tài nguyên gốc `/classic-game/`) thì hiện thanh "Đang tải bản cập nhật", tải hết một lần rồi lưu hẳn trong máy. Thoát giữa chừng thì lần sau tải tiếp. Thư mục tài nguyên hoàn toàn mới (chưa có trong APK) thì game tự tải khi cần. App chỉ kiểm tra lúc mở: đang chơi thì tắt hẳn rồi mở lại.

## Cài
Chép `dist/HocVienChienDau.apk` sang điện thoại, mở file và cho phép cài từ nguồn này. App vào thẳng `https://arena-academy.ap.vn`, người chơi không phải nhập địa chỉ. Đổi địa chỉ: sửa hằng `SERVER` trong `MainActivity.java` rồi build lại.

## Cấu trúc
| File | Việc |
|---|---|
| `app/src/main/java/.../MainActivity.java` | Kết nối, WebView, màn lỗi, vòng đời |
| `app/src/main/java/.../ServerAddress.java` | Nhận ra đường dẫn thuộc server game |
| `app/src/main/java/.../PackStore.java` | So với server, tải bản cập nhật, lưu trong máy (`files/pack`) |
| `app/src/main/java/.../LocalPack.java` | Trả tài nguyên trong máy cho WebView |
| `tools/add_assets.py` | Chọn và thêm tài nguyên vào APK lúc build |
| `app/src/main/assets/back.js` | Nút Back: đóng màn trên cùng → về Thành Chính → hỏi thoát |
| `stubs/` | Lớp chỉ dùng lúc biên dịch, không vào APK |
| `signing/` | Khóa ký, git bỏ qua. **Giữ bản sao:** mất khóa thì bản mới không cài đè được |

## Build
`GAME_DIR=/mnt/c/Users/ADMIN/Downloads/game/assets ./build.sh` trên Ubuntu/WSL (gói cần cài ghi ở đầu file); `LITE=1 ./build.sh` cho bản nhẹ. Trước mỗi lần phát hành, tăng `versionCode` trong `AndroidManifest.xml`.

## Lưu ý
- App chỉ dùng HTTPS (`usesCleartextTraffic="false"`), không vào được server `http://` trong mạng nhà.
- Màn mới có nút lùi tự gắn thì đặt `data-n="Button_back"` để nút Back của Android nhận ra.
