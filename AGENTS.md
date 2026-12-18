# AGENTS.md — Học Viện Chiến Đấu (Academy Arena — `v2-classic`)

> Hướng dẫn chung cho mọi AI agent (Claude, Gemini, ChatGPT, ...) làm việc trên repo này. `CLAUDE.md` và `GEMINI.md` trỏ về file này.

Web game đấu tướng theo lượt + treo máy AFK màn hình dọc, tái hiện trung thực bản gốc **Học Viện Bá Vương (HVBV)** từ APK đã giải nén (`C:\Users\ADMIN\Downloads\game\assets`). Giao diện, tài liệu và câu trả lời đều bằng **tiếng Việt** (xưng "bạn").

---

## 1. Stack, môi trường & lệnh chạy
- **Backend:** Java 21 (`C:\Users\ADMIN\.jdks\ms-21.0.11`), Spring Boot 3.4 (Web, Thymeleaf, Data JPA, Security), MySQL 8.4 khi chạy local / H2 in-memory khi chạy test.
- **Frontend:** JS thuần (ES modules, **không có bước build/bundler**) nằm tại `src/main/resources/static/classic/`.
- **Chạy local (Windows PowerShell 5.1):**
  - `.\run-local.ps1` hoặc `mvn -B spring-boot:run "-Dspring-boot.run.arguments=--server.port=8080"`.
  - Mở `http://localhost:8080/`.
- **Chạy test:** `mvn -B test` (dùng H2 qua `src/test/resources/application.properties`, không cần MySQL). CI: `.github/workflows/ci.yml`.
- **Kiểm tra cú pháp JS:** `node --input-type=module --check < file.js` (bắt buộc chế độ module).
- **Database:** `spring.jpa.hibernate.ddl-auto=update` → **tuyệt đối không xóa hoặc đổi tên cột/bảng** khi chưa có migration. Khi mở rộng, chỉ thêm bảng hoặc cột nullable mới.
- **Nhánh làm việc:** `v2-classic` (không chạm `master`).

---

## 2. Nguồn tham chiếu APK gốc & công cụ xuất dữ liệu
- **APK giải nén (chỉ đọc, KHÔNG commit):** `C:\Users\ADMIN\Downloads\game\assets` (và bản sao nội bộ trong repo đã bị đánh dấu không commit).
  - Client Lua: `src/app/<module>/UI*.lua` và cache dùng chung `src/app/cache/*.lua` (`LocalData.lua`, `HeroCache.lua`, `ItemCache.lua`).
  - Bảng dữ liệu: `src/data/TAB_*.lua` (tên cột nằm ở dòng `TAB_X[-1]`).
  - Giao thức gốc: `src/app/.../*_pb.lua` (tên REQ/ACK).
- **Xuất bố cục CSB gốc → JSON + texture:**
  - `uv run --with pillow art-src\tools\csb_export.py C:\Users\ADMIN\Downloads\game\assets src\main\resources\static\assets\hvbv-pack <TenMan>.csb`
  - Đầu ra JSON tại `src/main/resources/static/assets/hvbv-pack/ui/layouts/<TenMan>.json`.
- **Xuất bảng `TAB_*` → JSON:**
  - Các script Python trong `art-src/tools/hvbv_*_export.py` / `hvbv_original_tables.py` đọc `TAB_*.lua` và xuất vào `src/main/resources/static/classic/data/original-*.json`, nạp ở BE qua các bean `Original*Catalog`.
- **Không commit tài sản bản quyền APK** (`static/assets/hvbv-pack/**`, `static/classic-game/**`, `src/main/java/com/academy/arena/game/**`).

---

## 3. Quy tắc nghiệp vụ cốt lõi (Phần 0)
1. **Logic & số liệu lấy 100% từ bảng gốc `TAB_*` + client Lua.**
   - Mọi phần server gốc không nằm trong APK (chu kỳ, tỉ lệ bù offline, quy đổi nạp tiền sang Kim Cương…) phải ghi rõ thành mục **`QUY ƯỚC Qxx`** trong `docs/BE_ORIGINAL_AUDIT.md`.
   - VIP mặc định = `0` cho mọi người chơi.
2. **Trao & tiêu hao vật phẩm chuẩn `TAB_Item.id` qua `OriginalRewardService`:**
   - Map sang cột `PlayerProfile`: `8001` Vàng (`gold`), `8002` Kim Cương (`gems`), `8005` EXP tướng (`heroExp`), `8006` Điểm Triệu Hồi (`summonPoints`), `1001` Đá Tiến Bậc (`breakthroughStones`), `1002`/`1003` Vé Triệu Hồi, `8004` EXP nhân vật (`TAB_RoleExp`), `8028` Mảnh Ấn Ký (đồng bộ 2 chiều `sigilShards` ↔ `original_item_stacks`).
   - Thẻ tướng (`5001`) → `OriginalHeroInstance`; Trang bị (`4001..4004`) → `OriginalEquipmentInstance`; Ấn Ký (`7001`) → `SigilInstance`; Chip Thiên Phú (`9001`) → `TalentItemInstance`; Bảo Khí (`10001`) → `RelicInstance`; còn lại → `original_item_stacks`.
3. **100% giao diện dùng bố cục CSB gốc:** `openHvbvScreen('UIxxx')` / `mountHvbvScreen(...)` trong `static/classic/engine/csb-ui.js`. Không để sót chữ Hán (`[\u4e00-\u9fff]`) hay thẻ màu thô `#C(`.
4. **Hệ tướng canonical 100%:** Tân thủ & `/api/state` không dùng 19 tướng prototype; Classic FE không còn `core/hero-map.js` hay gọi `/api/heroes/**`.

---

## 4. Kiến trúc Backend (`src/main/java/com/academy/arena/`)
| Gói | Nội dung chính |
|---|---|
| `config/` | `ClassicClientConfig` (ánh xạ `/classic/v*/**` → `classpath:/static/classic/**` để cache-bust đồng bộ toàn bộ ES modules; map `/classic-game/**` → thư mục APK cục bộ) |
| `controller/` | REST API gốc (`/api/original/**`, `/api/original-heroes/**`, `/api/original-hero-progression/**`) cho Chiến dịch, Tháp, Tháp Hệ, Phó Bản Ngày, Cung Hades, Đấu Trường, Phái Cử, Tầm Bảo, Thần Khí, Bang Hội, Hoạt Động/Thợ Săn/Chiến Lệnh, Thánh Đường, Duel Disk, Tiếp Ứng, Nhiệm Vụ, Túi Đồ, Cửa Hàng, Thư, Giải Phóng 13–23★, Phụ Linh/Đúc Hồn, C10 Loadout; cùng `/api/state`, `/api/auth`, `/api/chat`, `/api/friends`, `/api/rank`, `/api/guild`, `/api/guide` |
| `domain/catalog/` | Các `Original*Catalog` nạp dữ liệu JSON xuất từ APK (`OriginalHeroCatalog`, `OriginalHeroSourceCatalog`, `OriginalHeroProgressionCatalog`, `OriginalItemCatalog`, `OriginalEquipmentCatalog`, `OriginalC10Catalog`, `OriginalCampaignCatalog`, `OriginalPveCatalog`, `OriginalArenaCatalog`, `OriginalGuildCatalog`, `OriginalActivityCatalog`, `OriginalHallowsCatalog`, `OriginalDuelDiskCatalog`, `OriginalSupportCatalog`, ...) |
| `service/` | `CombatEngineService`, `CombatTeamBuilderService`, `OriginalHeroStatCalculatorService`, `OriginalHeroInstanceProgressionService`, `OriginalHeroAwakeningService`, `OriginalHeroLiberationService`, `OriginalHeroLoadoutService`, `OriginalRewardService`, `OriginalDropService`, và các `Original*Service` tương ứng từng hệ thống |
| `domain/entity/`, `repository/` | JPA entities & Spring Data repositories |
| `security/` | Spring Security session + CSRF + `GuestCleanupService` |

---

## 5. Kiến trúc Frontend Classic (`src/main/resources/`)
- **`templates/index.html`:** Nạp Spine WebGL runtime (`spine-webgl-3.5.51.js`) và entry module `<script type="module" src="/classic/v<N>/main.js"></script>`.
  - **Cache-busting:** tăng số `v<N>` trong `templates/index.html` (ví dụ `v71` → `v72`) — `ClassicClientConfig` tự định tuyến mọi import tương đối trong `/classic/v<N>/**` giúp bust cache toàn bộ 52 ES modules cùng lúc mà không cần gắn `?v=` lẻ tẻ.
- **`static/classic/core/`:**
  - `api.js` (toàn bộ client REST + CSRF + dedup cache), `state.js` (trạng thái toàn cục, `refreshState`, `showToast`, `withActionLock`, `fmtCompact`), `confirm.js`, `guide.js`.
- **`static/classic/engine/`:**
  - `csb-ui.js` (trình dựng bố cục CSB gốc `openHvbvScreen`, `mountHvbvScreen`, `itemCell`, `setOriginalStars`, `uiTex`), `spine-stage.js` (WebGL Spine 3.5 stage), `audio.js` (WebAudio BGM/SFX/Voice), `icon-pack.js`, `icons.js`.
- **`static/classic/screens/`:** 40 màn hình chuyên biệt (`heroes.js`, `original-hero-tabs.js`, `original-hero-popups.js`, `liberation-next.js`, `equip-soul.js`, `bag.js`, `battle.js`, `hook.js`, `line.js`, `tower.js`, `race-tower.js`, `purgatory.js`, `adventure.js`, `arena.js`, `guild.js`, `guild-original.js`, `activity.js`, `hallows.js`, `dueldisk.js`, `support.js`, `magic.js`, `treasure.js`, `risks.js`, `summon.js`, `faction-summon.js`, `research.js`, `resonance.js`, `hero-upload.js`, `forge.js`, `sigil.js`, `talent.js`, `friends.js`, `chat.js`, `rank.js`, `account.js`, `map.js`, `itemtips.js`, `stage-clear-box.js`, `original-codex-skin.js`, `misc.js`).
- **`static/classic/data/`:** Các file `original-*.json` xuất từ bảng `TAB_*` của APK.

---

## 6. Kiểm thử & nghiệm thu bắt buộc
1. **Backend:** `mvn -B test` — phải đạt **0 Failures, 0 Errors** (gồm cả `FullGameE2ERegressionTest` hồi quy toàn luồng trên H2).
2. **Frontend tĩnh:** `node --input-type=module --check < file.js` cho mọi file JS sửa; đảm bảo `target/classes` đồng bộ khi test live.
3. **Trình duyệt live (`http://localhost:8080/`):**
   - `0` lỗi Console / Page error, `0` HTTP `>= 400`, `0` ảnh vỡ (`naturalWidth === 0`), `0` chữ Hán (`[\u4e00-\u9fff]`), `0` thẻ `#C(`.
   - Chụp và xem trực tiếp ảnh màn hình mọi màn/popup vừa sửa để kiểm tra chồng chữ/cắt biên trước khi báo xong.

---

## 7. Phối hợp nhiều AI agent (Claude + Gemini + ChatGPT + người)
1. **Đầu phiên:** đọc `AGENTS.md`, `git status`, `git log --oneline -10` và phần cuối `docs/AI_WORKLOG.md`.
2. **Không ghi đè công việc song song:** không chạy `git add -A`, `git checkout`, `git reset`, `git stash`. Luôn đọc `templates/index.html` và cuối `core/api.js` ngay trước khi sửa.
3. **Không tắt IntelliJ (`idea64.exe`):** khi cần restart cổng 8080, chỉ dừng đúng tiến trình `java.exe` chạy `AcademyArenaApplication`.
4. **Cập nhật tài liệu:** sau mỗi hạng mục xong, cập nhật `docs/KE_HOACH_CHATGPT.md`, `docs/BE_ORIGINAL_AUDIT.md` (kèm `QUY ƯỚC` nếu có) và `docs/TONG_HOP_CHUC_NANG_HVBV.md`.
5. **Commit:** chỉ commit khi người dùng yêu cầu; không commit file người khác đang sửa dở và không commit tài sản APK bị ignore.
