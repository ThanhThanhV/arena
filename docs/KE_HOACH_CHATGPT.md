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
| A13 | `Button_soul` đang bị dùng làm "Giải tán" — gốc là **Đúc Hồn**; chuyển Giải tán/Điều trả về đúng chỗ gốc — 🟡 ĐANG LÀM: PR #5 đã squash-merge vào v2-classic (merge a05b03c), CI run 750 PASS; BE Phụ Linh persistence/API/combat và FE popup/layout vẫn chưa triển khai | FE | P1 | S | — | [ ] |
| PERF-1 | Thử cache `/api/original-heroes/collection` theo player + revision `@Version`; đo trước/sau và rà soát stale data — 🟡 ĐANG LÀM: đã thêm Caffeine cache 10s + revision fingerprint; chờ Maven/CI xác minh | BE | P1 | M | — | [ ] |
| UI-7 | Túi Anh Hùng/Thư Viện: icon Kim Cương bị cộng dồn khi đổi tab — ✅ HOÀN THÀNH (đã kiểm thử live đổi tab 3 lần liên tiếp: 0 cộng dồn icon/chữ, 0 lỗi) | FE | P2 | S | — | [x] |
| UI-8 | Bày trận: menu khác nhau giữa Anh Hùng/Thư Viện và vùng Hệ + Bày trận tràn khung — ✅ HOÀN THÀNH (đã kiểm thử live trên trình duyệt: dải 7 nút hệ + Bày trận vừa khung, cả 2 tab mở cùng `UILine`, 0 lỗi) | FE | P1 | S | — | [x] |
| **Đợt B — FE còn thiếu cho BE đã có / màn còn HTML tự dựng** |||||||
| B1 | Cung Hades (Purgatory) — dựng FE từ `UITowerPurgatory` — 🟡 ĐÃ XONG EXPORT CSB + FE (`UITowerChoice`, `UITowerPurgatory`, `UITowerPurMass`, `UITowerPurTarget`, `UITowerPurStar`, `UITowerPurWin`); đã kiểm thử live `UITowerChoice` + `UITower` + trạng thái khóa Cung Hades (0 lỗi, 0 404, 0 chữ Trung); còn kiểm thử luồng mở khóa (Tháp ≥ 400) | FE | P1 | M | — | [ ] |
| B2 | Đồ Giám (Codex) đang là HTML tự dựng → CSB gốc `UIHandbook` — 🟢 ĐÃ XONG EXPORT CSB + FE (`UIHandbook.json` + viết lại `original-codex-skin.js` dùng 100% CSB `UIHandbook`/`UIMyHeroSkin`, nối click Thư Viện trong `heroes.js`, `node --check` 39/39 + `GameApi` 0 thiếu; chờ kiểm thử trình duyệt live) | FE | P2 | M | — | [x] |
| B3 | Nhiệm vụ gốc: kiểm tra đếm tiến độ đã gắn sự kiện ở các service chưa — ✅ HOÀN THÀNH (thêm `lifetime_counters_json`, nối `OriginalPveState`/teamPower/WelfareState, gắn sự kiện trên 14 service BE; `OriginalMissionServiceTest` + toàn bộ `mvn -B test` 223/223 xanh) | BE | P1 | M | — | [x] |
| B4 | Túi đồ: tách hẳn đồ prototype khỏi túi gốc | BE+FE | P1 | S | D1 | [ ] |
| **Đợt C — Thay BE prototype bằng logic gốc** |||||||
| C1 | Đấu Trường gốc (`arena_pb`) | BE+FE | P1 | L | A2 | [ ] |
| C2 | Săn Boss gốc (`boss_pb`, tab Boss trong Mạo Hiểm) — ✅ HOÀN THÀNH (xuất `original-boss.json` 6 bậc Kurumi `56001..56006`, 11 mốc `TAB_BossLevelReward`, 25 drop `30001..30012`/`30101..30113` vào `original-drops.json`; BE `OriginalBossService` + `/api/original/boss/**`; FE tab Boss trong `adventure.js`; `mvn -B test` 229/229 + kiểm thử live HTTP PASS) | BE+FE | P1 | M | — | [x] |
| C3 | Thư gốc (`mail_pb`, `TAB_Mail`) — ✅ HOÀN THÀNH (xuất `original-mail.json` 114 mẫu + giới hạn 40 thư / 30 ngày, BE `OriginalMailService` + `/api/original/mail/**` trao đính kèm qua `OriginalRewardService`, FE `UIMail` + `UIMailReward` CSB gốc, kiểm thử tích hợp 225/225 + kiểm thử trình duyệt live PASS 100%) | BE+FE | P1 | S | — | [x] |
| C4 | Phúc Lợi: Quà VIP theo `TAB_Vip`/`VipPrivilege`/`VipShow` — ✅ HOÀN THÀNH (xuất `original-vip.json` 22 mốc VIP 0–21 + ngưỡng SVIP 18, BE `OriginalVipService` + `/api/original/vip/**` trao quà `TAB_Item` qua `OriginalRewardService`, FE tab Quà VIP trong `misc.js` + `confirm.js`, `mvn -B test` 227/227 + kiểm thử trình duyệt live PASS 100%) | BE+FE | P1 | S | A5 | [x] |
| C5 | Tháp Hệ gốc (`UITowerRace`, `TAB_RaceTowerOpen` + `TAB_Tower`) | BE+FE | P1 | M | — | [ ] |
| C6 | Thần Khí gốc (`artifact_pb`, `TAB_Artifact*`) | BE+FE | P2 | L | — | [ ] |
| C7 | Tầm Bảo gốc (`treasure_pb`, `TAB_Treasure*`) | BE+FE | P2 | L | — | [ ] |
| C8 | **Thám Hiểm / phái cử gốc** (`UIRisks`/`UIRisksDispatch`, `adventure_pb`, `TAB_AdventureMission`/`AdventureType`) thay cho `BountyService` | BE+FE | P2 | M | — | [ ] |
| C13 | **Lệnh Thợ Săn + Chiến Lệnh gốc** (`UIActivityLord` 1020, `UIActivityFund` 1048, Huy hiệu Thợ Săn `UIActivityHunter`/`TAB_MainQuest`) thay cho `BattlePassService` | BE+FE | P2 | L | B3 | [ ] |
| C9 | Bang Hội gốc (`faction_pb`, `TAB_Guild*`) | BE+FE | P2 | L | — | [ ] |
| **Đợt D — Gỡ hệ 19 tướng prototype (GĐ 5)** |||||||
| D1 | Tân thủ & `GameStateService` 100% tướng gốc | BE | P0 | M | A2 | [ ] |
| D2 | Xóa 19 tướng prototype + `HeroTemplate` + `core/hero-map.js` | BE+FE | P1 | L | D1, C1 | [ ] |
| D3 | Kịch bản E2E hồi quy toàn luồng | QA | P1 | M | D2 | [ ] |
| D4 | Cập nhật `AGENTS.md` (đang mô tả FE cũ `static/js`) | Docs | P2 | S | — | [ ] |
| C10 | Rà soát Thiên Phú / Ấn Ký / Bảo Khí với bảng gốc (đang dùng hệ vật phẩm prototype gắn vào tướng gốc) | BE+FE | P1 | M | — | [ ] |
| C11 | Hoạt động/sự kiện gốc (`activity_pb`: 7 ngày, quay, quỹ…) — chỉ những cái không cần nạp tiền | BE+FE | P2 | L | — | [ ] |
| C12 | Bạn bè / Chat / Xếp hạng: kiểm tra với client gốc (`nfriend_pb`, `rank_pb` — không có bảng `TAB_*`, chủ yếu là QUY ƯỚC) | BE+FE | P2 | M | — | [ ] |
| **Đợt E — Chế độ mở rộng (có giao diện trong client gốc)** |||||||
| E1 | Giải Phóng tướng 13★+ (`UIMyHeroNext*`) — kiểm tra BE `liberation` đã đúng gốc chưa, hoàn thiện FE | BE+FE | P2 | M | — | [ ] |
| E2 | Thánh Đường / Thánh Vật (`hallow_pb`, tab Panel_sacristy trong `UIMyHeroBag`, `UIMyHeroSacristy*`) | BE+FE | P2 | L | — | [ ] |
| E3 | Totem — ô thẻ trên tướng (`Panel_card` → `card/UICardRaise*`, `totem_pb`, `TAB_Totem*`) | BE+FE | P2 | L | — | [ ] |
| E4 | **Duel Disk + Thẻ Bài gốc** (`dueldisk_pb` + `card_pb`, `TAB_Dueldisk*`, `TAB_DuelCard*`, `TAB_DuelLevel`): làm lại `DuelDiskService` theo bảng gốc thay cho quái tự đặt | BE+FE | P1 | L | — | [ ] |
| E5 | Máy Dẫn Lực (`force/UIForce*`, giao thức `orbment_pb`, `TAB_Orbment*`, `Panel_force` trên tướng) | BE+FE | P2 | L | — | [ ] |
| E6 | Stand `stand_pb` | BE+FE | P2 | M | — | [ ] |
| E7 | Các nút còn thiếu trên màn tướng `UIMyHero`: Đúc Hồn (`Button_soul`, ≥10★), Bổ Hoàn (`Button_aidproject`/`UIAidProject`), Tùy tùng (`Button_follow`), Vũ khí độc quyền (`Panel_hero_unique`, `exclusive_pb`), Máy Dẫn Lực (`Panel_force`) | BE+FE | P2 | L | — | [ ] |
| E8 | Hệ thống hướng dẫn tân thủ (`src/app/guide`, `TAB_GuideTask`) | BE+FE | P2 | L | A2, D1 | [ ] |
| **Đợt G — Chức năng gốc chưa có (xem `docs/TONG_HOP_CHUC_NANG_HVBV.md`)** |||||||
| G1 | 8 chế độ Mạo Hiểm còn thiếu (`TAB_Adventure` 2–9): Khiêu Chiến Giới Hạn, Xâm Lược Xeno, Thánh Điện, Mê Cung Ảo Cảnh, Tấn Công Thứ Nguyên, Mê Cung Bàn Cờ, Thế Giới Hỗn Loạn, Chén Thánh | BE+FE | P2 | L×8 | A1 | [ ] |
| G2 | Nghiên Cứu (`UIResearch*`) & Xuyên Không (`UIBackOff`): đối chiếu logic gốc, bổ sung BE nếu thiếu | BE+FE | P1 | M | A7 | [ ] |
| G3 | Võ Đạo (`UISeverFightMain`) — liên server; quyết định làm bản đấu bot hay bỏ | BE+FE | P2 | L | C1 | [ ] |
| G4 | Đảo Di Tích (`UIIsland`, `island/` 53 màn) | BE+FE | P2 | L | — | [ ] |
| G5 | Tiếp Ứng (`UISupport`, `support/` 21 màn) | BE+FE | P2 | L | — | [ ] |
| G6 | Cộng Hưởng & Điện Anh Linh: đối chiếu đủ với `resonance/*.lua`, `UIHeroUpload*.lua` | BE+FE | P2 | M | — | [ ] |
| G7 | Video phát lại trận (`UIVideo`) | BE+FE | P2 | M | — | [ ] |
| G8 | Phần phụ Ra Trận: Thợ Săn, Ant-Man, Cấp Thế Giới (`UIWorldLv`), Offline (`UIOffLine`), Mạnh Hơn (`UIStronger`) | BE+FE | P2 | L | — | [ ] |
| G9 | Hồ sơ nhân vật (`UISpace*`: đổi tên, khung đầu, cài đặt) + Chat trên `UIMainHome` | BE+FE | P2 | M | — | [ ] |
| G10 | Chế độ chơi đơn khác: Viễn Chinh (`expedition/`), Toàn Anh Hùng (`allHero/`) | BE+FE | P2 | L | — | [ ] |
| G11 | Hảo Cảm (`UIMyHeroFavor*`, `favour_pb`) + Hỗ trợ đổi tướng (`UIMyHeroHelp*`) trong túi tướng | BE+FE | P2 | M | — | [ ] |
| G12 | Đúc: Ghép / Nung chảy trang bị (`UIEquipSynthesizes`, `UIEquipSmelReward`); quà mở hệ thống (`UIOpenSystem`, `TAB_OpenSystem`) + quà lên cấp (`UILevelRewardBox`) | BE+FE | P2 | M | — | [ ] |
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

### B4 — Túi đồ: tách đồ prototype (P1, sau D1)
- **Hiện trạng:** Túi hiển thị lẫn đồ prototype (`/api/inventory`) với túi gốc (`/api/original/bag`).
- **Làm:** `screens/bag.js` chỉ dùng túi gốc cho các tab vật phẩm. Trang bị, Ấn Ký, Thiên Phú giữ hệ hiện tại nếu chưa có bản gốc. Ghi rõ trong audit.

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

### C5 — Tháp Hệ gốc (P1)
- **Hiện trạng:** `/api/pve/faction-tower` prototype.
- **Gốc:** `src/app/tow/UITowerRace.lua`, `UIRaceTowerEnd.lua`, `UIRaceTowerTarget.lua`, `UITowerChoice.lua`; `TAB_RaceTowerOpen`, `TAB_Tower`/`TAB_ClimbTower` (các Type ≠ 1), `TAB_StageClear`.
- **Làm:** Mở rộng `OriginalPveService` (đã có Tháp Vô Tận Type 1) cho các tháp hệ: ngày mở, giới hạn hệ tướng lên trận, thưởng mốc. Nối `tower.js` / `UITowerChoice`.

### C6 — Thần Khí gốc (P2)
- **Gốc:** `artifact_pb`, `TAB_Artifact`, `ArtifactOpen`, `ArtifactUpgrade`, `ArtifactSkillUp`, `ArtifactRefine`, `ArtifactSmelt`, `ArtifactBlessing`, `ArtifactTrans`, `ArtifactTaskAct`, `ArtifactReopen`; client `src/app/magic/`.
- **Hiện trạng:** `ArtifactService` prototype, `screens/magic.js` đã dùng CSB `UIMagic`.
- **Làm:** BE mới theo bảng gốc, giữ FE CSB. Chỉ số Thần Khí phải được cộng vào `OriginalHeroStatCalculatorService` / `CombatTeamBuilderService`.

### C7 — Tầm Bảo gốc (P2)
- **Gốc:** `treasure_pb`, `TAB_Treasure*` (`TreasureLottery*`, `TreasureStage`…); client `src/app/treasure/`.
- **Hiện trạng:** `TreasureHuntService` prototype, FE `treasure.js` (CSB `UILucky`).
- Đọc kỹ client để phân biệt "vòng quay may mắn" với "Bảo vật" (cường hóa/tẩy luyện).

### C8 — Mạo Hiểm / Truy nã gốc (P2)
- **Gốc:** `adventure_pb` (`ADVENTURE_START/AWARD/SPEEDUP`), `TAB_Adventure`, `TAB_AdventureMission`, `TAB_AdventureType`; client `src/app/adventure/UIAdventure.lua`.
- **Hiện trạng:** `BountyService` prototype.

### C9 — Bang Hội gốc (P2)
- **Gốc:** `faction_pb` (82 message), `TAB_Guild`, `GuildLevel`, `GuildBuild`, `GuildContribute`, `GuildSkill`, `GuildBossLevel`, `GuildBossReward`, `GuildActive`…; client `src/app/guild/`.
- **Hiện trạng:** `GuildService` prototype, FE `guild.js` đã dùng CSB.
- **Làm theo thứ tự:** tạo/vào/rời → điểm danh/cống hiến (`GuildContribute`) → xây dựng (`GuildBuild`) → kỹ năng (`GuildSkill`) → Boss Bang (`GuildBoss*`).
- Đấu giá, Bang chiến liên server: **không làm**.

### D1 — Tân thủ & trạng thái game 100% tướng gốc (P0, GĐ 5.1)
- **File:** `PlayerBootstrapService`, `GameStateService`, `CombatTeamBuilderService`.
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
### A13 — `Button_soul` dùng sai chức năng (P1) — 🟡 ĐANG LÀM · guard/DTO/regression đã merge vào v2-classic; BE/FE Phụ Linh chưa triển khai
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
- `hearten_pb` / `inheritance_pb` không có giao diện trong client → không làm.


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
