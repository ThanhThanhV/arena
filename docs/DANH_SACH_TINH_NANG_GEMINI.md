# Danh sách tính năng cần có + ảnh hưởng tích hợp — giao Gemini từng tin nhắn

> Lập 2026-12-19 (Claude), quét lại client gốc. Thông tin lấy từ:
> - màn `UI*.lua`
> - message `MSGID_*_REQ` mà client gửi
> - bảng `TAB_*` mà client đọc
> - luật `UIRule {id}` mà màn mở
>
> **Cách dùng:**
> 1. Gửi **Tin nhắn 0** một lần.
> 2. Mỗi lần gửi **một mục `### Fxx`**, copy nguyên khối mục đó, kèm câu: *"Làm mục Fxx trong docs/DANH_SACH_TINH_NANG_GEMINI.md"*.
> 3. Làm theo thứ tự trong bảng tổng (cột "Thứ tự"). Mục có cột "Phụ thuộc" thì làm mục kia trước.
>
> Đường dẫn gốc: `G = C:\Users\ADMIN\Downloads\game\assets\src` (bản trong repo: `src/main/java/com/academy/arena/game/assets/src`).
>
> Ký hiệu trạng thái:
> - ✅ có, theo gốc
> - 🟡 có nhưng prototype hoặc thiếu
> - 🔵 có BE, thiếu FE
> - ⬜ chưa có

---

## Tin nhắn 0 — gửi Gemini một lần đầu phiên

```
Mày làm trên repo academy-arena (nhánh v2-classic), tái hiện game Học Viện Bá Vương (HVBV).
Bản gốc: C:\Users\ADMIN\Downloads\game\assets\src (app/**/UI*.lua client, data/TAB_*.lua bảng,
*_pb.lua giao thức, report_* báo cáo trận thật).
Đọc và tuân thủ: docs/chatgpt-skills/01 → 07 (bỏ phần git/PR của ChatGPT), docs/DANH_SACH_TINH_NANG_GEMINI.md
(phần "Tích hợp chuẩn" I1–I15), docs/BE_ORIGINAL_AUDIT.md, docs/TONG_HOP_CHUC_NANG_HVBV.md.
Từ giờ tao sẽ gửi từng mục Fxx. Với mỗi mục:
1. Đọc các file gốc trong mục, ghi bảng "Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn" + QUY ƯỚC vào
   docs/BE_ORIGINAL_AUDIT.md.
2. Làm BE + FE. BE logic giống gốc, FE dùng layout CSB gốc (openHvbvScreen), chữ tiếng Việt, câu thông báo
   theo TAB_Describe.
3. Xử lý ĐỦ các điểm "Ảnh hưởng / tích hợp" của mục (theo I1–I15).
4. Chạy mvn -B test, node --input-type=module --check file JS đã sửa, chép file tĩnh sang target/classes,
   mở http://localhost:8080 thử.
5. Cập nhật TONG_HOP_CHUC_NANG_HVBV.md, AI_WORKLOG.md. Báo tao: đã làm gì, QUY ƯỚC mới, tao cần thử gì.
Luật: không bịa số liệu (không có nguồn → QUY ƯỚC); không xóa/đổi tên bảng/cột DB; không checkout/reset/stash;
không commit trừ khi tao bảo; không đụng file ngoài phạm vi mục; VIP = 0; không làm nạp tiền / liên server.
Trả lời "ok" rồi đợi mục đầu tiên.
```

---

## Tích hợp chuẩn (I1–I15) — mỗi mục ghi mã nào bị ảnh hưởng

| Mã | Điểm tích hợp | Chỗ trong code | Phải làm gì khi một tính năng chạm vào |
|---|---|---|---|
| **I1** | Vật phẩm / tiền tệ / rơi đồ | `OriginalRewardService`, `OriginalItemCatalog`, `OriginalDropService`, `original-items.json`, `original-drops.json`, `screens/itemtips.js`, `screens/bag.js` | Thưởng / chi phí đi qua `grant` / `addStack`; tiền tệ mới là ID `TAB_Item` trong túi gốc; DropID mới phải có trong `original-drops.json` (thêm vào tập `want` của `hvbv_original_tables.py`); vật phẩm mới phải dùng / bán / xem tips được trong Túi |
| **I2** | Chỉ số & lực chiến tướng | `OriginalHeroStatCalculatorService`, `OriginalHeroRuntimeProfileService`, `CombatTeamBuilderService` | Hệ nào cộng thuộc tính (trang bị, Thần Khí, Totem, Thánh Vật, Hảo Cảm, Kỹ năng Guild…) phải cộng vào đây theo `TAB_Attribute`. Lực chiến hiển thị (màn tướng, đội hình, Ra Trận) đổi theo |
| **I3** | Chiến đấu | `OriginalMonsterBattleService`, `CombatEngineService`, `OriginalHeroSkillAdapter`, `screens/battle.js` (`playBattle`) | Quái theo `TAB_Monster` / `TAB_MonsterEX`; nền trận `FightGround`; trả `BattleReportDto` để FE phát. Hệ có kỹ năng trong trận (Thần Khí, Duel Disk, Totem…) phải vào engine |
| **I4** | Đội hình | `OriginalHeroFormationService`, `formation_slots`, `screens/line.js` | Gốc có **nhiều đội hình theo chế độ** (`LINEUP_SAVE` + type). Chế độ cần đội riêng (Đấu Trường phòng thủ, Mê Cung, Viễn Chinh…) → thêm loại đội hình, không đè đội Ra Trận |
| **I5** | Nhiệm vụ / thành tựu | `OriginalMissionService`, `TAB_DailyMission` / `TAB_Achievement` / `TAB_MainTask` / `TAB_MainQuest` | Hành động có `Type` nhiệm vụ → ghi tiến độ. Tra Type trong bảng nhiệm vụ |
| **I6** | Mở chức năng | `TAB_OpenShow`, `TAB_Adventure.OpenLv`, `TAB_GlobleValue`, `TAB_OpenSystem` (quà mở); `main.js` (nút Thành Chính), `screens/adventure.js`, `screens/hook.js` | Khóa theo cấp như gốc (nút xám + câu thông báo gốc); BE cũng chặn |
| **I7** | Reset ngày / tuần | `util.GameTime`, cột `resetDate` trong state | Lượt / mua lượt / làm mới reset đúng mốc luật `TAB_Rule` (thường 0h) |
| **I8** | Chấm đỏ | `main.js` (Thành Chính), `UIMainHome`, `screens/heroes.js` | Có việc nhận được (thưởng, lượt miễn phí) → chấm đỏ trên lối vào như gốc |
| **I9** | Cửa hàng riêng | `OriginalShopExtrasService` (`TAB_Shop` / `TAB_Goods`), `screens/misc.js` (`UIShopCentre`) | Chế độ có tiền tệ + tiệm riêng (Đấu Trường, Guild, Tầm Bảo, Mê Cung…) → tab cửa hàng `TAB_Shop` tương ứng |
| **I10** | Dọn Guest | `GuestCleanupService` | Entity / bảng mới theo người chơi → đăng ký `deleteByPlayerId` |
| **I11** | Xếp hạng | `RankService`, `screens/rank.js` (`UIRank`) | Chế độ có bảng xếp hạng (`RANKING_INFO` type…) → thêm loại xếp hạng |
| **I12** | Thư / thưởng định kỳ | Thư (F05) | Thưởng xếp hạng ngày / mùa gửi qua thư như gốc |
| **I13** | Tướng gốc bị tiêu hao / khóa | `OriginalHeroAwakeningService` (khóa, gỡ đội hình, gỡ Cộng Hưởng), `OriginalHeroInstanceProgressionService` | Hệ nào ăn / đổi / gửi tướng → tôn trọng khóa (`hero_locked`), gỡ khỏi đội hình / Cộng Hưởng, hoàn tài nguyên như gốc |
| **I14** | Phát lại trận | `PLAYER_PLAY_BACK` / `WARREPORT_*`, F37 | Chế độ có xem lại trận → lưu báo cáo |
| **I15** | Tài liệu | `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`, `AI_WORKLOG.md` | Luôn cập nhật |

---

## Bảng tổng

| Thứ tự | Mã | Tính năng | Trạng thái | Phụ thuộc |
|---|---|---|---|---|
| 1 | F01 | Ổn định nền: 2 test APK, lỗi 500 → 400, phó bản không hiện trận | ✅ | — |
| 2 | F02 | Đội hình gốc + tân thủ 100% tướng gốc | ✅ | F01 |
| 3 | F03 | Ra Trận / ải / treo máy: lực chiến quái, marker bản đồ, quà vượt ải | ✅ | F02 |
| 4 | F04 | Nhiệm vụ ngày / thành tựu / nhiệm vụ chính: đếm tiến độ | ✅ | F02 |
| 5 | F05 | Thư | ✅ | — |
| 6 | F06 | Phúc Lợi (điểm danh, quà online, VIP, giftcode) | ✅ | F05 |
| 7 | F07 | Túi đồ gốc (tách prototype) | ✅ | F02 |
| 8 | F08 | Màn tướng: các phần đã có cần rà (Dưỡng, Trang bị, Thức Tỉnh, Tái sinh, Skin, Đồ Giám) | ✅ | F02 |
| 9 | F09 | Ấn Ký (Phù Văn) + đúc / đúc lại / tinh luyện | ✅ | F07 |
| 10 | F10 | Thiên Phú | ✅ | F08 |
| 11 | F11 | Bảo Khí (Treasure) + Tầm Bảo | ✅ | F07 |
| 12 | F12 | Giải Phóng 13★→23★ | ✅ | F08 |
| 13 | F13 | Tháp: Tháp Vô Tận / Tháp Hệ / Cung Hades | ✅ | F02 |
| 14 | F14 | Phó bản ngày (FE) | ✅ | F01 |
| 15 | F15 | Đấu Trường | ✅ | F02, F05 |
| 16 | F16 | Thám Hiểm (thay Bounty) | ✅ | F02 |
| 17 | F17 | Săn Boss (Tấn Công Thứ Nguyên) | ✅ | F02 |
| 18 | F18 | Đúc trang bị: ghép / nung chảy / lịch sử | ✅ | F07 |
| 19 | F19 | Nghiên Cứu + Xuyên Không | ✅ | F08 |
| 20 | F20 | Cộng Hưởng | ✅ | F08 |
| 21 | F21 | Điện Anh Linh | ✅ | F08 |
| 22 | F22 | Thần Khí | ✅ | F02 |
| 23 | F23 | Duel Disk + Thẻ Bài | ✅ | F07 |
| 24 | F24 | Guild | ✅ | F05 |
| 25 | F25 | Lệnh Thợ Săn / Chiến Lệnh / Huy hiệu Thợ Săn (thay Battle Pass) | ✅ | F04 |
| 26 | F26 | Bạn bè + Chat + Xếp hạng + Hồ sơ nhân vật | ✅ | — |
| 27 | F27 | Gỡ 19 tướng prototype | 🟡 | F02–F26 |
| 28 | F28 | Totem (ô thẻ trên tướng) | ✅ | F08 |
| 29 | F29 | Thánh Đường / Thánh Vật | ✅ | F08 |
| 30 | F30 | Hảo Cảm + Hỗ trợ đổi tướng | ✅ | F08 |
| 31 | F31 | Đúc Hồn (≥10★) | ⬜ | F08 |
| 32 | F32 | Vũ khí độc quyền | ⬜ | F08 |
| 33 | F33 | Bổ Hoàn | ⬜ | F08 |
| 34 | F34 | Tùy tùng | ⬜ | F08 |
| 35 | F35 | Stand | ⬜ | F08 |
| 36 | F36 | Máy Dẫn Lực (Orbment) + Đấu Liên Thắng (Wins) | ⬜ | F08 |
| 37 | F37 | Video phát lại trận | ✅ | F15 |
| 38 | F38 | Khiêu Chiến Giới Hạn (Thí Luyện Vô Tận) | ⬜ | F02 |
| 39 | F39 | Xâm Lược Xeno (Conquer) | ⬜ | F02 |
| 40 | F40 | Thánh Điện Dũng Sĩ | ⬜ | F02 |
| 41 | F41 | Đảo Di Tích: Mê Cung Ảo Cảnh | ⬜ | F02 |
| 42 | F42 | Tấn Công Thứ Nguyên | ⬜ | F02 |
| 43 | F43 | Mê Cung Bàn Cờ | ⬜ | F02 |
| 44 | F44 | Thế Giới Hỗn Loạn | ⬜ | F02 |
| 45 | F45 | Trận Chiến Chén Thánh | ⬜ | F11 |
| 46 | F46 | Duel Kingdom (Vua Đấu Thẻ) | ⬜ | F23 |
| 47 | F47 | Tiếp Ứng (Hearten) | ⬜ | F08 |
| 48 | F48 | Viễn Chinh | ⬜ | F02 |
| 49 | F49 | Toàn Anh Hùng (Competition) | ⬜ | F02 |
| 50 | F50 | Phần phụ Ra Trận: Thợ Săn, Ant-Man (Multiple), Cấp Thế Giới, Offline, Mạnh Hơn | ⬜ | F03 |
| 51 | F51 | Quà mở hệ thống + quà lên cấp + 7/8 ngày | ⬜ | F04 |
| 52 | F52 | Hướng dẫn tân thủ | ⬜ | F02, F51 |
| 53 | F53 | Sự kiện (activity) — lập danh sách rồi làm từng sự kiện | ⬜ | F51 |

> Không làm (➖): nạp tiền / thẻ tháng / quà nạp; Võ Đạo + Đấu Trường cao cấp + Vua Chiến + Bang chiến + đấu giá (liên server — `martial/`, `ZONE_ARENA_*`, `FACTIONWAR_*`, `AUCTION_*`); bình luận / chia sẻ tướng.

---

## Chi tiết từng mục

### F01 — Ổn định nền (P0) — ✅ Hoàn thành (2026-12-19)
- **Làm:**
  - `OriginalHeroAssetMappingTest` và `OriginalHeroAcquisitionCatalogTest` dùng `Assumptions.assumeTrue(...)` khi thiếu thư mục APK.
  - `ApiExceptionHandler` thêm `MissingServletRequestParameterException`, `MethodArgumentTypeMismatchException`, `HttpMessageNotReadableException` → 400.
  - Phó bản ngày (`screens/adventure.js`): bấm Khiêu chiến → POST 200 nhưng không phát trận, nút xám mãi. Làm theo cách `screens/tower.js` → `startBattle` gọi `playBattle`.
- **Ảnh hưởng:** I3, I15.
- **Nghiệm thu:** `mvn -B test` xanh 100% (`298/298` pass, `2` skipped do thiếu biến đường dẫn APK); đã kiểm thử live trên `http://localhost:8080/` xác nhận đủ 6 loại phó bản ngày (`Vàng`, `EXP`, `Anh Hùng`, `Thần Khí`, `Ấn Ký`, `Lễ Vật`), mở `UILine` → phát trận `UIFight` → nhận thưởng & quay lại `UIAdventureDaily` mượt, nút không xám treo, `0` lỗi console/HTTP.

### F02 — Đội hình gốc + tân thủ 100% tướng gốc (P0) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/line/UILine*.lua`, `LINEUP_SAVE` / `LINEUP_LIST` (trong `*_pb`), `TAB_Arrangment` / `TAB_ArrangmentAtt` (trận pháp), `TAB_GuideTask` (bước tặng tướng).
- **Hiện trạng:**
  - Đội gốc trống thì `CombatTeamBuilderService` lấy tướng prototype (`SCI_AEGIS`…).
  - Tướng hướng dẫn 12516 không tự lên đội.
  - `PlayerBootstrapService` vẫn tạo 4 tướng prototype.
- **Làm:**
  - Đội trống → lỗi "Chưa bày trận" (mọi chế độ đánh), FE mở `UILine` (bổ sung cả `guild-original.js`).
  - Tặng tướng hướng dẫn → tự xếp ngay vào ô giữa (`slotIndex = 2`) của đội Ra Trận (loại `1`) nếu đội trống (`OriginalHeroAcquisitionService` → `OriginalHeroFormationService.ensureHeroDeployedIfEmpty`, QUY ƯỚC Q28).
  - Nick mới không tạo tướng prototype (`hero_instances = 0`).
  - Thêm khái niệm **loại đội hình** chuẩn `lineup_pb.LINEUPTYPE` (`OriginalLineupType`, bảng `original_mode_lineups`, `GET/PUT /api/original-heroes/formation/types/{lineupType}`, `GET /all`, `CombatTeamBuilderService.buildModeFormationTeam`, `OriginalMonsterBattleService.fightForLineupType`, `core/api.js` + `screens/line.js` hỗ trợ `lineupType`), tích hợp dọn Guest (`I10`) và gỡ tướng trên mọi loại đội hình khi tiêu hao/điều trả/xuyên không (`I13`).
- **Ảnh hưởng:** I2, I3, I4, I10, I13, I15. Mọi chế độ đánh (tháp, phó bản, Cung Hades, boss, đấu trường, ải).
- **Nghiệm thu:** `mvn -B test` xanh `301/301` (`F02LineupAndNewPlayerIntegrationTest` pass cả 2 nhánh: đội trống bị chặn `"Chưa bày trận"` trên 5 chế độ gốc + tân thủ nhận `12516` tự xếp đội đánh ải 1 bằng Angewomon + cách ly đội hình theo loại `I4`/`I10`/`I13`); `audit_deep_v2.mjs` xanh `57/57` JS (`v136`). *(Cần restart Spring Boot để bật route BE mới `/types/{lineupType}` trên server live.)*

### F03 — Ra Trận / ải / treo máy (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/hook/UIHook*.lua`, `UIFastFighting`, `UIChapterRewardBox`, `UIHookPassReward`, `UILineReward`, `UILevelRank`, `UIHookDropShow`, `G/app/map/*`. Bảng `TAB_Level` / `TAB_Chapter` / `TAB_StageClear` / `TAB_Vip` / `TAB_HangupTime`. Luật 11 (Tốc chiến).
- **Làm:**
  - Thống nhất lực chiến quái 1-1 giữa `UIHook` (`OriginalCampaignService.levelDto`) và màn VS `UIFight` (`OriginalMonsterBattleService` → `CombatUnit.combatPower` theo `TAB_Monster.MonsterFightValue`); đồng bộ `PlayerProfile.highestClearedStage` khi thắng ải để khớp `RankService` (`I11`) và `OriginalMissionService` `type 68` (`I5`).
  - Sửa marker đầu tướng trên bản đồ (`screens/map.js`): bỏ `herohead_0.png` nền đen, dùng `<img>` thật tải `herohead_<Icon>.png` của đội trưởng canonical (fallback `herohead_125161.png` có `onerror`).
  - Bổ sung `extraAwardLevelId` và danh sách đủ 10 mốc `extraAwards` (2 đợt × 5 mốc: `10,15,20,45,70` & `90,120,150,160,180`) trong `OriginalCampaignService.StateDto`.
  - Xuất 4 layout CSB gốc (`UIHookPassReward.json`, `UILineReward.json`, `UILevelRank.json`, `UIHookDropShow.json` + 104 texture) và nối đủ trên `screens/hook.js` (`v138`): Quà Vượt Ải 2 đợt × 5 mốc (`UIHookPassReward`), Rương Chương (`UIChapterRewardBox`), Quà Online (`UILineReward`), Xếp Hạng Ải (`UILevelRank` → `/api/ranks/CAMPAIGN`), và Xem Rơi Treo Máy (`UIHookDropShow`).
- **Ảnh hưởng:** I1, I2, I5 (đánh ải, treo máy, Tốc chiến), I8, I11 (xếp hạng ải), I15.
- **Nghiệm thu:** `mvn -B test` xanh `302/302` (`F03CampaignHookIntegrationTest` xác nhận lực chiến quái UIHook = tổng `combatPower` màn VS, đủ 10 mốc `extraAwards`, nhận mốc ải 10, đồng bộ `highestClearedStage` và `/api/ranks/CAMPAIGN`); `audit_deep_v2.mjs` xanh `57/57` JS (`v138`).

### F04 — Nhiệm vụ ngày / thành tựu / nhiệm vụ chính (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/daily/*`, `G/app/task/*`. Message `MISSION_GET_REWARD`, `MISSION_DAY_ENLIVEN`, `MISSION_GET_MAINQUEST_REWARD`. Bảng `TAB_DailyMission`, `TAB_DailyActive`, `TAB_Achievement`, `TAB_AdvAchievement`, `TAB_MainTask`, `TAB_MainQuest`, `TAB_MainQuestAdv`, `TAB_Mission`, `TAB_ActivityCalendar`.
- **Làm:**
  - Liệt kê đủ toàn bộ 55 `Type` trong `original-missions.json` (`daily`, `achievements`, `mainTasks`, `mainQuests`):
    - **46 Type đã gắn đếm tiến độ thật:** `1, 2, 3, 4, 5, 6, 7, 9, 10, 12, 13, 14, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 29, 46, 58, 59, 61, 62, 65, 66, 67, 68, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 89, 93, 95` (bổ sung đọc từ `OriginalArenaState` / `OriginalArtifactState` / `OriginalActivityState`, thêm `recordBestRank` cho `Type 20`, `recordMaxProgress` cho `Type 65/66`, gắn hook vào `OriginalArtifactService.equip` (`77`), `OriginalArenaService` (`20/29/62/65/66`), `OriginalPveService` (`82` cho cả PB Vàng & PB EXP), `OriginalActivityService.claimWarPass*` (`93`) và `SocialService.makeFriends` (`80`); `TAB_MainQuest` + `TAB_MainQuestAdv` chạy qua `OriginalActivityService`).
    - **9 Type chờ chế độ chưa làm (ghi rõ trong `docs/BE_ORIGINAL_AUDIT.md` mục 3v):** `8, 60` (Khiêu Chiến Giới Hạn F38), `28` (Thánh Điện Dũng Sĩ F40), `40` (Mê Cung Ảo Cảnh F41), `72` (Thế Giới Hỗn Loạn F44), `96, 97` (Duel Kingdom F46), `98, 99` (Mê Cung Bàn Cờ F43).
  - Thêm chấm đỏ (`I8`) trên nút `Nhiệm vụ` (`Button_system_UIDaily`) tại Thành Chính trong `main.js` (`v139`) tự đồng bộ khi có nhiệm vụ ngày / thành tựu / chính tuyến sẵn sàng nhận.
- **Ảnh hưởng:** I5 (trung tâm I5), I7 (reset 0h), I8 (chấm đỏ Thành Chính), I15.
- **Nghiệm thu:** `mvn -B test` xanh `303/303` (`F04MissionTrackingIntegrationTest` xác nhận Tốc chiến Type 4, OriginalArenaState Type 19/20/65, Thần Khí gốc Type 77 và reset ngày I7); `audit_deep_v2.mjs` xanh `57/57` JS (`v139`).

### F05 — Thư (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/email/UIMail.lua`, `UIMailReward.lua`. Message `MAIL_READ` / `MAIL_ALL_READ` / `MAIL_DELETE`. Bảng `TAB_Mail` (114 mẫu), `TAB_GlobleValue` (`60` = tối đa 40 thư, `61` = hạn 30 ngày).
- **Làm:**
  - `OriginalMailService` + `/api/original/mail/**` (đọc, nhận đính kèm qua `OriginalRewardService` I1, nhận hết, xóa 1/nhiều/đã đọc, chặn xóa thư còn thưởng `TAB_Describe[849]`, giới hạn 40 thư & hết hạn 30 ngày).
  - Bổ sung overload dùng chung `sendSystemMail(playerId, mailId, items)` (`I12`) bên cạnh `sendSystemMail(playerId, configId, params, attachments)` và `sendCustomMail(...)`.
  - FE `UIMail` & `UIMailReward` (`screens/misc.js`) đã sửa dứt điểm lỗi cắt chữ (`UI-3`), gắn chấm đỏ thư `.cl-mail-dot` (`I8`) trên Thành Chính (`main.js`, `v140`) tự đồng bộ theo `unreadCount + unclaimedCount`.
  - Xác nhận `GuestCleanupService` (`I10`) xóa sạch `original_mail_messages` khi dọn Guest.
- **Ảnh hưởng:** I1, I8, I10, **I12 (cung cấp cho F06, F15, F24…)**, I15.
- **Nghiệm thu:** `mvn -B test` xanh `303/303` (`OriginalMailApiIntegrationTest` pass trọn vòng đời đọc/nhận/nhận hết/xóa/chặn xóa/giới hạn 40 thư/`sendSystemMail(playerId, mailId, items)`/`GuestCleanupService`); `audit_deep_v2.mjs` xanh `57/57` JS (`v140`).

### F06 — Phúc Lợi (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/activity/UIWelfareTitle*.lua`, `UIWelfareTitleSign.lua`, `TAB_SigninReward` (30 ngày + 7 mốc tích lũy `sumReward` ngày `3/7/12/17/22/27/30`), `TAB_HangupTime` (Quà Online), `TAB_Vip` / `TAB_VipPrivilege` / `TAB_VipShow` (22 mốc VIP `0..21`), giftcode `ACTIVITY_GETCDK`.
- **Làm:**
  - Nạp đủ 30 ngày + 7 rương tích lũy `TAB_SigninReward` trong `OriginalMissionCatalog`; bổ sung 3 cột `signin_days_claimed`, `signin_last_date`, `signin_sum_claimed_csv` trên `OriginalShopExtrasState` (giữ nguyên schema cũ, dọn Guest sẵn theo `I10`); cung cấp `GET /api/original/signin`, `POST /api/original/signin/claim` (1 lần/ngày theo `GameTime.today()` `I7`, lặp chu kỳ 30 ngày, phát quà qua `OriginalRewardService` `I1`, cộng `+40` EXP VIP theo Q9, đồng bộ `WelfareState.loginDaysClaimed` cho nhiệm vụ `Type 81` `I5`), `POST /api/original/signin/sum/{day}/claim`.
  - Chuẩn hóa tab **Điểm danh** trên `screens/misc.js` sang 30 ngày `TAB_SigninReward` + thanh ngang 7 rương tích lũy dùng icon vật phẩm `TAB_Item` thật; rà soát Quà Online (`TAB_HangupTime`), Quà VIP `0..21` (`UI-1` đã hiển thị đủ), Giftcode (`TANTHU2026`), và bong bóng `Image_now` (`UI-5` đã ẩn không đè chữ).
  - Gắn chấm đỏ động `.cl-act-dot` (`I8`) cho 3 nút `Phúc Lợi` / `Quà Online` / `Quà VIP` trên thanh hoạt động Thành Chính (`main.js`, `v141`), tự đồng bộ qua sự kiện `hvbv:refresh-welfare-dot`.
- **Ảnh hưởng:** I1, I5, I7, I8, I10, I15.
- **Nghiệm thu:** `F06WelfareSigninIntegrationTest` + toàn bộ suite `mvn -B test` xanh `304/304` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v141`).

### F07 — Túi đồ gốc (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/bag/UIBag*.lua`, `UIBagHeroPiece`, `UIBagUse`, `UIBagSellEquip`, `ITEM_USE` / `ITEM_OPEN_BACKPACK` / `ITEM_AUTO_COMPOSE_FRAGMENT` / `ITEM_SELL`.
- **Làm:**
  - Tách triệt để `/api/inventory` prototype khỏi màn Túi (`main.js` bỏ `includeInventory: true` khi mở Túi; 3 tab Đạo Cụ / Trang Bị / Mảnh dùng 100% `/api/original/bag`, Duel Disk dùng `/api/original/duel-disk`).
  - Nâng cấp `OriginalBagService` + `OriginalBagApiController` + `OriginalBagDtos`: sắp xếp chuẩn `UIBag.lua` (mảnh đủ ghép lên đầu, rương mở được & phẩm chất cao lên đầu), bổ sung thông số trang bị đầy đủ (`star`, `icon`, `sellPrice`, `score`, `stats`), bộ đếm chấm đỏ (`composableShardCount`, `openableChestCount`), mở nhanh toàn bộ rương `ItemType 3001` (`POST /api/original/bag/open-all` — `I1`), ghép nhanh toàn bộ mảnh tướng (`POST /api/original/bag/compose-all` — `I13`), bán 1 trang bị chưa mặc (`POST /api/original/bag/equipments/{id}/sell`) và bán nhanh trang bị theo phẩm chất (`POST /api/original/bag/equipments/sell-bulk?maxQuality=2`).
  - Nâng cấp FE `screens/bag.js` & `main.js` (`v142`): thêm chọn số lượng (`-10 / - / + / Tối đa` chuẩn `UIBagUse.lua`) khi mở/bán đạo cụ, ghép nhiều mảnh một lần, nút `Mở Nhanh` / `Ghép Nhanh` / `Bán Nhanh` đúng vị trí nút đáy `UIBag`, nút `Bán` trong `UITipsEquip`, và chấm đỏ (`I8`) trên nút Túi thanh đáy + tab Mảnh/Đạo Cụ + từng ô mảnh đủ ghép.
- **Ảnh hưởng:** I1 (trung tâm hiển thị I1), I8 (chấm đỏ Túi & tab Mảnh), I13 (mảnh tướng → tướng gốc), I15.
- **Nghiệm thu:** `F07OriginalBagIntegrationTest` + `OriginalBagServiceTest` + toàn bộ bộ test `mvn -B test` xanh `305/305` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v142`).

### F08 — Màn tướng: rà phần đã có (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/myHero/UIMyHero.lua` (showCulture / showEquip / showStar / drawNextStar), `UIMyHeroAdvance`, `UIMyHeroRebirth`, `UIMyHeroSkin`, `UIMyHeroSkill*`, `G/app/handbook/UIHandbook*.lua` (`HERO_HANDBOOKREWARD`, `TAB_Biography`).
- **Làm:**
  - Xuất đủ 95/95 dòng tiểu sử + phần thưởng Kim Cương gốc (`{{8002, 10..50}}`) từ `TAB_Biography_1.lua` sang `static/classic/data/original-hero-biographies.json`.
  - Nâng cấp `OriginalHeroCodexSkinService` & `OriginalHeroCodexSkinDtos`: nạp `TAB_Biography`, trả đầy đủ `sex`, `weapon`, `born`, `biography`, `rewardItemId`, `rewardGems` đúng bảng gốc (thay thế mức thưởng bịa cũ `200/100/50`), và trao thưởng qua `OriginalRewardService` (**I1**).
  - Nâng cấp `UIHandbook` (`screens/original-codex-skin.js`) hiển thị đúng tiểu sử/giới tính/vũ khí/xuất thân & icon thưởng `TAB_Biography`, bổ sung chấm đỏ (**I8**) trên tab Tiểu sử (`Button_daily`) và trên tab Thư Viện (`Button_item` trong `screens/heroes.js`).
  - Xác nhận sạch toàn bộ tab `UIMyHero` (Dưỡng, Trang bị, Thức Tỉnh, Tái sinh, Skin, Khóa tướng); `Button_soul` đã chuyển hoàn toàn sang **Phụ Linh / Đúc Hồn** (`UIEquipSoul`, chỉ hiện trên tab Trang bị khi ≥10★), không còn nút Giải tán trên `UIMyHero` (nằm tại Nghiên Cứu `UIResearch`).
  - Chuẩn hóa **sao & ô tướng gốc** (`heroItemCell` / `setOriginalStars`) trên toàn bộ 4 màn còn sót (`screens/line.js` Bày trận, `screens/summon.js` `UICallNew` bỏ chữ `★` tự dựng, `screens/resonance.js` Tháp Cộng Hưởng, `screens/hero-upload.js` Điện Anh Linh).
- **Ảnh hưởng:** I1, I2, I8, I13, I15.
- **Nghiệm thu:** `OriginalHeroCodexSkinServiceTest` (xác nhận đủ 95 tướng, tiểu sử & thưởng `TAB_Biography`, mở/mặc Skin) + toàn bộ `mvn -B test` xanh `305/305` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v143`).

### F09 — Ấn Ký / Phù Văn (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/equip/UIEquipRune*.lua`, `UIRuneRecast`, `UITipsRunes`, `UIMyHeroRune`. Message `HERO_ATTACH_RUNE` / `HERO_DETTACH_RUNE`, `ITEM_COMPOSE_RUNE`, `ITEM_RUNE_RECAST`, `ITEM_RUNE_REPLACE`, `ITEM_REFINE`. Bảng `TAB_RuneComp` / `TAB_RuneRecast` / `TAB_RuneRefine`. Luật 7, 8, 13.
- **Làm:**
  - **BE (`SigilDto`, `SigilService`, `F09OriginalRuneIntegrationTest`):** bổ sung trường `originalItemId` (`1401102..1401106`), `refineLevel` (`0..3`), `canRefine`, `refineSummary` vào `SigilDto` (giữ constructor tương thích ngược); gán sẵn `originalItemId` chuẩn `TAB_Item` khi đúc (`craftSigil`) & cấp chọn (`grantSelectedSigil`); xác nhận đồng bộ 2 chiều Mảnh Ấn Ký (`8028`), chỉ số cộng dồn `OriginalHeroStatCalculatorService` (`I2`), tự gỡ khi tiêu hao/điều trả tướng (`I13`) và dọn Guest (`I10`).
  - **FE (`screens/sigil.js`, `screens/bag.js`, `screens/original-hero-tabs.js`, `v146`):**
    - Sửa triệt để lỗi **tẩy / Đúc Lại Ấn Ký (`UIRuneRecast`)** không cập nhật: áp dụng ngay `res.sigil` từ `POST /api/sigils/{id}/reforge` & `/save-reforge` vào trạng thái local để cột `Sau khi đúc`, thanh bảo hiểm `N/25` và nút `Lưu` (`Button_save`) hiện tức thì (0ms), rồi đồng bộ lại bằng `refreshState({ force: true })` và `onChanged`; ẩn 4 template ngoài khung (`Panel_base`, `Panel_skill`, `Panel_random_base`, `Panel_random_skill`).
    - Sửa lỗi **không xem chi tiết Ấn Ký** từ màn Anh Hùng (`UIMyHero` › `Panel_equip_sp_1..2`): bấm ô Ấn Ký đang mặc mở thẳng `UITipsRunes` (`openHvbvRuneTips`); sửa lỗi `UITipsRunes` kiểm tra sai `equipped` (bổ sung `equippedOriginalHeroInstanceId`), tự `refreshState({ force: true })` khi thiếu ID trong cache, nối nút `Thay` (`onChange`), `Gỡ`, `Đúc Lại`, `Hợp Thành`, `Tinh Luyện` (`TAB_RuneRefine` +1..+3 cho Đỏ/Vàng), `Phân Giải` và ẩn các template rò text.
    - Sửa lỗi **`UIMyHeroRune`** (`openOriginalRunePopup`) để `Panel_top_rune` nằm ngoài màn hình (`x=968`) → clone đưa vào đầu `ListView_rune`, gắn click `Panel_rune_item` mở `UITipsRunes`, sửa lỗi nhân đôi dấu `++` ở chỉ số Tốc Độ, bật lại `Button_more` (`Lấy Thêm`) và đồng bộ chi phí đúc (`3K/8K/20K Vàng • 30/80/200 TH`) khớp BE.
- **Ảnh hưởng:** I1, I2, I10, I13, I15.
- **Nghiệm thu:** `F09OriginalRuneIntegrationTest` (đúc, gắn tướng gốc, đúc lại & lưu, hợp thành 3→1, tinh luyện +1, chặn phân giải khi đang mặc, gỡ & phân giải, dọn Guest `I10`) + toàn bộ `mvn -B test` xanh `306/306` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v146`).

### F10 — Thiên Phú (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `UIMyHero` `Panel_gift`, `UIMyHeroGift.lua`, `UIMyHeroSkillUp.lua`, `UIMyHeroSkill`, `TAB_LearnSkill` (176 dòng / 49 chip `1000901..1000949` × Lv.1..4), `TAB_Rule` 40 & 45. Message `HERO_LEARN_SKILL`, `HERO_LEARN_UP`, `HERO_LEARN_FORGET`.
- **Làm:**
  - **BE (`TalentItemDto`, `TalentService`, `OriginalHeroLoadoutService`, `F10OriginalTalentIntegrationTest`):**
    - Bổ sung trường `originalChipId` (`1000901..1000949`) vào `TalentItemDto` (giữ overload constructor tương thích ngược) và điền từ `TalentCode.getOriginalChipId()` trong `TalentService.toItemDto(...)` để đồng bộ với `OriginalRewardService` (`ItemType=9001`, `I1`).
    - Bổ sung kiểm tra số dư cho chi phí không phải Kim Cương trong `OriginalHeroLoadoutService.forgetTalent(...)` (`HERO_LEARN_FORGET`), giữ chuẩn tiêu hao `50` KC (`8002`) và hoàn `1.250 / 11.000 / 32.250 / 84.000` Mảnh Ấn Ký (`8028`) qua `OriginalRewardService` (`I1`).
    - Xác nhận toàn bộ tích hợp `OriginalC10Catalog` (`TAB_LearnSkill`), `HERO_LEARN_UP` (`Lv.1→2`: 3 chip + `10K` `8028`; `Lv.2→3`: 5 chip + `20K` `8028`; `Lv.3→4`: 10 chip + `100` Đá Tinh Luyện `1057`), cộng chỉ số `I2`, hợp nhất bậc cao nhất giữa Thiên Phú và Ấn Ký cùng loại trong `StatCalculatorService` + `CombatTeamBuilderService` (`I3`, Luật 40 mục 5 / Luật 45 mục 2), tự gỡ khi tiêu hao tướng `I13` và dọn Guest `I10`.
  - **FE (`screens/original-hero-popups.js`, `screens/original-hero-tabs.js`, `templates/index.html`, `v150`):**
    - **Sửa lỗi hỏng hoàn toàn nút `Quên Kỹ Năng` (`Button_Close` trong `openNativeTalentSkillUp`):** trước đây truyền sai tham số `{ message, confirmText, cancelText, onConfirm }` vào `openComicConfirmModal` (hàm nhận `{ title, desc, confirmLabel, cancelLabel, confirmTone }` và trả `Promise<boolean>`) khiến hộp xác nhận trống và không gọi `GameApi.forgetOriginalTalent`. Đã sửa `await openComicConfirmModal(...)` gọi đúng `forgetOriginalTalent`.
    - **Sửa lỗi popup Luật 40 & Luật 45 trắng trơn:** chuẩn hóa `TALENT_RULE_40_SECTIONS` (`original-hero-tabs.js`) và `TALENT_CODEX_RULE_45_SECTIONS` (`original-hero-popups.js`) từ `{ title, body }` sang `{ heading, lines }` đúng hợp đồng của `openRuleModal` (`core/confirm.js`).
    - Cải thiện tương phản tên chip Thiên Phú trong `UIMyHeroGift` (`openOriginalTalentPopup`): đổi chữ trắng trên nền sáng sang nâu đậm `#3f220a` rõ nét; nâng `templates/index.html` lên `/classic/v150/`.
- **Ảnh hưởng:** I1, I2, I3 (kỹ năng thiên phú trong trận + gộp bậc cao nhất với Ấn Ký), I10, I13, I15.
- **Nghiệm thu:** `F10OriginalTalentIntegrationTest` (cấp chip `9001` qua `OriginalRewardService`, kiểm tra `originalChipId` ở `/api/state`, lĩnh hội + chống trùng 409 + tăng lực chiến `I2`, thăng cấp `Lv.1→2→3→4` + chặn MAX 409 + đồng bộ `8028`/`1057`, hợp nhất Thiên Phú Lv.4 vs Ấn Ký Lv.2 chỉ lấy bậc 4 trong `CombatUnit` `I3`, Quên Kỹ Năng trừ `50` KC hoàn `84.000` `8028`, tự gỡ `I13` & dọn Guest `I10`) + toàn bộ `mvn -B test` xanh `307/307` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v150`).

### F11 — Bảo Khí + Tầm Bảo (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc Bảo Khí:** `UIMyHeroTreasure*`, `UITipsTreasure`, `UITreasureWash`, `UITreasureMixChoose`, `UITreasureChange`, `UIBagSellTreasure`. Message `HERO_ATTACH_TREASURE`, `TREASURE_WASH` / `REPLACE`, `TREASURE_SYNTHESIS`, `TREASURE_EXCHANGE`. Bảng `TAB_Treasure` (576 dòng / 12 bộ), `TAB_TreasureRandomAtt`, `TAB_TreasureSuitAtt`, `TAB_TreasureRule`. Luật 74.
- **Gốc Tầm Bảo:** `G/app/city/UILucky*.lua`. Message `TURNTABLE_*` / `TREASURE_LUCKDRAW*`, `UIShopCentre` Shop #7 (`8017` Điểm Tầm Bảo). Bảng `TAB_Turntable`, `TAB_Turnbox`, `TAB_Shop` #7 / `TAB_Goods` (72 mặt hàng). Luật 9, 12, 13.
- **Làm:**
  - **BE Tầm Bảo (`OriginalLuckyState`, `OriginalLuckyService`):**
    - Bổ sung cột `reset_date` vào `original_lucky_states` và cơ chế **reset vòng quay lúc 0h (`I7`)** theo `GameTime.today()`: sang ngày mới tự động làm mới lại cả 2 vòng quay 8 ô theo cấp hiện tại và mở lại lượt làm mới miễn phí.
    - Xác nhận trọn luồng `TAB_Shop` #7 (`8017` Điểm Tầm Bảo, `OriginalShopExtrasService` `I9`), `OriginalRewardService` (`I1`), và `GuestCleanupService` (`I10`).
  - **BE Bảo Khí (`RelicInstance`, `RelicDto`, `RelicService`, `GameStateService`, `OriginalHeroLoadoutDtos`, `OriginalHeroLoadoutService`, `OriginalHeroLoadoutApiController`):**
    - Bổ sung 3 cột additive `pending_sub_stat_type`, `pending_sub_stat_value`, `wash_count` vào `relics`; làm giàu `RelicDto` & `RelicBriefDto` (kèm constructor tương thích ngược) với đầy đủ `equippedOriginalHeroInstanceId`, `originalConfigId`, `originalIconId`, `originalName`, `originalSetName`, `originalSlotName`, `baseStatText`, `subStat*`, `pendingSubStat*`, `washCount` (khắc phục luôn lỗi Bảo Khí đang mặc trên tướng gốc vẫn hiện trùng trong Túi).
    - Nâng cấp `washRelic` hỗ trợ `preview=true` (`TREASURE_WASH` xem trước) và bổ sung 4 endpoint chuẩn APK: `POST .../relics/{id}/replace` (`TREASURE_REPLACE` Lưu Tẩy Luyện), `POST .../relics/{id}/synthesize` (`TREASURE_SYNTHESIS` Hợp thành 3→1 lên sao & cập nhật `originalConfigId`), `POST .../relics/{id}/exchange?targetSet=` (`TREASURE_EXCHANGE` Hoán đổi bộ 100 KC cho phẩm Truyền Thuyết/Hoàn Mỹ), và `POST .../relics/{id}/sell` (`UIBagSellTreasure` phân giải Bảo Khí chưa mặc → hoàn Vàng `8001` & Tinh Hoa Bảo Khí `1059` qua `OriginalRewardService`, chặn đang mặc `409`).
  - **FE (`core/api.js`, `screens/treasure.js`, `screens/misc.js`, `screens/original-hero-popups.js`, `screens/bag.js`, `templates/index.html`, `v151`):**
    - **Tầm Bảo (`UILucky` & `UIShopCentre`):** hiện & nối lại nút `Button_shop` (`UILucky.lua:138`) mở thẳng `UIShopCentre` tab **Tầm Bảo (#7, `8017`)** (`I9`); bổ sung tab thứ 6 `Tầm Bảo` (`Image_btn_6`) vào `UIShopCentre`, sửa luôn lỗi P0 dead-click trên mọi ô hàng của `UIShopCentre` (`hvu-clickable` + `pointer-events: auto`) và lỗi 404 icon `1600046`/`1600056`; thêm chấm đỏ `I8` trên 2 tab Vòng Thường / Vòng Cao Cấp khi có rương mốc nhận được.
    - **Bảo Khí (`UITipsTreasure`, `UIMyHeroTreasureList`, `UIBag`):** sửa lỗi đè chữ `"Chưa tẩy luyện"` / `"Lễ Trang"` & đồng bộ tên chuẩn `TAB_Treasure` trong `UIMyHeroTreasureList` và toast; nâng cấp `UITipsTreasure` dùng chung cho cả màn Anh Hùng & Túi đồ với đầy đủ **Tẩy Thường (50 KC) / Tẩy Cao Cấp (200 KC) → Lưu Tẩy Luyện**, **Hợp Thành 3→1**, **Đổi Bộ (100 KC)**, **Phân Giải** (trong Túi), **Tháo/Đổi** (trên Tướng) và nút `?` mở **Luật 74**; nâng `templates/index.html` lên `/classic/v151/`.
- **Ảnh hưởng:** I1, I2 (thuộc tính cơ bản + bộ 2/4 món + thuộc tính phụ Tẩy luyện), I7 (reset vòng quay 0h), I8 (chấm đỏ rương mốc Tầm Bảo), I9 (Cửa hàng Tầm Bảo #7), I10, I13, I15.
- **Nghiệm thu:** `F11OriginalTreasureAndLuckyIntegrationTest` + `OriginalHeroLoadoutServiceTest` + `OriginalLuckyHallowsAndPurgatoryIntegrationTest` + toàn bộ `mvn -B clean test` xanh `310/310` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v151`).

### F12 — Giải Phóng 13★→23★ (P1) — ✅ Hoàn thành (2026-12-19)
- **Gốc:** `G/app/myHero/UIMyHeroNext*.lua`, `UIMyHeroNextRasie.lua`, `UIMyHeroNextUp.lua`, `UIMyHeroNextSelect.lua`. Message `HERO_UP_STAR`, `HERO_STAR_LIBERATE` / `STEP` / `SHAPE`. Dòng `TAB_ElevateStar` sao 13–23. Mốc Cộng Hưởng `TAB_GlobleValue` 10386 (`360`) / 10387 (`390`). Luật 105.
- **Làm:**
  - **BE (`OriginalHeroProgressionCatalog`, `OriginalHeroAwakeningService`, `OriginalHeroLiberationService`, `OriginalHeroLiberationCatalog`, `OriginalHeroLiberationApiController`, `F12OriginalLiberationIntegrationTest`):**
    - `OriginalHeroProgressionCatalog.getStarProgression` đọc đầy đủ toàn bộ dòng `TAB_ElevateStar` từ 1★ tới 23★ (không ép 14/15★ về 13★).
    - `OriginalHeroLiberationService` triển khai trọn bộ nhánh Giải Phóng chuẩn APK 13★→23★ (`/next`, `/next/step`, `/next/breakthrough`, `/next/shape`): 2 giai đoạn 4 Hồn Hỏa (13→17★ đột phá 18★ Linh Nguyệt MaxLv `360`; 18→22★ đột phá 23★ Thánh Nhật MaxLv `390`), 18 kỹ năng Tư Thế `Vạn Giải` / `Quy Nhận` / `Thể Hoàn Hảo` cộng thẳng vào chỉ số `I2` (`OriginalHeroStatCalculatorService`), tái dùng 100% logic phôi / Búp Bê `1023` / khóa tướng / gỡ đội hình & trang bị/Thiên Phú (`I13`) của `OriginalHeroAwakeningService`.
    - Bổ sung `OriginalHeroAwakeningService.getAwakenPreviewWithinCap(instanceId, maxStarCap)` để `nextStepPreview` ở 13★..22★ trả đúng `canAwakenFurther=true`, `nextStars=curStars+1`, `nextMaxLevel` (sửa lỗi trước đây bị ép cap `13★` trong preview) và mở trần tra bảng `sacrifice` lên `23★` khi tính hoàn trả điều trả.
    - Cập nhật `OriginalHeroLiberationService.computeResonanceLevel(...)` loại trừ các tướng đang nằm trong `ResonanceSlot` (khớp logic Trụ Cộng Hưởng của `ResonanceService`, F20; giữ Q22 hiển thị tham chiếu `360/390` không khóa cứng chơi đơn).
  - **FE (`screens/liberation-next.js`, `screens/original-hero-tabs.js`, `core/api.js`):**
    - Đầy đủ 4 màn CSB gốc: tab `Panel_next` (la bàn 4 Hồn Hỏa + sao gốc `star_3`/`common_395`/`common_398` + Luật 105), popup mở khóa Hồn Hỏa `UIMyHeroNextRasie` (tự chọn phôi/Búp Bê + bộ chọn thủ công + cảnh báo tháo ra trận/Cộng Hưởng), popup đột phá `UIMyHeroNextUp` và popup chuyển đổi Tư Thế `UIMyHeroNextSelect` (`HERO_STAR_SHAPE`).
- **Ảnh hưởng:** I2 (chỉ số 13–23★ & Tư Thế Vạn Giải/Quy Nhận), I13 (khóa phôi, Búp Bê 1023, tự gỡ đội hình/trang bị), F20 (cấp Cộng Hưởng tham chiếu 360/390), I15.
- **Nghiệm thu:** `F12OriginalLiberationIntegrationTest` (`3/3 PASS`: trọn luồng 13★→23★, chặn phôi khóa & tự gỡ `I13`, chuyển đổi Tư Thế `I2`, `nextStepPreview` + loại tướng ô Cộng Hưởng, HTTP MockMvc `/next`, `/next/step` tiêu hao Búp Bê `10031`, `/next/breakthrough`, `/next/shape`) + `OriginalHeroLiberationServiceTest` + toàn bộ `mvn -B test` xanh `311/311` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`v151`).

### F13 — Tháp (P1) ✅
- **Gốc:**
  - Tháp: `G/app/tow/*`. Message `TOWER_*`, `RACETOWER_*`, `TOWER_PURGATORY_*`. Bảng `TAB_ClimbTower`, `TAB_TowerChoice`, `TAB_RaceTowerOpen`, `TAB_Purgatory*`, `TAB_StageClear`, `TAB_Shop`/`TAB_Goods` (#21/#22). Luật 1, 54, 55, 68, 101, 103.
  - Thí Luyện: `UIAdventureTrial` (riêng F38).
- **Đã hoàn thành (`v154` → `v156`):**
  - **BE:**
    - `OriginalPveService`: bổ sung `PurgatoryDto.incompleteLayers` (toàn bộ tầng đã qua đạt 1★/2★ cho `UITowerPurStar`), ràng buộc **Luật 54 #3** (chỉ cho càn quét Cung Hades khi tầng cao nhất đạt `3★`, thiếu trả HTTP `409`), tự ghi video phát lại (`I14`, `OriginalVideoService` category `TOWER`) và đếm nhiệm vụ `TYPE_TOWER = 5` (`I5`) cho cả khiêu chiến & càn quét Cung Hades.
    - `RankService`, `OriginalRaceTowerApiController`, `OriginalPveApiController`: bổ sung bảng xếp hạng riêng cho từng Tháp Hệ (`RACE_TOWER_2..6`, `GET /api/original/race-towers/{raceType}/rank` chuẩn `MSG_RACETOWER_RANK_REQ`, `I11`) và BXH Cung Hades (`PURGATORY`, `GET /api/original/purgatory/rank` xếp theo tầng & tổng sao).
    - `OriginalShopExtrasCatalog`, `OriginalShopExtrasDtos`, `OriginalShopExtrasService` & `original-shop-extras.json`: bổ sung `limitType` và `buyStarMin` từ `TAB_Goods_1.lua` cho **Cửa Hàng Cung Hades** (Shop #22 Hạn mua ngày — 11 món, reset 0h `I7`; Shop #21 Hạn mua trọn đời — 100 món, bảo toàn lượt đã mua qua ngày mới), kiểm tra điều kiện tổng sao (`409` nếu chưa đủ sao).
  - **FE & CSB gốc (`v156`):**
    - Xuất bổ sung 2 bố cục CSB gốc `UITowerPurShop.json` & `UITowerMessage.json`.
    - `UITowerChoice` → 3 hệ tháp chuẩn canonical (**Tháp Vô Tận** `/api/original/tower`, **5 Tháp Hệ** `/api/original/race-towers`, **Cung Hades** `/api/original/purgatory`, 0 lời gọi prototype `/api/pve/faction-tower`).
    - `screens/tower.js` & `screens/race-tower.js`: dựng popup CSB **`UITowerMessage`** cho nút Chi tiết/Thông tin ải (kèm nút `Video vượt ải` → `openVideo('TOWER')`), gắn **`UIRule`** Luật 1 (`Tháp Vô Tận`) và Luật 101 + 103 (`Tháp Phe` & `Thưởng thêm Tháp Phe`), nối `Button_rank` Tháp Hệ sang `RACE_TOWER_{raceType}` (`I11`).
    - `screens/purgatory.js`: dựng popup CSB **`UITowerPurShop`** (tab `Hạn Mua Ngày` #22 & `Mua Vĩnh Viễn` #21, hiển thị tổng sao, số dư, khóa sao & hạn mua, 0 chữ Hán / 0 `#C(`), nối `Button_rank` sang `PURGATORY`, bật `Button_video` trên `UITowerPurMass`, sửa `UITowerPurStar` đọc `incompleteLayers`, gắn **`UIRule`** Luật 54 (`Cung Hades`) và Luật 55 + 68 (`Lệnh Bài Hades` & `Vương Giả Vô Tận`).
- **Ảnh hưởng:** I1, I3, I4 (giới hạn phe + Hỗn Loạn), I5 (`TYPE_TOWER`), I7 (reset 0h + bảo toàn Shop #21 trọn đời), I9 (Shop #21/#22 Cung Hades), I10 (dọn Guest `original_pve_states` & `original_race_tower_states`), I11 (`RACE_TOWER_2..6` & `PURGATORY`), I14 (`OriginalVideoService` `TOWER`), I15.
- **Nghiệm thu:** `F13OriginalTowerIntegrationTest` (`3/3 PASS`) + `OriginalPveApiIntegrationTest` + `OriginalRaceTowerApiIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`314/314`** (`0` fail, `0` error, `2` skipped); kiểm tra cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v156`) cho `UITowerChoice`, `UITower`, `UITowerMessage`, `UITowerRace`, `UIRule` (Luật 1, 101, 103) và BXH `RACE_TOWER_2` (HTTP `200`, `0` console errors, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` chồng chữ).

### F14 — Phó bản ngày FE (P1) ✅
- **Gốc:** `G/app/adventure/UIAdventureDaily*.lua`, `TAB_Instance`, luật 5. BE ✅ (`/api/original/instances`).
- **Đã hoàn thành (`v157`):**
  - **BE (`OriginalPveService`, `OriginalPveApiController`):** mở rộng `POST /api/original/instances/{type}/sweep?all=&difficulty=` hỗ trợ càn quét đúng độ khó chỉ định (`1..maxDifficulty`, chặn `409` nếu vượt quá độ khó đã qua) song song với càn quét nhanh `all=true`; giữ đầy đủ tracking `TYPE_DAILY_INSTANCE=10` & `TYPE_GOLD_INSTANCE=82` (`I5`) và reset 0h (`I7`, bảo toàn `maxDifficulty`).
  - **FE (`core/api.js`, `screens/adventure.js`, `main.js`):**
    - Hoàn thiện hàng độ khó `Panel_copies` chuẩn `UIAdventureDaily.lua`: hiện huy hiệu **`Image_forward` ("Đề xuất")** trên dòng đề xuất theo lực chiến, hiện nút **`Button_raiding` ("Càn quét")** trên **mọi độ khó đã vượt** (gửi `difficulty` cụ thể, không ẩn trống khi hết lượt mà đổi trạng thái `Hết lượt`), hiện nút **`Button_challenge`** cho độ khó kế tiếp và **`Button_notopen` ("Chưa mở")** kèm toast hướng dẫn.
    - Nối hộp thoại xác nhận `openComicConfirmModal` cho cả **mua lượt bằng Kim Cương** (càn quét / khiêu chiến khi `freeLeft=0, buyLeft>0`) và **Quét nhanh** (`Button_onesweep`, hiển thị tổng số lượt miễn phí sẽ quét).
    - Nối nút `?` (`Button_tips`) mở **`UIRule`** **Luật 5** (*Quy tắc Phó Bản Ngày*, chuẩn `TAB_Rule[5]` / `TAB_Describe[782]`) và luật Săn Boss khi ở tab `BOSS`; căn đều `Text_residuals` và `Button_tips` không chồng lấn.
    - Bổ sung hệ thống **chấm đỏ (`I8`)** trên cả 6 tab Phó Bản Ngày + tab `Săn Boss` (hiện số lượt còn lại) và chấm đỏ `.cl-adv-dot` trên nút **Mạo Hiểm** ở thanh đáy `UIMainHome`, tự đồng bộ sau mỗi trận/lần càn quét (kèm `hvbv:refresh-mission-dot`).
- **Ảnh hưởng:** I1, I5 (`TYPE_DAILY_INSTANCE=10`, `TYPE_GOLD_INSTANCE=82`), I7 (reset 0h giữ `maxDifficulty`), I8 (chấm đỏ tab & nút Mạo Hiểm), I15.
- **Nghiệm thu:** `F14OriginalDailyInstanceIntegrationTest` (`1/1 PASS`: 6×9 độ khó, càn quét theo `difficulty`, chặn `409` độ khó chưa vượt, `all=true`, `I5` nhiệm vụ, `I7` reset 0h) + `OriginalPveApiIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`315/315`** (`0` fail, `0` error, `2` skipped); cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`final_step_18.png`: `.cl-adv-dot` trên `Mạo Hiểm`, đủ 8 tab + huy hiệu số đỏ `2`, `UIRule` Luật 5, huy hiệu `Đề xuất`, toast `Chưa mở`, chuyển tab `EXP`/`Săn Boss` mượt mà, `0` console errors, `0` HTTP `>=400` trên Mạo Hiểm, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F15 — Đấu Trường (P1) ✅
- **Gốc:** `G/app/arena/UIArena*.lua`. Message `ARENA_INIT`, `ARENA_RANK_LIST` / `TARGET` / `CHALLENGE` / `LOG` / `LOOK` / `PRAISE` / `REWARD`, `SHOP_SIMPLE_BUY`. Bảng `TAB_QualifyingReward`, `TAB_LadderRule`, `TAB_SimpleShop`, `TAB_Thumbsup`, `TAB_Vip`, `TAB_Mail[19, 20]`. Luật 17 (`TAB_Rule[17]` / `TAB_Describe[1252, 1127]`). (`ARENA_CHAMP_*` = Giải Vô Địch liên server → ➖.)
- **Đã hoàn thành (`v159`):**
  - **BE (`OriginalArenaService`, `OriginalArenaApiController`, `RankService`, `F15OriginalArenaIntegrationTest`):**
    - Đầy đủ luồng Đấu Trường gốc (`/api/original/arena/**`): đối thủ người chơi thật + bot, khiêu chiến thật qua `CombatEngineService` (`I3`) & bỏ qua trận sau 10 trận mùa, ghi video phát lại `ARENA` (`I14`), đếm nhiệm vụ `TYPE_ARENA_BATTLE` / `BEST_RANK` / `PVP_*` (`I5`), 7 rương mốc mùa (`10..120` trận), 12 mốc thưởng ngày, 12 mốc thưởng mùa, Tán Dương Top 50 (`TAB_Thumbsup`, 10/ngày), mua Vé Khiêu Chiến `1007` (`15` KC/vé, `1..99` vé), Tiệm Đấu Trường Shop #5 (`8009` Danh Vọng, `I9`), BXH toàn server `GET /api/ranks/ARENA` (`I11`), dọn Guest (`I10`).
    - **Tích hợp `I4` + `I13` (Đội phòng thủ riêng):** `PUT /api/original/arena/defense` đồng bộ trực tiếp vào `OriginalModeLineup` (`OriginalLineupType.RANKDEF = 6`) mà không ghi đè đội Ra Trận (`LEVEL = 1`), chặn đội phòng thủ rỗng (`409`); `resolveDefense` ưu tiên đọc `RANKDEF = 6` để tự sạch khi tướng bị tiêu hao/gỡ đội hình (`I13`).
    - **Tích hợp `I7` + `I12` + Luật 17 (`TAB_Mail[19, 20]`):** khi qua ngày mới (0h), thưởng hạng ngày chưa nhận tay tự động gửi qua Thư `TAB_Mail[19]` (*Thưởng ngày Đấu Trường*) kèm đính kèm chuẩn `TAB_QualifyingReward`; khi qua mùa mới, thưởng kết mùa chưa nhận tay tự động gửi qua Thư `TAB_Mail[20]` (*Thưởng mùa giải Đấu Trường*) và **tổng kết điểm về 70% hiện tại (tối thiểu 1000)** đúng Luật 17 (`TAB_Describe[1127]`).
  - **FE (`screens/arena.js`, `main.js`, `templates/index.html` → `v159`):**
    - Gắn nút `?` (`ar-rule-btn`, `common_15.png`) mở `UIRule` **Luật 17** (*Đấu Trường*, 4 điều nguyên văn `TAB_Describe[1127]`).
    - Nâng cấp `Button_add` mua Vé Khiêu Chiến sang `openShopBuyModal` hỗ trợ chọn số lượng `1..99` (`buyOriginalArenaTickets(qty)`).
    - Hiển thị `openRewardModal` khi nhận Rương Mùa, Thưởng Ngày, Thưởng Mùa; truyền `lineupType: 6` (`RANKDEF`) khi mở `UILine` Phòng Thủ; bổ sung chấm đỏ `I8` trên tab Khiêu chiến (rương nhận được), tab Thưởng ngày, tab Thưởng mùa và `.cl-arena-dot` trên công trình Đấu Trường Thành Chính (`hvbv:refresh-arena-dot` / `hvbv:refresh-mail-dot` / `hvbv:refresh-mission-dot`).
- **Ảnh hưởng:** I1, I3, **I4 (`RANKDEF=6` riêng)**, I5, I7 (reset 0h & mùa), I8 (chấm đỏ tab & Thành Chính), I9 (Shop #5 `8009`), I10 (dọn Guest), I11 (`GET /api/ranks/ARENA`), **I12 (`TAB_Mail[19, 20]`)**, I13 (tự gỡ khỏi `RANKDEF`), I14 (replay `ARENA`), I15.
- **Nghiệm thu:** `F15OriginalArenaIntegrationTest` + `OriginalArenaApiIntegrationTest` (`3/3 PASS`) + toàn bộ `mvn -B clean test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` syntax/import/asset errors, `0` out-of-sync).

### F16 — Thám Hiểm (thay Bounty) (P1) ✅
- **Gốc:** `G/app/risks/UIRisks*.lua` (mở từ `UIHookFunction` / sub-menu Thành Chính / Mạo Hiểm). Message `ADVENTURE_LIST` / `START` / `AWARD` / `SPEEDUP` / `RENOVAT`. Bảng `TAB_AdventureMission` (69 nhiệm vụ), `TAB_AdventureType` (7 hàng), `TAB_RoleExp.RiskValueLimit`. Luật 14 (`TAB_Rule[14]` / `TAB_Describe[869]`). Tốn Điểm Lịch Luyện `8003`.
- **Đã hoàn thành (`v160`):**
  - **BE (`OriginalRisksService`, `OriginalRisksApiController`, `OriginalCampaignService`, `OriginalHeroLoadoutService`):**
    - Đầy đủ vòng đời Phái Cử chuẩn canonical (`/api/original/risks/**`, không còn gọi `/api/bounty` prototype trên Classic UI): bảng 6 nhiệm vụ/ngày, tiêu hao Điểm Lịch Luyện `8003` (`I1`), tăng tốc động `u_SpeedUp` (`0/20/30/40/50` KC), làm mới (`2` miễn phí → Vé `1006` → `30` KC), nhận lẻ & nhận nhanh (`claim-all`), đếm nhiệm vụ `TYPE_RISKS=9` & `TYPE_RISKS_ORANGE=24` (`I5`), reset 0h giữ nhiệm vụ đang chạy & hồi sàn `8003` (`I7`, Q16), dọn Guest `original_risks_states` (`I10`).
    - **Luật 14 mục 6 (`TAB_RoleExp.RiskValueLimit`):** bổ sung `OriginalCampaignService.clampHangupAdventurePoint(...)` giới hạn tích lũy Điểm Lịch Luyện `8003` từ treo máy offline không vượt trần `6.000..22.000` theo cấp nhân vật.
    - **Tích hợp `I13`:** bổ sung `OriginalRisksService.releaseHeroFromMissions(...)` và gọi trong `OriginalHeroLoadoutService.unequipEverythingFromHero(...)` để tự gỡ tham chiếu tướng đã bị tiêu hao/điều trả khỏi `OriginalRisksState.missionsJson` (tránh ID mồ côi, giữ nhiệm vụ đang chạy an toàn; đúng client gốc tướng phái cử chỉ bị khóa không cho nhận nhiệm vụ Phái Cử khác đồng thời).
  - **FE (`screens/risks.js`, `screens/adventure.js`, `main.js`, `templates/index.html` → `v160`):**
    - **Sửa lỗi trống nội dung hộp xác nhận `UISureAgain`:** đổi `message:` → `desc:` ở cả 3 hộp xác nhận `openComicConfirmModal` trong `screens/risks.js` (Tăng tốc, Cảnh báo làm mới khi còn nhiệm vụ Tím+, Làm mới tốn `30` KC).
    - Bổ sung chấm đỏ `I8` `.cl-risks-dot` trên nút **Phái Cử** (`Button_system_UIRisks`) ở Thành Chính và badge `claimableCount` trên tab **Phái Cử** của `UIAdventureDaily`, tự đồng bộ qua `hvbv:refresh-risks-dot` & `hvbv:refresh-mission-dot` sau mọi thao tác phái cử / tăng tốc / nhận / làm mới.
- **Ảnh hưởng:** I1 (`8003` & trần `RiskValueLimit`), I5 (`TYPE_RISKS=9`, `TYPE_RISKS_ORANGE=24`), I7 (reset 0h giữ nhiệm vụ đang chạy), I8 (chấm đỏ Thành Chính & Mạo Hiểm), I10 (dọn Guest), I13 (chặn trùng bận & giải phóng khi tiêu hao), I15.
- **Nghiệm thu:** `F16OriginalRisksIntegrationTest` (`2/2 PASS`: trọn vòng đời dispatch/busy/release `I13`/speedUp/claim/refresh miễn phí-vé-KC/reset 0h `I7`/dọn Guest `I10` + kiểm chứng trần `6.000` `8003` khi treo máy offline Luật 14 #6) + toàn bộ `mvn -B -o test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v160`, `final_step_24.png`: `.cl-risks-dot`, `UIRisks` 6 nhiệm vụ, `Đặc quyền` 0 `#C(`, `UIRule` Luật 14, `UIRisksDispatch` & `UISureAgain` đủ nội dung, `0` console errors, `0` HTTP `>=400` trên Phái Cử, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F17 — Săn Boss / Tấn Công Thứ Nguyên (P1) ✅
- **Gốc:** `TAB_BossLevel` (6 bậc Kurumi `56001..56006`), `TAB_BossLevelReward` (11 mốc sát thương `2.000..230.000` ST), `TAB_Shop[23]` / `TAB_Goods[230101..230701]` (Tiệm Tấn Công Thứ Nguyên dùng Điểm Tấn Công `8037`), `TAB_Mail[26]` (*Tổng kết Tấn Công Thứ Nguyên*), `TAB_Rule[33]` (`TAB_Describe[1546]`). *(Ghi chú kiểm tra APK: `TAB_MythBoss` chứa dữ liệu Pokémon cũ "卡比兽"/Snorlax không gắn trong `TAB_OpenShow` hay `TAB_Adventure` của HVBV; chế độ Săn Boss thật trong HVBV là `TAB_BossLevel` Tấn Công Thứ Nguyên.)*
- **Đã hoàn thành (`v161`):**
  - **BE (`OriginalBossService`, `OriginalBossApiController`, `RankService`, `F17OriginalBossIntegrationTest`):**
    - Đầy đủ luồng Săn Boss gốc (`/api/original/boss/**`, tách hoàn toàn `/api/pve/boss` prototype trên FE): 6 bậc Boss Kurumi theo cấp, `2` lượt miễn phí + `2` lượt mua (`100/200` KC theo `TAB_PurchaseTimes[12]`), đánh thật qua `OriginalMonsterBattleService` (`I3`), trao `EveryReward` (`30010`: `8037` Điểm Tấn Công + Vàng) & 11 mốc `TAB_BossLevelReward` qua `OriginalRewardService` (`I1`), tự ghi video phát lại `BOSS` (`I14`), dọn Guest `original_boss_states` (`I10`).
    - **Tích hợp `I4` (`DIMAENSIONAL = 10`):** `OriginalBossService.challenge()` chuyển sang `battles.fightForLineupType(p, OriginalLineupType.DIMAENSIONAL.getCode(), ...)` cho phép bày đội hình Săn Boss riêng biệt không ghi đè đội Ra Trận (`LEVEL = 1`), tự fallback về đội Ra Trận khi chưa tùy chỉnh.
    - **Tích hợp `I11` (`BXH BOSS`):** bổ sung bảng xếp hạng `BOSS` (*BXH Tấn Công Thứ Nguyên*) vào `RankService` (xếp theo `dailyDamage` → `bestDamage` → lực chiến) và mở endpoint `GET /api/original/boss/rank` (cũng như `GET /api/ranks/BOSS`).
    - **Tích hợp `I7` + `I12` (`TAB_Mail[26]` — Luật 33 #3):** khi qua mốc 0h ngày mới mà ngày trước có gây sát thương lên Boss (`dailyDamage > 0`), tự tính hạng ngày trước và gửi thưởng `EndReward` qua Thư hệ thống `TAB_Mail[26]` (*Tổng kết Tấn Công Thứ Nguyên*), rồi reset `attemptsLeft`, `buyUsed`, `dailyDamage`, `claimedMilestones` (bảo toàn `bestDamage`).
    - **Tích hợp `I9` (Tiệm Tấn Công Thứ Nguyên Shop #23):** xác nhận & nối trực tiếp 7 mặt hàng chuẩn `TAB_Goods[230101..230701]` (`GET/POST /api/original/shop/23`) tiêu hao Điểm Tấn Công `8037`.
  - **FE (`screens/adventure.js`, `screens/misc.js`, `templates/index.html` → `v161`):**
    - Cập nhật `BOSS_RULE_SECTIONS` theo đúng **Luật 33** (`TAB_Rule[33]` / `TAB_Describe[1546]`).
    - Nối nút **🏆 BXH Boss** (`openRankDetail('BOSS')`), **🎬 Video** (`openVideo('BOSS')`) và **🛒 Tiệm TC** (`openShopCentre('boss')` — bổ sung tab thứ 7 `Tấn Công` Shop #23 `8037` trong `UIShopCentre`) ngay trên banner Săn Boss; truyền `lineupType: 10` (`DIMAENSIONAL`) khi mở `UILine` Săn Boss; thêm xác nhận `openComicConfirmModal` khi mua thêm lượt KC và `openRewardModal` khi nhận thưởng 11 mốc sát thương (đồng bộ chấm đỏ `hvbv:refresh-adventure-dot` & `hvbv:refresh-mail-dot`).
- **Ảnh hưởng:** I1 (`8037` & `TAB_Drop`), I3 (trận Kurumi thật), **I4 (`DIMAENSIONAL=10`)**, I7 (reset 0h giữ `bestDamage`), I8 (chấm đỏ tab & Mạo Hiểm), **I9 (Shop #23 `8037`)**, I10 (dọn Guest), **I11 (`GET /api/ranks/BOSS` & `/api/original/boss/rank`)**, **I12 (`TAB_Mail[26]`)**, I14 (video `BOSS`), I15.
- **Nghiệm thu:** `F17OriginalBossIntegrationTest` + `OriginalBossApiIntegrationTest` + `RankApiIntegrationTest` (**5/5 PASS**) + toàn bộ `mvn -B test` xanh **`319/319`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi, `0` out-of-sync).

### F18 — Đúc trang bị: ghép / nung chảy / lịch sử (P2) ✅
- **Gốc:** `G/app/equip/UIEquip*.lua` (`UIEquip`, `UIEquipSynthesizes`, `UIEquipRecord`, `UIEquipSmelReward`). Message `ITEM_COMPOSE_EQUIPMENT`, `ITEM_AUTO_COMPOSE(_PRE)`, `ITEM_SMELT`, `ITEM_COMPOSE_LOG`. Bảng `TAB_EquipComp` (64 công thức). Luật **75, 77, 79**.
- **Đã hoàn thành (`v162` → `v165`):**
  - **BE (`OriginalEquipComposeLog`, `OriginalEquipComposeLogRepository`, `OriginalHeroLoadoutService`, `OriginalHeroLoadoutApiController`, `OriginalHeroLoadoutDtos`, `GuestCleanupService`, `F18OriginalEquipForgeIntegrationTest`):**
    - Tạo bảng bền vững `original_equip_compose_logs` lưu tối đa 50 thao tác gần nhất (`COMPOSE`, `AUTO_COMPOSE`, `SMELT`) kèm chi phí/thu Vàng và danh sách vật phẩm (`GET /api/original-heroes/loadout/equipment/compose-log`, `ITEM_COMPOSE_LOG`) và gắn xóa sạch trong `GuestCleanupService.purgeOrphanGuest` (`I10`).
    - Bổ sung `GET /api/original-heroes/loadout/equipment/synthesize-all/preview?itemType=0` (`ITEM_AUTO_COMPOSE_PRE`) mô phỏng ghép nhanh đa tầng không ghi DB, và mở rộng `POST /api/original-heroes/loadout/equipment/synthesize-all?itemType=0` (`ITEM_AUTO_COMPOSE`) hỗ trợ lọc theo `itemType`.
    - Chuẩn hóa `smeltLowEquipments` (`ITEM_SMELT`) trao Vàng (`8001`) + Điểm Đúc (`8021`) qua `OriginalRewardService.grant(...)` (`I1`), bảo vệ tuyệt đối trang bị đang mặc trên tướng, giữ đếm nhiệm vụ `TYPE_CRAFT_EQUIP=21` (`I5`).
  - **FE & CSB (`UIEquipRecord.json`, `core/api.js`, `screens/forge.js`, `templates/index.html` → `v165`):**
    - Xuất bố cục CSB gốc `UIEquipRecord.csb` → `UIEquipRecord.json` (`title_23.png`).
    - Xây dựng popup xem trước ghép nhanh `openAutoComposePreviewPopup` trên CSB `UIEquipSynthesizes.json` (`title_4.png`, ẩn `Panel_line` tránh đè chữ) và popup lịch sử `openEquipRecordPopup` trên CSB `UIEquipRecord.json`.
    - Khôi phục `Button_records` về **Lịch sử**, bổ sung nút **Nung chảy** (`.cl-forge-smelt-btn` + xác nhận `openComicConfirmModal` → `UIEquipSmelReward`), nút **?** (`.cl-forge-rule-btn`) mở `UIRule` **Luật 75, 77, 79**, đồng bộ `hvbv:refresh-mission-dot`, và cho phép bấm `Ghép nhanh` khi thiếu phôi hiển thị toast tiếng Việt rõ ràng.
  - **Bản vá chống lệch cache ES module di động/Cloudflare (`ClassicClientConfig.java`, `templates/index.html` → `v165`):**
    - Đổi `Cache-Control` cho `/classic/v*/**` sang `no-store, must-revalidate` (song song `CDN-Cache-Control: no-store`).
    - Nâng cấp `templates/index.html`: khi phát hiện lỗi `does not provide an export` hoặc khi reload `?_r=...`, tự động nạp lại toàn bộ cây ES module qua tiền tố mới `/classic/v<ver>_<ts>/main.js` để phá sạch cache trình duyệt di động/5G/CDN mà không bị kẹt bản cũ.
- **Ảnh hưởng:** I1 (`8001` Vàng & `8021` Điểm Đúc qua `OriginalRewardService`), I5 (`TYPE_CRAFT_EQUIP=21`), I10 (`GuestCleanupService` xóa `original_equip_compose_logs`), I15.
- **Nghiệm thu:** `F18OriginalEquipForgeIntegrationTest` (**1/1 PASS**: 64 công thức, ghép lẻ, bảo vệ đồ đang mặc, `TYPE_CRAFT_EQUIP=21`, xem trước ghép nhanh đa tầng không sửa DB, ghép nhanh khớp 100%, nung chảy `I1`, lịch sử 3 thao tác mới nhất trước & dọn Guest `I10`), 57/57 file JS qua kiểm tra cú pháp & import/export (`0` lỗi); nghiệm thu live trên `http://localhost:8080/?_r=check165` (`final_step_28.png`: `UIEquip`, nút `?` Luật 75/77/79, `UIEquipRecord` Lịch sử, `UISureAgain` Nung chảy, toast `Ghép nhanh`, `0` console errors, `0` page errors, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F19 — Nghiên Cứu + Xuyên Không (P1) ✅
- **Gốc:**
  - Nghiên Cứu: `G/app/city/UIResearch*.lua` (`HERO_UP_STAR` Thức Tỉnh Điều Tra, `HERO_RESOLVE` Giải Ước Anh Hùng `<=6★`), luật 22 (`TAB_Describe[1529]`), luật 23 (`TAB_Describe[1530]`).
  - Xuyên Không: `G/app/back/UIBackOff*.lua` (`HERO_BEREBORN(_PREVIEW)` Giải Ước `7★–9★` & Giải Ước Cao Cấp `10★–23★ → 9★`, `HERO_CHANGE` Đổi Khế Ước `10★–23★`), `TAB_Return` (`102` dòng `7★..23★`, hệ `1..5` + Hỗn Loạn `7`), `TAB_Exchange` (`10★..23★`), luật 29 (`TAB_Describe[1537]`), luật 30 (`TAB_Describe[1538]`), luật 31 (`TAB_Describe[1539]`).
- **Đã hoàn thành (`v164`):**
  - **BE (`OriginalHeroBackOffService`, `OriginalHeroAwakeningService`, `TAB_Return_1.lua`, `TAB_Exchange_1.lua`, `F19OriginalResearchAndBackOffIntegrationTest`):**
    - **Chặn lỗi hoàn tài nguyên ảo từ Cộng Hưởng & làm sạch `I13`:** `unloadFromLineups(...)` trong `OriginalHeroBackOffService` tự khôi phục `savedBaseLevel` & `savedBaseBreakthrough` từ `ResonanceSlot` trước khi xóa slot (đồng bộ với `OriginalHeroAwakeningService`); `previewReturn(...)` tính hoàn trả dựa trên cấp/đột phá gốc thay vì cấp Cộng Hưởng; `executeReturn` (Tab 1 `7★–9★`) và `convertHero` (Tab 2 `10★–23★` — áp dụng cho từng tướng phôi `5★`) gọi `unloadFromLineups` trước `computeInvestedBetween`, chặn tướng đang giữ ở Triệu Hồi Hệ (`pendingProphetInstanceId`, `409`), xóa dòng `OriginalHeroExpansionState` và gỡ sạch khỏi mọi đội hình/Cộng Hưởng/Phái Cử (`I13`).
    - **Giải Ước Cao Cấp (Tab 3 `10★–23★ → 9★`, Luật 31):** hạ cấp/đột phá gốc trước khi hoàn tài nguyên (không hoàn ảo Cộng Hưởng), đặt lại `liberationFireMask = 0` và `selectedLiberationShapeId = null`, đồng thời **theo Luật 31 mục 3** tự động gỡ các Thiên Phú ở ô `>= 1` (`11★`/`13★`) về túi (`TalentItemRepository`), giữ nguyên ô `0` (`6★`).
    - **Đủ bảng gốc 100%:** bổ sung đủ `102` dòng `TAB_Return_1.lua` (`7★..23★`, gồm hệ `1..5` + Hỗn Loạn `7` với phôi `3616`/`3619`/`10031`) và `TAB_Exchange_1.lua` (`10★..23★`, gồm `19★..23★` → `17` bản thể & `60` sách `1021`).
    - Xác nhận `OriginalHeroAwakeningService.dismantleHero` / `batchDismantle` kiểm tra đầy đủ: chặn khóa (`409`), chặn `>=7★` (`409`), chặn `pendingProphetInstanceId` (`409`), khôi phục gốc Cộng Hưởng trước khi tính hoàn, đồng bộ Tiệm Giải Ước `8015` (`I1`), gỡ mọi trang bị/ấn/bảo khí/phái cử (`I13`) và ghi nhiệm vụ `TYPE_DISMANTLE_HERO = 25` (`I5`).
  - **FE (`screens/research.js`, `templates/index.html` → `v164`):**
    - **Sửa lỗi P0 trắng nội dung toàn bộ 6 popup `UIRule` (`openRuleModal`):** chuyển cả 6 nút `?` (`Button_look`, `Button_tips`, `Button_question`, `Button_details`, `Button_details_1`, `Button_details_2`) từ `{ heading, body }` (không được `core/confirm.js` đọc) sang `{ heading, lines }` kèm toàn văn nguyên bản từ APK của **5 bộ luật: Luật 22, Luật 23, Luật 29, Luật 30, Luật 31**.
    - Cập nhật `getExchangeRule(...)` khớp `TAB_Exchange_1.lua` cho mốc `19★..23★` (`17` bản thể / `60` sách `1021`); phát `hvbv:refresh-mission-dot` & `hvbv:refresh-risks-dot` sau mọi thao tác Thức Tỉnh, Giải Ước, Đổi Khế Ước và Giải Ước Cao Cấp. Nâng `templates/index.html` lên `/classic/v164/`.
- **Ảnh hưởng:** I1 (hoàn tài nguyên & đồng bộ `8015`, chặn hoàn ảo Cộng Hưởng), I5 (`TYPE_DISMANTLE_HERO = 25`), I13 (khóa, `pendingProphetInstanceId`, gỡ đội hình/Cộng Hưởng/Phái Cử/Thiên Phú `>=11★`/expansion), I15.
- **Nghiệm thu:** `F19OriginalResearchAndBackOffIntegrationTest` + `OriginalHeroBackOffAndHighCallIntegrationTest` + `OriginalHeroAwakeningServiceTest` (**13/13 PASS**) + toàn bộ `mvn -B test` xanh **`322/322`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` syntax/import/asset errors, `0` out-of-sync).

### F20 — Cộng Hưởng (P1) ✅
- **Gốc:** `G/app/resonance/*` (`UIResonance`, `UIResonanceSelectHero`, `UIResonanceUnloads`, `UIResonanceIncrease`, `UIResonanceShow`). Message `RESONATE_INIT` / `ATTACHE` / `DEATTACH` / `PRE_DEATTACH` / `UPLV` / `ADVANCED` / `CLEAN_CD` / `OPENBOX` / `EXTENDS*` / `CHANGE` / `HISTORY`. Bảng `TAB_Resonance` (`35` ô, `1014` Đá Cộng Hưởng, CD `1440` phút, xóa CD `100` KC), `TAB_ResonanceLevel` (`340..440`), `TAB_ResonanceStar` (`12★` `+2`, `13★–17★` `+4`, `18★–22★` `+5`, `23★` `+7`), `TAB_ResonanceEquipopen` (`6` nhóm × `3` con, `1171` Thủy Tinh Kế Thừa), `TAB_ResonanceEquip`, `TAB_GlobleValue[10355,10364,10365]`. Luật **21** & Luật **108**.
- **Đã hoàn thành (`v174`):**
  - **BE (`OriginalResonanceCatalog`, `OriginalResonanceState`, `ResonanceDtos`, `ResonanceService`, `ResonanceApiController`, `F20OriginalResonanceIntegrationTest`):**
    - **Tab 1 — Cấp Cộng Hưởng & Tăng Biên Độ (Luật 21):** 6 Chủ Tháp tự động theo cấp cao nhất; `35` ô mở bằng Đá Cộng Hưởng (`1014`) theo đúng bảng `TAB_Resonance` hoặc `500` KC (`POST /slots/unlock?useGems=`); xem trước tháo tướng (`GET /slots/{slotIndex}/remove-preview`); tháo chủ động hoàn cấp/đột phá gốc & vào CD `24h` (`86400s`), làm mới CD ngay bằng `100` KC (`POST /slots/{slotIndex}/clean-cd`); kích hoạt Tăng Biên Độ tại Lv.140 & 6 Chủ Tháp 13★ Lv.340 (`POST /amplify`, mở 6 ô biên độ cộng thêm & reset 6 Chủ Tháp về Lv.1); nâng cấp Biên Độ `340→440` (`POST /level-up`) theo bảng `TAB_ResonanceLevel` (`1001`/`8005`/`8001`); lịch sử trần cấp theo sao (`GET /history`).
    - **Tab 2 — Kế Thừa Trang Bị (Luật 108):** 6 nhóm Cha (`>=13★`, mở Lv.142..152) × 3 ô Con (`>=11★`, ô 1 miễn phí, ô 2/3 mở bằng `50`/`100` Thủy Tinh Kế Thừa `1171` ở Lv.156..180); lọc đúng chuẩn phẩm chất (`Đỏ 3★+`, `Bảo Khí Hoàn Mỹ 3★+`, `Ấn Ký V+`, `Thiên Phú Lv.4`); bổ sung endpoint chi tiết **`GET /api/resonance/equip/groups/{position}/children/{childIndex}/detail`** (`EquipInheritDetailDto` cho `UIResonanceShow`, hiển thị chuyển đổi Vật lý ↔ Phép Luật 108 #4) và bật/tắt độc lập Ấn Ký / Thiên Phú / Bảo Khí (`PUT /toggle`, Luật 108 #5).
    - **Tích hợp đầy đủ `I2`/`I3`/`I4`/`I10`/`I13`/`F12`:** `CombatTeamBuilderService` áp dụng `resolveInheritedLoadout` trong chiến đấu thật; chặn đặt Cha & Con cùng chuỗi vào cùng 1 đội hình (`findInheritLineupConflict`, Luật 108 #1); `OriginalHeroLiberationService.computeResonanceLevel` đọc cấp Biên Độ thực `getEffectiveResonanceLevel` (`F12`); giải phóng khỏi chuỗi khi giải ước/thức tỉnh (`I13`); `GuestCleanupService` dọn sạch `resonance_slots` & `original_resonance_states` (`I10`).
  - **FE (`core/api.js`, `screens/resonance.js`, `main.js`, `templates/index.html` → `v174`):**
    - Đồng bộ **100% route & DTO** giữa `core/api.js` / `screens/resonance.js` với `ResonanceApiController` / `ResonanceDtos` (xóa sạch toàn bộ 9 route lệch trước đó trong `audit_deep_v2.mjs`): `UIResonance` 2 tab + `6` ô Biên Độ, `UIResonanceSelectHero`, `UIResonanceUnloads`, `UIResonanceIncrease`, `UIResonanceShow`, nút `?` mở chuẩn `UIRule` **Luật 21 & Luật 108**.
    - Gắn chấm đỏ `.cl-resonance-dot` (`I8`) trên công trình Tháp Cộng Hưởng ở Thành Chính (`main.js`, sự kiện `hvbv:refresh-resonance-dot`). Nâng `templates/index.html` lên `/classic/v174/`.
- **Ảnh hưởng:** I1 (`1014`, `1171`, `1001`, `8005`, `8001`, `8002`), I2/I3 (cấp đồng bộ & lớp phủ Kế Thừa Trang Bị trong chiến đấu), I4 (chặn Cha+Con trùng đội hình), I8 (chấm đỏ Thành Chính `.cl-resonance-dot`), I10 (`resonance_slots` + `original_resonance_states`), I13 (tự gỡ khỏi Cộng Hưởng/Kế Thừa khi tiêu hao), **F12 (`OriginalHeroLiberationService` đọc `amplifiedLevel`)**, I15.
- **Nghiệm thu:** `F20OriginalResonanceIntegrationTest` + `ResonanceServiceTest` (**2/2 PASS**: gán/xem trước tháo/CD 24h chặn gán lại `409`/làm mới CD `100` KC, mở ô bằng Đá `1014`, Tăng Biên Độ `340→341`, F12 đọc đúng `resonanceLevel=341`, `RESONATE_HISTORY` `6×13★ = +24`, Kế Thừa Trang Bị Cha `13★` → Con `11★`, mở ô Con 2 bằng `1171`, chi tiết `UIResonanceShow` + `PUT /toggle` + `resolveInheritedLoadout`, chặn Cha+Con trùng đội hình, giải phóng `I13`, dọn Guest `I10`); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, **`0` route Cộng Hưởng lệch**).

### F21 — Điện Anh Linh (P2) ✅
- **Gốc:** `G/app/myHero/UIHeroUpload*.lua` (`UIHeroUpload`, `UIHeroUploadSelect`, `UIHeroUploadConfirm`, `UIHeroUploadAchivement`, `UIHeroUploadFall`). Message `HEROSAVE_GETINFO` / `UPLOAD` / `REWARD` / `ACHIEVEREWARD` / `TOBEBORN`. Bảng `TAB_HeroSoul` (39 anh hùng), `TAB_HeroSoulReward` (17 mốc), `TAB_Drop` (`58001..58017`), `TAB_GlobleValue[10468..10472]`, `TAB_Vip[60007]`. Luật **118** (`TAB_Describe[4804..4807]`).
- **Đã hoàn thành (`v167`):**
  - **BE (`OriginalHeroUploadService`, `OriginalHeroUploadApiController`, `OriginalHeroUploadDtos`, `OriginalHeroUploadState`, `F21OriginalHeroUploadIntegrationTest`):**
    - **Thay thế hoàn toàn QUY ƯỚC số ô bằng công thức chuẩn APK (`UIHeroUpload.lua:55-63`):** `maxSlots = 2 (GV[10470]) + floor(max(0, playerLevel - 110) / 5) (GV[10468/10471]) + VIP bonus (TAB_Vip[60007]: VIP 5..7 +1, 8..10 +3, 11..13 +5, 14..17 +8, 18+ +10)` đọc trực tiếp qua `OriginalVipService.getCurrentVipLevel(playerId)`.
    - **Chuẩn hóa điều kiện tải lên theo Luật 118 #2 & `I13`:** yêu cầu đúng `5★` tư chất `>= 16` (hoặc thuộc `TAB_HeroSoul`), **chặn hệ Hỗn Loạn (`race == 7`, `409`)**, chặn tướng đang khóa / đang chờ Triệu Hồi Hệ (`pendingProphetInstanceId`, `409`) / đang bày trong bất kỳ đội hình nào gồm `formation_slots` & `original_mode_lineups` (`I13`).
    - **Hoàn tài nguyên & dọn sạch `I1`/`I13`:** khôi phục `savedBaseLevel`/`savedBaseBreakthrough` từ `ResonanceSlot` trước khi xóa slot (bị động không CD theo Luật 21 #5, ngăn hoàn ảo Cộng Hưởng), hoàn 100% Vàng/EXP/Đá Tiến Bậc đã đầu tư + Búp Bê 5★ phe tương ứng (`10021..10025`, `I1`), gỡ toàn bộ trang bị/ấn/thiên phú/bảo khí/Phái Cử/Kế Thừa Trang Bị qua `loadoutService.unequipEverythingFromHero(...)` & xóa `OriginalHeroExpansionState` (`I13`).
    - **Lưu `peakScore` (`maxsouce`):** bổ sung cột bền vững `peak_score` trên `original_hero_upload_states` để 17 mốc Thành Tựu xét theo điểm cao nhất từng đạt (`UIHeroUpload.lua:168`), không bị tụt khi Giáng Thế; Anh Linh Chi Lễ ngày vẫn xét theo điểm hiện tại (`I7` reset 0h).
    - **Luật 118 #4 (`UIHeroUploadFall`):** mở rộng `POST /api/original/hero-upload/reborn/{index}` hỗ trợ tùy chọn tiêu hao `1 × Búp Bê phe 5★ (10021..10025)` hoặc `1 × Anh hùng 5★ cùng phe` (kèm dọn `I13` & hoàn tài nguyên) cùng phí `u_RebornCost` (`30` KC), giữ tương thích ngược hoàn toàn với gọi Giáng Thế nhanh `30` KC.
  - **FE (`screens/hero-upload.js`, `core/api.js`, `main.js`, `templates/index.html` → `v167`):**
    - Thay toast cũ trên nút `?` (`Button_ques`) bằng **`openRuleModal` chuẩn Luật 118** (4 điều nguyên văn `TAB_Describe[4804..4807]`).
    - Thêm hộp xác nhận trước khi tải lên hiển thị đúng Búp Bê `10021..10025` & `+điểm` sẽ nhận; nâng cấp thông báo nhận Búp Bê / Anh Linh Chi Lễ / Thành Tựu sang **`openRewardModal`**; hiển thị `peakScore` trên `UIHeroUploadAchivement` và chi tiết sức chứa (`Cơ bản + Cấp + VIP`) trên `UIHeroUpload`.
    - Gắn chấm đỏ `I8` trên nút `Thành tựu`, nút `Anh Linh Chi Lễ` và công trình Thành Chính `.cl-hero-upload-dot` (`hvbv:refresh-hero-upload-dot`). Nâng `templates/index.html` lên `/classic/v167/`.
- **Ảnh hưởng:** I1 (Búp Bê `10021..10025`, hoàn cấp/đột phá, `TAB_Drop` `58001..58017`), I7 (quà ngày 0h), I8 (chấm đỏ nút & Thành Chính), I10 (`GuestCleanupService` xóa `original_hero_upload_states`), I13 (chặn khóa/`pendingProphet`/mọi đội hình, khôi phục Cộng Hưởng, gỡ sạch trang bị/Phái Cử/Kế Thừa/expansion), I15.
- **Nghiệm thu:** `F21OriginalHeroUploadIntegrationTest` + `OriginalHeroUploadServiceTest` + `F19OriginalResearchAndBackOffIntegrationTest` (**8/8 PASS**: công thức ô `GV[10468..10471]` + `TAB_Vip[60007]`, chặn Hỗn Loạn/tư chất `<16`/`6★`/`pendingProphet`/`RANKDEF`, chống hoàn ảo Cộng Hưởng, `peakScore`, Giáng Thế bằng Búp Bê & tướng 5★ cùng phe); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).

### F22 — Thần Khí (P1) ✅
- **Gốc:** `G/app/magic/*` (`UIMagic`, `UIMagicSeal`, `UIMagicWish`, `UIMagicWishFight`, `UIMagicSmelt`, `UIMagicChange`). Message `ARTIFACT_*`, `AINGRADE_*`. Bảng `TAB_Artifact*` (`TAB_Artifact`, `TAB_ArtifactUpgrade`, `TAB_ArtifactSkillUp`, `TAB_ArtifactRefine`, `TAB_ArtifactReopen`, `TAB_ArtifactBlessing`, `TAB_ArtifactSmelt`), `TAB_AinGrandeLevel` (`100` tầng × `10` ải). Luật **6, 116, 117**.
- **Đã hoàn thành (`v168`):**
  - **Dữ liệu APK & CSB (`original-artifacts-wish.json`, `OriginalArtifactWishCatalog`, `UIMagicWish.json`, `UIMagicWishFight.json`, `UIMagicSmelt.json`):**
    - Xuất trọn bộ `TAB_ArtifactReopen` (`46` bậc `0..45`), `TAB_ArtifactBlessing` (`181` bậc `0..180`), `TAB_ArtifactSmelt` (`10` công thức luyện hóa sang `1054` ×30), và `TAB_AinGrandeLevel` (`1.000` ải / `100` tầng) vào `static/classic/data/original-artifacts-wish.json`.
    - Xuất 3 bố cục CSB gốc `UIMagicWish.csb`, `UIMagicWishFight.csb`, `UIMagicSmelt.csb`.
  - **BE (`OriginalArtifactState`, `OriginalArtifactDtos`, `OriginalArtifactService`, `OriginalArtifactApiController`, `CombatEngineService`, `F22OriginalArtifactIntegrationTest`):**
    - Thêm cột nullable `wish_json` trên `original_artifact_states` (an toàn cho `ddl-auto=update`, dọn sạch trong `GuestCleanupService` `I10`).
    - **Giải Phong Ấn & Chúc Phúc (`POST /api/original/artifacts/reopen`, `/blessing`, `GET /wish` — Luật 116):** kiểm tra Lv.90+, yêu cầu Giải Phong Ấn lần đầu mới được Chúc Phúc & giới hạn cấp Chúc Phúc theo `BlessingMax` (`1..180`, Luật 116 #4), tiêu `1193` (Thủy Tinh Hồng Ngọc) & `1192` (Thạch Anh Thủy Tinh) + `8001` Vàng, cộng vĩnh viễn HP (`2`) & Công (`3`) của Chúc Phúc vào `computeTeamAttrMap` (`I2`).
    - **Nâng cấp chiến đấu `I3` (`CombatEngineService.ArtifactCombatSpec` & `executeArtifactSkill`):** áp dụng đủ 3 cơ chế gốc cho 5 Thần Khí (`60001..60005`): hệ số sát thương **Tinh Luyện** (Luật 6 #4), cộng **% Công của anh hùng có lực chiến thấp nhất trong đội ra trận** từ **Chúc Phúc** (`AttGet`, Luật 116 #2), và xác suất **15%→100% đánh thêm +1 mục tiêu địch** từ **Giải Phong Ấn** (`Show`, Luật 116 #3).
    - **Luyện Hóa (`POST /api/original/artifacts/smelt`):** tiêu nguyên liệu theo `TAB_ArtifactSmelt` trao `30×` Huyễn Hồn Thần (`1054`) qua `OriginalRewardService` (`I1`).
    - **Ain Grande / Aincrad (`GET /aincrad`, `POST /aincrad/challenge`, `POST /aincrad/box/{boxIndex}` — Luật 117 & Q25):** kiểm tra Lv.90 & đội hình ra trận `>= 5` tướng (`409` nếu thiếu), đánh thật qua `OriginalMonsterBattleService` (`I3`), yêu cầu thắng **và sống sót `>= 5` tướng** mới tính vượt ải (Luật 117 #2), rơi `TAB_Drop` qua `OriginalRewardService` (`I1`), và mở 3 rương tiến độ mốc 3/6/10 mỗi tầng (lần đầu `firstProgressDropId`, lặp lại `progressDropId`, Luật 117 #6).
  - **FE (`core/api.js`, `screens/magic.js`, `screens/line.js`, `templates/index.html` → `v168`):**
    - Mở khóa nút **Chúc Phúc** (`Button_wish`) trên `UIMagic` dẫn vào CSB **`UIMagicWish`** (5 Thần Khí quanh vòng tròn kèm `% +1 mục tiêu`, bảng Giải Phong Ấn & Chúc Phúc, nút **Ain Grande** mở **`UIMagicWishFight`** 10 ải + 3 rương, nút **Luyện Hóa** mở **`UIMagicSmelt`**).
    - Nâng cấp `ARTIFACT_RULE` (`Button_explain`) với đầy đủ nguyên văn APK **Luật 6, Luật 116, Luật 117**; giữ tích hợp `I4` (`Panel_artifact_my` → `UIMagicChange` trên `screens/line.js`) & đồng bộ chấm đỏ nhiệm vụ `hvbv:refresh-mission-dot` (`I5` Type 76/77).
- **Ảnh hưởng:** I1 (`1010/1011/1012/1013/1024/1054/1192/1193`), I2 (cộng dồn 5 Thần Khí + Chúc Phúc), **I3 (ST thực + Tinh Luyện + Chúc Phúc tướng yếu nhất + Giải Phong Ấn +1 mục tiêu + đánh thật Ain Grande)**, I4 (`Panel_artifact_my` trong `UILine`), I5 (`TYPE_ARTIFACT_UNLOCK=76`, `TYPE_ARTIFACT_EQUIP=77`), I10 (`original_artifact_states`), I15.
- **Nghiệm thu:** `F22OriginalArtifactIntegrationTest` (**1/1 PASS**) + toàn bộ `mvn -B -o test` xanh **`325/325`** (`0` fail, `0` error, `2` skipped); cú pháp ES module `0` lỗi; nghiệm thu live trên `http://localhost:8080/?_r=f22check` (`final_step_22.png`: `UIMagic` 3 tab, `UIRule` Luật 6/116/117, `UIMagicWish` 5 Thần Khí + khung Giải Phong Ấn/Chúc Phúc, `UIMagicSmelt`, `UIMagicWishFight` 10 ải + 3 rương + Luật 117, `0` console error, `0` page error, `0` HTTP `>=400` trên Thần Khí, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F23 — Duel Disk + Thẻ Bài (P1) ✅
- **Gốc:** `G/app/bag/UIDuelCard*.lua`, `UIDuelDisk*`, `G/app/fight/Dueldisk.lua`. Message `DUELDISK_LIST` / `UP_LV` / `BREAK_LV`, `CARD_IDENTIFY*` / `INLAY` / `STRIP` / `UP_STAR` / `EVOLVE` / `LOCK` / `RESOLVE` / `SHOP_SIMPLE_BUY`. Bảng `TAB_Dueldisk*` (`Grade`, `Level`, `Hole`, `Open`, `Story`), `TAB_DuelCard` (`145` thẻ / `19` họ), `TAB_DuelCardonce`, `TAB_DuelcardEntrust` (`3` gói bài, bảo hiểm Atem `FloorNum=10`), `TAB_SimpleShop[3501]`. **Luật 88** (*Giám định Duel Disk*, `TAB_Describe[3420..3422]`) & **Luật 89** (*Khảm Duel Disk*, `TAB_Describe[3423..3432, 3894..3896]`) *(lưu ý: Luật 96 là Duyên Phận Anh Hùng, Luật 100 là Chiến Xa trong APK)*.
- **Đã hoàn thành (`v169`):**
  - **BE (`OriginalDuelDiskState`, `OriginalDuelDiskDtos`, `OriginalDuelDiskService`, `OriginalDuelDiskApiController`, `CombatEngineService`, `F23OriginalDuelDiskIntegrationTest`):**
    - Kế thừa đầy đủ hệ thống chuẩn APK: `8` bậc Duel Disk (`TAB_DueldiskGrade`), `240` cấp (`TAB_DueldiskLevel`), `4` ô khảm (`TAB_DueldiskHole`), `145` thẻ bài / `19` họ (`TAB_DuelCard`), `3` gói giám định (`3501` Thẻ Di Tích, `3502` Thẻ Vạn Tượng, `3503` Thẻ Chiến Đấu kèm bảo hiểm Atem `10` lần `TAB_DuelcardEntrust`), tăng sao / tiến hóa / phân tách (Kính Toái `u_Resolve` hoàn Chìa Khóa Ngàn Năm `1144` theo Luật 89 #10), `computeTeamAura` (`I2`), `buildCombatSpec` + `CombatEngineService.executeOriginalDuelCardSkill` (`I3`), và dọn sạch khi xóa Guest (`GuestCleanupService` `I10`).
    - Bổ sung **`CARD_LOCK` (`POST /api/original/duel-disk/cards/{cardConfigId}/lock`)**: cột `locked_cards_json` trên `original_duel_disk_states` & cờ `locked` trên `CardViewDto`; khóa thẻ chặn phân tách đơn (`409`), tự động bỏ qua thẻ đã khóa khi phân tách hàng loạt (`resolveCardsBulk`), và tự chuyển trạng thái khóa sang thẻ bậc cao khi lên sao (`starUpCard`) / tiến hóa (`evolveCard`).
    - Bổ sung **`SHOP_SIMPLE_BUY` (`POST /api/original/duel-disk/packs/buy-relic?count=`, `TAB_SimpleShop[3501]`, Luật 89 #6)**: mua `1..12` Thẻ Di Tích (`3501`) mỗi ngày bằng `1.800.000` Vàng/gói (`I1`), giới hạn `12/ngày` lưu trên `relic_pack_buy_date` & `relic_pack_bought_today`, tự reset `00:00` qua `GameTime.today()` (`I7`).
  - **FE (`screens/dueldisk.js`, `core/api.js`, `templates/index.html` → `v169`):**
    - Hiển thị huy hiệu khóa `🔒` trên ô thẻ bài trong `UIDuelDiskBag` và nút bấm **🔒 Đã khóa / 🔓 Khóa thẻ** trong popup `UITipsDuelCard` (vô hiệu hóa nút Phân tách khi thẻ đang khóa).
    - Nối nút mua `Button_buy` trên thẻ `3501` (*Thẻ Di Tích*) ở `UIDuelCardIdentify` mở `openShopBuyModal` (chọn số lượng `1..còn lại`, `1.8M` Vàng/gói, tối đa `12/ngày`).
    - Gắn chấm đỏ `I8` trên nút `Giám định` (`Button_identify` khi có gói thẻ `3501..3503`) và nút `Duel Disk` (`Button_dueldisk` khi đủ tài nguyên tăng cấp hoặc đột phá); xác nhận `UIRule` **Luật 88 & Luật 89** nguyên văn APK. Nâng `templates/index.html` lên `/classic/v169/`.
- **Ảnh hưởng:** I1 (`1141/1142/1144/1145/1146/3501..3503/8001` qua `OriginalRewardService`), I2 (`computeTeamAura` cộng chỉ số toàn đội từ cấp/bậc Duel Disk & 4 ô thẻ khảm), I3 (`CombatEngineService.executeOriginalDuelCardSkill`), I7 (reset mua Thẻ Di Tích `12/ngày` lúc 0h), I8 (chấm đỏ Giám định & Duel Disk), I10 (`GuestCleanupService` xóa `original_duel_disk_states`), I15.
- **Nghiệm thu:** `F23OriginalDuelDiskIntegrationTest` + `OriginalDuelDiskApiIntegrationTest` (**6/6 PASS**: `CARD_LOCK` bảo vệ phân tách đơn/hàng loạt & chuyển khóa khi lên sao, `TAB_SimpleShop[3501]` mua Vàng `1.8M` + chặn vượt `12/ngày` + reset 0h `I7`, `computeTeamAura` `I2`, phân tách Kính Toái `3151` hoàn `2×1144` theo Luật 89 #10, dọn Guest `I10`); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, khớp đủ Spring routes).

### F24 — Guild (P2) ✅
- **Gốc:** `G/app/guild/*` (`UIGuildCreate`, `UIGuildHall`, `UIGuildMain`, `UIGuildBuild`, `UIGuildActive`, `UIGuildRed`, `UIGuildCopies`, `UIGuildBoss`, `UIGuildSkill`, `UIGuildLog`, `UIGuildRank`). Message `FACTION*`. Bảng `TAB_Guild`, `TAB_GuildBuild`, `TAB_GuildActive`, `TAB_GuildMembersLv` (`1..50`), `TAB_GuildRedEnvelope` (`32/33/34`), `TAB_GuildLevel` (`1..150`), `TAB_GuildBossLevel` (`1..10`), `TAB_GuildBossReward` (`50` mốc), `TAB_Mail[1, 10, 11]`, `TAB_GlobleValue[10015, 10016]`. Luật **2, 3, 24, 25, 26, 27, 41**. (`FACTIONWAR_*` / `AUCTION_*` liên server → ➖.)
- **Đã hoàn thành (`v170`):**
  - **BE (`OriginalGuildPlayerState`, `OriginalGuildDtos`, `OriginalGuildService`, `OriginalGuildApiController`, `GuestCleanupService`, `F24OriginalGuildIntegrationTest`):**
    - Thêm 4 cột nullable trên `original_guild_player_states` (an toàn `ddl-auto=update`): `last_copy_damage`, `copy_buy_used_today`, `red_sent_by_type_json`, `killed_copy_chapters_json` (tự reset `00:00` qua `GameTime.today()` `I7`, riêng `killed_copy_chapters_json` giữ vĩnh viễn theo Luật 2 #6).
    - **PB Guild — Càn quét & Mua lượt (Luật 2 #2–#7, QUY ƯỚC Q27):**
      - Căn chỉnh Buff PB Guild chuẩn APK `TAB_GlobleValue[10015..10016]`: `20` KC/lần, `+2%` Công/cấp, tối đa `10` cấp = `+20%` (Luật 2 #5).
      - Bổ sung `POST /api/original/guild/copies/buy` (mua thêm tối đa `2` lượt/ngày: `50` KC rồi `100` KC, `409` nếu quá hạn, Luật 2 #3) và `POST /api/original/guild/copies/sweep` (Càn quét kế thừa `lastCopyDamage` lần đánh gần nhất trong ngày, yêu cầu đánh ≥ 1 lần/ngày, Luật 2 #4).
      - Khi hạ Thủ Vệ PB Guild: cộng EXP Guild (`100 + chapter × 5`, Luật 2 #2), gửi **Thư hệ thống `TAB_Mail[11]` (*Kích sát PB Guild*) & `TAB_Mail[10]` (*Xếp hạng PB Guild*)** kèm Cống Hiến `8007` & Vàng `8001` qua `OriginalMailService` (`I12`), chặn nhận lặp thưởng kích sát/xếp hạng cùng chương dù đổi Guild (Luật 2 #6), trừ Chương 150 hồi sinh vô hạn (Luật 2 #7).
    - **Lì Xì Guild — Giới hạn 10 lần/loại/ngày (Luật 41 #6):** kiểm tra `red_sent_by_type_json` per `typeId` (`409` khi đủ `10/10`, reset `00:00` `I7`), trả `sentToday` / `dailyLimit` trên `RedTypeDto`.
    - **Chấm đỏ `I8` & Dọn Guest `I10`:** thêm cờ `hasRedDot` trên `OriginalGuildOverviewDto` (xây dựng, lượt PB/Boss, nhiệm vụ/rương Sôi Nổi, mốc Thủ Lĩnh, bao Lì Xì chưa mở); bổ sung `originalGuildExtraRepo.deleteByGuildId(guild.getId())` trong `GuestCleanupService` khi giải tán Bang không phải NPC bị mồ côi.
  - **FE (`core/api.js`, `screens/guild.js`, `screens/guild-original.js`, `main.js`, `templates/index.html` → `v170`):**
    - Mở khóa **`Button_raiding` (*Càn quét*)**, **`Panel_buy`** (`Mua thêm: X/2`, `Lượt đánh: Y/Z`, nút `+` `Button_add_num` kèm `openComicConfirmModal`), và hiển thị `openRewardModal` khi càn quét PB Guild; mở khóa `Button_rank` trên `UIGuildBoss`; hiển thị tiến độ `Hôm nay: X/10` trên từng loại Lì Xì `UIGuildRed`.
    - Gắn **`openRuleModal` nguyên văn APK** đầy đủ Luật **2, 3, 24, 25, 26, 27, 41** trên `UIGuildHall` (`Button_guild_rule`), `UIGuildMain` (`Button_tips`), `UIGuildBuild` (`Button_help`), `UIGuildCopies` (`Button_tips`), `UIGuildBoss` (`Button_ques`).
    - Gắn chấm đỏ `.cl-guild-dot` (`I8`) trên nút Bang Hội Thành Chính (`main.js`) đồng bộ qua `hvbv:refresh-guild-dot`, cùng `hvbv:refresh-mission-dot` & `hvbv:refresh-mail-dot`.
- **Ảnh hưởng:** I1 (`OriginalRewardService` + `8007`), I2 (Kỹ năng Guild + hào quang Sôi Nổi `computeActiveAura`), I3 (PB Guild 150 chương & Thủ Lĩnh Guild đánh thật), I5 (`TYPE_GUILD_BUILD`, `TYPE_GUILD_BOSS`, `TYPE_GUILD_BOSS_KILL`), I7 (reset 0h), I8 (chấm đỏ `.cl-guild-dot`), I9 (Tiệm Bang), I10 (`GuestCleanupService` gồm cả `original_guild_extra_states`), I11 (`GET /api/ranks/GUILD`), I12 (`TAB_Mail[1, 10, 11]`), I14 (Video `GUILD`), I15.
- **Nghiệm thu:** `F24OriginalGuildIntegrationTest` + `OriginalGuildApiIntegrationTest` (**3/3 PASS**) + toàn bộ `mvn -B -o test` xanh **`328/328`** (`0` fail, `0` error, `2` skipped); cú pháp ES module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`final_step_22.png`: `UIGuildCreate`, `UIGuildHall` + Luật 41/24–27, `UIGuildBuild` + Luật 3, `UIGuildRed` `0/10`, `UIGuildBoss` + `Button_ques`/`Button_rank`, `UIGuildCopies` với `Panel_buy`, `Button_challenge`, `Button_raiding`, `Button_tips` Luật 2, `Buff +2% Công`, `0` console error, `0` page error, `0` HTTP `>=400` trên Guild, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F25 — Lệnh Thợ Săn / Chiến Lệnh / Huy hiệu (P2) ✅
- **Gốc:** `G/app/activity/UIActivityFund.lua` (`Activityid 1048`), `G/app/city/UIActivityHunter*.lua` (`UIActivityHunter`, `UIActivityHunterUp`), `G/app/activity/UIActivityEight.lua`. Message `ACTIVITY_ONREWARD(_LIST)`, `MISSION_GET_MAINQUEST_REWARD`. Bảng `TAB_MainQuest` (`32` bậc), `TAB_MainQuestAdv` (`125` nhiệm vụ), `TAB_ActivityEightdays` (`8` ngày), `TAB_RoleHead` (`104` Gon Freess / `105` Kurapika / `106` Hisoka). Luật **55** (*Lệnh Bài Hades*, `TAB_Describe[2014]`) & Luật **59** (*Chiến Lệnh Anh Linh*, `TAB_Describe[2084]`).
- **Đã hoàn thành (`v171`):**
  - **BE (`OriginalActivityState`, `OriginalActivityDtos`, `OriginalActivityService`, `OriginalActivityApiController`, `OriginalMissionService`, `OriginalShopExtrasService`, `ChatService`, `F25OriginalActivityAndFundsIntegrationTest`):**
    - **Hoàn thiện trọn bộ hook nhiệm vụ `I5` của Huy Hiệu Thợ Săn (`TAB_MainQuestAdv`):** nối trực tiếp 4 bộ đếm còn thiếu (`TYPE_SHOP_BUY_COUNT=57` & `TYPE_SHOP_DIAMOND_SPEND=106` trong `OriginalShopExtrasService.buyGoods`, `TYPE_GOLD_EXCHANGE=114` trong `OriginalShopExtrasService.buyGold`, `TYPE_WORLD_CHAT=104` trong `ChatService.send`), đồng thời đếm bạn bè `ACCEPTED` cả 2 chiều cho Type `80` (*Thêm bạn*).
    - **Chiến Lệnh đa tuyến (`UIActivityFund` — Luật 55 & Luật 59, QUY ƯỚC Q26):** bên cạnh **Chiến Lệnh Anh Linh** (`30` bậc EXP Thường/Cao Cấp, mở bằng `1.280` KC), bổ sung cột nullable `fund_state_json` trên `original_activity_states` (an toàn `ddl-auto=update`, dọn sạch trong `GuestCleanupService` `I10`) và triển khai **3 tuyến Chiến Lệnh mốc tiến độ thật** (`CAMPAIGN` *Chiến Lệnh Chính Tuyến* 10 mốc ải `10..300`, `TOWER` *Chiến Lệnh Leo Tháp* 10 mốc tầng `15..300`, `HADES` *Lệnh Bài Hades* 10 mốc tầng Cung Hades `1..10`) qua 3 endpoint `POST /api/original/activity/funds/{code}/unlock-elite`, `/claim/{index}?track=free|elite`, `/claim-all` (mở Cao Cấp `980` KC — không nạp tiền thật; trao quà chuẩn APK qua `OriginalRewardService` `I1` & ghi `TYPE_WAR_PASS_CLAIM=93` `I5`).
    - **Mở khóa Avatar Thợ Săn `TAB_RoleHead[104, 105, 106]`** theo bậc Huy Hiệu (`1★` Lv.11 → Gon Freess `104`, `2★` Lv.21 → Kurapika `105`, `3★` Lv.31 → Hisoka `106`) và bổ sung `hunterClaimableCount` / `fundClaimableCount` / `totalRedDots` (`I8`).
  - **FE (`screens/activity.js`, `core/api.js`, `main.js`, `templates/index.html` → `v171`):**
    - **`UIActivityFund` (`openWarPass`):** mở lại nút `?` (`Button_des`) nối **`openRuleModal` chuẩn APK Luật 59 & Luật 55**; bổ sung thanh chuyển **4 tuyến Chiến Lệnh** (*Anh Linh / Chính Tuyến / Leo Tháp / Hades*) kèm chấm đỏ từng tuyến, nút Mở Cao Cấp, Nhận từng mốc, Nhận nhanh và popup thưởng **`openRewardModal`**.
    - **`UIActivityHunter` & `UIActivityEight`:** hiển thị trạng thái mở khóa Avatar Thợ Săn `1★/2★/3★`, thêm nút **Đi ngay** (`classic:goto`) theo `jumpId` trên nhiệm vụ chưa hoàn thành, dùng **`openRewardModal`** khi nhận thưởng.
    - **Chấm đỏ Thành Chính (`I8`):** gắn chấm đỏ `.cl-act-dot-eightdays`, `.cl-act-dot-warpass`, `.cl-act-dot-hunter` trên thanh Hoạt Động (`main.js`) tự đồng bộ qua `hvbv:refresh-activity-dot` & `hvbv:refresh-mission-dot`. Nâng `templates/index.html` lên `/classic/v171/`.
- **Ảnh hưởng:** I1 (`OriginalRewardService`: `8002`, `1003`, `1001`, `1008`, `8028`, `1600056`, `TAB_Drop` `29201..29209`), I5 (nối đủ `57/80/93/104/106/114` & `addWarPassExp`), I7 (đăng nhập 8 ngày theo `GameTime.today()`), I8 (chấm đỏ 3 nút Thành Chính + 4 tab Chiến Lệnh), I10 (`original_activity_states`), I15.
- **Nghiệm thu:** `F25OriginalActivityAndFundsIntegrationTest` + `OriginalActivityApiIntegrationTest` (**3/3 PASS**: World Chat `104`, Đổi Vàng `114`, Mua Tiệm KC `57+106`, Bạn bè 2 chiều `80`, 3 tuyến Chiến Lệnh Chính Tuyến/Leo Tháp/Lệnh Bài Hades + chặn trùng/khóa `409` + mở Cao Cấp `980` KC + `TYPE_WAR_PASS_CLAIM=93`, mở Avatar `104/105/106`, dọn Guest `I10`); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, khớp đủ Spring routes).

### F26 — Bạn bè / Chat / Xếp hạng / Hồ sơ (P2) ✅
- **Gốc:**
  - Bạn bè: `G/app/friend/*` (`UIFriend`, `UIFriendFind`, `NFRIEND_*`, `TAB_Gift`, `TAB_GlobleValue[116]=100`, `TAB_Drop[3101/3102]`).
  - Chat: `G/app/mainhome/UIChat.lua` (`UIChat`, `CHAT_*`, kênh Thế giới / Bang hội / Hệ thống + thẻ chia sẻ `[REPLAY:<id>]`).
  - Xếp hạng: `G/app/rank/*` (`UIRank`, `UIRankShow`, `UIRankReward`, `RANKING_*`, `TAB_RankReward` `123` mốc, `TAB_Drop[501]=50 KC`).
  - Hồ sơ: `G/app/space/*` (`UISpace`, `UISpaceFigure`, `UISpaceSetUp`, `UISpaceRename`, `UILogin`, `PLAYER_CHANGENAME`, `CHANGE_APPEARANCE`, `UNLOCK_FRAME`, `TAB_RoleHead` / `TAB_RoleHeadFrame` `54` khung / `TAB_RoleModel` / `TAB_RoleTitle`).
- **Đã hoàn thành (`v173`):**
  - **Dữ liệu APK & CSB (`original-rank-rewards.json`, `original-role-frames.json`, `UIRankReward.json`, `OriginalRankRewardCatalog`, `OriginalRoleCosmeticCatalog`):**
    - Xuất trọn bộ `123` mốc thưởng máy chủ `TAB_RankReward_1.lua` (`40` Lực chiến + `34` Vượt ải + `49` Tháp Vô Tận, mỗi mốc `50× 8002` Kim Cương theo `TAB_Drop[501]`), `54` khung AVA `TAB_RoleHeadFrame_1.lua`, và bố cục CSB gốc **`UIRankReward.json`**.
  - **BE (`PlayerProfile`, `OriginalRewardService`, `RankService`, `RankApiController`, `RankDtos`, `SocialService`, `ChatService`, `SocialDtos`, `PlayerExtrasService`, `PlayerExtrasApiController`, `Epic13BDtos`, `F26SocialChatRankProfileIntegrationTest`):**
    - Thêm 4 cột nullable trên `player_profiles` (an toàn `ddl-auto=update`): `avatar_frame_id`, `role_model_id`, `claimed_rank_rewards_json`, `friend_gift_send_count`.
    - **Bạn bè (`SocialService` + `OriginalRewardService`):** căn chỉnh giới hạn `100` bạn (`GV[116]`), ánh xạ `8027` (*Quà Bạn Bè*) vào `OriginalRewardService` (`I1`), tặng quà thưởng `10.000` Vàng (`TAB_Gift[1]` `Drop 3102`, tối đa `10` lần/ngày), nhận quà thưởng `20× 8027` + `10.000` Vàng (`TAB_Gift[2]` `Drop 3101`, tối đa `20` lần/ngày), đồng bộ `avatarModelId` vào `brief()`, thêm `hasRedDot` (`I8`).
    - **Chat (`ChatService`):** nạp batch `senderAvatar` (`herohead_<modelId>`) cho mỗi tin nhắn trong `buildFeed`, giữ `TYPE_WORLD_CHAT=104` (`I5`), lọc lặp/spam & thẻ phát lại `[REPLAY:<id>]`.
    - **Xếp hạng (`RankService` + `RankApiController`):** bổ sung `GET /api/ranks/{type}/rewards` và `POST /api/ranks/{type}/rewards/{rewardId}/claim` (xác thực đỉnh máy chủ `POWER`/`CAMPAIGN`/`TOWER`, chặn nhận trùng/chưa đạt `409`, trao `50× 8002` KC qua `OriginalRewardService` `I1`), trả `claimableRewards` & `totalClaimableRewards` (`I8`).
    - **Hồ sơ (`PlayerExtrasService` + `PlayerExtrasApiController`):** bổ sung `POST /api/profile-card/frame/{frameId}` (`54` khung `TAB_RoleHeadFrame`, chặn khung chưa mở `409`, QUY ƯỚC Q28) và `POST /api/profile-card/model` (`TAB_RoleModel`), trả danh sách `frames`, `avatarFrameId`, `avatarFrameIcon`, `roleModelId` trên `ProfileCardDto`.
  - **FE (`core/api.js`, `screens/rank.js`, `screens/account.js`, `screens/friends.js`, `screens/chat.js`, `main.js`, `templates/index.html` → `v173`):**
    - **Xếp hạng (`screens/rank.js`):** mở lại **`Button_box`** kèm huy hiệu số mốc nhận được trên 3 thẻ `POWER`/`CAMPAIGN`/`TOWER` ở `UIRank`, xây màn **`UIRankReward`** chuẩn CSB gốc kèm `openRewardModal`.
    - **Hồ sơ (`screens/account.js`):** thay popup chọn ảnh/tôn hiệu tạm bằng CSB gốc **`UISpaceFigure.json`** đủ **4 tab** (*AVA*, *Khung AVA*, *Hình tượng*, *Tôn hiệu*) sạch 100% chữ Hán, phủ khung `.cl-head-frame` lên `Image_hero_head` trên `UISpace`.
    - **Chat (`screens/chat.js`):** hiển thị ảnh đại diện thật `senderAvatar`, mở nút biểu cảm/câu chào nhanh **`Button_look`** (`Panel_quick_phrases`) tách gọn không đè ô nhập `Chat_input`, đồng bộ chấm đỏ nhiệm vụ `I5`.
    - **Bạn bè & Thành Chính (`screens/friends.js`, `main.js`):** cập nhật `X/100` bạn, gắn chấm đỏ `.cl-friend-dot` (`hvbv:refresh-friend-dot`) & `.cl-rank-dot` (`hvbv:refresh-rank-dot`) (`I8`).
- **Ảnh hưởng:** I1 (`8027` Quà Bạn Bè, `8001` Vàng, `8002` Kim Cương `TAB_RankReward`), I5 (`TYPE_ADD_FRIEND=80`, `TYPE_FRIEND_GIFT`, `TYPE_WORLD_CHAT=104`), I7 (reset quà bạn bè 0h), I8 (chấm đỏ Bạn bè & Xếp hạng), I11 (5 bảng máy chủ + 123 mốc thưởng), I15.
- **Nghiệm thu:** `F26SocialChatRankProfileIntegrationTest` (**2/2 PASS**) + `Group3SocialApiIntegrationTest` + `RankApiIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`330/330`** (`0` fail, `0` error, `2` skipped); cú pháp 6 file JS `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`final_step_26.png` `UIRankReward` & `final_step_34.png` `UIChat` + `Panel_quick_phrases`, đã kiểm chứng đủ `UISpace` + `UISpaceFigure` 4 tab, `UIFriend` `0/100`, `UIChat` `Button_look` tách gọn không che chữ, `UIRank` + `UIRankReward` `40` mốc Lực chiến: `0` console error, `0` page error, `0` HTTP `>=400` trên F26, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).

### F27 — Gỡ 19 tướng prototype (P1, sau cùng nhóm 🟡)
- `PlayerBootstrapService`, `GameStateService`, `GameCatalog` (tướng), `HeroTemplate`, `core/hero-map.js`, API `/api/heroes/**` prototype.
- **Không DROP bảng.** Grep FE trước khi xóa.
- **Ảnh hưởng:** toàn hệ thống. Chạy toàn bộ test + thử mọi màn.

### F28 — Totem (P2) ✅
- **Gốc:** Panel_card trên `UIMyHero` → `G/app/card/UICardRaise*.lua` (`UICardRaise`, `UICardSelect`, `UICardRaiseSell`, `hero.totemid`). Message `TOTEM_LIST` / `ATTACHE` / `DETTACH` / `LEVEL` / `GRADE` / `RESOLVE`. Bảng `TAB_Totem`, `TAB_TotemGrade`, `TAB_TotemLevel`. Luật 86.
- **Đã hoàn thiện (`v176`):**
  - **BE (`OriginalHeroExpansionDtos`, `OriginalHeroExpansionService`, `OriginalHeroExpansionApiController`):** sửa lỗi cộng dồn thuộc tính (`collectTotemAttrs` cộng đủ `Lv.1..level` từ `TAB_TotemLevel` + `Grade 1..grade` từ `TAB_TotemGrade` chuẩn `UICardRaise:att`, nối đồng bộ cả DTO hiển thị và `I2` `computeHeroAttrMap` / `CombatTeamBuilderService`); bổ sung **`POST /api/original-heroes/expansions/{heroInstanceId}/totem/reset`** (`TOTEM_RESOLVE` — Luật 86 #5 & `UICardRaiseSell.lua`) hoàn trả **100%** vật liệu cường hóa & tiến bậc (`1038`, `1039`, `8001`) qua `OriginalRewardService.grant` (`I1`) kèm `canReset`/`resetRefundPreview` (chặn `409` ở Lv.1 Bậc 1); thực thi **tính duy nhất Luật 86 #2** toàn đội (`TotemChoiceDto` báo rõ `equippedByHeroInstanceId`/`equippedByHeroName`/`equippedLevel`/`equippedGrade`, chuyển thẻ sang tướng khác tự gỡ tướng cũ & bảo toàn Lv/Bậc, tháo/đổi thẻ đã nâng cấp tự hoàn 100% tránh mất trắng); dọn `I13` khi tiêu hao tướng & `I10` trong `GuestCleanupService`.
  - **FE (`core/api.js`, `screens/hero-expansions.js`, `templates/index.html` → `v176`):** nối `resetHeroTotem`, gắn nút `?` mở `openRuleModal` chuẩn APK **Luật 86** (`TAB_Describe[3189..3193]`), nút **Cài lại (Hoàn 100%)** kèm hộp thoại xem trước `openComicConfirmModal` và popup `openRewardModal`, nhãn `Đang gắn: <tên tướng> (Lv.x)` + xác nhận **Chuyển sang** trên danh sách 16 Thẻ Tarot, đồng bộ badge `Panel_card` trên `UIMyHero`.
  - **Kiểm chứng:** `F28OriginalTotemIntegrationTest` + `OriginalHeroExpansionIntegrationTest` (**3/3 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **Ảnh hưởng:** I1, I2, I13, I10.

### F29 — Thánh Đường / Thánh Vật (P2) ✅
- **Gốc:** `UIMyHeroBag` Panel_sacristy, `G/app/bag/UIMyHeroSacristy*.lua` (`UIMyHeroSacristyStrong`, `UIMyHeroSacristy*`). Message `HALLOW_OPEN` / `LEVEL` / `ADV` / `ADV_RESET` / `STRENG` / `MISSION_INFO` / `MISSION_AWARD`. Bảng `TAB_Hallows*`, `TAB_HallowStrengthen`, `TAB_HallowsRule`. Luật 102.
- **Đã hoàn thiện (`v177`):**
  - **BE (`OriginalHallowsDtos`, `OriginalHallowsService`, `CombatTeamBuilderService`, `OriginalHeroInstanceProgressionService`):** thực thi **Luật 102 #5** cho phe Hỗn Loạn (`race=7`: chặn tự cường hóa `409`, tự động tính `effectiveStrongLv` = bình quân 5 hệ cơ bản `1..5`, không buff lặp `teamAttrs` Ánh Sáng Đa Sắc); bổ sung `computeAttrMapForHeroRace` truyền đủ **9 thuộc tính APK** (`5/6/7/9/10/11/118/119/120`) vào cả `CombatTeamBuilderService` và `OriginalHeroInstanceProgressionService` (`I2`); tách rõ `strongAttrs` (phe) vs `strongTeamAttrs` (Ánh Sáng Đa Sắc toàn anh hùng — Luật 102 #3); trả danh sách `rewards` qua `OriginalRewardService.grant` (`I1`) cho cả `claimMission` (80 mốc `TAB_HallowsMisson`) & `resetAdvance` (`200` KC, hoàn 100% `1030`/`1031`); xác nhận dọn Guest `I10` trong `GuestCleanupService`.
  - **FE (`screens/hallows.js`, `templates/index.html` → `v177`):** gắn đầy đủ **Luật 102** (`TAB_Describe[4031..4035]`) trên `Button_ques` của `UIMyHeroSacristyStrong`; tách rõ `ListView_att_1` (Thuộc tính phe) vs `ListView_att_2` (Ánh Sáng Đa Sắc); hiển thị `Text_chaos` & ẩn tiêu hao cho phe Hỗn Loạn (`race=7`); bật `openRewardModal` khi nhận thưởng mốc & cài lại Tiến Bậc (kèm sửa `desc` hộp thoại xác nhận F28 trên `hero-expansions.js`).
  - **Kiểm chứng:** `F29OriginalHallowsIntegrationTest` + `OriginalLuckyHallowsAndPurgatoryIntegrationTest` (**4/4 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **Ảnh hưởng:** I1, I2 (cộng theo hệ / toàn đội), I5 (80 mốc `TAB_HallowsMisson`), I10.

### F30 — Hảo Cảm + Hỗ trợ đổi tướng / Chiến Xa (P2) ✅
- **Gốc:** `UIMyHeroBag` Button_favor → `G/app/bag/UIMyHeroFavor*.lua`; Chiến Xa (`UIMyHeroHelpUp` / `UIMyHeroHelpExchange`). Message `FAVOUR_LIST` / `SEND_PROP` / `CHARM_UP` / `GET_AWARD`, `SUPPORTVEHICLE_INFO` / `STRENG` / `REFORM`. Bảng `TAB_HeroFavor*`, `TAB_PlayerFavorLv`, `TAB_SupportUpgrade` (111 cấp), `TAB_SupportReform` (11 giai đoạn). Luật 96, 100.
- **Đã hoàn thiện (`v179`):**
  - **Hảo Cảm (`OriginalFavorCatalog`, `OriginalFavorService`, `screens/favor.js`):** bổ sung phân tích & cộng dồn `extraAttributes` mỗi 10 cấp Mị Lực (`TAB_PlayerFavorLv` — Luật 96 #2) vào `computePlayerCharmAttrMap` & `computeFavorAttrMap` (`I2`); chuẩn hóa 4 điều **Luật 96** (`TAB_Describe[3688..3691]`) và bật `openRewardModal` khi nhận quà mốc Hảo Cảm (`I1`); xác nhận dọn Guest `I10` trong `GuestCleanupService`.
  - **Chiến Xa / Thần Giáp Cơ (`original-support-vehicle.json`, `OriginalSupportState`, `OriginalSupportVehicleCatalog`, `OriginalSupportVehicleDtos`, `OriginalSupportVehicleService`, `OriginalSupportVehicleApiController`, `screens/support-vehicle.js`, `screens/heroes.js`):** xuất chuẩn APK `111` cấp `TAB_SupportUpgrade` (`1148` Đá Điều Hòa + `8001` Vàng, cộng dồn `6` HP & `7` Công) và `11` giai đoạn `TAB_SupportReform` (*M.E.K.A → Thiên Vương I..III → Hidaka I..III → Garuda I..III → Dạ Xoa Vương-Thần Giáp Cơ*, tiêu hao `1149` Năng lượng đen + `1148`, xác suất + tích lũy may mắn khi thất bại theo **Luật 100 #4**, buff toàn đội `11/105/102/103`); nối trực tiếp `computeVehicleAttrMap` vào cả `CombatTeamBuilderService` & `OriginalHeroInstanceProgressionService` (`I2`), dọn Guest tự động qua `original_support_states` (`I10`); gắn nút **Chiến Xa** trên `UIMyHeroBag`, hộp thoại **Luật 100** (`TAB_Describe[3919..3922]` & `3953..3964`), Cường hóa `+1`/`+5` và Cải tạo.
  - **Kiểm chứng:** `F30OriginalFavorAndSupportVehicleIntegrationTest` + `OriginalSupportApiIntegrationTest` (**5/5 PASS**); `audit_deep_v2.mjs` xanh **`58/58` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **Ảnh hưởng:** I1, I2, I10, I13.

### F31 — Đúc Hồn (P2)
- **Gốc:** `G/app/myHero/UIEquipSoul*.lua` (nút `Button_soul` trên `UIMyHero`, tướng ≥10★ đủ 4 kỹ năng cố định). Message `HERO_OPEN_SOUL` / `UPLEVEL_SOUL` / `RESET_SOUL`. Luật 36.
- **Ảnh hưởng:** I1, I2, I3 (kỹ năng), F08 (trả lại nút `Button_soul` cho đúng chức năng).

### F32 — Vũ khí độc quyền (P2)
- **Gốc:** `G/app/myHero/UIHeroUnique*.lua` (Raise / Sell; Panel_hero_unique trên `UIMyHero`). Message `EXCLUSIVE_ACTIVETE` / `LEVEL` / `GRADE` / `RESOLVE`. Bảng `TAB_Exclusive`, `TAB_ExclusiveGrade`, `TAB_ExclusiveLevel`.
- **Ảnh hưởng:** I1, I2, I3.

### F33 — Bổ Hoàn (P2)
- **Gốc:** `G/app/myHero/UIAidProject*.lua`. Message `HERO_AID`, `HERO_AID_SLEECT_SKILL`. Bảng `TAB_AidProject`.
- **Ảnh hưởng:** I2, I3.

### F34 — Tùy tùng (P2)
- **Gốc:** `G/app/myHero/UIMyHeroFollower*.lua`. Message `HERO_ATTENDANT_BUILD` / `BUILDSAVE` / `INFO` / `RECYCLE` / `UP`. Bảng `TAB_Follower*`. Luật 106.
- **Ảnh hưởng:** I1, I2, I11 (`WORLDRANK_ATTENDANT_LIST`).

### F35 — Stand (P2)
- **Gốc:** `G/app/myHero/UIStand*.lua`. Message `STAND_GETINFO` / `ACTIVATE` / `UPGRADE` / `ADDATT`. Bảng `TAB_Stand`. Luật 113.
- **Ảnh hưởng:** I1, I2.

### F36 — Máy Dẫn Lực + Đấu Liên Thắng (P2)
- **Gốc:** `G/app/force/*`. Message `ORBMENT_*` (kích hoạt, gắn / gỡ, sao, ngọc), `WINS_*` (khiêu chiến liên thắng, nhiệm vụ, xếp hạng). Bảng `TAB_Orbment*`, `TAB_Wins*`. Luật 114.
- **Ảnh hưởng:** I1, I2, I3, I5, I11.

### F37 — Video phát lại trận (P2) ✅
- **Gốc:** `G/app/video/*` (`UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `UIVideoShareTips`). Message `WARREPORT_LIST` / `OPERATION` / `PRAISE` / `COLLECTION` / `PERSONAL_RECORD`, `PLAYER_PLAY_BACK`. Bảng `TAB_ReVideo` (`time=3`, `gold=3000`, `Reportlevel=30`, `ReportList=20`, `ReportCollect=20`), `TAB_Describe[435,999,1424,1611]`.
- **Đã hoàn thiện (`v180`):**
  - **BE (`OriginalVideoStrongerDtos`, `OriginalVideoService`, `OriginalVideoStrongerApiController`, `OriginalPveService`, `GuestCleanupService`):**
    - Chuẩn hóa khóa hàng `getOrCreateDefaultPlayerForUpdate()` trên toàn bộ endpoint Video (không lock-upgrade); sửa lỗi lấy sao theo `selectedModelId` khi ghi hình `recordBattle()`; bảo vệ bản ghi đã có người lưu hoặc có lượt thích không bị cắt khi vượt trần `20` ghi chép cá nhân (`ReportList=20`).
    - Bổ sung lọc `nearLevel=true` (`±30` cấp theo `TAB_ReVideo.Reportlevel = 30`) và tab `INSTANCE`; bổ sung `hasRedDot` (`I8`: còn lượt thích thưởng `< 3` và có trận chưa thích) và `hasGuild` (từ `GuildMemberRepository`); chặn chia sẻ kênh Bang khi chưa có Bang (`"Chưa có Guild"`, `TAB_Describe[435]`) và áp cooldown chia sẻ `10s` Thế Giới / `5s` Bang Hội (`"Chia sẻ quá nhiều lần"`, `TAB_Describe[1424]`, `UIVideoShareTips.lua:34`).
    - Nối thêm `videoService.recordBattle(p, "INSTANCE", ...)` vào `OriginalPveService.instanceChallenge()` (hoàn tất `I14` trên toàn bộ 7 chế độ: Chiến Dịch, Phó Bản Ngày, Tháp/Tháp Hệ/Cung Hades, Đấu Trường, So Tài, Săn Boss, PB Bang). Xác nhận dọn sạch `original_battle_videos` & `original_video_user_states` trong `GuestCleanupService` (`I10`).
  - **FE (`core/api.js`, `screens/video.js`, `main.js`, `templates/index.html` → `v180`):**
    - Nối `GameApi.getOriginalVideos(tab, nearLevel)`; mở nút lọc `Panel_region` (`Mọi cấp độ` ↔ `Cùng cấp ±30`) cùng 1 hàng ngang gọn gàng dưới thanh tab (0px chồng lấn); ẩn nút `Kênh Bang Hội` trong `UIVideoShareTips` khi người chơi chưa có Bang (`UIVideoShareTips.lua:20-23`); bật `openRewardModal` kèm icon Vàng `item_8001.png` khi nhận thưởng `+3.000 Vàng`; hiển thị nhãn chuẩn `TAB_Describe[999]/[1611]` & bộ đếm `Ghi chép (X/20)` / `Bộ sưu tập (X/20)`.
    - Gắn chấm đỏ Thành Chính `.cl-video-dot` (`I8`) trên `Button_system_UIVideo` (`main.js`, đồng bộ qua `hvbv:refresh-video-dot`).
  - **Nghiệm thu:** `F37OriginalVideoIntegrationTest` (**2/2 PASS**) + `ColdGuestBootConcurrencyIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`336/336`** (`0` fail, `0` error, `2` skipped); cú pháp ES module `0` lỗi; nghiệm thu live trên `http://localhost:8080/?_r=v180` (`final_step_51.png`) xác nhận `UIVideo`, `Panel_region` (`Mọi cấp độ` ↔ `Cùng cấp ±30`, `0px` chồng tab/checkbox), `Lưu`, `Thích` (`+3.000 Vàng` + `item_8001.png`), `UIVideoShareTips`, `UIVideoCollect`, `UIVideoRecords` đạt `0` console error, `0` page error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` WARN/ERROR server log.
- **Ảnh hưởng:** I1 (`8001` Vàng thưởng thích `3×3.000`), I8 (`.cl-video-dot` Thành Chính), I10 (dọn Guest), I14 (ghi hình đủ 7 chế độ), I15.

### F38 — Khiêu Chiến Giới Hạn / Thí Luyện Vô Tận (P2)
- **Gốc:** `G/app/adventure/UIAdventureTrial*.lua`. Message `INFINITETRIAL_*`, `RANKING_INFO`, `NFRIEND_LEASELIST` (mượn tướng bạn). Bảng `TAB_EndlessLevel`, `TAB_EndlessChose`, `TAB_EndlessReward`. Luật 10, 51, 60.
- **Ảnh hưởng:** I3, I4, I6 (cấp 25), I11, F26 (mượn tướng).

### F39 — Xâm Lược Xeno (P2)
- **Gốc:** `G/app/adventure/UIChampion*.lua`. Message `CONQUER_*` (info, khiêu chiến, tầng, hộp, thuê, hồi sinh, kỹ năng, vật phẩm, tiệm). Bảng `TAB_Conquer*`. Luật 19.
- **Ảnh hưởng:** I1, I3, I4, I6 (cấp 30), I9, I13 (tướng thuê).

### F40 — Thánh Điện Dũng Sĩ (P2)
- **Gốc:** `G/app/adventure/UITemple*.lua` (`TEMPLE_*`, Boss, ghi chép). Bảng: đọc client (`TAB_RebornBoss*`?). Luật 16.
- **Ảnh hưởng:** I3, I6 (cấp 35), I11.

### F41 — Đảo Di Tích + Mê Cung Ảo Cảnh (P2)
- **Gốc:** `G/app/island/UIIsland.lua` (cửa vào chung), `UIMaze*` / `UIMazeLine`. Message `MAZE_*`. Bảng `TAB_Island`, `TAB_Labyrinth*`. Luật 20, 112.
- **Ảnh hưởng:** I1, I3, **I4 (đội Mê Cung)**, I6 (cấp 40 / 80), I9, I13.

### F42 — Tấn Công Thứ Nguyên (P2)
- **Gốc:** `G/app/island/UIReverse*.lua`. Message `DIMENSIONAL_OPEN` / `AUTO` / `BUY`, `RANKING_INFO`. Luật 33.
- **Ảnh hưởng:** I3, I6 (cấp 60), I7, I11.

### F43 — Mê Cung Bàn Cờ (P2)
- **Gốc:** `G/app/chess/UIChess*.lua`. Message `CHESSBOARD_*`. Bảng `TAB_ChessEvent`, `TAB_ChessFloor`, `TAB_ChessRank`. Luật 94.
- **Ảnh hưởng:** I1, I3, I6 (cấp 70), I11.

### F44 — Thế Giới Hỗn Loạn (P2)
- **Gốc:** `G/app/city/UIChaos*.lua`. Message `CHAOS_INIT` / `BATTLE` / `BUY_COUNT` / `RANK`. Luật 32.
- **Ảnh hưởng:** I3, I6 (cấp 78), I7, I11.

### F45 — Trận Chiến Chén Thánh (P2)
- **Gốc:** `G/app/island/UIWar*.lua`. Message `TREASURE_GRAIL_WAR_INFO`, `TREASURE_BUY`. Luật 72.
- **Ảnh hưởng:** I3, I6 (cấp 110), F11 (Bảo Khí).

### F46 — Duel Kingdom (P2)
- **Gốc:** `G/app/island/UIDuelKing*` (tìm trong `island/`). Message `DUELKING_*`. Bảng `TAB_DuelLevel`, `TAB_DuelGrade`, `TAB_DuelgradeFloor`, `TAB_DuelAssistance`. Luật 93.
- **Ảnh hưởng:** I3, I4, F23.

### F47 — Tiếp Ứng / Hearten (P2)
- **Gốc:** `G/app/support/*` (21 màn). Message `HEARTEN_*` (mở, nâng cấp, kỹ năng, tinh luyện, trang bị tiếp ứng, hằng ngày, tương tác). Bảng `TAB_Hearten*`. Luật 34, 95.
  - *(Đính chính: trước đây ghi `hearten_pb` "không có giao diện" là sai — chính là Tiếp Ứng.)*
- **Ảnh hưởng:** I1, I2, I3 (kỹ năng tiếp ứng trong trận), I4 (`LINEUP_SAVE`), I6 (cấp 45), I7.

### F48 — Viễn Chinh (P2)
- **Gốc:** `G/app/expedition/*`. Message `EXPEDITION_*`. Bảng `TAB_Expedition*`. Luật 87.
- **Ảnh hưởng:** I1, I3, I4, I7.

### F49 — Toàn Anh Hùng / Competition (P2)
- **Gốc:** `G/app/allHero/*`. Message `COMPETITION_*`. Bảng `TAB_NationalArena`, `TAB_NationalHero`, `TAB_NationalReward`.
- Đối thủ có thể là bot (QUY ƯỚC).
- **Ảnh hưởng:** I3, I4, I7, I11.

### F50 — Phần phụ Ra Trận (P2)
- **Gốc:**
  - Thợ Săn: `G/app/hook/UIHookHunter*.lua` (`HUNTERTRIAL_*`).
  - Ant-Man: `UIHookAntMan*` (`MULTIPLE_*`, luật 110).
  - Cấp Thế Giới: `G/app/worldLv/UIWorldLv`.
  - Offline: `G/app/offLine/UIOffLine`.
  - Mạnh Hơn: `G/app/stronger/UIStronger` (`PLAYER_STRONG`).
- **Ảnh hưởng:** I1, I3, I5.

### F51 — Quà mở hệ thống / lên cấp / 7–8 ngày (P2)
- **Gốc:**
  - Quà mở hệ thống: `G/app/util/UIOpenSystem.lua` (`PLAYER_OPEN_FUN`, `TAB_OpenSystem.OpenReward`).
  - Quà lên cấp: `UILevelRewardBox`, `UIPlayerLevelUp`.
  - 7 ngày: `G/app/sign/UISevenDays.lua`.
  - 8 ngày: `G/app/activity/UIActivityEight.lua` (`TAB_ActivityEightdays`).
- **Ảnh hưởng:** I1, I6, I8.

### F52 — Hướng dẫn tân thủ (P2)
- **Gốc:** `G/app/guide/*`. Message `PLAYER_GUIDID`, `PLAYER_GETGUIDIDREWARD`, `PLAYER_FIRST_BATTLELOG`. Bảng `TAB_Guide`, `TAB_GuideTask`, `TAB_GuideWeak`, `TAB_MainStory`, `TAB_FirstFightDialogue`.
- **Ảnh hưởng:** I1, I6, gần như mọi màn (điểm neo hướng dẫn).

### F53 — Sự kiện (P2)
- **Gốc:** `G/app/activity/*` (148 màn). Message `ACTIVITY_*`. Bảng `TAB_ActivityDescribe` (~600 dòng), `TAB_Activity*`. Luật 28, 42, 43, 46–49, 51, 58, 65–67, 91, 104.
- **Bước 1:** lập danh sách sự kiện (Activityid, tên, màn, có nạp tiền không) vào `docs/SU_KIEN_HVBV.md`, gửi chủ dự án chọn.
- **Bước 2:** làm từng sự kiện như một mục riêng.
- **Ảnh hưởng:** I1, I5, I7, I8.
