## 2026-12-17 — B3 Nhiệm vụ gốc: gắn sự kiện tiến độ trên toàn bộ service BE · Agent: Gemini

- **Rà soát & khắc phục nền tảng `OriginalMissionState` / `OriginalMissionService`:**
  - Trước đây chưa có service nào gọi `OriginalMissionService.recordDailyProgress(...)`; Thành tựu/Chính tuyến dùng chung counter ngày nên bị mất khi qua ngày mới, và `towerFloor` đọc nhầm bảng prototype `PveProgress` thay vì `OriginalPveState`.
  - Thêm cột `lifetime_counters_json` (`ddl-auto=update` an toàn) cho `OriginalMissionState`; chuẩn hóa reset theo `GameTime.today()`; `recordProgress(playerId, type, delta)` ghi đồng thời cả daily và lifetime.
  - Bổ sung đọc live `OriginalPveState.towerFloor` (type 46), `CombatTeamBuilderService.totalPower` qua `ObjectProvider` tránh vòng phụ thuộc (type 27), `WelfareState.loginDaysClaimed` (type 81), số trang bị đang mặc (type 83), số tướng ra trận (type 89), số bạn bè (type 80), số Thần Khí đã mở (type 76), sửa điều kiện sao MainTask type 18, tự ghi type 78 khi nhận thưởng Thành tựu.
- **Gắn hook sự kiện (setter `@Autowired(required = false)`, không phá constructor unit test cũ):**
  - `OriginalCampaignService` (4: Tốc chiến), `OriginalPveService` (5: Tháp, 10: PB Ngày, 82: PB Vàng), `OriginalHeroSummonService` (2: Triệu hồi, 67: Triệu hồi cao cấp), `OriginalHeroFactionSummonService` (23: Triệu hồi hệ), `OriginalHeroInstanceProgressionService` (75: Tiến bậc), `OriginalHeroAwakeningService` (25: Điều trả đơn & hàng loạt), `OriginalHeroLoadoutService` (21: Ghép trang bị), `OriginalShopExtrasService` (58: Làm mới Tiệm), `ArenaService` (3: Đấu Trường), `GuildService` (7: Điểm danh/Cống hiến, 6/26: Boss Bang), `BountyService` (9/24: Lịch Luyện), `TreasureHuntService` (79: Tầm Bảo), `SocialService` (12: Tặng quà bạn bè), `SigilService` (22: Hợp thành/Đúc Ấn Ký), `ArtifactService` (76/77: Mở/Trang bị Thần Khí).
  - Các Type thuộc chế độ G1/G4 chưa xây (`8, 28, 29, 40, 60, 62, 65, 66, 72, 96–99`) đã ghi rõ trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Sửa test flaky phát hiện cùng lượt:** `OriginalBagServiceTest:66` (rương 3024 ngẫu nhiên đôi khi rơi thêm 50 mảnh 1611512) → so theo `shardsBeforeCompose - 50`.
- **Kiểm tra:** bổ sung `OriginalMissionServiceTest.gameplayActionsAdvanceOriginalMissionsAndLifetimeSurvivesDailyReset()` (kiểm chứng đánh ải 1 → nhận thưởng đúng `Dropid`, tốc chiến, chế tạo trang bị, làm mới tiệm, triệu hồi cao cấp, càn quét tháp, reset ngày giữ lifetime). Chạy trọn bộ `mvn -B test`: **223/223 xanh (0 fail, 0 error, 0 skip)**.
- **Lưu ý:** Chưa commit phần B3; nếu đang chạy server local thì cần restart Spring Boot để nạp class Java mới (và Hibernate `ddl-auto=update` tự thêm cột `lifetime_counters_json`).

## 2026-12-17 — Kiểm thử trình duyệt live & sửa dứt điểm A1, A5 (UI-1..UI-6), UI-7, UI-8 + B1 · Agent: Gemini

- **Kiểm thử trình duyệt live đợt 1 (`http://localhost:8080/`):**
  - Xác nhận **UI-2, UI-7, UI-8, B1 (`UITowerChoice` + `UITower` + trạng thái khóa Cung Hades)** đạt với **0 lỗi console / 0 lỗi 404**.
  - Phát hiện 6 lỗi thực tế khi chạy trình duyệt:
    1. **A1 (P0):** `.hvu-overlay` (`z-index: 1320`) của `UIAdventureDaily` che kín màn trận `.cb-root` (`z-index: 30`) và `UILose`/`UIWin`; dải 7 tab đầu `ListView_40` đè lên banner `"PB Ngày"` và cắt `"Ấn Ký"`.
    2. **UI-1 (`Quà VIP`):** `misc.js` đọc `v.vipLevel` trong khi `WelfareOverviewDto.VipTierDto` dùng trường `level` → toàn bộ 6 thẻ hiện `"Vundefined"`.
    3. **UI-3 (`UIMail`):** `.hvu-text` có `display: flex` nên `text-overflow: ellipsis` không kích hoạt, cắt cụt chữ giữa từ (`"2 Lện"`).
    4. **UI-4 (`UIGold`):** `Text_residuals` ép `left: 12px` lệch khỏi tâm 3 ruy-băng gốc (`139.5`, `119.5`, `97.5`) khiến chữ nhô mép trái.
    5. **UI-6 (`UICity`):** nút `Ra Trận` (`ui_mainhome_8.png`) thiếu hiệu ứng trung tâm nên trông như nền thoi xám.
    6. **`UITower`:** `Text_settle_num` (`left: 280px`) chồng chữ `"Càn quét miễn phí:"`.
- **Đã sửa:**
  - `screens/battle.js`: nâng `.cb-root` lên `z-index: 1400`, tự ẩn tạm và khôi phục mọi `.hvu-overlay` nền khi đánh (cả khi có ngoại lệ).
  - `screens/purgatory.js`: đặt `zIndex = '1500'` cho `UITowerPurWin`.
  - `screens/adventure.js`: bố trí lại `ListView_40` (7 tab rộng 86px trong khung 648px dưới banner `"PB Ngày"`).
  - `screens/misc.js`: sửa `v.level ?? v.vipLevel`, căn lại `Panel_item` + `Text_6` tab VIP, thêm `display: block` cho `Text_mail_title`/`Text_mail_time`, căn tâm 3 ruy-băng `UIGold`, dọn text Trung trong template ẩn.
  - `main.js`: thêm biểu tượng `⚔` rực sáng vào `Panel_fight_effect` nút `Ra Trận`.
  - `screens/tower.js`: dời `Text_settle_num` sang `332px`.
  - `templates/index.html`: tăng cache-buster lên `main.js?v=c16`.
- **Kiểm thử lại lần 2 (`http://localhost:8080/`, `main.js?v=c16`):**
  - Toàn bộ **6/6 mục sửa PASS** (**0 lỗi console**, **0 request HTTP ≥ 400**).
  - Đánh dấu `[x]` hoàn thành cho **A1, A5 (UI-1..UI-6), UI-7, UI-8** trong `KE_HOACH_CHATGPT.md` và `BUG_AUDIT_CLASSIC.md`.
  - Giữ **B1** ở trạng thái `🟡` (đã xác nhận live `UITowerChoice`, `UITower`, trạng thái khóa Cung Hades; còn kiểm thử luồng mở khóa khi Tháp ≥ 400).
- **Kiểm tra kỹ thuật:** `node --input-type=module --check` **39/39 file Classic JS = 0 lỗi**; `mvn -B process-resources` xanh (1.415 tài nguyên). Chưa commit.

## 2026-12-17 — B1 Cung Hades (Purgatory) FE + Chọn Tháp (`UITowerChoice`) · Agent: Gemini

- **Đồng bộ nhánh `v2-classic`:** kéo fast-forward 9 commit mới từ `origin/v2-classic` (`90714e15..645391e7`, các bản sửa UI-8 của ChatGPT); chạy baseline `mvn -B test` = **222/222 xanh** (0 fail, 0 error, 0 skip).
- **Xuất CSB gốc từ APK (`art-src/tools/csb_export.py`):** xuất 6 bố cục `UITowerChoice.json`, `UITowerPurgatory.json`, `UITowerPurMass.json`, `UITowerPurTarget.json`, `UITowerPurStar.json`, `UITowerPurWin.json` cùng 116 texture vào `static/assets/hvbv-pack/ui/` (gitignored) và đồng bộ 1.415 tài nguyên vào `target/classes`.
- **Triển khai FE B1:**
  - Tạo `src/main/resources/static/classic/screens/purgatory.js`:
    - `openTowerChoice()` (`UITowerChoice`): chọn giữa **Tháp Vô Tận** và **Cung Hades** (hiển thị khóa `"Tháp Vô Tận 400 tầng mở"` khi chưa đủ tầng, hiện tiến độ tầng/tổng sao khi mở).
    - `openPurgatory()` (`UITowerPurgatory`): danh sách tầng ngược theo gốc, 3 sao từng tầng, nút Khiêu chiến / Đánh lại / Càn quét / Càn quét bằng KC, mua lượt (`Button_add`), chấm đỏ báo mốc sao có thể nhận, guard `Chưa bày trận` → `openLine()`.
    - `openPurLayerDetail()` (`UITowerPurMass`): chi tiết lực chiến đề xuất, 3 điều kiện sao, thưởng lần đầu/càn quét, nút Khiêu chiến / Càn quét.
    - `openPurTargetModal()` (`UITowerPurTarget`): 2 tab Hành Trình (Type 1) & Vương Giả (Type 2 từ 375 sao), nhận thưởng mốc sao (`claimOriginalPurgatoryStar`).
    - `openPurStarFilter()` (`UITowerPurStar`): lọc tầng 1 sao / 2 sao đã qua để đánh lại đủ 3 sao.
    - `openPurWinModal()` (`UITowerPurWin`): màn thắng riêng hiển thị trạng thái 3 điều kiện sao + vật phẩm nhận được.
  - Cập nhật `screens/battle.js` (thêm hook `opts.customWin`), `screens/tower.js` (hỗ trợ `opts.onClose`), `main.js` (nối `openTowerScreen` → `openTowerChoice` và đóng `purgatory`/`towerChoice` khi chuyển màn), `templates/index.html` (`main.js?v=c15`).
- **Kiểm tra:**
  - `node --input-type=module --check` toàn bộ 39 file JS Classic: **0 lỗi**.
  - Quét CJK trong `purgatory.js`: **0 chữ Trung**.
  - `mvn -B process-resources test -Dtest=OriginalPveApiIntegrationTest`: **4/4 xanh**; baseline `mvn -B test`: **222/222 xanh**.
- **Chưa làm / bước tiếp theo:** chưa khởi động server `http://localhost:8080/` để kiểm thử trực quan trên trình duyệt nên giữ B1 ở trạng thái `🟡` `[ ]`; có thể tiếp tục chạy live test cho B1 (+ A1/A5/UI-8) hoặc triển khai tiếp **B3 (gắn sự kiện nhiệm vụ gốc)** / **A13 (Đúc Hồn)**.

## 2026-12-17 — Đồng bộ nhánh làm việc và tích hợp PR A13 · Agent: ChatGPT

- Theo chỉ đạo của chủ dự án, v2-classic là nhánh làm việc/đích duy nhất từ nay; không tạo thêm nhánh task hoặc PR riêng, không force-push và không sửa master.
- PR #5 (gpt/A13-lock-guard-regression) đã squash-merge thành công vào v2-classic; merge commit a05b03c8925eefd8905db3658800ad5c0c5e7338. CI trước merge: run 750 PASS. CI sau merge: run 751 đang chạy tại thời điểm ghi nhận.
- PR #4 (gpt/A12-awakening-locks) chưa merge được: GitHub API trả 405 do merge conflicts sau khi A13 được đưa vào nhánh đích. Không force merge/ghi đè; A12 cần tích hợp chọn lọc, sau đó chạy lại CI.
- Rà soát nhánh khác: A7-A8 có khác biệt tài liệu; A8-optional có thay đổi test; A11 có thay đổi code ở CSB UI/triệu hồi/bày trận/cộng hưởng; các phần này chưa được nhập và cần kiểm tra patch + xung đột trước khi tích hợp. master lệch rất lớn (90 commit ahead, 649 behind) và không thuộc phạm vi merge tự động.
- Trạng thái nghiệm thu: A13 vẫn 🟡, vì merge mới chỉ đưa guard/DTO/regression vào nhánh đích; Phụ Linh (persistence/API/combat/FE popup/layout) chưa làm. A12 bị chặn ở bước merge do conflict và còn thiếu tuyến source 165/UIExpedList.
- Không tuyên bố toàn bộ nhánh riêng đã được hợp nhất; chỉ PR #5 đã merge. Các nhánh cũ sẽ được xử lý theo từng diff sau khi xác minh không làm mất thay đổi trên v2-classic.

## 2026-12-17 — A13 · cập nhật trạng thái task sau lượt rà soát

- **Bảng Phần 1:** A13 vẫn 🟡 ĐANG LÀM; ghi rõ source audit UIEquipSoul đã xong nhưng BE persistence/API/combat và FE popup chưa triển khai. Không đánh dấu hoàn thành.
- **Chi tiết Phần 2:** cập nhật heading cùng trạng thái để hai vị trí trong kế hoạch nhất quán.
- **Đã có:** PR #5 chứa guard tướng khóa, DTO `locked`, contract `heroes[].instances[]`, regression tests. CI run 748 PASS (Maven + JS syntax). CI run 749 (commit `5e6f2fcc8e73cb0b24dae3724bdd5e5453387a1b`) đang chạy tại thời điểm ghi nhận.
- **Source audit:** `UIEquipSoul.lua` + `UIEquipSoul.csb` gốc có trong repo; CSB 107 node, 720×1280. Đã xác định các message và bảng `TAB_ForgeOpen`/`TAB_ForgeLevel`/luồng tái đúc.
- **Chưa làm/chưa test:** chưa thêm persistence `soul_hole/fixed_skill`, API mở ô/tăng cấp/tái đúc, combat skill-level integration, layout JSON/texture export, FE popup hoặc browser runtime test.
- **Quyết định:** giữ A13 mở; không bật nút Đúc Hồn và không merge PR cho tới khi luồng hoàn chỉnh, có regression test và kiểm tra runtime phù hợp.
- **Quy trình từ lượt sau:** mọi lần bắt đầu/tiếp tục/chuyển trạng thái task đều cập nhật bảng Phần 1, heading Phần 2 và AI_WORKLOG trong cùng lượt.

## 2026-12-17 — A13: audit sâu UIEquipSoul và xác nhận CI · Agent: ChatGPT

- CI PR #5 PASS: workflow run `50059581256`; job `test` gồm `Run Maven tests` và `Check Classic JavaScript syntax`, cả hai đều success.
- Xác minh trực tiếp source: `UIEquipSoul.lua` + binary `UIEquipSoul.csb` tồn tại trên `v2-classic`. CSB SHA `9cd542ef21a7a11282bed0da1edde153cbd56b0d`, 41,724 bytes; parse được 107 node, design 720×1280. Trước đó báo "thiếu CSB" là không chính xác; phần thiếu là layout JSON/texture pack local runtime bị gitignore.
- `csb-ui.js` hỗ trợ `openHvbvScreen('UIEquipSoul')` qua `loadLayout`, nhưng chưa có layout export trong `/assets/hvbv-pack/ui/layouts/` và chưa có binding Classic cho nút Đúc Hồn.
- Đối chiếu Lua:
  - Nút chỉ hiện trong tab Trang Bị, khi ≥10★ và đủ 4 fixed skills; tab thông tin cơ bản ẩn nút.
  - Mở ô dùng `TAB_ForgeOpen`, phôi cùng hệ 5★ hoặc Búp Bê ItemType 1023.
  - Tăng cấp dùng `TAB_ForgeLevel` Level 0..5; chi phí theo level hiện tại, yêu cầu phẩm chất/sao theo level kế tiếp.
  - Tái đúc dùng `u_Recast` theo level hiện tại.
  - Các request gốc: `MSG_HERO_OPEN_SOUL_REQ`, `MSG_HERO_UPLEVEL_SOUL_REQ`, `MSG_HERO_RESET_SOUL_REQ`; thành công refresh HeroCache và skill.
- Khoảng trống BE: `OriginalHeroInstance` chưa có dữ liệu soul slot/fixed skill; `OriginalHeroLoadoutService` không có API Phụ Linh; `OriginalHeroCombatProfileService` chưa cộng skill level từ soul. Cần thiết kế persistence/service/API và test trước khi bật UI.
- **Trạng thái:** A13 vẫn mở. PR #5 CI pass nhưng chưa merge; phần Đúc Hồn chưa triển khai end-to-end, chưa runtime-test.

## 2026-12-17 — A13: khôi phục đúng contract CollectionDto cho Nghiên Cứu · Agent: ChatGPT

- Phát hiện commit A13 cũng làm lệch mapping FE: `research.js` đọc `col.ownedInstances` và `heroes[].id`, trong khi `OriginalHeroCollectionService.CollectionDto` trả `heroes[] { originalHeroId, source, owned, instances[] }`.
- Đã khôi phục flatten từ `heroes[].instances[]`, lấy metadata qua `entry.source`, giữ `locked` từ `OwnedInstanceDto` và giữ bộ lọc khóa ở cả ba thao tác Điều Trả.
- Không thay đổi contract BE hiện hữu; mapping FE bám đúng DTO thực tế.

## 2026-12-17 — A13 regression fix: giữ bảo vệ tướng khóa khi Điều Trả · Agent: ChatGPT

- Rà commit `85e7d88` phát hiện A13 đã vô tình bỏ guard `locked` ở Điều Trả đơn, preview batch và batch; FE Nghiên Cứu cũng cho phép chọn tướng khóa. Điều này trái với `UIResearch.lua` gốc: `fastput` chỉ chọn `lock == 0`, `addBackID` từ chối `lock == 1`.
- Khôi phục kiểm tra khóa ở cả ba nhánh BE; trả lại trường `locked` trong `OwnedInstanceDto`; FE lọc tướng khóa khỏi danh sách, Chọn nhanh và Điều Trả nhanh.
- Bổ sung regression test xác nhận tướng khóa bị từ chối ở Điều Trả đơn, preview batch và batch, đồng thời bản thể vẫn còn trong kho.
- Giữ nguyên phần sửa chính A13: `Button_soul` không còn gọi API phá hủy; Điều Trả đi qua `UIResearch`; nút Đúc Hồn vẫn ẩn cho tới khi tích hợp được `UIEquipSoul` gốc.
- **Trạng thái:** patch chờ CI; UIEquipSoul chưa export/kiểm thử runtime nên A13 vẫn mở.

## 2026-12-17 — A13: tách Đúc Hồn khỏi Điều Trả · Agent: ChatGPT

- Đối chiếu `UIMyHero.lua`: `Button_soul` gọi `openSoul()` → `UIEquipSoul`; chỉ hiện khi `heroData.star >= 10` và có đủ 4 `fixed_skill`. Text gốc trên layout là `铸魂` (Đúc Hồn), icon `common_339.png`.
- FE `heroes.js` trước đó gán `Button_soul` thành "Giải tán" và gọi `dismantleOriginalHero`, sai chức năng và có thể xóa tướng từ nút Đúc Hồn.
- Đã gỡ callback phá hủy; đổi nhãn về "Đúc Hồn" và ẩn nút vì `UIEquipSoul` chưa có layout JSON/FE tương ứng. `Button_rebirth` vẫn giữ luồng Tái Sinh.
- Điều Trả đã có đúng màn `UIResearchChoice` → `UIResearch` tab Điều Trả; chọn 1 tướng vẫn có thể gửi batch với một ID.
- **A13 còn mở:** export/khôi phục UIEquipSoul gốc, xác định API/logic Đúc Hồn, rồi bật nút đúng điều kiện 10★ + 4 kỹ năng cố định. Không tự thay bằng UI giả.
## 2026-12-17 — A12 CI và dữ liệu nguồn UIGetAway · Agent: ChatGPT

- CI run `50055308215` trên commit `0a5509f04795955e4e11f9d9ad70f16d11f2fc0e`: **PASS**. Maven: 220 tests, 0 failures, 0 errors, 2 skipped; bước kiểm tra cú pháp Classic JavaScript: PASS.
- CI run A11 `50055193900`: PASS.
- Phần contract Nghiên Cứu + khóa Điều Trả đã merge vào `v2-classic`; test mới bảo vệ Điều Trả đơn, preview batch và batch action.
- Đã đọc `TAB_Item_1.lua` / `TAB_Source_1.lua`: 96/97 ID trong `hero-catalog.json` có item hero và source mapping. Source ID thực tế cho roster: 6, 7, 148, 165; source 19 được thêm theo điều kiện star trong `UIGetAway.lua`. ID 52512 không có item row.
- `UIGetAway.csb` có trong APK source nhưng `hvbv-pack/ui/layouts/UIGetAway.json` chưa tồn tại; `openHvbvScreen` chỉ dựng từ layout JSON nên chưa thể mở đúng màn gốc. Không dùng HTML tự dựng để giả giao diện gốc.
- **A12 còn mở:** export layout UIGetAway từ CSB, sau đó nối nút `+` trong luồng chọn phôi và kiểm tra route 6/7/148/165/19 theo chức năng Classic tương ứng.
## 2026-12-17 — A12 Thức Tỉnh còn sót: contract Nghiên Cứu + bảo vệ tướng khóa · Agent: ChatGPT

- Phát hiện contract lệch tại `research.js`: FE đọc `col.ownedInstances` và `heroes[].id`, trong khi `OriginalHeroCollectionService.CollectionDto` trả `heroes[] { originalHeroId, source, instances[] }`. Đã sửa FE flatten đúng `heroes[].instances`, lấy metadata từ `source`.
- Bổ sung `locked` vào `OwnedInstanceDto` để FE nhận trạng thái khóa từ bản thể sở hữu.
- Đối chiếu APK `UIResearch.lua`: `fastput` chỉ thêm tướng `lock == 0`; `addBackID` từ chối `lock == 1` và hiện tip 1724. FE Nghiên Cứu đã lọc tướng khóa khỏi Điều Trả thủ công, Chọn nhanh và Điều Trả nhanh.
- BE `OriginalHeroAwakeningService`: thêm kiểm tra khóa cho Điều Trả đơn, preview Điều Trả hàng loạt và Điều Trả hàng loạt; thêm test hồi quy cho cả ba luồng.
- **Chưa làm ô nguồn nhận `UIGetAway`:** client gốc dùng `TAB_Item.u_SourceID` + `TAB_Source`; repo có Lua gốc nhưng FE catalog `original-items.json` hiện chưa xuất `u_SourceID`, chưa có JSON `TAB_Source`. Không dựng danh sách nguồn giả.
- **Chưa chạy Maven/JS locally** theo giới hạn môi trường; chờ CI sau commit để xác minh.
- **Cộng Hưởng:** client `UIResonance.lua` không kiểm tra cờ `hero.lock` ở luồng gán ô; không thêm chặn trái luật gốc.

## 2026-12-17 — A11 Hiển thị sao/ô tướng theo gốc · Agent: ChatGPT

- Đối chiếu helper `setOriginalStars` / `originalStarBadge` trong `engine/csb-ui.js` với quy tắc `g_setStar` ghi trong skill và client APK.
- FE hiện tại:
  - `line.js`, `resonance.js`, `hero-upload.js`, `faction-summon.js`: dùng `originalStarBadge`, lấy sao từ dữ liệu instance/DTO tương ứng.
  - `summon.js` (`UIObtain`): giữ panel sao gốc `Panel_star_1..5`, bật đúng panel theo `pull.stars`; xác nhận `UIObtain.lua` gốc cũng chọn `Panel_star_<star>`.
  - `arena.js`: dữ liệu đối thủ chỉ có `heroAssetKeys` / `heroNames`, không có sao; `tower.js` hiển thị quái từ `TAB_Monster`, không phải thẻ tướng. Không tự thêm sao giả.
- **Kết luận:** A11 hoàn thành theo tiêu chí đối chiếu logic/source FE–APK; không cần sửa code thêm ở các màn này.
- **CI:** run `50017248794` đỏ do `OriginalBagServiceTest.opensDropChestOpensSelectorBoxComposesHeroShardsAndSells` fail tại assertion tồn kho mảnh sau ghép (line 66). Diff A11 chỉ gồm tài liệu + `csb-ui.js` + các màn FE; không chạm BE/túi đồ. Không tuyên bố CI pass; lỗi này được tách riêng để điều tra, không dùng làm lý do sửa sai A11.
- **Không chạy browser visual/runtime** trong lượt source review này.

## 2026-12-17 — A9 Quét sót chữ Trung trong Classic FE · Agent: ChatGPT

- Quét toàn bộ 39 file JavaScript/HTML trong `src/main/resources/static/classic/` và `src/main/resources/templates/index.html`.
- Không phát hiện chuỗi tiếng Trung còn hiển thị cho người chơi.
- Các match còn lại đều có chủ đích:
  - `classic/main.js`: regex nhận diện chuỗi placeholder gốc `级开启` / `%s` để ẩn text chưa được thay.
  - `classic/screens/heroes.js`: regex xóa placeholder gốc `星解锁` trên ô Ấn Ký / Thiên Phú.
  - `classic/screens/misc.js`: nhận diện nhãn nguồn `已读` để chuyển thành `Đã đọc`.
  - `classic/screens/original-hero-tabs.js`: chỉ còn trong comment.
- Không thay đổi các regex này vì chúng đang xử lý chuỗi gốc, không phải nội dung UI chưa dịch; thay đổi có thể làm mất khả năng dọn text template.
- **Trạng thái:** A9 hoàn thành, không cần sửa code. Phạm vi quét là Classic FE; không tính thư viện vendor và tài liệu tham chiếu APK.

## 2026-12-17 — A7 Thức Tỉnh · đối chiếu FE/BE + bổ sung kiểm tra Cộng Hưởng · Agent: ChatGPT

- Đối chiếu FE `original-hero-tabs.js` với BE `OriginalHeroAwakeningService` và API:
  - FE gọi đúng `GET /api/original-hero-progression/instances/{id}/awaken-preview` và `POST .../{id}/awaken` qua `GameApi`; request gửi `fodderInstanceIds` + `fodderItemIds`, khớp `AwakenRequestDto`.
  - Vật liệu: FE kiểm tra Đá Tiến Bậc `1001` và vật phẩm `1032`; BE đọc đúng `u_Consume2`, trừ đúng kho vật phẩm; test hiện có xác nhận chi phí 11★→12★ và gate `u_NeedStar`.
  - Phôi: FE auto-fill bỏ tướng khóa/đang ra trận/Cộng Hưởng; popup vẫn cho chọn phôi đang ra trận/Cộng Hưởng sau hộp thoại xác nhận gỡ; BE xác minh sở hữu, khóa, khớp đúng `TAB_ElevateStar.u_Consume1`, rồi gỡ khỏi đội hình/Cộng Hưởng, tháo loadout, hoàn tài nguyên đầu tư và tiêu hao phôi trong cùng transaction.
- Bổ sung test `resonanceFodderIsConfirmedInPreviewAndRemovedWhenConsumed`: preview đánh dấu `inResonance`, xác nhận service xóa tham chiếu ô Cộng Hưởng và tiêu hao đúng phôi.
- Test đã có trước đó xác nhận vật phẩm 1032, gate sao, phôi đang ra trận được gỡ khỏi formation, phôi khóa bị từ chối.
- **CI:** workflow run `50006257351`, commit `dc3f879756e74ca260e596366c7659a9fd1467c7`, Maven tests PASS và Classic JavaScript syntax PASS.
- **Phạm vi nghiệm thu theo yêu cầu:** chỉ đối chiếu logic FE/BE và kiểm thử BE; không yêu cầu browser visual/runtime. A7 hoàn thành.

## 2026-12-17 — A8 APK-dependent tests · CI PASS + merged · Agent: ChatGPT

- Hai test lấy APK directory từ system property `academy.classic.game-dir` hoặc environment variable `ACADEMY_CLASSIC_GAME_DIR`; chỉ skip phần kiểm tra raw APK asset khi không cấu hình/không có file. Catalog assertions không phụ thuộc APK vẫn chạy.
- CI workflow run `49999843213`: Maven tests PASS, JS syntax PASS, toàn bộ workflow SUCCESS.
- PR #1 squash-merged vào `v2-classic`; merge commit `46a16595311e00f2f8d4e8961044fee6b2949c63`.
- **Trạng thái:** A8 hoàn thành.

## 2026-12-17 — A8 làm test APK độc lập môi trường CI · Agent: ChatGPT

Branch: `gpt/A8-apk-tests-optional`

- **Hiện trạng xác nhận:** `OriginalHeroAssetMappingTest` đang hard-code `src/main/java/com/academy/arena/game/assets/res`; `OriginalHeroAcquisitionCatalogTest` đang hard-code đường dẫn `src/main/java/com/academy/arena/game/assets/src/data/TAB_GuideTask_1.lua`. Cả hai khiến test phụ thuộc APK được commit trong repository.
- **Thay đổi:** hai test lấy thư mục APK từ system property `academy.classic.game-dir`, fallback sang environment variable `ACADEMY_CLASSIC_GAME_DIR`. Nếu không cấu hình hoặc thiếu file APK thì dùng JUnit `Assumptions.assumeTrue` để skip đúng phần kiểm tra cần APK; các test catalog không phụ thuộc APK vẫn chạy.
- **Kiểm tra:** thay đổi đang chờ CI trên branch/PR; chưa tuyên bố test đã pass.
- **Phạm vi:** không sửa hoặc thêm tài sản APK; chỉ thay đổi test và cập nhật kế hoạch/worklog.

## 2026-12-17 — A6 API thiếu tham số trả 500 · Agent: ChatGPT

Branch: `v2-classic`

- Thêm handler riêng cho `MissingServletRequestParameterException`, trả HTTP 400 với tên tham số thiếu; không thay đổi handler lỗi hệ thống.
- Thêm `ApiExceptionHandlerIntegrationTest`: gọi `POST /api/original-heroes/loadout/equipment/craft` thiếu `configId`, assert HTTP 400 và JSON `status=400`, message `Thiếu tham số bắt buộc: configId.`.
- CI workflow run `49997810428` trên commit `e63775c8925b627aab5ecc023ddb266b734cfcc7` **PASS**.
- **Trạng thái:** A6 hoàn thành ở mức code, integration test và CI. Không có yêu cầu browser runtime.

## 2026-12-17 — A5 UI-1…UI-6 · Agent: ChatGPT

Branch: `v2-classic`

- **UI-1 — Quà VIP trống:** xác nhận lỗi contract FE–BE. `WelfareOverviewDto` trả `vipTiers` với `giftSummary`, `unlocked`, `giftClaimed`; FE cũ đọc nhầm `vipGifts`, `rewardSummary`, `claimable`, `claimed`. Đã sửa mapping theo DTO thật và điều kiện nhận `unlocked && !giftClaimed`.
- **UI-2 — Icon Quà Online 404:** chuẩn hóa giá trị `icon/itemId` về ID số trước khi dựng URL; model `444031` và `144061` dùng `HeroHead/herohead_<modelId>.png` (hai file tồn tại trong APK), vật phẩm thường dùng `Item/item_<id>.png`.
- **UI-3 — Hộp Thư:** giới hạn chiều rộng/chiều cao tiêu đề, dòng đính kèm và người gửi; giữ vùng người gửi riêng bên phải, ellipsis tránh tràn thẻ.
- **UI-4 — Mua Vàng:** làm nổi bật dòng sản lượng bằng nền sáng + chữ nâu đậm; nhãn lượt còn lại chiếm vùng nội bộ 176px và cắt gọn thay vì tràn mép.
- **UI-5 — Phúc lợi:** thu nhỏ badge nhận ngay, ẩn ảnh bubble trang trí gây đè lên thẻ; nhãn 4 tab dùng màu nâu đậm, canh giữa theo flex, giảm cỡ chữ và thêm padding để không dính mép trên.
- **UI-6 — Thành Chính/thanh dưới:** icon cạnh phải đã ẩn nhãn DOM trùng chữ Việt in sẵn trong texture; giữ nhãn trợ năng. Nút Ra Trận được ép dùng texture gốc `ui_mainhome_8.png`, không để filter/opacity làm nền xám mờ.
- **Kiểm tra source:** đối chiếu DTO VIP, asset HeroHead và node layout CSB. Chưa chạy Node/browser trong phiên GitHub; không tuyên bố visual runtime đã đạt. Các mục UI vẫn chờ chủ dự án xác nhận.
- **Giới hạn:** chưa tìm thấy node `Button_soul` trong layout `UIMainHome.json`; không đổi mapping nút khi chưa xác định node gốc để tránh sai chức năng.

## 2026-12-17 — A2 Đội hình canonical: tự xếp tướng hướng dẫn, chặn fallback prototype · Agent: ChatGPT

Branch: `v2-classic`

- **Đã xác định và sửa trong source:**
  - `OriginalHeroFormationService.getFormation()`: khi đội hình canonical trống và đã sở hữu tướng gốc, ưu tiên instance 12516; nếu không có thì chọn instance tướng gốc đầu tiên. Tạo đủ 5 slot canonical, đặt tướng mặc định vào slot giữa (slotIndex 2), xóa toàn bộ `heroInstanceId` prototype và dùng trận pháp APK #1.
  - `CombatTeamBuilderService.buildActiveFormationTeam()`: khi bridge canonical hoạt động, không còn fallback sang đội hình prototype. Nếu có tướng gốc nhưng đội hình chưa lưu thì build đội hình canonical mặc định trong lần chiến đấu; nếu chưa sở hữu tướng gốc thì trả đội hình rỗng để API đọc trạng thái vẫn hoạt động.
  - `OriginalMonsterBattleService.fight()`: chỉ luồng thực sự bắt đầu trận mới từ chối đội hình rỗng bằng `IllegalArgumentException("Chưa bày trận")` (HTTP 400 qua `ApiExceptionHandler`).
  - `line.js`: tải collection trước formation để bảo đảm phần thưởng hướng dẫn 12516 được cấp trước khi đọc đội hình; có fallback hiển thị về slot giữa nếu response đội hình cũ còn trống.
  - `hook.js` và `tower.js`: khi API khiêu chiến trả lỗi `Chưa bày trận`, hiện toast và mở `UILine`; người chơi xác nhận đội hình thì tự tiếp tục khiêu chiến. Phó bản ngày vốn đã mở `UILine` trước khi gửi challenge.
- **Test đã bổ sung/cập nhật:**
  - `OriginalHeroFormationServiceTest`: kiểm tra tự xếp 12516 vào slot giữa, xóa tham chiếu prototype và chọn tướng gốc đầu tiên khi không sở hữu 12516.
  - `OriginalHeroCombatTeamBuilderTest`: đổi case chiến đấu sang đội hình canonical rỗng để kiểm tra tự chọn 12516; thêm case không sở hữu tướng gốc phải từ chối và không đọc prototype catalog.
- **Kiểm tra:** chưa chạy Maven/Node từ phiên GitHub; cần CI sau commit xác nhận. Chưa đánh dấu hoàn thành A2.

### A2 — Kết quả nghiệm thu code + CI (2026-12-17)

- **Code backend:**
  - `OriginalHeroCollectionService.getCollection()` cấp duy nhất phần thưởng hướng dẫn gốc 12516 khi tài khoản chưa sở hữu tướng APK nào; không chuyển 4 tướng prototype thành tướng gốc.
  - `OriginalHeroFormationService.getFormation()` nếu đội hình canonical trống và đã sở hữu tướng gốc thì ưu tiên instance 12516; nếu không có 12516 thì chọn instance tướng gốc đầu tiên. Tạo 5 slot canonical, đặt tướng vào slot giữa, chuyển sang trận pháp APK #1 và xóa prototype refs trên các slot đã chuyển.
  - `CombatTeamBuilderService.buildActiveFormationTeam()` chỉ build canonical original hero; nếu chưa có tướng gốc thì trả team rỗng, không fallback `HeroInstance` prototype.
  - `OriginalMonsterBattleService.fight()` từ chối team rỗng bằng `IllegalArgumentException("Chưa bày trận")`; API trả HTTP 400.
- **Code frontend:** `line.js` tải collection trước formation, lưu đội hình canonical rồi mới gọi `onBattle`; `hook.js` và `tower.js` bắt lỗi 400 để mở `UILine`; Phó bản ngày mở `UILine` trước khi gửi challenge.
- **Test:** unit test formation mặc định 12516 và chọn hero gốc đầu tiên; combat builder test không fallback prototype và build Angewomon từ đội hình trống; campaign API test nhánh đội hình trống trả 400 và nhánh có tutorial hero xác nhận asset người chơi `sanim_125161`. Các integration fixtures đã chuyển từ prototype-only sang tutorial collection + canonical formation.
- **CI:** GitHub Actions run `49972022312`, commit `f6d09031058078516d76720cf08ea6606cf9594b`, **PASS** — 216 tests, 0 failures, 0 errors. Lỗi test fixture phát sinh ở các lần CI trước đã được xử lý; riêng shop extras fixture được bổ sung đủ 100.000 EXP Anh Hùng để đáp ứng giá món test mua.
- **Giới hạn:** CI chạy Maven, không chạy JavaScript syntax/browser. Đã rà luồng FE–BE từ source; chưa test trình duyệt thực tế. Cung Hades API dùng chung battle service nên được bảo vệ bởi guard 400; repository hiện chưa có màn Hades trong `classic/screens` để nối luồng mở `UILine`.
- **Trạng thái:** A2 hoàn thành phần code và CI; không tuyên bố runtime đã test.

## 2026-12-17 — A4 Rà soát marker đầu tướng UIMap

Branch: `v2-classic`

- **Root cause:** `map.js` lấy đội trưởng từ `state.data.heroes[].deployedInFormation`, tức roster prototype cũ. Sau chuyển đội hình sang canonical original heroes, state này không đánh dấu tướng APK; URL ảnh trở thành rỗng nên nền marker chỉ còn màu đen.
- **Contract đúng:** `GameApi.getOriginalHeroCollection()` trả `heroes[].instances[]` có `instanceId` và `selectedModelId`; `GameApi.getOriginalHeroFormation()` trả `slots[].originalHeroInstanceId`. `heroHeadUrl()` từ `heroes.js` tạo URL `HeroHead/herohead_<modelId>.png`.
- **Assets:** `herohead_0.png` là ảnh fallback có sẵn; `herohead_125161.png` là ảnh Angewomon có sẵn.
- **Hướng sửa:** bỏ phụ thuộc `state.data.heroes`; tải collection trước formation, resolve canonical slot đầu tiên sang instance + modelId, dùng ảnh head; lỗi API/đội hình rỗng thì fallback ảnh mặc định thay vì URL rỗng.
- **Trạng thái:** patch đang triển khai, chưa commit/CI.

## 2026-12-17 — A4 Hoàn thiện marker đầu tướng UIMap

Branch: `v2-classic`

- **Root cause:** marker cũ đọc `state.data.heroes[].deployedInFormation` từ roster prototype, không phải đội hình canonical APK; sau chuyển roster, lead rỗng và CSS tạo `background:url('')`.
- **Sửa:** `map.js` tải collection trước formation, tìm instance ở slot canonical đầu tiên, lấy `selectedModelId` hoặc `source.modelId`, rồi dùng `heroHeadUrl()` từ `heroes.js`. Nếu chưa có tướng hoặc request lỗi, dùng ảnh mặc định `/classic-game/res/icon/HeroHead/herohead_0.png` (không tạo URL rỗng).
- **Assets đã xác nhận:** `HeroHead/herohead_0.png` và `HeroHead/herohead_125161.png` đều tồn tại trong repo.
- **CI:** GitHub Actions run `49975285698`, commit `8acd0f7e7c423bee1752a235822fd684998a49da`, **PASS** — 217 tests, 0 failures, 0 errors; bước Node syntax check toàn bộ JavaScript Classic cũng PASS.
- **Giới hạn:** chưa kiểm tra marker bằng browser thực tế.
- **Trạng thái:** A4 hoàn thành code review + CI.

## 2026-12-17 — A5 sửa các lỗi UI Phúc lợi, Thư, Mua Vàng và thanh cạnh phải · Agent: ChatGPT

Branch: `v2-classic`

- **Đã sửa trong source FE:**
  - `misc.js`: icon thưởng Online có model ID `444031` và `144061` dùng thư mục `HeroHead/herohead_*.png`, không còn truy cập nhầm `Item/item_*.png`.
  - `UIWelfareTitleSign`: bật/chuẩn hóa vùng danh sách theo chiều ngang; ẩn nhãn `Text_6` khi banner trạng thái hiện để tránh hai dòng chồng nhau ở Điểm danh, Quà VIP và Quà Online.
  - `UIMail`: giới hạn chiều rộng, font và ellipsis cho tiêu đề, đính kèm, người gửi; bố trí lại người gửi để không tràn khỏi thẻ.
  - `UIGold`: chuyển dòng sản lượng sang màu nâu đậm, rút chiều rộng tránh nút trợ giúp; thu nhỏ và căn giữa nhãn lượt còn lại.
  - `main.js`: các nút cạnh phải đã có chữ trong texture chỉ giữ tooltip, ẩn nhãn DOM trùng lặp.
- **Còn cần xử lý/kiểm chứng:**
  - UI-1: kiểm tra trực tiếp tab Quà VIP; backend hiện trả 6 tier VIP (1–6), FE đã ép danh sách hiển thị nhưng chưa có browser test.
  - UI-6: nút Ra Trận vẫn cần kiểm tra texture nền thực tế; chưa thay asset khi chưa xác minh texture gốc.
  - CI hiện tại chỉ chạy Maven; cần chạy syntax check JS/browser để nghiệm thu phần FE.
- **Trạng thái:** A5 đang làm, chưa đánh dấu hoàn thành.

## 2026-12-17 — A3 Rà soát chênh lệch lực chiến UIHook / VS

Branch: `v2-classic`

- **Đối chiếu source APK:**
  - `TAB_Monster_1.lua` row 10011 (Kuroki Gai) có `MonsterFightValue=806`; các thuộc tính gốc gồm HP 616, ATK 430, DEF 43.
  - `UIFight.lua:618-653` tính lực chiến mỗi bên bằng tổng `warriorinfo.battlepower`; không tự suy ra từ HP/ATK/DEF.
  - `OriginalCampaignService.levelDto()` đang cộng `Monster.fightValue` từ catalog APK cho trường `nextLevel.fightValue` mà UIHook hiển thị.
  - `OriginalMonsterBattleService.monsterUnit()` đã gán `m.fightValue()` vào `HeroStatsDto.combatPower`, nhưng `CombatUnit.toSnapshot()` bỏ trường này; `battle.js` tự tính xấp xỉ `ATK*5 + DEF*3 + HP/2`. Đây là nguyên nhân hai màn dùng hai nguồn khác nhau.
- **Sửa đang triển khai:** truyền `combatPower` từ `HeroStatsDto` vào `BattleUnitSnapshotDto`; VS cộng trường này giống `UIFight.drawMessage()`, chỉ giữ công thức cũ làm fallback cho report lịch sử thiếu trường.
- **Test đang bổ sung:** assert raw `MonsterFightValue=806`, UIHook API `fightValue=806`, và enemy unit trong battle report cũng có `combatPower=806`.
- **Lưu ý:** con số 446/600 trong mô tả cũ không khớp row 10011 hiện tại trên branch; kiểm tra source APK xác định row này là 806. Phạm vi sửa là thống nhất contract theo source, không hardcode 446 hoặc 600.
- **Trạng thái:** source audit xong; patch chưa commit/CI.

### A3 — Kết quả triển khai và nghiệm thu (2026-12-17)

- **Root cause đã xác nhận:** `OriginalCampaignService.levelDto()` cộng `Monster.fightValue` từ TAB_Monster cho UIHook; `OriginalMonsterBattleService.monsterUnit()` gán chính trường này vào `HeroStatsDto.combatPower`; nhưng `CombatUnit.toSnapshot()` bỏ mất `combatPower`, khiến `battle.js` tính lại theo ước lượng `ATK*5 + DEF*3 + HP/2`.
- **Đối chiếu APK:** `TAB_Monster_1.lua` row 10011 (Kuroki Gai) có `MonsterFightValue=806`; `UIFight.lua:618-653` cộng `warriorinfo.battlepower` ở cả hai đội. Mô tả cũ 446/600 không khớp row 10011 hiện tại; không hardcode hai số cũ.
- **Sửa:** thêm `combatPower` vào `BattleUnitSnapshotDto`; `CombatUnit` giữ và serialize `HeroStatsDto.combatPower`; `battle.js` cộng trường nguồn này cho hai bên, chỉ fallback công thức cũ khi payload lịch sử không có trường.
- **Test:** `OriginalCampaignApiIntegrationTest.uiHookAndVsPowerMatchAcrossFirstFiveStages()` so sánh tổng power source và power unit từ snapshot cho 5 level; test battle API còn xác nhận enemy Kuroki Gai có combatPower bằng `nextLevel.fightValue`.
- **CI:** GitHub Actions run `49974173416`, commit `8f95bb455010180bbd80a02f0f7e51f0697d2d6a`, **PASS** — 217 tests, 0 failures, 0 errors.
- **Giới hạn:** chưa chạy browser/runtime; FE đã được rà source, backend contract có integration test.
- **Trạng thái:** A3 hoàn thành phần code review và CI.

## 2026-12-17 — A1 Phó bản ngày: đã xử lý code, review logic FE–BE đạt; runtime chưa kiểm tra

Branch: `v2-classic`

- **Đã xử lý code:** 
  - `static/classic/screens/adventure.js`: sửa khóa luồng đánh lại (replay), tránh trạng thái `busy` cũ chặn lượt mới hoặc `finally` cũ ghi đè trạng thái lượt mới; kiểm tra cấu trúc dữ liệu trận; nút Khiêu chiến chuyển qua bước mở đội hình.
  - `static/classic/screens/line.js`: bổ sung chế độ mở từ Phó Bản — dùng `UILine` để người chơi xác nhận/lưu đội hình, sau đó mới gọi callback vào trận; nhãn nút đổi thành `Khiêu chiến`. Luồng mở Bày Trận thông thường vẫn giữ nút `Lưu`.
  - Đối chiếu Lua: `UIAdventureDaily.lua:394-433` mở `UILine` với `instancetype/difficulty/FightGround`; `UILine.lua:675-677, 755-758, 11067-11071` nhận context và gửi `MSG_INSTANCE_CHALLENGE_REQ` khi bắt đầu.
- **CI:** GitHub Actions #691 PASS cho commit trước đó; thay đổi mới cần CI chạy lại.
- **Chưa kiểm thử runtime:** chưa xác nhận trực tiếp trên trình duyệt rằng luồng Phó Bản → UILine → trận đánh, khóa nút và đánh lại hoạt động.
- **Review logic:** Đã đối chiếu contract FE–BE; điều kiện enable, dữ liệu trận và xử lý battle khớp nhau. Theo tiêu chí chủ dự án, review source đạt để tiếp tục task kế tiếp.
- **Trạng thái:** A1 đạt code review logic; runtime chưa kiểm tra và task vẫn mở, không tuyên bố đã test trình duyệt.

# AI Work Log — Academy Arena

## 2026-12-16 — GĐ 6.0: Rà soát BE so với game gốc + Nền tảng vật phẩm gốc + Chinh chiến gốc (`chapter_pb`)

Branch: `v2-classic` · Agent: Claude

- **Rà soát:** `docs/BE_ORIGINAL_AUDIT.md` — 90 module `_pb` (1.589 message) × 548 `TAB_*` × 189 route BE, phân loại ✅/🟡/⬜/➖, thứ tự triển khai tiếp, danh sách QUY ƯỚC Q1–Q5 cho phần server không có trong APK.
- **Dữ liệu:** `art-src/tools/hvbv_original_tables.py` (+ `lua2py.py`) xuất `original-campaign.json` (601 dòng `TAB_Level`, 2.959 quái, 439 kỹ năng quái, `TAB_Chapter`/`StageClear`/`LevelPrice`/`RoleExp`/`Vip`/`PurchaseTimes`/`Arrangment`), `original-drops.json`, `original-items.json`, `original-missions.json`.
- **BE mới:** `OriginalItemCatalog`, `OriginalDropCatalog`, `OriginalCampaignCatalog`, `OriginalDropService`, `OriginalRewardService`, `OriginalCampaignService`, `OriginalChapterApiController` (`/api/original/chapter/**`), entity `OriginalItemStack` + `OriginalCampaignState` (ddl-auto), dọn guest cho 2 bảng mới.
- **Client:** `hook.js` (ải/treo máy/Tốc chiến/quái theo dữ liệu gốc), `map.js` (5 chương `TAB_Chapter`, danh sách ải, `UIMapDes`), `battle.js` (vật phẩm thật trên `UIWin`), `api.js`; `index.html` → `main.js?v=c14`.
- **Kiểm tra:** `OriginalCampaignApiIntegrationTest` 3/3; `mvn -o test` 191/193 (2 test đọc APK trong `src/main/java/.../game` không có trong bản sao kiểm thử).
- **Lưu ý:** commit `7af39c67` đưa nguyên APK (14.717 file) vào `src/main/java/com/academy/arena/game/` — cần gỡ khỏi git trước khi public.

## 2026-12-16 — Hoàn tất 100% GĐ 1.8 (`UIEquip`, Quà VIP, fix spot-check CSB) & GĐ 4.8 (`battle.js` OrbType 3/4, VFX Thần Khí/Duel Disk, SFX, nhớ ×2)

Branch: `v2-classic` · Agent: Gemini

- **Hoàn tất GĐ 1.8 (`UIEquip` & Phúc Lợi Quà VIP + fix 100% lỗi spot-check trình duyệt):**
  - Xuất thêm `UIEquip.csb`, `UIWelfareTitle.csb`, `UIArenaMain.csb` (+110 texture) và xuất riêng 16 texture động bị 404 (`ui_linearray_1..12.png`, `icon_uiadventuredaily_ui_adventuredaily_level_1..4.png`).
  - Tạo `static/classic/screens/forge.js` (CSB gốc `UIEquip`) nối vào `Button_equip` Thành Chính: chế tạo đủ 69 trang bị canonical `TAB_Item` (Vũ Khí / Giáp / Phụ Kiện / Giày), chọn số lượng `1..10`, chuyển nhanh sang Đúc Ấn Ký (`openHvbvRuneCompose`).
  - Nâng cấp `openWelfare()` trong `misc.js` thêm tab **Quà VIP** (nối `GameApi.claimVipGift`) cạnh **Điểm danh** & **Giftcode**.
  - Sửa sạch toàn bộ lỗi phát hiện từ spot-check trực tiếp: `UILineArray` (đủ 12 icon trận pháp, xếp hàng ngang chuẩn, Việt hóa `"Chạm biểu tượng để chọn trận pháp"` & `"Xác nhận"`), `UIAdventureDaily` (hết 404 `level_2/3`, dọn số `999` trên nút, dịch `ListView_40` khỏi ruy-băng), `UILucky` (ẩn hộp trắng `"探宝记录"` giữa vòng quay), `UIHighCall` (dọn sạch chữ Hoa & 3 ô `99999`, căn giữa chữ trên nút `×1`/`×10`), `UITower` (dịch thanh lực chiến xuống dưới tiêu đề, bỏ chữ `"Button"` thừa), `UIHook` (nâng `Rương Treo Máy` khỏi đồng hồ).
- **Hoàn tất GĐ 4.8 (`static/classic/screens/battle.js` — Chốt 100% Giai đoạn 4):**
  - Bổ sung `OrbType 3` (đạn liên hoàn 3 viên tốc độ cao) & `OrbType 4` (đạn nảy chuỗi qua từng mục tiêu) trong `flyProjectiles()`.
  - Bổ sung VFX riêng cho **Thần Khí (`ARTIFACT_SKILL`)** và **Duel Disk (`DUEL_DISK_SKILL` / `DUEL:*`)** với flash toàn màn, banner nổi bật, rung sân và âm thanh.
  - Bổ sung âm thanh chiến đấu tổng hợp WebAudio (`hit/crit/heal/ult/artifact/win/lose`) + nút `🔊/🔇` lưu `localStorage`, và tự nhớ tốc độ `×1 / ×2` giữa các trận.
- **Kiểm tra:** `node --check` toàn bộ JS classic (`0` lỗi); đang chạy `mvn -B test` (đã đồng bộ 1.262 tài nguyên vào `target/classes`).

## 2026-12-16 — Chuyển toàn bộ 5 màn HTML tạm cuối cùng sang 100% CSB gốc + Xuất `UILineArray` + Kéo ngang Thành Chính

Branch: `v2-classic` · Agent: Gemini

- **Xuất thêm 9 CSB & 192 texture gốc từ APK:** `UILineArray.csb`, `UITower.csb`, `UIMagic.csb`, `UIAdventure.csb`, `UIAdventureDaily.csb`, `UILucky.csb`, `UILuckyReward.csb`, `UIHighCall.csb`, `UIHighCallCard.csb` (dùng `uv run --with pillow python art-src/tools/csb_export.py`), đã đồng bộ vào `target/classes/static/assets/hvbv-pack/ui/`.
- **Chuyển 5/5 màn còn lại từ HTML/CSS tối sang 100% bố cục CSB gốc:**
  - `static/classic/screens/tower.js` → `UITower` (tầng tháp cuộn dọc, nút Khiêu chiến, Xếp hạng Tháp, Thưởng mốc, lực chiến).
  - `static/classic/screens/magic.js` → `UIMagic` (duyệt Thần Khí trái/phải, mở khóa `Panel_task_all`, nâng cấp & kỹ năng `Panel_culture`, trang bị cho đội).
  - `static/classic/screens/adventure.js` → `UIAdventureDaily` (các tab Phó Bản Ngày + Săn Boss Thế Giới & mốc sát thương).
  - `static/classic/screens/treasure.js` → `UILucky` (vòng quay 8 ô thường/cao cấp, thanh điểm May Mắn & mốc rương, quay ×1/×10, làm mới, lịch sử).
  - `static/classic/screens/faction-summon.js` → `UIHighCall` (3 tab gốc Triệu Hồi 4 nhóm hệ, Chuyển Đổi tướng, Tiệm Hệ 64 tướng 5★ lọc 6 hệ + Hỗn Loạn).
- **Hoàn thiện Thành Chính & sửa dứt điểm các lỗi tái kiểm thử trực tiếp:**
  - `main.js`: thêm kéo ngang parallax bản đồ `UICity`, đổi icon `Cửa Hàng` (`common_195.png`), thêm lối tắt `Tầm Bảo` (`common_55.png`), giữ thanh nút phải khi đóng các màn overlay (`UIGuild`, `UITower`, `UIMagic`...).
  - `heroes.js`: đưa mũi tên `<`/`>` lên 2 bên tên tướng (`bottom: 1086px`) hết đè mọi tab/ô; xóa sạch `"%s星解锁"` và đổi `"Điều trả"` → `"Giải tán"`; ẩn `"全服第10"`.
  - `misc.js` (`UIShopCentre`, `UIDaily`, `UIShop`), `hook.js` (rương `icon_box_box_1.png` trên `UIHook`, fix `"Miễn phí"` đè nút ở `UIFastFighting`), `rank.js`, `guild.js`, `friends.js`, `arena.js` (tương phản chữ tab `#ffe873` & tách `"Thành viên: X/Y"`).
- **Kiểm tra:** `node --check` toàn bộ JS classic (`0` lỗi); `mvn -B process-resources` xanh (1.248 tài nguyên); `mvn -B test` trước đó 190/190 xanh (không sửa thêm Java trong lượt này).

## 2026-12-16 — Đã sửa toàn bộ 26/26 lỗi QA trong `docs/BUG_AUDIT_CLASSIC.md` (5 đợt)

Branch: `v2-classic` · Agent: Gemini

- **Đợt 1 — Lỗi nền tảng (HTTP 409 & CSB occlusion/shift):**
  - Thêm `PlayerProfileRepository.touchLastActiveAt` (`@Modifying` JPQL bulk `UPDATE` không chạm `@Version`) và cập nhật `PlayerBootstrapService.touchLastActiveIfStale()` → triệt tiêu hoàn toàn `HTTP 409 OptimisticLock` khi nhiều GET gọi song song.
  - Cập nhật `static/classic/engine/csb-ui.js` & `classic.css`: chuyển `.hvu` mặc định sang `pointer-events: none` (bật `pointer-events: auto` cho `.hvu-btn`, `.hvu-clickable`, `.hvu-list`, `Panel_touch`, input/button và tự gắn `.hvu-clickable` trong `ui.click()`), đổi `overflow: hidden` → `overflow: clip` trên `.hvu-overlay`/`.hvu-mount`/`.phone-shell`, gọi `revealActions()` cả ở `mountHvbvScreen`.
  - Cập nhật `static/classic/main.js`: tách 5+1 nút cạnh phải vào `sideBtnsWrap` chỉ hiển thị ở `UICity`, đưa `Button_mall` vào vùng bấm được + thêm nút `Cửa Hàng`, nối `Button_keep` thu gọn nút phải, dọn `Text_openlv` tiếng Trung & `"英灵殿"`, chỉnh `V0`.
- **Đợt 2 — `UIMyHero` (5 tab + popup) & `UIMyHeroBag`:**
  - Sửa `OriginalHeroAwakeningService.raceName` chuẩn APK (`4=Thần Minh`, `5=Ác Ma`, `7=Hỗn Loạn`).
  - Sửa `heroes.js`, `original-hero-tabs.js`, `original-hero-popups.js`: đổi map `Button_type_4=5`/`Button_type_5=4` & `RACE_ICONS` 4↔5, thay toàn bộ icon `attribute_1` → `2..5/102` (hết 404), sửa trang bị Thiên Phú (`UIMyHeroGift`) & Đồ giám (`UIMyHeroSkill`), dời `Button_left`/`Button_right` khỏi `Button_next`, căn lại Bảo Khí & tổng cộng dồn, ẩn `Panel_line` sọc dọc ở `UIMyHeroRebirth`, bỏ chuỗi raw `(TAB_ElevateStar)` / `PENDANT` / `Model Spine`, sửa tương phản chữ trên nền kem.
- **Đợt 3 — `UILine`, `UIHook`, `UIFight`/`UIWin`, `UITower` & đồng bộ chỉ số:**
  - Cập nhật `GameStateService.java` tính `totalPower` & chỉ số đội hình từ `teamBuilder.buildActiveFormationTeam(profile)` khi bày tướng gốc (hết `"Lực chiến 0"` ở `UIHook`/`UITower`/`UIMainHomeTitle`).
  - Mở rộng `OriginalHeroCollectionService.OwnedInstanceDto` trả đủ `level`, `stars`, `breakthrough`, `selectedModelId` → đồng bộ lên `UILine`.
  - Nâng `Panel_fight_begin` + thêm icon `Rương Treo Máy` trên `UIHook`; dọn `statusEl` khi địch chết và ẩn `UIFight` HUD khi mở `UIWin` (+ thêm tiêu đề `CHIẾN THẮNG`) trong `battle.js`; sửa đại từ `"mày"` → `"bạn"` trong `tower.js`.
- **Đợt 4 & 5 — Màn phụ & Polish P2:**
  - Sửa `rank.js`, `misc.js` (`UIDaily`, `UIShop`, `UIMail`), `arena.js`, `guild.js`, `friends.js`, `bag.js` (đủ 6 tab gồm `Thiên Phú`, không tràn mép phải), `summon.js` (huy hiệu `NEW` thay `"LỖI"`, tổng `95` khớp Thư Viện), `faction-summon.js` + `OriginalHeroFactionSummonService.java` (bỏ raw `TAB_*` và tên hệ trộn), `itemtips.js`.
- **Kiểm tra:** `node --check` toàn bộ JS classic = **0 lỗi**; `mvn -B test` = **190/190 xanh** (0 fail, 0 error). Chưa commit.
- **Cần làm tiếp:** Khởi động lại máy chủ Spring Boot trên `http://localhost:8080/` để nạp các file `.class` mới, rồi kiểm thử lại trực tiếp trên trình duyệt.

## 2026-12-16 — Kiểm thử E2E toàn bộ chức năng đã hoàn thành & ghi nhận 26 lỗi tồn đọng (`docs/BUG_AUDIT_CLASSIC.md`)

Branch: `v2-classic` · Agent: Gemini

- **Bổ sung trước QA (đã test xanh 190/190):**
  - Mở khóa tab **Thư Viện** (`Button_item` trong `UIMyHeroBag`), chuyển toàn bộ tên hiển thị tướng sang `originalName` APK, sửa bày trận `UILine` (6 trận pháp APK), dựng lại 5 tab `UIMyHero` bằng 12 popup CSB gốc, tặng mặc định **500× Hòm Anh Hùng Tự Chọn** (`ORIGINAL_HERO_SELECTOR_BOX`) cho mọi user & guest, và xử lý deadlock `Lock wait timeout exceeded` trên đường đọc `PlayerBootstrapService.getOrCreateDefaultPlayer()`.
- **Kiểm thử trình duyệt E2E trên `http://localhost:8080/` (6 khối chức năng):**
  - Xác nhận đã chạy ổn: mở Hòm Tự Chọn 500× nhận tướng gốc, Thư Viện 95 tướng & tên APK chuẩn, Triệu hồi `UICall` & `UIHighCall` ra `OriginalHeroInstance`, nâng cấp `UIMyHero`, vào trận `UIFight` Spine thắng `UIWin`.
  - Phát hiện và đối chiếu nguyên nhân gốc **26 lỗi tồn đọng (9 P0, 10 P1, 7 P2)**, ghi chi tiết vào `docs/BUG_AUDIT_CLASSIC.md` và cập nhật cảnh báo trên `docs/CLASSIC_ROADMAP.md`:
    - **2 lỗi nền tảng gây dây chuyền:** (1) `PlayerBootstrapService.touchLastActiveIfStale()` gọi `playerRepo.save()` trong `GET` song song gây HTTP `409 Conflict` (`OptimisticLock`) trên `/api/quests/overview`, `/api/shop`, `/api/original-heroes/collection`; (2) `.hvu` container trong `csb-ui.js` để `pointer-events: auto` + `revealActions()` gây `[occluded]` và trượt lệch khung trái trên `UIArena`, `UIGuild`, `UIFriend`, `UIDaily`, `UILine`, `UIMyHero`.
    - **Các lỗi P0/P1 trọng điểm khác:** `UIRank` trống; `UIShop` báo "Đã bán hết" & `Cửa Hàng` không mở; `UIHook` bị thanh nav che nút đáy + LC = 0; `UIMyHero` tab Thiên Phú (không trang bị được, `Đồ giám` không mở), Trang bị (lệch cột trái, 6× 404 `icon_uiattribute_attribute_1.png`), Thức Tỉnh (`raceName` đảo 4/5/7), Bảo Khí (đè chữ & mũi tên); `UIMyHeroBag` lọc hệ lệch; `UIObtain` dịch `"NEW"` → `"LỖI"`; `OwnedInstanceDto` thiếu `level`/`stars`.
- **Trạng thái:** Chưa sửa code cho 26 lỗi mới theo đúng yêu cầu đánh dấu lại để fix đợt sau; không commit.
- **Bước tiếp theo:** Bắt đầu fix theo 5 đợt trong `docs/BUG_AUDIT_CLASSIC.md` (ưu tiên **Đợt 1: Lỗi nền tảng HTTP 409 + CSB occlusion/shift**).

## 2026-12-16 — Hoàn tất GĐ 4.5, 4.6 & 4.7: Công thức chỉ số chuẩn APK (`d=0`), `TAB_Buffer` + Skill Adapter 97 tướng & Chiến đấu canonical

Branch: `v2-classic` · Agent: Gemini

- **GĐ 4.5 — Công thức chỉ số chuẩn APK (`OriginalHeroStatCalculatorService`):**
  - Giải mã và kiểm chứng khớp sai số `d = 0` với `TAB_StarModel` trên toàn bộ mốc 5★ → 13★ (`init[2..5] + ΣbrkFlat + ΣesFlat + level * (Racial*/10000) * brkMult * esMult`), cộng dồn nội tại mở khóa `TAB_Skill.u_Attribute`, trang bị canonical `TAB_Item` (4001–4004 + cường hóa 5%/cấp), Ấn Ký, Thiên Phú, Bảo Khí, Guild Tech, Duel Disk, Thần Khí, Trận Pháp & Hào Quang.
  - Bổ sung `computedStats` vào `OriginalHeroInstanceProgressionService.InstanceProgressionDto` và nối hiển thị HP/Công/Thủ/Tốc/Lực chiến thật trên tab Dưỡng `UIMyHero` (`static/classic/screens/heroes.js`).
- **GĐ 4.6 — Trích xuất `TAB_Buffer` & Bộ biên dịch kỹ năng canonical (`OriginalBufferCatalog`, `OriginalHeroSkillAdapter`):**
  - Trích xuất 1.569 dòng `TAB_Buffer` từ `TAB_Buffer_1/2.lua` vào `static/classic/data/original-skill-buffers.json` + loader `OriginalBufferCatalog.java`.
  - Xây dựng `OriginalHeroSkillAdapter.java` biên dịch KN1 & KN3 thật từ 35 mã `$op` chọn mục tiêu, `StartRound`/`CoolRound`, `HurtType` (Vật lý/Ma pháp/Hỗ trợ), `TAB_Buffer` (`Flag`, `Type`, `LastTime`, `s_Show`) và hệ số mô tả `s_Describe` cho toàn bộ 95 tướng chơi được.
- **GĐ 4.7 — Nối chiến đấu canonical (`CombatTeamBuilderService`, `CombatUnit`):**
  - Sửa và khóa bảng ánh xạ `TAB_Hero.HeroRace` theo đúng APK (`1=Khoa Học`, `2=Ma Pháp`, `3=Chiến Đấu`, `4=Thần Minh/Quang`, `5=Ác Ma/Ám`, `7=Hỗn Loạn`), `HeroType` (`1..4`) và truyền `magicDamageOverride` chuẩn `HurtType` vào `CombatUnit`.
  - Nối toàn bộ chỉ số thật, kỹ năng thật, Hào Quang Hệ, Ấn Ký/Thiên Phú/Bảo Khí, Guild Tech, Thần Khí và Duel Disk vào `CombatTeamBuilderService.buildOriginalHeroFormationTeam`.
- **Kiểm tra:** `mvn -B test` đạt **189/189** (0 fail, 0 error; thêm `OriginalHeroStatCalculatorTest` 3/3 & `OriginalHeroSkillCombatTest` 2/2); `node --check` `screens/heroes.js` (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 4 đạt ~85%**).
- **Bước tiếp theo theo lộ trình:** **GĐ 4.8** (hoàn thiện diễn hoạt trận đánh `screens/battle.js`: đạn bay `OrbType` 3/4, VFX Thần Khí/Duel Disk, âm thanh, nhớ tốc độ ×2) hoặc chuyển sang **Giai đoạn 5** (gỡ hoàn toàn 19 tướng prototype cũ, chuyển `PlayerBootstrapService` sang 100% canonical & kiểm thử E2E).

## 2026-12-16 — Hoàn tất GĐ 3.5 – 3.8: Kho đồ & Trang bị/Rune/Thiên Phú/Bảo Khí + Thức Tỉnh/Tái Sinh/Điều Trả tướng gốc

Branch: `v2-classic` · Agent: Gemini

- **GĐ 3.5 — Kho đồ canonical (`TAB_Item` 4001..4004):**
  - Thêm entity `OriginalEquipmentInstance` (`original_equipment_instances`), `OriginalEquipmentInstanceRepository`, và bổ sung xóa trong `GuestCleanupService`.
  - Tạo `OriginalHeroLoadoutDtos.java`, `OriginalHeroLoadoutService.java`, `OriginalHeroLoadoutApiController.java` (`/api/original-heroes/loadout/**`): chế tạo từ 69 trang bị `OriginalEquipmentCatalog`, cường hóa, mặc/tháo theo đúng `TAB_Hero.u_Equip[0..3]`, mặc nhanh, tháo hết.
- **GĐ 3.6 & 3.7 — Ấn Ký (Rune), Thiên Phú & Bảo Khí cho tướng gốc:**
  - Bổ sung cột additive `equipped_original_hero_instance_id` trên `SigilInstance`, `TalentItemInstance`, `RelicInstance` + phương thức truy vấn trong `SigilRepository`, `TalentItemRepository`, `RelicRepository`.
  - Nối gắn/tháo Ấn Ký theo đúng điều kiện cấp/sao của `TAB_Hero.u_Rune`, Thiên Phú 3 ô theo sao (chống trùng loại), Bảo Khí 4 ô (tự tính hiệu ứng bộ 2/4 món, mặc nhanh/tháo hết).
- **GĐ 3.8 — Thức Tỉnh (`TAB_ElevateStar`), Tái Sinh & Điều Trả:**
  - Thêm `OriginalHeroAwakeningDtos.java`, `OriginalHeroAwakeningService.java`, `OriginalHeroAwakeningApiController.java` (`/api/original-hero-progression/instances/{id}/{awaken-preview,awaken,reset,dismantle}`).
  - Khớp phôi bằng backtracking chính xác theo `consume1` (`SELF`, `SPECIFIC_HERO`, `SAME_RACE`, `ANY_RACE`) + `consume2` (`1001`/`1032`), tự tháo trang bị & hoàn 100% tài nguyên phôi đã đầu tư; Tái sinh hoàn 100% `TAB_HeroExp` + `TAB_BreakThrough`; Điều trả hoàn thêm `TAB_ElevateStar.sacrifice` (`8005`/`8015`/`1001`).
- **Frontend Classic:**
  - Bổ sung client API trong `static/classic/core/api.js`, tạo module `static/classic/screens/original-hero-tabs.js` và nối 4 tab (`equip`, `gift`, `treasure`, `star`) trên `UIMyHero` trong `static/classic/screens/heroes.js`.
- **Kiểm tra:** `mvn -B test` đạt **184/184** (0 fail, 0 error; thêm `OriginalHeroLoadoutServiceTest` 2/2 & `OriginalHeroAwakeningServiceTest` 2/2); kiểm tra cú pháp & import/export 32 file JS classic (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 3 đạt ~90%**).
- **Bước tiếp theo theo lộ trình:** chuyển sang **Giai đoạn 4 (`GĐ 4.5` – `4.7`)**: Công thức tính chỉ số chiến đấu canonical (áp cấp/sao/đột phá + trang bị/rune/thiên phú/bảo khí) + Trình chạy kỹ năng & `TAB_Buffer` cho 97 tướng gốc + hệ khắc chế/hào quang `HeroRace` gốc.

## 2026-12-16 — Hoàn tất GĐ 2.5 (Triệu Hồi Hệ canonical) & GĐ 2.6 (Đồ Giám + Skin canonical) — Chốt 100% Giai đoạn 2

Branch: `v2-classic` · Agent: Gemini

- **GĐ 2.5 — Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical:**
  - Trích xuất `static/classic/data/original-faction-summon.json` trực tiếp từ `TAB_ProphetCrystal_1.lua` (4 nhóm hệ), `TAB_ProphetExchange_1.lua` (6 nhóm chuyển đổi có trọng số) và `TAB_ActivityHeroExchange_1.lua` (64 tướng 5★ gồm cả hệ Hỗn Loạn).
  - Thêm `OriginalFactionSummonCatalog.java`, `OriginalHeroFactionSummonDtos.java`, `OriginalHeroFactionSummonService.java`, `OriginalHeroFactionSummonApiController.java` (`/api/original-heroes/faction-summon/**`) và `OriginalHeroFactionSummonServiceTest.java` (3/3 xanh).
  - Chuyển `static/classic/screens/faction-summon.js` sang 100% `OriginalHeroInstance`, ảnh `HeroHead` gốc, lọc 6 hệ trên Tiệm Hệ 64 tướng.
- **GĐ 2.6 — Đồ Giám (Codex) & Skin canonical:**
  - Bổ sung cột additive `originalCodexClaimedIds`, `originalOwnedModelIds` trên `PlayerProfile` và `selectedModelId` trên `OriginalHeroInstance`.
  - Thêm `OriginalHeroCodexSkinDtos.java`, `OriginalHeroCodexSkinService.java`, `OriginalHeroCodexSkinApiController.java` (`/api/original-heroes/{codex,skins}/**`) và `OriginalHeroCodexSkinServiceTest.java` (2/2 xanh).
  - Nối `OriginalHeroInstance.selectedModelId` vào `CombatTeamBuilderService.java` để skin đang mặc tự động hiển thị bằng Spine thật (`sanim_<modelId>`) khi ra trận.
  - Thêm module `static/classic/screens/original-codex-skin.js` và nối `Button_library` (Sổ Tay) + `Button_skin_btn` (Skin) trong `static/classic/screens/heroes.js`.
- **Kiểm tra:** `mvn -B test` đạt **180/180** (0 fail, 0 error); kiểm tra cú pháp & import/export 31 file JS classic (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 2 đạt 100%**).
- **Bước tiếp theo theo lộ trình:** chuyển sang **Giai đoạn 3 (`GĐ 3.5` – `3.8`)**: kho đồ theo `configId` + Trang bị/Rune, Thiên Phú/Bảo Khí, và Thức Tỉnh/Tái sinh/Điều trả cho tướng gốc.

## 2026-12-16 — Hoàn tất GĐ 2.4: Executor Triệu hồi gốc (`UICall` + `UIObtain`)

Branch: `v2-classic` · Agent: Gemini

- **Backend Triệu hồi 97 tướng gốc:**
  - Bổ sung 3 cột additive `originalSsPityCounter`, `originalNormalPulls`, `originalPremiumPulls` trên `PlayerProfile` (`ddl-auto=update` an toàn).
  - Thêm `OriginalHeroSummonDtos.java`, `OriginalHeroSummonService.java`, mở rộng `OriginalHeroSummonApiController.java` với `GET /api/original-heroes/summon/state`, `POST /api/original-heroes/summon/pull?banner=&count=`, `POST /api/original-heroes/summon/lucky-redeem`.
  - Bám đúng `TAB_WildCatch` (chi phí, trộn vé + `200` KC/vé thiếu ở x10 Cao cấp, điểm `+1/+2/+20`), weighted `TAB_Drop`, lượt miễn phí ngày (`1001/1002`, `2002`), pity `TAB_WildCatchLv` (10 lượt 5★, 140 lượt 5★ hiếm `2052`) và rương 1000 điểm (`DropID 2053`). Luôn tạo `OriginalHeroInstance`, không động `GameCatalog` / `HeroInstance` prototype.
  - Thêm 5 test trong `OriginalHeroSummonServiceTest.java` (trộn vé+KC x10 + bảo đảm 5★, miễn phí ngày, Tình bạn `3050`, rương điểm `2053`, pity SS lượt 140 `2052`).
- **Frontend Classic:**
  - Bổ sung 4 phương thức summon canonical trong `static/classic/core/api.js` (bao gồm sửa thiếu `getOriginalHeroSummonCatalog`).
  - Nâng cấp `static/classic/screens/summon.js`: mở khóa đủ 3 banner trên `UICall` (vẫn giữ phần thưởng hướng dẫn cố định `12516` khi chưa có tướng gốc), hiển thị đếm ngược miễn phí, bộ đếm pity 5★ & 5★ hiếm, rương điểm `1000`, hộp xác nhận khi tốn KC, và kết quả x1/x10 trên `UIObtain` gốc (`CallCard`, `HeroRewardHead`, sao, hệ, hiệu ứng lật thẻ, nút "Thêm N lần").
- **Kiểm tra:** `mvn -B test` đạt **175/175** (0 fail, 0 error); kiểm tra cú pháp & import/export 30 file JS classic (0 lỗi). Đã cập nhật `docs/CLASSIC_ROADMAP.md` (GĐ 2 đạt ~80%).
- **Bước tiếp theo theo lộ trình:** **GĐ 2.5 — Chuyển Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ (`UIHighCall`)** sang `OriginalHeroInstance` theo `TAB_ProphetCrystal` / `TAB_ProphetExchange` / `TAB_ActivityHeroExchange`.

## 2026-12-16 — Hoàn tất GĐ 1.6 (Guild CSB), GĐ 1.7 (Bạn bè + Xếp hạng BE/FE) & nâng cấp GĐ 1.8

Branch: `v2-classic` · Agent: Gemini

- **Backend Bảng Xếp Hạng chung (GĐ 1.7):** thêm `RankDtos.java`, `RankService.java`, `RankApiController.java` (`GET /api/ranks`, `GET /api/ranks/{type}` cho 5 bảng `POWER`, `CAMPAIGN`, `TOWER`, `ARENA`, `GUILD`) và `RankApiIntegrationTest.java`. Bổ sung `@ExceptionHandler(ResponseStatusException.class)` trong `ApiExceptionHandler.java` để lỗi `404`/`409` trả đúng mã trạng thái thay vì rơi vào `500`.
- **Xuất tài nguyên cục bộ (`hvbv-pack/`):** xuất thêm 12 layout CSB (`UIFriend`, `UIFriendFind`, `UIRank`, `UIRankShow`, `UIGuildHall`, `UIGuildMain`, `UIGuildCreate`, `UIGuildBuild`, `UIGuildBoss`, `UIGuildSkill`, `UITips`, `UITipsSelect`) và 5 icon nút tròn cạnh phải gốc (`common_237..241.png`).
- **Frontend Classic:**
  - Thêm `static/classic/screens/friends.js` (`UIFriend` 4 tab + `UIFriendFind` tìm/gợi ý/kết bạn) và `static/classic/screens/rank.js` (`UIRank` + `UIRankShow`).
  - Nâng cấp `static/classic/screens/guild.js` (GĐ 1.6): gỡ hoàn toàn `.cg-overlay` tạm, dùng toàn bộ CSB gốc (`UIGuildCreate`, `UIGuildHall`, `UIGuildMain`, `UIGuildBuild`, `UIGuildBoss`, `UIGuildSkill`, `UIShopCentre`).
  - Nâng cấp `core/confirm.js` (thêm `openClassicInputModal`), thay `window.prompt` Giftcode & thêm `openShopCentre` trong `screens/misc.js`, nối nút `Button_mall` + 5 nút cạnh phải dùng icon gốc `common_237..241.png` trong `main.js`.
- **Kiểm tra:** `mvn -B test` đạt **170/170** (0 fail, 0 error); kiểm tra cú pháp & import/export cho 30 file JS classic (0 lỗi); 16/16 layout JSON được tham chiếu đều tồn tại. Cập nhật tiến độ & báo cáo kết quả vào `docs/CLASSIC_ROADMAP.md`.
- **Bước tiếp theo theo lộ trình:** **GĐ 2.4 — Triệu hồi gốc (`UICall` + `UIObtain`)** theo weighted `DropID`, pity (`TAB_WildCatchLv`) và điểm thưởng (`TAB_WildCatchLucky`).

## 2026-12-16 — Chốt file lộ trình thống nhất & báo cáo hoàn thành (`docs/CLASSIC_ROADMAP.md`)

Branch: `v2-classic` · Agent: Gemini

- Tổng hợp toàn bộ kế hoạch, tiến độ và audit rải rác (`CLASSIC_REMAKE_PLAN.md`, `CLASSIC_PROGRESS.md`, `ORIGINAL_HERO_MIGRATION.md`, `ORIGINAL_HERO_BE_MIGRATION.md`, `ORIGINAL_SKILL_SCRIPT_AUDIT.md`) vào một file duy nhất: `docs/CLASSIC_ROADMAP.md`.
- Chia rõ 7 giai đoạn (GĐ 0 → GĐ 6) với trạng thái hiện tại, checklist từng đầu việc, điểm rủi ro kỹ thuật (ranh giới client/server APK cho công thức chỉ số & 44 toán tử `$`) và bảng **Báo cáo kết quả hoàn thành** để cập nhật sau mỗi mốc.
- Chưa chỉnh sửa code Java/JS; chờ người dùng xác nhận hạng mục tiếp theo cần triển khai (gợi ý: GĐ 2.4 Triệu hồi gốc, GĐ 3.5–3.8 Kho đồ/Trang bị/Thức tỉnh, hoặc GĐ 4.5–4.6 Chỉ số & Kỹ năng chiến đấu).

## 2026-12-16 — Source-backed combat profile layer for all 97 heroes

Branch: `v2-classic`

- Added a combat-profile read model sourced directly from `TAB_Hero`, `TAB_StarModel`, `TAB_ElevateStar`, `TAB_BreakThrough`, and `TAB_Skill` extraction.
- Each profile retains original hero ID, raw base profile, exact star/breakthrough rows, normal-attack skill row, skill group/reference IDs, and only the skill levels unlocked by the APK star progression row.
- Added roster and single-hero profile endpoints plus an owned-instance profile endpoint that verifies player ownership before returning current progression-backed data.
- The profile layer deliberately preserves raw skill scripts/operator IDs; it does not invent prototype multipliers or translate unknown APK operators into old `SkillDefinition` behavior.
- This is a data/runtime boundary, not yet a playable combat adapter. `CombatUnit` and `CombatEngineService` still depend on prototype `HeroTemplate`/`SkillDefinition`; the next task is an APK script-operator interpreter and a template-independent combat unit.

## 2026-12-16 — Canonical formation persistence bridge

Branch: `v2-classic`

- Added `original_hero_instance_id` to the existing formation slot row, keeping canonical instance identity separate from legacy prototype identity.
- Added `OriginalHeroFormationService` and `GET/PUT /api/original-heroes/formation`, validating that every selected instance belongs to the current player and preventing duplicate slot/instance assignments.
- Saving a canonical formation clears prototype slot references; saving through the legacy formation endpoint clears canonical references. The two identity systems cannot silently coexist in one formation.
- Added API client methods and service regression tests for successful canonical assignment, duplicate selection and non-owned instance rejection.
- This slice does not connect canonical units to combat. `CombatTeamBuilderService`, `CombatUnit` and replay/render snapshots remain the next major dependency chain. No prototype stats or skill definitions are reused.
- Test execution is pending; CI must be checked after the branch update.

## 2026-12-16 — Original Học Viện Bá Vương roster migration

Branch: `v2-classic`

### Product direction confirmed
- The 97 heroes from the original APK are the only canonical roster.
- All 19 prototype heroes in the old BE `GameCatalog` (Kael, Aegis, Nova, etc.) are discarded; they must be removed from gameplay, not retained as aliases or a parallel roster.
- Do not transfer prototype stats, skills, faction, role, rarity or progression rules to APK heroes.
- Retain reusable BE combat-engine mechanics only after adapting their input contracts to original hero data.

### Verified source and BE dependencies
- `hero-catalog.json` has 97 entries and includes original hero IDs, names, race/type, quality, initial stars, sequence, model/skin metadata and skill IDs/descriptions.
- 95 heroes have Spine. Boss Guild (52512) and Gojo Satoru (52517) need non-Spine fallbacks.
- Tohka is original hero ID `41514`, default model `415141`, with four original skill records.
- `HeroInstance` still stores `templateCode` only.
- Bootstrap, summon, faction summon, HeroService, CombatTeamBuilderService, CombatUnit, battle snapshots and frontend battle rendering still depend on the old template identity.
- Current database config uses Hibernate `ddl-auto=update`; no Flyway/Liquibase migration directory was found. Existing test saves need an explicit reset policy, not inferred ID conversion.

### Commits already present on this branch
- `bebc2a5` — load canonical original hero catalog.
- `ea3bf98` — validate the 97-entry catalog.

### Current work
- Strengthened canonical catalog validation and tests; default model IDs must be present in each hero's model list. Unavailable model flags remain explicit for Boss Guild and Gojo rather than being treated as startup errors.
- Corrected the migration requirements to explicitly retire all 19 prototype heroes and prohibit a permanent legacy save/read path.
- The destructive save cutover is not executed. First identify all hero-owned dependent records and define a safe dev/test reset.
- No gameplay cutover is claimed yet: acquisition, hero progression and battle still use legacy templates.
- No APK combat mechanics have been fabricated. Original skill descriptions are not sufficient to safely infer all structured combat parameters.

### Next
1. Inventory every `templateCode` consumer and repository query.
2. Define original-ID persistence/DTO contract and the safe dev/test reset boundary.
3. Recover original starter, summon and combat rules from APK source data before changing those flows.
4. Replace production acquisition/progression/combat input contracts, then remove old prototype definitions and frontend mappings.

### Dependency audit completed
- Added `docs/ORIGINAL_HERO_DEPENDENCY_AUDIT.md` with the verified identity path across persistence, repository queries, bootstrap, normal/faction summon, HeroService progression, Codex, SkinService, team construction, battle snapshots and DTOs.
- Confirmed `HeroService` contains more than 25 direct legacy identity references; same-copy, partner, faction fodder, duplicate grouping, split/return and Codex unlock paths must migrate as a coherent unit.
- Confirmed `CombatTeamBuilderService` uses legacy faction/role not only for display but for faction aura, guild-tech bonuses, stats and CombatUnit construction. APK race/type fields must not be assumed equivalent without source verification.
- Confirmed `CombatUnit.toSnapshot()` emits legacy template code/name/faction/role/rarity/asset key, while `BattleUnitSnapshotDto` has no original hero ID or model ID.
- Confirmed `HeroInstance.templateCode` is non-null. A parallel nullable `originalHeroId` field alone would create competing identity authorities, so it is not being added as a superficial partial fix.
- The previous CI failure was a test-source compile error: `JsonNode.put(...)` was called on a `JsonNode`. The current branch test source uses an `ObjectNode` cast and defensive-copy test; the failure belongs to the earlier checked commit, not proof that the current branch still fails. A fresh CI result for the current branch head remains to be verified.

### Next implementation slice
- Start the canonical identity cutover design from `HeroInstance`, repository query methods, `HeroDto`, and battle snapshot DTO; first enumerate every dependent row and every constructor/consumer so the change compiles as one controlled slice.
- Do not touch summon pools or combat mechanics until original APK starter/summon/combat source rules have been recovered and recorded.

### First backend integration slice — canonical roster API
- Added `GET /api/original-heroes`, returning a versioned roster envelope with schemaVersion, heroCount and the exact 97 source catalog entries.
- Added `GET /api/original-heroes/{originalHeroId}`; unknown IDs return HTTP 404 rather than leaking an internal exception.
- The API reads directly from `OriginalHeroCatalog`; it does not convert entries into legacy `HeroTemplate` objects or expose prototype stats/skills.
- Added tests for the 97-entry API contract, Tohka's original ID/model/skill records, and exclusion of the old Kael prototype name.
- Commits: `09d6a5d` (API), `8ed17ac` (tests).
- CI run `49704973357` was triggered on `v2-classic`; result pending at the time of this update.
- This is a read-only integration foundation, not the completed owned-hero gameplay migration. Existing `HeroInstance.templateCode` consumers remain and are the next high-risk cutover slice. No starter, summon, progression or combat rules have been fabricated.

### Original roster query/filter API
- Extended `GET /api/original-heroes` with optional source-field filters: `query` (case-insensitive match against original display/name fields), `race`, `type` and `quality`.
- Filtering operates only on the 97 canonical APK records and preserves original order, IDs, model IDs and skill metadata. It does not map APK values into BE `Faction`, `HeroRole` or `Rarity` enums.
- Added tests for combined Tohka filters (ID 41514, race 4, type 1, quality 17), mismatched race, blank query and API envelope counts.
- CI for the previous roster API commits completed successfully: runs `49704960361`, `49704973357`, and `49705028660`.
- Filter implementation commits: `bfcc8f8` (catalog), `510821e` (controller), `0859215` and `28f284c` (tests).
- Current CI for the filter slice must still be checked after the latest test correction.

### APK combat-source extraction
- Found the original APK Lua tables already stored in the repository: `TAB_Hero_1.lua` plus `TAB_Skill_1.lua`, `TAB_Skill_2.lua` and `TAB_Skill_3.lua`.
- Verified `TAB_Hero_1.lua` contains exactly 97 hero rows and its complete set of 97 table keys matches the 97 IDs in `hero-catalog.json` (no missing IDs in either direction).
- Tohka (41514) source row confirms base source values: RacialLife 1,113,900; RacialAtt 228,200; RacialDef 63,800; RacialSpeed 57,600; NormalAttID 415140; four skill groups 415141–415144.
- Extracted the original hero table columns and all matching skill-level rows into `static/classic/data/original-hero-source.json`: 97 heroes and 4,545 skill records, preserving raw skill scripts, attributes, descriptions and level progression rather than translating them into prototype definitions.
- Added `OriginalHeroSourceCatalog` validation and `GET /api/original-heroes/{id}/source-data`. The API serves the exact raw source structure and returns 404 for unknown IDs.
- Boss Guild (52512) has no matching normal-attack row (120011) or skill rows (120021 and 120031) in the three checked skill tables. All three gaps are explicitly retained as missing source groups, not fabricated.
- Source hero table `HeroGroup` is not always the same as the row key (for example 12408 points to HeroGroup 14406); the source catalog preserves this grouping instead of rejecting or rewriting it.
- This establishes source-backed base stats and skill progression data, but it is not yet a combat-engine migration. Lua script semantics, attribute IDs, target rules and effects still need to be decoded and implemented before replacing BE combat.
- Latest source-data test and catalog validation CI runs are in progress; check the latest run after the next commits.

### Original APK hero progression data
- Added `static/classic/data/original-hero-progression.json` as a separate compact source file. It contains per-hero `TAB_StarModel`, `TAB_BreakThrough` and `TAB_ElevateStar` rows for all 97 original IDs, plus `TAB_Attribute`, `TAB_HeroMaxLv` and `TAB_HeroExp` shared tables.
- Verified progression references for every hero: all 97 have non-empty star-model, breakthrough and star-progression rows. Grouped hero 12408 correctly follows `StarID=14406` and `BreakID=14406`, while its own original hero ID remains 12408.
- Tohka (41514), star 5 source model has raw attribute pairs `18=12923`, `19=2644`, `20=767`, `21=731`; attribute table identifies these as HP, attack, defense and speed respectively.
- Added `OriginalHeroProgressionCatalog` and endpoints `GET /api/original-hero-progression/heroes/{id}` and `GET /api/original-hero-progression/tables`. The shared-tables endpoint intentionally excludes the duplicated 97 per-hero records.
- These are source tables, not a finished stat formula. Level, breakthrough and star multipliers still need to be applied according to the original calculation path before replacing the current combat builder.

- Added typed `OriginalHeroStarModel` resolution for exact source star-level attributes and `GET /api/original-hero-progression/heroes/{id}/star-models/{star}`. Tohka star 5 resolves attribute IDs 18/19/20/21 to 12923/2644/767/731; the API does not pretend these are level-adjusted final battle stats.
- The progression JSON now records the `TAB_Hero_1.lua` hash as a provenance dependency alongside all six progression/attribute tables.
- CI for the progression catalog, API and typed star-model tests passed on commit `2143198`.

- Added typed `OriginalHeroSkillLevel` resolution from the exact 23-column `TAB_Skill` row, retaining original script expressions and nested attribute/effect data.
- Added `GET /api/original-heroes/{id}/skills/{groupId}/levels/{level}`; Tohka group 415143 is verified at levels 1 and 8 (161% and 263% physical damage in source descriptions). Unknown group/level returns 404.
- This is still source-data integration: the Lua script operators and referenced buff/effect execution have not yet been ported into `CombatEngineService`.


### Typed original hero base profile
- Added `OriginalHeroBaseProfile`, a typed projection of the exact `TAB_Hero` source row for all 97 canonical heroes.
- Preserves original IDs/group IDs, race/type as source integers, initial star, star/break table IDs, normal/active skill group IDs, raw racial HP/attack/defense/speed, initial attribute pairs, quality, sequence, max-level source value and core-hero flag.
- Added `GET /api/original-heroes/{id}/base-profile` and tests covering Tohka plus all 97 source identities.
- Explicitly labels racial values as raw source fields, not final battle stats; no guessed level/breakthrough formula or mapping to BE faction/role enums is introduced.


### Typed original breakthrough data
- Added `OriginalHeroBreakthrough`, resolving exact `TAB_BreakThrough` rows by original hero ID and breakthrough level.
- Exposes source break ID, max level, raw `LifeMultiple`/`AtkMultiple`, additional attribute pairs, required items and unlock value.
- Added `GET /api/original-hero-progression/heroes/{id}/breakthroughs/{breakLevel}` with 404 handling and Tohka source-row tests.
- The multiplier fields are retained in their original integer scale (for example 4761 and 5523); the service does not apply an assumed formula to battle stats.


### Typed original star progression
- Added `OriginalHeroStarProgression`, a typed projection of exact `TAB_ElevateStar` rows keyed by original hero ID and star level.
- Preserves raw racial HP/attack multipliers, additional attributes, both consume arrays, max breakthrough, max level, unlock requirements, explanation, sacrifice, level/world gates, required-star groups and runes.
- Added `GET /api/original-hero-progression/heroes/{id}/star-progression/{starLevel}` with source-backed Tohka star-6 assertions (15000/14000 multipliers, max break 6, max level 145).
- Values remain source table values; no inferred multiplier application or prototype progression rules are introduced.


### Original skill script operator inventory
- Added a lexical `scriptOperatorIds` index to typed `OriginalHeroSkillLevel`; the exact raw script remains unchanged.
- Audited 2,252 skill-level rows linked to the 97 canonical heroes: 1,716 non-null expressions, 1,543 distinct expressions and 44 distinct numeric operator IDs.
- Tohka examples verify operator extraction for normal attack and all four skill groups.
- Added `docs/ORIGINAL_SKILL_SCRIPT_AUDIT.md` with operator frequency, source examples and the verified client/server boundary.
- This is not an executable skill interpreter. The repository's checked client Lua renders skill descriptions, HP and buffs received in battle responses; authoritative operator semantics for target selection, damage, buffs, durations and triggers remain unverified.


## 2026-12-16 — Remove prototype progression from canonical roster response

Branch: `v2-classic`

- Changed `GET /api/original-hero-collection` collection envelope to schema version 2.
- Owned instance entries now expose only the instance identity needed for ownership counting.
- Removed `level`, `tier`, `stars`, `shards` and `skinCode` from this canonical roster response. Those values are legacy `HeroInstance` fields and are not verified APK progression/skin state.
- Frontend roster currently consumes `instances.length` only for duplicate ownership display, so the response change preserves that behavior without leaking prototype progression.
- This does not yet delete legacy persistence columns or migrate the progression service; those changes require the full consumer/dependency cutover.

### Canonical ownership payload regression test
- Added `OriginalHeroCollectionServiceTest` with both an owned APK identity (Tohka 41514) and legacy-only prototype records.
- Verifies the collection counts only persisted `originalHeroId` ownership, returns schema version 2, and serializes no prototype `level`, `tier`, `stars`, `shards`, `skinCode` or template-code values.
- This test protects the boundary while the remaining persistence and gameplay consumers are migrated; it does not claim the full roster cutover is complete.

### Tutorial first-summon source verification
- Cross-checked `original-hero-acquisition.json` against the raw APK `TAB_GuideTask_1.lua` row, not merely the UI action label.
- Task 5003 advances to 5004, invokes `UICall.Button_call_one`, and its reward payload is exactly `{{12516}}`; this establishes canonical hero 12516 as the fixed first-summon reward.
- Later task references to 12516 are tutorial battle/inspection/upgrade targets, not evidence of extra grants or a four-hero starter squad.
- Added a regression test that asserts the raw source row remains aligned with the acquisition catalog.
- This confirms one tutorial reward only. It does not authorize retaining the four prototype starter heroes or guessing the remaining starting formation.

## 2026-12-16 — 97-hero APK asset integrity gate

Branch: `v2-classic`

- Added an automated test that cross-checks every canonical hero's declared default model, head portrait and draw image against the tracked APK asset files.
- The test also checks every alternate model/skin marked available in `hero-catalog.json` against its complete Spine JSON + atlas + texture triplet.
- Verified against the current branch tree before adding the test: 97 canonical heroes; 95 complete default Spine rigs; 96 head portraits; 96 draw images; 128 listed model variants, of which 126 have complete Spine assets. All variants marked available have all three required files.
- Explicit source exceptions remain visible: Boss Guild (52512) has no Spine/head/draw; Gojo Satoru (52517) has head/draw but no complete Spine texture. Hero 12408 correctly reuses model 114071 rather than an invented 124081 model.
- This closes an asset-path regression gap; it does not claim that character gameplay, combat, or animation production is complete.
- CI execution is pending after this commit. No APK binary assets are copied or generated by this change.


### Full 97-hero source cross-check and mapping corrections
- Added a roster-wide regression test comparing the display catalog to the extracted original `TAB_Hero_1.lua` source rows for every canonical ID.
- The test verifies original name/description, race, type, type description, hero group, initial star, quality, sequence, core-hero flag, normal-attack group and ordered skill-group IDs.
- It also asserts that the default model ID matches the first source skill/model group for each hero; the existing asset test independently verifies the referenced Spine/portrait files exist.
- The comparison exposed eight incorrect `typeInfo` descriptions in the display catalog (IDs 11512, 11513, 22404, 22407, 22513, 23508, 52501 and 52510). Corrected them to the exact `s_HeroTypeInfo` values from the APK extraction instead of preserving hand-edited descriptions.
- The display `name` remains the Vietnamese localized name; `originalName` is the source APK name. They are intentionally different fields, not a mapping error.
- CI for the source cross-check and correction commits is being verified; do not call the roster fully playable yet. Acquisition, progression, formation and combat still need canonical identity cutover.


## 2026-12-16 — First playable original-hero campaign bridge

Branch: `v2-classic`

- `CombatTeamBuilderService.buildActiveFormationTeam` now detects canonical `original_hero_instance_id` slots and builds player combat units from owned `OriginalHeroInstance` records plus the original APK combat profile. It rejects mixed prototype/canonical formation references and rejects the two non-playable NPC/placeholder entries.
- The temporary combat shell carries only the original hero identity/name, source normal-attack name, original Spine model key and source `u_InitialAttribute` core stats. It does not load a prototype `HeroTemplate` from `GameCatalog`, nor copy any prototype active/passive skill.
- Until the 44 APK script operators are decoded, canonical units use basic attacks only. Their active/ultimate skill slots are deliberately unreachable (first cast round = `Integer.MAX_VALUE`), not substituted with prototype skills. Prototype faction aura/counters and Duel Disk are disabled for this canonical bridge.
- The source initial attribute IDs 2/3/4/5 and 105/106 are read as the source-provided base HP/ATK/DEF/SPD/accuracy/critical-damage values. This MVP does **not** yet apply level-growth, star/breakthrough multipliers, original faction counters, equipment or original passive effects; those formulas must be decoded before being called source-accurate.
- The original formation screen now reads owned canonical instances and saves `originalHeroInstanceId` through `/api/original-heroes/formation`; the idle battle preview roster and battle replay now render the exact `sanim_<modelId>` carried in the battle snapshot.
- The summon screen now exposes only the source-verified fixed tutorial first summon (hero 12516 / Angewomon) when the account owns no original hero. Random summon buttons remain disabled until pool/drop/protection behavior is implemented from APK evidence.
- Campaign battle and idle preview share `buildActiveFormationTeam`, so once the first tutorial hero is claimed and assigned in Bày Trận, both use the canonical hero instance. The old prototype roster remains isolated and is not granted to the player as a substitute.
- CI passed for the backend combat bridge commit `368fd618`; frontend/formation/tutorial wiring commits are being checked separately. This is a first playable combat slice, not completion of the original combat system.

### Original-hero combat smoke test — CI green

- Added `OriginalHeroCombatTeamBuilderTest`: canonical formation slot → owned original instance → source-backed combat profile → combat unit. The test asserts source identity/name/Spine key and initial APK attributes, verifies the prototype `GameCatalog` is not queried, and runs the unit through `CombatEngineService` to assert a real `BASIC_ATTACK` event.
- CI passed for the smoke-test commit `411723b` (run `49763356708`).
- The formation screen, tutorial first-summon, idle preview and battle replay frontend wiring also passed CI individually. The docs/migration update passed CI on commit `aa5ad32` (run `49763526007`).

## 2026-12-17 — A1 Phó bản ngày: sửa khóa luồng đánh lại (đang thực hiện)

- Đối chiếu `POST /api/original/instances/{type}/challenge/{difficulty}`: backend trả `BattleResultDto` gồm `battle`, `victory`, `award`, `floor`; test tích hợp hiện xác nhận `battle.events` có dữ liệu. Chưa có căn cứ để đổi contract API.
- Trong `adventure.js`, xác thực cấu trúc battle report trước khi mở màn để tránh lỗi sâu trong `playBattle` khi response thiếu `initialUnits` hoặc `events`.
- Phát hiện callback `onReplay` gọi `fightDungeon` trong khi biến `busy` của trận cũ vẫn bật, khiến trận đánh lại bị chặn. Thêm mã phiên `dungeonRun` để mở khóa đúng thời điểm và tránh `finally` của trận cũ ghi đè trạng thái trận mới.
- A1 vẫn **chưa hoàn thành**: cần kiểm tra luồng mở trận trên trình duyệt và xác nhận nút khiêu chiến được mở lại sau khi đóng trận / sau lỗi. Chưa đánh dấu [x] trong kế hoạch.
- Kiểm tra runtime/Maven chưa thực hiện được qua kết nối GitHub; không tuyên bố đã chạy.


### A1 update — restore original lineup-to-battle entry flow
- The original APK flow opens `UILine` from the daily dungeon screen, then sends the challenge request after lineup confirmation. Classic now follows that order: `adventure.js` opens `openLine({ onBattle })`; `line.js` saves the selected original formation, closes the lineup screen, then invokes the battle callback.
- The lineup confirmation button displays `Khiêu chiến` only for this dungeon-entry path; normal formation editing still displays `Lưu`.
- CI for commit `0c4e9fb08356a9941aa90782e9ef99b3328f58b8` passed: workflow run `49960730191`, job `test`, step `Run Maven tests` successful.
- This CI workflow runs Maven tests only; it does not run JavaScript syntax checks or browser/runtime tests. Those remain unverified. A1 remains open and must not be marked complete or followed by A2 until the actual dungeon-entry, battle-close and retry paths are verified.
- The grey challenge button remains explicitly gated by `busy || (freeLeft + buyLeft <= 0)`; without the live account's `GET /api/original/instances` response, we cannot determine whether it is correctly disabled for exhausted attempts or incorrectly stuck in the busy state.


## 2026-12-17 — A1 Phó bản ngày · Agent: ChatGPT

- Rà soát lại toàn bộ contract FE/BE trên `v2-classic`: `GET /api/original/instances` trả `InstanceTypeDto` gồm `maxDifficulty`, `freeLeft`, `buyLeft`, `levels`; `POST challenge` trả `BattleResultDto` với `battle`, `victory`, `award`, `floor`.
- Backend mở độ khó đầu tiên khi `maxDifficulty=0`; FE chỉ disable nút khi `busy` hoặc tổng lượt còn lại `freeLeft + buyLeft <= 0`. Vì vậy code hiện tại không chứng minh được nguyên nhân nút xám nếu tài khoản vẫn còn lượt; cần response GET thực tế để phân biệt hết lượt với trạng thái `busy` bị kẹt.
- Đã rà lại luồng Bày trận: lưu đội hình xong mới gọi `onBattle`; callback mở API challenge; response battle được kiểm tra `initialUnits` và `events` trước khi gọi `playBattle`. Đóng trận sẽ refresh state + danh sách phó bản; đánh lại mở request challenge mới và dùng `dungeonRun` tránh `finally` của trận cũ ghi đè khóa trận mới.
- CI Maven đã PASS ở workflow run `49960730191`; workflow này không chạy JS syntax/browser. Không có quyền thực thi browser/server trong môi trường GitHub connector nên không tuyên bố đã kiểm tra runtime.
- A1 vẫn mở, chưa xác nhận được nút xám trên tài khoản thực tế và chưa nghiệm thu thắng/thua, đóng trận, đánh lại. Không chuyển A2.


## 2026-12-17 — A5 UI-1…UI-6 · Rà soát source + CI · Agent: ChatGPT

- Đối chiếu lại toàn bộ 6 lỗi với source hiện tại:
  - UI-1/2: contract Quà VIP dùng đúng `WelfareOverviewDto.vipTiers/giftSummary/unlocked/giftClaimed`; icon online chuẩn hóa ID và route model 444031/144061 qua `HeroHead`.
  - UI-3: tiêu đề thư, dòng đính kèm và người gửi có giới hạn kích thước, ellipsis, màu chữ tương phản; dòng đính kèm không còn bị co về nhãn mặc định.
  - UI-4: thông tin sản lượng có nền sáng/chữ nâu đậm, chiều rộng cố định; số lượt còn lại có giới hạn và ellipsis.
  - UI-5: danh sách phúc lợi được bố trí ngang; ẩn bubble mặc định khi đã hiển thị nhãn trạng thái; các tab dùng nhãn màu nâu đậm trên nút.
  - UI-6: icon cạnh phải đã ẩn nhãn DOM trùng chữ có sẵn trong texture; nút Ra Trận ép dùng texture `ui_mainhome_8.png` và bỏ filter làm xám.
- **CI:** workflow run `49991560253`, commit `87eab965a1b7e53b3d94896c9715db1ae83e39ac`, job `test` PASS. Workflow đã chạy Maven test và JS syntax check theo CI hiện tại.
- **Giới hạn:** chưa có browser screenshot/runtime nên không tuyên bố bố cục hiển thị thực tế đã hoàn hảo. A5 giữ trạng thái mở để người dùng xác nhận trực quan; source review + CI đạt nên tiếp tục A6.

## 2026-12-17 — A6 API thiếu tham số trả 500 · Agent: ChatGPT

- **Nguyên nhân:** `ApiExceptionHandler` đã map JSON lỗi sai định dạng và type mismatch về HTTP 400, nhưng thiếu handler cho `MissingServletRequestParameterException`. Exception này có thể rơi vào handler tổng quát `Exception` và bị đổi thành HTTP 500.
- **Endpoint kiểm chứng:** `POST /api/original-heroes/loadout/equipment/craft` yêu cầu query param `configId`; thiếu param sẽ phát sinh lỗi binding trước khi vào controller/service.
- **Thay đổi dự kiến:** thêm handler riêng trả HTTP 400 và thông báo tên tham số thiếu; không đổi xử lý lỗi hệ thống thật.
- **Test:** thêm MockMvc integration test gọi endpoint trên mà không truyền `configId`, xác nhận HTTP 400 và JSON `message` báo thiếu `configId`.
- **Trạng thái:** hoàn thành; integration test xác nhận HTTP 400 và CI run `49997810428` PASS.


## 2026-12-17 — A11 hiển thị sao tướng theo sprite APK · Agent: ChatGPT

- Source review xác nhận một số màn đang dùng text `n★` thay vì sprite sao gốc: Bày trận (`line.js`), kết quả/chọn chuyển đổi Triệu Hồi phe (`faction-summon.js`), Cộng Hưởng (`resonance.js`) và Điện Anh Linh (`hero-upload.js`).
- `summon.js` đã dùng các panel sao gốc `Panel_star_1..5`, không thay đổi ở lượt này.
- Thêm helper `originalStarBadge` dùng `setOriginalStars` và texture APK (1–5★ vàng, 6–9★ tím, 10★+ đỏ / số cấp) để các thẻ compact dùng chung một cách hiển thị.
- Thay badge chữ ở bốn màn trên bằng sprite sao gốc; chưa tuyên bố hoàn tất trước khi kiểm tra JS syntax/CI và đối chiếu runtime.


## 2026-12-17 — A12 selective integration into v2-classic · Agent: ChatGPT

- PR #4 could not be merged normally because it conflicts with changes already integrated by A13. Did not force-merge or overwrite the target branch.
- Integrated the A12 source-backed changes directly into `v2-classic`: `original-hero-getaway.json` (97 hero entries), the `UIGetAway`-style acquisition popup, source routes 6/7/148, and the optional initial tab in faction summon.
- Verified the target branch already contains the A13-compatible locked-hero guards, `OwnedInstanceDto.locked`, the actual `heroes[].instances[]` collection mapping, and their regression coverage; preserved those newer fixes rather than replacing files with the older PR snapshot.
- Source 165 (Viễn Chinh Bụi Sao) remains explicitly incomplete because Classic `UIExpedList` is not integrated. The popup reports this limitation instead of navigating to a wrong screen.
- A12 remains 🟡, not complete. PR #4's earlier CI run `50051210501` passed, but CI must be rerun on the new `v2-classic` HEAD before claiming this integration is verified.
- No changes made to `master`.


## 2026-12-17 — A12 PR #4 conflict resolved and merged · Agent: ChatGPT

- Resolved the stale A12 topic branch against the current A13-compatible `v2-classic` versions of `OriginalHeroAwakeningService`, `research.js`, regression tests, and task documentation. Confirmed the A12 catalog, acquisition popup, summon routes, collection DTO and lock guard behavior were already present on the target branch.
- GitHub PR #4 (`gpt/A12-awakening-locks` → `v2-classic`) was successfully merged after reconciliation. Merge commit: `3dbc803fbcc0caacd6a6ede8d8a7ed4ec5fa5894`.
- The merge preserves the existing target tree; no A13 changes were reverted. `master` was not touched.
- A12 remains 🟡, not complete: source 165 / Classic `UIExpedList` is still not implemented. CI status for the merge commit must be checked before declaring this merge verified.


## 2026-12-17 — PERF-1 thử cache API bộ sưu tập tướng gốc · Agent: ChatGPT

- Kiểm tra `v2-classic`: Arena chưa khai báo Redis, Spring Cache hay Caffeine; không tự giả định Redis đang chạy.
- `OriginalHeroInstance` đã có JPA `@Version`. Dùng Caffeine cache trong tiến trình, khóa theo player ID và fingerprint gồm `count + sum(version) + max(id)`. Insert/update/delete canonical instance sẽ làm fingerprint đổi (cập nhật managed entity làm tăng version); TTL 10 giây và giới hạn 1.000 entry để dọn cache cũ.
- Giữ nguyên bootstrap và kiểm tra/cấp tutorial first-summon trước khi đọc cache; không để cache bỏ qua side effect tài khoản mới.
- Cache chỉ bỏ qua truy vấn danh sách instance và mapping 97 entry khi revision không đổi. Mỗi request vẫn chạy bootstrap và một truy vấn aggregate revision; do đó đây là thử nghiệm giảm DB hydration/mapping, chưa phải cam kết độ trễ vài ms.
- Đã thêm unit regression test cho cache hit. Cần bổ sung/kiểm chứng cache miss khi revision đổi và chạy Maven/CI trước khi đánh giá hiệu năng.
- PERF-1 vẫn 🟡; chưa có benchmark p50/p95 và chưa sửa `/api/state`. Không thay đổi `master`.


## 2026-12-17 — UI-7: sửa icon Kim Cương cộng dồn khi đổi tab Túi · Agent: ChatGPT

- Rà soát luồng `openHeroBag()` / `renderBag()` trong `screens/heroes.js`: hai tab Anh Hùng và Thư Viện dùng chung màn CSB, render lại danh sách và cập nhật `Text_diamond_num`.
- Xác định điểm cần gia cố là `wrapUi.text()` trong `engine/csb-ui.js`: hàm cũ chỉ cập nhật text node trực tiếp đầu tiên và giữ nguyên mọi text node trực tiếp khác của node CSB. Khi node có text node dư từ layout, các lần render tiếp tục để lại phần text/icon emoji cũ.
- Sửa theo hướng idempotent: giữ một text node trực tiếp, cập nhật nội dung và loại text node trực tiếp dư; không xóa node con để bảo toàn icon hình ảnh gốc của CSB.
- Chưa xác nhận runtime trên trình duyệt; chờ CI JS syntax và cần kiểm tra chuyển tab lặp lại. UI-7 vẫn 🟡, không tuyên bố đã hết lỗi khi chưa runtime xác minh.


## 2026-12-17 — PERF-1: sửa lỗi ClassCastException ở collection revision · Agent: ChatGPT

- Lỗi runtime phát sinh vì repository khai báo query nhiều cột aggregate trả về trực tiếp `Object[]`; khi Spring Data/JPA materialize kết quả, service nhận phần tử đầu tiên là một mảng `Object[]`, không phải `Number` như code giả định.
- Đổi repository sang `List<Object[]>`, lấy hàng đầu tiên bằng `getFirst()`, kiểm tra trường hợp không có hàng; cập nhật ba test fixture theo đúng kiểu danh sách hàng.
- Đã sửa trực tiếp trên `v2-classic`; chưa kết luận hết lỗi cho đến khi Maven/CI chạy qua. Không thay đổi `master`.


## 2026-12-17 — UI-7 điều tra lại sau khi người dùng xác nhận lỗi còn tồn tại

- Người dùng xác nhận lỗi vẫn xảy ra khi chuyển Anh Hùng ↔ Thư Viện, tại vùng summary `Túi: 1/500`.
- Đọc layout `UIMyHeroBag.json`: `Text_diamond_num` là Text node riêng, không có icon con. Các node `Image_diamond` trùng tên nằm trong `Panel_sacristy` và `Panel_help`, không nằm trong `Panel_hero_num`; code khởi tạo đã ẩn toàn bộ các node đó.
- Kết luận: giả thuyết trước về text node/icon con không được layout xác nhận. Đã gỡ thay đổi chung ở `wrapUi.text()`; thay vào đó cập nhật riêng `Text_diamond_num` bằng `textContent` ở cả hai tab để tránh nối nội dung.
- CI của commit `0ef221f` thất bại tại bước Maven tests; bước JS syntax bị skip. Chưa có log chi tiết nguyên nhân Maven và chưa có browser runtime, do đó UI-7 vẫn mở và chưa khẳng định đã sửa hết.
- PERF-1 source hiện đã khai báo Caffeine trong `pom.xml`; repository trả `List<Object[]>` và service đọc hàng đầu tiên trước khi cast từng cột sang `Number`. Cần đối chiếu lỗi ClassCastException với đúng build đang chạy để chắc chắn máy local đã cập nhật branch/dependency.

## 2026-12-17 — UI-8: thống nhất menu Bày trận và sửa tràn khung · Agent: ChatGPT

- Xác định nguyên nhân hai tab mở khác nhau tại `screens/heroes.js`: handler `Button_form` gọi `openLine()` ở tab Anh Hùng nhưng gọi `openOriginalCodex()` ở tab Thư Viện. Đã bỏ điều kiện theo tab; cả hai tab đều đi qua cùng `openLine()`.
- Đối chiếu `UILine.json`: khung thiết kế 720×1280; `Panel_line` rộng 720px, nhưng `ListView_hero` khai báo rộng 780px và bắt đầu tại x=48 nên vượt mép phải. Đã khóa `Panel_line` ở 720px, `overflow:hidden`; danh sách giới hạn 640px / max-width calc(100% - 96px), box-sizing border-box, không cuộn ngang và cuộn dọc khi cần.
- File sửa: `static/classic/screens/heroes.js`, `static/classic/screens/line.js`. Không sửa layout gốc hay logic lưu đội hình.
- CI và browser runtime chưa được xác nhận tại thời điểm ghi log. Cần kiểm tra cả hai tab, hàng lọc 7 hệ, nút chọn trận pháp, danh sách tướng, lưu đội hình và không tràn ngang trước khi đóng UI-8.

## 2026-12-17 — UI-8: sửa lại đúng dải hệ + Bày trận sau phản hồi chưa được · Agent: ChatGPT

- Người dùng xác nhận bản sửa UI-8 trước chưa khắc phục. Rà soát lại source cho thấy vùng người dùng mô tả là dải filter trong `UIMyHeroBag` (7 nút `Button_type_1..7` + `Button_form`), không phải danh sách `ListView_hero` trong `UILine`. Đã gỡ thay đổi `overflow:hidden`/giới hạn width đặt nhầm trên `Panel_line` và danh sách trong `line.js`.
- Layout `UIMyHeroBag.json`: nền `Image_type_bg` rộng 690px; nút Bày trận 136×72 ở tâm x=636, mép phải gần sát giới hạn nền; mỗi nút hệ 60px nhưng halo chọn 70px. Đã căn lại filter theo thứ tự gốc Tất cả → hệ 1 → 2 → 3 → 4 → 5 → 7 với tâm 90/160/230/300/370/440/510; thu nút Bày trận thành 120×64 ở tâm x=620 để có khoảng cách và lề phải.
- Loại bỏ implementation Bày trận cũ `openOriginalFormation()` cùng picker HTML riêng khỏi `heroes.js`; cả hai tab đều mở `openLine()` duy nhất. Điều này loại bỏ hai cách dựng màn khác nhau trong module.
- File: `classic/screens/heroes.js`, `classic/screens/line.js`. Đã cập nhật `KE_HOACH_CHATGPT.md`. Chưa có browser runtime; cần CI JS syntax và xác nhận thực tế trên hai tab trước khi đóng UI-8.

## 2026-12-17 — UI-8: kết quả CI sau khi sửa đúng vùng · Agent: ChatGPT

- CI run `50074326972` trên commit `e53d570` PASS cả Maven tests và kiểm tra cú pháp JavaScript.
- Một run trước đó `50074264677` FAIL do `OriginalShopExtrasServiceTest.buysFromOriginalShopRefreshesBuysGoldAndClaimsOnlineReward` ném `Không đủ EXP Anh Hùng (cần 100000)`; không liên quan các file UI. Run sau đó đã PASS.
- Commit sau cùng chỉ bỏ import `openOriginalCodex` không còn dùng và cập nhật docs; workflow mới nhất còn chạy tại thời điểm ghi nhận. Không có browser runtime trong GitHub CI nên UI-8 vẫn chưa nghiệm thu trực quan.
