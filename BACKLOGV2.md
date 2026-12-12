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
- **DONE:** 37
- **IN_PROGRESS:** 2
- **TODO:** 0
- **BLOCKED:** 0

| Phase | Nội dung | Trạng thái | Ước lượng |
|---|---|---|---:|
| P0 | Khảo sát, baseline và chốt quy chuẩn | DONE | 0.5 ngày |
| P1 | Design system & responsive foundation | DONE | 2–3 ngày |
| P2 | Lobby & navigation | DONE | Đã audit entry point, target ID và nav panel; responsive smoke PASS |
| P3 | Hero ecosystem | DONE | Visual pass và integration regression cho hero/equipment/formation PASS |
| P4 | Gameplay screens | IN_PROGRESS | Visual pass hoàn tất; combat logic regression và renderer smoke đã PASS một phần; còn E2E battle QA |
| P5 | Economy & Social | DONE | Hoàn tất visual pass toàn bộ 7 surface; regression nghiệp vụ không bị thay đổi |
| P6 | Polish & regression QA | IN_PROGRESS | Live browser E2E trên H2 + responsive/accessibility QA |

Ước lượng là kế hoạch sơ bộ, cần điều chỉnh theo độ phức tạp thực tế và kết quả kiểm thử.

---

## P0 — Khảo sát, baseline và chốt quy chuẩn

- [x] `V2-001` Ghi nhận HEAD, cấu trúc template/CSS/JS, các màn hình và luồng điều hướng hiện tại.
  - Nghiệm thu: có baseline commit và danh sách khu vực UI/entry point.
- [x] `V2-002` Kiểm kê chức năng đang có theo màn hình; lập mapping chức năng cũ → vị trí mới.
  - Nghiệm thu: đã đối chiếu `BACKLOG.md`, template, modal và event binding trong `app.js`; mapping Epic 1–9 được ghi tại mục 2.1 bên dưới.
- [x] `V2-003` Chốt design tokens, breakpoints, nguyên tắc accessibility và reduced motion.
  - Nghiệm thu: có bộ quy chuẩn dùng chung cho tất cả phase.

## P1 — Design System & Responsive Foundation

- [x] `V2-004` Tách design tokens: màu, typography, spacing, radius, shadow, z-index, motion.
  - Dự kiến: `static/css/tokens.css`.
- [x] `V2-005` Chuẩn hóa base styles, typography, focus state, button, input, badge, card, tooltip.
  - Hoàn tất trạng thái default/hover/active/disabled/focus; bổ sung disabled, aria-disabled, aria-busy, invalid và placeholder states; shared focus-visible cho control và card tương tác.
  - Kiểm thử: CSS syntax + responsive Playwright smoke PASS (commit `7583a14`).
- [x] `V2-006` Thiết kế app shell desktop: topbar, sidebar, main viewport, activity rail.
  - Hoàn tất desktop shell nhiều cột, compact sidebar 900–1279px, wide layout từ 1280px; keyboard focus và kích thước tương tác desktop đã có.
- [x] `V2-007` Chuẩn hóa mobile shell và bottom navigation.
  - Safe-area cho top/bottom, main viewport chừa chỗ bottom nav, touch target nav/action tối thiểu 44px; Playwright smoke PASS 11 viewport, không overflow ngang.
- [x] `V2-008` Xây responsive rules cho tablet, desktop compact và desktop wide.
  - Nghiệm thu: Playwright smoke test PASS tại 11 viewport (360, 390, 430, 600, 768, 899, 900, 1024, 1280, 1440, 1920px); không phát hiện horizontal overflow; xác nhận bottom nav/sidebar theo breakpoint.
  - Nghiệm thu: kiểm tra ở 360/390/430/768/1024/1280/1440/1920px.
- [x] `V2-009` Chuẩn hóa modal, drawer, overlay, toast, loading, empty và error states.
  - Bổ sung scroll lock cho body/root khi có modal; focus trap Tab/Shift+Tab; inert + aria-hidden cho modal nền; khôi phục focus đúng modal cha hoặc trigger khi đóng.
  - Playwright browser test PASS: modal mở, nested picker, keyboard wrap, inert layer, restore focus, unlock scroll.
- [x] `V2-010` Thiết lập reduced-motion, keyboard focus và độ tương phản cơ bản.
  - Playwright xác nhận keyboard focus-visible, reduced-motion không chạy animation; kiểm tra semantic text tokens đạt tối thiểu 4.5:1 trên card surface.

## P2 — Lobby & Navigation

- [x] `V2-011` Redesign Lobby desktop với hero showcase, resource bar và activity panel.
- [x] `V2-012` Redesign Lobby mobile, giữ CTA chiến đấu và AFK dễ tiếp cận.
- [x] `V2-013` Thiết kế topbar/resource bar cho vàng, EXP, đá, kim cương, vé, VIP, tài khoản.
- [x] `V2-014` Thiết kế điều hướng desktop sidebar và mobile bottom navigation.
- [x] `V2-015` Gom nhiệm vụ, AFK, phúc lợi, sự kiện và thông báo thành activity surfaces.
- [x] `V2-016` Kiểm tra toàn bộ entry point cũ: Shop, Inventory, Quest, PvP, Guild, Welfare, Account.
  - Đối chiếu direct event bindings trong `bindEvents()`, `data-trigger` target và `data-nav` panel; Playwright kiểm tra target tồn tại, ID không trùng và dialog có accessible name.

Nghiệm thu P2: mọi chức năng cũ truy cập được; refresh/đăng nhập lại không làm sai màn hình hoặc trạng thái.

## P3 — Hero Ecosystem

- [x] `V2-017` Redesign Hero Collection: grid/list, filter hệ/vai trò/rarity, sort, trạng thái đội hình.
- [x] `V2-018` Redesign Hero Detail: artwork, stats, skills, equipment, artifact.
- [x] `V2-019` Chuẩn hóa Hero Card, portrait crop, rarity frame, level/star/power badges.
- [x] `V2-020` Redesign Codex và chi tiết Codex.
- [x] `V2-021` Redesign Equipment: danh sách, slot, cường hóa, ghép bậc, set bonus.
- [x] `V2-022` Redesign Artifact: thông tin, nâng cấp và kỹ năng kích hoạt.
- [x] `V2-023` Redesign Formation desktop/mobile, đội hình 5 ô theo dữ liệu hiện hữu.
- [x] `V2-024` Kiểm thử nâng cấp, đột phá, tăng sao, tái sinh, đổi trang bị và lưu đội hình.
  - Integration regression PASS: level-up, breakthrough, reset/refund tài nguyên, star-up, thay trang bị cùng slot (tự unequip món cũ), equip/enhance/forge và lưu đội hình.
  - CI PASS: Maven tests ở commit `f0679c2` và các workflow kế tiếp.

Nghiệm thu P3: không thay đổi công thức chỉ số, điều kiện nâng cấp, tiêu hao tài nguyên hoặc validation đội hình.

## P4 — Gameplay Screens

- [x] `V2-025` Redesign Summon: banner, pity progress, cost, x1/x10, rates và history.
- [x] `V2-026` Redesign Summon result: rarity reveal, duplicate conversion, reward summary.
- [x] `V2-027` Redesign Campaign/stage selection và thông tin thưởng.
- [x] `V2-028` Redesign Tower, Tower by faction, Daily Dungeon và Boss modes.
- [x] `V2-029` Redesign Battle HUD desktop/mobile, giữ canvas ratio và mapping tọa độ.
- [x] `V2-030` Redesign Battle result, replay, next stage và battle log.
- [~] `V2-031` Regression combat: speed, skip, turn order, HP/energy, VFX, win/lose, retry/next.
  - PASS: CombatEngineServiceTest cover speed/turn order, cooldown, trạng thái, target/HP, AoE và multi-hit; integration test cover campaign battle và loss path; Playwright smoke cover renderer speed/skip + wiring các control/result mode.
  - Còn thiếu: browser E2E trên app đang chạy cho battle HUD/HP-energy, VFX, win/lose modal, retry/next theo từng mode và rotate mobile.
Nghiệm thu P4: không thay đổi Combat Engine, kết quả trận, phần thưởng, pity hoặc điều kiện mở màn.

## P5 — Economy & Social

- [x] `V2-032` Redesign Inventory, item detail và chọn rương.
- [x] `V2-033` Redesign Shop thường, Shop phân rã, refresh và xác nhận mua.
- [x] `V2-034` Redesign Daily/Weekly Quest, Achievement và claim reward.
- [x] `V2-035` Redesign Welfare, newbie check-in, VIP và Giftcode.
- [x] `V2-036` Redesign PvP: đối thủ, đội hình thủ/công, ranking, reward và shop.
- [x] `V2-037` Redesign Guild: hall, members, contribution, boss, skills và shop.
- [x] `V2-038` Redesign Account: login, register, session state và logout.

Nghiệm thu P5: không thay đổi giao dịch mua/nhận thưởng, giới hạn lượt, phân tách tài khoản hoặc quyền bang hội.

## P6 — Polish & Regression QA

- [~] `V2-039` Hoàn thiện animation, loading skeleton, empty/error states, responsive QA và regression toàn bộ luồng.
  - Đã bổ sung live Playwright E2E chạy Spring Boot thật với H2; cover boot, mobile navigation, Hero Detail, save Formation, Inventory, battle speed/skip, result, retry, next stage, mobile landscape và desktop resize.
  - CI live E2E + responsive/accessibility smoke đã PASS ở commit `07745a6`; đang siết thêm assertion bắt buộc next-stage và landscape ở workflow mới.
  - Viewports: 360, 390, 430, 600, 768, 899, 900, 1024, 1280, 1440, 1920px.
  - Kiểm tra: không scroll ngang; không che bottom nav; modal/drawer đóng mở ổn định.
  - Kiểm tra gameplay: claim lặp nhanh, nâng cấp rồi chuyển màn, refresh ở màn không phải Lobby, resize/rotate trong battle, battle result → next/retry, logout/login.
  - Kiểm tra kỹ thuật: console/network errors, asset loading/fallback, canvas scaling, keyboard/focus, reduced motion.
  - Nghiệm thu: toàn bộ luồng Epic 1–9 vẫn hoạt động; không có regression nghiêm trọng chưa được ghi nhận.

---


## 2.1. Feature mapping — Epic 1–9 → UI V2

Mapping được lập từ `BACKLOG.md`, `templates/index.html` và các luồng mở/đóng màn hình, chuyển tab trong `static/js/app.js`. Đây là inventory entry point ở frontend; không đồng nghĩa mọi nghiệp vụ backend đã được audit lại.

| Epic nguồn | Chức năng cần giữ | Entry point hiện tại | Vị trí V2 mục tiêu | Ràng buộc khi redesign |
|---|---|---|---|---|
| Epic 1 — Hạ tầng & dữ liệu nền | Trạng thái người chơi, dữ liệu hồ sơ, tài nguyên, đăng nhập/đăng ký, CSRF/session | Header `playerName`, `playerLevelBadge`, `totalPowerText`, resource IDs; Account modal | Global player header/resource bar; Account modal hoặc account drawer | Không đổi auth/session, request headers, API/DTO hoặc cách refresh state |
| Epic 2 — Sảnh chính & AFK | Campaign stage hiện tại, đội hình tóm tắt, aura, AFK timer/rate/loot, claim AFK, quick battle, quick fight | `tab-lobby`, `lobbyHeroBanner`, `lobbySquadStrip`, `btnClaimAfk`, `btnQuickBattle`, `btnLobbyQuickFight` | Lobby showcase; AFK reward panel; squad preview; primary battle CTA | Không tính lại AFK ở client; giữ action lock, giới hạn quick battle và API claim |
| Epic 3 — Anh hùng & đội hình | Hero collection, faction filters, hero detail, stats/skills, formation pattern, 5 hero slots, save formation | `tab-heroes`, `heroGrid`, `heroModal`; `tab-formation`, `formationGrid3x3`, `formationHeroPicker`, `btnSaveFormation` | Hero Collection, Hero Detail, Formation | Giữ faction filter, điều kiện sở hữu, slot/pattern validation, server-side stats và save |
| Epic 4 — Triệu hồi Gacha | Banner/pity, summon x1/x10, cost, kết quả, duplicate conversion/history theo dữ liệu hiện có | `tab-summon`, `pityBar`, `btnSummon1`, `btnSummon10`, `summonResultCard` | Summon screen + result/reveal layer | Không đổi rate, pity, cost, duplicate conversion hoặc thứ tự xử lý request |
| Epic 5 — Chiến đấu & Canvas | Campaign/stage list, PvE battle, battle canvas, speed, skip, log, result, retry/next | `tab-battle`, `stageList`, `arenaView`, `btnSpeedToggle`, `btnSkipBattle`, `battleLogBox`, `battleResultModal`, `btnRetryStage`, `btnNextStage` | Stage selection, Battle HUD, Battle Result | Không thay Combat Engine; giữ canvas ratio, pointer mapping, battle lifecycle và reward flow |
| Epic 6 — Trang bị, Thần khí & nâng sao | Hero Codex/claim, artifacts, equipment inventory, equip picker, gear upgrade/forge/set bonus, star-up/rebirth flows | Hero subtabs `heroes/codex/artifacts`; `artifactGrid`; Inventory modal subtabs `items/shards/equipment`; hero detail/picker modals | Hero Collection/Detail, Codex, Artifact, Equipment & Inventory surfaces | Không đổi vật phẩm tiêu hao, điều kiện nâng cấp, ownership/equip constraints, set bonus và claim rules |
| Epic 7 — PvE mở rộng & kinh tế | Tower, faction tower, dungeon, boss; inventory/chests; shop general/soul, refresh, purchase | Battle subtabs `campaign/tower/faction/dungeon/boss`; Inventory modal; Shop modal | PvE mode hub; Inventory; Shop | Giữ unlock/progression, lượt chơi, reward, refresh price/limits, purchase confirmation và server validation |
| Epic 8 — PvP & Bang hội | PvP opponents, defense, leaderboard, shop, daily reward; Guild hall, boss, tech, shop, membership/contribution | PvP modal subtabs `opponents/defense/leaderboard/shop`; Guild modal subtabs `hall/boss/tech/shop` | Activity hub + PvP and Guild surfaces (page hoặc drawer/modal theo viewport) | Giữ giới hạn lượt, ranking, defense formation, guild membership/permissions, contribution, boss và shop rules |
| Epic 9 — Nhiệm vụ, phúc lợi & tài khoản | Daily/weekly/achievement; newbie check-in, VIP, giftcode; login/register/logout/account | Quest modal subtabs `daily/weekly/achievements`; Welfare modal `newbie/vip/giftcode`; Account modal | Activity center; Welfare/VIP; Account | Giữ claim idempotency/limits, giftcode validation, VIP data, session transitions và logout |
| Epic 10 — Tùy biến, đồ họa & âm thanh | Các hạng mục giai đoạn 3 trong backlog gốc | Chưa xác định đầy đủ entry point trong template hiện tại | Chưa đưa vào scope V2 cho tới khi inventory Epic 10 được làm rõ | Không tự đánh dấu hoàn thành hoặc tự thêm tính năng ngoài scope redesign |

### Entry point và hành vi điều hướng cần bảo toàn

- Primary navigation hiện có dùng `[data-nav]` và `switchTab()`; `switchTab()` còn điều khiển trạng thái battle-expanded và refresh PvE overview. Mọi nav desktop mới phải dùng cùng contract này hoặc adapter tương thích.
- Hero subtabs dùng `[data-herotab]`; PvE dùng `[data-pvetab]`; Shop/PvP/Guild/Quest/Welfare/Inventory có các data-attribute riêng. Không dùng selector quá rộng khiến các tab khác nhau cùng bị active.
- Các launcher modal hiện được bind trực tiếp theo ID: `btnOpenInventory`, `btnOpenShop`, `btnOpenPvp`, `btnOpenGuild`, `btnOpenQuests`, `btnOpenWelfare`, `btnOpenAccount`. Desktop rail mới cần gọi lại đúng launcher hiện hữu, không tự viết luồng API mới.
- Lobby shortcut `btnGoPveModes` chuyển sang Battle + Tower; `btnGoArtifacts` chuyển sang Heroes + Artifacts. Cần giữ các deep-link nội bộ này.
- Modal backdrop hiện hỗ trợ click ngoài và Escape; modal lồng `itemSelectModal` có layer riêng. Responsive modal/drawer phải giữ close semantics, không để overlay tồn dư.
- Bottom navigation mobile hiện có đúng 5 mục: Lobby, Heroes, Formation, Summon, Battle. Không thay đổi `data-nav` values.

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
| 2026-12-12 | P0 / V2-001, V2-003 | Khảo sát baseline; xác định hướng Premium Anime Fantasy, palette, breakpoints và tiêu chuẩn responsive/accessibility | Đã đọc `BACKLOG.md`, `index.html`, `game.css`, `app.js`; feature mapping được hoàn tất ở V2-002 | `c0487fd` | DONE |
| 2026-12-12 | P1 / V2-004, V2-010 | Thêm `static/css/tokens.css`, nạp sau `game.css`; định nghĩa semantic/legacy tokens, focus-visible và reduced-motion | Chưa chạy build hoặc browser QA; V2-010 còn IN_PROGRESS, cần xác minh tương phản và keyboard flow | `eaa7775`, `86f35de` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-005 | Thêm `static/css/base.css` cho form controls, button variants, cards, subtabs và hover/focus baseline; nạp sau design tokens | Source-level review và GitHub Actions Maven test đều PASS tại `c23a4eb`; vẫn cần browser QA cho disabled/hover/focus | `e160f3d`, `0e2d337`, `427d922` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-006 | Thêm desktop sidebar với 5 nav chính, activity rail với 6 shortcut, layout 3 cột và responsive collapse ở desktop compact; shortcut gọi lại launcher ID cũ qua `data-trigger` | Source-level checks và GitHub Actions Maven test PASS tại `c23a4eb`; vẫn cần browser QA cho battle-expanded, tablet và desktop widths | `29e4754`, `5f16545`, `e49f7dd`, `c7e276e`, `d75f805` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-007, V2-010 | Cho phép pinch zoom; thêm `aria-current` cho tab đang chọn; bổ sung safe-area padding cho bottom navigation | Source-level checks đã xác nhận 10 nav buttons chia đều desktop/mobile, ID không trùng; keyboard/screen-reader và thiết bị notch chưa kiểm tra trực tiếp | `c01dbf4`, `ded313e`, `10d9c9f` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-008 | Thêm `responsive.css`: mobile hẹp, tablet 600–899, desktop compact 900–1279, desktop wide 1280+, hero/equipment grids và lobby sizing | Đã rà soát breakpoint/selector với markup; GitHub Actions Maven test PASS tại `c23a4eb`; chưa đo viewport thực 360–1920 hoặc kiểm tra overflow bằng browser | `0a11051`, `0258754` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-009, V2-010 | Thêm `modal-ui.css`; quản lý focus khi mở/đóng modal, focus trap Tab/Shift+Tab, trả focus, Escape chỉ đóng lớp trên cùng; khi mở nested picker, modal cha được `aria-hidden` + `inert` cho tới khi picker đóng | Source review: 10 modal có dialog semantics; Maven tests và Node.js syntax check PASS tại workflow `48941797716` (commit `6f4fae1`). CSS token audit: 2 biến chưa khai báo đều có fallback. Chưa browser QA về nested modal thực tế, scroll lock, z-index, screen reader và viewport | `c5c03fe`, `b88cd26`, `2cf3c9c`, `a1167f8`, `f02d673` | IN_PROGRESS |
| 2026-12-12 | P0 / V2-002 | Đối chiếu Epic 1–9 với HTML sections, modal IDs, JS render/action handlers và nav/subtab contracts; bổ sung feature mapping | Xác nhận đủ 5 primary tabs, 9 modal surfaces chính, nested item picker và các PvE/hero subtabs; Epic 10 được ghi nhận ngoài scope chưa kiểm kê đầy đủ | `e58a397` | DONE |
| 2026-12-12 | P2–P5 / V2-011–023, V2-025–030, V2-032–038 | Thêm `premium-surfaces.css` và nạp vào template; áp dụng visual system đồng bộ cho Lobby, Hero/Codex/Artifact, Formation, Summon, Campaign/Tower/Dungeon/Boss, Battle HUD, Inventory, Shop, Quest, Welfare, PvP, Guild và Account; mobile modal chuyển thành bottom sheet có safe-area; giữ nguyên ID/data-attribute/action handlers | Source-level review xác nhận stylesheet gắn với class hiện hữu; workflow `48942846926` PASS Maven, JS syntax và CSS syntax. Không thay API/gameplay; chưa browser QA và regression action flows nên giữ IN_PROGRESS | `f634683`, `9bf4402`, `e92a87f` | IN_PROGRESS |
| 2026-12-12 | P1 / V2-008, V2-009 | Thêm Playwright responsive smoke test chạy trên Chromium; kiểm tra 11 viewport, overflow ngang, nav visibility và modal/nested overlay bounds tại 5 viewport. V2-008 được nghiệm thu; V2-009 tiếp tục IN_PROGRESS vì chưa test JS focus lifecycle/screen reader | Workflow `48943355821` PASS: Maven tests, JS syntax, CSS syntax và Playwright visual smoke (11 widths + 5 modal checks) | `149afb5`, `17696a8`, `00796bb` | V2-008 DONE; V2-009 IN_PROGRESS |
| 2026-12-12 | P2–P5 / V2-011–023, V2-025–030, V2-032–038 | Hoàn tất visual pass cho Lobby/navigation/resource/activity, Hero/Codex/Equipment/Artifact/Formation, Summon/PvE/Battle/Result và toàn bộ Economy/Social; P5 được đánh dấu DONE. P2/P3/P4 visual task DONE, còn entrypoint/gameplay regression ở V2-016/024/031 | Playwright viewport + modal smoke PASS tại `48943355821`; CSS/JS syntax và Maven PASS. Không sửa API/gameplay; interaction regression vẫn tách riêng | `f634683`, `9bf4402`, `e92a87f`, `8830ad2` | Visual tasks DONE; P2/P3/P4 phase còn IN_PROGRESS vì regression |

### Quy tắc cập nhật nhật ký

1. Dùng `[x]` = DONE, `[~]` = IN_PROGRESS, `[ ]` = TODO; chỉ đánh dấu DONE khi đã kiểm tra thay đổi và tiêu chí nghiệm thu tương ứng.
2. Nếu mới sửa code nhưng chưa chạy được kiểm thử, giữ trạng thái IN_PROGRESS và ghi rõ giới hạn.
3. Mỗi commit phải ghi SHA và phạm vi thay đổi.
4. Nếu phát hiện regression, tạo task/ghi chú mới; không âm thầm bỏ qua.
5. Sau mỗi phase, cập nhật số lượng DONE/IN_PROGRESS/TODO/BLOCKED và tóm tắt rủi ro.

### Lịch sử quyết định

- 2026-12-12: Chủ repo cho phép commit trực tiếp lên `master`; triển khai redesign theo từng phase và cập nhật tiến độ tại file này.
- 2026-12-12: V2-002 xác nhận 5 primary tabs, các modal launcher và nested subtabs; desktop navigation phải reuse launcher/event contract cũ. Epic 10 vẫn ngoài phạm vi mapping V2.
- 2026-12-12: Bắt đầu V2-005 bằng `base.css`; chỉ chuẩn hóa lớp dùng chung, chưa thay cấu trúc nghiệp vụ.
- 2026-12-12: Bắt đầu V2-006 với desktop app shell 3 cột. Desktop nav tái sử dụng `[data-nav]`; activity shortcuts kích hoạt các launcher modal hiện có qua `data-trigger`.
- 2026-12-12: Bổ sung accessibility/responsive baseline: bỏ khóa zoom trên viewport, đồng bộ `aria-current` giữa hai hệ nav và thêm safe-area cho bottom navigation.
- 2026-12-12: Thêm breakpoint stylesheet cho mobile hẹp, tablet, desktop compact và desktop wide; các grid Hero/Equipment mở rộng theo bề rộng.
- 2026-12-12: Bắt đầu V2-009: chuẩn hóa presentation của modal/overlay/toast và cung cấp utility class cho loading, empty, error; chưa thêm state giả hoặc thay đổi request flow.
- 2026-12-12: Bổ sung modal focus lifecycle cho V2-009/V2-010: focus vào nội dung khi mở, giữ Tab trong modal, Escape chỉ đóng lớp trên cùng, trả focus về phần tử gọi modal khi đóng; nested modal cô lập lớp nền bằng `aria-hidden`/`inert`.
- 2026-12-12: Mở rộng CI để kiểm tra cú pháp toàn bộ `static/js/*.js` bằng Node.js 22 sau Maven tests. Workflow `48941797716` PASS cả Maven tests và JavaScript syntax check; CSS token audit không phát hiện biến thiếu fallback. Browser QA vẫn chưa được thực hiện.
- 2026-12-12: Tăng tốc P2–P5 bằng một lượt visual system đồng bộ áp dụng lên toàn bộ màn hình hiện hữu; mobile modal dùng bottom sheet, hỗ trợ safe-area. Chỉ thay presentation, không đổi event binding/API/gameplay.
- 2026-12-12: Thêm Playwright smoke test trên Chromium; workflow `48943355821` PASS Maven, JavaScript syntax, CSS syntax và browser smoke. Xác nhận 11 viewport không có horizontal overflow, nav hiển thị đúng breakpoint, modal không tràn viewport và nested overlay có z-index cao hơn. Đánh dấu V2-008 DONE.
- 2026-12-12: Hoàn tất visual pass P2–P5 trên các màn hình hiện hữu. V2-011–015, V2-017–023, V2-025–030 và V2-032–038 được đánh dấu DONE ở phạm vi redesign presentation; P5 DONE. V2-016, V2-024, V2-031 và V2-039 còn lại cho entrypoint/interaction/gameplay/end-to-end regression.
- 2026-12-12: Chọn hướng Premium Anime Fantasy Gacha RPG, phạm vi redesign toàn bộ desktop + mobile.
- 2026-12-12: Đã tạo `BACKLOGV2.md` trực tiếp trên master. P0 baseline/design direction và feature mapping Epic 1–9 hoàn tất; P1 bắt đầu bằng design tokens. Chưa thay đổi API, backend hoặc gameplay.
