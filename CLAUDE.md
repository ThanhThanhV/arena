# CLAUDE.md — Học Viện Chiến Đấu (Academy Arena)

Web game đấu tướng theo lượt + treo máy AFK, màn hình dọc, tái hiện trung thực bản gốc Học Viện Bá Vương (HVBV). Chỉ Claude làm việc trên repo này. Giao diện, tài liệu và câu trả lời bằng tiếng Việt; chữ trong game xưng "bạn".

**Đầu mỗi chat:** đọc `PROJECT.md`, rồi `git status` và `git log --oneline -10`. Không đọc `docs/archive/` trừ khi cần tra lịch sử.

## Môi trường & lệnh
- Backend: Java 21 (`C:\Users\ADMIN\.jdks\ms-21.0.11`), Spring Boot 3.4, MySQL 8.4 khi chạy local, H2 khi test.
- Frontend: JS thuần ES modules tại `src/main/resources/static/classic/`, không có bước build.
- Chạy: `.\run-local.ps1` → http://localhost:8080
- Test: `mvn -B test` (không cần MySQL).
- Kiểm tra JS: `node --input-type=module --check < file.js` (bắt buộc chế độ module).
- Nhánh: `v2-classic`. Không chạm `master`.

## Quy tắc nghiệp vụ
1. **Logic và số liệu lấy 100% từ bảng gốc `TAB_*` + client Lua.** Phần server gốc không có trong APK thì ghi `QUY ƯỚC Qxx` trong `docs/BE_ORIGINAL_AUDIT.md`; không bịa rồi gọi là dữ liệu gốc. VIP mặc định = 0.
2. **Trao và trừ vật phẩm luôn qua `OriginalRewardService`** (`grant(...)`, trừ bằng `addStack(id, -n)`), theo `TAB_Item.id`:
   - `8001` Vàng (`gold`), `8002` Kim Cương (`gems`), `8005` EXP tướng (`heroExp`), `8006` Điểm Triệu Hồi (`summonPoints`), `1001` Đá Tiến Bậc (`breakthroughStones`), `1002`/`1003` Vé Triệu Hồi, `8004` EXP nhân vật (`TAB_RoleExp`), `8028` Mảnh Ấn Ký (đồng bộ 2 chiều `sigilShards` ↔ `original_item_stacks`).
   - Tướng `5001` → `OriginalHeroInstance`; Trang bị `4001..4004` → `OriginalEquipmentInstance`; Ấn Ký `7001` → `SigilInstance`; Chip Thiên Phú `9001` → `TalentItemInstance`; Bảo Khí `10001` → `RelicInstance`; còn lại → `original_item_stacks`.
3. **Giao diện dùng bố cục CSB gốc:** `openHvbvScreen('UIxxx')` / `mountHvbvScreen(...)` trong `engine/csb-ui.js`. Không tự dựng HTML nếu bản gốc có CSB. Không sót chữ Hán (`[\u4e00-\u9fff]`) hay thẻ `#C(`.
4. **Chỉ dùng hệ tướng gốc.** Không dùng lại 19 tướng prototype hay `/api/heroes/**`.
5. **Chỉ dùng tài sản hình ảnh đang có trong dự án.** Không tự vẽ, không tạo bằng AI, không tải hay liên kết ảnh từ bên ngoài. Thiếu ảnh thì báo chủ dự án, không tự thay bằng ảnh khác nguồn.

## Quy tắc kỹ thuật
- **DB:** `ddl-auto=update` → không xóa hoặc đổi tên cột/bảng khi chưa có migration. Chỉ thêm bảng mới hoặc cột nullable. Bảng mới theo người chơi phải đăng ký xóa trong `GuestCleanupService`.
- **Cache-bust:** sửa JS/CSS thì tăng số `v<N>` trong `templates/index.html`.
- **Phần tử bấm được trong CSB:** node `.hvu` mặc định `pointer-events: none`; cần `classList.add('hvu-clickable')` và `pointerEvents = 'auto'`.
- **Câu thông báo:** lấy câu gốc theo ID từ `TAB_Describe`, đừng tự viết.
- **Restart cổng 8080:** chỉ dừng đúng `java.exe` chạy `AcademyArenaApplication`, không tắt IntelliJ (`idea64.exe`).

## Nguồn gốc & công cụ
- APK giải nén (chỉ đọc): `C:\Users\ADMIN\Downloads\game\assets`; bản sao trong repo: `src/main/java/com/academy/arena/game/`.
  - Client Lua: `src/app/<module>/UI*.lua`, `src/app/cache/*.lua`. Bảng: `src/data/TAB_*.lua` (tên cột ở dòng `TAB_X[-1]`). Giao thức: `*_pb.lua`.
- Xuất CSB: `uv run --with pillow art-src\tools\csb_export.py C:\Users\ADMIN\Downloads\game\assets src\main\resources\static\assets\hvbv-pack <TenMan>.csb`
- Xuất bảng: `art-src/tools/hvbv_*_export.py`, `hvbv_original_tables.py` → `static/classic/data/original-*.json`, nạp qua bean `Original*Catalog`.
- Làm tính năng mới từ bản gốc: theo `docs/TINH_NANG_CHUA_LAM.md`.

## Git
- Chỉ commit khi được yêu cầu. Không chạy `git add -A`, `checkout`, `reset`, `stash`.
- Được phép commit tài sản APK (chủ dự án quyết định 2026-12-22). Giữ repo private.
- Commit message ghi rõ đã sửa gì và vì sao: đây là lịch sử thay cho worklog.

## Trước khi báo xong
1. Backend: `mvn -B test` đạt 0 Failures, 0 Errors; API mới phải có test tích hợp.
2. Frontend: kiểm tra cú pháp mọi file JS đã sửa.
3. Trình duyệt: 0 lỗi Console, 0 HTTP ≥ 400, 0 ảnh vỡ; xem ảnh chụp màn vừa sửa.
4. Bước nào chưa làm được thì nói rõ, không báo "xong".
5. Cập nhật `PROJECT.md` (ghi đè, không viết nhật ký); có quy ước mới thì thêm vào `docs/BE_ORIGINAL_AUDIT.md`.
