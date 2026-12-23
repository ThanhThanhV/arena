# Tính năng gốc chưa làm: quy trình & đặc tả

> Chỉ mở khi bắt đầu một tính năng mới; `grep -n "^### F"` rồi đọc đúng mục.
> `G` = `C:\Users\ADMIN\Downloads\game\assets\src` (bản trong repo: `src/main/java/com/academy/arena/game/assets/src`).
> Mục đã làm một phần: F50 (còn Thợ Săn, Ant-Man; phần Offline cần kiểm lại), F51 (quà 8 ngày đã có).

## 1. Quy trình làm một tính năng mới từ bản gốc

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
5. Các file JSON này **là dữ liệu gốc bản quyền** → không commit lên remote public.

### Bước 5 — Khung code BE (theo mẫu có sẵn)

| Phần | Mẫu để copy | Ghi chú |
|---|---|---|
| Catalog đọc JSON | `OriginalPveCatalog`, `OriginalCampaignCatalog` | `@Component`, đọc `classpath:static/classic/data/original-<module>.json` |
| Trạng thái theo người chơi | entity `OriginalPveState` / `OriginalCampaignState` + repository | Bảng **mới**, không sửa bảng cũ. Dữ liệu lồng nhau lưu cột JSON. Đăng ký xóa trong `GuestCleanupService` (setter injection như các repo gốc khác) |
| Service | `OriginalPveService` | Khóa người chơi `playerRepo.findByIdForUpdate(...)`. Kiểm tra y như client. Trao thưởng `OriginalRewardService.grant(...)`, trừ vật phẩm `addStack(id, -n)`. Đánh quái `OriginalMonsterBattleService.fight(...)` với quái `TAB_Monster`. Đội hình gốc qua `CombatTeamBuilderService`. Ngày/giờ dùng `util.GameTime` |
| Controller | `OriginalPveApiController` | Prefix `/api/original/<module>`. Lỗi nghiệp vụ ném `IllegalStateException`/`IllegalArgumentException` (đã map trong `ApiExceptionHandler`) |
| Nhiệm vụ | `OriginalMissionService` | Hành động có `Type` nhiệm vụ thì ghi tiến độ |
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

## 2. Tích hợp chuẩn (I1–I14) — mỗi mục ghi mã nào bị ảnh hưởng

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

## 3. Đặc tả từng tính năng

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

### F43 — Mê Cung Bàn Cờ (P2)
- **Gốc:** `G/app/chess/UIChess*.lua`. Message `CHESSBOARD_*`. Bảng `TAB_ChessEvent`, `TAB_ChessFloor`, `TAB_ChessRank`. Luật 94.
- **Ảnh hưởng:** I1, I3, I6 (cấp 70), I11.

### F44 — Thế Giới Hỗn Loạn (P2)
- **Gốc:** `G/app/city/UIChaos*.lua`. Message `CHAOS_INIT` / `BATTLE` / `BUY_COUNT` / `RANK`. Luật 32.
- **Ảnh hưởng:** I3, I6 (cấp 78), I7, I11.

### F45 — Trận Chiến Chén Thánh: đã làm (v234, mục 3bl)

### F46 — Duel Kingdom (P2)
- **Gốc:** `G/app/island/UIDuelKing*` (tìm trong `island/`). Message `DUELKING_*`. Bảng `TAB_DuelLevel`, `TAB_DuelGrade`, `TAB_DuelgradeFloor`, `TAB_DuelAssistance`. Luật 93.
- **Ảnh hưởng:** I3, I4, F23.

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
- **Đã làm (v235):** dẫn đường theo Nhiệm Vụ Chính, xem `BE_ORIGINAL_AUDIT.md` mục 3bm. Còn thiếu: trận mở đầu (`TAB_FirstFightDialogue`), cốt truyện (`TAB_MainStory`).

### F53 — Sự kiện (P2)
- **Gốc:** `G/app/activity/*` (148 màn). Message `ACTIVITY_*`. Bảng `TAB_ActivityDescribe` (~600 dòng), `TAB_Activity*`. Luật 28, 42, 43, 46–49, 51, 58, 65–67, 91, 104.
- **Bước 1:** lập danh sách sự kiện (Activityid, tên, màn, có nạp tiền không) vào `docs/SU_KIEN_HVBV.md`, gửi chủ dự án chọn.
- **Bước 2:** làm từng sự kiện như một mục riêng.
- **Ảnh hưởng:** I1, I5, I7, I8.
