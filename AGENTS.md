# AGENTS.md — Học Viện Chiến Đấu (Academy Arena)

> Hướng dẫn chung cho mọi AI agent (Claude, Gemini, ...) làm việc trên repo này. `CLAUDE.md` và `GEMINI.md` trỏ về file này.

Web game đấu tướng theo lượt + treo máy AFK, màn hình dọc. Giao diện và comment viết bằng **tiếng Việt**; hãy trả lời và viết text UI bằng tiếng Việt.

## Stack & cách chạy
- Java 21, Spring Boot 3.4 (Web, Thymeleaf, Data JPA, Security), MySQL 8.4; frontend là JS thuần (ES modules) + HTML5 Canvas, **không có bước build/bundler**.
- Chạy local: `.\run-local.ps1` (Windows; tự tìm JDK 21 tại `C:\Users\ADMIN\.jdks\ms-21.0.11` và Maven bundled của IntelliJ). DB đọc từ `DB_USERNAME` / `DB_PASSWORD`. Mở http://localhost:8080.
- Test: `mvn test` (dùng H2 in-memory qua `src/test/resources/application.properties`, không cần MySQL). CI: `.github/workflows/ci.yml` chạy `mvn -B test`.
- `spring.jpa.hibernate.ddl-auto=update` → **không đổi tên/xóa cột hoặc bảng** khi chưa có kế hoạch migrate dữ liệu người chơi.
- `academy.starter.test-mode` mặc định là `false` (kinh tế cân bằng) trong `application.properties`; bật khi test local bằng biến môi trường `ACADEMY_STARTER_TEST_MODE=true` (trong `src/test/resources/application.properties` đã bật sẵn `true` cho bộ test).

## Backend — `src/main/java/com/academy/arena/`
| Thư mục | Nội dung |
|---|---|
| `controller/` | REST API. `GameApiController` (`/api/...`: state, AFK, tướng, thiên phú, ấn, bảo khí, duel disk, trang bị, thần khí, đội hình, gacha, chiến dịch, codex); `PveApiController` (`/api/pve`), `ArenaApiController` (`/api/arena`), `GuildApiController`, `InventoryApiController`, `ShopApiController`, `QuestApiController`, `WelfareApiController`, `AuthApiController`; `ApiExceptionHandler` chuẩn hóa lỗi |
| `service/` | Logic game. Lớn nhất: `CombatEngineService` (mô phỏng trận phía server, trả về report cho canvas phát lại), `CombatUnit`, `StatCalculatorService` (tính chỉ số/lực chiến), `HeroService`, `CombatTeamBuilderService`, `PveModeService`, `ArenaService`, `GuildService`, `PlayerBootstrapService` (tạo tài khoản tân thủ) |
| `domain/catalog/` | Dữ liệu tĩnh: `GameCatalog` (17 tướng, 15 ải, thần khí), `HeroTemplate`, `SkillDefinition`, `StageDefinition` |
| `domain/entity/`, `repository/` | JPA entity + repository (player_profiles, hero_instances, formation_slots, ...) |
| `domain/enums/` | Hệ (`Faction`), vai trò, độ hiếm, hiệu ứng trạng thái, loại vật phẩm, ... |
| `dto/` | Request/response record |
| `security/` | Spring Security + session, guest cleanup |

Test trong `src/test/java/com/academy/arena/` (CombatEngine, API tích hợp theo Epic 7/8/9, Awakening, Talent, edge cases). Khi sửa logic chiến đấu/kinh tế, thêm hoặc cập nhật test tương ứng.

## Frontend — `src/main/resources/`
- `templates/index.html`: toàn bộ markup (một trang). Nạp CSS theo thứ tự và `js/app.js` (module).
- **Cache-busting:** tham số `?v=hvbvNNN` trên các `<link>/<script>` trong `index.html` và trên import `../api.js?v=...`, `../battle-canvas.js?v=...`, ... Khi đổi một file có `?v=`, tăng số version ở **mọi** chỗ import file đó (cùng một chuỗi URL — nếu hai nơi import cùng file với `?v=` khác nhau, trình duyệt sẽ nạp hai bản module riêng biệt). Các file trong `js/app/` và `js/battle/` import nhau không có `?v=`; dev server đặt `no-cache` nên luôn được kiểm tra lại.

### `static/js/app.js` + `static/js/app/*.js` (UI game)
`app.js` là entry: `bindEvents()` (mọi event listener) và `boot()`. Các module khác:
| File | Nội dung |
|---|---|
| `app/core.js` | `state` toàn cục, `assetLoader`, format số, `escapeHtml`, `showToast`, `withActionLock`, `refreshState` |
| `app/shell.js` | `renderAll`, `switchTab`, badge thông báo, header, Sảnh chính, AFK tick |
| `app/heroes.js` | Danh sách tướng, Đồ giám, Thần Khí |
| `app/hero-skills.js` | Sao/lửa bậc, thuật ngữ hiệu ứng, popup chi tiết kỹ năng |
| `app/hero-modal.js` | Modal chi tiết tướng & codex, canvas xem trước (`heroPreviewRenderer`) |
| `app/duel-disk.js` | Duel Disk |
| `app/formation.js` | `runAction`, màn Đội hình |
| `app/awaken-lab.js`, `app/awaken-modals.js` | Phòng Thức Tỉnh và các modal tiêu hao / xác nhận comic |
| `app/battle.js` | Gacha, chọn ải, HUD trận, `launchArenaReport` (`battleRenderer`), kết thúc trận |
| `app/pve.js` | Tháp, Tháp Hệ, Phó bản, Săn Boss |
| `app/pickers.js` | Popup chọn rương/tướng/set đỏ, tiện ích thiên phú |
| `app/upgrade-modals.js` | Thiên phú, nâng cấp trang bị/thần khí, ghép nhanh |
| `app/inventory.js`, `app/relics.js`, `app/bag-shop.js` | Túi đồ (trang bị, thiên phú, ấn), Bảo Khí, modal Túi đồ tổng & Cửa hàng |
| `app/social.js`, `app/account.js` | PvP & Bang Hội; Nhiệm vụ, Phúc lợi/VIP/Giftcode, Tài khoản |

Quy tắc module: mỗi file `export { ... }` ở cuối các tên mà file khác dùng. Biến `let` chỉ được gán lại trong chính module khai báo nó (import là read-only) — cần thì thêm hàm setter hoặc đưa vào `state`. Không import ngược `app.js` từ `app/*`.

### Canvas trận đấu
- `js/battle-canvas.js`: class `BattleCanvasRenderer` (constructor, camera, vòng lặp, `playReport`, `playHeroPreview`, `skipToEnd`). Cuối file gắn method từ các mixin vào prototype.
- `js/battle/shared.js` (hằng số, profile hoạt ảnh, easing), `timeline.js` (`_update`, batch, đánh thường, nội tại), `ultimate.js` (`_scheduleUltimateBatch`: dàn cảnh tuyệt kỹ từng tướng — một method rất dài), `special-batches.js` (thần khí, duel disk, spawn VFX), `render-world.js` (vẽ nền/VFX/banner), `render-units.js` (vẽ tướng, thanh máu).
- Method mới cho renderer: thêm vào mixin phù hợp (không cần đăng ký thêm). Mixin không được import `battle-canvas.js`.
- Khác: `idle-animator.js`, `gilgamesh-live.js`, `tohka-live.js` (idle live2D), `item-icons.js` (icon SVG), `asset-loader.js`, `api.js` (gọi REST, CSRF cookie).

### CSS — `static/css/game-0N-*.css`
Tách theo nhóm màn hình, **thứ tự nạp trong `index.html` là thứ tự cascade** (file sau ghi đè file trước). Style mới cho một màn hình nên đặt cuối file của màn hình đó; override toàn cục để ở `game-08-*`.

### Ảnh
Khóa ảnh trong `static/assets/assets-manifest.json`; thả file vào `assets/heroes|backgrounds|sprites|vfx|avatars/`. Thiếu ảnh thì canvas tự vẽ fallback.

## Quy ước làm việc
- Sau mỗi tính năng: cập nhật `BACKLOG.md` (đánh `[x]`, tiến độ, ngày cập nhật).
- Thêm một tướng mới thường chạm: `GameCatalog` (+ skill), `assets-manifest.json` + ảnh, VFX/tuyệt kỹ trong `js/battle/ultimate.js`, `HERO_ANIM_PROFILES` trong `js/battle/shared.js`.
- Khi tìm code UI: `grep -rn "tenHam" src/main/resources/static/js` thay vì đọc cả file.
- Kiểm tra trước khi báo xong: `mvn test`; với UI, mở http://localhost:8080 và xem console không có lỗi.
- Thay đổi frontend nên kiểm tra cả việc tách module: file nào bị import thì phải `export` tên đó.

## Làm việc nhiều agent (Claude + Gemini + người)
Repo này được nhiều AI agent cùng sửa. Không có kênh chat giữa các agent — **repo là kênh giao tiếp**:

1. **Bắt đầu phiên:** đọc file này, 3–5 mục cuối của `docs/AI_WORKLOG.md`, rồi chạy `git status` và `git log --oneline -10` để thấy agent trước đã đổi gì và còn gì chưa commit.
2. **Thay đổi chưa commit của người khác:** không ghi đè, không revert, không format lại. Nếu cần sửa cùng file, đọc bản hiện tại ngay trước khi sửa và chỉ sửa đúng đoạn cần.
3. **Đang làm gì:** ghi một dòng `🚧 Đang làm` trong `docs/AI_WORKLOG.md` (agent, việc, file sẽ chạm) trước khi bắt đầu việc lớn; xóa/đổi thành mục hoàn thành khi xong.
4. **Kết thúc phiên:** thêm một mục vào `docs/AI_WORKLOG.md` (mới nhất ở trên): đã làm gì, file chạm, kiểm tra gì (test/UI), việc dang dở & lưu ý cho agent sau. Cập nhật `BACKLOG.md` / `bugs.md` nếu liên quan.
5. **Commit:** commit nhỏ, theo từng việc, message có tiền tố agent: `[claude] ...`, `[gemini] ...`. Chỉ commit khi người dùng đồng ý. Không commit file người khác đang sửa dở.
6. **Hướng dẫn chung:** mọi quy ước dự án viết vào **file này (`AGENTS.md`)**. `CLAUDE.md` và `GEMINI.md` chỉ trỏ về đây — đừng thêm nội dung riêng vào hai file đó.
7. **Xuống dòng:** `.gitattributes` chuẩn hóa LF trong repo; đừng đổi CRLF/LF hàng loạt (tạo diff rác che mất thay đổi thật).

## Sản xuất hoạt ảnh nhân vật
Theo `docs/animation/ANIMATION_PROTOCOL.md`: Claude = Animation Director/QC (spec, prompt, chấm ảnh), Gemini = Sprite Artist (sinh ảnh theo prompt đã duyệt, báo cáo kèm giới hạn/sai lệch), người dùng = duyệt 5 cổng. Ràng buộc kỹ thuật, thư mục `art-src/animation/<key>/` và danh sách TBD: `docs/animation/STEP0_PRODUCTION_SETUP.md`. Không đổi thiết kế nhân vật; không đưa ảnh chưa duyệt vào `static/assets/`.
