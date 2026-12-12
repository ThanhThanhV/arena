# BACKLOG V2 — Premium UI Redesign (Academy Arena)

> Phạm vi: redesign toàn bộ giao diện desktop + mobile, giữ nguyên nghiệp vụ/gameplay/API/backend.  
> Nhánh triển khai: `master` (theo chỉ định của chủ repo).  
> Quy tắc: triển khai tuần tự theo phase; sau mỗi task cập nhật trạng thái, commit, kết quả kiểm thử và vấn đề còn tồn tại ngay trong file này.

## 1. Mục tiêu và nguyên tắc

- [ ] Chuyển UI hiện tại sang phong cách **Premium Anime Fantasy Gacha RPG**.
- [ ] Thiết kế responsive thực sự cho mobile, tablet và desktop; không kéo dài giao diện mobile thành desktop.
- [ ] Tái sử dụng portrait, spritesheet, background, VFX và icon hiện có; chỉ bổ sung asset khi có lý do rõ ràng.
- [ ] Giữ nguyên API contract, dữ liệu, luật chiến đấu, xác suất/pity Gacha, tính toán AFK, điều kiện đội hình, tiêu hao vật phẩm, PvP, Guild, auth/session.
- [ ] Không tính toán authoritative gameplay state ở frontend.
- [ ] Không xóa chức năng đang có chỉ vì chưa có vị trí hiển thị mới; mọi chức năng phải có đường điều hướng rõ ràng.
- [ ] Không coi BL-46, BL-47, BL-49 trong `BACKLOG.md` là đã hoàn thành; V2 chỉ quản lý redesign UI.

### Hướng thẩm mỹ

- Chủ đề: Anime Fantasy / Academy / Premium RPG.
- Màu nền: Midnight Navy `#080D1B`; surface `#111A30`; card `#18233B`.
- Điểm nhấn: Gold `#D8AD55`, Light Gold `#F5D88A`; Blue `#4BA8E8`; Purple `#9672DF`.
- Text: Primary `#F3F4F8`; Secondary `#A8B2C7`; Success `#55C98B`; Danger `#E66B78`.
- Rarity: R/SR/SSR có màu và khung nhất quán trên danh sách, chi tiết, triệu hồi và kết quả.
- Hiệu ứng có kiểm soát; ưu tiên độ rõ ràng, tốc độ tải và khả năng đọc trên màn hình nhỏ.

### Breakpoints mục tiêu

| Kích thước | Trải nghiệm |
|---|---|
| < 600px | Mobile, bottom navigation |
| 600–899px | Tablet, bố cục co giãn |
| 900–1279px | Desktop compact, sidebar thu gọn |
| >= 1280px | Desktop đầy đủ, layout nhiều cột |

## 2. Trạng thái tổng thể

- **Tổng task:** 39
- **DONE:** 3
- **IN_PROGRESS:** 1
- **TODO:** 35
- **BLOCKED:** 0

| Phase | Nội dung | Trạng thái | Ước lượng |
|---|---|---|---:|
| P0 | Khảo sát, baseline và chốt quy chuẩn | IN_PROGRESS | 0.5 ngày |
| P1 | Design system & responsive foundation | IN_PROGRESS | 2–3 ngày |
| P2 | Lobby & navigation | TODO | 2–3 ngày |
| P3 | Hero ecosystem | TODO | 3–5 ngày |
| P4 | Gameplay screens | TODO | 3–5 ngày |
| P5 | Economy & Social | TODO | 2–4 ngày |
| P6 | Polish & regression QA | TODO | 2–3 ngày |

Ước lượng là kế hoạch sơ bộ, cần điều chỉnh theo độ phức tạp thực tế và kết quả kiểm thử.

---

## P0 — Khảo sát, baseline và chốt quy chuẩn

- [x] `V2-001` Ghi nhận HEAD, cấu trúc template/CSS/JS, các màn hình và luồng điều hướng hiện tại.
  - Nghiệm thu: có baseline commit và danh sách khu vực UI/entry point.
- [ ] `V2-002` Kiểm kê chức năng đang có theo màn hình; lập mapping chức năng cũ → vị trí mới.
  - Nghiệm thu: không bỏ sót chức năng từ Epic 1–9.
- [x] `V2-003` Chốt design tokens, breakpoints, nguyên tắc accessibility và reduced motion.
  - Nghiệm thu: có bộ quy chuẩn dùng chung cho tất cả phase.

## P1 — Design System & Responsive Foundation

- [x] `V2-004` Tách design tokens: màu, typography, spacing, radius, shadow, z-index, motion.
  - Dự kiến: `static/css/tokens.css`.
- [ ] `V2-005` Chuẩn hóa base styles, typography, focus state, button, input, badge, card, tooltip.
  - Nghiệm thu: component có trạng thái default/hover/active/disabled/focus.
- [ ] `V2-006` Thiết kế app shell desktop: topbar, sidebar, main viewport, activity rail.
  - Nghiệm thu: desktop không còn bị giới hạn trong khung phone 480px.
- [ ] `V2-007` Chuẩn hóa mobile shell và bottom navigation.
  - Nghiệm thu: không che nội dung, hỗ trợ safe-area, không phát sinh scroll ngang.
- [ ] `V2-008` Xây responsive rules cho tablet, desktop compact và desktop wide.
  - Nghiệm thu: kiểm tra ở 360/390/430/768/1024/1280/1440/1920px.
- [ ] `V2-009` Chuẩn hóa modal, drawer, overlay, toast, loading, empty và error states.
  - Nghiệm thu: modal không tràn viewport; đóng/mở không để sót overlay.
- [~] `V2-010` Thiết lập reduced-motion, keyboard focus và độ tương phản cơ bản.
  - Nghiệm thu: thao tác chính dùng được bằng bàn phím; tôn trọng `prefers-reduced-motion`.

## P2 — Lobby & Navigation

- [ ] `V2-011` Redesign Lobby desktop với hero showcase, resource bar và activity panel.
- [ ] `V2-012` Redesign Lobby mobile, giữ CTA chiến đấu và AFK dễ tiếp cận.
- [ ] `V2-013` Thiết kế topbar/resource bar cho vàng, EXP, đá, kim cương, vé, VIP, tài khoản.
- [ ] `V2-014` Thiết kế điều hướng desktop sidebar và mobile bottom navigation.
- [ ] `V2-015` Gom nhiệm vụ, AFK, phúc lợi, sự kiện và thông báo thành activity surfaces.
- [ ] `V2-016` Kiểm tra toàn bộ entry point cũ: Shop, Inventory, Quest, PvP, Guild, Welfare, Account.

Nghiệm thu P2: mọi chức năng cũ truy cập được; refresh/đăng nhập lại không làm sai màn hình hoặc trạng thái.

## P3 — Hero Ecosystem

- [ ] `V2-017` Redesign Hero Collection: grid/list, filter hệ/vai trò/rarity, sort, trạng thái đội hình.
- [ ] `V2-018` Redesign Hero Detail: artwork, stats, skills, equipment, artifact.
- [ ] `V2-019` Chuẩn hóa Hero Card, portrait crop, rarity frame, level/star/power badges.
- [ ] `V2-020` Redesign Codex và chi tiết Codex.
- [ ] `V2-021` Redesign Equipment: danh sách, slot, cường hóa, ghép bậc, set bonus.
- [ ] `V2-022` Redesign Artifact: thông tin, nâng cấp và kỹ năng kích hoạt.
- [ ] `V2-023` Redesign Formation desktop/mobile, đội hình 5 ô theo dữ liệu hiện hữu.
- [ ] `V2-024` Kiểm thử nâng cấp, đột phá, tăng sao, tái sinh, đổi trang bị và lưu đội hình.

Nghiệm thu P3: không thay đổi công thức chỉ số, điều kiện nâng cấp, tiêu hao tài nguyên hoặc validation đội hình.

## P4 — Gameplay Screens

- [ ] `V2-025` Redesign Summon: banner, pity progress, cost, x1/x10, rates và history.
- [ ] `V2-026` Redesign Summon result: rarity reveal, duplicate conversion, reward summary.
- [ ] `V2-027` Redesign Campaign/stage selection và thông tin thưởng.
- [ ] `V2-028` Redesign Tower, Tower by faction, Daily Dungeon và Boss modes.
- [ ] `V2-029` Redesign Battle HUD desktop/mobile, giữ canvas ratio và mapping tọa độ.
- [ ] `V2-030` Redesign Battle result, replay, next stage và battle log.
- [ ] `V2-031` Regression combat: speed, skip, turn order, HP/energy, VFX, win/lose, retry/next.
  
Nghiệm thu P4: không thay đổi Combat Engine, kết quả trận, phần thưởng, pity hoặc điều kiện mở màn.

## P5 — Economy & Social

- [ ] `V2-032` Redesign Inventory, item detail và chọn rương.
- [ ] `V2-033` Redesign Shop thường, Shop phân rã, refresh và xác nhận mua.
- [ ] `V2-034` Redesign Daily/Weekly Quest, Achievement và claim reward.
- [ ] `V2-035` Redesign Welfare, newbie check-in, VIP và Giftcode.
- [ ] `V2-036` Redesign PvP: đối thủ, đội hình thủ/công, ranking, reward và shop.
- [ ] `V2-037` Redesign Guild: hall, members, contribution, boss, skills và shop.
- [ ] `V2-038` Redesign Account: login, register, session state và logout.

Nghiệm thu P5: không thay đổi giao dịch mua/nhận thưởng, giới hạn lượt, phân tách tài khoản hoặc quyền bang hội.

## P6 — Polish & Regression QA

- [ ] `V2-039` Hoàn thiện animation, loading skeleton, empty/error states, responsive QA và regression toàn bộ luồng.
  - Viewports: 360, 390, 430, 768, 1024, 1280, 1440, 1920px.
  - Kiểm tra: không scroll ngang; không che bottom nav; modal/drawer đóng mở ổn định.
  - Kiểm tra gameplay: claim lặp nhanh, nâng cấp rồi chuyển màn, refresh ở màn không phải Lobby, resize/rotate trong battle, battle result → next/retry, logout/login.
  - Kiểm tra kỹ thuật: console/network errors, asset loading/fallback, canvas scaling, keyboard/focus, reduced motion.
  - Nghiệm thu: toàn bộ luồng Epic 1–9 vẫn hoạt động; không có regression nghiêm trọng chưa được ghi nhận.

---

## 3. Kiến trúc triển khai mục tiêu

Giữ Spring Boot + Thymeleaf + JavaScript hiện tại; chưa chuyển framework frontend chỉ vì redesign.

Cấu trúc đích đề xuất (được phép điều chỉnh sau khi khảo sát dependency thực tế):

```text
templates/
  index.html
  fragments/
    topbar.html
    sidebar.html
    bottom-nav.html
    activity-panel.html

static/css/
  tokens.css
  base.css
  layout.css
  components.css
  responsive.css
  pages/
    lobby.css
    heroes.css
    formation.css
    summon.css
    battle.css

static/js/
  app.js
  api.js
  asset-loader.js
  battle-canvas.js
  core/
    state.js
    navigation.js
    modal-manager.js
  components/
    resource-bar.js
    hero-card.js
    rarity-frame.js
  pages/
    lobby.js
    heroes.js
    formation.js
    summon.js
    battle.js
    inventory.js
    quest.js
    pvp.js
    guild.js
```

Nguyên tắc:
- `app.js` dần trở thành entry point; chỉ tách module khi không làm hỏng event binding/state hiện hữu.
- `api.js` giữ nguyên request/response contract.
- `battle-canvas.js` giữ vai trò renderer; mọi thay đổi layout phải kiểm tra tỷ lệ canvas và tọa độ tương tác.
- Không refactor lớn đồng thời với thay UI nếu không cần thiết.

## 4. Nhật ký triển khai và tiến độ

| Ngày | Task/Phase | Thay đổi | Kiểm thử/kết quả | Commit | Trạng thái |
|---|---|---|---|---|---|
| 2026-12-12 | P0 / V2-001, V2-003 | Khảo sát baseline; xác định hướng Premium Anime Fantasy, palette, breakpoints và tiêu chuẩn responsive/accessibility | Đã đọc `BACKLOG.md`, `index.html`, `game.css`, `app.js`; mapping toàn bộ chức năng vẫn cần hoàn tất ở V2-002 | `c0487fd` | DONE |
| 2026-12-12 | P1 / V2-004, V2-010 | Thêm `static/css/tokens.css`, nạp sau `game.css`; định nghĩa semantic/legacy tokens, focus-visible và reduced-motion | Chưa chạy build hoặc browser QA; V2-010 còn IN_PROGRESS, cần xác minh tương phản và keyboard flow | `eaa7775`, `86f35de` | IN_PROGRESS |

### Quy tắc cập nhật nhật ký

1. Dùng `[x]` = DONE, `[~]` = IN_PROGRESS, `[ ]` = TODO; chỉ đánh dấu DONE khi đã kiểm tra thay đổi và tiêu chí nghiệm thu tương ứng.
2. Nếu mới sửa code nhưng chưa chạy được kiểm thử, giữ trạng thái IN_PROGRESS và ghi rõ giới hạn.
3. Mỗi commit phải ghi SHA và phạm vi thay đổi.
4. Nếu phát hiện regression, tạo task/ghi chú mới; không âm thầm bỏ qua.
5. Sau mỗi phase, cập nhật số lượng DONE/IN_PROGRESS/TODO/BLOCKED và tóm tắt rủi ro.

### Lịch sử quyết định

- 2026-12-12: Chủ repo cho phép commit trực tiếp lên `master`; triển khai redesign theo từng phase và cập nhật tiến độ tại file này.
- 2026-12-12: Chọn hướng Premium Anime Fantasy Gacha RPG, phạm vi redesign toàn bộ desktop + mobile.
- 2026-12-12: Đã tạo `BACKLOGV2.md` trực tiếp trên master. P0 baseline/design direction hoàn tất một phần; P1 bắt đầu bằng design tokens. Chưa thay đổi API, backend hoặc gameplay.
