# AI Worklog — nhật ký bàn giao giữa các agent

Mỗi phiên làm việc thêm một mục **ở đầu danh sách** (mới nhất trên cùng). Giữ ngắn gọn. Quy trình: xem mục "Làm việc nhiều agent" trong `AGENTS.md`.

Mẫu:
```
## YYYY-MM-DD HH:MM — <Claude|Gemini|Người> — <tiêu đề ngắn>
- Đã làm:
- File chạm:
- Đã kiểm tra: (mvn test / mở UI / chưa kiểm tra)
- Dang dở / lưu ý cho agent sau:
```

---

## 2026-12-14 12:12 — Gemini — Sửa BUG-01…BUG-07 và cập nhật test tích hợp (`v1.0`)
- Đã làm:
  - `BUG-01`: thêm cột nullable `lastActiveAt` trong `PlayerProfile`, cập nhật throttle 60s trong `PlayerBootstrapService`, đổi truy vấn dọn Guest quá hạn sang `COALESCE(p.lastActiveAt, p.lastAfkClaimAt) < :cutoff`.
  - `BUG-02`: thêm `deleteByPlayerId` cho `SigilRepository`, `RelicRepository`, `DuelDiskProfileRepository`, `DuelMonsterRepository` và dọn sạch đầy đủ trong `GuestCleanupService.purgeOrphanGuest`.
  - `BUG-03`: dùng `findByIdForUpdate` (`PESSIMISTIC_WRITE`) ở cả `claimOrCreateProfileForRegistration` và `purgeOrphanGuest` để chống race condition giữa đăng ký và dọn Guest.
  - `BUG-04`: mặc định `academy.starter.test-mode=${ACADEMY_STARTER_TEST_MODE:false}` trong `application.properties` & `PlayerBootstrapService`, bật `true` riêng trong `src/test/resources/application.properties`.
  - `BUG-05`: chặn trùng `slotIndex` trong `FormationService.updateFormation` (trả `400 Bad Request`).
  - `BUG-06` & `BUG-07`: đồng bộ quy tắc quay ra bản thể + tách mảnh và số lượng **17 tướng** trong `BACKLOG.md`, `README.md`, `bugs.md`, `GameApiIntegrationTest` (đổi tên test `heroCodexReturnsAll17HeroesAndClaimsFirstTimeGemRewards`).
  - Cập nhật `Epic7ApiIntegrationTest` (`$.generalOffers` size `11` + kiểm thử mua/mở 4 gói quà Kim Cương tự chọn & ghép 50 mảnh) và thêm mới `V1BugFixesTest` (5 test cho `BUG-01`…`BUG-05`).
- File chạm: `PlayerProfile.java`, `PlayerProfileRepository.java`, `SigilRepository.java`, `RelicRepository.java`, `DuelDiskProfileRepository.java`, `DuelMonsterRepository.java`, `PlayerBootstrapService.java`, `GuestCleanupService.java`, `FormationService.java`, `application.properties`, `src/test/resources/application.properties`, `Epic7ApiIntegrationTest.java`, `GameApiIntegrationTest.java`, `V1BugFixesTest.java`, `BACKLOG.md`, `README.md`, `bugs.md`, `docs/AI_WORKLOG.md`.
- Đã kiểm tra: `mvn -B test` — **46/46 PASS (`0` fail, `0` error)**; `node --check` 32/32 file JS sạch (`0` lỗi import/export, `?v=` đồng bộ).
- Dang dở / lưu ý cho agent sau:
  - Cả nhóm file phối hợp của Claude (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `docs/AI_WORKLOG.md`, `.gitattributes`) và nhóm file sửa `BUG-01…07` của Gemini đều đang **chưa commit** trên `v1.0` — nên tách thành 2 commit riêng (`[claude] ...` và `[gemini] ...`) khi người dùng xác nhận.
  - Lưu ý `js/app/*.js` hiện có 38 vòng import vòng (chạy ổn vì chỉ gọi trong hàm hoisted), tránh đọc biến `const`/`let` imported ở top-level module.

## 2026-12-14 12:10 — Claude — Thiết lập phối hợp nhiều agent
- Đã làm: tạo `AGENTS.md` (chuyển toàn bộ nội dung `CLAUDE.md`, giữ các sửa đổi mới về test-mode & 17 tướng, thêm quy trình nhiều agent); `CLAUDE.md` và `GEMINI.md` giờ chỉ trỏ về `AGENTS.md`; tạo file worklog này; thêm `.gitattributes` (`* text=auto`) để hết diff rác CRLF/LF.
- File chạm: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `docs/AI_WORKLOG.md`, `.gitattributes`. Không chạm file nào khác.
- Lưu ý: lúc này working tree đang có thay đổi **chưa commit** của agent khác cho `bugs.md` BUG-01…07 (GuestCleanupService, PlayerBootstrapService, FormationService, các Repository, PlayerProfile, test Epic7/GameApi, `V1BugFixesTest.java` mới, `application.properties` test-mode). Claude không chạm vào các file đó.

## 2026-12-14 11:50 — Claude — Tách file frontend lớn (đã commit trong `c736f19`)
- Đã làm: `app.js` (10.2k dòng) → entry + 18 module `js/app/*.js`; `battle-canvas.js` (7k) → class lõi + mixin `js/battle/*.js`; `game.css` (14k) → `css/game-01…08-*.css` nạp theo thứ tự trong `index.html`. Code giữ nguyên từng câu lệnh (đã đối chiếu tự động). Thêm `cache-control no-cache` cho static.
- Đã kiểm tra: esbuild + ESLint sạch; mở game thật trên localhost:8080 — 7 tab, 7 màn ở Sảnh, modal tướng, 1 trận Tháp: không lỗi console.
- Dang dở: chưa xác nhận `mvn test` sau thay đổi; `battle/ultimate.js` (~1.8k dòng) và `app/hero-modal.js` (~1.4k) vẫn dài.
