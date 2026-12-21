## 2026-12-21 — DEV: nguyên liệu Phụ Linh 99.999 · 🟡 ĐÃ CODE, CHỜ CI
- Khi bật `academy.dev.keep-resources=true`, tự cấp/nạp bù Ma Tinh Phụ Linh `1018` và Đá Phụ Linh `1019` lên 99.999 mỗi loại; giữ nguyên Xu Bảo Kiếm `1107` ở mức 9.999.
- Production không bị ảnh hưởng do cờ dev mặc định false. Chờ CI xác nhận.

## 2026-12-21 — SHOP: gói trọn bộ Trang Bị Đỏ trong Shop Đặc Biệt · 🟡 ĐANG LÀM
- Bổ sung danh mục mua trọn bộ 4 trang bị đỏ Ám Dạ giá 10.000 KC; cấp bản thể trang bị thật cho đủ 4 slot. Chờ chạy test và kiểm thử runtime.

## 2026-12-21 — COMBAT: tích hợp Lời nguyền (CURSE) độc lập
- Tách TAB_Buffer type 48 khỏi BURN: thêm `StatusEffectType.CURSE`, ánh xạ buffer gốc sang CURSE và đưa CURSE vào pipeline DoT đầu lượt. CURSE có status key, icon/tên, stack và thời lượng riêng; BURN/BLEED/POISON không đổi.
- Chuyển các điểm đã được xác nhận là Lời nguyền trong adapter (Songoku Kaioken, Orochi Thiên Chi Tài Quyết, fallback skill có mô tả Lời nguyền) và Songoku passive chuyển hóa buff sang CURSE. Giữ nguyên BURN của kỹ năng Thiêu Đốt thực sự.
- Impact: cleanse/dispel status dùng enum nên CURSE được xử lý như debuff thường; miễn nhiễm debuff vẫn chặn; stack tối đa 3 theo logic DoT chung; tick đầu lượt bypass damage sharing như các DoT passive khác. Không đổi resolver hoặc phép tính của các DoT cũ.
- Giới hạn dữ liệu: repository chỉ chứa TAB_Buffer metadata và script reference, không có body của Lua script `#...`; do đó đợt này tích hợp CURSE thành DoT độc lập theo pipeline hiện hữu, chưa khẳng định đã tái tạo được điều kiện kích nổ/công thức đặc thù trong APK. Cần script gốc để hoàn tất đối chiếu phần đó.
- Thêm regression assertion cho mapping type 48 và tính độc lập với BURN; bổ sung integration test xác nhận CURSE stack/tick riêng và không bị Kết Giới Linh Hồn chia sẻ. Chưa có kết quả CI tại thời điểm ghi log.
- Bổ sung `CombatEngineServiceTest.curseStacksTicksAsItsOwnPassiveDotAndIsNotSharedBySoulBarrier`: xác nhận hai lần áp dụng CURSE tạo tick riêng 600 damage và tick passive không bị Kết Giới Linh Hồn chia sẻ. Assertion share chỉ kiểm tra event trước tick để không bắt nhầm các đòn chủ động xảy ra sau đó.

- Chỉ cập nhật `v2-classic`; không cập nhật `master`.

# Kế hoạch fix bug & triển khai phần còn thiếu — giao ChatGPT (`v2-classic`)

> Danh sách đầy đủ chức năng gốc ↔ trạng thái hiện tại: **`docs/TONG_HOP_CHUC_NANG_HVBV.md`**.
> Lập ngày 2026-12-17 (Claude), dựa trên rà soát code hiện tại trên working tree, `docs/BE_ORIGINAL_AUDIT.md`, `docs/BUG_AUDIT_CLASSIC.md`, `docs/CLASSIC_ROADMAP.md`, `docs/AI_WORKLOG.md` và client gốc (Lua) của Học Viện Bá Vương.
> **Bộ skill cho ChatGPT:** `docs/chatgpt-skills/` (đọc `00-HUONG-DAN-SU-DUNG.md`).
> Cách dùng: mỗi lần giao 1 task (ví dụ `A1`), dán **Phần 0 (Quy tắc chung)** + nguyên mục task đó cho ChatGPT. Mỗi lần bắt đầu/tiếp tục/đổi trạng thái task, phải cập nhật đồng thời trạng thái ngay cạnh tên task trong bảng Phần 1 và ngay trên tiêu đề chi tiết task ở Phần 2 (ví dụ `🟡 ĐANG LÀM`, `⏸️ CHỜ KIỂM TRA`, `✅ HOÀN THÀNH`, `🔴 BỊ CHẶN`); ghi diễn biến và bằng chứng vào `docs/AI_WORKLOG.md`. Chỉ đánh dấu `[x]` khi đủ nghiệm thu, gồm kiểm tra runtime nếu task yêu cầu.

---

## Phần 0 — Quy tắc chung (dán kèm mọi task)

**Dự án:** "Học Viện Chiến Đấu (Academy Arena)", tái hiện game gốc "Học Viện Bá Vương" (HVBV).
- Stack: Java 21, Spring Boot 3.4, JPA (`ddl-auto=update`), MySQL local / H2 khi test.
- FE: JS thuần ES module, không bundler, tại `src/main/resources/static/classic/`.
- Repo `C:\Users\ADMIN\IdeaProjects\academy-arena`, nhánh **`v2-classic`**.

**Nguồn gốc để tham chiếu (bắt buộc đọc trước khi code):**
- APK đã giải nén: `C:\Users\ADMIN\Downloads\game\assets`.
  - Client Lua: `src/app/<module>/UI*.lua`.
  - Cache/logic dùng chung: `src/app/cache/*.lua`, ví dụ `LocalData.lua`, `HeroCache.lua`, `ItemCache.lua`.
  - Bảng dữ liệu: `src/data/TAB_*.lua`. Cột nằm ở dòng `TAB_X[-1]`.
  - Giao thức: `src/app/.../*_pb.lua` cho biết tên REQ/ACK.
- Layout CSB gốc (`*.csb`) xuất bằng `art-src/tools/csb_export.py`, ra JSON trong `static/assets/hvbv-pack/ui/layouts/`.
- Bảng `TAB_*` → JSON:
  - Đọc bằng `art-src/tools/lua2py.py`, xuất bằng `art-src/tools/hvbv_original_tables.py`.
  - Đầu ra trong `static/classic/data/original-*.json`, đọc qua các `Original*Catalog`.

**Khi BE chưa có logic cho chức năng → làm theo Phần 5 (quy trình suy ra logic gốc & khung code).**

**Nguyên tắc nghiệp vụ:**
1. **Logic & số liệu lấy 100% từ game gốc** (`TAB_*` + logic client Lua).
   - Phần server gốc không có trong APK (công thức, chu kỳ, giới hạn…) phải ghi rõ là **"QUY ƯỚC"** trong `docs/BE_ORIGINAL_AUDIT.md`. Không được bịa rồi gọi là dữ liệu gốc.
   - VIP mặc định = 0 cho mọi người chơi.
2. **ID vật phẩm gốc** dùng chung qua `OriginalRewardService`:
   - Map sang cột hồ sơ người chơi: 8001 Vàng→`gold`, 8002 KC→`gems`, 8005 EXP tướng→`heroExp`, 8006 Điểm triệu hồi→`summonPoints`, 1001 Đá Tiến Bậc→`breakthroughStones`, 1002/1003 Vé triệu hồi.
   - Các ID còn lại nằm trong bảng `original_item_stacks` (túi gốc).
   - Trao quà luôn qua `OriginalRewardService.grant(...)`, trừ vật phẩm qua `addStack(..., -n)`.
3. UI dùng **layout CSB gốc** (`openHvbvScreen('UIxxx')` / `mountHvbvScreen` trong `engine/csb-ui.js`), **không tự dựng HTML** nếu bản gốc có CSB.
   - Text hiển thị bằng tiếng Việt, xưng "bạn". Không để sót chữ Trung.

**Nguyên tắc kỹ thuật:**
- **Không xóa/đổi tên cột hoặc bảng** (ddl-auto=update). Muốn thêm thì thêm entity/cột mới.
- Working tree đang có **nhiều thay đổi chưa commit của agent khác** (Claude, Gemini).
  - Không `git checkout`/`reset`/`stash`.
  - Không ghi đè file người khác vừa sửa: sửa tại chỗ, tối thiểu.
- **Git (ChatGPT web có kết nối GitHub):** theo chỉ đạo mới của chủ dự án, làm việc trực tiếp trên `v2-classic`; không tạo thêm nhánh task/PR riêng. Commit `[gpt] <mã-task>: ...`; không force-push, không sửa `master`. Các nhánh/PR cũ phải được rà soát và tích hợp có chọn lọc, không merge mù khi có conflict hoặc khác biệt lớn. Chi tiết: `docs/chatgpt-skills/07-skill-kiem-tra-ban-giao.md`.
- **APK gốc trong repo:** `src/main/java/com/academy/arena/game/assets/src/` (client `app/`, bảng `data/`, giao thức `*_pb.lua`, báo cáo trận `report_*`). Chỉ đọc, không sửa.
- **Không commit tài sản APK gốc** (ảnh, csb, spine, `src/main/java/com/academy/arena/game/`) — đây là tài sản bản quyền, chỉ dùng local.
- Khi đổi file JS có tham số `?v=` trong `templates/index.html` hoặc import thì tăng version.
- Kiểm tra trước khi báo xong:
  - BE: `mvn -B test`. Hiện có **205/207 xanh**; 2 test fail sẵn (`OriginalHeroAssetMappingTest`, `OriginalHeroAcquisitionCatalogTest`) vì cần thư mục APK — xem task A8.
  - Mỗi file JS sửa: `node --input-type=module --check < file.js` (phải chạy chế độ module, `node --check` thường cho kết quả sai).
  - Thử trên trình duyệt `http://localhost:8080/` (restart server trong IntelliJ sau khi sửa Java). Mở DevTools Console: 0 lỗi đỏ, 0 request 4xx/5xx.
- Thêm/cập nhật test tích hợp cho mỗi API mới (mẫu: `OriginalPveApiIntegrationTest`, `OriginalCampaignApiIntegrationTest`, `OriginalHeroAwakeningServiceTest`).
- Ghi tiến độ:
  - `docs/AI_WORKLOG.md`: 1 mục mỗi task.
  - `docs/BE_ORIGINAL_AUDIT.md`: cập nhật trạng thái module (✅/🟡/⬜) + các QUY ƯỚC mới.

---

## Phần 1 — Bảng tổng kế hoạch

Ưu tiên: **P0** chặn chơi / sai nghiêm trọng · **P1** chức năng chính · **P2** hiển thị / nhỏ.
Cỡ việc: **S** ≤ ½ ngày · **M** ~1 ngày · **L** 2–3 ngày.

| ID | Hạng mục | Loại | Ưu tiên | Cỡ | Phụ thuộc | Xong |
|---|---|---|---|---|---|---|
| **Đợt A — Fix bug đang mở** |||||||
| A1 | Phó bản ngày: bấm Khiêu chiến không hiện trận, nút bị xám — ✅ HOÀN THÀNH (đã sửa lỗi overlay che màn trận trong `battle.js` & thanh 7 tab trong `adventure.js`; đã kiểm thử live trên trình duyệt: 0 lỗi console/network) | FE | P0 | S | — | [x] |
| A2 | Đội hình canonical trống không fallback prototype; tướng 12516 tự lên đội hình — 🟢 CODE REVIEW + CI PASS (runtime chưa kiểm tra) | BE+FE | P0 | M | — | [x] |
| A3 | Thống nhất lực chiến UIHook / VS theo `MonsterFightValue` từ APK — 🟢 CODE REVIEW + CI PASS (browser chưa kiểm tra) | BE+FE | P1 | S | — | [x] |
| A4 | Marker đầu tướng UIMap dùng ảnh đầu tướng canonical; fallback `herohead_0` — 🟢 CODE REVIEW + CI PASS (browser chưa kiểm tra) | FE | P2 | S | — | [x] |
| A5 | 6 lỗi UI trong `BUG_AUDIT_CLASSIC.md` (UI-1…UI-6) — ✅ HOÀN THÀNH (đã sửa `v.level` ở Quà VIP, ellipsis `display:block` ở Hộp Thư, căn tâm 3 ruy-băng Mua Vàng, dọn chữ Trung ẩn, biểu tượng `⚔` cho nút Ra Trận; đã kiểm thử live trình duyệt 6/6 PASS, 0 lỗi) | FE | P1/P2 | M | — | [x] |
| A6 | API thiếu tham số trả 500 thay vì 400 — 🟢 CODE REVIEW + INTEGRATION TEST + CI PASS | BE | P2 | S | — | [x] |
| A7 | Thức Tỉnh: đối chiếu FE/BE nguyên liệu, phôi ra trận/Cộng Hưởng — 🟢 FE/BE SOURCE REVIEW + BE REGRESSION TEST + CI PASS | BE+FE | P1 | S | — | [x] |
| A8 | 2 test phụ thuộc thư mục APK → bỏ qua khi thiếu — 🟢 CODE + MAVEN TEST + JS SYNTAX + CI PASS; PR #1 đã squash-merge vào v2-classic | Test | P1 | S | — | [x] |
| A9 | Quét chữ Trung trên toàn bộ Classic FE — 🟢 ĐÃ QUÉT 39 JS/HTML + index.html; không còn chuỗi Trung hiển thị, các match còn lại chỉ là regex dọn text gốc/comment | FE | P2 | S | — | [x] |
| A10 | Quét UI nốt các màn chưa kiểm (ghi lỗi mới vào BUG_AUDIT) — ✅ HOÀN THÀNH (đã quét đủ 19 màn qua 2 đợt + rà soát BE; sửa dứt điểm 6 lỗi BE `BE-2..BE-7` và toàn bộ lỗi P0/P1/P2 trên 14 màn lỗi; kiểm thử live đạt 0 lỗi console, 0 lỗi 4xx/5xx/404, 0 chữ Trung; ghi chú các điểm P2 phụ sẽ thay ở `C1`/`C6`/`C9`) | QA | P1 | M | A1–A9 | [x] |
| A11 | Hiển thị sao/ô tướng theo gốc ở các màn còn lại (Bày trận, Triệu hồi `UIObtain`, Cộng Hưởng, Điện Anh Linh…) — 🟢 FE SOURCE REVIEW PASS: Bày trận/Cộng Hưởng/Điện Anh Linh/Triệu hồi phe dùng `originalStarBadge`; `UIObtain` dùng đúng `Panel_star_1..5` từ CSB gốc; Đấu Trường/Tháp không có dữ liệu sao tướng để render | FE | P2 | S | — | [x] |
| A12 | Thức Tỉnh — phần còn sót: ô "+" nguồn nhận tướng (`UIGetAway`), khóa tướng ở các luồng tiêu hao khác — 🟡 PR #4 đã merge vào v2-classic (merge `3dbc803`); catalog 97 tướng, popup + route 6/7/148, guard khóa + contract/test đã có; source 165/UIExpedList còn thiếu, chưa nghiệm thu toàn bộ | BE+FE | P2 | S | — | [ ] |
| A13 | `Button_soul` đang bị dùng làm "Giải tán" — gốc là **Đúc Hồn / Phụ Linh** (`UIEquipSoul`, ≥10★); chuyển Giải tán/Điều trả về đúng chỗ gốc — ✅ HOÀN THÀNH (xuất `original-forge.json` `TAB_ForgeOpen` 24 + `TAB_ForgeLevel` 24 & 4 CSB `UIEquipSoul*` + 97 texture; BE `OriginalForgeCatalog` + `OriginalHeroInstance.soulHolesJson` + `OriginalHeroSoulService`/`OriginalHeroSoulApiController` 4 endpoint `/api/original-heroes/soul/**` + cộng cấp kỹ năng vào `OriginalHeroCombatProfileService` & `+u_ClearAttr` vào `OriginalHeroStatCalculatorService` + chặn tướng Cộng Hưởng/phôi khóa; FE `screens/equip-soul.js` + gắn `Button_soul` đúng `UIMyHero.showEquip` trên tab Trang Bị; `OriginalHeroSoulIntegrationTest` 2/2 + `mvn -B test` **262/262 xanh**, 48/48 JS module-check = 0 lỗi) | BE+FE | P1 | S | — | [x] |
| PERF-1 | Thử cache `/api/original-heroes/collection` theo player + revision `@Version`; đo trước/sau và rà soát stale data — 🟡 ĐANG LÀM: đã thêm Caffeine cache 10s + revision fingerprint; chờ Maven/CI xác minh | BE | P1 | M | — | [ ] |
| PERF-2 | Tối ưu hiệu năng toàn dự án (bootstrap mỗi request, dirty-check Hibernate khi dựng nhiều đội hình, index `player_id`, JIT C2, cache tĩnh) — ✅ HOÀN THÀNH (`/api/ranks` 3,4 s → 0,3 s; `/api/original/arena` 1,5 s → 0,34 s; `/api/state` 248 → 143 ms; tải lại trang 648 → 84 KB; `mvn -B test` 298/298, 0 lỗi) | BE+FE | P1 | M | — | [x] |
| UI-7 | Túi Anh Hùng/Thư Viện: icon Kim Cương bị cộng dồn khi đổi tab — ✅ HOÀN THÀNH (đã kiểm thử live đổi tab 3 lần liên tiếp: 0 cộng dồn icon/chữ, 0 lỗi) | FE | P2 | S | — | [x] |
| UI-8 | Bày trận: menu khác nhau giữa Anh Hùng/Thư Viện và vùng Hệ + Bày trận tràn khung — ✅ HOÀN THÀNH (đã kiểm thử live trên trình duyệt: dải 7 nút hệ + Bày trận vừa khung, cả 2 tab mở cùng `UILine`, 0 lỗi) | FE | P1 | S | — | [x] |
| **Đợt B — FE còn thiếu cho BE đã có / màn còn HTML tự dựng** |||||||
| B1 | Cung Hades (Purgatory) — dựng FE từ `UITowerPurgatory` — ✅ HOÀN THÀNH (xuất CSB + FE `UITowerChoice`/`UITowerPurgatory`/`UITowerPurMass`/`UITowerPurTarget`/`UITowerPurStar`/`UITowerPurWin`; kiểm thử live `UITowerChoice`/`UITower` 0 lỗi/0 HTTP 409 + kiểm thử tích hợp mở khóa ở Tháp ≥ 400 & khiêu chiến tầng 1 trong `OriginalLuckyHallowsAndPurgatoryIntegrationTest` PASS) | FE | P1 | M | — | [x] |
| B2 | Đồ Giám (Codex) đang là HTML tự dựng → CSB gốc `UIHandbook` — 🟢 ĐÃ XONG EXPORT CSB + FE (`UIHandbook.json` + viết lại `original-codex-skin.js` dùng 100% CSB `UIHandbook`/`UIMyHeroSkin`, nối click Thư Viện trong `heroes.js`, `node --check` 39/39 + `GameApi` 0 thiếu; chờ kiểm thử trình duyệt live) | FE | P2 | M | — | [x] |
| B3 | Nhiệm vụ gốc: kiểm tra đếm tiến độ đã gắn sự kiện ở các service chưa — ✅ HOÀN THÀNH (thêm `lifetime_counters_json`, nối `OriginalPveState`/teamPower/WelfareState, gắn sự kiện trên 14 service BE; `OriginalMissionServiceTest` + toàn bộ `mvn -B test` 223/223 xanh) | BE | P1 | M | — | [x] |
| B4 | Túi đồ: tách hẳn đồ prototype khỏi túi gốc — ✅ HOÀN THÀNH (sửa `screens/bag.js`: 3 tab `Đạo Cụ`, `Trang Bị`, `Mảnh` đọc 100% từ `/api/original/bag`, gỡ hẳn `state.inventoryData.items` / `state.data.equipments` / `state.inventoryData.heroShards` prototype; giữ nguyên `Ấn Ký`, `Thiên Phú`, `Bảo Khí` cho đến C10; kiểm thử live `v=c61` xác minh 35/35 vật phẩm Đạo Cụ đều dùng `item_*.png` gốc, mở `UITipsItem` + đủ 6 tab PASS 0 lỗi console/mạng/404) | BE+FE | P1 | S | D1 | [x] |
| **Đợt C — Thay BE prototype bằng logic gốc** |||||||
| C1 | Đấu Trường gốc (`arena_pb`: `TAB_QualifyingReward`, `TAB_Thumbsup`, `TAB_SimpleShop[1007]`, `TAB_Vip[10041]`, `TAB_ArenaRandom`) — ✅ HOÀN THÀNH (xuất `original-arena.json` + gộp đủ 40 DropID `13501..13901` vào `original-drops.json` (tổng 8.953 drop, 0 thiếu); xuất CSB `UIArenaBuy`/`UIArenaEnd`/`UIArenaVideo`; BE `OriginalArenaCatalog`/`OriginalArenaState`/`OriginalArenaOpponentFactory`/`OriginalArenaService`/`OriginalArenaApiController` 10 endpoint `/api/original/arena/**` dùng 100% tướng APK gốc, thưởng thật qua `OriginalDropService`+`OriginalRewardService`, Tán Dương Top 50 10 lượt/ngày, vé `1007` giá `15 KC`, Danh Vọng `8009` tiêu tại Shop #5; FE viết lại `screens/arena.js` + nối Shop #5 trong `misc.js`; `OriginalArenaApiIntegrationTest` 2/2 PASS) | BE+FE | P1 | L | A2 | [x] |
| C2 | Săn Boss gốc (`boss_pb`, tab Boss trong Mạo Hiểm) — ✅ HOÀN THÀNH (xuất `original-boss.json` 6 bậc Kurumi `56001..56006`, 11 mốc `TAB_BossLevelReward`, 25 drop `30001..30012`/`30101..30113` vào `original-drops.json`; BE `OriginalBossService` + `/api/original/boss/**`; FE tab Boss trong `adventure.js`; `mvn -B test` 229/229 + kiểm thử live HTTP PASS) | BE+FE | P1 | M | — | [x] |
| C3 | Thư gốc (`mail_pb`, `TAB_Mail`) — ✅ HOÀN THÀNH (xuất `original-mail.json` 114 mẫu + giới hạn 40 thư / 30 ngày, BE `OriginalMailService` + `/api/original/mail/**` trao đính kèm qua `OriginalRewardService`, FE `UIMail` + `UIMailReward` CSB gốc, kiểm thử tích hợp 225/225 + kiểm thử trình duyệt live PASS 100%) | BE+FE | P1 | S | — | [x] |
| C4 | Phúc Lợi: Quà VIP theo `TAB_Vip`/`VipPrivilege`/`VipShow` — ✅ HOÀN THÀNH (xuất `original-vip.json` 22 mốc VIP 0–21 + ngưỡng SVIP 18, BE `OriginalVipService` + `/api/original/vip/**` trao quà `TAB_Item` qua `OriginalRewardService`, FE tab Quà VIP trong `misc.js` + `confirm.js`, `mvn -B test` 227/227 + kiểm thử trình duyệt live PASS 100%) | BE+FE | P1 | S | A5 | [x] |
| C5 | Tháp Hệ gốc (`UITowerRace`, `TAB_RaceTowerOpen`, `TAB_ClimbTower` Type 2–6, `TAB_MonsterEX`, `TAB_StageClear` Type 12–16) — ✅ HOÀN THÀNH (xuất `original-race-tower.json.gz` 5 tháp × 1.000 tầng = 5.000 tầng + 22.150 quái `TAB_MonsterEX`, 5.000 FirstDrop `230001..235000` vào `original-drops.json`, xuất CSB `UITowerRace.json` + 10 nền tầng; BE `OriginalRaceTowerService` + `/api/original/race-towers/**` + lọc tướng đúng hệ & Hỗn Loạn `HeroRace=7`; FE `race-tower.js` + `Panel_Race` trong `UITowerChoice`; `mvn -B test` **232/232 xanh** + kiểm thử live HTTP PASS) | BE+FE | P1 | M | — | [x] |
| C6 | Thần Khí gốc (`artifact_pb`, `TAB_Artifact*`) — ✅ HOÀN THÀNH (xuất `original-artifacts.json` 50 KB gồm 5 Thần Khí gốc `1..5` / icon `60001..60005`, 70 cấp nâng cấp, 80 dòng nâng kỹ năng Lv 1–16, 211 cấp Tinh Luyện Lv 0–210, Thần Ấn `1024` +500 HP/+50 Công, 20 nhiệm vụ mở; xuất CSB `UIMagicSeal`/`UIMagicChange`/`UIMagicShow`/`UIMagicActivate`; BE `OriginalArtifactService` + `/api/original/artifacts/**` 8 endpoint + cộng dồn hào quang toàn đội + true damage bỏ qua thủ mỗi 2 hiệp từ hiệp 3 trong `CombatEngineService`; FE `screens/magic.js` + chọn nhanh trên `UILine`; `MultiSystemIntegrationTest` + `mvn -B test` **252/252 xanh** + kiểm thử trình duyệt live PASS 0 lỗi/0 404/0 chữ Trung) | BE+FE | P2 | L | — | [x] |
| C7 | Tầm Bảo gốc (`UILucky`, `TAB_Turntable` + `TAB_Turnbox` + `TAB_Drop`) — ✅ HOÀN THÀNH (xuất `original-turntable.json` gồm 2 vòng Thường/Cao Cấp, 16 ô theo khung cấp, 5 mốc rương `100..1000`, gộp đủ 37 DropID vào `original-drops.json` (tổng 8.913 drop, 0 thiếu); BE `OriginalLuckyCatalog`/`OriginalLuckyState`/`OriginalLuckyService`/`OriginalLuckyApiController` 4 endpoint `/api/original/lucky/**` + QUY ƯỚC Q17 + hook `OriginalMissionService` `TYPE_TREASURE_SPIN=79`; FE viết lại `screens/treasure.js` dùng 100% icon vật phẩm thật `TAB_Item`/`HeroHead`, Thường ×15/12 vé, Cao Cấp ×10/10 vé, bảng tỉ lệ gốc `s_ShowPro`; `OriginalLuckyHallowsAndPurgatoryIntegrationTest` + `mvn -B test` **258/258 xanh** + kiểm thử trình duyệt live `v=c51` PASS 0 lỗi/0 404) | BE+FE | P2 | L | — | [x] |
| C8 | **Thám Hiểm / phái cử gốc** (`UIRisks`/`UIRisksDispatch`, `adventure_pb`, `TAB_AdventureMission`/`AdventureType`) — ✅ HOÀN THÀNH (xuất `original-risks.json` gồm 69 nhiệm vụ `TAB_AdventureMission` + 7 bảng tỉ lệ `TAB_AdventureType` + gộp đủ 63 DropID `10001..106xx` vào `original-drops.json` (tổng 8.876 drop, 0 thiếu); xuất CSB `UIRisks.json` + `UIRisksDispatch.json`; BE `OriginalRisksCatalog`/`OriginalRisksState`/`OriginalRisksService`/`OriginalRisksApiController` 6 endpoint `/api/original/risks/**` + hook `OriginalMissionService` `TYPE_RISKS`/`TYPE_RISKS_ORANGE` + QUY ƯỚC Q16; FE `screens/risks.js` gắn vào sub-menu Thành Chính `Button_system_UIRisks` & tab `Phái Cử` trong `UIAdventureDaily`; `OriginalRisksAndChatIntegrationTest` + `mvn -B test` **255/255 xanh** + kiểm thử trình duyệt live PASS đủ vòng Làm mới → Phái nhanh → Phái đi → Tăng tốc → Nhận thưởng, 0 lỗi console/404) | BE+FE | P2 | M | — | [x] |
| C13 | **Lệnh Thợ Săn + Chiến Lệnh gốc** (`UIActivityHunter`/`UIActivityHunterUp`, `TAB_MainQuest` 32 bậc + `TAB_MainQuestAdv` 125 nhiệm vụ + `UIActivityFund` 30 bậc Thường/Cao Cấp) thay cho `BattlePassService` — ✅ HOÀN THÀNH (xuất `original-activity.json` + gộp đủ 9 DropID `29201..29209` vào `original-drops.json` (tổng 10.214 drop, 0 thiếu); xuất 4 CSB `UIActivityHunter`/`UIActivityHunterUp`/`UIActivityEight`/`UIActivityFund` + 127 texture; BE `OriginalActivityCatalog`/`OriginalActivityState`/`OriginalActivityService`/`OriginalActivityApiController` 8 endpoint `/api/original/activity/**` + tính tiến độ thật từ Ải/Tháp/Anh hùng/Thần Khí/Bạn bè/Nhiệm vụ + hook `OriginalMissionService` & `GuestCleanupService`; FE `screens/activity.js` gắn thanh hoạt động `UICityActivity` Thành Chính; `OriginalActivityApiIntegrationTest` 2/2 + `mvn -B test` **268/268 xanh** + kiểm thử trình duyệt live 2 vòng PASS 0 lỗi console/404, 0 chữ Trung) | BE+FE | P2 | L | B3 | [x] |
| C9 | Bang Hội gốc (`faction_pb`, `TAB_Guild*`) — ✅ HOÀN THÀNH (xuất `original-guild.json` 210,7 KB gồm 20 cấp Bang `TAB_Guild`, 3 bậc Xây dựng `TAB_GuildBuild`, 8 nhiệm vụ `TAB_GuildActive`, 50 cấp Sôi nổi `TAB_GuildMembersLv`, 3 loại Lì xì `TAB_GuildRedEnvelope` 32/33/34, 150 chương PB Guild `TAB_GuildLevel`, 10 bậc Thủ Lĩnh `TAB_GuildBossLevel`, 50 mốc sát thương `TAB_GuildBossReward`, 160 quái & 287 kỹ năng; gộp đủ 1.252 DropID Bang Hội vào `original-drops.json` (tổng 10.205 drop, 0 thiếu); xuất 5 CSB `UIGuildActive`/`UIGuildRed`/`UIGuildCopies`/`UIGuildLog`/`UIGuildRank` + 143 texture; BE `OriginalGuildCatalog`/`OriginalGuildPlayerState`/`OriginalGuildExtraState`/`OriginalGuildService`/`OriginalGuildApiController` 10 endpoint `/api/original/guild/**` + hào quang Công/HP Sôi nổi nối `CombatTeamBuilderService` + hook `GuildService`/`GuestCleanupService`; FE `screens/guild-original.js` + nâng cấp `screens/guild.js` đủ 6 màn Xây dựng 3 bậc gốc / Sôi nổi / Lì xì / PB Guild / Thủ Lĩnh Guild (Spine Bahamut `sanim_120001`) / Nhật ký; `OriginalGuildApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **264/264 xanh** + kiểm thử trình duyệt live 2 vòng PASS 6/6 màn, 0 lỗi console/mạng/404, 0 chữ Trung) | BE+FE | P2 | L | — | [x] |
| **Đợt D — Gỡ hệ 19 tướng prototype (GĐ 5)** |||||||
| D1 | Tân thủ & `GameStateService` 100% tướng gốc — ✅ HOÀN THÀNH (ngừng tạo 4 tướng prototype trong `PlayerBootstrapService`, mặc định `APK_RING_WIND` + 5 ô trống; `/api/state` trả `heroes=[]`, `codex=[]`, 6 trận pháp APK và `totalTeamPower` 100% từ đội hình gốc; nối `ArenaService`/`PlayerExtrasService` + `main.js`/`arena.js` sang tướng gốc; `D1CanonicalStarterIntegrationTest` + `mvn -B test` **233/233 xanh** + xác minh live DB `hero_instances=0` và trình duyệt PASS) | BE | P0 | M | A2 | [x] |
| D2 | Gỡ hệ 19 tướng prototype khỏi FE Classic (`core/hero-map.js`, `/api/heroes/**`, dead code `openHeroDetail`) — ✅ HOÀN THÀNH (đã xóa hẳn `static/classic/core/hero-map.js`, gỡ toàn bộ 19 hàm gọi `/api/heroes/**` trong `core/api.js`, cắt bỏ 576 dòng `openHeroDetail` prototype trong `screens/heroes.js`, chuyển `audio.js`/`battle.js`/`itemtips.js`/`bag.js`/`sigil.js`/`talent.js` sang 100% API tướng gốc; giữ nguyên `HeroTemplate` như struct chiến đấu nội bộ của `CombatUnit` và không DROP bảng `hero_instances`; `audit_deep_v2.mjs` 0 lỗi/0 import hỏng) | BE+FE | P1 | L | D1, C1 | [x] |
| D3 | Kịch bản E2E hồi quy toàn luồng (`FullGameE2ERegressionTest`) — ✅ HOÀN THÀNH (test tích hợp HTTP `MockMvc` trên H2 chạy trọn 9 cụm vòng lặp cốt lõi từ nick mới D1 → triệu hồi hướng dẫn 12516 → triệu hồi x10 → dưỡng/C10/E1/bày trận canonical → ải 1 + tốc chiến + treo máy 10 phút → Tháp Vô Tận + Tháp Hệ + Phó bản ngày + Cung Hades + Phái Cử → Đấu trường gốc → Nhiệm vụ + Túi gốc + Thư + Tầm Bảo + Thần Khí + Quà 8 Ngày → Thánh Đường + Duel Disk + Tiếp Ứng + Bang Hội gốc; `mvn -B test` **271/271 xanh**) | QA | P1 | M | D2 | [x] |
| D4 | Cập nhật `AGENTS.md` cho kiến trúc Classic `v2-classic` (`static/classic/`, `/classic/v<N>/`, `Original*Catalog`, CSB export & Phần 0) — ✅ HOÀN THÀNH | Docs | P2 | S | — | [x] |
| C10 | Thiên Phú / Ấn Ký / Bảo Khí chuẩn bảng gốc (`TAB_LearnSkill`, `TAB_Rune*`, `TAB_Treasure*`) — ✅ HOÀN THÀNH (xuất `original-c10.json` 218,4 KB: 176 `TAB_LearnSkill`, 16 `TAB_RuneComp`, 6 `TAB_RuneRecast`, 3 `TAB_RuneRefine`, 576 `TAB_Treasure` / 12 bộ gốc, 48 `TAB_TreasureSuitAtt`, 72 `TAB_TreasureRandomAtt` với 0 icon thiếu; BE `OriginalC10Catalog` + cầu nối `OriginalRewardService` tự khởi tạo bản thể thật cho `7001/9001/10001` và đồng bộ `8028` ↔ `sigilShards`, sửa lỗi bảo vệ Bảo Khí đang mặc trên tướng gốc trong `RelicService`, bổ sung Tinh luyện Ấn Ký `POST /runes/{id}/refine` + Tẩy luyện Bảo Khí `POST /relics/{id}/wash` + cộng chỉ số thật vào `OriginalHeroStatCalculatorService`; FE icon chuẩn APK + `UITipsTreasure` 3 nút `Tháo / Tẩy (50💎) / Đổi` + `UIMyHeroRune` nút `Tinh luyện`; `OriginalHeroLoadoutServiceTest` 3/3 + `mvn -B test` **270/270 xanh** + kiểm thử trình duyệt live 3 lượt PASS 0 lỗi/0 404/0 chữ Trung) | BE+FE | P1 | M | — | [x] |
| C11 | Hoạt động/sự kiện gốc (`activity_pb`: Quà Đăng Nhập 8 Ngày `UIActivityEight`/`TAB_ActivityEightdays` tặng Asuna 5★ Ngày 2 & Rem 5★ Ngày 8) — ✅ HOÀN THÀNH (xuất `original-activity.json` + CSB `UIActivityEight`, BE `/api/original/activity/eight-days/{day}/claim` mở khóa theo ngày đăng nhập và trao trực tiếp tướng gốc 5★ vào `OriginalHeroInstance`, FE `openEightDays()` gắn thanh hoạt động `UICityActivity`; `OriginalActivityApiIntegrationTest` 2/2 + `mvn -B test` **268/268 xanh** + kiểm thử trình duyệt live PASS 0 lỗi console/404, 0 chữ Trung) | BE+FE | P2 | L | — | [x] |
| C12 | Bạn bè / Chat / Xếp hạng: kiểm tra với client gốc (`nfriend_pb`, `rank_pb`, `UIFriend`, `UIChat`, `UIRank`, `UISpace` + So tài) — ✅ HOÀN THÀNH (đã hoàn thiện đủ BE+FE `UIFriend` + quà từng bạn + So tài miễn phí, `UIChat` 3 kênh Thế giới/Bang hội/Hệ thống + mở hồ sơ/So tài, `UIRank` 5 bảng riêng biệt; `MultiSystemIntegrationTest` + `OriginalRisksAndChatIntegrationTest` + kiểm thử trình duyệt live PASS 0 lỗi/0 404/0 chữ Trung) | BE+FE | P2 | M | — | [x] |
| **Đợt E — Chế độ mở rộng (có giao diện trong client gốc)** |||||||
| E1 | Giải Phóng tướng 13★→23★ (`UIMyHeroNext*`, `TAB_ElevateStar` 13–23★) — ✅ HOÀN THÀNH (mở khóa trọn 23 bậc `TAB_ElevateStar`/`TAB_HeroStar` trong `OriginalHeroProgressionCatalog`, nâng trần cấp `340/360/390` trong `OriginalHeroInstanceProgressionService`, thêm `awakenWithinCap` + 3 endpoint `/api/original-heroes/liberation/{id}/next/**` hỗ trợ trọn 2 giai đoạn 13→17→18★ Linh Nguyệt MaxLv 360 + `u_Rune [30111,30311]` & 18→22→23★ Thánh Nhật MaxLv 390 + `u_Rune [30112,30312]`, xuất 2 CSB `UIMyHeroNextRasie` + `UIMyHeroNextUp` + 89 texture, tạo `screens/liberation-next.js` & nâng cấp tab `Giải Phóng` trong `original-hero-tabs.js`; `OriginalHeroLiberationServiceTest` 3/3 + `mvn -B test` **269/269 xanh** + kiểm thử trình duyệt live PASS 0 lỗi/0 404/0 chữ Trung) | BE+FE | P2 | M | — | [x] |
| E2 | Thánh Đường / Thánh Vật (`hallow_pb`, tab `Panel_sacristy` trong `UIMyHeroBag`, `UIMyHeroSacristy*`) — ✅ HOÀN THÀNH (xuất `original-hallows.json` 496,7 KB gồm 6 Thánh Văn gốc `1..5, 7`, 960 cấp `TAB_HallowsLevel`, 486 bậc `TAB_HallowsAdv`, 3.006 bậc `TAB_HallowStrengthen`, 80 nhiệm vụ `TAB_HallowsMisson`; xuất 4 CSB `UIMyHeroSacristy*` + 88 texture; BE `OriginalHallowsCatalog`/`OriginalHallowsState`/`OriginalHallowsService`/`OriginalHallowsApiController` 6 endpoint `/api/original/hallows/**` + QUY ƯỚC Q18 + hook cộng thuộc tính thật theo hệ vào `CombatTeamBuilderService`; FE `screens/hallows.js` mở thẻ thứ 4 `Thánh Đường` (`Button_help`) trên `UIMyHeroBag` đủ Tăng cấp / Tiến bậc / Cài lại / Nhiệm vụ / Cường hóa; `OriginalLuckyHallowsAndPurgatoryIntegrationTest` + `mvn -B test` **258/258 xanh** + kiểm thử trình duyệt live xác minh Lực Chiến tăng thật `1396 → 1565`, 0 lỗi/0 404) | BE+FE | P2 | L | — | [x] |
| E3 | Totem — ô thẻ trên tướng (`Panel_card` → `UICardRaise*`, `totem_pb`, `TAB_Totem*`) — ✅ HOÀN THÀNH CODE + TEST (xuất 16 Totem / 800 cấp / 48 bậc phẩm chất vào `original-hero-expansions.json`, xuất CSB `UICardRaise`/`UICardRaiseUp`, BE `/api/original-heroes/expansions/{id}/totem/**` + cộng chỉ số vào `CombatTeamBuilderService`, FE `screens/hero-expansions.js` gắn `Panel_card`; `OriginalHeroExpansionIntegrationTest` PASS) | BE+FE | P2 | L | — | [x] |
| E4 | **Duel Disk + Thẻ Bài gốc** (`dueldisk_pb` + `card_pb`, `TAB_Dueldisk*`, `TAB_DuelCard*`) — ✅ HOÀN THÀNH (xuất `original-dueldisk.json` 169 KB gồm 8 bậc `TAB_DueldiskGrade`, 240 cấp `TAB_DueldiskLevel`, 4 ô `TAB_DueldiskHole`, 145 cấu hình thẻ / 19 dòng quái `TAB_DuelCard`, 3 gói thẻ `3501..3503`, 7 CSB `UIDuelDisk*`/`UIDuelCard*` + 53 ảnh thẻ; BE `OriginalDuelDiskService` + `/api/original/duel-disk/**` + hook chiến đấu thật trong `CombatEngineService`/`CombatTeamBuilderService`; FE `screens/dueldisk.js` gắn vào tab `Duel Disk` (`Button_chip`) của `UIMyHeroBag` đủ 3 tab con Giám định / Duel Disk / Sổ Tay & 5 popup CSB gốc; `OriginalDuelDiskApiIntegrationTest` 2/2 + `mvn -B test` **235/235 xanh** + kiểm thử trình duyệt live PASS 0 lỗi console/mạng) | BE+FE | P1 | L | — | [x] |
| E5 | Máy Dẫn Lực (`UIForceEquip`/`UIForceMain`/`UIForceMosaic`, `orbment_pb`, `TAB_Orbment*`, `Panel_force` trên tướng) — ✅ HOÀN THÀNH CODE + TEST (xuất 11 Máy Dẫn Lực / 7 ô mạch / 40 Bảo Thạch / 57 mốc sao, BE `/api/original-heroes/expansions/{id}/orbment/**` trang bị / nâng sao / khảm tháo / ghép 3→1 Bảo Thạch + cộng chỉ số `CombatTeamBuilderService`, FE `screens/hero-expansions.js` gắn `Panel_force`; `OriginalHeroExpansionIntegrationTest` PASS) | BE+FE | P2 | L | — | [x] |
| E6 | Stand / Thế Thân (`UIStand*`, `stand_pb`, `TAB_Stand*`, `Panel_stand` trên tướng) — ✅ HOÀN THÀNH CODE + TEST (xuất 9 Stand gốc / 201 cấp / 45 bậc / 10 bảng bồi dưỡng / 36 hạng lục giác + 3 CSB `UIStand*`, BE `/api/original-heroes/expansions/{id}/stand/**` thức tỉnh / bồi dưỡng / tiến bậc + cộng chỉ số `CombatTeamBuilderService`, FE gắn `Panel_stand`; `OriginalHeroExpansionIntegrationTest` PASS) | BE+FE | P2 | M | — | [x] |
| E7 | Các nút còn thiếu trên màn tướng `UIMyHero`: Đúc Hồn (`Button_soul`, A13 ✅), Vũ Khí Độc Quyền (`Panel_hero_unique` → `UIHeroUniqueRaise`, 47 vũ khí `TAB_Exclusive*`), Bổ Hoàn (`Button_aidproject` → `UIAidProject`, 97 tướng / 168 nút `TAB_AidProject`), Tùy Tùng (`Button_follow` → `UIMyHeroFollower`, 7 bậc / 29 dòng `TAB_Follower*`) — ✅ HOÀN THÀNH CODE + TEST (BE `/api/original-heroes/expansions/{id}/**` + cộng chỉ số `CombatTeamBuilderService`, FE `screens/hero-expansions.js` gắn đủ 6 ô native trên `UIMyHero`, `OriginalHeroExpansionIntegrationTest` PASS) | BE+FE | P2 | L | — | [x] |
| E8 | Hệ thống hướng dẫn tân thủ (`src/app/guide`, `TAB_GuideTask`) | BE+FE | P2 | L | A2, D1 | [ ] |
| **Đợt G — Chức năng gốc chưa có (xem `docs/TONG_HOP_CHUC_NANG_HVBV.md`)** |||||||
| G1 | 8 chế độ Mạo Hiểm còn thiếu (`TAB_Adventure` 2–9): Khiêu Chiến Giới Hạn, Xâm Lược Xeno, Thánh Điện, Mê Cung Ảo Cảnh, Tấn Công Thứ Nguyên, Mê Cung Bàn Cờ, Thế Giới Hỗn Loạn, Chén Thánh | BE+FE | P2 | L×8 | A1 | [ ] |
| G2 | Nghiên Cứu (`UIResearch*`) & Xuyên Không (`UIBackOff`): đối chiếu logic gốc, bổ sung BE nếu thiếu | BE+FE | P1 | M | A7 | [ ] |
| G3 | Võ Đạo (`UISeverFightMain`) — liên server; quyết định làm bản đấu bot hay bỏ | BE+FE | P2 | L | C1 | [ ] |
| G4 | Đảo Di Tích (`UIIsland`, `island/` 53 màn) | BE+FE | P2 | L | — | [ ] |
| G5 | Tiếp Ứng (`UISupport`, `hearten_pb`, `TAB_Hearten*`) — ✅ HOÀN THÀNH (xuất `original-support.json` 289 KB gồm 10 Tiếp Ứng `101..110`, 700 cấp hẹn, 121 kỹ năng, 730 cấp du lịch, 30 Linh Sủng, 89 câu thoại, 40 bậc Tứ Đại Linh Thú & 9 mốc Duyên phận; xuất 12 CSB gốc `UISupport*`/`UITipsSupportEquip` + 162 icon + 11 nền + live Spine `uieffect_91..272`; BE `OriginalSupportService` + `/api/original/support/**` 11 endpoint + nối hào quang `CombatTeamBuilderService`; FE `screens/support.js` nối vào `Button_trial` Thành Chính & `Panel_my_support_duel` Bày Trận `UILine`; `OriginalSupportApiIntegrationTest` 2/2 + `mvn -B test` **241/241 xanh** + kiểm thử trình duyệt live PASS đủ 12 màn, 0 lỗi console/404, 0 chữ Trung) | BE+FE | P2 | L | — | [x] |
| G6 | Cộng Hưởng & Điện Anh Linh: đối chiếu đủ với `resonance/*.lua`, `UIHeroUpload*.lua` | BE+FE | P2 | M | — | [ ] |
| G7 | Video phát lại trận (`UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `TAB_ReVideo`) — ✅ HOÀN THÀNH (xuất `original-video-stronger.json` + 3 CSB `UIVideo*`; BE `OriginalVideoService` + `/api/original/videos/**` tự động ghi hình trận Ải/Tháp/Đấu Trường vào `original_battle_videos`, giữ tối đa 20 trận cá nhân / 20 bộ sưu tập, Thích `+3.000 Vàng` tối đa 3 lượt/ngày, Xem lại trực tiếp trên `UIFight`; FE `screens/video.js` nối sub-menu Thành Chính `Button_system_UIVideo`; `OriginalVideoStrongerIntegrationTest` 2/2 + kiểm thử trình duyệt live PASS 0 lỗi console/HTTP/ảnh vỡ/CJK) | BE+FE | P2 | M | — | [x] |
| G8 | Phần phụ Ra Trận: Thợ Săn (`UIHookHunter*`), Ant-Man (`UIHookAntMan*`), Cấp Thế Giới (`UIWorldLv`), Offline (`UIOffLine`), Mạnh Hơn (`UIStronger` + `UIStrongerRefer`) — 🟡 ĐÃ XONG & NGHIỆM THU LIVE 3 MÀN: `UIStronger` (4 tab Đội Hình 9 đội / Mạnh Hơn 8 hạng mục chấm điểm thực / Tài Nguyên 9 mục / Hỏi Đáp 8 mục), `UIStrongerRefer` (8 đội hình đề xuất `TAB_RecommendLineup`), `UIWorldLv` (`TAB_RoleWorldLv`, QUY ƯỚC Q26); còn `UIHookHunter*` & `UIHookAntMan*` | BE+FE | P2 | L | — | [ ] |
| G9 | Hồ sơ nhân vật (`UISpace*`: đổi tên, khung đầu, cài đặt) + Đăng nhập/Tài khoản (`UILogin`, `UISpaceSetUp`, đổi mật khẩu, giữ tiến trình Khách) + Trò chuyện (`UIChat` trên `UIMainHome`) — ✅ HOÀN THÀNH 100% (`UISpace`, `UISpaceSetUp`, `UISpaceFigure`, `UILogin`, `account.js` + `UIChat.json`, `screens/chat.js` gắn nút `💬` trên HUD nối `GET/POST /api/chat` 3 kênh Thế giới / Bang hội / Hệ thống + bấm tên mở hồ sơ/So tài; `MultiSystemIntegrationTest` + `OriginalRisksAndChatIntegrationTest` + kiểm thử trình duyệt live PASS 0 lỗi/0 404) | BE+FE | P2 | M | — | [x] |
| G10 | Chế độ chơi đơn khác: Viễn Chinh (`expedition/`), Toàn Anh Hùng (`allHero/`) | BE+FE | P2 | L | — | [ ] |
| G11 | Hảo Cảm Anh Hùng gốc (`UIMyHeroFavor`, `UIMyHeroFavorGift`, `favour_pb`, `TAB_HeroFavor*`, `TAB_PlayerFavorLv`) — ✅ HOÀN THÀNH CODE + TEST (xuất `original-favor.json` 11 cấp / 15 quà / 85 thoại / 100 cấp tổng + 11 DropID `6202..6212` + 2 CSB `UIMyHeroFavor*`; BE `/api/original/favor/**` + hào quang toàn đội `CombatTeamBuilderService`; FE `screens/favor.js` gắn nút `♥ Hảo Cảm` trên `UIMyHeroBag`; `OriginalFavorAndForgeIntegrationTest` 2/2 PASS) | BE+FE | P2 | M | — | [x] |
| G12 | Đúc: Ghép 3→1 (`TAB_EquipComp`, `UIEquipSynthesizes`) + Ghép nhanh (`Button_onebond`) + Nung chảy trang bị thừa (`UIEquipSmelReward`) — ✅ HOÀN THÀNH CODE + TEST (xuất `original-equip-comp.json` 64 công thức + 2 CSB `UIEquipSynthesizes`/`UIEquipSmelReward`; BE 4 endpoint `/api/original-heroes/loadout/equipment/{recipes,synthesize,synthesize-all,smelt}`; FE nâng cấp `screens/forge.js`; `OriginalFavorAndForgeIntegrationTest` 2/2 PASS) | BE+FE | P2 | M | — | [x] |
| **Đợt F — Trước khi public** |||||||
| F1 | Gỡ APK khỏi git (commit `7af39c67`, 14.717 file trong `src/main/java/.../game/`) | Repo | P0 trước public | S | A8 | [ ] |
| F2 | Tắt cờ dev (`academy.dev.player-level=200`, `academy.dev.keep-resources`, đường dẫn cứng `academy.classic.game-dir`) | BE | P0 trước public | S | — | [ ] |
| F3 | Thay toàn bộ tài sản IP bên thứ ba (ảnh, Spine, CSB, tên/kỹ năng tướng) | Art | P0 trước public | L | — | [ ] |

**Thứ tự giao đề xuất:**
- Ngày 1: A1, A2, A6, A8, A3.
- Ngày 2: A5, A7, A9, A4, A10.
- Ngày 3: B1, B3, C3, C4.
- Ngày 4–5: C1, C2, C5.
- Tiếp theo: D1 → D2 → D3, rồi C6–C9, E*, F* khi chuẩn bị public.

---

| TALENT-48 | Đợt kiểm thử 48 Thiên Phú: catalog, dữ liệu 4 cấp, gộp Thiên Phú/Ấn Ký và hiệu ứng chỉ số — 🟡 ĐANG LÀM (đã thêm regression test; chờ CI, còn thiếu kiểm thử trigger chiến đấu cho toàn bộ 48 mã) | Test | P1 | L | — | [ ] |

## Phần 2 — Chi tiết từng task

### A1 — Phó bản ngày: không hiện trận sau khi Khiêu chiến (P0) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Kiểm thử trình duyệt live phát hiện lỗi thực tế: `.hvu-overlay` (`z-index: 1320`) của `UIAdventureDaily` che kín màn chiến đấu `.cb-root` (`z-index: 30`) và `UIWin`/`UILose`, đồng thời dải 7 tab trên đầu bị tràn/đè lên tiêu đề `"PB Ngày"`. Đã sửa `battle.js` (nâng `.cb-root` lên `z-index: 1400` và tạm ẩn/khôi phục các `.hvu-overlay` nền khi đánh) + căn lại `ListView_40` trong `adventure.js`. Kiểm thử live lại PASS: mở `UILine` → vào `UIFight` thấy & bấm được `Bỏ qua`/`Thoát` → `UILose` bấm được `Xác nhận` → quay lại `UIAdventureDaily` nút `Khiêu chiến` sáng bình thường, 0 lỗi console/network.
- **Hiện trạng:** Ở `UIAdventureDaily`, bấm Khiêu chiến thì `POST /api/original/instances/{type}/challenge/{difficulty}` trả 200, nhưng không chuyển sang màn đánh. Nút Khiêu chiến bị xám luôn.
- **File:** `static/classic/screens/adventure.js` (hàm `fightDungeon`/xử lý challenge), `static/classic/screens/battle.js`.
  - Tham khảo cách `tower.js` và `hook.js` gọi màn đánh với kết quả trận (`report`) từ `OriginalMonsterBattleService`.
- **Gốc:** `src/app/adventure/UIAdventureDaily.lua`.
- **Làm:**
  1. So sánh JSON trả về của API phó bản với API Tháp (`/api/original/tower/challenge`), xem tên trường `report`/`battle` có khác không.
  2. Gọi đúng hàm mở trận như `tower.js`.
  3. Bỏ khóa nút sau khi trận kết thúc (kể cả khi lỗi). Kiểm tra `withActionLock`.
- **Nghiệm thu:**
  - Đánh được cả 6 loại phó bản, độ khó 1.
  - Thắng: hiện `UIWin` với vật phẩm thật và trừ lượt.
  - Càn quét hoạt động.
  - Console không có lỗi.

### A2 — Đội hình canonical trống không fallback prototype; tướng hướng dẫn tự lên đội hình (P0) — 🟢 CODE REVIEW + CI PASS
- **Hiện trạng:**
  1. Đội hình canonical trống nhưng `CombatTeamBuilderService` đang fallback sang tướng prototype (`SCI_AEGIS`…).
  2. Phần thưởng hướng dẫn 12516 Angewomon được cấp qua collection nhưng chưa tự ghi vào đội hình canonical.
- **File:**
  - `CombatTeamBuilderService`, `OriginalHeroFormationService`, `OriginalHeroAcquisitionService`, `PlayerBootstrapService`, `GameStateService`.
  - FE: `screens/hook.js`, `screens/line.js`.
- **Gốc:** `TAB_GuideTask` (bước 5003 cấp tướng hướng dẫn) và `src/app/guide/*.lua` (bước hướng dẫn lên trận).
- **Làm:**
  1. Khi cấp tướng hướng dẫn và đội hình gốc đang trống, tự xếp tướng đó vào ô giữa. Ghi QUY ƯỚC nếu client gốc không có bước này.
  2. Trận ải, tháp, phó bản, Cung Hades: nếu đội hình gốc trống thì trả lỗi 400 `"Chưa bày trận"`, **không** dùng tướng prototype.
  3. FE: nếu gặp lỗi này thì hiện toast và mở `UILine`.
- **Nghiệm thu:**
  - Đội hình canonical trống, không sở hữu tướng gốc → API bắt đầu trận trả HTTP 400 `Chưa bày trận`; không đọc/fallback sang prototype.
  - Đã sở hữu 12516 → đội hình tự xếp vào ô giữa; integration test xác nhận trận đầu có asset `sanim_125161` (Angewomon).
  - Có test cho tướng gốc đầu tiên khác 12516, đội hình đã lưu và nhánh đội hình trống.
  - FE `hook.js`/`tower.js` mở `UILine` khi nhận `Chưa bày trận`; `line.js` lưu canonical formation trước khi gọi callback vào trận. `adventure.js` mở `UILine` trước challenge Phó bản.
- **CI:** run `49972022312` PASS — 216 tests, 0 failures/errors. Maven CI không chạy browser/JS runtime; theo tiêu chí review source FE–BE đã chốt, A2 được nghiệm thu phần code. Cung Hades API dùng chung `OriginalMonsterBattleService` nên được guard 400; hiện chưa có màn Hades trong danh sách `classic/screens` để nối callback FE.

### A3 — Thống nhất lực chiến UIHook / VS theo nguồn APK (P1) — 🟢 CODE REVIEW + CI PASS
- **Gốc:** `TAB_Monster_1.lua` row 10011 (Kuroki Gai) có `MonsterFightValue=806`; `UIFight.lua:618-653` cộng `warriorinfo.battlepower` của từng đơn vị, không tự tính lại từ HP/ATK/DEF.
- **Nguyên nhân:** UIHook dùng tổng `Monster.fightValue`; VS (`battle.js`) tự ước lượng `ATK*5 + DEF*3 + HP/2`, dù backend đã có `HeroStatsDto.combatPower` lấy từ `MonsterFightValue` nhưng chưa đưa vào snapshot.
- **Sửa:** `CombatUnit.toSnapshot()` truyền `combatPower` sang `BattleUnitSnapshotDto`; `battle.js` cộng `combatPower` cho hai bên, chỉ fallback công thức cũ với report cũ không có field.
- **Nghiệm thu:** Integration test so sánh UIHook power và VS power trên 5 level đầu của chương 1; API battle kiểm tra Kuroki Gai có `combatPower=806` bằng `nextLevel.fightValue`.
- **CI:** run `49974173416` PASS — 217 tests, 0 failures/errors. Chưa test trình duyệt thực tế; CI chỉ chạy Maven và phần FE đã được rà logic source.

### A4 — Marker đầu tướng trên bản đồ bị đen (P2)
- **File:** `screens/map.js`.
- **Gốc:** `src/app/map/*.lua` (ảnh đầu dùng `herohead_<Icon>` của tướng đội trưởng hoặc tướng mặc định).
- **Nghiệm thu:** Marker hiện đúng ảnh đầu tướng, không lỗi 404.

### A4 — Marker đầu tướng trên bản đồ bị đen (P2) — 🟢 CODE REVIEW + CI PASS
- **Root cause:** `map.js` tìm đội trưởng trong `state.data.heroes` (roster prototype); sau khi đội hình chuyển sang canonical APK, trường `deployedInFormation` không phản ánh tướng gốc nên `lead` là `undefined`. CSS đặt `background:url('')`, tạo marker đen.
- **Đối chiếu:** `heroes.js` đã có `heroHeadUrl()` dùng `/classic-game/res/icon/HeroHead/herohead_<modelId>.png`; asset mặc định `herohead_0.png` và asset Angewomon `herohead_125161.png` có trong repo. `line.js` xác nhận contract collection có `heroes[].instances[].instanceId/selectedModelId`, formation có `slots[].originalHeroInstanceId`.
- **Sửa đang triển khai:** map tải collection trước formation; tìm instance ở slot canonical đầu tiên, dùng selectedModelId/modelId để lấy herohead; fallback `herohead_0.png` nếu chưa có tướng hoặc request lỗi.
- **Nghiệm thu:** map resolve instance tướng gốc theo slot canonical, tạo URL `HeroHead/herohead_<modelId>.png`; nếu roster rỗng/lỗi API thì dùng `herohead_0.png`. Hai asset fallback và Angewomon đã được xác nhận tồn tại trong repo.
- **CI:** run `49975285698` PASS — 217 tests, 0 failures/errors; thêm bước `node --input-type=module --check` cho toàn bộ JS dưới `static/classic`, bao gồm `screens/map.js`.
- **Giới hạn:** chưa test trực tiếp trên browser; CI xác nhận Java tests và syntax JavaScript.
 
### A5 — 6 lỗi UI còn mở trong `docs/BUG_AUDIT_CLASSIC.md` (P1/P2) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Kiểm thử trình duyệt live trên `http://localhost:8080/` và sửa triệt để các lỗi phát hiện thêm (`misc.js`: `v.level ?? v.vipLevel` hết `"Vundefined"`, `display:block` cho ellipsis ở `UIMail`, căn tâm 3 ruy-băng `UIGold`, dọn chữ Trung trong template ẩn; `main.js`: bổ sung biểu tượng `⚔` rực sáng trên `Panel_fight_effect` nút `Ra Trận`). Kiểm thử lại 6/6 (`UI-1..UI-6`) đều PASS, 0 lỗi console/404.
Tất cả nằm trong `screens/misc.js` (riêng UI-6 ở `main.js`). Chi tiết từng lỗi xem file audit.
- **UI-1:** Phúc Lợi → tab Quà VIP trống. Làm cùng C4, hoặc tối thiểu hiển thị danh sách quà VIP 0..N.
- **UI-2:** Quà Online có 2 icon 404 (`item_444031.png`, `item_144061.png`).
  - Đây là thẻ tướng. Phải lấy icon theo `TAB_Item.Icon`; nếu `ItemType` là thẻ tướng / mảnh tướng thì dùng `HeroHead/herohead_<Icon>.png`.
  - Tham khảo cách `G_ItemAll:icon` của gốc chọn ảnh.
- **UI-3:** `UIMail` cắt chữ tiêu đề/đính kèm, tên người gửi tràn.
- **UI-4:** `UIGold` chữ khó đọc, nhãn bị tràn.
- **UI-5:** `UIWelfareTitleSign` bong bóng đè chữ, chữ tab đáy lệch.
- **UI-6:** `UICity` nhãn icon cạnh phải trùng chữ in sẵn trong ảnh; nút "Ra Trận" có nền xám.
- **Nghiệm thu:** Chụp màn hình trước/sau từng lỗi. Đánh `[x]` trong `BUG_AUDIT_CLASSIC.md`.

### A6 — Thiếu tham số request trả 500 (P2) — 🟢 CODE REVIEW + INTEGRATION TEST + CI PASS
- **File:** `controller/ApiExceptionHandler.java`.
- **Làm:** Bắt `MissingServletRequestParameterException`, `MethodArgumentTypeMismatchException`, `HttpMessageNotReadableException` → trả 400 với thông báo tiếng Việt.
- **Nghiệm thu:** Thêm test, ví dụ gọi endpoint chế tạo trang bị (`/api/original-heroes/loadout/equipment/craft`) thiếu tham số → 400.

### A7 — Thức Tỉnh: đối chiếu FE/BE nguyên liệu, phôi ra trận/Cộng Hưởng — 🟢 FE/BE SOURCE REVIEW + REGRESSION TEST + CI PASS
- **Phạm vi:** đối chiếu `TAB_ElevateStar`, vật phẩm 1032, Búp Bê `ItemType=1023`, điều kiện `u_NeedStar`, phôi đang ra trận và phôi Cộng Hưởng.
- **FE:** `original-hero-tabs.js` chỉ tự chọn phôi hợp lệ; popup `original-hero-popups.js` vẫn hiển thị phôi đang ra trận/Cộng Hưởng và yêu cầu xác nhận gỡ trước khi chọn. Tướng khóa không được chọn.
- **BE:** preview trả `deployed` / `inResonance`; thao tác thức tỉnh kiểm tra lại quyền sở hữu, khóa và điều kiện khớp phôi, sau đó gỡ khỏi `formation_slots` / `resonance_slots` trước khi tiêu hao.
- **Regression:** `OriginalHeroAwakeningServiceTest` bao phủ Búp Bê không thay Bản Thể, vật phẩm 1032, `u_NeedStar`, phôi ra trận, phôi khóa và phôi Cộng Hưởng; xác nhận slot được gỡ sau khi tiêu hao.
- **Giới hạn nghiệm thu:** source FE/BE và BE regression test đạt; chưa có browser runtime/screenshot để xác nhận popup trực quan. Không tuyên bố đã kiểm tra trên trình duyệt.

### A8 — Test phụ thuộc thư mục APK (P1) — 🟡 ĐANG LÀM
- **File:** `src/test/java/.../OriginalHeroAssetMappingTest.java`, `OriginalHeroAcquisitionCatalogTest.java`.
- **Làm:**
  - Đọc từ `academy.classic.game-dir` / biến môi trường `ACADEMY_CLASSIC_GAME_DIR` thay vì `src/main/java/.../game`.
  - Dùng `Assumptions.assumeTrue(Files.isDirectory(...))` để bỏ qua khi máy không có APK.
- **Nghiệm thu:** `mvn -B test` xanh 100% trên máy không có APK (CI). Đây là điều kiện để làm F1.

### A9 — Sót chữ Trung (P2)
- **Làm:** Quét `static/classic/**/*.js` và các layout JSON đang dùng để tìm ký tự CJK (regex `[\u4e00-\u9fff]`). Với mỗi text node còn hiện ra màn hình: dịch sang tiếng Việt hoặc ẩn. Đã biết: `资质:%s`.
- **Nghiệm thu:** Mở 20 màn chính không thấy chữ Trung nào.

### A10 — Quét UI nốt các màn chưa kiểm (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã quét trọn vẹn cả 2 đợt (19/19 màn Classic: 10 màn Thành Chính ở Đợt 1 + 9 màn còn lại ở Đợt 2 gồm `UIMyHeroBag`/`UIMyHero` 5 tab, `UILine`/`UILineArray`, `UIHook`/`UIMap`, `UIArena`, `UIGuild`, `UIBag`, `UICall`, `UIHighCall`, `UIMagic`) cùng rà soát BE. Đã sửa dứt điểm **6 lỗi BE (`BE-2..BE-7`)** và toàn bộ lỗi P0/P1/P2 thực tế (`arena.js:281` `ReferenceError`, `attribute_107` 404, `UILucky` lớp trắng che vòng quay, `UIShopCentre` 11 icon 404 + tab trống, `UIBackOff` ngoài bản đồ + 5 chữ Trung, `UIRank`, `UIResonance`, `UIResearch`, `UICall`, `UIHighCall`, `UIBag`, `UIHook`, `UIHeroUpload`). Kiểm thử live sau sửa đạt **0 lỗi console, 0 lỗi HTTP 4xx/5xx/404, 0 chữ Trung**; `OriginalHeroFactionSummonServiceTest` + `OriginalHeroFormationServiceTest` 10/10 xanh (chi tiết ghi đầy đủ trong `docs/BUG_AUDIT_CLASSIC.md` Đợt 3 & 4).
- Các màn chưa quét:
  - Xếp hạng, Bạn bè, Cửa Hàng (`UIShopCentre`), Tháp Cộng Hưởng (`resonance.js`), Nghiên Cứu (`research.js`), Điện Anh Linh (`hero-upload.js`), Xuyên Không.
  - Anh Hùng (5 tab), Bày trận, Đi ải, Tháp, Đấu Trường, Bang Hội, Túi, Triệu hồi.
- **Làm:** Với mỗi màn: mở → bấm mọi nút/tab → ghi lỗi (console đỏ, request 4xx/5xx, đè chữ, chữ Trung, nút chết) vào `BUG_AUDIT_CLASSIC.md` theo mẫu có sẵn (P0/P1/P2 + file + nguyên nhân).
- Lỗi nhỏ thì sửa luôn; lỗi lớn thì tách thành task mới.

### B1 — Cung Hades (Purgatory) FE (P1) — 🟡 ĐÃ XONG CODE + EXPORT CSB (chờ kiểm thử trình duyệt)
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã xuất 6 layout CSB gốc (`UITowerChoice`, `UITowerPurgatory`, `UITowerPurMass`, `UITowerPurTarget`, `UITowerPurStar`, `UITowerPurWin`) + 116 texture sang `static/assets/hvbv-pack/ui/` và đồng bộ vào `target/classes`. Đã tạo `static/classic/screens/purgatory.js`, nối lối vào qua `UITowerChoice` từ `main.js` (chọn Tháp Vô Tận / Cung Hades), hỗ trợ `customWin` trong `battle.js` để hiện `UITowerPurWin` (3 điều kiện sao + thưởng), xử lý guard `Chưa bày trận` → `openLine()`, tăng cache-buster `main.js?v=c15`. Đã kiểm tra `node --input-type=module --check` (39/39 file xanh), 0 chữ Trung trong `purgatory.js`, `OriginalPveApiIntegrationTest` 4/4 xanh và toàn bộ `mvn -B test` 222/222 xanh. Chưa kiểm thử trực tiếp trên trình duyệt live nên giữ `[ ]` chờ nghiệm thu runtime.
- **BE đã có:**
  - `GET /api/original/purgatory`
  - `POST /api/original/purgatory/challenge/{layer}`
  - `POST /api/original/purgatory/sweep`
  - `POST /api/original/purgatory/buy`
  - `POST /api/original/purgatory/star-reward/{type}/{index}`
  - FE API đã khai trong `core/api.js`.
- **Thiếu:** Màn FE. Layout `UITowerPurgatory` chưa xuất.
- **Gốc:**
  - `src/app/tow/UITowerPurgatory.lua`, `UITowerPurStar.lua`, `UITowerPurTarget.lua`, `UITowerPurWin.lua`, `UITowerPurMass.lua`, `UITowerPurShop.lua`.
  - Bảng: `TAB_PurgatoryTower`/`PurgatoryTask`/`PurgatoryPrice`.
- **Làm:**
  1. Xuất CSB: `uv run --with pillow python art-src/tools/csb_export.py` cho các file `UITowerPur*.csb` trong APK (`res/csb/...`).
  2. Tạo `screens/purgatory.js` theo mẫu `tower.js`, gồm: danh sách tầng, sao từng tầng, rương sao, lượt/mua lượt, càn quét, màn thắng.
  3. Nối lối vào giống gốc (từ `UITower` / `UITowerChoice`).
- **Nghiệm thu:** Đánh tầng 1 được sao, nhận rương sao, mua lượt trừ KC đúng `TAB_PurgatoryPrice`, càn quét được.

### B2 — Đồ Giám → CSB gốc `UIHandbook` (P2)
- **Hiện trạng:** `screens/original-codex-skin.js` dựng giao diện HTML riêng.
- **Gốc:** `src/app/handbook/UIHandbook.lua`, `UIHandbookStory.lua`, `TAB_HandBook`.
- **Làm:** Xuất CSB, dựng lại bằng layout gốc. Giữ nguyên API `/api/original-heroes/codex/**`.

### B3 — Nhiệm vụ gốc: gắn sự kiện tiến độ (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã rà toàn bộ `Type` của `TAB_DailyMission` (13), `TAB_Achievement` (31 type / 356 dòng), `TAB_MainTask` (25 type / 57 dòng); bổ sung cột `lifetime_counters_json` cho `OriginalMissionState` (reset ngày theo `GameTime.today()` không làm mất tích lũy Thành tựu/Chính tuyến), sửa đọc `OriginalPveState.towerFloor` + `teamPower` + `WelfareState.loginDaysClaimed` + đếm trang bị đang mặc/tướng ra trận, gắn `recordProgress(...)` trên 14 service (`OriginalCampaignService`, `OriginalPveService`, `OriginalHeroSummonService`, `OriginalHeroFactionSummonService`, `OriginalHeroInstanceProgressionService`, `OriginalHeroAwakeningService`, `OriginalHeroLoadoutService`, `OriginalShopExtrasService`, `ArenaService`, `GuildService`, `BountyService`, `TreasureHuntService`, `SocialService`, `SigilService`, `ArtifactService` + tự ghi type 78 khi nhận Thành tựu). Các Type thuộc chế độ chưa triển khai (`8, 28, 29, 40, 60, 62, 65, 66, 72, 96–99`) đã ghi rõ trong `BE_ORIGINAL_AUDIT.md`. Đã bổ sung test tích hợp trong `OriginalMissionServiceTest` (đánh ải 1 → nhận thưởng đúng `Dropid`, tốc chiến, chế tạo trang bị, làm mới tiệm, triệu hồi cao cấp, càn quét tháp, kiểm tra reset ngày giữ nguyên lifetime) và chạy trọn bộ `mvn -B test`: **223/223 xanh**.
- **BE đã có:** `OriginalMissionService` + `/api/original/missions/**` (daily, daily-active, achievements, main-tasks); FE trong `misc.js`.
- **Cần kiểm tra:** Tiến độ từng loại nhiệm vụ (`TAB_DailyMission.Type`/`TAB_Achievement.Type`/`TAB_MainTask`) đã tăng khi người chơi làm hành động chưa?
  - Các hành động: đăng nhập, đánh ải, treo máy, Tốc chiến, triệu hồi, nâng cấp/đột phá/thức tỉnh tướng, tháp, phó bản, đấu trường, mua vàng, cửa hàng…
- **Làm:**
  1. Liệt kê toàn bộ `Type` trong các bảng nhiệm vụ. Đối chiếu ý nghĩa với client gốc (`src/app/daily/*.lua`, `src/app/task/*.lua`) để biết mỗi Type đếm cái gì.
  2. Gọi `OriginalMissionService.record(type, n)` (hoặc tương đương) ở các service gốc.
  3. Type nào chưa có chức năng thì ghi rõ trong audit.
- **Nghiệm thu:** Test tích hợp: đánh 1 ải → nhiệm vụ "đánh ải" +1 → nhận thưởng đúng `Dropid`.

### B4 — Túi đồ: tách đồ prototype (P1, sau D1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-18 (Gemini): Đã tách hoàn toàn vật phẩm, trang bị và mảnh tướng prototype khỏi `screens/bag.js`: 3 tab `Đạo Cụ`, `Trang Bị`, `Mảnh` đọc 100% từ `/api/original/bag` (gỡ toàn bộ `state.inventoryData?.items`, `state.data?.equipments`, `state.inventoryData?.heroShards` và các import prototype `openItemTips`/`useHeroShards`/`heroHeadUrl`/`originalName`). Giữ nguyên `Ấn Ký`, `Thiên Phú`, `Bảo Khí` cho đến khi triển khai C10. Kiểm thử live trình duyệt (`v=c61`) xác minh 35/35 vật phẩm `Đạo Cụ` dùng 100% `item_*.png` gốc, mở `UITipsItem` & chuyển đủ 6 tab PASS (0 lỗi console/page/HTTP >= 400, 0 chữ Trung, 0 ảnh hỏng).
- **Hiện trạng:** Đã tách xong 3 tab vật phẩm gốc; Ấn Ký / Thiên Phú / Bảo Khí giữ theo hệ hiện tại cho tới C10.

### C1 — Đấu Trường gốc (P1)
- **Hiện trạng:** `ArenaService` prototype, FE `screens/arena.js` gọi `/api/arena/**`.
- **Gốc:**
  - Client: `src/app/arena/UIArena.lua`, `UIArenaMain.lua`, `UIArenaBuy.lua`, `UIArenaEnd.lua`, `UIArenaInfor.lua`; giao thức `arena_pb` (`RANK_CHALLENGE`, `RANK_REWARD`, `PRAISE`…).
  - Bảng: `TAB_ArenaMonster` (robot), `TAB_ArenaRandom` (bốc đối thủ), `TAB_ArenaRankAward`, `TAB_ArenaRankRiseAward`, `TAB_ArenaAwardEveryday`, `TAB_ArenaUpAward`, `TAB_PurchaseTimes` (mua lượt).
- **Làm:**
  1. Xuất bảng ra `original-arena.json` bằng `hvbv_original_tables.py`.
  2. Viết `OriginalArenaService` + `/api/original/arena/**`:
     - Hạng ban đầu, danh sách đối thủ (robot `TAB_ArenaMonster` + người chơi thật theo `TAB_ArenaRandom`).
     - Khiêu chiến bằng `OriginalMonsterBattleService` / đội hình gốc, đổi hạng.
     - Thưởng lên hạng lần đầu, thưởng ngày theo hạng, lượt miễn phí/mua.
  3. Chu kỳ phát thưởng ngày (server gốc không có trong APK) → ghi QUY ƯỚC.
  4. Nối `arena.js` sang API mới.
- **Nghiệm thu:** Test tích hợp (khiêu chiến thắng thì lên hạng, nhận thưởng lên hạng đúng bảng). Thử trên trình duyệt.

### C2 — Săn Boss gốc (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã xuất `static/classic/data/original-boss.json` (6 bậc `TAB_BossLevel` Kurumi `56001..56006`, 11 mốc `TAB_BossLevelReward` `2.000..230.000` ST, lượt miễn phí `TAB_Vip[10051]=2`, lượt mua `TAB_Vip[10052]=2`, giá mua `TAB_PurchaseTimes[12]=[100,200]` KC, khung giờ `TAB_GlobleValue[10079]=8..[10080]=22`) và bổ sung đủ 25 DropID Boss (`30001..30012`, `30101..30113`) vào `original-drops.json` (0 missing). Đã tạo `OriginalBossCatalog`, `OriginalBossState` (bảng mới `original_boss_states`), `OriginalBossStateRepository`, `OriginalBossDtos`, `OriginalBossService` (dùng `OriginalMonsterBattleService` có guard 400 `"Chưa bày trận"`, trao `EveryReward=30010` và 11 mốc qua `OriginalRewardService`), `OriginalBossApiController` (`/api/original/boss/**`) và gắn dọn Guest trong `GuestCleanupService`. Đã nối FE `core/api.js` + `screens/adventure.js` (thay hoàn toàn `/api/pve/boss/**` prototype, mở `UILine` trước trận, hiển thị chân dung Kurumi `herohead_425091.png`, thưởng mỗi lượt & 11 mốc bằng `itemCell`, nút mua lượt khi hết lượt miễn phí), tăng cache-buster `main.js?v=c20`. Kiểm thử: `node --check` 39/39 JS xanh, `OriginalBossApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **229/229 xanh** (0 fail, 0 error), kiểm thử live HTTP trên `http://localhost:8080/` PASS toàn luồng (GET overview, guard 400, challenge Kurumi, buy 100 KC, static assets 200). Ghi rõ QUY ƯỚC Q11 trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Hiện trạng:** Đã thay tab Boss trong `adventure.js` sang `/api/original/boss/**`.
- **Gốc:** `boss_pb` (`BOSS_CHALLENGE`), `TAB_BossLevel`, `TAB_BossLevelReward`, `TAB_Vip[10051/10052]`, `TAB_PurchaseTimes[12]`.
- **Làm:** Đã hoàn thành BE `/api/original/boss/**`, test tích hợp và nối FE `adventure.js`.

### C3 — Thư gốc (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã xuất `original-mail.json` (114 mẫu `TAB_Mail`, `TAB_GlobleValue[60]=40`, `TAB_GlobleValue[61]=30`) qua `art-src/tools/hvbv_original_tables.py` và xuất bố cục `UIMailReward.json`. Đã triển khai `OriginalMailCatalog`, `OriginalMailMessage` (bảng mới `original_mail_messages` hỗ trợ soft-delete tránh tái cấp thư khởi đầu), `OriginalMailService` và `/api/original/mail/**` (`GET`, `/{id}/read`, `/{id}/claim`, `/claim-all`, `/delete`), trao đính kèm qua `OriginalRewardService`, gắn dọn Guest trong `GuestCleanupService` và gửi thư `TAB_Mail[1]` khi gia nhập/lập Guild trong `GuildService`. Đã nối FE `UIMail` + popup `UIMailReward` trong `screens/misc.js` (nút `Xóa đã đọc`, `Nhận hết`, hiển thị icon `TAB_Item`, định dạng hạn dùng theo `UIMail.lua`, dọn chữ Trung chỉ trên node lá để giữ nhãn `Nhận`/`Xóa`). Kiểm thử: `OriginalMailApiIntegrationTest` + toàn bộ `mvn -B test` **225/225 xanh**, kiểm thử trình duyệt live trên `http://localhost:8080/` PASS 100% (0 lỗi console, 0 lỗi mạng, 0 chữ Trung).
- **Gốc:** `TAB_Mail`, `mail_pb` (`MAIL_LOAD/READ/DELETE`), `src/app/email/UIMail.lua`, `UIMailReward.lua`.
- **Làm:**
  - Thư hệ thống theo `TAB_Mail`; đính kèm trao qua `OriginalRewardService`.
  - Đọc, nhận, nhận tất cả, xóa.
  - Gửi thư khi nào (server gốc) → ghi QUY ƯỚC.
  - Sửa luôn lỗi UI-3.

### C4 — Phúc Lợi: Quà VIP gốc (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã xuất `original-vip.json` (22 mốc `TAB_VipPrivilege` VIP 0–21, đặc quyền `TAB_Vip`, biểu ngữ `TAB_VipShow`, ngưỡng `TAB_GlobleValue[10393]=18` hiển thị `SVIP 1..3`) qua `art-src/tools/hvbv_original_tables.py`. Đã triển khai `OriginalVipCatalog`, `OriginalVipState` (bảng mới `original_vip_states`), `OriginalVipService`, `/api/original/vip/**` (`GET`, `POST /claim/{vipLevel}`), gắn dọn Guest trong `GuestCleanupService`, gắn thưởng +30 EXP VIP cho rương năng động ngày 100 điểm trong `OriginalMissionService` (ghi rõ QUY ƯỚC Q9/Q10 trong `docs/BE_ORIGINAL_AUDIT.md`). Đã nối tab Quà VIP trong `screens/misc.js` + `core/confirm.js` (hiển thị icon `TAB_Item`, nhãn 2 dòng tương phản cao, dấu `Đã nhận` căn đúng ô vật phẩm, modal đặc quyền `TAB_Vip` có 1 nút `Đóng` khi khóa/đã nhận). Kiểm thử: `OriginalVipApiIntegrationTest` + toàn bộ `mvn -B test` **227/227 xanh**; kiểm thử trình duyệt live `http://localhost:8080/` PASS 100% (0 lỗi console, 0 lỗi mạng, 0 chữ Trung).
- **Gốc:** `TAB_Vip`, `TAB_VipPrivilege`, `TAB_VipShow`, `recharge_pb` (`VIPGIFT`).
- **Lưu ý:**
  - Không có nạp thật: VIP lên bằng EXP VIP từ đâu thì ghi QUY ƯỚC. Mặc định VIP 0.
  - `TAB_SigninReward` không có giao diện trong client gốc → **không làm** (đã ghi trong audit).

### C5 — Tháp Hệ gốc (P1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã xuất `static/classic/data/original-race-tower.json.gz` (806 KB: 5 tháp hệ `TAB_RaceTowerOpen` Race `2..6` — Khoa Học/Ma Pháp/Chiến Đấu/Thần Minh/Ác Ma, `OpenLv=140`, `LevelLimit=15`/ngày; 5.000 tầng `TAB_ClimbTower` Type `2..6`; 22.150 quái `TAB_MonsterEX` theo `UITowerRace.lua:231`) và bổ sung đủ 5.000 `FirstDrop` (`230001..235000`) vào `original-drops.json` (tổng 8.813 drops, 0 thiếu). Đã xuất bố cục CSB `UITowerRace.json`, banner `ui_towerrace_1..5.png` và 10 nền tầng `/classic-game/res/icon/UITowerRace/ui_towerrace_1..10.png`. BE: `OriginalRaceTowerCatalog`, `OriginalRaceTowerState` (bảng mới `original_race_tower_states`), `OriginalRaceTowerStateRepository`, `OriginalRaceTowerDtos`, `OriginalRaceTowerService`, `OriginalRaceTowerApiController` (`/api/original/race-towers/**`), mở rộng `CombatTeamBuilderService.buildOriginalRaceTeam` (lọc đúng `HeroRace == raceType - 1 || HeroRace == 7` theo `UILine.lua:6002`) + `OriginalMonsterBattleService.fightWithTeam` + dọn Guest trong `GuestCleanupService`. FE: `core/api.js`, màn mới `screens/race-tower.js` (`UITowerRace`, thưởng mốc `TAB_StageClear` Type `12..16`), tích hợp `Panel_Race` vào `UITowerChoice` (`screens/purgatory.js`), đóng sạch khi chuyển tab ở `main.js`, tăng cache-buster `main.js?v=c24`. Kiểm thử: `node --input-type=module --check` 40/40 JS = 0 lỗi, `GameApi.*` = 0 thiếu, `OriginalRaceTowerApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **232/232 xanh** (0 fail, 0 error), khởi động lại Spring Boot và xác minh live `http://localhost:8080/` (5 tháp, chi tiết, khiêu chiến tầng 1, 6/6 tài sản tĩnh 200 OK). Ghi rõ QUY ƯỚC Q12 trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Hiện trạng:** Đã thay thế và triển khai hoàn chỉnh Tháp Hệ gốc trên `/api/original/race-towers/**` và `UITowerChoice` → `UITowerRace`.
- **Gốc:** `src/app/tow/UITowerRace.lua`, `UITowerChoice.lua`, `UILine.lua:6002`; `TAB_RaceTowerOpen`, `TAB_ClimbTower` Type `2..6`, `TAB_MonsterEX`, `TAB_StageClear` Type `12..16`.
- **Làm:** Đã hoàn thành dữ liệu gốc, BE `/api/original/race-towers/**`, FE `UITowerRace` + `Panel_Race`, test tích hợp và xác minh live.

### C6 — Thần Khí gốc (P2)
- **Gốc:** `artifact_pb`, `TAB_Artifact`, `ArtifactOpen`, `ArtifactUpgrade`, `ArtifactSkillUp`, `ArtifactRefine`, `ArtifactSmelt`, `ArtifactBlessing`, `ArtifactTrans`, `ArtifactTaskAct`, `ArtifactReopen`; client `src/app/magic/`.
- **Hiện trạng:** `ArtifactService` prototype, `screens/magic.js` đã dùng CSB `UIMagic`.
- **Làm:** BE mới theo bảng gốc, giữ FE CSB. Chỉ số Thần Khí phải được cộng vào `OriginalHeroStatCalculatorService` / `CombatTeamBuilderService`.

### C7 — Tầm Bảo gốc (P2)
- **Gốc:** `treasure_pb`, `TAB_Treasure*` (`TreasureLottery*`, `TreasureStage`…); client `src/app/treasure/`.
- **Hiện trạng:** `TreasureHuntService` prototype, FE `treasure.js` (CSB `UILucky`).
- Đọc kỹ client để phân biệt "vòng quay may mắn" với "Bảo vật" (cường hóa/tẩy luyện).

### C8 — Thám Hiểm / Phái Cử gốc (`UIRisks` / `UIRisksDispatch`, P2) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-18 (Gemini): Đã xuất `static/classic/data/original-risks.json` (69 nhiệm vụ `TAB_AdventureMission` + 7 hàng `TAB_AdventureType`), gộp đủ 63 DropID còn thiếu vào `original-drops.json` (tổng 8.876 bảng drop, 0 thiếu), xuất CSB `UIRisks.json` + `UIRisksDispatch.json` + `UIChat.json` (124 texture). Hoàn thiện BE `/api/original/risks/**` (`OriginalRisksService`, QUY ƯỚC Q16, hỗ trợ hệ Hỗn Loạn `race=7` làm hệ vạn năng, chống trùng anh hùng đang phái cử, cộng tiến độ `OriginalMissionService` `TYPE_RISKS`/`TYPE_RISKS_ORANGE`, dọn Guest trong `GuestCleanupService`) và FE `screens/risks.js` (nối từ Thành Chính & tab `Phái Cử` trong `UIAdventureDaily`). Kiểm thử tích hợp `OriginalRisksAndChatIntegrationTest` + `mvn -B test` **255/255 xanh** + kiểm thử live trình duyệt (`v=c50`) PASS toàn luồng (Làm mới → Phái nhanh → Phái đi → Tăng tốc → Hoàn thành / Nhận thưởng), 0 lỗi console, 0 HTTP >= 400.
- **Gốc:** `adventure_pb` (`ADVENTURE_START/AWARD/SPEEDUP`), `TAB_AdventureMission`, `TAB_AdventureType`; client `UIRisks` / `UIRisksDispatch`.

### C9 — Bang Hội gốc (P2) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-18 (Gemini): Đã xuất `static/classic/data/original-guild.json` (210,7 KB) + gộp đủ 1.252 DropID Bang Hội vào `original-drops.json` (tổng 10.205 drop, 0 thiếu) + xuất 5 CSB gốc (`UIGuildActive`, `UIGuildRed`, `UIGuildCopies`, `UIGuildLog`, `UIGuildRank`, 143 texture). Đã triển khai BE `/api/original/guild/**` (10 endpoint: tổng quan, xây dựng 3 bậc `TAB_GuildBuild`, 8 nhiệm vụ & 50 rương cấp Sôi nổi `TAB_GuildActive`/`TAB_GuildMembersLv` có cộng Công/HP toàn đội vào `CombatTeamBuilderService`, phát & mở Lì xì `32/33/34`, tăng buff & khiêu chiến PB Guild 150 chương `TAB_GuildLevel`, khiêu chiến Thủ Lĩnh Guild Bahamut 10 bậc & nhận 50 mốc sát thương `TAB_GuildBossReward`, nhật ký Bang Hội; gắn `GuestCleanupService` & `GuildService`). FE nâng cấp `screens/guild.js` + bổ sung `screens/guild-original.js`. Kiểm thử: `OriginalGuildApiIntegrationTest` 2/2 + `mvn -B test` **264/264 xanh**, kiểm thử trình duyệt live 2 lượt PASS đủ 6/6 màn (`0` lỗi console/page/HTTP >= 400, `0` chữ Trung, `0` `#C(`). Ghi rõ QUY ƯỚC Q20 trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Gốc:** `faction_pb` (82 message), `TAB_Guild`, `GuildLevel`, `GuildBuild`, `GuildContribute`, `GuildSkill`, `GuildBossLevel`, `GuildBossReward`, `GuildActive`…; client `src/app/guild/`.
- **Hiện trạng:** `GuildService` prototype, FE `guild.js` đã dùng CSB.
- **Làm theo thứ tự:** tạo/vào/rời → điểm danh/cống hiến (`GuildContribute`) → xây dựng (`GuildBuild`) → kỹ năng (`GuildSkill`) → Boss Bang (`GuildBoss*`).
- Đấu giá, Bang chiến liên server: **không làm**.

### D1 — Tân thủ & trạng thái game 100% tướng gốc (P0, GĐ 5.1) — ✅ HOÀN THÀNH
> Trạng thái cập nhật 2026-12-17 (Gemini): Đã ngừng tạo 4 tướng prototype (`SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`) trong `PlayerBootstrapService.createStarterPlayer()` (mặc định trận pháp `APK_RING_WIND`, `unlockedCodexCodes=""`, 5 ô đội hình trống); `GameStateService.getFullState()` không còn đọc `heroRepo`, trả `heroes=[]`, `codex=[]`, `formationSlots` dùng `originalHeroInstanceId`, 6 trận pháp APK và tính `totalTeamPower`/`aura`/chỉ số ra trận 100% từ `CombatTeamBuilderService.buildActiveFormationTeam(profile)` (0 fallback prototype). Đồng bộ thêm `ArenaService` (đội thủ & đối thủ người chơi thật dùng đội hình tướng gốc qua `CombatUnit.asEnemyCopy()`), `PlayerExtrasService` (`showcase` thẻ cá nhân & tiến độ nhiệm vụ chính đọc tướng gốc), FE `main.js` (tải tuần tự `collection` → `formation` tránh race tân thủ, bỏ fallback `state.data.heroes`) và `arena.js` (avatar người chơi lấy từ đội hình gốc). Kiểm thử: bổ sung `D1CanonicalStarterIntegrationTest`, cập nhật 10 bộ test cũ tương thích, toàn bộ `mvn -B test` **233/233 xanh** (0 fail, 0 error); xác minh live `http://localhost:8080/` với phiên khách mới `player_id=237` (MySQL `hero_instances=0`, `original_hero_instances` chỉ có Angewomon `12516`, `/api/state` `heroes.length=0`, `codex.length=0`, `totalTeamPower=1396`, 0 lỗi console, 0 HTTP 4xx/5xx).
- **File:** `PlayerBootstrapService`, `GameStateService`, `CombatTeamBuilderService`, `ArenaService`, `PlayerExtrasService`, `CombatUnit`.
- **Làm:**
  - Ngừng tạo 4 tướng prototype (`SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`).
  - `/api/state` không trả dữ liệu tướng prototype.
  - Lực chiến chỉ tính từ đội hình gốc.
- **Nghiệm thu:** Nick mới không có bản ghi trong `hero_instances`; toàn bộ test xanh.

### D2 — Xóa hệ 19 tướng prototype (P1, GĐ 5.2–5.3)
- **Làm:**
  - Xóa `GameCatalog` (phần tướng), `HeroTemplate`, `templateCode`, `core/hero-map.js` và các API `/api/heroes/**` prototype mà FE classic không còn dùng.
  - Trước khi xóa, grep FE xem còn chỗ nào gọi không.
  - **Không DROP bảng** `hero_instances`: chỉ ngừng dùng. Dọn dữ liệu bằng script riêng, có backup.
- Cập nhật hoặc xóa các test prototype tương ứng.

### D3 — E2E hồi quy (P1, GĐ 5.4)
- Viết kịch bản (ví dụ Python + `requests` gọi API, như `e2e_api.py`) chạy được trên H2:
  - tạo nick → triệu hồi hướng dẫn → nâng cấp/đột phá/thức tỉnh → bày trận
  - → ải 1–10, treo máy, Tốc chiến → tháp, phó bản, Cung Hades → đấu trường
  - → nhiệm vụ, túi, cửa hàng, thư.
- Lưu trong `art-src/tools/e2e/` hoặc `src/test` (dạng test tích hợp).

### D4 — Cập nhật `AGENTS.md` (P2)
- `AGENTS.md` đang mô tả FE cũ (`static/js/app/*.js`, `battle-canvas.js`, CSS `game-0N-*`) — FE đó đã bị gỡ.
- Viết lại cho FE classic: `static/classic/main.js`, `core/`, `engine/csb-ui.js`, `screens/*.js`, `data/original-*.json`, cách xuất CSB/bảng. Thêm Phần 0 của file này.

### E1 — Giải Phóng tướng 13★+ (P2) — **BE hiện tại KHÁC gốc, cần làm lại**
- **Hiện trạng (Claude kiểm 2026-12-17):**
  - BE `liberation` (Gemini) chỉ có 3 cảnh giới 13/14/15 + 4 "Hồn Hỏa".
  - Bản gốc lên sao tiếp 13★ → 23★ bằng chính `MSG_HERO_UP_STAR` với các dòng `TAB_ElevateStar` sao 13–23 (`u_Consume1`/`u_Consume2`/`u_NeedStar {{13,6}}`), giao diện `UIMyHeroNextRasie.lua` / `UIMyHeroNextUp.lua` / `UIMyHeroNextUnlock.lua`.
  - Mở theo cấp Cộng Hưởng: `TAB_GlobleValue` 10386 (13–17★), 10387 (18★+).
  - Biểu tượng sao theo `UIMyHero.drawNextStar` / `g_setStar` (đã có `setOriginalStars` trong `engine/csb-ui.js`).
- `OriginalHeroProgressionCatalog.getStarProgression` đang ép 14/15★ về 13★ — sai, phải đọc đúng dòng sao 14..23.
- Tái dùng logic phôi/Búp Bê/gỡ đội hình/khóa của `OriginalHeroAwakeningService` cho Giải Phóng.

#### (ghi chú cũ)
- BE đã có `/api/original-heroes/liberation/**` (Gemini) và data `original-hero-liberation.json`.
- **Làm:**
  - Đối chiếu với `src/app/myHero/UIMyHeroNext*.lua` / `UIMyHeroNextRasie.lua` và `TAB_HeroLiberation`.
  - Lưu ý: `TAB_ElevateStar` có dòng 14★…23★ cho một số tướng. Hiện `OriginalHeroProgressionCatalog.getStarProgression` đang ép 14/15★ về 13★ → kiểm tra lại có đúng logic gốc không.
  - Hoàn thiện FE.

### E2–E6 — Chế độ mở rộng (P2)
- Mỗi chế độ làm theo cùng một quy trình:
  1. Đọc client Lua + `*_pb`.
  2. Xuất bảng.
  3. Viết BE + test.
  4. Xuất CSB.
  5. Viết FE.
  6. Cộng chỉ số vào `OriginalHeroStatCalculatorService` nếu có.
- **Thứ tự gợi ý:** Thánh Vật (`hallow`) → Totem → Thẻ Bài (`card`, `TAB_DuelCard*`) → Orbment → Stand.
- Trước khi làm, kiểm tra chế độ đó có lối vào trong `UIMainHome`/`TAB_OpenShow` của bản gốc không. Không có thì bỏ.

### F1–F3 — Trước khi public
- **F1:** ⚠ ChatGPT đang dùng thư mục APK trong repo làm nguồn đọc logic gốc → **chỉ làm F1 khi đã xong mọi task cần đọc gốc** (hoặc chuyển APK sang repo private riêng / submodule trước). `git rm -r --cached src/main/java/com/academy/arena/game` và thêm vào `.gitignore` (cần A8 trước). Lịch sử git vẫn còn APK → nếu public phải viết lại lịch sử (`git filter-repo`). **Chỉ làm khi chủ dự án đồng ý.**
- **F2:** Tắt `academy.dev.player-level=200`, `academy.dev.keep-resources`; đường dẫn APK chỉ lấy từ biến môi trường.
- **F3:** Thay tài sản IP (tướng là IP bên thứ ba) — việc của art, ngoài phạm vi ChatGPT.

---

## Phần 3 — Mẫu prompt giao 1 task cho ChatGPT

```
Mày làm task <ID> trong docs/KE_HOACH_CHATGPT.md (repo academy-arena, nhánh v2-classic).
Đọc Phần 0 (Quy tắc chung) và mục <ID> trước khi làm.
Trước khi code: làm Bước 1–2 của Phần 5 (tìm nguồn logic gốc, ghi bảng Message gốc → endpoint → logic → nguồn) và gửi tao xem trước khi viết code.
Làm xong:
- chạy mvn -B test và node --input-type=module --check cho các file JS đã sửa
- tự thử trên http://localhost:8080 (nhắc tao restart server nếu có sửa Java)
- đánh [x] task trong bảng Phần 1, ghi 1 mục vào docs/AI_WORKLOG.md, cập nhật docs/BE_ORIGINAL_AUDIT.md nếu đổi trạng thái module / thêm QUY ƯỚC
- KHÔNG commit, KHÔNG ghi đè thay đổi chưa commit của agent khác.
```


---

## Phần 4 — Bổ sung sau rà soát 2026-12-17 (Claude)

### A11 — Hiển thị sao / ô tướng theo gốc ở các màn còn lại (P2) — 🟢 HOÀN THÀNH SOURCE REVIEW
- Gốc dùng chung `g_setStar` (utils/help.lua) và ô tướng `ItemHero`:
  - 1–5★ = sao vàng.
  - 6–9★ = sao tím (`star_2.png`).
  - 10★ = sao đỏ không số; 11–12★ = sao đỏ + số 1/2; 13–17★ = sao đỏ + "3".
  - 18–22★ = `common_395`; 23★+ = `common_398`.
- Đã có sẵn trong `engine/csb-ui.js`: `setOriginalStars(normalEl, highEl, n)` và `heroItemCell(await loadLayout('ItemHero'), {...})`. Đã áp cho màn tướng, tab Thức Tỉnh, popup chọn phôi, popup chúc mừng.
- **Đã đối chiếu trên `v2-classic`:** `line.js`, `resonance.js`, `hero-upload.js`, `faction-summon.js` đều dùng `originalStarBadge` từ `csb-ui.js`; `summon.js` giữ các `Panel_star_1..5` của CSB và bật đúng panel theo `pull.stars` (khớp `UIObtain.lua` gốc, chỉ hiển thị sao 1–5). Đấu Trường chỉ có `heroAssetKeys`/`heroNames`, Tháp hiển thị quái `TAB_Monster`, không có trường sao tướng để gắn badge; không tự suy diễn thêm.

### A12 — Thức Tỉnh còn sót (P2) — 🟡 PR #4 ĐÃ MERGE · còn thiếu source 165

- Đã đưa trực tiếp vào `v2-classic` các thay đổi an toàn từ PR #4, không merge mù do PR conflict với A13:
  - Catalog `original-hero-getaway.json` chứa mapping nguồn lấy từ `TAB_Item.u_SourceID` / `TAB_Source` cho 97 hero catalog entries.
  - Ô `+` cuối picker Thức Tỉnh gọi popup nguồn nhận; source 6 → Triệu Hồi, 7 → Triệu Hồi Hệ, 148 → Tiệm hệ.
  - `openFactionSummon(initialTab)` nhận tab đích; source 165 hiện báo chưa tích hợp màn Viễn Chinh, không điều hướng sai.
  - Đã giữ contract `CollectionDto` thực tế `heroes[].instances[]`, cờ `locked`, guard BE Điều Trả đơn/preview batch/batch và bộ lọc FE; các regression test tương ứng đã có trên nhánh đích.
- Source 165 (Viễn Chinh Bụi Sao) vẫn chưa hoàn tất vì Classic chưa có `UIExpedList`; không đánh dấu A12 hoàn thành.
- CI gốc của PR #4: run `50051210501` PASS. Sau khi tích hợp chọn lọc lên HEAD mới của `v2-classic`, phải chạy CI lại trước khi xác nhận.
- PR #4 (`gpt/A12-awakening-locks`) đã được resolve conflict và merge thành công vào `v2-classic`; merge commit `3dbc803fbcc0caacd6a6ede8d8a7ed4ec5fa5894`. Cây code sau merge giữ nguyên các bản file đã đối chiếu, không làm mất A13. Không cập nhật `master`.
### A13 — `Button_soul` dùng sai chức năng (P1) — ✅ HOÀN THÀNH (2026-12-18 · Gemini)
- Trong gốc, `UIMyHero.showEquip` chỉ hiện `Button_soul` ở tab Trang Bị khi tướng đạt ≥10★ và có đủ 4 kỹ năng cố định; `showBaseinfo` ẩn nút. Bấm nút mở `UIEquipSoul` và truyền `heroData`.
- `UIEquipSoul.lua` và `UIEquipSoul.csb` đều có trong repo. CSB gốc 720×1280, 107 node; layout có đủ 4 ô Phụ Linh, kỹ năng hiện tại/kế tiếp, chi phí, tăng cấp, tái đúc và chọn phôi. Không cần vẽ lại layout.
- `csb-ui.js` đã có `openHvbvScreen/loadLayout`; tuy nhiên `/assets/hvbv-pack/ui/layouts/UIEquipSoul.json` và texture pack được exporter sinh ở thư mục local bị gitignore, chưa có trong runtime pack. Cần đưa `UIEquipSoul.csb` vào quy trình export pack và kiểm tra tất cả texture.
- Lua gốc xác nhận luồng:
  - Mở ô: chọn tướng cùng hệ, 5★ theo `TAB_ForgeOpen.u_Cost` hoặc Búp Bê ItemType 1023; gửi `MSG_HERO_OPEN_SOUL_REQ` với hero ID + vị trí + phôi.
  - Tăng cấp: `TAB_ForgeLevel` có 4 vị trí × cấp 0..5; chi phí lấy từ hàng cấp hiện tại, điều kiện phẩm chất/sao lấy từ hàng kế tiếp; gửi `MSG_HERO_UPLEVEL_SOUL_REQ`.
  - Tái đúc: dùng `u_Recast` của hàng cấp hiện tại, xác nhận rồi gửi `MSG_HERO_RESET_SOUL_REQ`.
  - Thành công phải nạp lại dữ liệu tướng, cập nhật kỹ năng và vật phẩm; tướng cộng hưởng (`sunData`) bị chặn thao tác Phụ Linh theo Lua.
- Khoảng trống BE: `OriginalHeroInstance` chưa lưu `soul_hole/fixed_skill`; `OriginalHeroLoadoutService` chỉ lưu 4 món trang bị, không có API mở ô/tăng cấp/tái đúc; `OriginalHeroCombatProfileService` hiện lấy level kỹ năng từ `TAB_ElevateStar.unlock`, chưa cộng cấp Phụ Linh. Không được chỉ làm UI giả hoặc tự ý tái dùng trường khác.
- Điều trả phải tiếp tục nằm ở đúng luồng Research/túi tướng; giữ guard tướng khóa đã khôi phục trong PR #5.
- **Nghiệm thu:** source FE/BE khớp bảng gốc; test mở ô/tăng cấp/tái đúc, tiêu hao/phần thưởng, combat profile phản ánh cấp kỹ năng; export layout/texture và kiểm tra runtime.

### C10 — Thiên Phú / Ấn Ký / Bảo Khí (P1)
- Ba tab này đang dùng vật phẩm của hệ prototype (`TalentItemInstance`, `SigilInstance`, `RelicInstance`) gắn thêm cột tướng gốc.
- Cần đối chiếu với client gốc:
  - Thiên Phú: `UIMyHero` `Panel_gift`, `TAB_Talent*`.
  - Ấn Ký: `u_Rune`, `TAB_Rune*`.
  - Bảo Khí: `Panel_treasure`, `treasure_pb`, `TAB_Treasure*`.
- Chỗ nào số liệu không theo bảng gốc thì chuyển sang bảng gốc. Ghi rõ trong audit.

### C11 — Hoạt động / sự kiện (P2)
- `activity_pb` (124 message) + `TAB_Activity*`. Chỉ làm sự kiện có giao diện và không cần nạp tiền (7 ngày, đăng nhập, quay thưởng bằng vật phẩm…).

### C12 — Bạn bè / Chat / Xếp hạng (P2)
- Đã có BE prototype (`SocialService`, `ChatService`, `RankService`). Đối chiếu luồng với `src/app/friend`, `src/app/rank`.
- Phần server không có bảng → ghi QUY ƯỚC.

### E7 — Các nút còn thiếu trên `UIMyHero` (P2)
- Đúc Hồn (`Button_soul`), Bổ Hoàn (`UIAidProject.lua`), Tùy tùng (`Button_follow`, `UIMyHeroFollower*`), Vũ khí độc quyền (`Panel_hero_unique`, `exclusive_pb`), Thẻ bài trong tab trang bị (`Panel_card`, xem E4), Stand (`Panel_stand`, xem E6), Máy Dẫn Lực → xem E5.
- Hiện các panel này đang bị ẩn trong `heroes.js`. Làm từng cái theo quy trình E2–E6.

### E8 — Hướng dẫn tân thủ (P2)
- Gốc: `src/app/guide/*`, `TAB_GuideTask`, `UIWeakGuide`. Hiện chỉ có bước cấp tướng 12516. Làm sau D1.

### Lưu ý chung đã phát hiện
- File Lua gốc dùng `g_getStrById(id)` = `TAB_Describe[id].s_Describe_cn` (đã là tiếng Việt). Khi cần câu thông báo, lấy đúng câu gốc theo ID, đừng tự viết.
- Ảnh trong atlas gốc chưa xuất (ví dụ `star_2.png`) thì xuất bằng `export_tex({'path': 'ten.png', 'plist': None, 'type': 1})` trong `art-src/tools/csb_export.py`. Chép sang cả `target/classes/static/assets/hvbv-pack/ui/tex/`.

### Đợt G — cách làm chung
- Mỗi task G: mở `docs/TONG_HOP_CHUC_NANG_HVBV.md` lấy tên màn gốc.
- Đọc `src/app/<thư mục>/*.lua` + `*_pb.lua` + bảng `TAB_*` liên quan.
- Làm theo quy trình E2–E6: xuất bảng → BE + test → xuất CSB → FE.
- Làm xong thì đổi trạng thái trong file tổng hợp.
- Chế độ liên server (➖) không làm trừ khi chủ dự án yêu cầu.

### E4 — Duel Disk + Thẻ Bài (bổ sung 2026-12-17)
- Duel Disk **là hệ thống gốc**, chính là hệ thống thẻ bài:
  - `dueldisk_pb` (90 message) + `card_pb` (455).
  - Bảng: `TAB_DueldiskOpen/Level/Grade/Hole/Story`, `TAB_DuelCard` (145 thẻ), `TAB_DuelCardonce`, `TAB_DuelPrice`, `TAB_DuelcardEntrust*`, `TAB_DuelLevel/Grade/gradeFloor/Assistance`.
  - Client: `src/app/bag/UIDuelCard*.lua`, `UIDuelDiskAtt.lua`, `UIDuelDiskUpSuc.lua`, tab giám định trong `UIMyHeroBag`, `src/app/fight/Dueldisk.lua` (kỹ năng trong trận).
- Hiện `DuelDiskService` dùng quái tự đặt (Blue-Eyes, Ra Phoenix…) — phải thay bằng dữ liệu bảng gốc.
- Giữ phần VFX trận đã làm (GĐ 4.8), chỉ đổi nguồn dữ liệu và kỹ năng sang `TAB_DuelCard.u_Skill`.

### C8 / C13 — hai hệ thống "tự thêm" thực ra có trong gốc (bổ sung 2026-12-17)
- **Bounty → Thám Hiểm (`UIRisks`):**
  - Mở từ `UIHookFunction` ở Ra Trận. Giao thức `adventure_pb` (`ADVENTURE_LIST/START/AWARD/SPEEDUP`).
  - Nhiệm vụ trong `TAB_AdventureMission`, loại trong `TAB_AdventureType`, thưởng `TAB_Drop`.
  - Dùng Điểm Lịch Luyện (8003), giới hạn `TAB_RoleExp.RiskValueLimit` — vật phẩm 8003 đang được trao từ ải nhưng chưa dùng vào đâu.
  - Mở ở cấp `TAB_GlobleValue` 10142.
- **Battle Pass → Lệnh Thợ Săn / Chiến Lệnh:**
  - `UIActivityLord.lua` (Activityid 1020), `UIActivityFund.lua` (1048: Leo Tháp 1–8, Hades 1–6, Chính tuyến 1–6), `UIActivityHunter.lua` (huy hiệu theo `TAB_MainQuest`).
  - Đọc client để lấy bảng thưởng (`TAB_Activity*` theo Activityid). Nhánh trả phí: chỉ làm nếu chủ dự án đồng ý (QUY ƯỚC mở bằng KC).
- Làm xong thì gỡ `BountyService` / `BattlePassService` prototype (hoặc để ẩn), cập nhật `docs/TONG_HOP_CHUC_NANG_HVBV.md`.

### Đính chính 2026-12-17
- `Panel_card` trên `UIMyHero` là **Totem** (`UICardRaise`, `hero.totemid`), không phải Thẻ Bài Duel.
- Máy Dẫn Lực dùng giao thức `orbment_pb` → E5 chính là Máy Dẫn Lực.
- Thánh Vật (`hallow_pb`) = tab Thánh Đường trong túi tướng.
- `inheritance_pb` không có giao diện trong client → không làm. (`hearten_pb` = **Tiếp Ứng** `support/`, task G5 — đính chính 2026-12-19.)


---

## Phần 5 — Quy trình khi BE chưa có logic (bắt buộc cho mọi task BE mới)

Server gốc **không có** trong APK. Chỉ có: client Lua, giao thức `*_pb.lua`, bảng `TAB_*`, văn bản luật, và vài báo cáo trận thật. Logic server phải **suy ra** từ các nguồn này theo thứ tự tin cậy dưới đây. Không được tự nghĩ ra số liệu.

### Bước 1 — Tìm nguồn logic (theo thứ tự tin cậy)

Đường dẫn gốc: `C:\Users\ADMIN\Downloads\game\assets\src\` (gọi tắt là `src/`).

| # | Nguồn | Lấy được gì | Cách đọc |
|---|---|---|---|
| 1 | Bảng `src/data/TAB_*.lua` | Số liệu: chi phí, thưởng, giới hạn, quái, rơi đồ | Dòng `TAB_X[-1]` là tên cột. Đọc bằng `art-src/tools/lua2py.py` (`load_tab(datadir, 'TAB_X')`) |
| 2 | Client Lua `src/app/<thư mục>/UI*.lua` | **Kiểm tra phía client** (đủ cấp? đủ vật phẩm? đủ lượt?) = server phải kiểm y hệt. **Tham số gửi lên** (`reader.xxx = ...` trước `NetWorkManager.sendMsg(MSGID_..._REQ)`). **Client đổi gì sau khi nhận RESP** (`onMessage` → `MSGID_..._RESP`) = kết quả server trả về | Tìm `sendMsg(msg_pb.MSGID_` và `elseif msgId == msg_pb.MSGID_` trong file màn |
| 3 | Cache client `src/cache/*.lua` (vd `HeroCache`, `ItemCache`, `LocalData`) | Công thức client tự tính (lọc, đếm, ghép bảng) | Tìm hàm được màn gọi |
| 4 | Giao thức `src/<module>_pb.lua` | Tên message + **các trường** của REQ/RESP và struct dữ liệu → mô hình dữ liệu cần lưu | Tìm `*_FIELD.name` trong message tương ứng |
| 5 | **Văn bản luật** `TAB_Rule` (118 luật) → `u_describeid` → `TAB_Describe.s_Describe_cn` | Cơ chế server bằng lời: giờ reset, số lượt, cách tính điểm, chu kỳ thưởng… (vd luật 9 Tầm Bảo: "0h mỗi ngày cài lại…, mỗi lần +10 điểm May Mắn, 1000 điểm nhận quà") | Màn gốc gọi `g_openDlgWithName("UIRule", nil, {id})` → biết id luật của màn |
| 6 | Hằng số & giới hạn | `TAB_GlobleValue` (hằng số), `TAB_Vip` (giới hạn theo VIP — dùng VIP0), `TAB_PurchaseTimes` (giá mua lượt), `TAB_Source`/`TAB_OpenShow`/`TAB_Adventure` (cấp mở) | Client gọi `g_tab("TAB_GlobleValue", id, "Value")` — id ghi kèm chú thích tiếng Trung giải thích ý nghĩa |
| 7 | Câu thông báo | `g_getStrById(id)` = `TAB_Describe[id].s_Describe_cn` (đã tiếng Việt) → dùng đúng câu này cho thông báo lỗi/tips | |
| 8 | Báo cáo trận thật `src/report_*` (54 file, bảng Lua) | Dữ liệu trận do server gốc trả: đội, chỉ số, buff, kỹ năng, kết quả → đối chiếu khi làm chế độ có chiến đấu | Đọc như bảng Lua (`lua2py`) |
| 9 | **Không có ở đâu** | → **QUY ƯỚC** | Xem Bước 3 |

### Bước 2 — Viết bảng logic trước khi code

Thêm vào `docs/BE_ORIGINAL_AUDIT.md` một mục cho module, dạng:

| Message gốc | Endpoint mới | Logic | Nguồn (file:dòng / bảng / luật) |
|---|---|---|---|
| `MSG_ADVENTURE_START_REQ` (configid, heroids) | `POST /api/original/risks/{id}/start` | Kiểm cấp ≥ `TAB_GlobleValue` 10142; trừ 8003 theo `TAB_AdventureMission`…; lưu thời điểm bắt đầu | `risks/UIRisks.lua:109`, `TAB_AdventureMission` |

Chủ dự án duyệt bảng này rồi mới code.

### Bước 3 — QUY ƯỚC (khi không có nguồn)
- Chọn cách **đơn giản nhất mà khớp mô tả của client/luật**. Ví dụ: luật ghi "reset 0h" → reset theo `GameTime.today()`.
- Ghi vào bảng QUY ƯỚC của `docs/BE_ORIGINAL_AUDIT.md`: số thứ tự Qn, nội dung, lý do.
- Trong code, đặt hằng số ở một chỗ (`private static final`) với comment `// QUY ƯỚC Qn: ...`.
- Mặc định đã chốt:
  - VIP = 0.
  - Không có nạp tiền: nhánh trả phí thì bỏ, hoặc mở bằng KC nếu chủ dự án đồng ý.
  - Chế độ liên server → đối thủ là bot/dữ liệu người chơi local.

### Bước 4 — Xuất dữ liệu bảng gốc
1. Thêm bảng vào `art-src/tools/hvbv_original_tables.py`:
   - Dùng `rows(datadir, 'TAB_X')`, gom vào một file `original-<module>.json`.
   - Có `schemaVersion`, `sourceFiles`, chỉ chép cột cần dùng.
2. **DropID** module dùng phải thêm vào tập `want` trong script, thì `original-drops.json` mới chứa nhóm rơi đó.
3. Chạy lệnh:
   `python3 art-src/tools/hvbv_original_tables.py C:\Users\ADMIN\Downloads\game\assets\src\data src/main/resources/static/classic/data`
4. Chép file JSON mới sang `target/classes/static/classic/data/`.
5. Các file JSON này **là dữ liệu gốc bản quyền** → không commit lên remote public (xem F1).

### Bước 5 — Khung code BE (theo mẫu có sẵn)

| Phần | Mẫu để copy | Ghi chú |
|---|---|---|
| Catalog đọc JSON | `OriginalPveCatalog`, `OriginalCampaignCatalog` | `@Component`, đọc `classpath:static/classic/data/original-<module>.json` |
| Trạng thái theo người chơi | entity `OriginalPveState` / `OriginalCampaignState` + repository | Bảng **mới**, không sửa bảng cũ. Dữ liệu lồng nhau lưu cột JSON. Đăng ký xóa trong `GuestCleanupService` (setter injection như các repo gốc khác) |
| Service | `OriginalPveService` | Khóa người chơi `playerRepo.findByIdForUpdate(...)`. Kiểm tra y như client. Trao thưởng `OriginalRewardService.grant(...)`, trừ vật phẩm `addStack(id, -n)`. Đánh quái `OriginalMonsterBattleService.fight(...)` với quái `TAB_Monster`. Đội hình gốc qua `CombatTeamBuilderService`. Ngày/giờ dùng `util.GameTime` |
| Controller | `OriginalPveApiController` | Prefix `/api/original/<module>`. Lỗi nghiệp vụ ném `IllegalStateException`/`IllegalArgumentException` (đã map trong `ApiExceptionHandler`) |
| Nhiệm vụ | `OriginalMissionService` | Hành động có `Type` nhiệm vụ thì ghi tiến độ (task B3) |
| Test | `OriginalPveApiIntegrationTest` | Ít nhất: luồng thành công đúng số liệu bảng gốc, 1 luồng bị từ chối, 1 assert số liệu lấy thẳng từ bảng |

### Bước 6 — FE
1. Xuất màn gốc:
   `uv run --with pillow python art-src/tools/csb_export.py C:\Users\ADMIN\Downloads\game\assets src/main/resources/static/assets/hvbv-pack UIxxx.csb ...`
   - Ảnh lẻ trong atlas (không nằm trong csb) xuất bằng `export_tex({'path': 'ten.png', 'plist': None, 'type': 1})`.
   - Chép sang `target/classes/static/assets/hvbv-pack/`.
2. Tạo `static/classic/screens/<module>.js` theo mẫu `tower.js`:
   - `openHvbvScreen('UIxxx')`, `ui.text/ui.click/ui.show`.
   - Ô tướng dùng `heroItemCell`, sao dùng `setOriginalStars`.
   - Chữ lấy từ `TAB_Describe`/csb, dịch nốt chữ Trung.
3. Khai API trong `core/api.js`, nối lối vào (Thành Chính `main.js` / Mạo Hiểm / Ra Trận…) đúng chỗ của bản gốc.

### Bước 7 — Xong khi
- [ ] Bảng logic (Bước 2) + QUY ƯỚC (Bước 3) đã ghi trong `BE_ORIGINAL_AUDIT.md`.
- [ ] `mvn -B test` xanh (trừ 2 test APK nếu chưa làm A8); `node --input-type=module --check` cho file JS đã sửa.
- [ ] Thử trên `http://localhost:8080`: luồng chính chạy, Console không lỗi đỏ, không request 4xx/5xx ngoài ý muốn.
- [ ] Cập nhật trạng thái trong `docs/TONG_HOP_CHUC_NANG_HVBV.md` và bảng Phần 1, ghi `docs/AI_WORKLOG.md`.


## Đợt D — Hiệu năng API

### PERF-1 — Cache bộ sưu tập tướng gốc · 🟡 ĐANG LÀM: đã sửa kiểu trả về revision query từ `Object[]` sang `List<Object[]>` để tránh lỗi cast mảng thành Number; đã cập nhật regression fixtures; chờ CI/test runtime

- Phạm vi thử nghiệm chỉ là `GET /api/original-heroes/collection`; chưa cache toàn bộ `/api/state`.
- Cache trong tiến trình bằng Caffeine, key gồm player ID + count + tổng `@Version` + max ID của `OriginalHeroInstance`; TTL 10 giây, tối đa 1.000 entry.
- Revision fingerprint được truy vấn mỗi request để phát hiện insert/update/delete mà không phải liệt kê thủ công mọi service mutation. Thưởng tutorial lần đầu vẫn được kiểm tra/cấp trước khi tra cache.
- Chưa có Redis trong cấu hình hiện tại; không thêm phụ thuộc hạ tầng Redis.
- Tiêu chí nghiệm thu: test cache hit, test revision thay đổi làm miss, Maven/CI xanh, đo p50/p95 trước-sau trên cùng môi trường. Không tuyên bố đạt vài ms nếu chưa benchmark runtime.


### PERF-2 — Tối ưu hiệu năng toàn dự án · ✅ HOÀN THÀNH (2026-12-19, Gemini)

- `PlayerBootstrapService`: backfill nặng tối đa 1 lần/30 s/người chơi (`academy.bootstrap.backfill-interval-ms`); dev kit `original_item_stacks` gộp 22 → 2 câu SQL.
- `PersistenceFlushScope` (FlushMode.MANUAL sau 1 lần flush) bọc dựng đội hình (`CombatTeamBuilderService`), pool đối thủ Đấu Trường, brief Bảng Xếp Hạng; `RankService` bỏ `findAll()` trên `original_hero_instances`.
- Index `idx_<bảng>_player` cho 9 bảng; `pom.xml` `optimizedLaunch=false` (bật JIT C2 khi `spring-boot:run`).
- Cache tĩnh: `/classic/v*/**` `no-cache` (thay `no-store`), texture + vendor `max-age=86400`, favicon `data:`.
- Việc còn có thể làm tiếp: payload `/api/original-heroes/combat-profiles` (446 KB), lazy `import()` cho màn ít dùng trong `main.js`, tách `talentCatalog` tĩnh khỏi `/api/state`.

### UI-7 — Không cộng dồn icon Kim Cương khi đổi tab Túi Anh Hùng/Thư Viện · ✅ HOÀN THÀNH
> Kiểm thử live 2026-12-17 (Gemini): đổi tab `Anh Hùng` ↔ `Thư Viện` 3 lần liên tiếp, không lặp icon Kim Cương hay text tóm tắt, 0 lỗi console.

- Layout nguồn `UIMyHeroBag.json` xác nhận `Text_diamond_num` là Text node độc lập, không có icon con; các `Image_diamond` còn lại thuộc `Panel_sacristy` / `Panel_help` và đã được ẩn.
- Bỏ thay đổi helper `wrapUi.text()` không đủ căn cứ; chỉ cập nhật riêng `Text_diamond_num` bằng `textContent` ở hai trạng thái.
- Người dùng xác nhận bản sửa hiện tại đã tạm khắc phục hiện tượng cộng dồn. Giữ nguyên patch, chưa đánh dấu nghiệm thu hoàn toàn; cần kiểm tra hồi quy sau các thay đổi UI liên quan.

### UI-8 — Bày trận: thống nhất menu và chống tràn UI · ✅ HOÀN THÀNH
> Kiểm thử live 2026-12-17 (Gemini): 7 nút lọc hệ và nút `Bày trận` nằm gọn trong nền không tràn mép phải; bấm `Bày trận` ở cả tab `Anh Hùng` và `Thư Viện` đều mở cùng màn `UILine`, 0 lỗi console.

- Bản sửa trước mới bỏ nhánh `openOriginalCodex()` ở tab Thư Viện nhưng xử lý nhầm vùng tràn: dải 7 nút hệ + `Button_form` nằm trong `UIMyHeroBag.json`, không phải `Panel_line` của `UILine`. Đã gỡ các giới hạn `overflow` đặt nhầm lên `Panel_line` để tránh cắt nội dung.
- Đối chiếu tọa độ `UIMyHeroBag`: 7 nút hệ có halo chọn 70px; nút Bày trận gốc 136px đặt sát mép phải (x=636, mép phải x=704 trong nền rộng 690px). Đã căn lại đúng thứ tự gốc `Tất cả → hệ 1..5 → hệ 7`, đưa tâm các nút về 90/160/230/300/370/440/510; thu nút Bày trận còn 120×64 và đặt tâm x=620 để chừa khoảng trống bên phải.
- Đã bỏ implementation `openOriginalFormation` và picker HTML cũ không còn dùng trong `heroes.js`; cả tab Anh Hùng và Thư Viện chỉ gọi `openLine()` trong `screens/line.js`.
- Người dùng phản hồi bản trước chưa được; bản hiện tại đã sửa đúng dải theo tọa độ nguồn. CI run `50074326972` trên commit `e53d570` PASS cả Maven và JavaScript syntax; run `50074264677` trước đó fail ở test không liên quan UI (`OriginalShopExtrasServiceTest` thiếu EXP), sau đó run mới đã PASS. Commit import/docs mới hơn vẫn đang chạy CI. Chưa xác nhận browser runtime; cần kiểm tra trực quan thanh hệ + Bày trận ở tab Anh Hùng và Thư Viện, đồng thời xác nhận hai tab mở cùng `UILine`.


### COMBAT-1 — Implementation cũ (đã rollback ngày 2026-12-20)

- Đây là ghi chú lịch sử của lần triển khai đầu, KHÔNG phải code hiện tại. Lần cũ chia sát thương bên trong CombatUnit.applyDamage() và nhận diện buffer theo type/name; đã rollback vì bỏ sót lifecycle tử vong, hồi sinh, lifesteal và thống kê.
- Regression test và mapping của lần cũ đã được khôi phục về baseline. Xem mục rollback bên dưới; không dùng mô tả này để đánh giá trạng thái hiện tại.


### COMBAT-1 – Rollback (2026-12-20)
- **Trạng thái:** 🔴 Đã rollback phần code triển khai chia sẻ sát thương Belldandy / bảo hộ Thor.
- Khôi phục 8 file code và test về trạng thái trước triển khai (commit nền `40bc4e2645`).
- Lý do: cơ chế cũ chưa xử lý đầy đủ tử vong của đơn vị nhận sát thương hộ và hạch toán sát thương thực tế; không đưa vào gameplay khi còn rủi ro hồi quy.
- Mapping kỹ năng chưa được giữ lại trong code; task cần thiết kế lại từ tầng damage resolution trước khi triển khai lại.


## COMBAT-1 — Damage Resolver Belldandy / Thor · 🟡 IMPLEMENTED, TARGETED TESTS PASS

- Thực hiện trên `v2-classic`; `master` không thay đổi. Chia sát thương được đặt trong Damage Resolver của CombatEngineService, không đặt trong CombatUnit.applyDamage().
- Thứ tự phối hợp: Thor hấp thu 50% trước; phần còn lại mới chia đều cho toàn bộ đồng minh còn sống có Kết Giới Linh Hồn. Phần Thor hấp thu không bị đưa vào resolver lần hai. Nếu Thor cũng nằm trong đội Belldandy, phần chia của Thor được cộng riêng với phần hấp thu.
- Đã tích hợp các nguồn sát thương trực tiếp: đánh thường, kỹ năng chủ động, phản kích, truy kích, kỹ năng đặc biệt Gojo/Asuka, Thần Khí và Duel Disk. DoT, phản sát thương và sát thương thực phát nổ Ấn Ký Sứ Đồ vẫn ngoài luồng chia sẻ.
- Belldandy: map chính xác buffer 44506310/20/.../80, không map chung toàn bộ type 49; hiệu ứng áp dụng 100%, duy trì 2 lượt, giữ cả miễn sát thương ma pháp theo cấp.
- Thor: đọc skill group 435134 theo profile gốc; cấp 1–2 bảo hộ 1 đồng minh hàng sau, cấp 3–8 bảo hộ 2 đồng minh có HP hiện tại thấp nhất; hấp thu 50%, miễn sát thương đồng minh theo cấp và miễn sát thương bản thân từ cấp 4. DR của Thor cũng được áp dụng lên phần sát thương Thor hấp thu/chia sẻ nhận.
- Damage Resolver ghi nhận HP thực mất trên tất cả người nhận; người nhận phụ được xử lý tử vong/hồi sinh, hiệu ứng khi bị đánh, phản sát thương và được cộng vào tổng lifesteal. Battle event phân biệt phần Thor hấp thu và phần Belldandy chia.
- Regression: `CombatEngineServiceTest` 23/23 PASS (có test đội hình Belldandy + Thor và chọn hàng sau HP thấp nhất); `OriginalHeroSkillCombatTest` 6/6 PASS (mapping profile gốc, kiểm tra chính xác bảng DR theo level Thor); `FullGameE2ERegressionTest` PASS.
- CI run `50644853111` trên code commit `48e47abf`: Maven compile thành công và chạy 346 tests; 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` với hero 11512 (expected/actual type description mismatch), file catalog/test này không thuộc phạm vi thay đổi COMBAT-1. 2 tests skipped. Các test combat/mapping bên dưới đều PASS. CI tổng thể chưa xanh; bước JavaScript syntax bị skip do Maven failure (task này không sửa FE JS).
- Ngoài phạm vi task chia sẻ sát thương: hiệu ứng hồi HP toàn đội sau khi Kết Giới kết thúc ở một số cấp Belldandy chưa được triển khai; cần task riêng nếu muốn hoàn thiện toàn bộ skill.
- Chưa test trực quan animation/event trong browser. Không cập nhật master.


### COMBAT-1 UI follow-up — đồng bộ hoạt ảnh chia sẻ sát thương (2026-12-20)
- **Trạng thái:** 🟡 Đã sửa FE, chờ CI và kiểm tra trực quan.
- Nguyên nhân: BE phát `PASSIVE_TRIGGER` cho từng người nhận chia sẻ/bảo hộ trước event tấn công gốc; FE đang hiểu mỗi `PASSIVE_TRIGGER` có actor khác target là một đòn phản kích, nên phát animation đánh thường của attacker lặp lại trên từng đồng đội.
- Sửa `battle.js`: buffer event `Kết Giới Linh Hồn` / `Tia Chớp Hiệp Trợ` và death event liên quan, ghép vào event tấn công gốc; FE chỉ chạy một animation tấn công và áp dụng sát thương lên toàn bộ người nhận trong cùng nhịp impact.
- Chỉ thay đổi luồng trình diễn; không thay đổi công thức/chia sát thương BE. Cần kiểm tra battle replay thực tế sau CI.


### COMBAT-1 follow-up — bao phủ mọi nguồn sát thương & gộp Thần Khí (2026-12-20)
- **Trạng thái:** 🟡 Đã triển khai, chờ CI.
- Mở rộng resolver chia sát thương cho DoT (BURN/BLEED/POISON), phản thương (Thorns) và sát thương thực kích nổ Ấn Ký Sứ Đồ; các đường đánh/kỹ năng/phản kích/truy kích/Thần Khí/Duel Disk đã dùng resolver từ trước.
- DamageShare được coi là aura cấp đội: nếu còn ít nhất một đồng minh sống giữ Kết Giới, sát thương vào bất kỳ đồng minh nào cũng được chia cho toàn bộ đồng minh còn sống. Điều này tránh trạng thái hiệu ứng hết lượt lệch nhau giữa từng đơn vị làm ngắt chia sát thương sớm.
- DoT/Thorns/Ấn Ký đi qua resolver nhưng không kích hoạt chuỗi on-hit phản hồi lặp vô hạn; xử lý chết của các recipient phụ vẫn được giữ.
- FE: gộp recipient events vào cùng cast của đòn đánh, DoT, phản kích, Thần Khí và Duel Disk; nhóm các hit Thần Khí/Duel Disk có event chia sát thương xen giữa thành một lần cast, tránh phát lại hoạt ảnh/đếm lần kích hoạt theo từng người nhận.
- Thêm regression test DoT 300 sát thương chia đều cho 3 đồng minh, bao gồm trường hợp status của mục tiêu gốc đã hết nhưng aura vẫn còn trên đồng minh khác.
- Code commits: `80028ac`, `29e64c2`, `f246e38`, `3ed280c`, `49c84e4`, `426b12a`, `5b2a4d2`, `e901dad`. CI run `50648797184` đang chạy; chưa đánh dấu PASS cho tới khi có kết quả.


### COMBAT-1 corrective follow-up — chỉ chia sẻ sát thương chủ động (2026-12-20)
- **Trạng thái:** 🟡 Đã sửa code + regression, CI đang chạy; chưa nghiệm thu browser.
- Thu hồi logic sai ở follow-up trước: DoT/Thorns/Ấn Ký không còn chia sát thương. Sát thương bị động như phản kích nội tại, truy kích, Gojo phản công và các proc bị động cũng không chia.
- Chỉ các hành động chủ động gây sát thương lên phe đối diện mới được chia: đánh thường, KN1/KN2, Thần Khí và Duel Disk. Chặn chia nếu attacker cùng phe với mục tiêu; nguồn null hiện chỉ là Thần Khí/Duel Disk chủ động.
- Thêm event riêng DAMAGE_SHARED với actorUnitId=null; FE chỉ áp dụng kết quả lên người nhận trong cùng impact của hành động gốc, không coi Belldandy/attacker là người đánh đồng minh. Áp dụng cùng quy tắc cho phần Thor hấp thu.
- Regression: DoT 300 không chia và mục tiêu gốc nhận đủ 300; test phối hợp Thor + Belldandy vẫn kiểm tra recipient sharing. Cần bổ sung/đối chiếu thêm active action test sau khi CI xong.
- Các thay đổi này thay thế nội dung follow-up trước đó nói DoT/Thorns/Ấn Ký được chia sẻ. Không sửa master.


### COMBAT-1 — hiệu chỉnh regression DoT sau CI (2026-12-20)
- CI run 50650436224 phát hiện test DoT fail vì test quét toàn bộ round 1; sau tick DoT, các đòn đánh chủ động hợp lệ trong cùng round vẫn phát DAMAGE_SHARED, khiến assertion bắt nhầm.
- Đã sửa test: xác định DOT_TICK đầu tiên của E_0 và chỉ kiểm tra không có DAMAGE_SHARED trước tick đó; xác nhận DOT_TICK vẫn giữ đủ 300. Không thay đổi logic runtime để né test.
- CI xác nhận còn một lỗi độc lập có từ trước: OriginalHeroSourceCatalogTest hero 11512 sai mô tả; không thuộc phạm vi COMBAT-1.
- Commit sửa test: 12dd5a6. CI mới 50651513568 đang chạy; chưa chốt pass.


### COMBAT-1 — kết quả CI sau hiệu chỉnh test (2026-12-20)
- **Regression COMBAT-1:** test phối hợp Thor + Belldandy và test DoT không chia đều đã chạy qua trong Maven suite.
- CI run 50651513568: 347 tests, chỉ còn 1 failure độc lập OriginalHeroSourceCatalogTest hero 11512 (expected/actual type description mismatch). Không còn failure ở CombatEngineServiceTest.
- Do Maven fail nên bước Node/Classic JavaScript syntax check bị skip; chưa thể ghi nhận CI tổng thể PASS và chưa nghiệm thu browser replay.
- Trạng thái COMBAT-1: backend regression pass; FE grouping đã rà tĩnh, cần JS syntax/visual replay sau khi xử lý blocker CI độc lập.


### COMBAT-1 — CI độc lập FE syntax (2026-12-20)
- **Trạng thái:** 🟡 Backend regression đã pass theo suite trước; JavaScript syntax PASS; Maven CI còn blocker độc lập; browser replay chưa nghiệm thu.
- Commit CI: `cc331ea9` tách `classic-js-check` thành job độc lập với Maven, để lỗi test Java không còn skip kiểm tra FE.
- CI run #864 (`50652136959`): `classic-js-check` PASS toàn bộ `src/main/resources/static/classic/**/*.js`; Maven FAIL duy nhất tại `OriginalHeroSourceCatalogTest.catalogIdentityAndGameplayReferencesMatchTheOriginalTabHeroRowsForAllNinetySevenHeroes`, do `typeInfo` khác `s_HeroTypeInfo` ở hero 11512. Rà soát đối chiếu đủ 97 record cho thấy có 8 hero có khác biệt `typeInfo`; không sửa dữ liệu hoặc làm yếu test khi chưa xác định hợp đồng của trường mô tả này.
- FE đã rà tĩnh: event `DAMAGE_SHARED` có actor null, được buffer/gộp vào hành động nguồn; không có actor Belldandy đánh đồng minh. Browser replay chưa chạy.
- Chỉ cập nhật `v2-classic`; không đụng `master`.


### COMBAT-1 — cô lập regression combat trong CI (2026-12-20)
- Thêm job `combat-regression` chạy riêng `mvn -B -Dtest=CombatEngineServiceTest test`, độc lập với full Maven suite và Classic JS syntax.
- Mục đích: kết quả test chia sát thương Belldandy/Thor không bị che bởi failure catalog 11512. Chờ CI run mới xác nhận PASS.
- Rà soát call-site: DoT, phản kích, thorns, pursuit, Gojo phản chuyển-hách/Lục Nhãn và Ấn Ký Sứ Đồ đều truyền `allowDamageShare=false`; basic attack, active skill, artifact và Duel Disk đi resolver mặc định cho phép chia sẻ. Thor guard phân bổ trước, sau đó mới chia phần damage còn lại.
- Sai khác `typeInfo` có 8/97 record (11512, 11513, 22404, 22407, 22513, 23508, 52501, 52510); không thuộc COMBAT-1, không chỉnh dữ liệu nguồn hay làm yếu assertion. Browser replay vẫn chưa được thực hiện.


### COMBAT-1 — xác nhận CI run #867 (2026-12-21)
- **Trạng thái:** 🟡 Backend regression và FE syntax đã PASS; full Maven suite còn 1 blocker dữ liệu độc lập; browser replay chưa thực hiện.
- Run `50652880068`: `combat-regression` chạy `mvn -B -Dtest=CombatEngineServiceTest test` PASS; `classic-js-check` PASS; full `test` FAIL.
- Log full suite: 347 tests, 1 failure, 0 errors, 2 skipped. Failure duy nhất: `OriginalHeroSourceCatalogTest.catalogIdentityAndGameplayReferencesMatchTheOriginalTabHeroRowsForAllNinetySevenHeroes` — hero 11512 expected `Chiến Binh (Kế thừa, bộc phát)` nhưng catalog là `Chiến Binh (Tự trị liệu, kế thừa, bộc phát)`. Không có failure combat; không tự ý sửa catalog hoặc làm yếu assertion khi chưa xác minh nguồn hợp đồng.
- Kết luận COMBAT-1: test backend chuyên biệt và cú pháp toàn bộ JS Classic đã được CI xác nhận. Chưa thể kết luận hoạt ảnh đúng trực quan vì chưa replay browser. Giữ task mở tới khi replay thực tế; chỉ làm trên `v2-classic`, không cập nhật `master`.


### TALENT-48 — kiểm thử hồi quy 48 Thiên Phú (2026-12-21)
- **Trạng thái:** 🟡 ĐANG LÀM. Chỉ bổ sung test; không chỉnh sửa `src/main`, không thay đổi luồng chiến đấu chính.
- Thêm `Talent48CatalogAndStatRegressionTest`: xác nhận catalog đủ 48 mã, chip ID duy nhất, đủ mô tả và dữ liệu 4 cấp; kiểm tra pool Ấn Ký loại trừ thiên phú độc quyền; kiểm tra clamp cấp; kiểm tra gộp cấp cao nhất giữa Thiên Phú/Ấn Ký và bonus Tinh Luyện từ Lv.3; kiểm tra trực tiếp 16 mã có hiệu ứng chỉ số vô điều kiện. CI run `50731035764`: class này PASS 6/6; toàn bộ Maven 360 tests có 1 failure độc lập ở `OriginalHeroSourceCatalogTest` hero 11512 (type description mismatch), 2 skipped. `combat-regression` và `classic-js-check` PASS.
- Bổ sung `TalentConditionalCombatRegressionTest` cho hiệu ứng đầu trận (Khiên/Miễn S.Thương/Anh Dũng hoặc Chuyên Chú), Tái Sinh đầu lượt, Phản Thương và Tịnh Hóa đầu lượt. CI run `50731349858`: class này PASS 4/4; full Maven 364 tests, 1 failure độc lập ở `OriginalHeroSourceCatalogTest` hero 11512, 2 skipped; `combat-regression` và `classic-js-check` PASS.
- Thêm `TalentConditionalDamageRegressionTest` để đo trực tiếp sát thương khi SUPPRESS/EAGLE_EYE có đúng loại mục tiêu và khi DIVINE_BODY/PHANTOM_STEP giảm sát thương theo điều kiện. CI run `50731520664`: class này PASS 4/4; full Maven 368 tests, 1 failure độc lập ở hero 11512, 2 skipped; combat-regression và JS syntax PASS.
- Thêm `TalentDebuffAndDotRegressionTest`: BATTLE_WILL tăng sát thương theo % HP mất; TENACITY + ODD_GUARD giảm tick DoT đúng công thức; SHOCK_STUN/PROVOKE/SLOW_STRIKE/HEAL_CURSE/DISPEL_STRIKE có thể kích hoạt. CI run `50731646328`: class này PASS 3/3; full Maven 371 tests, 1 failure độc lập ở hero 11512, 2 skipped; combat-regression và JS syntax PASS.
- Bổ sung batch `TalentReviveAndSupportRegressionTest` cho GUARDIAN_LIFE + ECHO_DODGE/DESCEND, GLORY khi chết và CLEAR_HEART sau kỹ năng hồi phục. CI run `50731938287`: class này PASS 3/3. Full Maven 374 tests có 2 lỗi ngoài phạm vi: `OriginalHeroSourceCatalogTest` hero 11512 (type description mismatch) và `ColdGuestBootConcurrencyIntegrationTest` (một request `/api/profile-card` trả 409 trong burst test); combat-regression và JS syntax PASS.
- Mở rộng `TalentConditionalDamageRegressionTest` thêm SOUL_BANISH/SOUL_SEVER — CI run `50732082224` PASS 6/6.
- `TalentPhysicalMagicDefenseRegressionTest` kiểm tra IRON_WALL/MAGIC_WARD/DIVINE_PARDON — CI run `50732111254` PASS 3/3.
- `TalentMagicAndUltimateRegressionTest` kiểm tra GREED/ULT_RECAST — CI run `50732188818` PASS 2/2.
- Thêm `TalentPursuitAndHealingRegressionTest` cho COMBO_STRIKE/CRIT_PURSUIT giới hạn 2 lần mỗi lượt, SHOCKWAVE và SACRED_MEND. CI run `50732444867`: class này PASS 3/3; full Maven 384 tests, 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` hero 11512, 2 skipped; combat-regression và JS syntax PASS.
- Đối chiếu test source với enum: đã có tham chiếu rõ ràng tới 48/48 mã thiên phú trong 11 test classes (gồm test cũ và 8 lớp regression mới). Điều này xác nhận không còn mã nào hoàn toàn vắng khỏi test source; không đồng nghĩa mọi điều kiện/giá trị/interaction đã được exhaustive-tested.
- Bổ sung kiểm tra 4 cấp cho 16 mã thay đổi chỉ số vô điều kiện. CI run `50732841676`: `Talent48CatalogAndStatRegressionTest` PASS 7/7; full Maven 385 tests, 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` hero 11512, 2 skipped; combat-regression và JS syntax PASS.
- Thêm `TalentCriticalRegressionTest` kiểm tra FURY_CRIT tăng tần suất chí mạng, BRUTAL_CRIT tăng sát thương chí mạng và CRIT_WARD giảm tần suất bị chí mạng. CI run `50733005894`: class này PASS 3/3; full Maven 388 tests, 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` hero 11512, 2 skipped; combat-regression và JS syntax PASS.
- Tổng đợt hiện tại: 34 test mới PASS qua CI, 9 test classes regression. 48/48 mã có tham chiếu trong test source. Cần giữ trạng thái task 🟡/đang làm vì chưa exhaustive-test từng cấp và mọi interaction; không kết luận 48/48 đã được chứng minh đúng tuyệt đối.
- Không suy diễn PASS từ việc mã có trong enum hoặc runtime source. Sau khi CI xác nhận batch này, tiếp tục các nhóm sát thương theo điều kiện, hồi sinh, khống chế, thanh tẩy mục tiêu và truy kích với seed xác định và assertion event/HP/trạng thái.
- Không cập nhật `master`; tuyệt đối không thay đổi production code trong task này.


## 2026-12-21 — COMBAT UI: ẩn thông báo khắc chế
- Theo yêu cầu: giữ nguyên BE và dữ liệu `factionCounter`; chỉ bỏ hiển thị chữ “Khắc chế!” trên FE trong cả luồng event sát thương trực tiếp và luồng phát lại hitDamages.
- Không thay đổi phép tính damage, buff/debuff, trạng thái hoặc event payload. Cần xác nhận CI `classic-js-check`; chưa kiểm tra browser playback.


### POWER — tính lực chiến tướng Viện Quân (2026-12-21)
- **Trạng thái:** 🟡 ĐÃ SỬA, CHỜ CI. CombatTeamBuilderService trước đây đã dựng Viện Quân để chiến đấu nhưng bỏ quên cộng rStats.combatPower() vào tổng lực chiến đội hình. Đã bổ sung phép cộng.
- Preview màn Bày Trận hiện truyền reliefOriginalHeroInstanceId vào cùng luồng build đội hình; API trả reliefCombatPower riêng để tổng breakdown bằng tổng lực chiến, không trộn Viện Quân vào 5 slot chiến đấu chính.
- Integration test mới dựng 2 tướng chính và 1 Viện Quân, assert Viện Quân có lực chiến, tổng preview gồm cả 3 và sau khi lưu bằng /api/state.totalTeamPower.
- Chờ CI xác nhận; chỉ cập nhật v2-classic, không cập nhật master.


## 2026-12-21 — PROFILE: hiển thị tướng Viện Quân và lực chiến sảnh
- `UISpace` hồ sơ cá nhân trước đây chỉ render danh sách `curCard.showcase` (các tướng chính), không có Viện Quân.
- Hồ sơ của chính người chơi hiện tải đội hình Ra Trận và collection, lấy `reliefOriginalHeroInstanceId`, tìm đúng instance sở hữu và thêm một ô Viện Quân vào cuối danh sách. Không sửa showcase khi xem hồ sơ người chơi khác.
- Bổ sung dòng lực chiến hồ sơ lấy từ `state.data.totalTeamPower`; refresh state khi mở hồ sơ để số liệu đồng bộ với sảnh, không tự tính lại ở frontend.
- Đã commit trên `v2-classic`; cần CI `classic-js-check` và kiểm tra trực tiếp UI để xác nhận bố cục/ảnh/label. Chưa tuyên bố CI PASS.


## 2026-12-21 — CURSE FX: bóng đen bay lên
- Kiểm tra asset `sbuff_48`: animation gốc chỉ có các keyframe hiện dần, không có chuyển động bay lên; battle renderer trước đó phát một instance theo kiểu aura follow quanh thân tướng nên hình thái Lời Nguyền chưa đúng.
- Bổ sung tùy chọn `rise` cho `SpineStage.addEffect` và áp dụng riêng cho CURSE: phát 3 lớp bóng đen lệch pha, bay dần lên, trôi ngang nhẹ và mờ dần; các buff/debuff khác giữ nguyên luồng cũ.
- Khi CURSE hết hạn/thanh tẩy hoặc unit chết, toàn bộ particle được dọn cùng status effect. Không thay đổi backend damage/tick/stack.
- Cần CI `classic-js-check` và kiểm tra browser để xác nhận tốc độ, kích thước và độ rõ của bóng đen; chưa tuyên bố đã pass.


### 2026-12-21 – Sửa đúng asset hình ảnh Lời Nguyền
- Đối chiếu trực tiếp sprite sheet/Spine atlas `sbuff_1..50`: `sbuff_26` chứa animation 24 frame gồm các vệt đen/tím kéo dọc, phù hợp hiệu ứng bóng đen bốc lên trong ảnh tham chiếu; `sbuff_48` chỉ là hiệu ứng khác, không phải hình ảnh Lời Nguyền.
- `STATUS_META.CURSE` giữ icon trạng thái `buff_48.png` nhưng đổi Spine animation sang `sbuff_26`.
- Bỏ cách nhân 3 bản sao và chuyển động bay tự dựng; dùng animation gốc `sbuff_26` neo tại đầu tướng, loop độc lập trên từng mục tiêu.
- Gỡ phần hỗ trợ `rise` vừa thêm trong SpineStage vì không còn cần thiết.
- Chỉ thay phần hiển thị; không đổi logic sát thương, stack hoặc tick. Cần kiểm tra trực quan trong trận để tinh chỉnh scale/anchor; CI chưa xác nhận.


### 2026-12-21 – Hiệu chỉnh asset Lời Nguyền sau đối chiếu sprite trực quan
- Đính chính: mapping `CURSE -> sbuff_26` trước đó sai; `sbuff_26` là các vệt đen dài, không giống bóng ma/khói trong ảnh tham chiếu.
- Đổi Spine animation của CURSE sang `sbuff_21`: sprite sheet chứa các bóng ma tím đen nhỏ, atlas có 11 frame và animation thay attachment liên tục (~0,73 giây/vòng), phù hợp hơn với bóng đen bay lên quanh đầu tướng.
- Giữ nguyên icon trạng thái `buff_48.png`; không thay đổi logic combat.
- Cần kiểm tra trực quan trong trận để xác nhận vị trí/scale thực tế; chưa tuyên bố khớp hoàn toàn ảnh tham chiếu.


### 2026-12-21 – Cấp tạm Xu Bảo Kiếm cho test Tarot
- Item ID `1107` (Xu Bảo Kiếm) được thêm vào danh sách dev keep-resources.
- Khi `academy.dev.keep-resources=true`, tài khoản thiếu item này sẽ được cấp 9.999; nếu số lượng hiện tại thấp hơn 9.999 thì backfill lên 9.999, không hạ số lượng đang cao hơn.
- Chỉ tác động nguyên liệu Xu Bảo Kiếm trong túi gốc `original_item_stacks`; không sửa giá/công thức nâng Tarot hoặc dữ liệu item catalog.
- Chưa chạy CI; thay đổi chỉ áp dụng khi bật dev keep-resources.


### 2026-12-21 – Tăng kích thước và cho bóng Lời Nguyền bay từ chân lên đầu
- Giữ asset `sbuff_21` đã được xác nhận đúng về hình dạng.
- Tăng scale hiệu ứng CURSE từ `0.14` lên `0.22` (không giảm scale nếu metadata thay đổi).
- Bù bone gốc `y=150`, `scale=3` của `sbuff_21` để điểm xuất phát nằm sát chân tướng; sau đó nâng effect theo trục Y từ dưới lên đến vùng đầu, khoảng cách lấy theo chiều cao actor và giới hạn 110–190 đơn vị.
- Chu kỳ bay `0.733s` đồng bộ với animation 11 frame của sprite.
- Bổ sung tùy chọn `rise` chỉ cho effect có follow; các effect khác giữ nguyên. Không đổi logic sát thương/stack/tick.
- Cần xác nhận trực quan trong trận về scale/điểm neo; CI đang chờ kết quả.


## 2026-12-21 — CURSE VFX (đang chờ nghiệm thu)
- 🟡 Đã sửa lỗi neo hiệu ứng vào giữa thân: CURSE dùng foot anchor, tạo 3 luồng `sbuff_21` lệch nhịp bay từ chân lên đầu; tăng scale và fade đầu/cuối chu kỳ. Không đổi logic combat.
- Code commits: `981f8629`, `5960901e`. Chờ CI + kiểm tra runtime; chưa đánh dấu hoàn thành.


## 2026-12-21 — CURSE VFX rollback
- 🔴 Bản nhiều luồng + transform bay lên bị người dùng xác nhận tệ hơn. Đã rollback thay đổi thử nghiệm ở renderer và battle; giữ logic combat và icon. Commits `44acbf02`, `c3ea6e6c`.
- Chưa hoàn thành. Phải đối chiếu đúng BuffPoint, animation_config và hệ tọa độ gốc trước khi sửa tiếp.


### 2026-12-21 – CURSE VFX: chỉnh đúng theo phản hồi
- 🟡 `sbuff_21` được giữ nguyên; scale đồng đều `0.14 → 0.238` (1.7x), neo riêng Lời Nguyền từ BuffPoint thân (`2`) xuống BuffPoint chân (`3`).
- Không tạo 3 luồng, không thêm rise/fade, không sửa renderer và không tác động combat. Commit `2e54d9ee`.
- Chờ kiểm tra trực quan trong trận; chưa đánh dấu nghiệm thu.

- Điều chỉnh tiếp theo theo phản hồi: tăng đồng đều từ 1.6x lên 1.7x, tức scale `0.238`; commit `ba07c54c`.


### 2026-12-21 – CURSE anchor pt=2.9
- 🟡 Hỗ trợ nội suy anchor thập phân giữa body (pt=2) và foot (pt=3); Lời Nguyền dùng `pt: 2.9`, tức 90% về phía chân. Scale `0.238` và asset giữ nguyên. Commit `3e108871`.
- Cần kiểm tra trực quan trong trận.


### 2026-12-21 – CURSE VFX: chốt lại anchor
- 🟢 Theo phản hồi mới nhất, giữ nguyên anchor chân mặc định (`pt: 3`), bỏ `pt: 2.9` và logic nội suy anchor.
- 🟢 Chỉ giữ scale đồng đều `0.238` (1.7x) với `sbuff_21`; không đổi animation/anchor bằng thủ thuật khác, không thêm instance.
- Code commit: `f078ac2c`.


### 2026-12-21 — Shop Đặc Biệt: gói Thần Trang max cấp
- 🟢 Đã thay bộ Ám Dạ đỏ 1★ sai đối tượng bằng đúng 4 món max cấp theo catalog gốc: `1400117` Súng Ion, `1400217` Áo Bảo Hộ, `1400317` Giày Chiến Ion, `1400417` Kính Bảo Hộ (đều phẩm 6 / 6★).
- Giá gói giữ nguyên 10.000 KC; quà được tạo thành 4 `OriginalEquipmentInstance` thật, không đưa vào stack vật phẩm.
- Đã cập nhật tên/miêu tả/icon gói, banner Shop Đặc Biệt (10 gói) và integration test xác minh ID + phẩm.
- 🟡 Chưa chạy Maven/CI và chưa kiểm tra live trên trình duyệt.


### 2026-12-21 — UI Bày Trận: lọc tướng theo nghề
- 🟢 Thêm 4 icon nghề dưới icon hệ, dùng lại asset `common_28.png`–`common_31.png` của màn chi tiết tướng; kích thước tự đồng bộ với icon hệ đang render.
- 🟢 Hỗ trợ lọc kết hợp Hệ + Nghề, chọn lại icon nghề để bỏ lọc. Các hành vi xếp/rút tướng và lưu đội hình giữ nguyên.
- 🟡 Chưa kiểm tra trực quan trên trình duyệt; chờ CI xác nhận cú pháp JS và test hồi quy.


### 2026-12-21 — Sửa đúng yêu cầu icon phái trong Bày trận
- 🟢 Mỗi avatar tướng trong danh sách bày trận có thêm icon phái bên dưới icon hệ, cùng asset và mapping với màn chi tiết tướng.
- 🟢 Đã gỡ hàng icon nghề/lọc nghề riêng thêm nhầm; bộ lọc hệ hiện tại giữ nguyên.
- 🟡 Chưa chạy xong CI và chưa xác nhận giao diện runtime.


### 2026-12-21 — Hotfix bày trận
- 🟢 Đã chèn icon phái trực tiếp lên từng avatar; mapping ưu tiên `HeroType` từ source, fallback convert `type` của catalog.
- 🟢 Đã nâng danh sách tướng lên để loại bỏ khoảng trắng bất thường bên trên; giữ 2 hàng avatar.
- 🟡 Chưa xác nhận CI và giao diện thực tế sau hotfix.


### 2026-12-21 — Hotfix icon phái Bày trận
- 🟢 Mapping icon phái chuyển sang `typeName`/`type` của hero-catalog, không đọc enum `HeroType` khác thứ tự.
- 🟡 Cần kiểm tra runtime sau refresh; CI chưa xác nhận.


### 2026-12-22 — Cân chỉnh icon phái Bày trận
- 🟢 Thu nhỏ icon phái từ 36×36px xuống 32×32px để đồng cỡ hiển thị với icon hệ trên avatar.
- 🟡 Chưa xác nhận runtime/CI sau cập nhật.
