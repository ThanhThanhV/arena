# Rà soát BE so với Học Viện Bá Vương gốc & tiến độ triển khai

> **Phạm vi:** 90 module giao thức `*_pb.lua` (1.589 message) + 548 bảng `TAB_*` của client APK, đối chiếu với 189 route / 252 file Java hiện có trên `v2-classic`.
> **Nguyên tắc:** số liệu lấy 100% từ `TAB_*` gốc. APK **không có mã server**, nên phần nào client không chứa (công thức server, chu kỳ rơi đồ…) được ghi rõ là **QUY ƯỚC**, không giả làm dữ liệu gốc.
> **Cập nhật:** 2026-12-16 (Claude).

## 0. Chú giải

| Ký hiệu | Ý nghĩa |
|---|---|
| ✅ | BE đã chạy theo bảng gốc |
| 🟡 | BE đã có, nhưng còn chạy số liệu/logic prototype (chưa đọc `TAB_*` gốc) |
| ⬜ | Chưa có BE |
| ➖ | Không áp dụng cho bản offline: đăng nhập SDK, nạp tiền, liên server, debug |

## 1. Tiến độ tổng

| Nhóm | Module gốc | Trạng thái | Tiến độ |
|---|---|---|---:|
| **Nền tảng vật phẩm** | `item` (USE/SELL/COMPOSE), `box`, `TAB_Item`/`TAB_Drop` | ✅ Có catalog `TAB_Item` 2.102 dòng, bộ tung `TAB_Drop`, trao quà theo ID gốc, túi đồ gốc, EXP/cấp nhân vật theo `TAB_RoleExp`. Còn thiếu: dùng/bán/ghép trên túi gốc | 60% |
| **Chinh chiến** | `chapter`, `TAB_Level`/`TAB_Chapter`/`TAB_StageClear`/`TAB_LevelPrice` | ✅ 600 ải + quái `TAB_Monster`, khiêu chiến, treo máy, Tốc chiến, quà vượt ải, thưởng chương, chọn chương treo; client `UIHook`/`UIMap` đã nối | 90% |
| **Nhiệm vụ** | `mission` (`TAB_DailyMission`/`DailyActive`/`Achievement`/`MainTask`/`MainQuest`) | ✅ `OriginalMissionService` + `/api/original/missions/**` đã gắn sự kiện tiến độ (daily + lifetime) trên 14 service; đã nối FE `UIDaily` (`misc.js`). Còn thiếu: `MainQuest` (C13) và các `Type` thuộc chế độ G1/G4 chưa mở | 85% |
| **Tháp / Phó bản / Boss** | `tower` (`TAB_ClimbTower` 6.500, `TAB_PurgatoryTower`), `racetower` (`TAB_RaceTowerOpen`, `TAB_MonsterEX`), `instance` (`TAB_Instance`), `boss` (`TAB_BossLevel`, `TAB_BossLevelReward`) | ✅ Tháp Vô Tận (Type 1) + 5 Tháp Hệ gốc (`Type 2–6` / `/api/original/race-towers/**`) + Cung Hades + Phó bản ngày + Săn Boss gốc (`/api/original/boss/**`) | 100% |
| **Đấu trường** | `arena` (`TAB_QualifyingReward`, `TAB_Thumbsup`, `TAB_SimpleShop[1007]`, `TAB_Vip[10041]`, `TAB_ArenaRandom`) | ✅ `OriginalArenaService` + `/api/original/arena/**` + FE `screens/arena.js` & Cửa Hàng Chiến Đấu #5 (`8009`) | 100% |
| **Cửa hàng / Thư / Bạn / Guild** | `shop` (`TAB_Shop`/`TAB_Goods` 2.157), `mail` (`TAB_Mail` 114), `nfriend`, `faction` | ✅ Cửa hàng gốc (`OriginalShopExtrasService`) + Thư gốc (`OriginalMailService` / `/api/original/mail/**`); Bạn bè / Guild còn prototype | 50% |
| **Tướng** | `hero`, `lineup`, `skin`, `prophet`, `favour`, `exclusive` | 🟡 Phần lớn (GĐ 2–4); A2 đang chuẩn hóa đội hình: tự xếp tướng hướng dẫn 12516 vào slot giữa, không fallback prototype khi đội hình canonical trống | ~85% |
| **Chế độ mở rộng** | `adventure`, `treasure`, `hallow`, `totem`, `card`, `orbment`, `resonate`, `stand`, `expedition`, `maze`… | ⬜ / 🟡 | 0–20% |

## 2. Bảng đối chiếu 90 module

| Module `_pb` | Số MSG | Chức năng gốc (REQ chính) | Bảng `TAB_*` chính | BE hiện có | Trạng thái |
|---|---:|---|---|---|---|
| `chapter` | 10 | CHAPTER_CHALLENGE, FAST, SET_HANGGUP, HANGUP_AWARD, EXTRAWARD | Level, Chapter, StageClear, LevelPrice, Monster, Vip(30000/10011/10012), PurchaseTimes | `/api/original/chapter/**` (mới) | ✅ |
| `box` | 1 | BOX_AWARD (rương treo máy) | Level.HangUpReward/2 | `/api/original/chapter/hangup/claim` | ✅ |
| `item` | 50 | ITEM_USE, SELL, COMPOSE, LEVEL/STAR, RUNE… | Item, Drop, ItemCompose | `InventoryService` prototype + túi gốc mới `/api/original/chapter/bag` | 🟡 |
| `mission` | 9 | GET_LIST, GET_REWARD, DAY_ENLIVEN, GET_MAINQUEST_REWARD | DailyMission, DailyActive, Achievement, MainTask, MainQuest | `/api/original/missions/**` (`OriginalMissionService`: đã gắn sự kiện daily + lifetime trên 14 service; các Type chế độ chưa mở `8, 28, 29, 40, 60, 62, 65, 66, 72, 96–99` giữ chờ G1/G4) | ✅ |
| `player` | 84 | ENTER, BUY_GOLD, SIGNIN, ONLINE_AWARD, GETREWARD(planlist), OPEN_FUN… | RoleExp, Gold, SigninReward, Vip | `PlayerExtrasService`/`WelfareService` prototype; cấp/EXP theo RoleExp (mới) | 🟡 |
| `hero` | 102 | UP_LV, BREAK, UP_STAR, RUNE, EQUIPMENT, AWAKEN… | Hero, HeroExp, BreakThrough, ElevateStar, StarModel | `/api/original-hero-progression/**`, `/api/original-heroes/loadout/**` | ✅ |
| `lineup` | 7 | LINEUP_SAVE / GET_BY_TYPE | Arrangment, ArrangmentAtt | `/api/original-heroes/formation` | ✅ |
| `skin` | 9 | SKIN_CHANG / UPLV / RESOLVE | Skin | `/api/original-heroes/skins/**` | ✅ |
| `prophet` | 9 | PROPHET_CRYSTAL / CARDS / EXCHANGE | ProphetCrystal/Cards/Exchange | `/api/original-heroes/faction-summon/**` | ✅ |
| `tower` | 24 | TOWER_CHALLENGE/FAST, PURGATORY_* | Tower, ClimbTower, PurgatoryTower/Task/Price, StageClear(Type 2), Shop(#21/#22) | `/api/original/tower/**`, `/api/original/purgatory/**` (đủ BE+FE CSB `UITower*`/`UITowerPurShop`/`UITowerMessage`, Luật 1/54/55/68, BXH `PURGATORY`, replay `TOWER`) | ✅ |
| `instance` | 9 | INSTANCE_CHALLENGE / AUTO / BUY | Instance | `/api/original/instances/**` (6 loại × 9 độ khó) | ✅ |
| `boss` | 5 | BOSS_CHALLENGE / BUY_COUNT / GET_REWARD | BossLevel (6), BossLevelReward (11), Vip(10051/10052), PurchaseTimes[12] | `/api/original/boss/**` (`OriginalBossService` + `OriginalBossCatalog`, FE tab Boss `adventure.js`) | ✅ |
| `arena` | 34 | RANK_CHALLENGE, RANK_REWARD, PRAISE, CHAMP_* | QualifyingReward, Thumbsup, SimpleShop[1007], Vip[10041], ArenaRandom | `/api/original/arena/**` (`OriginalArenaService` + `OriginalArenaCatalog` + `OriginalArenaOpponentFactory`, FE `screens/arena.js` & Shop #5 `8009`) | ✅ |
| `shop` | 10 | BUY_GOODS, RENOVATE, SIMPLE_BUY | Shop, Goods, GoodsLimit | `ShopService` prototype | 🟡 |
| `mail` | 8 | MAIL_LOAD/READ/ALL_READ/DELETE | Mail (114), GlobleValue (60=40 thư, 61=30 ngày) | `/api/original/mail/**` (`OriginalMailService` + `OriginalMailCatalog`, FE `UIMail`/`UIMailReward`) | ✅ |
| `nfriend` | 29 | APPLY, FIND, PRESENT… | — | `SocialService` | 🟡 |
| `chat` | 7 | CHAT_CHANNEL | — | `ChatService` | 🟡 |
| `faction` | 82 | Guild: CREATE/BUILD/DONE/BOSS/SKILL… | Guild*, GuildBoss*, GuildSkill | `GuildService` prototype | 🟡 |
| `rank` / `ranking` / `worldrank` | 19 | RANKING_INFO, WORSHIP, BOX | GuildRank, ActivityRank | `RankService` | 🟡 |
| `artifact` | 28 | ARTIFACT_UP_LV/SKILL/REFINE/SEAL/RECAST/EQUIP | Artifact (5), ArtifactUpgrade (70), ArtifactSkillUp (80), ArtifactRefine (211), ArtifactOpen (20) | `/api/original/artifacts/**` (`OriginalArtifactService` + `OriginalArtifactCatalog`, hook hào quang toàn đội & ST thực `CombatEngineService`, FE `screens/magic.js` `UIMagic`/`UIMagicSeal`) | ✅ |
| `dueldisk` | 3 | (UPDATE) | DueldiskGrade (8), DueldiskLevel (240), DueldiskHole (4) | `/api/original/duel-disk/**` (`OriginalDuelDiskService` + `OriginalDuelDiskCatalog`, hook thật `CombatEngineService` & `CombatTeamBuilderService`) | ✅ |
| `treasure` | 31 | TURNTABLE_RURN / RESET / GETBOXREWARD | Turntable (16), Turnbox (2), Drop (+37 bảng) | `/api/original/lucky/**` (`OriginalLuckyService` + `OriginalLuckyCatalog`, FE `screens/treasure.js` `UILucky`) | ✅ |
| `adventure` | 8 | ADVENTURE_START/AWARD/SPEEDUP | AdventureMission (69), AdventureType (7), Drop (+63 bảng) | `/api/original/risks/**` (`OriginalRisksService` + `OriginalRisksCatalog`, FE `screens/risks.js` `UIRisks`/`UIRisksDispatch`) | ✅ |
| `recharge` | 17 | RECHARGE_BUY, VIPGIFT, GETVIPGIFT, LVGIFT | Recharge, Vip (451), VipPrivilege (22), VipShow (25), GlobleValue[10393]=18 | `/api/original/vip/**` (`OriginalVipService` + `OriginalVipCatalog`, FE tab Quà VIP `misc.js`) | ➖ (không nạp thật) / ✅ quà VIP |
| `activity` | 124 | Sự kiện: 7 ngày, quay, đầu tư, CDK… | Activity* | Giftcode `/api/welfare/giftcode/redeem` | 🟡 |
| `hallow` | 15 | Thánh vật: LEVEL/ADV/STRENG/MISSION | HallowsRule (6), HallowsLevel (960), HallowsAdv (486), HallowStrengthen (3.006), HallowsMisson (80) | `/api/original/hallows/**` (`OriginalHallowsService` + `OriginalHallowsCatalog`, hook `CombatTeamBuilderService`, FE `screens/hallows.js` trong `UIMyHeroBag.Panel_sacristy`) | ✅ |
| `totem` | 11 | TOTEM_LEVEL/GRADE/ATTACH | Totem* | — | ⬜ |
| `card` | 18 | Thẻ bài: IDENTIFY/UP_STAR/INLAY/EVO/RESOLVE | DuelCard (145 / 19 dòng quái), Item (`3501..3503`, `1105`, `1017`, `1144`) | `/api/original/duel-disk/**` (`OriginalDuelDiskService`, FE `screens/dueldisk.js` + 7 CSB `UIDuelDisk*`/`UIDuelCard*`) | ✅ |
| `orbment` | 22 | Đạo cụ ma pháp: ACTIVATE/UPSTAR/GEM | Orbment* | — | ⬜ |
| `resonate` | 26 | Cộng hưởng: GRID/ATTACH/UPLV | — | — | ⬜ |
| `stand` | 9 | Stand: ACTIVATE/ADDATT/UPGRADE | Stand* | — | ⬜ |
| `inheritance` | 14 | Truyền thừa | Inheritance | — | ⬜ |
| `exclusive` | 10 | Vũ khí độc quyền | Exclusive* | — | ⬜ |
| `hearten` | 26 | Tiếp Ứng: FREE_DATE, DATE, GIFT, SKILL_UP/RESET, REFINE, EQUIP_UP, DAILY_BOX, DEPLOY | Hearten (10), HeartenLevel (700), HeartenSkill (121), HeartenRefine (730), HeartenSprite (30), HeartenVoice (89), HeartenEquipComp (40), HeartenEquipSuite (9) | `/api/original/support/**` (`OriginalSupportService` + `OriginalSupportCatalog`, hook hào quang `CombatTeamBuilderService`, FE `screens/support.js` 12 màn CSB gốc) | ✅ |
| `favour` | 7 | Hảo cảm | Favour* | — | ⬜ |
| `expedition` | 23 | Viễn chinh | Expedition* | — | ⬜ |
| `maze` | 21 | Mê cung | Maze* | — | ⬜ |
| `chessboard` | 19 | Bàn cờ | Chess* | — | ⬜ |
| `hunt` / `huntertrial` | 15 | Săn bắt / Thí luyện thợ săn | Hunt*, HunterTrial | — | ⬜ |
| `racetower` | 8 | RACETOWER_CHALLENGE / GET_STAGE_REWARD | RaceTowerOpen (5), ClimbTower (Type 2–6: 5.000 tầng), MonsterEX, StageClear (Type 12–16) | `/api/original/race-towers/**` (`OriginalRaceTowerService` + `OriginalRaceTowerCatalog`, FE `UITowerRace` + `Panel_Race`) | ✅ |
| `infinitetrial` / `degenerator` / `chaos` / `jiuzhou` / `multiple` / `aingrade` / `explorer` / `exploration` / `planewar` / `dimensional` / `temple` / `rebornboss` / `stone(ocean)` / `minigame` / `turntable` / `prayhouse` / `pikachu` / `supportvehicle` / `herosave` / `conquer` / `chase` | — | Chế độ phụ/sự kiện | tương ứng | — | ⬜ |
| `champion` / `compet` / `competition` / `topcompetition` / `crosspvp` / `zone` / `wins` / `wararenadefend` / `masters` / `duelking` / `factionwar` / `guildworldboss` / `team` / `lease` / `auction` | — | PvP liên server / bang chiến / tổ đội | tương ứng | — | ➖ (cần server nhiều người; để sau) |
| `login` / `sgp` / `msg` / `history` / `invite` / `comment` / `bubble` / `warreport` / `battle` / `goods` | — | SDK, khung giao thức, debug | — | `AuthService` riêng | ➖ |

## 3. Đã triển khai đợt này (2026-12-16)

### 3.1 Nền tảng vật phẩm gốc
- **Công cụ** `art-src/tools/hvbv_original_tables.py` (+ `lua2py.py` đọc `TAB_*.lua`) xuất 4 catalog vào `static/classic/data/`:
  - `original-campaign.json`
  - `original-drops.json` (1.734 DropID được tham chiếu, 0 thiếu)
  - `original-items.json` (2.102 vật phẩm)
  - `original-missions.json`
- **`OriginalItemCatalog`, `OriginalDropCatalog`, `OriginalDropService`** đọc và tung `TAB_Drop`:
  - Mỗi `DropGroupID` tung riêng.
  - `DropType 2`: mỗi dòng rơi độc lập với xác suất `Weight/10000`.
  - `DropType 1`: chọn đúng 1 dòng theo trọng số.
  - Số lượng ngẫu nhiên đều trong khoảng `[Min, Max]`.
  - *Cách đọc này khớp dữ liệu:* nhóm DropType 1 có tổng trọng số tuỳ ý (ví dụ 19.200), nhóm DropType 2 dùng thang 10.000.
- **`OriginalRewardService`** trao vật phẩm theo `TAB_Item.id`:

  | Vật phẩm gốc | Đích trong BE |
  |---|---|
  | 8001 Vàng | `gold` |
  | 8002 Kim Cương | `gems` |
  | 8005 EXP Anh Hùng | `heroExp` |
  | 8006 Điểm Triệu Hồi | `summonPoints` |
  | 1001 Đá Tiến Bậc | `breakthroughStones` |
  | 1002 Vé Thường | `normalSummonTickets` |
  | 1003 Vé Cao Cấp | `summonTickets` |
  | 8004 EXP nhân vật | Lên cấp theo `TAB_RoleExp` (giữ EXP dư như `player.exp` gốc) |
  | Thẻ tướng (`ItemType 5001`) | Tạo `OriginalHeroInstance` |
  | Trang bị 4001–4004 | Tạo `OriginalEquipmentInstance` |
  | Mọi vật phẩm khác | Bảng mới `original_item_stacks` |

### 3.2 Chinh chiến gốc (`chapter_pb`)

**Thành phần BE:**
- Bảng mới `original_campaign_states`. Các cột theo đúng trường client gốc:
  - `levelid`
  - `boxaward_time`
  - `exta_award_levelid`
  - `planlist[tid=1].rewardindex`
  - `fast_free_count` / `fast_count`
- Catalog `OriginalCampaignCatalog`.
- Service `OriginalCampaignService`.
- Controller `/api/original/chapter`.

**Các endpoint:**

| Endpoint | Message gốc | Logic |
|---|---|---|
| `GET /api/original/chapter` | — | Trả `levelid`, ải kế tiếp (quái, lực chiến, `OpenLevel`, thưởng lần đầu), chương, tốc độ treo máy x/phút, Tốc chiến, quà vượt ải, `TAB_StageClear` |
| `POST /challenge/{levelId}` | `CHAPTER_CHALLENGE` | Chỉ cho đánh `levelid+1`, cần cấp nhân vật ≥ `OpenLevel`. Quái lấy từ `TAB_Level.u_Monster` → `TAB_Monster`: chỉ số `u_InitialAttribute` là chỉ số cuối, kỹ năng `TAB_Skill`, model `RoleShapesID`, ô 1..9 → lưới 0..8. Thắng thì tung `FirstClearReward` |
| `POST /hangup/claim` | `HANGUP_AWARD` / `BOX_AWARD` | Phần chắc chắn của `HangUpReward` × số phút (client gốc hiển thị "x/m"). Giới hạn theo `TAB_Vip` VIPType 30000 (VIP0 = 12 giờ) |
| `POST /fast` | `CHAPTER_FAST` | Nhận 120 phút lợi ích (`TAB_Describe` 142/811). Lượt miễn phí theo `TAB_Vip` 10011, lượt mua theo 10012, giá `TAB_PurchaseTimes[2]` = 50/50/50/100… KC |
| `POST /extra-award` | `CHAPTER_EXTRAWARD` | `TAB_Level.ExtraDropid` của ải kế tiếp có quà, nhận khi `levelid` ≥ ải đó |
| `POST /stage-clear/claim` | — | `TAB_StageClear` Type 1, nhận lần lượt theo `RewardIndex` khi `levelid ≥ Param` (giống `UIChapterRewardBox`) |
| `POST /hangup-chapter/{id}` | `SET_HANGGUP` | Chọn chương treo |
| `GET /{chapterId}/levels` | — | Danh sách ải của chương (cho `UIMap`) |
| `GET /bag` | — | Túi đồ gốc |

**Client đã nối:**
- `UIHook`: nhãn ải theo tên `TAB_Level`, quái chạy theo `RoleShapesID` thật, rương treo máy 4 ô 8001/8003/8004/8005 "x/m", Tốc chiến.
- `UIMap`: 5 chương `TAB_Chapter`, danh sách ải theo chương, `UIMapDes` hiện quái/cấp mở/thưởng lần đầu.
- `UIWin`: hiện vật phẩm thật nhận được.

### 3.3 QUY ƯỚC minh bạch (server gốc không có trong APK)

| # | Quy ước | Lý do |
|---|---|---|
| Q1 | `HangUpReward2` (rơi ngẫu nhiên khi treo máy) tung 1 lần / 5 phút (`RANDOM_DROP_INTERVAL_MINUTES`) | Client chỉ hiện danh sách có thể rơi, không có chu kỳ |
| Q2 | VIP = 0 cho mọi người chơi (chưa có cổng nạp) → giới hạn 12 giờ, 1 lượt Tốc chiến miễn phí, 3 lượt mua | `TAB_Vip` cấp 0 |
| Q3 | Khi nhận rương treo máy, mốc thời gian đặt lại về "bây giờ"; phần lẻ dưới 1 phút bị bỏ | Client đặt `boxaward_time = now` |
| Q4 | Treo máy tính theo tốc độ của ải `levelid` hiện tại tại lúc nhận | Client `UIHookReward` đọc `TAB_Level[levelid].HangUpReward` |
| Q5 | Ánh xạ ID vật phẩm gốc → cột `PlayerProfile` (bảng 3.1) | Hồ sơ prototype đã có các cột này |
| Q7 | Cấp 3 thư khởi đầu 1 lần duy nhất cho mỗi người chơi (`seed_key` + soft-delete): `TAB_Mail[9999]` (300 KC `8002`, 50.000 Vàng `8001`, 2 Vé Cao Cấp `1003`), `TAB_Mail[28]` (200 Đá Tiến Bậc `1001`, 50.000 EXP Anh Hùng `8005`), và 1 thư thông báo chữ thuần (`configId=0`) | Server gốc gửi thư sự kiện/tân thủ phía server, APK không chứa lịch phát |
| Q8 | Khi nhận thư mới làm vượt quá `TAB_GlobleValue[60]` (40 thư), tự động dọn thư đã đọc + đã nhận cũ nhất trước; nếu vẫn đầy thì dọn thư cũ nhất | APK chỉ ghi giới hạn 40 thư, không ghi thuật toán dọn phía server |
| Q9 | Bản offline không nạp tiền thật: mặc định VIP 0; EXP VIP đọc chung từ `WelfareState.vipExp` (tích từ Điểm danh 7 ngày, Giftcode và +30 EXP VIP/ngày khi mở rương năng động 100 điểm trong `OriginalMissionService`) | Server gốc tăng EXP VIP khi nạp tiền; cần đường cày EXP VIP minh bạch cho bản offline |
| Q10 | Vật phẩm trong gói quà VIP 0–21 (server gốc gửi qua `MSG_RECHARGE_VIPGIFT_RESP.award[]`, không nằm trong APK) dùng vật phẩm thật `TAB_Item` khớp `s_title` từng mốc và trao qua `OriginalRewardService`; giá Kim Cương lấy nguyên từ `TAB_VipPrivilege.u_WeekGiftsCost` (VIP 0 = 0 KC miễn phí) | Client APK chỉ có ID gói `Gifts`/`WeekGifts` và giá KC `u_WeekGiftsCost`, không chứa danh sách vật phẩm bên trong gói |

### 3.4 Kiểm thử
- `OriginalCampaignApiIntegrationTest` (3 test) kiểm tra:
  - Catalog khớp bảng gốc: ải 1 "Tokyo 1", quái 10011 HP 616, VIP0 12h, giá Tốc chiến 50, `RoleExp[1]` = 120, Nhẫn Phong {2,4,6,7,9}.
  - Các kiểu `DropType`.
  - Luồng khiêu chiến → thưởng chương → treo máy 2 giờ → Tốc chiến.
- Bộ test đầy đủ chạy ngoại tuyến bằng Maven local (bản sao `.m2` của máy).

## 3b. Đợt 2 (2026-12-16, Claude) — Tháp Vô Tận + Phó bản ngày gốc

- **Dữ liệu:** thêm `original-pve.json`:
  - 1.500 tầng `TAB_ClimbTower` Type 1 và 54 dòng `TAB_Instance` (6 loại × 9 độ khó).
  - 7.725 quái và 664 kỹ năng quái.
  - Lượt VIP0 từ `TAB_Vip`:

    | Mã | Ý nghĩa | VIP0 |
    |---|---|---|
    | 10021 | Càn quét tháp miễn phí | 2 |
    | 10022 | Mua càn quét tháp | 3 |
    | 10031 | Phó bản miễn phí / loại | 2 |
    | 10032 | Mua thêm Phó bản | 0 |

  - Giá từ `TAB_PurchaseTimes`: [1] càn quét tháp = 20/30/30/40/40/50 KC; [loại+2] Phó bản (loại 6 dùng [20]).
  - `original-drops.json` thêm đích `u_ComposeID` là DropID (ví dụ mảnh ngẫu nhiên → 2601).
- **BE:**
  - `OriginalMonsterBattleService`: đánh quái gốc dùng chung, tách từ Chinh chiến.
  - `OriginalPveCatalog`, `OriginalPveState`, `OriginalPveService`.
  - Các route `/api/original/tower`: `GET`, `POST challenge` (tầng `tower_process+1`, FirstDrop), `POST sweep` (tầng cao nhất, ResDrop), `POST stage-clear/claim` (`TAB_StageClear` Type 2).
  - Các route `/api/original/instances`: `GET`, `POST {type}/challenge/{difficulty}` (độ khó ≤ cao nhất + 1), `POST {type}/sweep?all=`.
- **Client:** `tower.js` dùng dữ liệu tháp gốc. Phó bản ngày chưa nối FE vì `adventure.js` đang được agent khác sửa.
- **QUY ƯỚC Q6:** lượt Phó bản chỉ trừ khi thắng.
- **Kiểm tra:** `OriginalPveApiIntegrationTest` 2/2. Toàn bộ working tree (gồm cả 6.0c/6.0d do agent khác làm song song) đạt 199/201; 2 test hỏng chỉ do thiếu thư mục APK.
- **Ghi chú:** chưa cập nhật được `CLASSIC_ROADMAP.md`/`AI_WORKLOG.md` vì 2 file đang bị khoá ghi (agent khác đang mở). Cần chép mục này vào khi file được mở khoá.

## 3c. Đợt 3 (2026-12-16, Claude) — Cung Hades gốc + nối FE Phó bản ngày

- **Dữ liệu:** `original-pve.json` thêm khối `purgatory`, lấy từ các bảng gốc sau:

  | Thành phần | Bảng gốc | Số dòng |
  |---|---|---|
  | Tầng (120 tầng "đại sư" IsMaster) | `TAB_PurgatoryTower` | 600 |
  | Điều kiện sao | `TAB_PurgatoryTask` | 58 |
  | Mốc thưởng theo tổng sao (Type 1 thường / Type 2 Vương Giả từ 375 sao) | `TAB_PurgatoryPrice` | 238 |
  | Mở khi Tháp Vô Tận ≥ 400 tầng | `TAB_GlobleValue` 10147 | — |
  | Lượt càn quét 2/ngày (90011), mua thêm 3 (90012) | `TAB_Vip` | — |

- **BE** (`OriginalPveService`, route `/api/original/purgatory`):
  - `GET`: trạng thái Cung Hades.
  - `POST challenge/{layer}`: đánh tầng `curlayer+1` (nhận FirstDrop) hoặc đánh lại tầng đã qua để lấy thêm sao.
  - `POST sweep`: càn quét tầng cao nhất (ResDrop), trừ 1 lượt.
  - `POST buy`: mua thêm 1 lượt, giá `TAB_PurchaseTimes[1]`.
  - `POST star-reward/{type}/{index}`: nhận mốc thưởng theo tổng sao.
- **Chấm sao `TAB_PurgatoryTask`** — sao 1 = thắng; sao 2 và 3 theo loại điều kiện:

  | Type | Điều kiện |
  |---|---|
  | 2–19 | Số tướng theo hệ/nghề ≥ hoặc ≤ N (`u_HeroNumber`) |
  | 20 | Số lượt đánh ≤ N |
  | 21 | Tổng HP còn lại ≥ N% |
  | 22 | Dùng trận pháp N (`TAB_Arrangment`) |
  | 23 | Không tướng nào tử vong |

  Sao mỗi tầng giữ mức cao nhất từng đạt.
- **Client:**
  - `adventure.js` (`UIAdventureDaily`) đã nối Phó bản ngày gốc: tab 6 loại PB, 9 độ khó, thưởng vật phẩm thật, khiêu chiến, càn quét và càn quét tất cả. Tab Boss vẫn là prototype.
  - Cung Hades chưa có FE vì chưa xuất bố cục `UITowerPurgatory.csb`.
- **Kiểm tra:** `OriginalPveApiIntegrationTest` 3/3. Toàn working tree (gồm phần của agent khác) đạt 200/202; 2 test hỏng chỉ do thiếu thư mục APK.
- **Ghi chú phối hợp:**
  - Cửa hàng gốc (6.0f) do agent khác làm (`OriginalShopExtrasService`). Bản trùng của Claude đã bỏ.
  - Boss `TAB_BossLevel` thực chất là "Tấn Công Thứ Nguyên" (`dimensional_pb`, sát thương tích luỹ toàn server, mở thứ 2/4/6 từ 8:00 đến 22:00). Để sau.

## 4. Việc tiếp theo (theo thứ tự ưu tiên)
1. **Nhiệm vụ gốc** `mission_pb`:
   - `TAB_DailyMission` + độ năng động `TAB_DailyActive` (25/50/75/100 → `Dropid`).
   - `TAB_Achievement` (356).
   - `TAB_MainTask` (57) + `TAB_MainQuest`.
   - Cần gắn sự kiện ở các service (đăng nhập, triệu hồi, đấu trường, ải, treo máy…).
2. **Túi đồ gốc** `item_pb`:
   - `ITEM_USE`: rương `DropID`, `u_GiftItem` chọn quà.
   - `ITEM_SELL` (`SellPrice`).
   - `ITEM_COMPOSE`: mảnh tướng `u_ComposeID` → thẻ tướng.
   - Nối `UIBag`.
3. ✅ *(Tháp Vô Tận + Phó bản xong; còn Cung Hades / tháp hệ / Boss)* **Tháp gốc** `tower_pb`: `TAB_Tower`/`TAB_ClimbTower`, `TAB_PurgatoryTower`, thưởng `TAB_StageClear` Type 2.
4. **Phó bản / Boss**: `TAB_Instance` (54), `TAB_BossLevel` (+ `BossLevelReward`).
5. **Đấu trường gốc**: robot `TAB_ArenaMonster`, thưởng `TAB_ArenaAwardEveryday`/`ArenaRankAward`/`ArenaUpAward`.
6. **Cửa hàng gốc**: `TAB_Shop` (44) / `TAB_Goods` (2.157) / `TAB_GoodsLimit`.
7. **Thư** (`TAB_Mail`), **mua vàng** (`TAB_Gold`), **quà online** (`TAB_HangupTime`: thực chất là quà theo thời gian online, `Panel_gift_time`).
8. Chế độ mở rộng (bảng mục 2: ⬜) theo thứ tự client có giao diện: `treasure` → `hallow` → `totem` → `card` → `orbment` → …

## 5. Lưu ý rủi ro phát hiện khi rà soát
- **Commit `7af39c67` ("dd") đã đưa nguyên APK giải nén vào `src/main/java/com/academy/arena/game/`.** Gồm 14.717 file được git theo dõi: `classes.dex`, `res/`, ảnh tướng… Đây là tài sản bản quyền của nhà phát hành.
  - Nên gỡ khỏi git (`git rm -r --cached`) và thêm vào `.gitignore` trước khi đẩy lên remote công khai.
  - Hai test `OriginalHeroAcquisitionCatalogTest`/`OriginalHeroAssetMappingTest` đang đọc file từ thư mục này. Nên đổi sang đọc từ đường dẫn APK cục bộ (`academy.classic.game-dir`) hoặc bỏ qua khi thiếu.
- `TAB_SigninReward` (điểm danh tháng) **không có giao diện trong client gốc** (chỉ còn dòng `loadTabToKeyTab` bị comment) → không làm.

## 3d. Thức Tỉnh — sửa nguyên liệu theo gốc (UIMyHero.drawStar / starUpRequest / UIMyHeroUp.initDatas)
- u_Consume2 thứ 2 (1032) trừ từ túi gốc `OriginalItemStack`, trước đây trừ nhầm Tình Báo Anh Hùng (8015, soulCoins).
- Búp Bê (TAB_Item ItemType 1023, 10001..) thay được phôi cùng hệ / bất kỳ đúng sao; không thay Bản Thể / tướng chỉ định. API: `fodderItemIds`.
- Bản Thể / tướng chỉ định khớp đúng configid (bỏ khớp theo HeroGroup).
- u_NeedStar (10★→13★): kiểm tra số tướng ≥X sao, preview trả `starGate`, nút xám + nhắc như string 2831–2833.
- FE: khung ô theo u_Consume1[4] (quality), icon đầu tướng chỉ định, icon hệ, ô vật phẩm 1032 (bố cục 4 ô khi 3 phôi + 2 consume2), đá tiến bậc đổi màu đủ/thiếu.
- Đợt 2 (2026-12-17): làm theo UIMyHeroUp / UISureAgainUnloads:
  - Tướng ra trận / ở ô Cộng Hưởng được chọn làm phôi sau khi xác nhận gỡ; BE gỡ khỏi `formation_slots` / trả cấp gốc ô Cộng Hưởng rồi mới tiêu hao.
  - Khóa tướng (`Button_lock`, `hero_locked`, `GET/POST /api/original-hero-progression/instances/{id}/lock`): tướng khóa không làm phôi (TAB_Describe 1724).
  - Tướng Trung Tâm (`IsCoreHero`) ở ô hệ/bất kỳ phải xác nhận (2264). Chọn thông minh chỉ mở cho ô hệ 4★ khi có ≥17 tướng 4★ hệ đó, giữ 3 tướng cùng tên.
  - Tự đặt phôi như `drawStar` (ô bản thể/chỉ định, ô hệ 3★; bỏ tướng khóa/ra trận). Thứ tự danh sách: Búp Bê trước, rồi tướng theo khóa → cấp → configid → id.
  - Panel: Cấp tối đa = `MaxLevel` sao hiện tại → sao kế; kỹ năng tăng theo `u_Unlock` (1 kỹ năng hoặc "Tất cả kỹ năng"); mô tả = `s_Explain`; nút `Button_star_lv_cost` khi có `u_Consume2`; bỏ hộp xác nhận (gốc gửi thẳng); kiểm tra vật phẩm trước, rồi "Vui lòng chọn phí Thức Tỉnh" (271).

## 3e. Săn Boss gốc — Tấn Công Thứ Nguyên (C2, 2026-12-17, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py`):**
  - Xuất `static/classic/data/original-boss.json`: 6 bậc cấp độ `TAB_BossLevel` (Kurumi `56001..56006`, `RoleShapesID=425091`, `FightGround=6002`, `EveryReward=30010`, `KoiReward=30101`, `u_EndReward=30102..30113`), 11 mốc sát thương `TAB_BossLevelReward` (`2.000..230.000` → DropID `30011, 30012, 30001..30009`), lượt miễn phí `TAB_Vip[10051]=2`, lượt mua `TAB_Vip[10052]=2`, giá mua `TAB_PurchaseTimes[12]=[100, 200]` KC, giờ mở `TAB_GlobleValue[10079]=8..[10080]=22`.
  - Đóng kín toàn bộ 25 DropID Boss vào `original-drops.json` (0 missing drops).
- **BE (`/api/original/boss/**`):**
  - `OriginalBossCatalog`, bảng mới `original_boss_states` (`OriginalBossState`), `OriginalBossService`, `OriginalBossApiController` (`GET`, `POST /challenge`, `POST /buy`, `POST /milestones/{threshold}/claim`), gắn dọn Guest trong `GuestCleanupService`.
  - Khiêu chiến đánh thật qua `OriginalMonsterBattleService` (guard 400 `"Chưa bày trận"`), tính sát thương bằng `CombatEngineService.isPlayerDamageAgainstEnemy`, trao `EveryReward` (`8037 Điểm Tấn Công ×50` + `8001 Vàng ×50.000`) và 11 mốc thưởng qua `OriginalRewardService`.
- **FE (`core/api.js`, `screens/adventure.js`):**
  - Gỡ hoàn toàn `/api/pve/boss/**` prototype khỏi `adventure.js`; nối `/api/original/boss/**`, mở `UILine` trước khi đánh, hiển thị chân dung Kurumi (`herohead_425091.png`), `EveryReward` + 11 mốc bằng `itemCell`, nút mua lượt `100/200 KC` khi hết lượt miễn phí.
- **QUY ƯỚC Q11:**
  1. `TAB_BossLevelReward` trong client gốc (`UIReverse.lua:208`) dùng `id * 10000` làm ngưỡng sát thương toàn server (20M–2.3B); bản chơi đơn/local dùng trực tiếp key `id` (`2.000..230.000` ST tích lũy trong ngày của 1 người chơi) để có thể chinh phục đủ 11 mốc.
  2. Không khóa khung giờ/ngày mở (`8h–22h` Thứ 3/5/7 của server gốc), cho phép khiêu chiến tự do mỗi ngày; giữ trường `openHour/closeHour` trong API để tham chiếu.
  3. Thưởng tổng kết hạng (`KoiReward=30101`, `u_EndReward=30102..30113`) đã xuất sẵn dữ liệu nhưng chưa chạy cron chốt bảng liên server.

## 3f. Tháp Hệ gốc — `racetower_pb` (C5, 2026-12-17, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-race-tower.json.gz` (806 KB): 5 tháp `TAB_RaceTowerOpen` (`Race 2..6`: Tháp Khoa Học, Tháp Ma Pháp, Tháp Chiến Đấu, Tháp Thần Minh, Tháp Ác Ma; `OpenLv=140`, `LevelLimit=15`/ngày), 5.000 tầng `TAB_ClimbTower` Type `2..6` (1.000 tầng/tháp), 22.150 quái `TAB_MonsterEX` (theo `UITowerRace.lua:231`) và kỹ năng `TAB_Skill` liên quan.
  - Bổ sung đủ 5.000 `FirstDrop` (`230001..235000`) vào `static/classic/data/original-drops.json` (tổng 8.813 drops, 0 thiếu).
  - Xuất CSB `UITowerRace.json`, 5 banner `ui_towerrace_1..5.png` và 10 nền tầng `/classic-game/res/icon/UITowerRace/ui_towerrace_1..10.png` (lẻ = đang đánh, chẵn = đã vượt tầng, khớp `UITowerRace.lua:43,147,207`).
- **BE (`/api/original/race-towers/**`):**
  - `OriginalRaceTowerCatalog`, `OriginalRaceTowerState` (bảng mới `original_race_tower_states`), `OriginalRaceTowerStateRepository`, `OriginalRaceTowerDtos`, `OriginalRaceTowerService`, `OriginalRaceTowerApiController` (`GET`, `GET /{raceType}`, `POST /{raceType}/challenge`, `POST /{raceType}/stage-clear/claim`), gắn dọn Guest qua setter `@Autowired(required = false)` trong `GuestCleanupService`.
  - Lọc tướng ra trận theo đúng `UILine.lua:6002`: chỉ tướng gốc có `HeroRace == raceType - 1` hoặc `HeroRace == 7` (Hỗn Loạn); thắng mới tính vào giới hạn `LevelLimit = 15`/ngày và ghi tiến độ nhiệm vụ `TYPE_TOWER`.
- **FE (`core/api.js`, `screens/race-tower.js`, `screens/purgatory.js`, `main.js`):**
  - Tích hợp `Panel_Race` (5 thẻ `Image_race_1..5`) trực tiếp vào `UITowerChoice` bên dưới Tháp Vô Tận & Cung Hades; bấm từng tháp mở `UITowerRace` (hiển thị quái `TAB_MonsterEX`, thưởng đầu `Panel_reward_show`, thưởng mốc `TAB_StageClear` Type `12..16` qua `openStageClearBox`).
- **QUY ƯỚC Q12:**
  1. Mở tự do cả 7 ngày trong tuần ngay khi người chơi đạt `OpenLv = 140` (vẫn trả `openDays/openDesc/openToday` từ `TAB_RaceTowerOpen.u_Open` để hiển thị lịch gốc trên UI).
  2. Khi khiêu chiến Tháp Hệ, BE tự động chọn tối đa 5 tướng gốc hợp lệ mạnh nhất (`HeroRace == raceType - 1 || 7`, ưu tiên tướng đang bày trong đội hình chính) để đánh mà không ghi đè đội hình Chinh Chiến của người chơi; thua trận không trừ lượt vượt tầng ngày (`LevelLimit = 15`).

## 3g. Duel Disk + Thẻ Quyết Đấu gốc — `dueldisk_pb` + `card_pb` (E4, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-dueldisk.json` (168,8 KB): 8 bậc `TAB_DueldiskGrade` (trần Lv `30..240`, `AttRatio` `2000..5000` tương ứng kế thừa `20%..50%`, tiêu hao `1105 Thiên Niên Nhãn` + `1017 Thiên Niên Tích Mộc`), 240 cấp `TAB_DueldiskLevel` (tiêu hao `1105` + `8001 Vàng`), 4 ô `TAB_DueldiskHole` (mở khóa Bậc `1..4`, kích hoạt đầu hiệp theo `u_SkillRound`: `1,5,9..` / `2,6,10..` / `3,7,11..` / `4,8,12..`), 145 cấu hình thẻ thuộc 19 dòng quái gốc `TAB_DuelCard` (`Hắc Long Mắt Đỏ`, `Cự Nhân Máy Cổ Đại`, `Cyber End Dragon`, `Elemental HERO`, `Rồng Trắng Mắt Xanh`, `Obelisk`, `Hắc Ma Thuật Sư`, `Exodia`, `Winged Kuriboh`, `Thiên Long Osiris`, `Dực Thần Long Ra`, `Raviel`, `Hamon`, `Uria`…, 0 kỹ năng thiếu), cùng 3 gói thẻ `3501 Thẻ Di Tích` / `3502 Thẻ Vực Sâu` / `3503 Thẻ Atem Thất Truyền`.
  - Xuất 7 bố cục CSB gốc (`UIDuelDiskAtt`, `UIDuelDiskUpSuc`, `UIDuelCard`, `UIDuelCardChoose`, `UIDuelCardSkill`, `UIDuelCardEvolution`, `UIDuelCardResolve`) và 53 ảnh thẻ vào `/classic-game/res/icon/UIDuelCard/`.
- **BE (`/api/original/duel-disk/**` + hook chiến đấu thật):**
  - `OriginalDuelDiskCatalog`, `OriginalDuelDiskState` (bảng mới `original_duel_disk_states`), `OriginalDuelDiskStateRepository`, `OriginalDuelDiskDtos`, `OriginalDuelDiskService`, `OriginalDuelDiskApiController` (9 endpoint: `GET`, `POST /level-up`, `POST /breakthrough`, `POST /slots/{hole}/equip`, `POST /slots/reorder`, `POST /identify`, `POST /cards/{id}/star-up`, `POST /cards/{id}/evolve`, `POST /cards/{id}/resolve`).
  - Nối trực tiếp vào `CombatTeamBuilderService` (hào quang cộng chỉ số & dựng `DuelDiskCombatSpec` từ 4 ô thẻ gốc) và `CombatEngineService.executeOriginalDuelCardSkill()` (xử lý kỹ năng thật cho toàn bộ 19 dòng thẻ gốc theo vòng hiệp), đồng thời gắn dọn Guest trong `GuestCleanupService` qua setter `@Autowired(required = false)`.
- **FE (`core/api.js`, `screens/dueldisk.js`, `screens/heroes.js`):**
  - Mở tab thứ 3 `Button_chip` (`Duel Disk`) trên `UIMyHeroBag` dẫn vào `Panel_dueldisk` với đầy đủ 3 tab con CSB gốc: **Duel Disk** (`Panel_disk` — 4 ô thẻ trên đĩa, 4 ô kỹ năng, nâng cấp/tiến bậc, xem tổng bậc `UIDuelDiskAtt`, đổi thứ tự kỹ năng `UIDuelCardSkill`, gắn/tháo thẻ `UIDuelCardChoose`, chúc mừng tiến bậc `UIDuelDiskUpSuc`), **Giám định** (`Panel_identify` — 4 ghế giám định gói thẻ), và **Sổ Tay** (`Panel_handbook` — lưới 3 cột 19 dòng thẻ phân nhóm Truyền Thuyết / Sử Thi / Tinh Anh + popup chi tiết `UIDuelCard` có Nâng sao / Tiến hóa / Phân giải).
- **QUY ƯỚC Q13:**
  1. Mở tự do Duel Disk và cả 4 ghế Giám định ngay (không khóa chờ timer giờ thực của server gốc).
  2. Khi túi chưa có gói thẻ `3501/3502/3503`, cho phép giám định nhanh bằng Kim Cương (`100 / 250 / 500 KC`); tỷ lệ phẩm chất theo gói thẻ được quy ước ở server (Di Tích: 60% Xanh / 30% Tím / 10% Cam; Vực Sâu: 25% Xanh / 50% Tím / 25% Cam; Atem: 40% Tím / 60% Cam).
  3. Người chơi mới nhận thẻ khởi đầu `Hắc Long Mắt Đỏ` (`1110` / item `1710101`) gắn sẵn Ô #1; khi bật `academy.dev.keep-resources=true` hoặc `academy.starter.test-mode=true`, tự bổ sung nguyên liệu dưỡng (`1105 Thiên Niên Nhãn`, `1017 Thiên Niên Tích Mộc`, `1144 Chìa Khóa Ngàn Năm`) và gói thẻ `3501..3503` để test đầy đủ các luồng.

## 3h. Hệ thống Tiếp Ứng gốc — `hearten_pb` (G5, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-support.json` (**289,4 KB**): 10 nhân vật Tiếp Ứng `TAB_Hearten` (`101..110`: Emilia, Albedo, Kamado Nezuko, Roxy, Hancock, Mai Shiranui, C.C., Đế Pháp, Hoshino Ai, Kikyo), 700 cấp hẹn `TAB_HeartenLevel`, 121 cấp kỹ năng `TAB_HeartenSkill`, 730 cấp du lịch `TAB_HeartenRefine`, 30 mốc Linh Sủng `TAB_HeartenSprite`, 89 câu thoại `TAB_HeartenVoice`, 40 bậc Tứ Đại Linh Thú `TAB_HeartenEquipComp` (Thanh Long / Bạch Hổ / Chu Tước / Huyền Vũ), 9 mốc Duyên phận `TAB_HeartenEquipSuite`, 4 mục Sổ Tay Linh Thú `TAB_HeartenEquipHandbook`, cùng hằng số `freeRegenSeconds=10800` (3 giờ), `resetSkillGemCost=300`, `freeCapVip0=5`.
  - Xuất 12 bố cục CSB gốc (`UISupport`, `UISupportMain`, `UISupportDate`, `UISupportGift`, `UISupportSkill`, `UISupportGood`, `UISupportElf`, `UITipsSupportEquip`, `UISupportEquipList`, `UISupportOneKey`, `UISupportLvUp`, `UISupportLine`), 162 ảnh icon vào `/classic-game/res/icon/Support/`, 11 ảnh nền `support_bg.png` / `support_main_1..10.png` vào `/classic-game/res/images/`, 11 icon thuộc tính `UIAttribute` còn thiếu vào `ui/tex/`, và chạy trực tiếp Spine sống động gốc `res/uieffect/uieffect_{91,130,182,205,217,233,249,262,270,272}` trên `UISupportMain`.
- **BE (`/api/original/support/**` + hào quang đội hình):**
  - `OriginalSupportCatalog`, `OriginalSupportState` (bảng mới `original_support_states`), `OriginalSupportStateRepository`, `OriginalSupportDtos`, `OriginalSupportService`, `OriginalSupportApiController` (11 endpoint: `GET`, `POST /free-date`, `POST /{id}/unlock`, `POST /{id}/date`, `POST /{id}/gift`, `POST /{id}/skill-up`, `POST /{id}/skill-reset`, `POST /{id}/refine`, `POST /equips/{pos}/upgrade`, `POST /equips/daily-reward`, `POST /deploy/{id}`).
  - Nối hào quang toàn đội (`totalBaseAttrs + totalRefineAttrs + totalEquipAttrs`) trực tiếp vào `CombatTeamBuilderService` (cộng dồn cùng `DuelDiskFlatAura`) và dọn Guest trong `GuestCleanupService` qua setter `@Autowired(required = false)`.
- **FE (`core/api.js`, `screens/support.js`, `screens/line.js`, `main.js`):**
  - Gắn lối vào Thành Chính `Button_trial` (`TAB_OpenShow[23]`, `UISupport`): 4 tab chuẩn `UISupport.lua` (`Kết duyên` + Hẹn ngẫu nhiên/Hẹn nhanh `UISupportOneKey`, `Sổ Tay` 10 nhân vật + mở khóa, `Linh Thú` 4 thú quanh đĩa + `UISupportEquipList` + `UITipsSupportEquip` + `Rương ngày`, `Xem` 3 bảng tổng thuộc tính) và nút `?` mở `UIRule` với `TAB_Rule[34]` (`TAB_Describe[1547]`).
  - Màn tương tác `UISupportMain` dựng nhân vật Spine 3.5 sống động, chạm đổi thoại, đủ 5 popup bồi dưỡng (`UISupportDate`, `UISupportGift`, `UISupportSkill`, `UISupportGood`, `UISupportElf`) + thông báo lên cấp `UISupportLvUp`.
  - Màn Bày Trận `UILine`: khôi phục widget gốc `Panel_my_support_duel` / `Panel_support` góc trên-trái (`opacity: 1`) hiển thị Tiếp Ứng đang ra trận (`support_line_*.png`), chạm mở `UISupportLine` đổi/hủy Tiếp Ứng trực tiếp.
- **QUY ƯỚC Q14 (đã hoàn thiện đủ 10 Tiếp Ứng + 10 Linh Sủng trong trận — 2026-12-18):**
  1. Người chơi mới mặc định mở khóa sẵn Tiếp Ứng khởi đầu `101 Emilia` (đang xuất chiến) và 5/5 điểm Tâm tình; 9 Tiếp Ứng còn lại (`102..110`) cho phép mở khóa trực tiếp trong `Sổ Tay`, `UISupportMain`, ngay trong `UISupportLine` (`Đổi tiếp ứng`), hoặc mở khóa toàn bộ qua `POST /api/original/support/unlock-all` với chi phí `1.000 KC`/nhân vật.
  2. Rương Linh Thú Hàng Ngày (`POST /api/original/support/equips/daily-reward`) reset theo ngày (`GameTime.today()`), trao `200 Hoa Hồng (1033)`, `40 Ngự Thủ (1034)`, `5 Dây Chuyền Vỏ Sò (1037)`.
  3. Khi bật `academy.dev.keep-resources=true`, tự bổ sung vật phẩm bồi dưỡng (`1033..1037`), 4 Linh Thú (`1402101..1402401`) và mở sẵn đầy đủ **toàn bộ 10/10 nhân vật Tiếp Ứng (`101..110`)** để test trọn bộ kỹ năng & hiệu ứng trận đấu.
  4. **Chiến đấu (`CombatEngineService` + `screens/battle.js`):** toàn bộ **10 kỹ năng Tiếp Ứng (`101..110`)** kích hoạt ở hiệp 2, 6, 10, 14 (bao gồm Hancock #105 đánh hiệu ứng `seffect_700005` lên toàn thể địch, Kikyo #110 `+30%..40%` kèm 2 lớp `seffect_70010+70110`) + **toàn bộ 10 Linh Sủng phối hợp (`TAB_HeartenSprite`: Puck, Bicorn, Ukogi, Leo, Salome, Nhẫn Phong, Cheese Kun, Chocobo, Thỏ, Tử Hồn Trùng)** tỉ lệ `10% / 20% / 40%` (1★/2★/3★) kèm cut-in `UIBigMoveNew` (`bigmove_700001..700010.png`) & Spine `seffect_70000` trên mọi chế độ chiến đấu (kể cả Boss Bang).

## 3i. Hệ thống Thần Khí gốc — `artifact_pb` (C6, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-artifacts.json` (**50,1 KB**): 5 Thần Khí gốc `TAB_Artifact` (`1 Kiếm Thạch Trung` / `60001`, `2 Trảm Nguyệt` / `60002`, `3 Cung Xạ Thủ` / `60003`, `4 Chén Thánh` / `60004`, `5 Thương Thánh` / `60005`), 70 cấp nâng cấp `TAB_ArtifactUpgrade`, 80 bậc kỹ năng `TAB_ArtifactSkillUp` (Lv 1–16 + mốc thuộc tính toàn đội ở Lv 4/8/12/16), 211 cấp Tinh Luyện `TAB_ArtifactRefine` (Lv 0–210), 20 nhiệm vụ `TAB_ArtifactOpen`, và Thần Ấn `1024` (+500 HP / +50 Công mỗi viên).
  - Xuất thêm 4 bố cục CSB gốc (`UIMagicSeal`, `UIMagicChange`, `UIMagicShow`, `UIMagicActivate`) cùng `UISpace`, `UISpaceSetUp`, `UISpaceFigure`, `UILogin`, `UIMyHeroRestraint`, `UIArenaInfor` (10 CSB + 150 texture).
- **BE (`/api/original/artifacts/**` + chiến đấu thật):**
  - `OriginalArtifactCatalog`, `OriginalArtifactState` (`original_artifact_states`), `OriginalArtifactStateRepository`, `OriginalArtifactDtos`, `OriginalArtifactService`, `OriginalArtifactApiController` (8 endpoint: `GET`, `POST /{id}/unlock`, `POST /{id}/equip`, `POST /{id}/level-up`, `POST /{id}/skill-up`, `POST /{id}/refine`, `POST /{id}/seal`, `POST /{id}/recast`), gắn dọn Guest qua setter `@Autowired(required=false)` trong `GuestCleanupService`.
  - Nối vào `CombatTeamBuilderService` (cộng dồn thuộc tính của TẤT CẢ Thần Khí đã mở vào toàn đội + chọn kỹ năng của Thần Khí đang trang bị) và `CombatEngineService` (kích hoạt mỗi 2 hiệp từ hiệp 3: 3, 5, 7, 9, 11, 13, 15; gây **sát thương thực bỏ qua phòng thủ**; debuff có xét Kháng hiệu ứng).
- **FE (`core/api.js`, `screens/magic.js`, `screens/line.js`):**
  - Viết lại hoàn chỉnh `screens/magic.js` (`UIMagic` + `UIMagicSeal`) với đủ 5 Thần Khí gốc, 3 tab (`Tăng cấp` / `Kỹ năng` / `Tinh Luyện`), Thần Ấn, Đúc lại hoàn 100%, Trang bị/Tháo, tổng thuộc tính cộng dồn toàn đội, và chọn nhanh Thần Khí ngay từ `Panel_artifact_my` trên `UILine`.
- **QUY ƯỚC Q15** (ý 1 phần 500 KC đã thay bằng nhiệm vụ gốc ở mục 3bo):
  1. Thần Khí #1 (`Kiếm Thạch Trung`) mở khóa sẵn ở Lv.1 và trang bị mặc định; 4 Thần Khí còn lại (`2..5`) cho phép mở khóa trực tiếp với chi phí `500 KC` (thay chuỗi nhiệm vụ mở khóa server gốc).
  2. Đúc lại Thần Khí (`POST /api/original/artifacts/{id}/recast`) tốn `200 KC` và hoàn trả **100%** toàn bộ nguyên liệu đã tiêu hao (`1010`, `1011`, `1012`, `1013`, `1024` và Vàng `8001`).
  3. Khi bật `academy.dev.keep-resources=true` hoặc `academy.starter.test-mode=true`, tự bổ sung vật phẩm bồi dưỡng Thần Khí (`1012`, `1010`, `1011`, `1013`, `1024`) để test đầy đủ mọi bậc.

## 3j. Hệ thống Thám Hiểm / Phái Cử gốc — `adventure_pb` (C8, 2026-12-18, Gemini)
- **Dữ liệu gốc (`original-risks.json` + `original-drops.json` + `csb_export.py`):**
  - Xuất `static/classic/data/original-risks.json`: 69 nhiệm vụ từ `TAB_AdventureMission` (phẩm 1..5 Lục/Lam/Tím/Cam/Đỏ, yêu cầu 2–4 tướng, 2★–6★, hệ 1–5, chi phí `8003` Điểm Lịch Luyện `2.000`, tăng tốc `50 KC`) + 7 hàng trọng số `TAB_AdventureType`.
  - Gộp đủ 63 DropID còn thiếu (`10001..106xx`) từ `TAB_Drop_*.lua` vào `original-drops.json` (tổng 8.876 bảng drop, 0 thiếu).
  - Xuất bố cục CSB `UIRisks.json`, `UIRisksDispatch.json` và `UIChat.json` cùng 124 texture vào `static/assets/hvbv-pack/ui/`.
- **BE (`/api/original/risks/**`):**
  - `OriginalRisksCatalog`, `OriginalRisksState` (`original_risks_states`), `OriginalRisksStateRepository`, `OriginalRisksDtos`, `OriginalRisksService`, `OriginalRisksApiController` (6 endpoint: `GET`, `POST /refresh`, `POST /{slotId}/dispatch`, `POST /{slotId}/speed-up`, `POST /{slotId}/claim`, `POST /claim-all`).
  - Nối `OriginalMissionService` (`TYPE_RISKS=9`, `TYPE_RISKS_ORANGE=24` khi nhận thưởng nhiệm vụ phẩm Cam/Đỏ) và dọn Guest qua setter `@Autowired(required=false)` trong `GuestCleanupService`.
- **FE (`core/api.js`, `screens/risks.js`, `screens/chat.js`, `screens/adventure.js`, `main.js`):**
  - `screens/risks.js`: dựng đầy đủ `UIRisks` (đồng hồ đếm ngược live, làm mới miễn phí/tốn KC, tăng tốc, nhận từng nhiệm vụ & nhận nhanh) và `UIRisksDispatch` (lọc theo hệ, `Phái nhanh` tự chọn đội hình hợp lệ, hiển thị trạng thái bận). Nối vào sub-menu Thành Chính (`Button_system_UIRisks`) & tab `Phái Cử` trên `UIAdventureDaily`.
  - `screens/chat.js`: hoàn thiện nốt G9 — màn `UIChat` gắn nút `💬` trên thanh HUD, nối `GET/POST /api/chat` (3 kênh Thế giới / Bang hội / Hệ thống, polling 4 giây, bấm người gửi mở `UISpace` & `So tài`).
- **QUY ƯỚC Q16 (đã chuẩn hóa 100% theo `UIRisks.lua`, `UIRisksDispatch.lua`, `TAB_GlobleValue[10036]`, `TAB_RoleExp`, `TAB_Rule[14]` — 2026-12-18):**
  1. Mỗi ngày (`GameTime.today()`) cấp bảng 6 nhiệm vụ từ trọng số `TAB_AdventureType[3]` + `TAB_AdventureMission`, **2 lượt làm mới miễn phí/ngày** (`TAB_Rule[14]`); hết lượt miễn phí ưu tiên tiêu **1 × Vé Làm Mới Lịch Luyện (`itemId = 1006`)**, hết vé mới trừ **`30 KC`/lượt** (`TAB_GlobleValue[10036] = 30`), luôn giữ nguyên nhiệm vụ đang phái/đã hoàn thành. Hồi Điểm Lịch Luyện (`8003`) hằng ngày tối thiểu `10.000` điểm; giới hạn hiển thị `riskValueMax` đọc đúng bảng `TAB_RoleExp.RiskValueLimit` (`6.000 → 22.000` theo cấp nhân vật).
  2. Thời lượng phái cử tỉ lệ `1 giờ gốc = 1 phút offline` (`lastHours × 60` giây) để phù hợp nhịp chơi trực tiếp; phí Tăng Tốc tính **động theo thời gian còn lại** khớp bảng `TAB_AdventureMission.u_SpeedUp` (`50 / 40 / 30 / 20 / 0 KC` khi còn ≤ 1 phút).
  3. Anh hùng hệ Hỗn Loạn (`race = 7`) đóng vai trò hệ vạn năng (**multiset 1-1** theo số lượng hệ thiếu trong `needRaces` & `needStars`). Thứ tự danh sách chuẩn `UIRisks.lua`: `COMPLETED` (phẩm giảm) → `IDLE` (phẩm giảm) → `IN_PROGRESS` (thời gian bắt đầu giảm).

## 3k. Tầm Bảo gốc (C7 — `TAB_Turntable` / `TAB_Turnbox`) & Thánh Đường / Thánh Văn gốc (E2 — `hallow_pb`, 2026-12-18, Gemini)
- **C7 — Tầm Bảo gốc (`original-turntable.json` + `/api/original/lucky/**`):**
  - Xuất `static/classic/data/original-turntable.json` (2 `TAB_Turnbox`: Thường `1004` 1 vé/lần & 12 vé/15 lần, Cao Cấp `1005` 1 vé/lần & 10 vé/10 lần; 16 ô `TAB_Turntable` theo khung cấp) và gộp đủ 37 DropID còn thiếu (`11101..12801`, `13001..13105`) vào `original-drops.json` (tổng 8.913 drop, 0 thiếu).
  - BE `OriginalLuckyCatalog`, `OriginalLuckyState` (`original_lucky_states`), `OriginalLuckyStateRepository`, `OriginalLuckyDtos`, `OriginalLuckyService`, `OriginalLuckyApiController` (4 endpoint: `GET`, `POST /spin`, `POST /refresh`, `POST /milestone/{index}/claim`) + hook `OriginalMissionService.TYPE_TREASURE_SPIN` + dọn Guest trong `GuestCleanupService`.
  - FE viết lại `screens/treasure.js` dùng 100% icon vật phẩm thật (`Item/item_*.png` & `HeroHead/herohead_*.png` — 69/69 vật phẩm có ảnh thật trên đĩa), lịch sử quay, bảng tỉ lệ gốc `s_ShowPro`, và 5 mốc rương `100/300/500/700/1000`.
  - **QUY ƯỚC Q17:** Dùng vật phẩm gốc `1004`/`1005`/`8017` trong `original_item_stacks`; khi thiếu vé cho phép bù bằng Kim Cương (`30 KC`/vé thường, `200 KC`/vé cao cấp); nhận xong cả 5 mốc rương `1000` tự trừ `1000` điểm và mở lại vòng mới; nick mới nhận sẵn 10 Vé Thường + 2 Vé Cao Cấp (dev/test giữ tối thiểu 50/30 vé).
- **E2 — Thánh Đường / Thánh Văn gốc (`original-hallows.json` + `/api/original/hallows/**`):**
  - Xuất `static/classic/data/original-hallows.json` (**496,7 KB**: 6 Thánh Văn gốc `1..5, 7`, 960 dòng `TAB_HallowsLevel`, 486 dòng `TAB_HallowsAdv`, 3.006 dòng `TAB_HallowStrengthen`, 80 mốc `TAB_HallowsMisson`) và 4 CSB `UIMyHeroSacristy*` + 88 texture.
  - BE `OriginalHallowsCatalog`, `OriginalHallowsState` (`original_hallows_states`), `OriginalHallowsStateRepository`, `OriginalHallowsDtos`, `OriginalHallowsService`, `OriginalHallowsApiController` (6 endpoint: `GET`, `POST /{race}/level-up`, `POST /{race}/advance`, `POST /{race}/reset-advance`, `POST /{race}/strengthen`, `POST /missions/{missionId}/claim`) + hook cộng thuộc tính thật theo hệ (`HP`, `Công`, `Tốc`, `HP%`, `Công%`) vào `CombatTeamBuilderService` + dọn Guest trong `GuestCleanupService`.
  - FE `screens/hallows.js` mở khóa thẻ thứ 4 `Thánh Đường` (`Button_help` / `Panel_sacristy`) trên `UIMyHeroBag` (`screens/heroes.js`) và popup cường hóa gốc `UIMyHeroSacristyStrong`.
  - **QUY ƯỚC Q18:** Cả 6 Thánh Văn mở sẵn ở Lv.1; Cài lại Tiến Bậc tốn `200 KC` hoàn trả 100% nguyên liệu `1030`/`1031`; khi bật `academy.dev.keep-resources` hoặc `academy.starter.test-mode`, tự cấp tối thiểu 500 nguyên liệu mỗi loại (`1025..1031`, `1154..1159`).

## 3l. Bang Hội gốc — `faction_pb` (C9, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_guild_export.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-guild.json` (**210,7 KB**): 20 cấp Bang `TAB_Guild`, 3 bậc Xây dựng `TAB_GuildBuild` (`20.000 Vàng` / `100 KC` / `300 KC`), 8 nhiệm vụ `TAB_GuildActive`, 50 cấp Sôi nổi thành viên `TAB_GuildMembersLv` (+Công/+HP toàn đội & rương cấp), 3 loại Lì xì `TAB_GuildRedEnvelope` (`32/33/34`), 150 chương PB Guild `TAB_GuildLevel`, 10 bậc Thủ Lĩnh Guild `TAB_GuildBossLevel` (Bahamut `sanim_120001`), 50 mốc sát thương `TAB_GuildBossReward`, 160 quái `TAB_Monster` và 287 kỹ năng `TAB_Skill` giữ nguyên mảng 23 cột gốc.
  - Gộp đủ **1.252 DropID Bang Hội** vào `original-drops.json` (tổng `10.205` drop, 0 thiếu).
  - Xuất thêm 5 bố cục CSB gốc (`UIGuildActive`, `UIGuildRed`, `UIGuildCopies`, `UIGuildLog`, `UIGuildRank`) + 143 texture.
- **BE (`/api/original/guild/**`):**
  - `OriginalGuildCatalog`, `OriginalGuildPlayerState` (`original_guild_player_states`), `OriginalGuildExtraState` (`original_guild_extra_states`), `OriginalGuildDtos`, `OriginalGuildService`, `OriginalGuildApiController` (10 endpoint: `GET`, `POST /build/{tier}`, `POST /active/missions/{id}/claim`, `POST /active/level-reward/claim`, `POST /red/send/{typeId}`, `POST /red/claim/{envelopeId}`, `POST /copies/buff`, `POST /copies/challenge`, `POST /boss/challenge`, `POST /boss/rewards/{index}/claim`).
  - Nối hào quang Công/HP từ `TAB_GuildMembersLv` trực tiếp vào `CombatTeamBuilderService` (qua `@Lazy` setter), ghi tiến độ Sôi nổi từ `GuildService` (`upgradeTech` → nhiệm vụ #2, `buyShopOffer` → nhiệm vụ #4), đồng bộ đồng thời `OriginalItemStack(8007)` và `GuildMember.guildCoins`, và dọn Guest trong `GuestCleanupService`.
- **FE (`core/api.js`, `screens/guild.js`, `screens/guild-original.js`):**
  - Bố trí đủ 3 nút đáy `Tiệm Bang` / `Nhật ký` (`Button_journal`) / `Xếp hạng` trên `UIGuildHall`, nối đủ 6 màn Bang Hội gốc (`UIGuildBuild`, `UIGuildActive`, `UIGuildRed`, `UIGuildCopies`, `UIGuildBoss` với Spine Bahamut sống động `sanim_120001`, `UIGuildLog`).
- **QUY ƯỚC Q20:**
  1. Xây dựng Bang giới hạn 1 lượt/ngày theo 3 bậc `TAB_GuildBuild`; đồng bộ cộng cả Cống Hiến `8007` vào túi gốc lẫn `GuildMember.guildCoins` để Tiệm Bang & Kỹ Năng Bang dùng chung số dư mượt mà.
  2. Lì xì Bang (`32/33/34`) cho phép phát trực tiếp bằng Kim Cương (`12 / 50 / 648 KC`, thay gói nạp tiền thật ở bản gốc) và chia ngẫu nhiên theo số bao (`10 / 10 / 15` bao).
  3. PB Guild (`3` lượt/ngày, Buff `+5% ST`/cấp tốn `50 KC`) và Thủ Lĩnh Guild (`2` lượt/ngày, 50 mốc sát thương `TAB_GuildBossReward`, sát thương tối thiểu mỗi lượt chiến đấu `20.000` để đảm bảo người chơi đơn mở được mốc đầu) mở tự do mỗi ngày không khóa khung giờ server.

## 3m. Hoạt Động, Huy Hiệu Thợ Săn & Chiến Lệnh gốc (C13 + C11) & Tách Túi Gốc (B4, 2026-12-18, Gemini)
- **B4 — Túi đồ tách đồ prototype (`screens/bag.js`):**
  - 3 tab `Đạo Cụ`, `Trang Bị`, `Mảnh` đọc 100% từ `/api/original/bag` (gỡ hẳn `state.inventoryData.items`, `state.data.equipments`, `state.inventoryData.heroShards` prototype); 3 tab `Ấn Ký`, `Thiên Phú`, `Bảo Khí` giữ nguyên cho đến C10.
- **C13 + C11 — Dữ liệu gốc (`art-src/tools/hvbv_activity_export.py` & `csb_export.py`):**
  - Xuất `static/classic/data/original-activity.json`: 32 bậc Huy Hiệu Thợ Săn `TAB_MainQuest` (`Sơ Tâm Giả` → `Giấy Phép Thợ Săn 1..3 Sao` → `Tốt nghiệp`), 125 nhiệm vụ `TAB_MainQuestAdv`, 8 mốc Quà Đăng Nhập 8 Ngày (`TAB_ActivityEightdays`, tặng 5★ Asuna `31514` Ngày 2 & 5★ Rem `24511` Ngày 8), 30 bậc Chiến Lệnh (`UIActivityFund`, Thường + Cao Cấp dùng 100% vật phẩm `TAB_Item`).
  - Gộp đủ 9 DropID `29201..29209` từ `TAB_Drop_3.lua` vào `original-drops.json` (tổng `10.214` drop, 0 thiếu); xuất 4 CSB (`UIActivityHunter`, `UIActivityHunterUp`, `UIActivityEight`, `UIActivityFund`) + 127 texture.
- **BE (`/api/original/activity/**`):**
  - `OriginalActivityCatalog`, `OriginalActivityState` (`original_activity_states`), `OriginalActivityStateRepository`, `OriginalActivityDtos`, `OriginalActivityService`, `OriginalActivityApiController` (8 endpoint: `GET`, `POST /hunter/missions/{id}/claim`, `POST /hunter/level-up`, `POST /eight-days/{day}/claim`, `POST /war-pass/unlock-elite`, `POST /war-pass/buy-level`, `POST /war-pass/claim/{level}`, `POST /war-pass/claim-all`).
  - Nối cộng EXP Chiến Lệnh từ `OriginalMissionService.claimDailyActive` (+50 EXP mỗi rương sôi nổi ngày) và dọn Guest trong `GuestCleanupService`.
- **FE (`core/api.js`, `screens/activity.js`, `main.js`):**
  - Gắn 3 biểu tượng `Quà 8 Ngày`, `Chiến Lệnh`, `Thợ Săn` trực tiếp lên thanh hoạt động `UICityActivity` góc trên-phải Thành Chính (đủ 5 biểu tượng + `Quà VIP`).
- **QUY ƯỚC Q21:**
  1. (Đã thay ở v266, mục 3cl.) Các nhiệm vụ `TAB_MainQuestAdv` thuộc chế độ mở rộng G1 chưa có (`Type 28/39/60/105/111`: Thánh Điện, Mê Cung, Giới Hạn, Thợ Săn x Thí Luyện, Viễn Chinh) được ánh xạ sang tiến độ PvE thật tương đương (`towerFloor`, `purLayer`, `campaignLevel`) để người chơi có thể hoàn thành đủ cả 32 bậc Huy Hiệu Thợ Săn mà không bị kẹt mềm.
  2. Chiến Lệnh Cao Cấp mở khóa bằng `1.280 Kim Cương` (tặng kèm `+200 EXP` / `+2 bậc`), mua thêm bậc tốn `100 Kim Cương/bậc` (thay gói nạp tiền thật); mỗi rương sôi nổi ngày (`+50 EXP`), nhiệm vụ Thợ Săn (`+50 EXP`), thăng bậc Thợ Săn (`+100 EXP`) và nhận Quà 8 Ngày (`+100 EXP`) đều tự động cộng EXP Chiến Lệnh.

## 3n. Giải Phóng tướng 13★ → 23★ chuẩn `TAB_ElevateStar` (E1, 2026-12-18, Gemini)
- **Dữ liệu & CSB gốc:**
  - Mở khóa đủ 23 bậc `TAB_ElevateStar` / `TAB_HeroStar` đã có sẵn trong `original-hero-progression.json` cho toàn bộ 59 tướng 5★ gốc (gỡ clamp `14/15 -> 13` trong `OriginalHeroProgressionCatalog`).
  - Xuất 2 bố cục CSB gốc `UIMyHeroNextRasie.json` và `UIMyHeroNextUp.json` (+89 texture) vào `static/assets/hvbv-pack/ui/`.
- **BE (`/api/original-heroes/liberation/{id}/next/**`):**
  - `OriginalHeroInstanceProgressionService.resolveEffectiveMaxLevel`: dùng `Math.max(starModel.maxLevel(), starProgression.maxLevel())` để trả đúng trần cấp `340` (13–17★), `360` (18–22★ Linh Nguyệt) và `390` (23★ Thánh Nhật).
  - `OriginalHeroAwakeningService.awakenWithinCap`: tái sử dụng toàn bộ cơ chế kiểm tra phôi `u_Consume1`, Búp Bê `1023`, vật phẩm `1001`/`1032`, bảo vệ tướng khóa, tự gỡ khỏi đội hình/cộng hưởng và hoàn 100% tài nguyên phôi cho bước Hồn Hỏa `13→17★` và `18→22★` (giữ nguyên trần `13★` cho tab Thức Tỉnh thường).
  - `OriginalHeroLiberationService` & `OriginalHeroLiberationApiController`: giữ nguyên endpoint legacy `/light` & `/breakthrough` không vỡ test cũ, bổ sung 3 endpoint mới `GET /{id}/next`, `POST /{id}/next/step`, `POST /{id}/next/breakthrough` (đột phá miễn phí `17→18★` mở `u_Rune [30111, 30311]` và `22→23★` mở `u_Rune [30112, 30312]`).
- **FE (`core/api.js`, `screens/liberation-next.js`, `screens/original-hero-tabs.js`):**
  - Tab `Giải Phóng` (`Button_next`) hiển thị huy hiệu sao/Linh Nguyệt/Thánh Nhật, 4 vòng Hồn Hỏa (`Nhật Vựng`, `Nguyệt Ảnh`, `Tinh Hải`, `Thần Diệm`), bấm vào Hồn Hỏa mở popup `UIMyHeroNextRasie` chọn phôi/Búp Bê thật, bấm `Button_next_get` đột phá mở popup ăn mừng `UIMyHeroNextUp` kèm biến thiên Lực Chiến & 4 chỉ số gốc.
- **QUY ƯỚC Q22:**
  1. Theo `TAB_GlobleValue[10386]=360` và `[10387]=390`, bản gốc dùng cấp Tháp Cộng Hưởng để tham chiếu mở Giải Phóng; bản chơi đơn hiển thị rõ `Cộng Hưởng tham chiếu: Lv.X/360` (hoặc `/390`) trên giao diện nhưng không khóa cứng người chơi khi tướng đã đủ `13★+`.
  2. Tướng có trần `maxStars < 14` (ví dụ tướng 4★ tối đa `9★`) hiển thị rõ `"Anh hùng này không hỗ trợ Giải Phóng 13★+."` thay vì báo lỗi.

## 3o. Thiên Phú / Ấn Ký / Bảo Khí chuẩn bảng gốc (C10, 2026-12-18, Gemini)
> Phần Bảo Khí ở mục này đã được thay bằng mục 3bk (Q43).
- **Dữ liệu gốc (`art-src/tools/hvbv_c10_export.py` → `static/classic/data/original-c10.json`, 218,4 KB):**
  - Xuất đủ 176 dòng `TAB_LearnSkill` (49 chip `1000901..1000949` × Lv.1..4), 16 công thức `TAB_RuneComp`, 6 bậc `TAB_RuneRecast`, 3 bậc `TAB_RuneRefine`, 576 dòng `TAB_Treasure` (12 bộ gốc `Mộ Quang`, `Hỏa Diệm`, `Khởi Nguyên`, `Ma Thuật`, `Phản Bội`, `Ma Nữ`, `Ảo Số`, `Thánh Đường`, `Linh Cốt`, `Song Nhẫn`, `Bảo Thạch`, `Cứu Thục` × 4 vị trí `Chủ Thủ / Phụ Thủ / Lễ Trang / Trang Sức`), 48 mốc `TAB_TreasureSuitAtt`, 72 dòng `TAB_TreasureRandomAtt` và `TAB_TreasureRule` (`0` icon thiếu trên đĩa).
- **BE (`OriginalC10Catalog`, `OriginalRewardService`, `OriginalBagService`, `SigilService`, `TalentService`, `RelicService`, `OriginalHeroLoadoutService`, `OriginalHeroStatCalculatorService`):**
  - Cầu nối trao vật phẩm gốc trong `OriginalRewardService`: `8028` (`Mảnh Ấn Ký`) đồng bộ 2 chiều `PlayerProfile.sigilShards` ↔ `OriginalItemStack(8028)` (cùng hook đồng bộ từ `SigilService` & `TalentService`); `ItemType 7001` (`1401101..1401106`) tự tạo `SigilInstance` thật; `ItemType 9001` (`1000901..1000949`) tự tạo `TalentItemInstance` thật; `ItemType 10001` (`101111..112xxx`) tự tạo `RelicInstance` thật mang `originalConfigId`.
  - Lọc bỏ `7001/9001/10001` khỏi tab `Đạo Cụ` của `OriginalBagService` tránh trùng lặp với 3 tab chuyên biệt của `UIBag`.
  - Sửa lỗi bảo vệ Bảo Khí trong `RelicService` (`isUnequipped`, `countUnequippedByKey`, `starUpRelic` kiểm tra cả `equippedOriginalHeroInstanceId == null`).
  - Bổ sung 3 endpoint `/api/original-heroes/loadout/c10-catalog`, `/runes/{sigilId}/refine` (`TAB_RuneRefine` Lv.1..3, Lv.3 nâng +1 bậc kỹ năng Ấn Ký) và `/relics/{relicId}/wash` (`TAB_TreasureRule` 50/200 KC roll 18 loại thuộc tính chuẩn `TAB_TreasureRandomAtt` / `TAB_Attribute`), cộng trực tiếp toàn bộ chỉ số vào `OriginalHeroStatCalculatorService.applyC10Bonuses`.
- **FE (`core/api.js`, `screens/original-hero-tabs.js`, `screens/original-hero-popups.js`, `screens/bag.js`):**
  - Hiển thị icon chuẩn APK (`item_1401102..1401106.png` cho Ấn Ký, `item_101xxx..112xxx.png` cho Bảo Khí), nút `Tinh luyện +1..+3` trên `UIMyHeroRune`, nút `Tẩy (50💎)` chuẩn trên `UITipsTreasure` (`Panel_two_button` neo đúng đáy `Panel_tips_show`, sửa triệt để lỗi đè `Panel_2` và tràn chữ ở `ListView_2` & `UIMyHeroTreasureAdd`).
- **QUY ƯỚC Q23:**
  1. Giữ nguyên 4 enum `RelicSetType` / `RelicSlotType` hiện hữu để tương thích 100% DB & 269 test cũ, đồng thời ánh xạ đầy đủ tên/bộ/vị trí/icon chuẩn `TAB_Treasure` qua `originalConfigId` và `OriginalC10Catalog.resolveTreasure(...)`.
  2. Tinh Luyện Ấn Ký Đỏ/Vàng ưu tiên trừ vật phẩm gốc `1056`/`1057` theo `TAB_RuneRefine`, nếu chưa có cho phép bù Kim Cương (`200 / 400 / 600 KC` cho bậc `+1 / +2 / +3`).

## 3p. Gỡ 19 tướng prototype khỏi Classic FE (D2) & E2E hồi quy toàn luồng (D3, 2026-12-18, Gemini)
- **D2 — Tách sạch Classic FE khỏi hệ 19 tướng prototype:**
  - Đã xóa hẳn `static/classic/core/hero-map.js` (`SCI_KAEL..CHA_KAOS`).
  - Gỡ toàn bộ 19 hàm gọi `/api/heroes/**` prototype trong `core/api.js`, chuyển các lời gọi Ấn Ký/Thiên Phú còn sót trong `bag.js`, `sigil.js`, `talent.js` sang `/api/original-heroes/loadout/**`, cập nhật `audio.js`, `battle.js`, `itemtips.js` đọc trực tiếp `originalHeroId`/`modelId`/`assetKey`.
  - Cắt bỏ 576 dòng dead code `openHeroDetail` prototype trong `screens/heroes.js` (toàn bộ màn tướng dùng `openOriginalHeroDetail` + `original-hero-tabs.js` + `original-hero-popups.js`).
  - Giữ nguyên bảng DB `hero_instances` (không DROP theo yêu cầu an toàn dữ liệu) và giữ record `HeroTemplate` như struct dữ liệu chiến đấu nội bộ của `CombatUnit` (được tổng hợp động từ `TAB_Hero`/`TAB_Monster`).
- **D3 — Kịch bản E2E hồi quy toàn luồng (`src/test/java/com/academy/arena/FullGameE2ERegressionTest.java`):**
  - Chạy toàn bộ vòng đời người chơi trên H2 qua `MockMvc` + `MockHttpSession` (từ phiên mới 0 tướng prototype → hướng dẫn → triệu hồi x10 → dưỡng/loadout C10/Giải Phóng E1/bày trận → chiến dịch/tốc chiến/treo máy → Tháp Vô Tận/Tháp Hệ/Phó bản ngày/Cung Hades/Phái Cử → Đấu trường → Nhiệm vụ/Túi/Thư/Tầm Bảo/Thần Khí/Quà 8 Ngày → Thánh Đường/Duel Disk/Tiếp Ứng/Bang Hội).

## 3q. Đúc ghép 3→1 & Nung chảy trang bị (G12) + Hảo Cảm Anh Hùng gốc (G11, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_g11_g12_export.py` & `csb_export.py`):**
  - `static/classic/data/original-equip-comp.json`: 64 công thức ghép 3→1 chuẩn `TAB_EquipComp`.
  - `static/classic/data/original-favor.json`: 11 cấp Hảo Cảm tướng `TAB_HeroFavorLv`, 15 quà `TAB_HeroFavorItem`, 85 lời thoại `TAB_HeroFavorGift`, 100 cấp Tổng Hảo Cảm `TAB_PlayerFavorLv`; gộp đủ 11 DropID Hảo Cảm (`6202..6212`) vào `original-drops.json`.
  - Xuất 4 CSB gốc (`UIMyHeroFavor`, `UIMyHeroFavorGift`, `UIEquipSynthesizes`, `UIEquipSmelReward`) + 111 texture.
- **BE & FE:**
  - G12: `OriginalEquipCompCatalog` + 4 endpoint mới trên `OriginalHeroLoadoutApiController` (`GET /equipment/recipes`, `POST /equipment/synthesize`, `POST /equipment/synthesize-all`, `POST /equipment/smelt`) + FE `screens/forge.js` (Ghép 3→1, Ghép nhanh `Button_onebond`, Nung chảy `Button_records` → `UIEquipSmelReward`).
  - G11: `OriginalFavorCatalog`, `OriginalFavorState` (`original_favor_states`), `OriginalFavorService`, `OriginalFavorApiController` (`/api/original/favor/**`) + hào quang toàn đội nối `CombatTeamBuilderService` + dọn Guest trong `GuestCleanupService` + FE `screens/favor.js` gắn nút `♥ Hảo Cảm` trên `UIMyHeroBag`.
- **QUY ƯỚC Q24:**
  1. Nung chảy trang bị thừa (`POST /equipment/smelt`) chỉ nung chảy các trang bị chưa mặc có phẩm chất ≤ `maxQuality` (mặc định 1–3), hoàn trả Vàng `8001` + Đá Tiến Bậc `1001` theo phẩm chất và cấp cường hóa.
  2. Tặng quà Hảo Cảm hỗ trợ tùy chọn `buyIfMissing=true` tự mua bù bằng Kim Cương theo giá niêm yết của `TAB_HeroFavorItem` (hoặc cấp sẵn bộ quà mẫu khi bật `academy.starter.test-mode`/`academy.dev.keep-resources`).

## 3r. 6 Hệ thống mở rộng trên màn tướng `UIMyHero` (E7 + E6 + E5 + E3, 2026-12-18, Gemini)
- **Dữ liệu gốc (`art-src/tools/hvbv_e6_e7_export.py` → `static/classic/data/original-hero-expansions.json`, 329,1 KB & `csb_export.py`):**
  - E7a Vũ Khí Độc Quyền (`TAB_Exclusive*`): 47 vũ khí, 450 cấp, 282 bậc + 94 icon `UIHeroUnique/herounique_*.png`.
  - E7b Bổ Hoàn Nhân Loại (`TAB_AidProject`): 97 ánh xạ tướng (`TAB_Hero.AidProject`), 168 nút (2 nhánh × 28 nút).
  - E7c Tùy Tùng / Quan Vị (`TAB_Follower*`): 7 bậc (`Servant Frame` → `Grand Servant`), 29 dòng ngẫu nhiên (`E..SS`), 4 bậc khóa + 18 icon `UIMyHeroFollower/myherofollower_*.png`.
  - E6 Stand / Thế Thân (`TAB_Stand*`): 9 Stand gốc (`The Hand`, `Star Platinum`, `Stone Free`, `Hierophant Green`, `Khói Tím`, `Killer Queen`, `Trải nghiệm Vàng`, `Ma Thuật Sư Đỏ`, `Hôn`), 201 cấp, 45 bậc, 10 bảng bồi dưỡng `TAB_StandAttQuality`, 36 hạng lục giác.
  - E5 Máy Dẫn Lực (`TAB_Orbment*`): 11 máy, 7 lỗ mạch, 40 Bảo Thạch, 57 mốc sao.
  - E3 Totem (`TAB_Totem*`): 16 Totem Tarot gốc, 800 dòng cấp độ, 48 dòng phẩm chất (`Sử Thi / Truyền Thuyết / Thần Thoại`).
  - Xuất 11 CSB gốc (`UIHeroUniqueRaise`, `UIAidProject`, `UIMyHeroFollower`, `UIStand`, `UIStandActivate`, `UIStandDevelop`, `UIForceEquip`, `UIForceMain`, `UIForceMosaic`, `UICardRaise`, `UICardRaiseUp`) + 355 texture.
- **BE & FE:**
  - `OriginalHeroExpansionCatalog`, bảng mới `original_hero_expansion_states` (`OriginalHeroExpansionState`), `OriginalHeroExpansionService`, `OriginalHeroExpansionApiController` (19 endpoint `/api/original-heroes/expansions/{id}/**`), hook cộng chỉ số trực tiếp vào `CombatTeamBuilderService` và dọn Guest trong `GuestCleanupService`.
  - FE `screens/hero-expansions.js` gắn trực tiếp vào cả 6 ô native trên `UIMyHero` (`Panel_hero_unique`, `Button_aidproject`, `Button_follow`, `Panel_stand`, `Panel_force`, `Panel_card`) thông qua `screens/heroes.js`.
- **QUY ƯỚC Q25:**
  1. Giữ hiển thị rõ mốc mở khóa gốc của `TAB_GlobleValue` (`13★` Bổ Hoàn, `Lv.150 / 18★` Tùy Tùng, `Lv.160 / 13★` Stand, `9★` Totem) nhưng cho phép người chơi trải nghiệm bồi dưỡng trực tiếp trên các tướng sở hữu có hỗ trợ cấu hình tương ứng; trong chế độ `starter.test-mode`/`dev.keep-resources` tự cấp nguyên liệu bồi dưỡng chuẩn (`1114/1115/1032/1173..1175/1179/1038/1039`, Máy Dẫn Lực & Bảo Thạch Lv.1) để kiểm thử đủ 6 luồng.

## 3s. Video phát lại trận đấu (G7) + Mạnh Hơn / Đội Hình Đề Xuất / Cấp Thế Giới (G8, 2026-12-18, Gemini)
- **Dữ liệu gốc (`static/classic/data/original-video-stronger.json`, 40,9 KB & `csb_export.py`):**
  - G7 (`TAB_ReVideo`): `dailyPraiseLimit=3`, `praiseGoldReward=3000` (`8001` Vàng), `minReportLevel=30`, `maxPersonalRecords=20`, `maxCollectRecords=20`.
  - G8: `TAB_RoleWorldLv` (276 ngày), `TAB_Stronger` (8 hạng mục, 609 dòng), `TAB_StrongerHero` (9 đội hình tiêu biểu), `TAB_RecommendLineup` (8 đội hình đề xuất kèm vai trò & phân tích chiến thuật `s_Tactics`), `TAB_StrongerItem` (9 nguồn tài nguyên), `TAB_StrongerIntroduction` (8 mục hỏi đáp chiến thuật).
  - Xuất 6 CSB gốc (`UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `UIStronger`, `UIStrongerRefer`, `UIWorldLv`) + 128 texture vào `static/assets/hvbv-pack/ui/`.
- **Xuất CSB bổ sung (2026-12-18):** `UIVideoShareTips.json` (`csb_export.py`) cùng hệ thống `UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `UIArenaVideo`, `UIFightData`.
- **Bảng logic & endpoint (cập nhật 2026-12-18):**
  - `GET /api/original/videos?tab=ALL|SPAR|ARENA|CAMPAIGN|TOWER|BOSS`, `/personal`, `/collected`, `/{id}/replay`, `POST /api/original/videos/{id}/like`, `POST /api/original/videos/{id}/collect`, `POST /api/original/videos/{id}/share` (`channel = WORLD | GUILD`, cột nullable `shares_count` trên `original_battle_videos`): tự động ghi lại `BattleReportDto` kèm sao/hệ/ô đội hình (`1..9`) từ **tất cả các chế độ chiến đấu chính** (`OriginalCampaignService`, `OriginalPveService`, `OriginalRaceTowerService`, `OriginalArenaService`, `OriginalBossService`, `OriginalGuildService`, và **`SocialService.sparWithPlayer`** với category `SPAR`, chiến trường `fightground_1`) vào `original_battle_videos`. `OriginalArenaService` gắn trực tiếp `videoId` vào từng `BattleLogDto` để popup `UIArenaVideo` phát lại đúng trận đấu trường. Chia sẻ gửi thẻ `[REPLAY:<videoId>]` lên `ChatService` (`WORLD` / `GUILD`) và tăng `sharesCount`.
  - `GET /api/original/stronger`, `GET /api/original/world-level`: chấm điểm đội hình ra trận theo đủ 8 hạng mục `TAB_Stronger` (Cấp, Sao, Trang bị, Ấn Ký, Thiên Phú, Cấp Thánh Văn, Bậc Thánh Văn, Kỹ năng Guild), tra tên & hệ chuẩn từ `OriginalHeroSourceCatalog` (`source.s_Name`, `source.HeroRace`), gắn cờ `owned` cho 9 đội hình `TAB_StrongerHero` và 8 đội hình `TAB_RecommendLineup`, trả 9 hướng dẫn tài nguyên và 8 mục Hỏi Đáp.
  - Đã đăng ký dọn dữ liệu Guest cho cả `OriginalBattleVideoRepository` và `OriginalVideoUserStateRepository` trong `GuestCleanupService`.
- **FE (`screens/video.js`, `screens/arena.js`, `screens/battle.js`, `screens/chat.js`, `screens/friends.js`, `screens/account.js`, `screens/guild.js`, `screens/rank.js`):**
  - G7 Xem Lại (`screens/video.js`): viết lại **100% clone node CSB gốc** (`Panel_video`, `Panel_hero` trong lưới 9 ô `Panel_hero_line_1..18`, thanh tab `Button_myfriend_1` cho 6 mục `Đề xuất / So tài / Đấu trường / Chinh chiến / Tháp / Boss & Bang`, checkbox `CheckBox_lv` lọc trận thắng, đủ 4 nút CSB `Số liệu` → `UIFightData`, `Chia sẻ` → `UIVideoShareTips`, `Lưu/Đã lưu`, `Thích +3.000 Vàng`).
  - Lịch sử Đấu Trường (`screens/arena.js`): thay modal chữ cũ bằng popup CSB `UIArenaVideo.json` với nút `Button_look` phát lại trận đấu trường thật.
  - So Tài (`friends.js`, `account.js`, `chat.js`, `guild.js`, `rank.js`): thống nhất qua `runSparWithPlayer` (hỗ trợ `So tài lại`, tự lưu vào Xem Lại `SPAR`), sửa lỗi truyền object `curCard` gây HTTP 400 ở Chat & Bang hội, mặc định bật nút `So tài` trên `UISpace` của người chơi khác, bấm người chơi trên `UIRankShow` mở `UISpace` để So tài, và render thẻ `[REPLAY:<videoId>]` trong `UIChat` có nút `Xem lại` + `Số liệu` trực tiếp.
  - G8: nút `💪 Mạnh Hơn` & `🌍 Cấp Thế Giới` trên `UIHook` (`screens/hook.js`), nút `★ Đề Xuất` cạnh `♥ Hảo Cảm` trên `UIMyHeroBag` (`screens/heroes.js`), liên kết điều hướng `"Đến ngay"`/`"Đi tới"` qua `setStrongerNavigator` trong `main.js`.
- **QUY ƯỚC Q26:**
  1. Server local tính `worldLevel = max(TAB_RoleWorldLv[1] = 21, cấp cao nhất của top người chơi trong DB)` và tính buff EXP bù cấp `+5%` mỗi cấp chênh lệch (tối đa `+200%`) khi `playerLevel < worldLevel`.
  2. Mục tiêu chấm điểm `TAB_Stronger` theo cấp người chơi (`playerLv`) cho phép hiển thị tiến độ ngay từ giai đoạn tân thủ (Lv.1+) thay vì ẩn đến Lv.30.
- **QUY ƯỚC Q27 (PERF-2 — không thuộc logic gốc):**
  1. Phần backfill tài khoản (đồ khởi đầu khi thiếu, dev kit `academy.dev.keep-resources`: tiền tệ trong `original_item_stacks`, Xu Đấu Trường/Bang, chip thiên phú, Ấn Ký Vàng) chạy tối đa 1 lần mỗi 30 giây cho mỗi người chơi (`academy.bootstrap.backfill-interval-ms`, `0` = mỗi request như trước). Số dư trên `PlayerProfile` (Vàng, KC, EXP…) vẫn được nạp lại ngay mỗi request khi dưới 100 triệu.
  2. Dựng đội hình / lực chiến (`CombatTeamBuilderService`, pool đối thủ Đấu Trường, Bảng Xếp Hạng) chạy với Hibernate `FlushMode.MANUAL` sau 1 lần flush (`PersistenceFlushScope`); thay đổi phát sinh trong khối vẫn được ghi khi commit.

## 3t. F02 — Đội hình gốc theo loại (`lineup_pb`) & Tân thủ 100% tướng gốc (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_LINEUP_GET_BY_TYPE_REQ` (`lineuptype`) | `GET /api/original-heroes/formation` (`?lineupType=1`) / `GET /api/original-heroes/formation/types/{lineupType}` | Kiểm tra `lineupType` hợp lệ theo `OriginalLineupType` (`1..39`) | Loại `1` (`LEVEL`) đọc từ `formation_slots`; các loại chế độ khác đọc từ `original_mode_lineups` (chưa tùy chỉnh thì hiển thị bản sao loại `1` với `customized=false`) | `lineup_pb.lua:88-127`, `UILine.lua:9380-9465` |
| `MSG_LINEUP_LIST_RESP` | `GET /api/original-heroes/formation/all` | — | Trả đội Ra Trận (loại `1`) + toàn bộ đội chế độ đã tùy chỉnh của người chơi | `lineup_pb.lua:349-366` |
| `MSG_LINEUP_SAVE_REQ` (`lineuptype`, `formationid`, `heroid`) | `PUT /api/original-heroes/formation` / `PUT /api/original-heroes/formation/types/{lineupType}` | Chỉ chấp nhận 6 trận pháp `TAB_Arrangment` đã mở theo `playerLevel`; slot `0..4` không trùng; bản thể tướng gốc thuộc sở hữu, không trùng, tối thiểu 1 tướng | Loại `1` lưu `formation_slots` + `PlayerProfile.formationPattern`; loại `!= 1` lưu riêng vào `original_mode_lineups` (không đè loại `1`) | `lineup_pb.lua:367-520`, `TAB_Arrangment` |
| Bước tặng tướng hướng dẫn (`TAB_GuideTask[5003]`) | `POST /api/original-heroes/tutorial-first-summon` | Chỉ cấp cho tài khoản chưa có tướng gốc (hoặc idempotent nếu đã có `12516`) | Cấp `12516` (Angewomon) và gọi `ensureHeroDeployedIfEmpty` lưu ngay vào ô giữa (`slotIndex=2`) của đội Ra Trận (loại `1`) nếu đội trống | `TAB_GuideTask_1.lua:5003` |

- **Ảnh hưởng / Tích hợp đã xử lý:**
  - **I2/I3 (`CombatTeamBuilderService` + `OriginalMonsterBattleService`):** thêm `buildModeFormationTeam(profile, lineupType)` và `fightForLineupType(...)`; đội trống trả HTTP 400 `"Chưa bày trận"` trên toàn bộ chế độ gốc (Ải, Tháp, Phó bản, Cung Hades, Boss, Đấu Trường, PB Guild), không bao giờ fallback tướng prototype; FE mở `UILine` (kể cả `guild-original.js`).
  - **I4 (`OriginalLineupType`, `OriginalModeLineup`, `OriginalModeLineupRepository`, `core/api.js`, `screens/line.js`):** hỗ trợ truyền `lineupType` độc lập không ghi đè đội Ra Trận (`LEVEL = 1`).
  - **I10 (`GuestCleanupService`):** đăng ký `originalModeLineupRepo.deleteByPlayerId(playerId)`.
  - **I13 (`OriginalHeroFormationService.unloadHeroFromAllLineups`, `OriginalHeroAwakeningService`, `OriginalHeroBackOffService`):** khi tướng bị tiêu hao/điều trả/xuyên không, gỡ khỏi cả `formation_slots` lẫn toàn bộ `original_mode_lineups`.
- **QUY ƯỚC Q28 (F02):**
  1. Khi tài khoản mới nhận tướng hướng dẫn `12516` (Angewomon) qua `grantTutorialFirstSummon()` và đội Ra Trận (loại `1`) đang trống, server tự xếp `12516` vào ô giữa (`slotIndex = 2`, trận pháp `APK_RING_WIND`) để người chơi đánh ngay ải 1 mà không bị chặn.
  2. Khi đọc hoặc chiến đấu ở một loại đội hình chế độ (`lineupType != 1`) chưa được người chơi tùy chỉnh riêng trong `original_mode_lineups`, hệ thống tạm dùng bản sao đội Ra Trận (`LEVEL = 1`) với cờ `customized = false`; ngay khi lưu riêng loại đó sẽ tách độc lập hoàn toàn với loại `1`.

## 3u. F03 — Ra Trận / ải / treo máy: lực chiến quái, marker bản đồ, 4 màn CSB quà & xếp hạng ải (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_CHAPTER_CHALLENGE_REQ` | `POST /api/original/chapter/challenge/{levelId}` | Chỉ đánh ải `levelId + 1`, đủ `OpenLevel`, đội hình không trống | Lực chiến quái = tổng `TAB_Monster.MonsterFightValue` khớp 1-1 giữa `UIHook` và màn VS `UIFight`; thắng ải cập nhật cả `original_campaign_states.level_id` lẫn `player_profiles.highest_cleared_stage` (I5/I11) | `TAB_Level`, `TAB_Monster`, `UIFight.lua` |
| `MSG_CHAPTER_EXTRAWARD_REQ` | `GET /api/original/chapter` (`extraAwards[10]`, `extraAwardLevelId`) & `POST /api/original/chapter/extra-award` | Đạt `levelId >= mốc kế tiếp` chưa nhận | Trả đủ 10 mốc `TAB_Level.ExtraDropid` (2 đợt × 5 mốc: `10,15,20,45,70` và `90,120,150,160,180`); FE dựng bằng `UIHookPassReward.json` gốc | `UIHookPassReward.lua`, `TAB_LevelPrice` |
| `MSG_PLAYER_GETREWARD_REQ` (`tid=1`) | `POST /api/original/chapter/stage-clear/claim` | Đạt `levelId >= TAB_StageClear.Param` theo thứ tự `RewardIndex` | Trao quà qua `OriginalRewardService` (I1); FE dùng `UIChapterRewardBox.json` (`screens/stage-clear-box.js`) | `UIChapterRewardBox.lua`, `TAB_StageClear` |
| `MSG_PLAYER_ONLINE_AWARD_REQ` | `GET /api/original/online` & `POST /api/original/online/{id}/claim` | Đủ `onlineSeconds >= TAB_HangupTime.Time`, chưa nhận | Trao quà theo `TAB_HangupTime`; FE dựng bằng `UILineReward.json` gốc nối từ `UIHook` | `UILineReward.lua`, `TAB_HangupTime` |
| `MSG_RANKING_INFO_REQ` (Xếp hạng ải) | `GET /api/ranks/CAMPAIGN` | — | Sắp xếp theo `max(original_campaign_states.level_id, highest_cleared_stage)` + lực chiến; FE dựng bằng `UILevelRank.json` gốc nối từ `UIHook` | `UILevelRank.lua`, `RankService` |

- **Tài sản CSB đã xuất thêm (`csb_export.py`):** `UIHookPassReward.json`, `UILineReward.json`, `UILevelRank.json`, `UIHookDropShow.json` (+ 104 texture).
- **Marker bản đồ (`screens/map.js`):** bỏ fallback `herohead_0.png` (nền đen), dùng thẻ `<img>` hiển thị `herohead_<Icon>.png` của đội trưởng canonical (fallback `herohead_125161.png` có `onerror`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (100% số liệu theo `TAB_Level`/`TAB_LevelPrice`/`TAB_Monster`/`TAB_StageClear`/`TAB_HangupTime`).

## 3v. F04 — Nhiệm vụ ngày / thành tựu / nhiệm vụ chính: kiểm toán đủ 55 `Type` & tích hợp `I5`/`I7`/`I8` (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_MISSION_GET_LIST` | `GET /api/original/missions` | Tự reset `dailyEnliven`, `dailyCountersJson`, `dailyClaimedIds`, `dailyActiveClaimedIds` khi sang ngày mới (`GameTime.today()`, I7) | Tổng hợp `daily` (13), `dailyActive` (4 rương), `achievements` (mỗi group hiện mốc chưa nhận đầu tiên), `mainTasks` (57) + số lượng `readyDaily/readyAchievements/readyMainTasks` | `TAB_DailyMission`, `TAB_DailyActive`, `TAB_Achievement`, `TAB_MainTask` |
| `MSG_MISSION_GET_REWARD` | `POST /api/original/missions/daily/{id}/claim`, `/achievements/{id}/claim`, `/main-tasks/{id}/claim` | Kiểm tra `prog >= target`, chưa nhận | Tung `TAB_Drop` trao qua `OriginalRewardService` (I1); daily cộng `dailyEnliven`; achievement tăng `TYPE_CLAIM_ACHIEVEMENT (78)` | `mission_pb`, `TAB_Drop` |
| `MSG_MISSION_DAY_ENLIVEN` | `POST /api/original/missions/daily-active/{id}/claim` | `dailyEnliven >= chest.enliven`, chưa nhận | Trao rương năng động qua `OriginalRewardService`, cộng `+50` EXP Chiến Lệnh (`OriginalActivityService`), mốc 100 cộng `+30` EXP VIP (Q9) | `TAB_DailyActive` |
| `MSG_MISSION_GET_MAINQUEST_REWARD` | `GET /api/original/activity`, `POST /api/original/activity/hunter/missions/{id}/claim`, `/hunter/level-up` | Đủ điều kiện nhiệm vụ Huy Hiệu Thợ Săn | Xử lý trọn bộ `TAB_MainQuest` (32 cấp) + `TAB_MainQuestAdv` (125 nhiệm vụ) qua `OriginalActivityService` | `TAB_MainQuest`, `TAB_MainQuestAdv` |

- **Bảng ánh xạ đầy đủ 55 `Type` trong `original-missions.json`:**
  - **46 `Type` đã gắn đếm tiến độ thật (live snapshot + event counters):**
    - `1` (Đăng nhập — tự hoàn thành mỗi ngày), `2` (Triệu hồi — `OriginalHeroSummonService`), `3` (Đấu Trường — `OriginalArenaService`/`ArenaService`), `4` (Tốc chiến — `OriginalCampaignService`), `5` (Tháp Vô Tận/Tháp Hệ — `OriginalPveService`/`OriginalRaceTowerService`), `6` (PB Guild/Boss Guild — `OriginalGuildService`), `7` (Xây dựng Guild — `OriginalGuildService`), `9` (Phái Cử/Lịch Luyện — `OriginalRisksService`), `10` (PB Ngày — `OriginalPveService`), `12` (Tặng điểm tình bạn — `SocialService.sendGift`), `13` (Cấp nhân vật — `PlayerProfile`), `14` (Tướng đạt Lv — `OriginalHeroInstance`), `17` (Trang bị phẩm chất — `OriginalEquipmentInstance`), `18` (Tướng đạt sao — `OriginalHeroInstance`), `19` (Điểm Đấu Trường — `OriginalArenaState.peakScore/score` + `ArenaProfile`), `20` (Top hạng Đấu Trường — `OriginalArenaService` → `recordBestRank`), `21` (Ghép/đúc trang bị — `OriginalHeroLoadoutService`), `22` (Ghép Ấn Ký — `OriginalHeroLoadoutService`/`SigilService`), `23` (Triệu Hồi Hệ — `OriginalHeroFactionSummonService`), `24` (Phái Cử phẩm Cam — `OriginalRisksService`), `25` (Điều trả anh hùng — `OriginalHeroAwakeningService`), `26` (Đòn cuối PB Guild — `OriginalGuildService`), `27` (Tổng lực chiến — `CombatTeamBuilderService`), `29` (Thắng PvP cao hơn lực chiến — `OriginalArenaService`), `46` (Tầng Tháp Vô Tận — `OriginalPveState`), `58` (Làm mới Tiệm — `OriginalShopExtrasService`), `59`/`95` (Gia nhập Guild — `GuildMemberRepository`), `61` (Cấp Cộng Hưởng — top 6 `OriginalHeroInstance`), `62` (Thắng PvP ≥100k LC — `OriginalArenaService`), `65` (Sát thương đơn 1 tướng trong PvP — `OriginalArenaService` → `recordMaxProgress`), `66` (Trị liệu đơn 1 tướng trong PvP — `OriginalArenaService` → `recordMaxProgress`), `67` (Triệu hồi cao cấp — `OriginalHeroSummonService`), `68` (Vượt ải chính tuyến — `OriginalCampaignState`), `74` (Anh hùng sao cao nhất — `OriginalHeroInstance`), `75` (Tiến bậc anh hùng — `OriginalHeroInstanceProgressionService`), `76` (Kích hoạt Thần Khí — `OriginalArtifactService` + `OriginalArtifactState`), `77` (Trang bị Thần Khí — `OriginalArtifactService.equip` + `OriginalArtifactState`), `78` (Nhận thưởng thành tựu — `OriginalMissionService`), `79` (Tầm Bảo — `OriginalLuckyService`), `80` (Kết bạn — `SocialService.makeFriends` + `FriendshipRepository`), `81` (Tích lũy đăng nhập — `WelfareState` + `OriginalActivityState`), `82` (PB Vàng/EXP — `OriginalPveService`), `83` (Trang bị đang mặc — `OriginalEquipmentInstance`), `89` (Tướng đang ra trận — `FormationSlotRepository`), `93` (Nhận thưởng Chiến Lệnh — `OriginalActivityService.claimWarPass*`).
  - **9 `Type` thuộc chế độ chưa triển khai (danh sách chờ):**
    - `8`, `60`: Khiêu Chiến Giới Hạn → gắn ở **F38**.
    - `28`: Thánh Điện Dũng Sĩ → gắn ở **F40**.
    - `40`: Mê Cung Ảo Cảnh → gắn ở **F41**.
    - `72`: Thế Giới Hỗn Loạn → mục 3br.
    - `96`, `97`: Vương Quốc Quyết Đấu (Duel Kingdom) → gắn ở **F46**.
    - `98`, `99`: Mê Cung Bàn Cờ → gắn ở **F43**.
- **Chấm đỏ (`I8`):** gắn chấm đỏ động `.cl-mission-dot` trên nút `Button_system_UIDaily` (`Nhiệm vụ`) tại Thành Chính trong `static/classic/main.js` (`v139`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới.

## 3w. F05 — Hộp Thư gốc (`mail_pb`, `TAB_Mail`, `TAB_GlobleValue[60,61]`) & tích hợp `I1`/`I8`/`I10`/`I12` (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_MAIL_LOAD_RESP` | `GET /api/original/mail` | Dọn thư quá hạn (`TAB_GlobleValue[61]=30` ngày), giới hạn `TAB_GlobleValue[60]=40` thư | Cấp 3 thư khởi đầu 1 lần (Q7), sắp xếp chưa đọc trước → mới nhất trước, trả `unreadCount` & `unclaimedCount` | `UIMail.lua`, `TAB_Mail`, `TAB_GlobleValue` |
| `MSG_MAIL_READ_REQ` | `POST /api/original/mail/{id}/read`, `/{id}/claim` | Thư tồn tại, thuộc người chơi, chưa quá hạn | Đánh dấu đã đọc; nếu có đính kèm chưa nhận thì trao qua `OriginalRewardService` (`I1`) | `mail_pb`, `UIMailReward.lua` |
| `MSG_MAIL_ALL_READ_REQ` | `POST /api/original/mail/claim-all` | Còn thư chưa đọc hoặc chưa nhận | Gộp & trao toàn bộ đính kèm qua `I1`; nếu trống trả `TAB_Describe[1099]` (*"Không có đính kèm để nhận"*) | `mail_pb`, `UIMail.lua` |
| `MSG_MAIL_DELETE_REQ` | `POST /api/original/mail/delete` | Chặn xóa thư còn thưởng chưa nhận (`TAB_Describe[849]` → HTTP 409) | Xóa 1/nhiều thư theo `mailIds` hoặc xóa toàn bộ thư đã đọc & đã nhận khi `mailIds` rỗng | `mail_pb`, `UIMail.lua` |
| API nội bộ `I12` | `OriginalMailService.sendSystemMail(playerId, mailId, items)` & `(playerId, configId, params, attachments)` | Áp dụng giới hạn `40` thư (Q8) | Tra cứu `TAB_Mail` (114 mẫu), tự dịch `TAB_Hero` cho tham số ID tướng, lưu hạn `30` ngày | `TAB_Mail`, `OriginalMailService` |

- **Tích hợp `I8` & `I10`:** gắn chấm đỏ `.cl-mail-dot` trên nút `Button_system_UIMail` (`Thư`) tại Thành Chính (`main.js`, `v140`) tự đồng bộ mỗi khi mở/đọc/nhận/xóa thư (`screens/misc.js`); `GuestCleanupService` xóa sạch `original_mail_messages` (đã xác nhận qua `OriginalMailApiIntegrationTest`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (giữ Q7, Q8).

## 3x. F06 — Phúc Lợi gốc (`UIWelfareTitleSign`, `TAB_SigninReward`, `TAB_HangupTime`, `TAB_VipPrivilege`, `ACTIVITY_GETCDK`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_ACTIVITY_GETSIGNIN` | `GET /api/original/signin` | Nạp 30 ngày & 7 mốc `sumReward` (`3,7,12,17,22,27,30`) từ `original-missions.json` (`TAB_SigninReward`) | Trả trạng thái đã nhận / nhận hôm nay theo `GameTime.today()` (`I7`), tự mở vòng mới sau khi hoàn tất đủ 30 ngày | `UIWelfareTitleSign.lua`, `TAB_SigninReward` |
| `MSG_ACTIVITY_SIGNIN` | `POST /api/original/signin/claim` | Chưa điểm danh hôm nay (`GameTime.today()` → lần 2 trả HTTP 409) | Phát quà ngày hiện tại qua `OriginalRewardService` (`I1`), cộng `+40` EXP VIP vào `WelfareState` (Q9), đồng bộ `WelfareState.loginDaysClaimed` cho nhiệm vụ `Type 81` (`I5`) | `TAB_SigninReward`, `OriginalShopExtrasService` |
| `MSG_ACTIVITY_SIGNIN_SUM` | `POST /api/original/signin/sum/{day}/claim` | `daysClaimed >= day`, mốc tồn tại trong 7 rương tích lũy, chưa nhận | Phát toàn bộ vật phẩm rương tích lũy qua `OriginalRewardService` (`I1`) và lưu `signin_sum_claimed_csv` | `TAB_SigninReward`, `OriginalShopExtrasService` |
| `MSG_HANGUP_ONLINE_*` | `GET /api/original/online`, `POST /api/original/online/{id}/claim` | Đủ thời gian online theo `TAB_HangupTime`, reset ngày theo `GameTime.today()` (`I7`) | Phát quà online qua `OriginalRewardService` (`I1`) | `TAB_HangupTime`, `OriginalShopExtrasService` |
| `MSG_RECHARGE_VIPGIFT_*` | `GET /api/original/vip`, `POST /api/original/vip/claim/{vipLevel}` | Đủ cấp VIP (`0..21`, cửa sổ hiển thị tối thiểu `0..10`), đủ Kim Cương theo `u_WeekGiftsCost` (VIP 0 = 0 KC) | Phát gói VIP 100% vật phẩm thật `TAB_Item` qua `OriginalRewardService` (`I1`) theo Q9/Q10 | `TAB_Vip`, `TAB_VipPrivilege`, `TAB_VipShow`, `OriginalVipService` |
| `MSG_ACTIVITY_GETCDK` | `POST /api/welfare/giftcode/redeem` | Mã tồn tại (`TANTHU2026`…), mỗi tài khoản dùng tối đa 1 lần (lần 2 → HTTP 409) | Cộng tài nguyên + EXP VIP vào `PlayerProfile` & `WelfareState` | `WelfareService` |

- **Tích hợp `I8` & `I10`:** gắn chấm đỏ `.cl-act-dot` trên 3 nút `Phúc Lợi` / `Quà Online` / `Quà VIP` tại thanh hoạt động Thành Chính (`main.js`, `v141`), đồng bộ qua sự kiện `hvbv:refresh-welfare-dot` (`screens/misc.js`); 3 cột điểm danh nằm trên `original_shop_extras_states` đã có trong `GuestCleanupService` (`I10`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (tái sử dụng **Q9** cho `+40` EXP VIP/lượt điểm danh không nạp và **Q10** cho vật phẩm gói VIP 0..21).

## 3y. F07 — Túi đồ gốc (`UIBag*.lua`, `UIBagHeroPiece`, `UIBagUse`, `UIBagSellEquip`, `item_pb`) & tách prototype `/api/inventory` (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSGID_ITEM_BAG_REQ` | `GET /api/original/bag` | Lọc vật phẩm gốc (`original_item_stacks` + `OriginalEquipmentInstance` chưa mặc), tách tab chuyên biệt (`7001/9001/10001/12001`) | Sắp xếp chuẩn `UIBag.lua` (rương dùng được / mảnh đủ ghép lên đầu), trả đầy đủ thông số trang bị (`star`, `icon`, `sellPrice`, `score`, `stats`) + `composableShardCount` / `openableChestCount` | `UIBag.lua`, `TAB_Item`, `OriginalBagService` |
| `MSGID_ITEM_USE_REQ` | `POST /api/original/bag/{itemId}/use?count=&choiceIndex=` | Đủ số lượng `1..100`, hộp tự chọn có `choiceIndex` hợp lệ | Mở rương ngẫu nhiên (`TAB_Drop`) hoặc hộp tự chọn (`giftItem`) qua `OriginalRewardService` (`I1`) | `UIBagUse.lua`, `TAB_Item`, `TAB_Drop` |
| `MSGID_ITEM_OPEN_BACKPACK_REQ` | `POST /api/original/bag/open-all` | Còn ít nhất 1 rương ngẫu nhiên `ItemType=3001` có `dropId > 0` | Mở toàn bộ rương `3001` (giới hạn 200/stack/lượt), trao thưởng gộp qua `OriginalRewardService` (`I1`) | `UIBag.lua:148-160` |
| `MSGID_ITEM_COMPOSE_REQ` / `MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_REQ` | `POST /api/original/bag/{itemId}/compose?times=`, `POST /api/original/bag/compose-all` | Đủ số mảnh theo sao (`15/20/30/50`), tối đa 20 tướng/lượt | Khấu trừ mảnh (`6001` cụ thể hoặc `6009` ngẫu nhiên) và tạo `OriginalHeroInstance` gốc (`I13`) | `UIBagHeroPiece.lua`, `TAB_Item` |
| `MSGID_ITEM_SINGLE_SELL_REQ` / `MSGID_ITEM_SELL_REQ` | `POST /api/original/bag/{itemId}/sell?count=`, `POST /api/original/bag/equipments/{id}/sell`, `POST /api/original/bag/equipments/sell-bulk?maxQuality=` | Chặn bán trang bị đang mặc (HTTP 409), `sellPrice > 0`, `1 <= maxQuality <= 5` | Xóa stack/trang bị chưa mặc và cộng Vàng (`8001`) đúng `TAB_Item.SellPrice` | `UIBagSellEquip.lua`, `TAB_Item` |

- **Tách prototype & `I8`:** `main.js` (`openBag`) bỏ hoàn toàn `includeInventory: true` (không gọi `/api/inventory`); `screens/bag.js` (`v142`) hiển thị chọn số lượng (`UIBagUse`), nút đáy `Mở Nhanh` / `Ghép Nhanh` / `Bán Nhanh`, nút `Bán` trong `UITipsEquip`, và chấm đỏ `I8` trên nút Túi thanh đáy + tab Mảnh/Đạo Cụ + từng ô mảnh đủ ghép.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới.

## 3z. F08 — Màn tướng (`UIMyHero`) & Đồ Giám (`UIHandbook`, `TAB_Biography`, `HERO_HANDBOOKREWARD`) + chuẩn hóa `heroItemCell`/`setOriginalStars` (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSGID_HERO_HANDBOOK_REQ` | `GET /api/original-heroes/codex` | 95 tướng chơi được (`playable=true`) đối chiếu `TAB_Biography_1.lua` (`original-hero-biographies.json`) | Trả trạng thái mở khóa/đã nhận, tiểu sử (`biography`), giới tính (`sex`), vũ khí (`weapon`), xuất thân (`born`) và phần thưởng chuẩn `u_Reward` (`10–50` KC theo sao) | `UIHandbook.lua`, `TAB_Biography_1.lua` |
| `MSGID_HERO_HANDBOOKREWARD_REQ` | `POST /api/original-heroes/codex/{originalHeroId}/claim` | Đã sở hữu tướng, chưa nhận trước đó (trùng trả HTTP 409) | Phát phần thưởng `TAB_Biography.u_Reward` qua `OriginalRewardService` (`I1`) và ghi nhận `originalCodexClaimedIds` | `UIHandbook.lua:441-457`, `UIHandbookStory.lua` |

- **Rà soát `UIMyHero` & chuẩn hóa UI (`v143`):**
  - `Button_soul` giữ đúng chức năng gốc **Phụ Linh / Đúc Hồn** (`UIEquipSoul`, chỉ hiện ở tab Trang bị khi tướng ≥10★); không còn nút Giải tán trên `UIMyHero` (đặt tại `UIResearch`).
  - Gắn chấm đỏ (`I8`) trên tab Thư Viện (`Button_item` trong `UIMyHeroBag`) và tab Tiểu sử (`Button_daily` trong `UIHandbook`) khi còn thưởng Đồ Giám chưa nhận.
  - Chuẩn hóa toàn bộ ô tướng & sao bằng `heroItemCell` (`ItemHero.csb`) / `setOriginalStars` ở 4 màn còn thiếu: Bày trận (`screens/line.js`), `UICallNew` (`screens/summon.js`, bỏ chuỗi `★` tự dựng), Tháp Cộng Hưởng (`screens/resonance.js`), và Điện Anh Linh (`screens/hero-upload.js`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (loại bỏ mức thưởng Đồ Giám tự đặt `200/100/50`, chuyển về 100% `TAB_Biography.u_Reward`).

## 3aa. F09 — Ấn Ký / Phù Văn (`UIEquipRune*`, `UIRuneRecast`, `UITipsRunes`, `UIMyHeroRune`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSGID_HERO_ATTACH_RUNE_REQ` / `DETTACH_RUNE` | `POST /api/original-heroes/loadout/{instanceId}/runes/{slotIndex}/equip` & `/unequip` | Ô mở khóa theo `TAB_Hero.u_Rune`, không trùng tướng khác | Gắn/gỡ `SigilInstance.equippedOriginalHeroInstanceId` + `equippedSlotIndex`; tự gỡ trong `unequipEverythingFromHero` (`I13`) | `UIMyHeroRune.lua`, `OriginalHeroLoadoutService` |
| `MSGID_ITEM_RUNE_RECAST_REQ` / `REPLACE` | `POST /api/sigils/{id}/reforge?lucky=...` & `/save-reforge` | Đủ Vàng & Mảnh Ấn Ký (`8028`, đồng bộ 2 chiều `I1`) | Roll bản xem trước `pendingReforge` + tăng `reforgePity/25`; `save-reforge` áp dụng thuộc tính & kỹ năng mới, xóa `pendingReforge` | `UIRuneRecast.lua`, `SigilService` |
| `MSGID_ITEM_COMPOSE_RUNE_REQ` | `POST /api/sigils/{id}/synthesize` & `/craft` | 1 chính + 2 phôi cùng loại cùng phẩm chưa mặc (`3→1`), đủ Vàng | Nâng phẩm + cập nhật `originalItemId` (`1401102..1401106`), ghi tiến độ nhiệm vụ `Type 22` (`I5`) | `UIEquipRune*.lua`, `SigilService` |
| `MSGID_ITEM_REFINE_REQ` | `POST /api/original-heroes/loadout/runes/{sigilId}/refine` | Ấn Ký Đỏ/Vàng, `refineLevel < 3`, trừ Đá Tinh Luyện `1056`/`1057` hoặc bù KC (Q23) | Tăng `refineLevel` (`+1..+3`), `+3` tăng bậc kỹ năng +1, cộng thẳng chỉ số ở `OriginalHeroStatCalculatorService` (`I2`) | `TAB_RuneRefine`, `OriginalHeroLoadoutService` |
| Phân giải Ấn Ký | `POST /api/sigils/{id}/decompose` | Bắt buộc chưa trang bị (đang mặc trả HTTP 409) | Xóa Ấn Ký, hoàn Mảnh Ấn Ký (`300 / 1.500 / 7.500 / 50.000`, đồng bộ `8028`) | `UITipsRunes.lua`, `SigilService` |

- **Cập nhật DTO & sửa lỗi FE toàn diện (`v146`):**
  - `SigilDto` trả thêm `originalItemId`, `refineLevel`, `canRefine`, `refineSummary` (kèm overload constructor giữ tương thích ngược); `SigilService.craftSigil`/`grantSelectedSigil` gán chuẩn `originalItemId`.
  - `screens/sigil.js`: `openHvbvRuneRecast` áp dụng ngay `res.sigil` vào state local để `Sau khi đúc`, bảo hiểm `N/25` và nút `Lưu` cập nhật tức thì + `refreshState({ force: true })` + ẩn 4 template ngoài khung; đồng bộ nhãn chi phí đúc (`3K/8K/20K Vàng • 30/80/200 TH`) khớp BE.
  - `screens/bag.js`: `openHvbvRuneTips` hỗ trợ nhận diện tướng gốc (`equippedOriginalHeroInstanceId`), tự `refreshState({ force: true })` nếu thiếu trong cache, hỗ trợ nút `Tinh Luyện` cho Ấn Ký Đỏ/Vàng, nối `onChange`/`onChanged` và ẩn toàn bộ template ngoài khung.
  - `screens/original-hero-tabs.js`: bấm ô Ấn Ký đang mặc trên `UIMyHero` mở thẳng `UITipsRunes`; sửa lỗi `Panel_top_rune` bị bỏ ngoài màn hình (`x=968`) trong `openOriginalRunePopup`, gắn chạm icon Ấn Ký mở `UITipsRunes`, sửa lỗi `++` Tốc Độ.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại Q23).

## 3ab. F10 — Thiên Phú (`TAB_Hero.u_Talent`, `TAB_LearnSkill`, `UIMyHeroGift`/`SkillUp`/`Skill`, Luật 40 & 45) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSGID_HERO_LEARN_SKILL_REQ` (`HERO_LEARN_SKILL`) | `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/equip` & `/unequip` | Ô hợp lệ theo `TAB_Hero.u_Talent` (`6★ / 11★ / 13★`), chip rảnh, không trùng `TalentCode` ở ô khác (HTTP 409) | Gắn/gỡ `TalentItemInstance.equippedOriginalHeroInstanceId` + `equippedSlotIndex`; tự gỡ trong `unequipEverythingFromHero` (`I13`), dọn sạch theo Guest (`I10`) | `UIMyHero.lua:3268-3360`, `UIMyHeroGift.lua`, `TAB_Hero.u_Talent` |
| `MSGID_HERO_LEARN_UP_REQ` (`HERO_LEARN_UP`) | `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/upgrade` | Có Thiên Phú tại ô, `grade < 4` (tối đa HTTP 409), đủ chip bậc I cùng loại + nguyên liệu `TAB_LearnSkill.u_NeedItem` (`Lv.1→2`: 3 chip + `10K` `8028`; `Lv.2→3`: 5 chip + `20K` `8028`; `Lv.3→4`: 10 chip + `100` Đá Tinh Luyện `1057`) | Tiêu hao chip phôi & vật liệu (đồng bộ 2 chiều `8028` / trừ stack `1057` qua `OriginalRewardService` `I1`), tăng `grade + 1`, cập nhật lực chiến (`I2`) & `CombatUnit` (`I3`) | `UIMyHeroSkillUp.lua`, `TAB_LearnSkill_1.lua`, `OriginalC10Catalog` |
| `MSGID_HERO_LEARN_FORGET_REQ` (`HERO_LEARN_FORGET`) | `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/forget` | Ô đang có Thiên Phú, đủ chi phí `TAB_LearnSkill.u_Cost` (`50` Kim Cương `8002`, có kiểm tra số dư cho cả chi phí stack khác) | Trừ `50` KC (`8002`), xóa bản thể Thiên Phú khỏi ô và hoàn trả `TAB_LearnSkill.u_Forget` (`1.250 / 11.000 / 32.250 / 84.000` Mảnh Ấn Ký `8028`) qua `OriginalRewardService` (`I1`) | `UIMyHeroSkillUp.lua`, `TAB_LearnSkill_1.lua`, `TAB_Describe[802]` |
| `UIRule` (Luật 40 & 45) & Hợp nhất kỹ năng (`I3`) | FE `openRuleModal` (`Button_gift_mark` & `Button_tips`); BE `StatCalculatorService.mergeTalentAndSigilSkills` | Luật 40 mục 5 & Luật 45 mục 2 | Hiển thị nguyên văn 6 điều `TAB_Rule[40]` (`TAB_Describe[1675]`) & 5 điều `TAB_Rule[45]` (`TAB_Describe[1818]`); cùng `TalentCode` giữa Thiên Phú và Ấn Ký chỉ lấy bậc cao nhất trong `CombatUnit` | `UIMyHero.lua:88,319`, `UIMyHeroSkill.lua`, `TAB_Rule[40,45]` |

- **Tích hợp & hoàn thiện (`v149` → `v150`):**
  - `OriginalHeroBaseProfile` đọc trực tiếp `TAB_Hero.u_Talent` từ `original-hero-source.json` (`86` tướng chơi được: `6★/11★/13★`, `11` tướng 1–3★: `[]`); `OriginalC10Catalog.LearnSkillDef` đọc đủ `needItems`, `forgetRefund`, `cost` (176 dòng); `TalentItemDto` & `TalentService` bổ sung `originalChipId` (`1000901..1000949`) khớp `ItemType=9001` (`I1`).
  - `screens/original-hero-popups.js` & `screens/original-hero-tabs.js` (`v150`): nối `openComicConfirmModal` (`await` trả `boolean`) cho nút `Quên Kỹ Năng`, chuẩn hóa `{ heading, lines }` cho `openRuleModal` Luật 40 & Luật 45, tăng tương phản chữ `#3f220a` trong `UIMyHeroGift`, và mở `UITipsSkill` khi chạm kỹ năng trong Đồ Giám `UIMyHeroSkill`.
  - Endpoint `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/unequip` và `/api/talents/**` giữ nguyên tương thích ngược cho Túi đồ & các bộ test cũ.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (100% số liệu theo `TAB_Hero.u_Talent`, `TAB_LearnSkill_1.lua` & `TAB_Rule` 40/45; 4 chip ngoài danh sách 44 chip `TAB_LearnSkill` dùng cùng bậc tiêu hao/hoàn trả chuẩn của bảng).

## 3ac. F11 — Bảo Khí (`TAB_Treasure*`, `UITipsTreasure`, `UITreasureWash`, `UITreasureMixChoose`, `UITreasureChange`) & Tầm Bảo (`UILucky`, Shop #7 `I9`, Reset 0h `I7`) (2026-12-19, Antigravity)
> Phần Bảo Khí ở mục này đã được thay bằng mục 3bk (Q43).

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSGID_HERO_ATTACH_TREASURE_REQ` | `POST /api/original-heroes/loadout/{instanceId}/relics/equip`, `/unequip`, `/quick-equip`, `/unequip-all` | Không trùng tướng khác, tự đổi món cùng ô | Gắn/gỡ `RelicInstance.equippedOriginalHeroInstanceId`; cộng chỉ số cơ bản + bộ 2/4 món + thuộc tính phụ trong `OriginalHeroStatCalculatorService` (`I2`); tự gỡ khi tiêu hao tướng (`I13`) | `UIMyHeroTreasureList.lua`, `OriginalHeroLoadoutService` |
| `MSGID_TREASURE_WASH_REQ` / `REPLACE` | `POST /api/original-heroes/loadout/relics/{id}/wash?highMode=&preview=`, `POST .../replace` | Đủ `50` KC (Thường) hoặc `200` KC (Cao Cấp) theo `TAB_TreasureRule.u_WashCost`; `replace` yêu cầu đã có `pendingSubStat` | `preview=true` lưu bản xem trước vào `pending_sub_stat_*` + tăng `wash_count` (không mất chỉ số cũ); `replace` áp dụng vào `sub_stat_*` | `UITreasureWash.lua`, `TAB_TreasureRandomAtt`, `TAB_TreasureRule` |
| `MSGID_TREASURE_SYNTHESIS_REQ` | `POST /api/original-heroes/loadout/relics/{id}/synthesize` | `stars < 4`, có ít nhất 2 phôi chưa mặc cùng bộ/ô/phẩm/sao, đủ Vàng (`50.000 × sao`) | Tiêu hao 2 phôi + Vàng, tăng `stars + 1` và cập nhật `originalConfigId` theo `TAB_Treasure` | `UITreasureMixChoose.lua`, `TAB_Treasure` |
| `MSGID_TREASURE_EXCHANGE_REQ` | `POST /api/original-heroes/loadout/relics/{id}/exchange?targetSet=` | Phẩm Truyền Thuyết/Hoàn Mỹ (`TAB_TreasureRule.ExchangeGrade=3`), `targetSet != currentSet`, đủ `100` KC (`u_Exchange`) | Đổi `setType` + `originalConfigId` sang bộ đích cùng ô & sao | `UITreasureChange.lua`, `TAB_Treasure` |
| `UIBagSellTreasure` | `POST /api/original-heroes/loadout/relics/{id}/sell` | Chặn bán khi đang mặc (HTTP 409) | Xóa `RelicInstance` và phát Vàng (`8001`) + Tinh Hoa Bảo Khí (`1059`) qua `OriginalRewardService` (`I1`) | `TAB_Treasure.u_Sell` |
| `TURNTABLE_*` / `UILucky` | `GET /api/original/lucky`, `POST /spin`, `/refresh`, `/milestone/{i}/claim`, `GET/POST /api/original/shop/7` | Vé `1004`/`1005` hoặc bù KC (Q17), cộng Điểm TB `8017`, reset 0h theo `OriginalLuckyState.resetDate` (`GameTime.today()`, `I7`) | Qua mốc 0h tự reset 2 vòng quay & mở làm mới miễn phí; `Button_shop` nối thẳng `UIShopCentre` Shop #7 (72 mặt hàng `TAB_Goods`, `I9`); dọn Guest xóa cả `relics` & `original_lucky_states` (`I10`) | `UILucky.lua`, `TAB_Turntable`, `TAB_Turnbox`, `TAB_Shop` #7 |

- **Cập nhật DTO & FE (`v151`):**
  - `RelicDto` & `RelicBriefDto`: bổ sung `equippedOriginalHeroInstanceId`, `originalConfigId`, `originalIconId`, `originalName`, `originalSetName`, `originalSlotName`, `baseStatText`, `subStat*`, `pendingSubStat*`, `washCount`; `GameStateService` truyền `OriginalC10Catalog` sang `RelicService.toDto` giúp tab Túi › Bảo Khí lọc đúng đồ đang mặc trên tướng gốc và hiển thị tên/icon chuẩn `TAB_Treasure`.
  - `screens/treasure.js` & `screens/misc.js`: bật nút `Button_shop` trên `UILucky` → mở `UIShopCentre('lucky')` (tab thứ 6 `Tầm Bảo` #7, tiền tệ `8017`), thêm chấm đỏ `I8` trên 2 tab Vòng Thường/Cao Cấp, đồng thời sửa lỗi dead-click ô hàng trong `UIShopCentre` (`hvu-clickable` + `pointer-events: auto`) và lỗi 404 icon `1600046`/`1600056`.
  - `screens/original-hero-popups.js` & `screens/bag.js`: nâng cấp `UITipsTreasure` hỗ trợ trọn bộ Tẩy Thường/Cao Cấp → Lưu Tẩy, Hợp Thành 3→1, Hoán Đổi Bộ, Phân Giải, Luật 74 (dùng chung cho cả Tướng & Túi đồ) và sửa đè chữ `"Chưa tẩy luyện"` / `"Lễ Trang"` trên `UIMyHeroTreasureList`.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại Q17 cho Tầm Bảo).

## 3ad. F12 — Giải Phóng 13★→23★ (`TAB_ElevateStar`, `HERO_STAR_SHAPE`, `UIMyHeroNextRasie`/`Up`/`Select`, Luật 105) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `HERO_STAR_LIBERATE` (trạng thái) | `GET /api/original-heroes/liberation/{instanceId}/next` | Bản thể thuộc người chơi, đối chiếu `TAB_ElevateStar` 13..23★ | Trả tiến độ 4 Hồn Hỏa, `nextStepPreview` (`getAwakenPreviewWithinCap(id, maxStars)` không bị ép cap 13★), `resonanceLevel` (loại trừ tướng đang ở `ResonanceSlot`, mốc tham chiếu `360/390` theo Q22) và danh sách Tư Thế | `UIMyHeroNextRasie.lua`, `OriginalHeroLiberationService` |
| `MSGID_HERO_UP_STAR_REQ` (`HERO_STAR_STEP`) | `POST /api/original-heroes/liberation/{instanceId}/next/step` | Tướng `13..16★` hoặc `18..21★`, đủ phôi/Búp Bê `1023` + Đá Tiến Bậc (`1001`) + Tinh Hoa (`1032`), chặn phôi khóa (`I13`) | Tái dùng `OriginalHeroAwakeningService.awakenWithinCap(id, fodderIds, fodderItemIds, maxStars)`: trừ nguyên liệu, tự gỡ phôi khỏi đội hình/Cộng Hưởng/trang bị/Ấn Ký/Thiên Phú/Bảo Khí (`I13`), thắp sáng Hồn Hỏa (+1★) | `UIMyHeroNextRasie.lua`, `TAB_ElevateStar`, `OriginalHeroAwakeningService` |
| `MSGID_HERO_STAR_LIBERATE_REQ` | `POST /api/original-heroes/liberation/{instanceId}/next/breakthrough` | Đủ 4/4 Hồn Hỏa (`17★` hoặc `22★`), `stars + 1 <= maxStars` | Đột phá lên `18★` Linh Nguyệt (trần cấp `360`, tự kích hoạt Tư Thế đầu tiên trong `u_Rune`) hoặc `23★` Thánh Nhật (trần cấp `390`, tự nâng cấp Tư Thế đang chọn lên bản `Linh Nhật`) | `UIMyHeroNextUp.lua`, `TAB_ElevateStar` |
| `MSGID_HERO_STAR_SHAPE_REQ` | `POST /api/original-heroes/liberation/{instanceId}/next/shape?shapeId=` | Đạt `≥ 18★`, `shapeId` thuộc `u_Rune` hợp lệ của sao hiện tại (`30111..30422`) | Lưu `OriginalHeroInstance.selectedLiberationShapeId`, trả `availableShapes` chuẩn `TAB_Skill_3.lua` (18 kỹ năng Vạn Giải / Quy Nhận / Thể Hoàn Hảo); cộng chỉ số & lực chiến Tư Thế trong `OriginalHeroStatCalculatorService` (`I2`) | `UIMyHeroNextSelect.lua`, `TAB_Skill_3.lua`, `OriginalHeroLiberationCatalog` |
| `UIRule` (Luật 105) | FE `openRuleModal` tại `[data-n="Panel_next_info"] [data-n="Button_rule"]` | — | Hiển thị nguyên văn 3 điều `TAB_Rule[105]` (*Giải Phóng Linh Hồn*, `TAB_Describe[4133..4135]`) | `UIMyHero.lua:117,324`, `TAB_Rule[105]` |

- **Sửa lỗi nền, FE & xuất CSB (`v152` → `v153`):**
  - Xuất bổ sung layout CSB gốc `UIMyHeroNextSelect.json` (+ 71 textures) và xây dựng `openNextStarShapePopup` (`screens/liberation-next.js`).
  - Sửa 5 tên trường sai trong `screens/liberation-next.js` (`breakthroughStoneCost`, `breakthroughStoneOwned`, `soulEssenceCost`, `soulEssenceOwned`, `inResonance`) từng làm nguyên liệu hiện `0/N`; sửa lỗi trùng tên `Button_rule` giữa Tab Bảo Khí và Tab Giải Phóng (`screens/original-hero-tabs.js`, đã nghiệm thu live `v153`).
  - `OriginalHeroAwakeningService.getAwakenPreviewWithinCap(instanceId, maxStarCap)` bỏ ép trần `13★` cho preview & mở trần tra `sacrifice` lên `23★`; `OriginalHeroCombatProfileService.maxLevel` hỗ trợ trần `360/390`; `OriginalHeroLiberationService.computeResonanceLevel` loại trừ tướng trong `ResonanceSlot` (`F20`).
  - `F12OriginalLiberationIntegrationTest`: kiểm chứng đủ 3 ca (`13★→23★ + I13 + I2 Tư Thế`, `ResonanceSlot exclusion + nextStepPreview`, và HTTP MockMvc `/next` + `/next/step` dùng Búp Bê `10031` + `/next/breakthrough` + `/next/shape`).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại Q22 về hiển thị mốc Cộng Hưởng tham chiếu `360/390` `TAB_GlobleValue[10386,10387]`).

## 3ae. F13 — Tháp (Tháp Vô Tận / 5 Tháp Hệ / Cung Hades + `UITowerPurShop` Shop #21/#22 + `UITowerMessage` + BXH riêng `I11`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `TOWER_CHALLENGE` / `FASTCHALLENGE` / `STAGE_CLEAR` | `GET/POST /api/original/tower/**` | Đội hình gốc hợp lệ, miễn phí `2/ngày` + mua `3/ngày` (`20/30/30/40/40/50` KC), mốc `TAB_StageClear` Type 2 | Trả thưởng qua `OriginalRewardService` (`I1`), ghi replay `TOWER` (`I14`), đếm nhiệm vụ `TYPE_TOWER=5` (`I5`), popup CSB `UITowerMessage` + `UIRule` Luật 1 | `UITower.lua`, `UITowerMessage.lua`, `OriginalPveService` |
| `RACETOWER_INFO` / `CHALLENGE` / `STAGE_CLEAR` / `RANK` | `GET/POST /api/original/race-towers/**`, `GET /api/original/race-towers/{raceType}/rank`, `GET /api/ranks/RACE_TOWER_{2..6}` | `OpenLv = 140` (mở 7 ngày theo Q12, hiển thị lịch gốc `TAB_RaceTowerOpen`), chỉ dùng tướng đúng hệ hoặc Hỗn Loạn (`I4`), tối đa `15` tầng thắng/ngày (`I7`) | Trao `FirstDrop` & `TAB_StageClear` Type `12..16` (`I1`), ghi replay `TOWER` (`I14`), đếm nhiệm vụ `TYPE_TOWER=5` (`I5`), BXH riêng từng phe (`I11`), `UITowerMessage` + `UIRule` Luật 101 & 103 | `UITowerRace.lua`, `UITowerRaceRank.lua`, `OriginalRaceTowerService`, `RankService` |
| `TOWER_PURGATORY_*` | `GET/POST /api/original/purgatory/**`, `GET /api/original/purgatory/rank`, `GET /api/ranks/PURGATORY` | Mở khi Tháp Vô Tận `≥ 400` tầng; **Luật 54 #3** chỉ cho càn quét khi tầng cao nhất đạt `3★` (`409` nếu `< 3★`); mốc Vương Giả `≥ 375★` | Trả thêm `incompleteLayers` cho `UITowerPurStar`, ghi replay `TOWER` (`I14`), đếm nhiệm vụ `TYPE_TOWER=5` (`I5`), BXH `PURGATORY` theo tầng & tổng sao (`I11`), `UIRule` Luật 54/55/68 | `UITowerPurgatory.lua`, `UITowerPurTarget.lua`, `OriginalPveService` |
| `UITowerPurShop` (`TAB_Shop`/`TAB_Goods` #21 & #22) | `GET /api/original/shop/21`, `GET /api/original/shop/22`, `POST /api/original/shop/{21\|22}/buy/{goodsId}` | Kiểm tra `BuyStarMin` trên tổng sao Cung Hades (`409` nếu chưa đủ sao); kiểm tra hạn mua ngày (Shop #22, `LimitType=1`) & trọn đời (Shop #21, `LimitType=0`) | `OriginalShopExtrasService` bảo toàn lượt đã mua trọn đời của Shop #21 qua mốc reset 0h (`I7`) và reset riêng Shop #22 hàng ngày; FE `openPurShopModal()` trên CSB `UITowerPurShop.json` | `UITowerPurShop.lua`, `TAB_Goods_1.lua`, `OriginalShopExtrasService` |

- **Kiểm chứng (`v156`):** `F13OriginalTowerIntegrationTest` (`3/3 PASS`) + toàn bộ `mvn -B -o test` xanh **`314/314`** (`0` fail, `0` error, `2` skipped); dọn Guest (`I10`) xóa sạch `original_pve_states` & `original_race_tower_states`; live browser check (`v156`) xác nhận `UITowerChoice`, `UITower`, `UITowerMessage`, `UITowerRace`, `UIRule` (Luật 1/101/103) và `GET /api/ranks/RACE_TOWER_2` (HTTP `200`, `0` console errors, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` chồng chữ).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại Q12 cho lịch mở tự do 7 ngày của Tháp Hệ khi đạt cấp 140).

## 3af. F14 — Phó Bản Ngày (`UIAdventureDaily`, `TAB_Instance`, Luật 5, Càn quét theo độ khó & Chấm đỏ `I8`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MSG_INSTANCE_GETINFO_REQ` | `GET /api/original/instances` | Reset 0h `I7` theo `GameTime.today()` | Trả 6 loại × 9 độ khó (`TAB_Instance`), `freeLeft` (`TAB_Vip 10031 = 2`), `buyLeft` (`TAB_Vip 10032`), `nextCost` (`TAB_PurchaseTimes`), bảo toàn `maxDifficulty` qua ngày mới | `UIAdventureDaily.lua`, `OriginalPveService` |
| `MSG_INSTANCE_CHALLENGE_REQ` | `POST /api/original/instances/{type}/challenge/{difficulty}` | `difficulty <= maxDifficulty + 1`, còn lượt miễn phí hoặc mua | Mở `UILine` trước trận, chỉ trừ lượt khi thắng (thua không mất lượt), trao `ResDrop` qua `OriginalRewardService` (`I1`), ghi nhiệm vụ `TYPE_DAILY_INSTANCE=10` & `TYPE_GOLD_INSTANCE=82` (`I5`) | `UIAdventureDaily.lua`, `OriginalPveService` |
| `MSG_INSTANCE_AUTOCHALLENGE_REQ` | `POST /api/original/instances/{type}/sweep?all=&difficulty=` | `difficulty <= maxDifficulty` (HTTP `409` nếu chưa vượt); xác nhận `openComicConfirmModal` khi dùng lượt mua KC hoặc Quét nhanh `all=true` | Hỗ trợ càn quét đúng độ khó đã chọn (`difficulty`) hoặc quét nhanh toàn bộ lượt miễn phí các PB đã qua (`all=true`), ghi `I5`, đồng bộ chấm đỏ `I8` (`hvbv:refresh-adventure-dot` & `hvbv:refresh-mission-dot`) | `UIAdventureDaily.lua`, `OriginalPveService`, `screens/adventure.js` |
| `UIRule` (Luật 5) & Chấm đỏ `I8` | FE `openRuleModal` (`Button_tips`) + `.cl-adv-dot` (`main.js`) + `.adv-tab-dot` (`adventure.js`) | — | Hiển thị `TAB_Rule[5]` (`TAB_Describe[782]`), huy hiệu `Image_forward` ("Đề xuất") theo lực chiến, chấm đỏ số lượt trên 6 tab PB + tab Săn Boss và nút `Mạo Hiểm` | `UIAdventureDaily.lua`, `TAB_Rule[5]` |

- **Kiểm chứng (`v157`):** `F14OriginalDailyInstanceIntegrationTest` (`1/1 PASS`) + toàn bộ `mvn -B -o test` xanh **`315/315`** (`0` fail, `0` error, `2` skipped); kiểm thử live trên `http://localhost:8080/` (`final_step_18.png`) đạt `0` console errors, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` chồng chữ.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới.

## 3ag. F15 — Đấu Trường (`UIArena*`, `TAB_QualifyingReward`, `TAB_Thumbsup`, `TAB_Mail[19,20]`, `RANKDEF=6`, Luật 17) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `ARENA_INIT` / `ARENA_RANK_LIST` / `TARGET` / `LOOK` | `GET /api/original/arena`, `POST /refresh`, `GET /rivals/{key}` | Reset ngày 0h & mùa tuần (`I7`); tổng kết thưởng chưa nhận qua Thư (`I12`) | Trả hạng, điểm, 4 đối thủ (người chơi thật + bot), 7 rương mùa, 12 mốc thưởng ngày/mùa, BXH Top 50, đội phòng thủ; qua ngày mới gửi `TAB_Mail[19]` nếu thưởng ngày trước chưa nhận; qua mùa mới gửi `TAB_Mail[20]` nếu thưởng mùa trước chưa nhận & đặt điểm về `max(1000, floor(score * 0.70))` (Luật 17) | `UIArena.lua`, `TAB_QualifyingReward`, `TAB_Mail[19,20]`, `OriginalArenaService` |
| `ARENA_CHALLENGE` / `LOG` | `POST /api/original/arena/challenge/{key}?skip=` | Đội hình hợp lệ, tiêu hao lượt miễn phí (`3/ngày`) hoặc Vé `1007`; bỏ qua mở sau 10 trận | Chạy trận thật `CombatEngineService` (`I3`), trao thưởng `TAB_Drop` + Danh Vọng `8009` (`I1`), ghi nhiệm vụ `I5`, ghi video `ARENA` phát lại (`I14`), đồng bộ BXH `GET /api/ranks/ARENA` (`I11`) | `UIArena.lua`, `OriginalArenaService`, `RankService` |
| `LINEUP_SAVE` (`RANKDEF=6`) | `PUT /api/original/arena/defense` | Ít nhất 1 tướng gốc thuộc sở hữu (`409` nếu rỗng), không ghi đè đội Ra Trận (`LEVEL=1`) | Lưu `OriginalArenaState` đồng bộ hai chiều với `OriginalModeLineup` (`lineupType=6`, `I4`); tự sạch khi tướng bị tiêu hao/gỡ đội hình (`I13`) | `UIArena.lua`, `lineup_pb`, `OriginalArenaService` |
| `SHOP_SIMPLE_BUY` (`1007`) / `ARENA_PRAISE` / `REWARD` | `POST /tickets/buy?count=1..99`, `POST /praise/{key}`, `POST /season-chests/{i}/claim`, `POST /daily-reward/claim`, `POST /season-reward/claim`, `GET/POST /api/original/shop/5` | Mua `1..99` vé (`15` KC/vé), Tán Dương `10/ngày` không trùng (`409`), chặn nhận lặp (`409`), Tiệm Đấu Trường #5 dùng `8009` (`I9`) | Trao thưởng qua `OriginalRewardService` (`I1`); FE `openShopBuyModal` mua `1..99` vé, `openRewardModal` khi nhận thưởng, `UIRule` Luật 17 (`TAB_Describe[1127]`), chấm đỏ `I8` trên tab & Thành Chính | `UIArenaBuy.lua`, `TAB_Thumbsup`, `TAB_SimpleShop[1007]`, `screens/arena.js` |

- **Kiểm chứng (`v159`):** `F15OriginalArenaIntegrationTest` + `OriginalArenaApiIntegrationTest` (`3/3 PASS`: `I1/I3/I4/I5/I7/I9/I10/I11/I12/I13/I14` & Luật 17) + toàn bộ `mvn -B clean test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới.

## 3ah. F16 — Thám Hiểm / Phái Cử (`UIRisks`, `UIRisksDispatch`, Luật 14 #6 `RiskValueLimit` & `I13`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `ADVENTURE_LIST` / `RENOVAT` | `GET /api/original/risks`, `POST /api/original/risks/refresh` | Reset 0h `I7` (giữ nhiệm vụ đang phái/đã xong), `2` lượt miễn phí → Vé `1006` → `30` KC; cảnh báo Tím+ trên FE (`UISureAgain`) | Sinh bảng 6 nhiệm vụ từ `TAB_AdventureType[3]` & `TAB_AdventureMission`, hồi sàn `8003` (Q16), trả `riskValueMax` theo `TAB_RoleExp.RiskValueLimit` | `UIRisks.lua`, `OriginalRisksService` |
| `ADVENTURE_START` | `POST /api/original/risks/{slotId}/dispatch` | Đủ số lượng, sao, hệ (Hỗn Loạn `7` bù 1-1), không trùng tướng đang bận (`409`), đủ Điểm Lịch Luyện `8003` (`I1`) | Trừ `8003`, chuyển `IN_PROGRESS`; khi tướng bị tiêu hao/điều trả, `OriginalHeroLoadoutService.unequipEverythingFromHero` gọi `OriginalRisksService.releaseHeroFromMissions` gỡ sạch ID mồ côi (`I13`) | `UIRisksDispatch.lua`, `OriginalRisksService`, `OriginalHeroLoadoutService` |
| `ADVENTURE_SPEEDUP` / `AWARD` | `POST /speed-up`, `POST /claim`, `POST /claim-all` | Phí tăng tốc động `u_SpeedUp` (`0/20/30/40/50` KC), chặn nhận khi chưa hoàn thành (`409`) | Trao thưởng `TAB_Drop` qua `OriginalRewardService` (`I1`), đếm nhiệm vụ `TYPE_RISKS=9` & `TYPE_RISKS_ORANGE=24` (`I5`), dọn Guest xóa `original_risks_states` (`I10`) | `UIRisks.lua`, `OriginalRisksService` |
| Luật 14 mục 6 (`RiskValueLimit`) | `OriginalCampaignService.claimHangup()` | Điểm `8003` tích lũy từ treo máy offline không vượt `TAB_RoleExp.RiskValueLimit` (`6.000..22.000`) | `clampHangupAdventurePoint` chặn phần `8003` vượt trần khi nhận treo máy offline; FE gắn chấm đỏ `.cl-risks-dot` (`main.js`) + tab `Phái Cử` (`adventure.js`) và sửa `message` → `desc` cho cả 3 hộp `UISureAgain` | `TAB_Rule[14]`, `TAB_RoleExp`, `OriginalCampaignService`, `screens/risks.js` |

- **Kiểm chứng (`v160`):** `F16OriginalRisksIntegrationTest` (`2/2 PASS`) + toàn bộ `mvn -B -o test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); live browser check (`v160`, `final_step_24.png`) xác nhận `.cl-risks-dot`, `UIRisks`, `Panel_privilege_tips`, `UIRule` Luật 14, `UIRisksDispatch` & `UISureAgain` đạt `0` console errors, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại Q16 cho tỉ lệ thời lượng 1 giờ = 1 phút và sàn `8003` ngày).

## 3ai. F17 — Săn Boss / Tấn Công Thứ Nguyên (`TAB_BossLevel`, `TAB_BossLevelReward`, `TAB_Shop[23]`, `TAB_Mail[26]`, `DIMAENSIONAL=10`, Luật 33) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `BOSS_INFO` (Tấn Công Thứ Nguyên) | `GET /api/original/boss` | Reset 0h `I7`; nếu ngày trước có đánh Boss (`dailyDamage > 0`) → tổng kết hạng ngày qua Thư `TAB_Mail[26]` (`I12`) | Trả bậc Boss Kurumi (`56001..56006`), `2` lượt miễn phí + `2` lượt mua (`100/200` KC), `dailyDamage`, `bestDamage`, thưởng mỗi lượt (`30010`) và 11 mốc `TAB_BossLevelReward` | `TAB_BossLevel`, `TAB_BossLevelReward`, `TAB_Mail[26]`, `OriginalBossService` |
| `BOSS_CHALLENGE` / `PLAY_BACK` | `POST /api/original/boss/challenge`, `GET /api/original/videos?tab=BOSS`, `GET /api/original/videos/{id}/replay` | Đội hình `DIMAENSIONAL=10` (`I4`, fallback `LEVEL=1`; trống trả 400 `"Chưa bày trận"`), còn lượt | Đánh thật qua `OriginalMonsterBattleService.fightForLineupType(..., 10)` (`I3`), trao `EveryReward` (`8037` + Vàng, `I1`), ghi video phát lại `BOSS` (`I14`) | `TAB_BossLevel`, `lineup_pb`, `OriginalBossService`, `OriginalVideoService` |
| `BOSS_BUY_COUNT` / `BOSS_GET_REWARD` | `POST /api/original/boss/buy`, `POST /api/original/boss/milestones/{threshold}/claim` | Giới hạn mua `2/ngày` (`100/200` KC `TAB_PurchaseTimes[12]`); mốc sát thương đã đạt & chưa nhận (`409` nếu lặp) | Trao thưởng qua `OriginalRewardService` (`I1`); FE xác nhận mua lượt KC (`openComicConfirmModal`) & hiển thị `openRewardModal` khi nhận mốc | `TAB_PurchaseTimes[12]`, `TAB_BossLevelReward`, `screens/adventure.js` |
| `RANKING_INFO` (`BOSS`) & `TAB_Shop[23]` | `GET /api/original/boss/rank`, `GET /api/ranks/BOSS`, `GET/POST /api/original/shop/23` | BXH theo `dailyDamage` → `bestDamage` → lực chiến (`I11`); 7 mặt hàng Shop #23 tiêu hao `8037` Điểm Tấn Công (`I9`) | `RankService.buildBossBoard` phục vụ `UIRankDetail('BOSS')`; FE gắn 3 nút `🏆 BXH Boss`, `🎬 Video`, `🛒 Tiệm TC` (tab thứ 7 `Tấn Công` trong `UIShopCentre`) & `UIRule` Luật 33 (`TAB_Describe[1546]`) | `TAB_Shop[23]`, `TAB_Goods[230101..230701]`, `TAB_Rule[33]`, `RankService`, `screens/misc.js` |

- **Kiểm chứng (`v161`):** `F17OriginalBossIntegrationTest` + `OriginalBossApiIntegrationTest` + `RankApiIntegrationTest` (**5/5 PASS**: `I1/I3/I4/I7/I9/I10/I11/I12/I14`) + toàn bộ `mvn -B test` xanh **`319/319`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (dùng lại quy ước C2 cho 11 mốc sát thương đơn người chơi `2.000..230.000` và mở tự do không khóa khung giờ).

## 3aj. F19 — Nghiên Cứu + Xuyên Không (`UIResearch`, `UIBackOff`, `TAB_Return` 7★–23★, `TAB_Exchange` 10★–23★, Luật 22/23/29/30/31 & chặn hoàn ảo Cộng Hưởng) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `HERO_UP_STAR` / `HERO_RESOLVE` | `GET /api/original-hero-progression/awakening/{id}`, `POST /awaken`, `POST /batch-dismantle-preview`, `POST /batch-dismantle` | Chặn tướng khóa (`409`), `>=7★` (`409`), đang chờ Triệu Hồi Hệ (`409`), đang ra trận; khôi phục cấp/đột phá gốc khỏi `ResonanceSlot` trước khi hoàn tài nguyên | Hoàn Vàng/EXP/Đá Đột Phá + Mảnh Linh Hồn `8015` (`I1`), gỡ sạch trang bị/Ấn/Bảo Khí/Cộng Hưởng/Phái Cử (`I13`), ghi nhiệm vụ `TYPE_DISMANTLE_HERO=25` (`I5`) | `UIResearch.lua`, `OriginalHeroAwakeningService` |
| `HERO_BEREBORN_PREVIEW` / `HERO_BEREBORN` (Tab 1 `7★–9★`) | `GET /api/original/backoff/return-preview/{id}`, `POST /api/original/backoff/return` | Yêu cầu `7★..9★`, không khóa, không đang giữ ở `pendingProphetInstanceId` (`409`), đủ `1021` Sách Xuyên Không (`5` quyển) | `unloadFromLineups` khôi phục `savedBaseLevel`/`savedBaseBreakthrough` từ `ResonanceSlot` trước `computeInvestedBetween` (không hoàn ảo tài nguyên Cộng Hưởng), xóa `OriginalModeLineup` / `ResonanceSlot` / `OriginalHeroExpansionState` (`I13`), trả bản thể `5★` + phôi theo `TAB_Return_1.lua` (`102` dòng đủ hệ `1..5` & Hỗn Loạn `7`) | `UIBackOff.lua`, `TAB_Return_1.lua`, `OriginalHeroBackOffService` |
| `HERO_CHANGE` (Tab 2 `10★–23★`) | `POST /api/original/backoff/convert` | Nguồn `10★..23★` cùng hệ đích (`!=` mã tướng), không khóa, không `pendingProphetInstanceId` (`409`), đủ bản thể `5★` & sách `1021` theo `TAB_Exchange_1.lua` (`10★..23★`, mốc `19★..23★` = `17` bản thể / `60` sách) | `unloadFromLineups` cho từng phôi `5★` trước khi tính hoàn tài nguyên (ngăn hoàn ảo Cộng Hưởng & dòng mồ côi `ResonanceSlot`/`OriginalModeLineup`/`OriginalHeroExpansionState`, `I13`), chuyển trọn sao/cấp/đột phá/đồ sang tướng đích | `UIBackOff.lua`, `TAB_Exchange_1.lua`, `OriginalHeroBackOffService` |
| `HERO_BEREBORN` (Tab 3 Cao Cấp `10★–23★ → 9★`, Luật 31) | `GET /api/original/backoff/return-preview/{id}`, `POST /api/original/backoff/return` | Nguồn `10★..23★`, không khóa, đủ sách `1021` theo `TAB_Return_1.lua` (`10..60` quyển) | Tính hoàn theo cấp/đột phá gốc (không hoàn ảo Cộng Hưởng), hạ về `9★`, xóa `liberationFireMask=0` & `selectedLiberationShapeId=null`, và **theo Luật 31 #3** tự động gỡ Thiên Phú ô `>=1` (`11★`/`13★`) về túi (`TalentItemRepository`), giữ nguyên ô `0` (`6★`) | `UIBackOff.lua`, `TAB_Rule[31]`, `OriginalHeroBackOffService` |
| `UIRule` Luật 22 / 23 / 29 / 30 / 31 | FE `screens/research.js` (`openRuleModal`) | Sửa lỗi P0 trắng thân popup do truyền `{ heading, body }` thay vì `{ heading, lines }` trên cả 6 nút `?` | Hiển thị đủ nguyên văn APK 5 bộ luật (`TAB_Describe[1529,1530,1537,1538,1539]`), cập nhật `getExchangeRule` cho `19★..23★`, phát sự kiện đồng bộ chấm đỏ nhiệm vụ & Phái Cử | `screens/research.js`, `core/confirm.js` |

- **Kiểm chứng (`v164`):** `F19OriginalResearchAndBackOffIntegrationTest` + `OriginalHeroBackOffAndHighCallIntegrationTest` + `OriginalHeroAwakeningServiceTest` (**13/13 PASS**) + toàn bộ `mvn -B test` xanh **`322/322`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi, `0` out-of-sync).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` bảng `TAB_Return_1.lua` & `TAB_Exchange_1.lua` nguyên bản APK).

## 3aj. F18 — Đúc trang bị: ghép / ghép nhanh xem trước / nung chảy / lịch sử (`UIEquip*`, `TAB_EquipComp`, Luật 75/77/79) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `ITEM_COMPOSE_EQUIPMENT` | `GET /api/original-heroes/loadout/equipment/recipes`, `POST /api/original-heroes/loadout/equipment/synthesize` | 64 công thức `TAB_EquipComp`, đủ phôi rảnh (bảo vệ đồ đang mặc), đủ Vàng (`8001`) | Khấu trừ phôi & Vàng, tạo trang bị bậc cao, tăng tiến độ nhiệm vụ `TYPE_CRAFT_EQUIP=21` (`I5`) và ghi log `COMPOSE` vào `original_equip_compose_logs` | `UIEquip.lua`, `TAB_EquipComp`, `OriginalHeroLoadoutService` |
| `ITEM_AUTO_COMPOSE_PRE` / `ITEM_AUTO_COMPOSE` | `GET /api/original-heroes/loadout/equipment/synthesize-all/preview?itemType=0`, `POST /api/original-heroes/loadout/equipment/synthesize-all?itemType=0` | `preview` mô phỏng ghép nhanh liên tầng nhiều bậc không sửa DB/Vàng; `synthesize-all` thực thi khớp chi phí & thành phẩm | Hiển thị popup CSB gốc `UIEquipSynthesizes.json` (`title_4.png`, ẩn `Panel_line`), thực thi ghép nhanh, ghi log `AUTO_COMPOSE` & `TYPE_CRAFT_EQUIP=21` (`I5`) | `UIEquipSynthesizes.lua`, `OriginalHeroLoadoutService`, `screens/forge.js` |
| `ITEM_SMELT` | `POST /api/original-heroes/loadout/equipment/smelt?maxQuality=2` | Chỉ nung trang bị rảnh `quality <= maxQuality` (bảo vệ tuyệt đối đồ đang mặc) | Trao Vàng (`8001`) + Điểm Đúc (`8021`) qua `OriginalRewardService.grant(...)` (`I1`), ghi log `SMELT`, hiển thị `UIEquipSmelReward` | `UIEquipSmelReward.lua`, `OriginalHeroLoadoutService` |
| `ITEM_COMPOSE_LOG` | `GET /api/original-heroes/loadout/equipment/compose-log` | Tải 50 bản ghi mới nhất từ bảng `original_equip_compose_logs`; xóa sạch khi dọn Guest (`I10`) | Hiển thị popup CSB gốc `UIEquipRecord.json` (`title_23.png`, thời gian + loại thao tác + Vàng + vật phẩm); FE gắn thêm nút `?` mở `UIRule` Luật 75, 77, 79 | `UIEquipRecord.lua`, `OriginalEquipComposeLog`, `GuestCleanupService` |

- **Bản vá chống lệch cache ES module (`v163` → `v165`):** `ClassicClientConfig` chuyển `Cache-Control` của `/classic/v*/**` sang `no-store, must-revalidate` (cùng `CDN-Cache-Control: no-store`); `templates/index.html` tự nạp lại toàn bộ cây ES module qua tiền tố động `/classic/v<ver>_<ts>/main.js` khi phát hiện lỗi export hoặc `?_r=`.
- **Kiểm chứng (`v165`):** `F18OriginalEquipForgeIntegrationTest` (**1/1 PASS**), 57/57 ES modules không lỗi cú pháp & import/export, live browser (`http://localhost:8080/?_r=check165`, `final_step_28.png`) đạt `0` console errors, `0` page errors, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới.

## 3ak. F21 — Điện Anh Linh (`UIHeroUpload*`, `TAB_HeroSoul`, `TAB_HeroSoulReward`, công thức ô `GV[10468..10471]` + `TAB_Vip[60007]`, `peakScore` & Luật 118) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `HEROSAVE_GETINFO` | `GET /api/original/hero-upload` | Công thức sức chứa chuẩn APK: `2 (GV[10470]) + floor(max(0, Lv - 110) / 5) + TAB_Vip[60007]` (`0/1/3/5/8/10`) qua `OriginalVipService`; tính `peakScore` (`maxsouce`) & `hasRedDot` (`I8`) | Trả danh sách Anh Linh đang lưu, ứng viên `5★` tư chất `>= 16` không gồm Hỗn Loạn, số Búp Bê `10021..10025` trong túi, quà ngày và 17 mốc thành tựu | `UIHeroUpload.lua`, `TAB_GlobleValue`, `TAB_Vip`, `OriginalHeroUploadService` |
| `HEROSAVE_UPLOAD` | `POST /api/original/hero-upload/upload` | Đúng `5★`, tư chất `>= 16` (hoặc trong `TAB_HeroSoul`), **chặn Hỗn Loạn (`race=7`, `409`)**, chặn khóa / `pendingProphetInstanceId` / đang ra trận ở `formation_slots` hoặc `original_mode_lineups` (`I13`), giữ lại ít nhất 1 tướng | Khôi phục cấp/đột phá gốc từ `ResonanceSlot` trước khi xóa slot (ngăn hoàn ảo Cộng Hưởng, không CD), hoàn 100% tài nguyên đầu tư + Búp Bê 5★ phe (`10021..10025`, `I1`), gỡ toàn bộ trang bị/Phái Cử/Kế Thừa/expansion (`I13`), cập nhật `peak_score` | `UIHeroUploadSelect.lua`, `UIHeroUploadConfirm.lua`, `TAB_HeroSoul`, `OriginalHeroUploadService` |
| `HEROSAVE_TOBEBORN` | `POST /api/original/hero-upload/reborn/{index}` | Đủ `u_RebornCost` (`30` KC); hỗ trợ tùy chọn `useSameRaceDoll=true` (trừ `1 × 10020+race`) hoặc `fodderHeroInstanceId` (`5★` cùng phe, kèm dọn `I13` & hoàn tài nguyên) | Hồi sinh Anh Linh về đội hình (`5★` Lv.1), giữ nguyên `peak_score` cho Thành Tựu | `UIHeroUploadFall.lua`, `TAB_Rule[118]`, `OriginalHeroUploadService` |
| `HEROSAVE_REWARD` / `ACHIEVEREWARD` | `POST /daily-gift`, `POST /achievement/{tierId}` | Quà ngày reset 0h (`I7`) theo điểm hiện tại; 17 mốc thành tựu xét theo `peak_score` (`maxsouce`), chặn nhận lặp (`409`) | Trao thưởng `TAB_Drop` (`58001..58017`) qua `OriginalRewardService` (`I1`); FE hiển thị `openRewardModal`, `UIRule` Luật 118 (`TAB_Describe[4804..4807]`) & chấm đỏ Thành Chính `.cl-hero-upload-dot` (`I8`) | `UIHeroUploadAchivement.lua`, `TAB_HeroSoulReward`, `screens/hero-upload.js` |

- **Kiểm chứng (`v167`):** `F21OriginalHeroUploadIntegrationTest` + `OriginalHeroUploadServiceTest` + `F19OriginalResearchAndBackOffIntegrationTest` (**8/8 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi, `0` out-of-sync).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (đã gỡ bỏ QUY ƯỚC cũ `baseSlots=10 VIP0`, thay bằng công thức chuẩn APK `GV[10468..10471] + TAB_Vip[60007]`).

## 3al. F22 — Thần Khí (`UIMagic`, `UIMagicWish`, `UIMagicWishFight`, `UIMagicSmelt`, `TAB_ArtifactReopen`, `TAB_ArtifactBlessing`, `TAB_ArtifactSmelt`, `TAB_AinGrandeLevel`, Luật 6/116/117) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `ARTIFACT_REOPEN` / `BLESSING` | `GET /api/original/artifacts/wish`, `POST /reopen`, `POST /blessing` | Lv.90+, Giải Phong Ấn lần đầu mới được Chúc Phúc & `blessingLv < BlessingMax` (Luật 116 #4), tiêu `1193` (Thủy Tinh Hồng Ngọc) & `1192` (Thạch Anh Thủy Tinh) + `8001` Vàng | Lưu bền vững trên cột `wish_json` của `original_artifact_states` (dọn sạch `I10`); cộng HP (`2`) & Công (`3`) của Chúc Phúc vào `computeTeamAttrMap` (`I2`) | `UIMagicWish.lua`, `TAB_ArtifactReopen`, `TAB_ArtifactBlessing`, `OriginalArtifactService` |
| `I3` Chiến đấu Thần Khí | `CombatEngineService.executeArtifactSkill` + `OriginalArtifactService.getEquippedCombatSpec` | 5 Thần Khí gốc (`ORIG_ART_1..5`) kích hoạt hiệp 3, 6, 9, 12, 15 | Cộng hệ số sát thương **Tinh Luyện** (Luật 6 #4), cộng **`AttGet` % Công của anh hùng có lực chiến thấp nhất trong đội ra trận** từ Chúc Phúc (Luật 116 #2), và xác suất **15%→100% đánh thêm +1 mục tiêu** từ Giải Phong Ấn (Luật 116 #3) | `TAB_Rule[6,116]`, `CombatEngineService` |
| `ARTIFACT_SMELT` | `POST /api/original/artifacts/smelt?itemId=&count=` | 10 công thức `TAB_ArtifactSmelt` (`1055, 1523..1580`), kiểm tra tồn kho | Tiêu nguyên liệu và trao `30×` Huyễn Hồn Thần (`1054`) mỗi viên qua `OriginalRewardService` (`I1`) | `UIMagicSmelt.lua`, `TAB_ArtifactSmelt`, `OriginalArtifactService` |
| `AINGRADE_*` (Ain Grande) | `GET /api/original/artifacts/aincrad`, `POST /aincrad/challenge`, `POST /aincrad/box/{boxIndex}` | Lv.90+, đội hình ra trận `>= 5` tướng (`409` nếu thiếu), thắng và sống sót cuối trận `>= 5` tướng mới tính vượt ải (Luật 117 #2) | 100 tầng × 10 ải (`TAB_AinGrandeLevel`), đánh thật qua `OriginalMonsterBattleService` (`I3`), trao `TAB_Drop` qua `OriginalRewardService` (`I1`), 3 rương mốc 3/6/10 mỗi tầng phân biệt thưởng lần đầu / lặp lại (Luật 117 #6) | `UIMagicWishFight.lua`, `TAB_AinGrandeLevel`, `OriginalArtifactService` |

- **Kiểm chứng (`v168`):** `F22OriginalArtifactIntegrationTest` (**1/1 PASS**) + toàn bộ `mvn -B -o test` xanh **`325/325`** (`0` fail, `0` error, `2` skipped); live browser (`http://localhost:8080/?_r=f22check`, `final_step_22.png`) xác nhận `UIMagic`, `UIRule` Luật 6/116/117, `UIMagicWish`, `UIMagicSmelt`, `UIMagicWishFight` đạt `0` console error, `0` page error, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`.
- **QUY ƯỚC Q25 (Ain Grande / Aincrad — F22):** Trong APK (`TAB_Rule[117]`), Ain Grande mở theo lịch Thứ 3, 5, 7 và Chủ nhật hằng tuần. Cho bản chơi đơn offline, Ain Grande mở tự do hằng ngày để người chơi trải nghiệm không bị khóa ngày trong tuần, vẫn giữ nguyên yêu cầu Lv.90, đội hình ra trận ≥ 5 tướng và điều kiện sống sót ≥ 5 tướng của Luật 117.

## 3am. F23 — Duel Disk + Thẻ Bài (`UIDuelDisk*`, `UIDuelCard*`, `TAB_Dueldisk*`, `TAB_DuelCard`, `TAB_DuelcardEntrust`, `CARD_LOCK`, `TAB_SimpleShop[3501]`, Luật 88/89) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `DUELDISK_LIST` / `UP_LV` / `BREAK_LV` | `GET /api/original/duel-disk`, `POST /upgrade`, `POST /breakthrough` | `8` bậc `TAB_DueldiskGrade`, `240` cấp `TAB_DueldiskLevel`, `4` ô `TAB_DueldiskHole`; đủ Vàng (`8001`), Điểm Năng Lượng (`1141`), Sao Năng Lượng (`1142`) | Lưu bền vững trên `original_duel_disk_states` (`I10`), cộng chỉ số toàn đội qua `computeTeamAura` (`I2`), đồng bộ chấm đỏ `Button_dueldisk` (`I8`) | `UIDuelDisk.lua`, `TAB_Dueldisk*`, `OriginalDuelDiskService` |
| `CARD_IDENTIFY*` / `INLAY` / `STRIP` / `UP_STAR` / `EVOLVE` / `RESOLVE` | `POST /packs/{packItemId}/identify`, `/equip`, `/unequip`, `/star-up`, `/evolve`, `/resolve`, `/resolve-bulk` | `145` thẻ / `19` họ `TAB_DuelCard`, `3` gói `3501..3503` (bảo hiểm Atem `FloorNum=10` trên `TAB_DuelcardEntrust`); chặn khảm trùng họ, kiểm tra khóa khi phân tách | Kính Toái phân tách hoàn Chìa Khóa Ngàn Năm (`1144`) qua `OriginalRewardService` (`I1`, Luật 89 #10); kỹ năng thẻ kích hoạt trong trận qua `CombatEngineService.executeOriginalDuelCardSkill` (`I3`) | `UIDuelCardIdentify.lua`, `UIDuelCardTips.lua`, `TAB_DuelCard`, `OriginalDuelDiskService` |
| `CARD_LOCK` | `POST /api/original/duel-disk/cards/{cardConfigId}/lock` | Thẻ phải có trong túi hoặc đang khảm trên Duel Disk | Bật/tắt khóa trong `locked_cards_json`; chặn phân tách đơn (`409`), tự bỏ qua trong `resolveCardsBulk`, tự chuyển trạng thái khóa sang thẻ mới khi lên sao (`starUpCard`) / tiến hóa (`evolveCard`); FE hiển thị huy hiệu `🔒` và nút Khóa/Mở khóa trên `UITipsDuelCard` | `UITipsDuelCard.lua`, `OriginalDuelDiskService`, `screens/dueldisk.js` |
| `SHOP_SIMPLE_BUY` (`3501`) | `POST /api/original/duel-disk/packs/buy-relic?count=` | `count >= 1`, không vượt giới hạn `12/ngày` (`TAB_SimpleShop[3501]`, Luật 89 #6), đủ `1.800.000` Vàng/gói | Trừ Vàng & trao `count × 3501` (*Thẻ Di Tích*) qua `OriginalRewardService` (`I1`), tự reset bộ đếm `relic_pack_bought_today` lúc `00:00` (`GameTime.today()`, `I7`); FE nối `Button_buy` mở `openShopBuyModal` | `UIDuelCardIdentify.lua:87`, `TAB_SimpleShop[3501]`, `OriginalDuelDiskService` |

- **Đính chính ID Luật APK:** Trong `TAB_Rule_1.lua`, Duel Disk dùng **Luật 88** (*Giám định Duel Disk*, `TAB_Describe[3420..3422]`) và **Luật 89** (*Khảm Duel Disk*, `TAB_Describe[3423..3432, 3894..3896]`) — không phải Luật 96 (Duyên Phận Anh Hùng) hay Luật 100 (Chiến Xa).
- **Kiểm chứng (`v169`):** `F23OriginalDuelDiskIntegrationTest` + `OriginalDuelDiskApiIntegrationTest` (**6/6 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` bảng `TAB_Dueldisk*`, `TAB_DuelCard`, `TAB_DuelcardEntrust`, `TAB_SimpleShop[3501]` nguyên bản APK).

## 3an. F25 — Lệnh Thợ Săn / Chiến Lệnh / Huy hiệu Thợ Săn (`UIActivityHunter*`, `UIActivityFund`, `UIActivityEight`, `TAB_MainQuest(Adv)`, `TAB_RoleHead[104..106]`, Luật 55/59) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `MISSION_GET_MAINQUEST_REWARD` | `GET /api/original/activity`, `POST /hunter/missions/{id}/claim`, `POST /hunter/level-up` | `32` bậc `TAB_MainQuest`, `125` nhiệm vụ `TAB_MainQuestAdv`; nối đủ hook `I5`: World Chat (`104`), Đổi Vàng (`114`), Mua Tiệm (`57`), Tiêu KC Tiệm (`106`), Bạn bè 2 chiều (`80`), Thần Khí (`115`) | Trao thưởng `TAB_Drop` & `u_LvupReward` qua `OriginalRewardService` (`I1`), mở khóa Avatar `TAB_RoleHead[104/105/106]` tại Lv.11/21/31, cộng EXP Chiến Lệnh (`+50`/`+100`) | `UIActivityHunter.lua`, `OriginalActivityService`, `OriginalShopExtrasService`, `ChatService` |
| `ACTIVITY_ONREWARD` (Chiến Lệnh Anh Linh) | `POST /war-pass/unlock-elite`, `/buy-level`, `/claim/{level}`, `/claim-all` | `30` bậc Thường + Cao Cấp (Luật 59); mở Cao Cấp bằng `1.280` KC (+200 EXP), chặn nhận trùng & chưa đạt (`409`) | Trao thưởng qua `OriginalRewardService` (`I1`), ghi `TYPE_WAR_PASS_CLAIM=93` (`I5`), hiển thị `openRewardModal` & `UIRule` Luật 59 | `UIActivityFund.lua`, `OriginalActivityService`, `screens/activity.js` |
| `ACTIVITY_ONREWARD_LIST` (Chiến Lệnh đa tuyến — Luật 55) | `POST /funds/{code}/unlock-elite`, `/claim/{index}`, `/claim-all` (`CAMPAIGN`, `TOWER`, `HADES`) | Đọc tiến độ thật từ `OriginalCampaignState.levelId` (10 mốc `10..300`), `OriginalPveState.towerFloor` (10 mốc `15..300`), `OriginalPveState.purLayer` (10 mốc `1..10`); chặn nhận trùng/khóa (`409`) | Lưu trên cột `fund_state_json` của `original_activity_states` (dọn Guest `I10`), mở Cao Cấp bằng `980` KC (QUY ƯỚC Q26), trao quà chuẩn APK (`I1`), ghi `TYPE_WAR_PASS_CLAIM=93` (`I5`), chấm đỏ 3 nút Thành Chính & 4 tab Chiến Lệnh (`I8`) | `UIActivityFund.lua`, `TAB_Rule[55,59]`, `OriginalActivityService` |

- **Kiểm chứng (`v171`):** `F25OriginalActivityAndFundsIntegrationTest` + `OriginalActivityApiIntegrationTest` (**3/3 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **QUY ƯỚC Q26 (Chiến Lệnh đa tuyến Cao Cấp — F25):** Nhánh mở khóa Cao Cấp của 3 tuyến Chiến Lệnh mốc tiến độ (*Chính Tuyến*, *Leo Tháp*, *Lệnh Bài Hades*) trong APK yêu cầu gói nạp tiền thật. Cho bản chơi đơn offline không nạp tiền, mở khóa bằng `980` Kim Cương (tương đồng với Chiến Lệnh Anh Linh `1.280` KC), vẫn giữ nguyên toàn bộ điều kiện vượt ải/tầng và nhánh Thường miễn phí.

## 3ao. F24 — Guild (`UIGuild*`, `TAB_Guild*`, `TAB_Mail[1,10,11]`, `TAB_GlobleValue[10015..10016]`, Luật 2/3/24/25/26/27/41) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `FACTION_COPY_BUY` / `SWEEP` / `CHALLENGE` / `BUFF` | `POST /api/original/guild/copies/buy`, `/sweep`, `/challenge`, `/buff` | Buff chuẩn `GV[10015]=20` KC, `GV[10016]=10` cấp × `+2%` = `+20%` Công (Luật 2 #5); mua thêm tối đa `2` lượt/ngày (`50`/`100` KC, Luật 2 #3); Càn quét yêu cầu `lastCopyDamage > 0` (Luật 2 #4); chặn nhận lặp thưởng kích sát/xếp hạng cùng chương dù đổi Guild (Luật 2 #6), trừ Chương 150 hồi sinh vô hạn (Luật 2 #7) | Lưu `last_copy_damage`, `copy_buy_used_today`, `killed_copy_chapters_json` trên `original_guild_player_states` (reset 0h `I7`, giữ vĩnh viễn chương đã diệt); khi hạ Thủ Vệ cộng EXP Guild (`applyGuildExp`) và gửi Thư hệ thống `TAB_Mail[11]` (*Kích sát PB Guild*) + `TAB_Mail[10]` (*Xếp hạng PB Guild*) kèm `8007` & `8001` qua `OriginalMailService` (`I12`); lưu Video `GUILD` (`I14`) | `UIGuildCopies.lua`, `TAB_GuildLevel`, `TAB_Mail[10,11]`, `OriginalGuildService` |
| `FACTION_RED_SEND` | `POST /api/original/guild/red/send/{typeId}` | Kiểm tra `red_sent_by_type_json` mỗi loại Lì Xì `32/33/34` tối đa `10` lần/ngày (Luật 41 #6), trả `409` khi vượt hạn, reset `00:00` (`I7`) | Trừ KC (`I1`), trao quà cố định (`8011`), mở bao cho toàn Bang & trả `sentToday`/`dailyLimit` trên `RedTypeDto` | `UIGuildRed.lua`, `TAB_GuildRedEnvelope`, `OriginalGuildService` |
| `I8` Chấm đỏ & `I10` Dọn Guest | `GET /api/original/guild` (`hasRedDot`), `GuestCleanupService.purgeOrphanGuest` | Tính chấm đỏ từ lượt xây dựng, PB Guild, Thủ Lĩnh, nhiệm vụ/rương Sôi Nổi, mốc Boss & bao Lì Xì chưa mở | Hiển thị `.cl-guild-dot` trên Thành Chính (`main.js`); khi xóa Guest chủ cuối của Bang không phải NPC, xóa sạch cả `original_guild_extra_states` ngoài `original_guild_player_states`, `guild_members`, `guild_techs` | `OriginalGuildService`, `GuestCleanupService`, `main.js` |

- **Kiểm chứng (`v170`):** `F24OriginalGuildIntegrationTest` + `OriginalGuildApiIntegrationTest` (**3/3 PASS**) + toàn bộ `mvn -B -o test` xanh **`328/328`** (`0` fail, `0` error, `2` skipped); nghiệm thu live trên `http://localhost:8080/` (`final_step_22.png`) xác nhận `UIGuildCreate`, `UIGuildHall`, `UIGuildBuild`, `UIGuildRed`, `UIGuildBoss`, `UIGuildCopies` (đủ `Panel_buy`, `Càn quét`, `Buff +2% Công`, Luật 2/3/24–27/41) đạt `0` console error, `0` page error, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`.
- **QUY ƯỚC Q27 (PB Guild lượt đánh/mua & EXP kích sát — F24):** Giữ `3` lượt khiêu chiến PB Guild miễn phí/ngày để tương thích hồi quy hiện có, cho phép mua thêm tối đa `2` lượt/ngày (`50` KC lượt 1, `100` KC lượt 2), thưởng EXP Guild khi hạ Thủ Vệ theo công thức `100 + chapter × 5`, và gửi thư hạng 1 (`TAB_Mail[10]`, `150 + chapter × 10` Cống Hiến + `15.000 + chapter × 1.000` Vàng) cùng thư kích sát (`TAB_Mail[11]`, `100` Cống Hiến). Thời gian chờ 12h sau khi rời Bang (Luật 41 #3) không khóa cứng ở bản chơi đơn offline để kiểm thử linh hoạt; Guild Chiến liên server (`FACTIONWAR_*`) & Đấu Giá (`AUCTION_*`) thuộc phạm vi ngoài bản offline (`➖`).

## 3ap. F26 — Bạn bè / Chat / Xếp hạng / Hồ sơ (`UIFriend*`, `UIChat`, `UIRank*`, `UIRankReward`, `UISpace*`, `UISpaceFigure`, `TAB_Gift`, `TAB_RankReward`, `TAB_RoleHeadFrame`) (2026-12-19, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `NFRIEND_*` (`TAB_Gift`, `GV[116]`) | `/api/friends/**` (`gift`, `gift-all`, `gifts/claim`, `{id}/gifts/claim`) | Giới hạn `100` bạn (`GV[116]`), `10` lần tặng có thưởng Vàng/ngày (`TAB_Gift[1]`), `20` lần nhận quà/ngày (`TAB_Gift[2]`), reset `00:00` (`I7`) | Ánh xạ `8027` (*Quà Bạn Bè*) vào `OriginalRewardService` (`I1`); tặng quà nhận `10.000` Vàng (`Drop 3102`), nhận quà trao `20× 8027` + `10.000` Vàng (`Drop 3101`); đồng bộ `avatarModelId` trên `brief()`; trả `hasRedDot` (`I8`) | `UIFriend.lua`, `TAB_Gift`, `SocialService`, `OriginalRewardService` |
| `CHAT_*` | `GET /api/chat`, `POST /api/chat` | Chống spam 3s, lặp 30s, lọc từ xấu, hỗ trợ thẻ phát lại `[REPLAY:<id>]` & `TYPE_WORLD_CHAT=104` (`I5`) | Nạp batch `senderAvatar` (`herohead_<modelId>`) cho danh sách tin nhắn; mở nút câu chào nhanh `Button_look` không chồng ô nhập trên `UIChat` | `UIChat.lua`, `ChatService`, `screens/chat.js` |
| `RANKING_*` (`TAB_RankReward`) | `GET /api/ranks`, `GET /api/ranks/{type}/rewards`, `POST /api/ranks/{type}/rewards/{id}/claim` | `123` mốc máy chủ (`40` Lực chiến + `34` Vượt ải + `49` Tháp Vô Tận); kiểm tra đỉnh máy chủ `>= targetValue`, chặn nhận lặp/chưa đạt (`409`) | Trao `50× 8002` Kim Cương (`TAB_Drop[501]`) qua `OriginalRewardService` (`I1`), lưu trên `claimed_rank_rewards_json`, trả `claimableRewards` & `totalClaimableRewards` (`I8`), dựng màn CSB `UIRankReward.json` | `UIRankReward.lua`, `TAB_RankReward`, `OriginalRankRewardCatalog`, `RankService` |
| `PLAYER_CHANGENAME` / `CHANGE_APPEARANCE` / `UNLOCK_FRAME` | `GET /api/profile-card`, `POST /rename`, `/avatar`, `/frame/{frameId}`, `/model`, `/title/{code}` | `54` khung AVA `TAB_RoleHeadFrame`, chặn trang bị khung chưa mở (`409`); đổi tên lần đầu miễn phí, từ lần 2 tốn `200` KC | Lưu `avatar_frame_id` & `role_model_id` trên `player_profiles`; dựng CSB `UISpaceFigure.json` đủ 4 tab (*AVA*, *Khung AVA*, *Hình tượng*, *Tôn hiệu*) & phủ khung `.cl-head-frame` trên `UISpace` | `UISpace.lua`, `UISpaceFigure.lua`, `TAB_RoleHeadFrame`, `OriginalRoleCosmeticCatalog`, `PlayerExtrasService` |

- **Kiểm chứng (`v173`):** `F26SocialChatRankProfileIntegrationTest` (**2/2 PASS**) + toàn bộ `mvn -B -o test` xanh **`330/330`** (`0` fail, `0` error, `2` skipped); nghiệm thu live trên `http://localhost:8080/` (`final_step_26.png` & `final_step_34.png`) xác nhận `UISpace`, `UISpaceFigure` 4 tab, `UIFriend`, `UIChat` (`Button_look` tách gọn), `UIRank`, `UIRankReward` đạt `0` console error, `0` page error, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`.
- **QUY ƯỚC Q28 (Mở khóa Khung AVA offline — F26):** Ngoài điều kiện gốc trong `TAB_RoleHeadFrame` (mặc định khung `1` *Học viên*, điều kiện cấp VIP `ruleType=2`, hoặc sở hữu vật phẩm khung `ruleType=3`), phiên bản chơi đơn offline mở thêm 3 khung thành tựu (`103` *Vua Chiến Đấu* tại Lv.30, `104` tại Lv.50, `105` tại Lv.80) để người chơi trải nghiệm tính năng đổi khung ngay cả khi không nạp VIP hay đấu giải liên server.

## 3aq. F20 — Tháp Cộng Hưởng & Kế Thừa Trang Bị (`UIResonance*`, `TAB_Resonance*`, `TAB_ResonanceLevel`, `TAB_ResonanceStar`, `TAB_ResonanceEquip(open)`, Luật 21 & 108) (2026-12-20, Antigravity)

> **Đã thay bằng mục 3db (v303).** Cách mở ô bằng 500 KC, 6 ô mở sẵn, `GET /children/{c}/detail` và bật/tắt cả loại trong bảng dưới không còn đúng.

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `RESONATE_INIT` / `ATTACHE` / `PRE_DEATTACH` / `DEATTACH` / `CLEAN_CD` / `OPENBOX` | `GET /api/resonance`, `POST /slots/{i}/assign`, `GET /slots/{i}/remove-preview`, `DELETE /slots/{i}`, `POST /slots/{i}/clean-cd`, `POST /slots/unlock?useGems=` | 6 Chủ Tháp tự động; `35` ô `TAB_Resonance` mở bằng Đá `1014` hoặc `500` KC; tháo chủ động hoàn cấp gốc & vào CD `24h` (`409` khi gán lại trong CD); xóa CD `100` KC; chặn nâng cấp trực tiếp tướng trong ô (Luật 21 #3) | Lưu `slot_cooldowns_json` trên `original_resonance_states` (dọn Guest `I10`), trả `hasRedDot` (`I8`) nối `.cl-resonance-dot` trên Thành Chính | `UIResonance.lua`, `UIResonanceUnloads.lua`, `ResonanceService` |
| `RESONATE_ADVANCED` / `UPLV` / `HISTORY` | `POST /api/resonance/amplify`, `POST /level-up`, `GET /history` | Kích hoạt Tăng Biên Độ ở Lv.140 (`GV[10355]`) & 6 Chủ Tháp `13★` Lv.340; nâng cấp `340→440` theo `TAB_ResonanceLevel` (`1001`/`8005`/`8001`); trần theo sao `TAB_ResonanceStar` (`+2/+4/+5/+7`) | Kích hoạt đặt `amplifiedLevel=340`, mở 6 ô Biên Độ cộng thêm, reset 6 Chủ Tháp về Lv.1 (Luật 21); `OriginalHeroLiberationService` đọc đúng `getEffectiveResonanceLevel` (`F12`) | `UIResonanceIncrease.lua`, `TAB_ResonanceLevel`, `OriginalHeroLiberationService` |
| `RESONATE_EXTENDS*` / `CHANGE` | `GET /api/resonance/equip`, `POST/DELETE /equip/groups/{p}/parent`, `POST /children/{c}/unlock`, `POST/DELETE /children/{c}`, `GET /children/{c}/detail`, `PUT /children/{c}/toggle` | 6 nhóm Cha (`>=13★`, Lv.142..152) × 3 ô Con (`>=11★`, ô 2/3 mở bằng `50`/`100` Thủy Tinh Kế Thừa `1171` Lv.156..180); phẩm chất tối thiểu `TAB_ResonanceEquip` (Đỏ 3★+, Bảo Khí Hoàn Mỹ 3★+, Ấn Ký V+, Thiên Phú Lv.4) | Chi tiết `UIResonanceShow` (`EquipInheritDetailDto`, chuyển nghề Vật lý ↔ Phép Luật 108 #4) & bật/tắt Ấn Ký/Thiên Phú/Bảo Khí (Luật 108 #5); áp dụng trong chiến đấu (`I2`/`I3`), chặn Cha+Con trùng đội hình (`I4`), tự gỡ khi tiêu hao (`I13`) | `UIResonanceShow.lua`, `TAB_ResonanceEquipopen`, `ResonanceService`, `CombatTeamBuilderService` |

- **Kiểm chứng (`v174`):** `F20OriginalResonanceIntegrationTest` + `ResonanceServiceTest` (**2/2 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, đã đóng sạch toàn bộ `9` route `/api/resonance/**` lệch trước đó).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` thông số từ `TAB_Resonance*` & `TAB_GlobleValue[10355,10364,10365]`).

## 3ar. F28 — Totem / Thẻ Tarot (`UICardRaise*`, `UICardSelect`, `UICardRaiseSell`, `TAB_Totem*`, Luật 86) (2026-12-20, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `TOTEM_LIST` / `ATTACHE` / `DETTACH` | `GET /api/original-heroes/expansions/{id}`, `POST /{id}/totem/equip?totemId=` | 16 Thẻ Tarot từ `TAB_Totem`; **Luật 86 #2 tính duy nhất toàn đội** (`TotemChoiceDto` trả `equippedByHeroInstanceId`/`equippedByHeroName`/`equippedLevel`/`equippedGrade`) | Chuyển thẻ đang gắn ở tướng khác sang tướng mới tự gỡ tướng cũ và **giữ nguyên Lv & Bậc** (`UICardSelect:wear`); tháo (`totemId=0`) hoặc đổi khỏi thẻ cũ đã nâng cấp tự hoàn **100%** vật liệu `1038`/`1039`/`8001` qua `OriginalRewardService.grant` (`I1`) tránh mất trắng | `UICardSelect.lua`, `TAB_Totem`, `OriginalHeroExpansionService` |
| `TOTEM_LEVEL` / `TOTEM_GRADE` | `POST /{id}/totem/level-up?times=`, `POST /{id}/totem/grade-up` | 3 phẩm chất Sử Thi (`MaxLv 20`) → Truyền Thuyết (`MaxLv 40`) → Thần Thoại (`MaxLv 50`); tiêu hao `1039`/`8001` (cấp) & `1038`/`1039` (bậc) theo `TAB_TotemLevel`/`TAB_TotemGrade` | Sửa cộng dồn thuộc tính chuẩn `UICardRaise:att()` (`collectTotemAttrs` cộng `Lv.1..lv` + `Grade 1..grade`) đồng bộ giữa `TotemDto.attributes` và `I2` (`computeHeroAttrMap` → `OriginalHeroInstanceProgressionService` & `CombatTeamBuilderService`) | `UICardRaise.lua:302-320`, `TAB_TotemLevel`, `TAB_TotemGrade`, `OriginalHeroExpansionService` |
| `TOTEM_RESOLVE` | `POST /{id}/totem/reset` | Chặn `409` khi chưa gắn thẻ hoặc đang ở `Lv.1` Bậc `1`; xem trước `resetRefundPreview` & `canReset` | **Luật 86 #5** (`UICardRaiseSell.lua:71-95`): cộng dồn 100% chi phí `Lv.1..(lv-1)` & `Grade 1..(g-1)`, hoàn trả toàn bộ `1038`/`1039`/`8001` qua `OriginalRewardService.grant` (`I1`), đặt lại `Lv.1 Bậc 1`, trả danh sách `rewards` cho `openRewardModal`; dọn `I13` khi tiêu hao tướng & `I10` trong `GuestCleanupService` | `UICardRaiseSell.lua`, `OriginalHeroExpansionService`, `GuestCleanupService` |

- **Kiểm chứng (`v176`):** `F28OriginalTotemIntegrationTest` + `OriginalHeroExpansionIntegrationTest` (**3/3 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` thông số từ `TAB_Totem`, `TAB_TotemLevel`, `TAB_TotemGrade`, `TAB_Describe[3189..3193]`).

## 3as. F29 — Thánh Đường / Thánh Vật (`UIMyHeroBag.Panel_sacristy`, `UIMyHeroSacristyStrong`, `TAB_Hallows*`, `TAB_HallowStrengthen`, Luật 102) (2026-12-20, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `HALLOW_OPEN` / `LEVEL` / `ADV` / `ADV_RESET` | `GET /api/original/hallows`, `POST /{race}/level-up`, `/advance`, `/reset-advance` | 6 Thánh Văn `TAB_HallowsRule` (Khoa Học 1, Ma Pháp 2, Chiến Đấu 3, Thần Minh 4, Ác Ma 5, Hỗn Loạn 7); Tăng cấp (`TAB_HallowsLevel`), Tiến bậc theo `needHallLv` (`TAB_HallowsAdv`), Cài lại Tiến bậc `200` KC (chặn `409` khi chưa Tiến bậc) | `resetAdvance` hoàn trả 100% `1030`/`1031` qua `OriginalRewardService.grant` (`I1`) và trả danh sách `rewards` hiển thị trên `openRewardModal` | `UIMyHeroBag.lua`, `TAB_HallowsLevel`, `TAB_HallowsAdv`, `OriginalHallowsService` |
| `HALLOW_STRENG` (Luật 102 #3 & #5) | `POST /api/original/hallows/{race}/strengthen` | **Luật 102 #5**: chặn `409` khi tự cường hóa phe Hỗn Loạn (`race=7`); `effectiveStrongLv(7)` tự động lấy bình quân 5 hệ cơ bản `floor((s1+s2+s3+s4+s5)/5)` và **không** cộng lặp `teamAttrs` Ánh Sáng Đa Sắc | Tách `strongAttrs` (phe) và `strongTeamAttrs` (Ánh Sáng Đa Sắc toàn anh hùng) trên `HallowDetailDto`; `computeAttrMapForHeroRace` truyền trọn bộ **9 thuộc tính APK** (`5/6/7/9/10/11/118/119/120`) vào `CombatTeamBuilderService` & `OriginalHeroInstanceProgressionService` (`I2`) | `UIMyHeroSacristyStrong.lua`, `TAB_HallowStrengthen`, `OriginalHallowsService`, `CombatTeamBuilderService` |
| `HALLOW_MISSION_INFO` / `AWARD` | `POST /api/original/hallows/missions/{missionId}/claim` | 80 mốc nhiệm vụ `TAB_HallowsMisson`; chặn `409` khi chưa đủ cấp hoặc đã nhận | Trao vật phẩm qua `OriginalRewardService.grant` (`I1`) và trả danh sách `rewards` cho `openRewardModal`; dọn Guest `I10` trong `GuestCleanupService` | `TAB_HallowsMisson`, `OriginalHallowsService`, `GuestCleanupService` |

- **Kiểm chứng (`v177`):** `F29OriginalHallowsIntegrationTest` + `OriginalLuckyHallowsAndPurgatoryIntegrationTest` (**4/4 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **QUY ƯỚC mới:** kế thừa QUY ƯỚC Q18 (6 Thánh Văn mở sẵn ở Lv.1), không phát sinh QUY ƯỚC mới (`100%` bảng `TAB_Hallows*`, `TAB_HallowStrengthen`, `TAB_Describe[4031..4035]`).

## 3at. F30 — Hảo Cảm & Chiến Xa / Thần Giáp Cơ (`UIMyHeroFavor*`, `UIMyHeroHelp*`, `TAB_HeroFavor*`, `TAB_PlayerFavorLv`, `TAB_SupportUpgrade`, `TAB_SupportReform`, Luật 96 & 100) (2026-12-20, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `FAVOUR_LIST` / `SEND_PROP` / `CHARM_UP` / `GET_AWARD` | `GET /api/original/favor`, `POST /{heroId}/gift`, `POST /{heroId}/claim-milestone/{lv}`, `POST /buy-gift` | 11 cấp Hảo Cảm (`TAB_HeroFavorLv`), 15 quà (`1201..1215`), 100 cấp Mị Lực (`TAB_PlayerFavorLv`), chặn nhận trùng mốc `409` | Sửa `OriginalFavorCatalog.computePlayerCharmAttrMap` cộng đủ `extraAttributes` mỗi 10 cấp Mị Lực (**Luật 96 #2**) vào `computeFavorAttrMap` (`I2`); bật `openRewardModal` khi nhận quà mốc (`I1`) & chuẩn hóa 4 điều Luật 96 (`TAB_Describe[3688..3691]`) | `UIMyHeroFavor.lua`, `TAB_PlayerFavorLv`, `OriginalFavorCatalog`, `OriginalFavorService` |
| `SUPPORTVEHICLE_INFO` / `STRENG` | `GET /api/original/support-vehicle`, `POST /strengthen?times=` | 111 cấp `TAB_SupportUpgrade` (`Lv.0..110`, tiêu hao `1148` Đá Điều Hòa + `8001` Vàng), chặn `409` ở max cấp | Lưu 3 cột cộng thêm `vehicle_streng_level`/`vehicle_reform_level`/`vehicle_reform_luck` trên `original_support_states` (tự dọn Guest `I10`); cộng dồn `6` HP & `7` Công từ `Lv.0..strengLevel` vào `computeVehicleAttrMap` (`I2`) | `UIMyHeroHelpUp.lua`, `TAB_SupportUpgrade`, `OriginalSupportVehicleService` |
| `SUPPORTVEHICLE_REFORM` | `POST /api/original/support-vehicle/reform` | 11 giai đoạn `TAB_SupportReform` (*M.E.K.A → Dạ Xoa Vương-Thần Giáp Cơ*), chặn `409` khi `strengLevel < upgradeLv`; tiêu hao `1149` Năng lượng đen + `1148` | **Luật 100 #4**: quay theo `min(10000, probability + reformLuck)` — thành công tăng bậc & reset `luck=0`, thất bại không hoàn vật liệu & cộng `reformLuck += luck`; buff toàn đội (`11/105/102/103` theo `TAB_Describe[3955..3964]`) chỉ có trong 2 hiệp đầu trận, xem mục 3az | `UIMyHeroHelpExchange.lua`, `TAB_SupportReform`, `OriginalSupportVehicleService`, `CombatTeamBuilderService` |

- **Kiểm chứng (`v179`):** `F30OriginalFavorAndSupportVehicleIntegrationTest` + `OriginalSupportApiIntegrationTest` (**5/5 PASS**); `audit_deep_v2.mjs` xanh **`58/58` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync).
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` thông số từ `TAB_HeroFavor*`, `TAB_PlayerFavorLv`, `TAB_SupportUpgrade`, `TAB_SupportReform`, `TAB_Describe[3688..3691, 3919..3922, 3953..3964]`).

## 3au. F37 — Video phát lại trận (`UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `UIVideoShareTips`, `TAB_ReVideo`, `I14`/`I8`/`I10`) (2026-12-20, Antigravity)

| Message gốc | Endpoint | Kiểm tra | Xử lý | Nguồn |
|---|---|---|---|---|
| `WARREPORT_LIST` | `GET /api/original/videos?tab=&nearLevel=` | Hỗ trợ tab `ALL`, `SPAR`, `ARENA`, `CAMPAIGN`, `TOWER`, `BOSS`, `INSTANCE`; cờ `nearLevel=true` lọc theo biên độ `±30` cấp (`TAB_ReVideo.Reportlevel = 30`) | Dùng `getOrCreateDefaultPlayerForUpdate()`; trả `reportLevelRange`, `hasRedDot` (`I8`: `dailyPraiseUsed < 3` và có trận chưa thích) & `hasGuild` (ẩn nút Bang Hội trên `UIVideoShareTips` khi chưa có Bang) | `UIVideo.lua`, `TAB_ReVideo`, `OriginalVideoService` |
| `WARREPORT_PRAISE` | `POST /api/original/videos/{id}/like` | Giới hạn thưởng `3` lần/ngày (`TAB_ReVideo.time = 3`), reset `00:00` (`I7`); mỗi trận thích tối đa `1` lần | Thưởng `3.000` Vàng (`8001`, `TAB_ReVideo.gold = 3000`) qua `OriginalRewardService` (`I1`); FE hiện `openRewardModal` kèm `item_8001.png` và cập nhật chấm đỏ `.cl-video-dot` (`I8`) | `UIVideo.lua`, `TAB_ReVideo`, `OriginalVideoService` |
| `WARREPORT_OPERATION` / `COLLECTION` | `POST /api/original/videos/{id}/collect`, `GET /collected`, `POST /{id}/share` | Trần `20` video lưu (`TAB_ReVideo.ReportCollect = 20`); chia sẻ kênh `GUILD` chặn `400` `"Chưa có Guild"` (`TAB_Describe[435]`); cooldown `10s` Thế Giới / `5s` Bang Hội (`"Chia sẻ quá nhiều lần"`, `TAB_Describe[1424]`) | Đẩy thẻ `[REPLAY:<id>]` lên `ChatService`; bảo vệ video đang được bất kỳ người chơi nào lưu hoặc có lượt thích không bị xóa khi cắt trần `20` ghi chép cá nhân | `UIVideoShareTips.lua:20-34`, `UIVideoCollect.lua`, `OriginalVideoService` |
| `WARREPORT_PERSONAL_RECORD` / `PLAYER_PLAY_BACK` | `GET /api/original/videos/personal`, `GET /{id}/watch` | Trần `20` ghi chép cá nhân (`TAB_ReVideo.ReportList = 20`); tự ghi hình đủ **7 chế độ** (`I14`): Chiến Dịch, **Phó Bản Ngày (`INSTANCE`)**, Tháp/Tháp Hệ/Cung Hades, Đấu Trường, So Tài, Săn Boss, PB Bang | Sửa lookup sao theo `selectedModelId` khi ghi hình `recordBattle()`; phát lại `BattleReportDto` trên `UIFight` & bảng số liệu `UIFightData`; dọn sạch `original_battle_videos` + `original_video_user_states` khi xóa Guest (`I10`) | `UIVideoRecords.lua`, `OriginalVideoService`, `OriginalPveService`, `GuestCleanupService` |

- **Kiểm chứng (`v180`):** `F37OriginalVideoIntegrationTest` (**2/2 PASS**) + `ColdGuestBootConcurrencyIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`336/336`** (`0` fail, `0` error, `2` skipped); nghiệm thu live trên `http://localhost:8080/?_r=v180` (`final_step_51.png`) đạt `0` console error, `0` page error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` WARN/ERROR server log.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` thông số từ `TAB_ReVideo[1] = {3, 3000, 30, 20, 20}`, `UIVideoShareTips.lua:20-34`, `TAB_Describe[435,999,1424,1611]`).

## 3av. Cơ chế Biến Hình Tướng trong Trận (`GameConst.BUFFER.TYPE_108`, `Hero.lua:2268-2360`, 4 tướng: Songoku `51502`, Asta `51519`, Orochi `52513`, Asuka Langley `43517`) (2026-12-20, Antigravity)

| Tướng gốc | Điều kiện & Buff `TYPE_108` | Model Spine & VFX | Kỹ năng / Hiệu ứng biến hình | Nguồn |
|---|---|---|---|---|
| **Songoku (`51502`)** | `TAB_Skill[5150231..5150238]`: HP `< 50%` (1×/trận, `4` lượt, không thanh tẩy) | `sanim_515021` → `sanim_5150211` (giữ hậu tố skin `_1` → `sanim_5150211_1`), `PerforID` `51502510`/`51502520` | Thanh tẩy debuff, hồi `20%–24%` HP, `+15%–36%` Công, `+10%–24%` Miễn ST, `+5%–18%` ST, miễn dịch khống chế; đổi `{Kamehameha}` → `{Kaioken Kamehameha}` (CD=0, 1 hàng trước, +10% Lời Nguyền); nội tại 4 *Chủng Tộc Hiếu Chiến* `50%` chuyển 1 Buff địch thành Lời Nguyền; hết 4 lượt hồi nguyên dạng | `TAB_Skill_1.lua`, `TAB_Buffer_1.lua[515023x4]`, `Hero.lua:2295-2359` |
| **Asta (`51519`)** | `TAB_Skill[5151921..5151928]`: HP `< 80%` (1×/trận, `4` lượt, không thanh tẩy) | `sanim_515191` → `sanim_5151911` + aura **`sbuff_50`**, `PerforID` `51519610`/`51519510..511`/`51519710..714` | Thanh tẩy debuff, `+20%` Hút HP, miễn dịch khống chế, hồi sinh `1` lần với `25%` HP nếu tử vong trong trạng thái Ác Ma; đổi chiêu 1 → `{Sao Băng Đen}` (CD=0, 2 hit) & chiêu 3 → `{Trảm Ma Vô Hạn-Bỉ Ngạn}` (5 hit, 100% Thiêu Đốt); nội tại 4 *Phản Ma Pháp* (`+10%` ST lên mục tiêu Thiêu Đốt, tích tầng bạo kích); hết 4 lượt hồi nguyên dạng | `TAB_Skill_3.lua`, `TAB_Buffer_2.lua[51519211]`, `Hero.lua:2295-2359` |
| **Orochi (`52513`)** | `TAB_Skill[5251341..5251348]`: đầu lượt HP `< 40%` ↔ `>= 40%` | `sanim_525131` ↔ `sanim_5251311` (giữ skin `_1` → `sanim_5251311_1`), `PerforID` `52513610`/`52513510`/`52513710` | `<40%` HP: Khiên `80%–168%` Công (CD 3 lượt), `+10%–18%` Miễn ST, `+0%–12%` ST phép, đổi sang `{Thần Chỉ Kính}` & `{Thiên Chi Tài Quyết}` (hút HP `15%–25%`); `>=40%` HP: trở về *Trước khi biến hình* (`+10%–24%` ST phép) | `TAB_Skill_2.lua`, `TAB_Buffer_2.lua[525134x2]`, `Hero.lua:2295-2359` |
| **Asuka Langley (`43517`)** | `TAB_Skill[4351731..4351738]`: đầu lượt Hiệp 2 (`StartRound=2`, `99` lượt) | Giữ `sanim_435171`, `PerforID` `43517050` | Kích hoạt *Bạo tẩu*: cường hóa đánh thường bắn `3` địch ngẫu nhiên (`60%–120%` ST vật lý), gắn `{Ấn Ký Sứ Đồ}` (`-1%..-3%` kháng bạo/tầng, không thanh tẩy, phát nổ khi bị bạo kích hoặc đủ `8` tầng gây `2%–5%` Max HP ST thực) | `TAB_Skill_3.lua`, `TAB_Buffer_2.lua[435173x0]` |

- **Kiểm chứng (`v182`):** `HeroTransformationCombatTest` (**3/3 PASS**) + `ColdGuestBootConcurrencyIntegrationTest` (**1/1 PASS**, đồng thời cố định `@Transactional(readOnly = true)` cho `PlayerExtrasService.getProfileCard()`) + toàn bộ `mvn -B -o test` xanh **`340/340`**; kiểm tra toàn vẹn `14/14` bộ Spine/Atlas/PNG biến hình (`TOTAL_MISSING=0`); cú pháp `spine-stage.js` & `battle.js` `0` lỗi; kiểm thử chiến đấu live trên `http://localhost:8080/?_r=v182` (`final_step_20.png`) đạt `0` console error, `0` HTTP `>=400`, `0` WARN/ERROR server log.
- **QUY ƯỚC mới:** không phát sinh QUY ƯỚC mới (`100%` thông số lấy trực tiếp từ `TAB_Skill`, `TAB_Buffer` `Type=108`, `TAB_EffectPerfor` và `Hero.lua:2268-2360`).

## QUY ƯỚC thêm theo yêu cầu chủ dự án (2026-12-21) — KHÔNG có trong bản gốc
- **Điều trả (Nghiên Cứu):** "Đặt vào nhanh" nhận tướng ≤5★ (gốc ≤3★). "Điều trả nhanh" gom 1★–2★, **toàn bộ** 4★–5★ rảnh, và 3★ dư trên 20 con mỗi hệ (gốc: chỉ 1★–2★ + 3★ dư). BE vốn cho điều trả ≤6★.
- **Chế độ nhận tướng khi Triệu Hồi / Triệu Hồi Hệ / Thẻ Hệ / Rương điểm:** `?storage=HERO|SHARD` (`OriginalSummonStorageService`). SHARD = tách mỗi tướng thành đúng số mảnh ghép lại tướng đó (mảnh 1.600.000 + ID tướng, số mảnh theo `OriginalBagService.shardRequirementForStar`) và cất vào Túi → Mảnh; bỏ qua giới hạn ô kho tướng. FE: nút "Nhận tướng vào: Kho Anh Hùng / Lưu Kho (mảnh)" trên `UICall` và tab Triệu Hồi của `UIHighCall` (lưu theo trình duyệt).

### QUY ƯỚC — Kết Giới Linh Hồn (Belldandy) hồi máu khi tan & chống xử lý tử vong kép (2026-12-21)
- Nguồn: TAB_Skill 4450632..4450638 "Sau khi Kết Giới mất đi, tất cả đội hồi HP bằng 82%→118% lực công" (đọc trực tiếp % từ mô tả cấp đang mở; Lv1 không có).
- Kết Giới là hào quang toàn đội: "mất đi" = không còn đồng đội SỐNG nào mang DAMAGE_SHARE (hết lượt hoặc bị xua tan). Kiểm tra sau mỗi lượt hành động; mỗi lần thi triển chỉ hồi 1 lần, hồi cho mọi đồng đội còn sống theo lực công hiện tại của Belldandy (vẫn hồi kể cả khi Belldandy đã ngã — hiệu ứng nằm trên buff của đồng đội).
- Server gốc không có trong APK, nên các điểm trên là QUY ƯỚC.
- Một đơn vị đã phát DEATH thì không xử lý hạ gục lần 2 (cờ defeatResolved, xóa khi hồi sinh): tránh DEATH kép / đếm mạng kép / tung lại xác suất hồi sinh khi phần ST chia sẻ hạ một mục tiêu AoE đã trúng trước đó.

### QUY ƯỚC — Phạm vi chia sát thương của Kết Giới Linh Hồn (2026-12-21)
- Mô tả gốc: "chia đều ST TẤN CÔNG tất cả đơn vị phe ta chịu". Được chia: đánh thường, kỹ năng/tuyệt kỹ, Thần Khí, Duel Disk, phản kích bị động, đòn đánh thêm của thiên phú, Gojo Phản Chuyển-Hách và Lục Nhãn truy kích.
- Không chia (không phải đòn tấn công): phản sát thương (Gai), Ấn Ký Sứ Đồ phát nổ. Rơi HP cuối hiệp và Lời Nguyền có chia khi Kết Giới còn (sửa 2026-12-23, mục 3cc).
- Hiệp Trợ của Thor chặn 50% mọi sát thương vào mục tiêu được bảo hộ, trước khi Kết Giới chia phần còn lại; riêng ST thực (Viêm Độn-Sasuke, nổ Ấn Ký Sứ Đồ) không chuyển được, theo `TAB_EffectShow[85]`.

## 3aw. Lời Nguyền (`TAB_Buffer.Type = 48`, `TAB_EffectShow[23]`) (2026-12-22)

**Bản gốc**
- `TAB_EffectShow[23]`: "sau 2 lượt sẽ tổn thất HP bằng x30% lực công của người thi triển, có thể cộng dồn". Khác Thiêu Đốt / Mất HP / Trúng Độc ("mỗi lượt"): Lời Nguyền không trừ máu mỗi lượt mà bộc phát một lần khi hết hạn.
- `TAB_Effect` Type 49, `u_ParamVal1 = {1,1,19,3000}` = 30% Công; `TAB_Buffer.LastTime = 2`; `CoexistType 2 / CoexistValue 0` = cộng dồn không giới hạn, mỗi tầng đếm ngược riêng.
- `TAB_Effect` Type 49 có `EffectOddsType = 0` (Choáng / Trầm Mặc / Mê Hoặc là 1): xác suất lời nguyền không chịu Khống Chế / Kháng Khống Chế.
- `TAB_Describe[4410]`, `[4411]`: là ST khác thường, chịu Tăng ST & Giảm ST và phòng ST khác thường. Kiên Cường (`TAB_Item[1000939]`) giảm cả lời nguyền lẫn kích nổ.
- Kích nổ: `TAB_Effect` Type 52 `{99,48}` (`52501312`, `52511413`).

| Tướng | Kỹ năng | Cơ chế lời nguyền |
|---|---|---|
| Songoku `51502` | `515021`, `515025`, `515024` | 20–48% · Kaioken +10% · 50–84% đổi 1 Buff địch thành lời nguyền |
| Meliodas `52501` | `525011`, `525013`, `525014` | 100% + thêm 25% · kích nổ toàn bộ · đánh thường 40–72%, ST đánh thường +0–24% |
| Ainz `52511` | `525111`, `525113`, `525114` | 40–84% · 40–84%, nhánh cường hóa 30% (ST x1.3, lời nguyền 80%/100%) · lời nguyền +5–18% Công, từ Lv.3 chiêu cuối kích nổ và chiêu 1 xóa 2 debuff bản thân |
| Orochi `52513` | `525131/135`, `525133/137` | 40–96% · 100% nếu mục tiêu có debuff, từ Lv.2 mỗi tầng debuff +10% hệ số (tối đa 40%) |
| Menethil `53505` | `535051`, `535053`, `535054` | 100% · 40–68% · bị tấn công 50–96% nguyền rủa kẻ tấn công |
| Sasuke `53516` | `535161`, `535163` | 100% · 100% |
| Inori `54514` | `545144` | đầu hiệp xóa 1 debuff (trừ khống chế, Lời Nguyền) cho 3 / 4 / tất cả đồng đội, từ Lv.3 nguyền rủa toàn bộ địch |
| Thẻ Hắc Ma Thuật Sư | `TAB_Effect[1233110..1233202]` | 30% Công (trước đây nhầm thành Thiêu Đốt 28%); giảm bạo kích 7–15%; tăng Công 15–31% cho 1 đồng minh, từ cấp 6 là 32–36% cho 2 |

Killua `224071`: mô tả chép nhầm từ Ainz; `TAB_Buffer[22407110]` và `u_EffectShow = {8}` là Choáng nên không gắn lời nguyền.

**QUY ƯỚC Q29 (phần server gốc không có trong APK)**
- "Sau 2 lượt" = cuối hiệp thứ 2 tính cả hiệp bị gắn, như mọi buffer `LastTime = 2` (chủ dự án chốt lại theo bản gốc 2026-12-23, thay cách tính theo lượt của người mang). Bị khống chế vẫn đếm và bộc phát.
- Sát thương chốt lúc gắn theo Công hiện tại và Tăng ST chung của người thi triển; không xét phòng ngự, bạo kích; không chia qua Kết Giới Linh Hồn. Các tầng hết hạn cùng lúc gộp thành một lần mất HP.
- Không gì giải được Lời Nguyền (Q85, mục 3da; thay quy ước cũ "thanh tẩy gỡ mọi tầng").
- Meliodas dùng 30% Công theo mô tả kỹ năng (chủ dự án chốt 2026-12-22), dù `TAB_Effect[52501112/113/411].u_ParamVal1 = 2000`.
- Ainz: +% Công chỉ áp cho lời nguyền do Ainz gắn; chiêu cuối chỉ kích nổ tầng có từ trước. "Tỉ lệ lời nguyền tăng 80%/100%" hiểu là tăng lên mức đó. Lv.2 dùng trọng số 30 trong `s_Script` (mô tả ghi 20%).
- `5350531` (Menethil Lv.1): mô tả ghi nhầm 71%, dùng 40% theo `src/datai`.
- Inori: "khi bắt đầu lượt" = đầu hiệp.

**Bổ sung cùng ngày**
- Trạng thái mới: `CRIT_DOWN` (Type 41), `MAGIC_GUARD_DOWN` (Type 69, Thần Thiên Trảm 45–66% giảm 10% miễn ST ma pháp; Gilgamesh `425021` 100% giảm 5–10%), `BLIND` (Type 63, chỉ dùng cho Thiên Sứ Ban Mai; `mapToStatusEffect` vẫn giữ ánh xạ cũ của Mù).
- Ainz `525113` hồi 10–18% HP tối đa của bản thân.
- Vũ Khí Độc Quyền Bậc 2 (vũ khí Lv.50): thêm 1 tầng lời nguyền ở chiêu 1: Songoku 50% (theo mô tả `TAB_Skill[15150221]`; tên buffer ghi 25%), Meliodas 25%, Orochi 50% (chỉ {Trụ Linh Khí}, không tính sau biến hình).
- Kỹ năng hoàn thiện `TAB_AidProject` (đủ 22 nhóm `1401..1422`): mốc 5/10/14 và 19/24/28, mỗi nhóm chọn 1 kỹ năng (`UIAidProjectSkill.lua`), lưu ở `aid_skills_json`, API `POST /aid/skill?starId=&index=`, đổi miễn phí. Mốc Cây Tà Ác đã chọn thay cho mốc cùng nhóm của Cây Sự Sống.
- QUY ƯỚC: "khi tấn công" tính trên từng mục tiêu trúng đòn; Mù tính một lần mỗi lần ra đòn; "Thần Ma" của `14211` dùng chung phe `CHAOS`.

**Chưa có trong trận:** Đao Lời Nguyền `10262/10263` (thuộc chế độ Mạo Hiểm chưa làm).

**Kiểm chứng:** `OriginalCurseMechanicTest` (24 test), `OriginalHeroExpansionIntegrationTest.aidSkillSelectionAndExclusiveCurseReachCombat`.

## 3ax. Vũ Khí Độc Quyền đủ bậc 0–5 và Kế Hoạch Bổ Hoàn hai cây (2026-12-22)

**Bản gốc — Vũ Khí Độc Quyền (47 vũ khí)**
- `TAB_ExclusiveGrade.u_Skill = {skillId, cấp vũ khí cần}`: kỹ năng của mọi bậc đã đạt cộng dồn; `u_Attitude` của bậc là giá trị tổng, không cộng dồn.
- `TAB_Skill.u_Attribute` của 237 kỹ năng xuất vào `original-hero-expansions.json` (`exclusive.skills`) và cộng trong `OriginalHeroExpansionService`.
- Phần "Khi thi triển..." khai báo theo `TAB_Skill.id` trong `ExclusiveSkillCatalog`, `CombatEngineService` chỉ đọc bảng đó.

**Bản gốc — Bổ Hoàn (`TAB_AidProject`, `UIAidProject.lua`, `TAB_Describe[3324]`)**
- Nút 1–14 là Cây Sự Sống (mở ở 13 sao), 15–28 là Cây Tà Ác (`TAB_GlobleValue[10388]` = 23 sao): một hành trình liên tục, chỉ số cộng dồn cả hai cây. `aid_tree` chỉ còn là trang đang xem.
- Thuộc tính 22–25 là tăng trưởng: HP/Công = giá trị/10000 × hệ số sao × hệ số đột phá × cấp; Thủ/Tốc = giá trị/10000 × cấp. Trước đây cộng thẳng giá trị thô.

**QUY ƯỚC Q30 (phần server gốc không có trong APK)**
- Mô tả và bảng hiệu ứng lệch nhau thì theo mô tả (tiền lệ Q29): Asuna Bậc 2 +20% hệ số, Tohka Bậc 2 +10% bạo và Bậc 4 +15% hệ số, Thor Bậc 2 +20% Phá Giáp, Songoku Bậc 4 hồi 10% HP khi biến hình, Orihime Bậc 2 thêm 2 mục tiêu.
- "Tăng thêm x% hệ số sát thương" = nhân hệ số với (1 + x). "Tạm thời" = chỉ trong lần thi triển đó.
- Buff/debuff từ vũ khí cộng dồn với trạng thái cùng loại từ nguồn khác; cùng một chiêu thi triển lại thì làm mới số lượt (Ichigo cộng tới 3 tầng). Giới hạn chung của engine (miễn ST tối đa 60%...) vẫn áp dụng.
- "Không thể thanh tẩy" chưa phân biệt: các phần này vẫn bị thanh tẩy / giải buff.
- "Chiến binh" của Belldandy = nghề DPS. Gojo Bậc 2 chỉ hấp thu từ phe địch, tính lại mỗi đầu hiệp.
- Asuna Bậc 3: Mất HP 20% Công mỗi lượt (`TAB_Effect[31514131]`). Nội Thương: 7% HP tối đa người gây (`TAB_Effect[33508430]`), trừ ở cuối hiệp như các loại rơi HP khác (mục 3cc).
- Mikasa Bậc 2 dùng bộ tầng tăng Công sẵn có của engine (tối đa 5 tầng, bản gốc 10).
- Tăng trưởng Bổ Hoàn cộng thành điểm phẳng ở bước hệ mở rộng, chưa được các hệ số % của trang bị / Ấn Ký nhân thêm như mục 3 của `TAB_Describe[3324]`.

Hiệu ứng nền để Saber, Esdese, Mikoto, Ishtar, Yhwach, DIO nhận đủ phần tăng tỉ lệ: xem mục 3ay.

**Kiểm chứng:** `OriginalExclusiveWeaponCombatTest`, `OriginalHeroExpansionIntegrationTest` (Bổ Hoàn hai cây, thuộc tính các bậc, không kỹ năng nào bị bỏ sót).

## 3ay. Hiệu ứng nền của 6 tướng (`SkillExtraKit`) (2026-12-22)

Số liệu đọc từ `s_Describe` của cấp đang mở (`OriginalHeroSkillAdapter.buildSkillExtras`), thời hạn theo `TAB_Buffer.LastTime`.

| Tướng | Kỹ năng | Hiệu ứng |
|---|---|---|
| Saber `43503` | `435031`, `435033`, `435034` | Excalibur bỏ qua 30–40% phòng thủ, +15–30% ST lên mục tiêu Cảm Điện · {Invisible Air} 40–72% đánh thêm 80–144% · phản kích 60% / 80% / 100% |
| Esdese `22516` | `225161`, `225163`, `225164` | 40–60% giảm 15% tốc (từ Lv.3 kèm giảm 15% Công) · Giam cầm 28–48%, +20% nếu mục tiêu bị Giảm tốc · đầu trận giảm 8–10% tốc toàn địch, +20–48% ST lên mục tiêu bị Giam cầm |
| Mikoto `42510` | `425101`, `425103`, `425104` | Cảm Điện 30–60%, 3 lượt · Choáng 30–54% nếu mục tiêu Cảm Điện, 0–30% nếu không · Phong Ấn 30–60% |
| Ishtar `41512` | `415121`, `415123` | 30–60% tăng 10–24% chịu ST vật lý, 4 lượt · 50% hấp thu 1–5% kháng bạo thành bạo kích, tối đa 5 lần |
| Yhwach `61503` | `615031`, `615033` | Ấn Ký Reishi 20–36% (−10% Công, hấp thu 5% kháng bạo) · ưu tiên mục tiêu có ấn ký và bỏ qua 50% phòng ngự, nếu không thì thi triển lại nửa hệ số; từ Lv.3 cấm hồi sinh |
| DIO `62504` | `625041`, `625043` | Khiêu khích 10–36%, từ Lv.3 phản kích 2% HP tối đa · Dừng thời gian 15–40% |

**Sửa kèm:** Saber trước đây bị nhận nhầm nội tại "+35% ST lên mục tiêu có debuff" do chữ "không mất HP" trong lời dẫn `435032`; nay dùng đúng phản kích `435034`.

**QUY ƯỚC Q31 (phần server gốc không có trong APK)**
- Chỉ hiệu ứng có `TAB_Effect.EffectOddsType = 1` (Choáng, Giam cầm, Khiêu khích, Dừng thời gian) chịu Khống Chế / Kháng Khống Chế.
- Giam cầm là `FREEZE` trong code (`TAB_Buffer` Type 56), hiển thị "Giam Cầm" từ v247.
- Cảm Điện không cộng tầng, gắn lại thì làm mới số lượt; đòn vừa gắn không tự kích. ST thêm tính như đòn ma pháp của người gây nên có thể bạo kích.
- {Kết Giới Hàn Băng} (Type 1024) không tính là {Giảm tốc} (Type 24).
- Phong Ấn: không thể bạo kích và tắt nội tại chiến đấu chung, {Invisible Air}, phần tăng ST của Esdese; các bộ nội tại riêng (lời nguyền, biến hình, Gojo, Thor) chưa bị tắt.
- Phản kích 2% HP của DIO là lượng cố định, không xét phòng ngự và bạo kích.
- "Không thể thanh tẩy" áp dụng cho Kết Giới Hàn Băng, Hấp Thụ Kháng Bạo, Ấn Ký Reishi, Dừng thời gian.

**Chưa có trong trận:** Saber `435032` (một lần chịu ST không quá 30%), Ishtar `415124` {Vương Miện Lấp Lánh}, Yhwach `615032` và `615034` (Khắc Ấn Chữ Thánh, Thánh Biệt), DIO đánh thường 2 giai đoạn và `625044`.

**Kiểm chứng:** `OriginalSkillExtraKitTest`.

## 3az. Chiến Xa và tướng Viện Quân: bày trận + trong trận (2026-12-22)

| Quy tắc | Nguồn gốc | Cài đặt |
|---|---|---|
| Icon phái = `common_(27 + HeroType)`: 28 Chiến Binh, 29 Pháp Sư, 30 Tank, 31 Hỗ Trợ | `UICallNew.lua:114`, `UIHandbook.lua:172` | `HERO_TYPE_META` trong `line.js`, `heroItemCell({ typeTex })` |
| Cụm Chiến Xa ở màn bày trận: x và tỉ lệ theo CSB, y nâng 64 so với CSB để không che hàng tướng trên (chủ dự án yêu cầu 2026-12-22); trong trận giữ nguyên CSB | `UILine.csb`, `UILine.lua:2504-2737` | `line.js` mục 5b |
| Ô Viện Quân đổi chỗ được với 5 ô chính, không trùng tướng gốc | `checkIsChange`, `haveSameConfig` | `bindSlotGestures`; `OriginalHeroFormationService` trả 400 khi trùng |
| Vào sân ở đầu hiệp sau khi có đồng đội gục, thế đúng ô đó | `TAB_Describe[2432]` | `CombatEngineService.deployPendingReinforcement` |
| Cấp sao Viện Quân cộng 1%–11% công toàn đội, 2 lượt đầu, không thanh tẩy được | `TAB_SupportAtt` → `TAB_Buffer 201001..201011`, `TAB_Skill[203001]` | `supportAtt` trong `original-support-vehicle.json`, `CombatUnit.OpeningBuff` |
| Thần Giáp Cơ cộng công / chính xác / bạo kích / kháng bạo 2 lượt đầu | `TAB_Skill[202001..202010]`, `TAB_Describe[3954..3964]` | `SupportVehicleCombatSpec.openingBuff`; không còn cộng vào chỉ số và lực chiến |
| Cường hóa Chiến Xa cộng HP / Công vĩnh viễn | `TAB_SupportUpgrade`, `UIMyHeroHelpUp.lua` | `computeVehicleAttrMap` |

- **QUY ƯỚC Q32:**
  - Bảng gốc tự mâu thuẫn: `TAB_Buffer[202001..202010].LastTime = 99` nhưng `TAB_Skill` và Luật 100 đều ghi "duy trì 2 lượt". Dùng 2 hiệp (hiệp 1 và 2).
  - Bạo kích của Garuda: `TAB_Effect[2020071]` ghi 500 (5%), chữ trong `TAB_Skill` ghi 3%. Dùng 3%.
  - "Tăng tốc độ Viện Quân, sau khi ra trận không còn hiệu lực": tốc độ cộng thêm chỉ dùng để xếp lượt ở hiệp vào sân, sau đó bỏ.
  - Nếu cả đội gục mà Viện Quân chưa vào sân thì trận chưa kết thúc. Ô có linh hồn (Thánh Linh) chờ hồi sinh thì không bị thế chỗ.
- Mở khóa Viện Quân và mốc cấp 130 của Chiến Xa: xem mục 3ce. **Chưa làm:** Viện Quân và Chiến Xa bên phòng thủ.

## 3ba. Thiên phú Liên Phát (Vật Liên / Pháp Liên) (2026-12-22)

| Quy tắc | Nguồn gốc | Cài đặt |
|---|---|---|
| Mọi đòn chủ động đều liên phát được: đánh thường, kỹ năng thường, tuyệt kỹ | `TAB_Trigger[1405..1413]` loại `{19,1}` / `{19,2}`; `report_1061` hiệp 8, 10 (đánh thường `4350301`), hiệp 3, 9 (`4350313`); `report_62504` hiệp 1, 2, 6 | `performBasicAttack`, `performActiveSkill` |
| Tỉ lệ 20 / 30 / 40 / 50% | cột `Odds` của `TAB_Trigger` (chữ mô tả hiệu ứng ghi 48%, không dùng) | `rollChain` |
| Lần liên phát còn 50%: 16.618 → 8.309, 65.168 → 32.584 | `TAB_Effect[1090211]` loại 70, 5000 | `runChain`, `effectScale` |
| Không nối chuỗi; phản kích không liên phát | hai report trên | chỉ gọi từ lượt chính của tướng |
| Mỗi lượt chỉ nổ 2 trong 3 loại Liên Phát / Truy Kích / Bạo Truy, mỗi loại 1 lần, ưu tiên Liên Phát | `TAB_Describe[1807]`, `[1818]` | `CombatUnit.canFollowUp`, `setChainReserved` |

- **QUY ƯỚC Q33** (server gốc không có trong APK):
  - `{19,x}` được hiểu là khớp `TAB_Skill.HurtType`, nên kỹ năng `HurtType = 0` (hồi máu, buff, Viêm Độn-Sasuke `535163`) không liên phát. Căn cứ: `535163` ghi rõ "không kích hoạt truy kích, liên kích". Report không có mẫu tướng hồi máu mang Pháp Liên.
  - "Khống chế giảm 50%" tính cả Choáng và Khiêu Khích của thiên phú; Truy Kích / Bạo Truy nổ trong lần liên phát cũng còn 50%.
  - Ưu tiên Liên Phát: roll trước khi ra đòn, trúng thì giữ một suất.
- **Khác bản gốc:** game gộp Vật Liên và Pháp Liên thành một thiên phú, nên tướng nào mang cũng có tác dụng. Bản gốc: Vật Liên chỉ cho đòn vật lý, Pháp Liên chỉ cho đòn ma pháp.
- Quái `TAB_Monster` mang thiên phú `6109xxx`: đã làm ở mục 3bj.

**Kiểm chứng:** `OriginalChainCastTest`, `OriginalTalentSyncTest.ultRecastRecastsAtHalfEffect`.

## 3bb. Trang bị ngoài tướng của phe địch: So Tài và Đấu Trường (2026-12-22)

| Quy tắc | Nguồn gốc | Cài đặt |
|---|---|---|
| Cả hai phe đều dùng Thần Khí, Duel Disk, Tiếp Ứng, Chiến Xa, Viện Quân | `UIFight.lua:initFightDueldisk / initFightReliefer / initFightHearten` dựng cả `atk` và `def` | `CombatEngineService.simulateVersus` + `SideLoadout`; `SocialService.sparWithPlayer` |
| HUD phe địch: `Panel_artifact_enemies`, `Image_help_other`, `Panel_enemy_duel`, `Panel_help_other_hero / _effect` | `UIFight.csb` | `sideHud.foe`, `mountVehicleSide(true)` trong `battle.js` |
| Hiệu ứng phe địch lật ngang (`isFlipX = -1`), lá bài bay từ `Panel_enemy_card` | `Weapon.lua`, `Dueldisk.lua`, `Hearten.lua` | cờ `isFoeCast` |

- Nguồn phe địch trong sự kiện có hậu tố `:E` (`SUPPORT:103:3:E`, `DUEL_CARD:3110:4:0:E`, `ARTIFACT:1:E`, `VEHICLE:236:1:E`); Viện Quân địch có id `E_RELIEF`. Báo cáo trận thêm `enemyVehicle`, `enemyReinforcement`, `enemyLoadout` (null khi đánh quái).
- **QUY ƯỚC Q34:** khi hai phe cùng nổ một loại trong hiệp thì phe tấn công trước, phe thủ sau. Không có report gốc nào chứa Duel Disk hai phe để đối chiếu.
- **Đấu Trường:** đội thủ của người chơi thật mang đủ trang bị (`BuiltOpponent.loadout`); Viện Quân lấy từ đội thủ đã lưu (`original_mode_lineups` loại 6), không xếp thì không có. Người chưa lưu đội thủ riêng thì dùng Viện Quân của đội chính. Bot không có trang bị ngoài tướng.

**Kiểm chứng:** `BothSidesLoadoutCombatTest`, `Group3SocialApiIntegrationTest.sparUsesTheOpponentsSupportDuelDiskAndReinforcement`, `OriginalArenaApiIntegrationTest.realDefenderBringsSupportDuelDiskAndItsOwnReinforcement`.

## 3bc. Nội tại dạng buff riêng của tướng (`HeroPassiveKit`, `HeroPassiveEngine`) (2026-12-22)

Rà 74 nội tại có `s_Script` (`TAB_Skill.Type = 3`) của 97 tướng. 24 nội tại dưới đây trước đó chưa có tác dụng, nay đọc số liệu từ `s_Describe` của cấp đang mở:

`135094` Maple, `225134` Tanjiro, `225154` Shana, `245114` Rem, `335083` Akuma, `415124` Ishtar, `415142`/`415144` Tohka, `415182`/`415184` Luffy, `425024` Gilgamesh, `435174` Asuka (phần phòng ST khác thường), `445164` Orihime, `515152` Iori (phần thủ), `535164` Sasuke, `544013` Kaneki, `545064` Homura, `545142` Inori, `545184` Bayonetta, `615032`/`615034` Yhwach, `625044` DIO (hút HP toàn đội, HIGH), `635014` Rimuru (trừ hồi sinh), `645022` Kaguya.

**QUY ƯỚC Q35**
- Trigger `{12}` = đầu hiệp. Bản gốc gắn lại buff `LastTime = 1` ở mỗi trigger `{12}` kể cả với buff ghi "đến khi trận đấu kết thúc" (Gilgamesh `42502481`), nên 1 lượt của các buff này kéo dài hết hiệp, không hết ngay khi tướng ra tay xong.
- `TAB_Buffer.Flag` 0 / 3 = không thể xua tan / thanh tẩy → `CombatUnit.putAura`; Flag 1 / 2 → trạng thái thường.
- `$101` (Sasuke) = bản thân + đồng đội công cao nhất không tính bản thân.
- Rimuru: xem mục 3ci (đã làm lại).
- Yhwach thu hồi linh hồn: cộng 2 × X% công của từng đồng đội cho bản thân, đồng đội không bị trừ công (bảng gốc không ghi rõ).
- Luffy: Haki trừ 1 lần trên tổng sát thương của mỗi chiêu lên anh ta (backend tính gộp các hit).
- `[Chúc Phúc Ngai Vàng]` của Luffy: trigger gốc xét đội có hero `41512` hoặc `41514`.

**Sửa kèm:** DIO `625044` trước đây bị nhận nhầm là "tăng ST lên mục tiêu có debuff".

**Đợt 2 (cùng ngày):** `115134` Levi, `115144` Saitama, `125154` Angemon, `315104` Akame, `315174` Kirito, `325164` Hiei, `335084` Akuma, `425094` Kurumi, `425151`/`425154` Lelouch, `435032` Saber, `445064` Belldandy, `445074` Athena, `445084` Madoka, `515074` Hades, `515091`/`515094` Sesshomaru, `515124` Ma Vương, `515154` Iori, `524033` Sebastian, `645024` Kaguya, phần còn lại của `625044` DIO và `635014` Rimuru, KN1 `435011` Valkyrie.

- Đòn lan (TAB_Effect Type 103) = % sát thương trung bình vừa gây, sang mục tiêu ngẫu nhiên chưa trúng đòn; không kích hoạt hiệu ứng trúng đòn.
- FE đòn lan (`42509410`–`80`, mã diễn hoạt 0; report gốc ghi `byeffectid` = hiệu ứng sát thương của chiêu): trừ HP cùng nhịp trúng đòn của chiêu, không có động tác hay hiệu ứng trúng đòn riêng, theo `Hero:runChufaEffectById`. Phản Thương (Type 88), nổ Ấn Ký Sứ Đồ (Type 52), Cảm Điện cũng mã diễn hoạt 0 → chỉ hiện số. Đòn đánh thêm thật (Truy Kích, Bạo Truy, Invisible Air, Banned) phát trọn động tác đánh thường.
- Trần sát thương của Saber / Lelouch áp cho tổng sát thương của một chiêu lên họ, sau chia sẻ (backend tính gộp các hit).
- "Tấn công đầu tiên ở phe ta" (Saitama) = tốc độ cao nhất phe, theo trigger gốc `{21,1,1}`.
- Banned của Iori: theo mô tả 30% (script ghi 25%).
- Freyja: mỗi đợt mục tiêu Geass tử vong phát 1 lần ở cuối lượt, dù chết nhiều mục tiêu cùng lúc.
- Kaguya: mỗi đồng đội hồi X% tổng sát thương chủ động của lượt vừa rồi. Tử Vong Duyên Trì giữ HP ở 1 và ghi nợ phần âm, hết hiệp chưa hồi đủ thì tử vong.
- Rimuru hồi sinh: xem mục 3ci (đã làm lại).
- DIO trộm công: mục tiêu mất đúng phần công đó đến hết hiệp; Nội thương = 7% HP tối đa của DIO.

**Sửa kèm:** `TAB_Buffer` Type 40 tên "Tăng miễn S.Thương" trước đây bị ánh xạ thành Tăng Thủ; nay là Miễn Sát Thương (`13509`, `23405`, `23508`, `23509`, `33405`, `43501`, `53505`).

**Đợt 3 (cùng ngày) — thay các nội tại trước đây chỉ nhận diện theo từ khóa:** Mikasa `115124`, Ayanami Rei `145114`, Ichigo `215124`, Killua `224073`, Marisa `225144`, Kenshiro `315114`, Asuna `315144`, Kakashi `325154`, Tsunade `345094`, Valkyrie `435013`, Beerus `515084`.

- Rei: mỗi địch mang tối đa 10 tầng (Coexist 5/10); công của Rei tính trên tổng tối đa 10 tầng.
- Ichigo: trigger `{4,1}` = chỉ sau kỹ năng, không tính đánh thường (so với `{4,2}` của Madoka); mỗi lần là một lớp 2 lượt riêng (CoexistType 2).
- Kenshiro: trigger `{2}` + điều kiện nghề 4 nên hút HP mỗi khi đánh trúng Hỗ Trợ, không cần hạ gục.
- Beerus: buffer là tăng công (TAB_Effect Type 3), cộng tầng không giới hạn, giữ sau hồi sinh.
- Tsunade: tính ST bạo kích của cả đội trong lượt vừa rồi, không tính phần vượt quá máu còn lại.
- "Mất HP" (TAB_Buffer Type 21) = Mất HP, Thiêu Đốt, Nội Thương.

**Sửa kèm:** Titania phản kích đúng 70% (trước nhận nhầm 50%); Jotaro phản kích bỏ qua né và chắc chắn bạo lên Chiến Binh; Asta không còn bị cộng đôi 10% ST lên mục tiêu Thiêu Đốt.

**Còn nhận diện theo từ khóa (số liệu đã khớp mô tả):** phản kích của Titania / Jotaro / Saber, Songoku `515024`.

**DIO `62504` — đối chiếu `report_62504`:**
- Đánh thường `6250401` có script `$24` = địch HP thấp nhất, 100% công, 5 nhịp (96 tướng còn lại đều là `$2` hàng trước).
- Nội thương + trộm công (trigger `{2}`) kích hoạt cả khi đánh thường (hiệp 4, 8), không riêng kỹ năng như câu mô tả.
- Trảm sát hút máu theo trọn sát thương (hiệp 7: 176.923 → hồi 35.384 = 20%); Nội thương = 7% HP tối đa của DIO (203.916 / 2.913.091), khớp report.
- "Đánh thường 2" (`TAB_Effect 62504510`: ST thực bằng 8% HP tối đa của mục tiêu) có trong report, nhưng trong bảng hiện tại không kỹ năng, buffer hay trigger nào gọi tới và mô tả cũng không nhắc → coi là bản cũ, **không làm**. Diễn hoạt cùng số `TAB_EffectPerfor 62504510` nay thuộc phản kích Quỷ Hút HP (`62504132`).
- FE: `effects.json` thêm `counter` (`62504510`, superskill) và `execute` (`62504415`, superskill2) cho DIO; `specialPerf` trong `battle.js` chọn theo tên đòn.

## 3bd. Màn chi tiết tướng và Kế Hoạch Hoàn Thiện theo bản gốc (2026-12-22)

**Màn tướng (`UIMyHero.csb`, `UIMyHero.lua`)**
- Tọa độ, cỡ chữ, nhãn lấy nguyên từ CSB; `heroes.js` / `hero-expansions.js` không tự đặt vị trí nữa. Timeline `windows_action_0..5` chỉ trượt bảng trái từ x = −360 về 0.
- `drawBtns`: Thức Tỉnh ẩn từ 13★; Thiên Phú / Bảo Khí từ 6★; Giải Phóng 13★–22★; nút phía dưới dồn lên khi Thức Tỉnh ẩn. Trang đang mở bị ẩn thì về Dưỡng.
- Trùng Sinh chỉ ở Dưỡng, Phụ Linh ở Trang Bị (≥ 10★), Hoàn Thiện ở Thiên Phú (≥ 13★). Vũ Khí Độc Quyền và Tùy Tùng ở mọi trang.
- "Thẻ Trung Tâm" (`uieffect_107`) chỉ hiện khi người chơi dưới Lv.150 (`TAB_GlobleValue[10383]`); từ Lv.150 là huy hiệu Tùy Tùng (đen khi tướng Quality ≥ 15 chưa đủ 18★).
- Mắt xích giữa màn (`Panel_resonance_hero` / `_equip`) = tướng gốc / tướng thừa kế của Kế Thừa Trang Bị.

**Kế Hoạch Hoàn Thiện (`TAB_AidProject`, `UIAidProject*.lua`)** — FE `screens/aid-project.js`, 4 màn CSB gốc, cột "Hoàn thiện +N" = `UIMyHero:drawGiftAid`.
- `u_Consume1 {0, 6, n}` = n bản thể 6★ của chính tướng đó, ở nút 5 / 10 / 14 / 19 / 24 / 28 (1, 1, 2, 1, 1, 2). Trước đây server bỏ qua.
- Giải Ước Cao Cấp, tướng bị làm phôi, Hiến Tế: trả `SelfNum` bản thể `SelfStar`★ và `u_ItemReturn` (đã cộng dồn) của nút đang đứng, tiến độ về 0 (`TAB_Describe[3324]` mục 6, `OriginalAidRefundService`). Đổi Khế Ước giữ nguyên cấp hoàn thiện (`TAB_Describe[4454]`).

**QUY ƯỚC Q36**
- `Panel_force` (Máy Dẫn Lực) trong CSB bản Việt nằm ngoài màn hình (x = −1029) nên đặt vào ô trống cạnh Totem.
- Tùy Tùng: bản gốc còn đòi Tháp Cộng Hưởng Lv.360; ở đây chỉ xét cấp người chơi và sao.
- Trang Bảo Khí giữ 2 nút "Tháo hết" / "Mặc nhanh" của bản web thay cho Sổ tay / Thám hiểm / Cửa hàng.
- Bộ phận Hoàn trả của `UIAidProject` (`reader.award`) không có dữ liệu trong APK nên chưa làm.

## 3be. Bố cục màn trận đánh theo UIFight gốc (2026-12-22)

- Chân tướng = `Panel_hero_1..18` của `UIFight.csb`; cụm HP / cấp / hệ / buff đúng kích thước và cao độ cố định của `Hero.csb` `Panel_title`, thanh HP hai phe cùng màu xanh.
- Thần Khí đứng chờ bằng Spine `sanim_<RoleShapesID>` (`Weapon.lua`), tung chiêu thì chạy `att`; thiếu file Spine thì dùng icon cũ.
- Thanh chức năng `UIMainHome` hiện suốt trận (`needshow`), bấm vào thì đóng trận rồi mở màn đó; ẩn khi ra màn kết quả.
- Ẩn dải tên trận, nút Thoát, nút loa. Nút: "Xem", "Tăng tốc" / "Đang tăng tốc", "Bỏ qua".
- Ô Duel Disk: 4 hiệp đầu sáng, dùng xong tối và đếm 3 → 1 (`dueldiskSkilling`).
- Ảnh nền theo `TAB_FightGround.Ground`: nơi gọi `playBattle` truyền `ground` = mã loại trận.

**QUY ƯỚC Q37**
- Bản game đang chạy đặt Thần Khí, Chiến Xa / Viện Quân và thanh Lượt thấp hơn CSB trong APK; tọa độ đo từ ảnh trận gốc chủ dự án gửi (`ARTIFACT_PANEL_POS`, `RELIEF_POS`, `ROUND_BAR_BOTTOM`).
- "Đang tăng tốc" chạy đúng 1.5 lần theo `UIFight.lua` `playSpeedScale = {1,1.2,1.5}` (nút chỉ chuyển giữa nấc 1 và 3).
- Số lượt tối đa vẫn là 15 theo `CombatEngineService.MAX_ROUNDS`; bản gốc `TAB_FightGround.Round` đa số là 20.

## 3bf. Chi tiết người chơi khác theo UIChatAdd gốc (2026-12-22)

- Bấm vào người chơi ở Bảng Xếp Hạng, Đấu Trường, Chat, Bạn bè, Guild mở `UIChatAdd` (FE `screens/player-detail.js`); nút Profile mở `UISpace`.
- API `GET /api/original/players/{id}/view` (`OriginalPlayerViewService`): guild, khung, hình tượng, Chiến Xa, Duel Disk, Thần Khí, Tiếp Ứng, quan hệ bạn bè.
- Đội hình `LinueupLook` loại 1 / 6 / 9 / 15 / 19 / 35, chỉ liệt kê đội đã lưu; xếp theo sao, lực chiến giảm dần, Viện Quân đứng cuối. Lực chiến dùng `buildModeFormationTeam`, trùng số ở sảnh.

**QUY ƯỚC Q38**
- Ẩn nút "DS Đen" vì dự án chưa có danh sách đen; nút "Chat" với bạn bè mở kênh Thế Giới vì chưa có kênh riêng.
- Nút "So tài" đánh ngay, chưa đòi đội hình so tài riêng (loại 35).

## 3bg. Chi tiết tướng của người chơi khác theo UISpaceHeroMessage gốc (2026-12-22)

- Bấm vào tướng ở Chi tiết người chơi → FE `screens/player-hero.js`, API `GET /api/original/players/{id}/heroes/{instanceId}`. Chỉ xem được tướng đang nằm trong đội hình đã lưu.
- Trang bị / Ấn Ký / Thiên Phú / Bảo Khí tính cả Kế Thừa Trang Bị (`OriginalHeroLoadoutService.viewLoadout`), không trả về kho đồ. Chỉ số dùng chung công thức với màn tướng của chính họ (`statsOf`).
- Bảo Khí và Hoàn thiện từ 6★. Ô Hoàn thiện: kỹ năng Cây Tà Ác đã chọn thay ô cùng vị trí của Cây Sự Sống.

**QUY ƯỚC Q39**
- Bấm Ấn Ký, Bảo Khí, Totem, Máy Dẫn Lực, Vũ Khí Độc Quyền, Stand mở bảng thông tin chung (`openInfoTips`) thay cho các bảng riêng của bản gốc.
- Nhãn hạng Tùy Tùng "Grand No.x": có từ v283, mục 3ct.

## 3bh. Bảng Xếp Hạng theo UIRank gốc (2026-12-22)

- `UIRank`: 5 thẻ theo thứ tự `UIRank.lua` (Lực chiến, Ải, Tháp, Guild, Đấu Trường), mỗi thẻ một ảnh `ui_rank_1..5`.
- Mỗi bảng một màn riêng: `UIFightRank`, `UILevelRank`, `UITowerRank` (cả Cung Hades), `UITowerRaceRank`, `UIGuildRank`, `UIArenaRank`. Có bục top 3 (sbody scale 0.3), nền hàng `rank_black_1..4`, dòng "Bản thân". `UIRankShow` chỉ còn dùng cho danh sách người đạt mốc trong `UIRankReward`.
- `RankEntryDto` thêm `avatarFrameIcon`, `modelId`, `valueText`, `guild`; `RankBoardDetailDto` thêm `me`. Nút Xếp Hạng Ải ở màn treo máy mở chung `openRankDetail('CAMPAIGN')`.

**QUY ƯỚC Q40**
- Bảng Guild xếp theo tổng lực chiến thành viên (bản gốc sắp ở server, client chỉ hiện "Tổng lực chiến"); bằng nhau thì theo cấp, EXP. `RankService` chỉ tính lực chiến đầy đủ cho 60 người chơi cấp cao nhất và chính mình, người ngoài nhóm đó tính 0.
- Mốc thưởng: người đạt mốc lấy từ bảng hiện tại (tối đa 5 người, theo hạng) vì dự án không lưu thời điểm đạt mốc.
- Bảng Tấn Công Thứ Nguyên không có trong bản gốc, mượn khung `UIFightRank`. Tab liên server chỉ báo chưa mở.

## 3bi. Màn chờ trước trận theo UILoading gốc (2026-12-23)

- `screens/battle-loading.js` phủ `UILoading.csb` lên sân đấu cho tới khi tướng, trang bị và hiệu ứng nạp xong, rồi mở một lượt. Ảnh nền `loding_bg_1..5` theo `TAB_LoadingPic`, câu mẹo theo `TAB_Loading`.

**QUY ƯỚC Q41**
- Bản gốc chỉ dùng `UILoading` lúc đăng nhập; vào trận không có màn chờ vì tài nguyên nằm sẵn trong máy. Bản web phải tải nên mượn màn này cho mọi trận.
- Đội mình nạp sẵn ở sảnh, đội địch nạp khi người chơi xem đối thủ (`warmTeam` / `warmFoes`). Lúc vào trận chỉ chờ đủ hai đội và 3 lượt ra chiêu đầu (tối đa 8 giây); phần sau nạp dần theo thứ tự ra chiêu trong biên bản trận (`battle-preload.js`). Bản gốc nạp từng chiêu lúc tung vì đọc thẳng từ máy.
- Giữ sân khấu Spine giữa các trận như `SkeletonCache` / `GameEffect` gốc, nhưng mức giữ ảnh là 160 MB (điện thoại) / 384 MB (máy tính) thay vì khoảng 2 GB, và tự dọn sau 30 phút không đánh. Khi đang xem đối thủ được giữ tới 256 / 512 MB. `Text_dec` hiện phần trăm thay chữ "Loading".

## 3bj. Rà soát 48 thiên phú và thiên phú của quái (2026-12-23)

| Thiên phú | Nguồn gốc | Cài đặt |
|---|---|---|
| Hộ Mệnh hồi sinh còn 1% HP (trước là 10%) | `TAB_Effect[1091310]` `{1,1,18,100}` | `TalentCode.GUARDIAN_LIFE` |
| Chậm Chạp, Kiên Cường, Thần Xá, Xua Hồn IV: % trên tổng chỉ số, chỉ khi vào trận | `TAB_Skill` không có thuộc tính; `TAB_Effect` loại 3 / 7 / 15 | `StatCalculatorService.applyInBattleTalents`, gọi cuối cùng trong `CombatTeamBuilderService`; chỉ số màn tướng không đổi |
| Hồi Âm, Giáng Lâm chạy với mọi nguồn hồi sinh, gồm Asta và Akuma | `TAB_Trigger[1518..1525]` loại `{18}` | `startReviveAuras` |
| Quái dùng thiên phú `6109CCG` (CC = chip, G = cấp) | `TAB_Monster.u_SkillID` | `TalentCode.ofMonsterSkill`, `OriginalMonsterBattleService.monsterUnit` |

- Chỉ số `u_InitialAttribute` của quái chưa gồm thiên phú: 6.729 quái mang Kháng Bạo đều có thuộc tính 103 = 0.
- Vật Liên trên quái chỉ chạy với quái vật lý, Pháp Liên chỉ chạy với quái ma pháp.

**QUY ƯỚC Q42**
- Viện Quân nhận Miễn S.Thương, Anh Dũng, Chuyên Chú, Khiên lúc vào sân; bảng gốc không ghi rõ mốc này.
- Giảm Tốc nhân hệ số Khống Chế / Kháng Khống Chế như Khiêu Khích, vì cùng `OddsType = 1` trong `TAB_Trigger`; khi Liên Phát thì tỉ lệ cũng còn một nửa.

**Kiểm chứng:** `OriginalTalentIntegrityTest`, `Talent48CatalogAndStatRegressionTest`, `Talent48CombatTriggerTest` (đánh trận thật, đo đủ 48 thiên phú × 4 cấp).

## 3bk. Bảo Khí theo bảng gốc: chỉ số, 12 bộ, tẩy / ghép / đổi / bán (v232, 2026-12-23)

Thay phần Bảo Khí của mục 3o (Q23 ý 1) và 3ac: công thức chỉ số tự đặt, 4 bộ gộp, tẩy 50/200 KC, ghép tốn Vàng, đổi 100 KC đều không đúng bảng gốc.

| Phần | Nguồn gốc | Cài đặt |
|---|---|---|
| Chỉ số cố định + ngẫu nhiên + bộ | `TAB_Treasure.u_BaseAtt`, `u_RandomAtt`, `TAB_TreasureSuitAtt` | `OriginalC10Catalog.treasureAttrMap` → `applyOriginalAttrMap` trong `OriginalHeroStatCalculatorService` |
| Sao của bộ = món thấp sao nhất cùng bộ | `UIMyHeroTreasureAdd.lua` (`merge`) | `OriginalC10Catalog.suitsOf` |
| Kỹ năng bộ 4 món `1205x..1212x` | `TAB_Skill` | `TreasureSuitKit`, gọi từ `CombatEngineService`; có cả Viện Quân, đồ kế thừa, đối thủ So Tài / Đấu Trường |
| `TREASURE_WASH` / `REPLACE` | `u_Wash`, `TAB_TreasureRule.u_WashCost` (50 / 200 KC khi khóa 1 / 2 dòng), `UITreasureWash.lua` | `POST /relics/{id}/wash?lock=0,1`, `/replace` |
| `TREASURE_SYNTHESIS` | `u_Synthesis` (1050 + 1051), `UIEquip.lua` | `POST /relics/{id}/synthesize?fodders=&keep=id:dòng` |
| `TREASURE_EXCHANGE` | `u_Exchange`, `UITreasureChoose.lua`: Hoàn Mỹ, cùng sao, mọi bộ và ô | `GET /relics/{id}/exchange-targets`, `POST /exchange?targetConfigId=` |
| Bán | `u_Sell` + 100% `u_Wash` × số lần tẩy (`TAB_Describe` 2778) | `POST /relics/{id}/sell` |

- `RelicInstance.originalConfigId` là nguồn sự thật; `setType` / `grade` chỉ để tương thích hệ cũ. Cột mới `props`, `pending_props` dạng `id:trị số:số lần tẩy;...`.
- Màn hình: `screens/relic-popups.js` (`screens/treasure.js` là Tầm Bảo).

**QUY ƯỚC Q43** (phần server gốc không có trong APK)
- Trị số sau n lần tẩy = `AttMin + n × WashAtt / 10000`, nhân ngẫu nhiên `RandomMin..RandomMax`, chặn ở `AttMax`; khoảng 22 lần là tối đa. Mức hoàn thiện không giảm, kể cả khi đổi loại. Tẩy mà không lưu thì mất kết quả lần đó, số lần tẩy của món vẫn tăng.
- Ghép: giữ loại và mức hoàn thiện của dòng đã chọn, số lần tẩy cộng cả 3 món. Món chính được phép đang mặc.
- Đổi: rút lại loại thuộc tính (màn gốc ghi "chuyển hóa xong cài lại thuộc tính ngẫu nhiên"), giữ mức hoàn thiện và số lần tẩy. Đang mặc thì chỉ đổi trong cùng ô.
- Bảo Khí có từ trước: dòng phụ cũ giữ loại và mức hoàn thiện, dòng thiếu rút cố định theo id nên không đổi giữa các lần đọc.
- `1209x`: HP tối đa là của người mang bộ. `1211x`: trần 1,2 × Công của người đánh. `1212x`: tính theo lượng trị liệu trước khi trừ phần quá máu, chỉ kỹ năng chủ động mới kích. "Mỗi lượt" của `1210x` và Chúc Phúc Thiên là mỗi hiệp.
- Chưa chặn cấp mở (Lv.105 + thế giới 110 hoặc Lv.110) và tướng 6★ ở API mặc Bảo Khí.

**Kiểm chứng:** `OriginalTreasureRulesTest`, `F11OriginalTreasureAndLuckyIntegrationTest`.

## 3bl. Nguồn Bảo Khí: Trận Chiến Chén Thánh, Kho Báu Đế Vương, Cửa Hàng Bảo Khí (v234, 2026-12-23)

Bản gốc có đúng ba nguồn (`TAB_Describe` 2619). Dữ liệu xuất bằng `art-src/tools/hvbv_grail_export.py` → `original-grail.json`, thêm 156 DropID vào `original-drops.json`.

| Phần | Nguồn gốc | Cài đặt |
|---|---|---|
| Chén Thánh: 36 chương × 10 ải, ải 10 có 2 đội; 2 lượt/ngày, mua thêm 2 lượt × 100 KC; thua không mất lượt; càn quét cần đủ 3 sao; rương 10 / 20 / 30 sao | Luật 72, `UIWar.lua`, `UIWarMain.lua`, `UIWarReward.lua`, `UIWarEnd.lua` | `GET /grail/war`, `POST /war/{chương}/{ải}/challenge`, `/sweep`, `/war/buy`, `/war/{chương}/box/{ô}` |
| Kho Báu: miễn phí 1 lần/ngày; Chìa Khóa `1060` (1 / 10) rồi KC 100 / 900, tối đa 20 lượt KC/ngày; rương 20 / 50 / 70 / 100 | Luật 76, `UITreasureFete.lua` | `GET /grail/fete`, `POST /fete/draw?count=`, `/fete/box/{ô}` |
| Cửa hàng 12 bộ, trả Mảnh Bảo Khí `1058` | `UITreasureShop.lua` | `GET /grail/shop/{bộ}`, `POST /shop/goods/{id}/buy?count=` |
| BXH tổng sao | `UIWarRank` | `GET /api/ranks/GRAIL` |

- Mở ở Lv.110, hoặc Lv.105 khi cấp thế giới đạt 110. Bảng mới: `original_grail_states`, `original_treasure_draw_logs` (có xóa trong `GuestCleanupService`).

**QUY ƯỚC Q44** (phần server gốc không có trong APK)
- Ải Boss đánh hai trận riêng, mỗi trận vào đủ đội hình và đầy máu; mục tiêu sao phải đạt ở cả hai trận.
- Sao cộng dồn qua các lần đánh. Đánh lại ải đã vượt nhận `ResDrop` như càn quét. Chỉ thắng mới trừ lượt.
- Bảo hiểm Kho Báu: 15 lượt ra Ưu Tú trở lên, 25 lượt ra Hoàn Mỹ; trùng lúc thì ưu tiên Hoàn Mỹ. Nhận đủ 4 rương thì trừ 100 lượt tích lũy.
- Ghi chép toàn server chỉ gồm vật phẩm `IsValue = 1`.
- Nút Chiến Lệnh Chén Thánh ẩn vì chưa có sự kiện nạp này.
- Gói Trọn Bộ Bảo Khí Tự Chọn (Shop Đặc Biệt, 1.000 KC, chủ dự án yêu cầu) không có trong bản gốc: chọn 1 trong 12 bộ, nhận 4 món Hoàn Mỹ 1 sao; đổi ở hằng `TREASURE_SET_*` trong `SpecialShopService`.

**Kiểm chứng:** `OriginalGrailIntegrationTest`, `SpecialShopIntegrationTest`, `RankApiIntegrationTest`.

## 3bm. Dẫn đường tân thủ theo Nhiệm Vụ Chính (v235, 2026-12-23)

- Chuỗi việc: 57 `TAB_MainTask`, lời thoại `TAB_Guide` / `TAB_GuideTask`; thanh nhiệm vụ `UICity.Panel_task`, thoại `UIGuide.csb`, tay chỉ `uieffect_61`, nút bỏ qua `guide_jump.png`.
- `core/journey.js` (chạy), `core/journey-routes.js` (đường đi theo `Type`), `core/journey-growth.js` (chọn việc nâng cấp cho đội). Mỗi nhịp chỉ vào bước xa nhất đang bấm được, nên lạc màn vẫn dẫn tiếp.
- Nhiệm Vụ Chính 20 (Phái Cử) tính xong ngay khi phái đi, theo `TAB_GuideTask` 5110 → 5111; nhiệm vụ ngày loại 9 giữ như cũ.
- Khóa chức năng theo cấp ở Thành Chính được vẽ lại khi lên cấp (trước đây phải tải lại trang).
- `openRewardModal` trả lời cả khi đóng bằng Esc (trước đây khóa mọi thao tác sau đó).

**QUY ƯỚC Q45** (khác hoặc không có trong bảng gốc)
- Tự dẫn (khóa màn, chỉ bấm được nút đang chỉ) tới khi qua ải 30; sau đó bấm thanh nhiệm vụ mới dẫn và không khóa. Gốc phân theo `JumpType`.
- Nút bỏ qua hiện sau 4 giây (gốc 10 giây), chỉ bỏ nhiệm vụ đang dẫn.
- Ô tích "Bỏ qua tất cả hướng dẫn" (v256, không có trong gốc) ở thoại Emi, lớp tay chỉ và thẻ từng chức năng: tắt `guide_enabled`, gồm cả dẫn đường. Mở lại ở Cài đặt; "Xem lại từ đầu" cũng tự bật lại.
- Việc chưa làm được (chưa đủ cấp mở, chưa có tướng đủ điều kiện phái, có bạn, đăng nhập 2 ngày, Khiêu Chiến Giới Hạn) nhường chỗ cho việc kế; bấm 4 lần không tiến triển thì để lại, thử lại sau 2 nhiệm vụ.
- Thua ải hoặc nhiệm vụ đòi lực chiến: dẫn đi nâng cấp theo thứ tự đủ người → trang bị → tăng cấp / tiến bậc → Ấn Ký → Thiên Phú → Bảo Khí → triệu hồi 1 lần. Thua ải thì sau 6 việc quay lại đánh.
- Bài thêm ngoài chuỗi, chỉ hiện khi làm được ngay: đưa tướng mới vào đội, Ấn Ký, Thiên Phú, Bảo Khí, Tháp Cộng Hưởng (`jr_*` trong `completed_guides_csv`).

## 3bn. Màn đăng nhập và sửa hiệu ứng trận (v236, 2026-12-23)

**Đăng nhập** theo `UILoginMain.lua` / `UILoginMain.csb`: nền `images/login_bg.png`, hoạt ảnh `uieffect_130`, nhạc `login`. Hiện trước khi gọi API nào của game.

| API | Việc |
|---|---|
| `GET /api/auth/session` | Trạng thái phiên, không tạo hồ sơ Khách (khác `/me`) |
| `POST /api/auth/token` | Cấp mã ghi nhớ cho tài khoản đang đăng nhập |
| `POST /api/auth/token/login`, `/token/revoke` | Đăng nhập bằng mã; hủy mã |

- Bảng mới `account_login_tokens` chỉ lưu SHA-256 của mã; gắn với tài khoản chứ không với hồ sơ Khách nên không cần xóa trong `GuestCleanupService`.
- Trình duyệt giữ `localStorage.hvbv_login` = `{username, token}` hoặc `{username, guest}`; không giữ mật khẩu.

**QUY ƯỚC Q46** (phần server và nút không có trong APK)
- Nút Chơi khách nhân bản từ `Button_login_show`. Bản gốc đăng nhập qua SDK nên không có.
- Mã sống 30 ngày, tính lại mỗi lần dùng (`academy.auth.remember-for`), tối đa 10 thiết bị mỗi tài khoản. Đổi mật khẩu thì hủy mã của mọi thiết bị.
- Ô chọn server hiện tên tài khoản. Ẩn: thông báo, dọn dẹp, CSKH, ngôn ngữ, khu vực, giấy phép.

**Trận đấu**
- `TAB_Skill` 1401..1406 ghi "Khi tấn công", không phân biệt loại đòn → phản kích, truy kích, đánh thêm, Bạo tẩu, Freyja đều kèm (`applyAidOnExtraAttack`). Sát thương theo lượt, phản thương, nổ ấn ký thì không.
- Mikasa `115121` {Bình tĩnh} (`TAB_Buffer` 11512110..180) → trạng thái `CALM`: bạo kích + miễn S.Thương theo cấp, miễn khống chế, 2 lượt; trước đây chiêu này không có tác dụng gì ngoài thanh tẩy 1. "Thanh tẩy tất cả hiệu quả debuff" giờ xóa hết.
- Hiệu ứng theo `TAB_Buffer.u_BuffEffect` / `BuffPoint`: `CALM` 35/3, `DAMAGE_SHARE` 17/3, `DAMAGE_GUARD` 32/2, `SHOCK` 16/3, `SEAL` 19/3, `REISHI_MARK` 44/3, `TIME_STOP` 49/2, `INNER_BLEED` 4/2. Icon `buff_85` của Hiệp Trợ không có trong `buff.plist` nên dùng `buff_49`.
- Kết Giới là hào quang toàn đội nên cả đội cùng hiện tới khi người cuối cùng hết lượt.
- Thor / Belldandy của đội máy và quái trước đây thiếu Hiệp Trợ và phần hồi HP khi Kết Giới tan; Songoku, Asta, Orochi, Asuka của đội máy trước đây không biến hình, và mọi tướng đội máy thiếu nội tại chung `CombatPassiveType` (`BotHeroTransformTest`).

**Kiểm chứng:** `LoginTokenIntegrationTest`, `AidOnAttackCombatTest`.

## 3bo. Thần Khí Ảo Hóa, nhiệm vụ mở khóa Thần Khí, sửa kỹ năng Thần Khí trong trận (v237, 2026-12-23)

Dữ liệu xuất bằng `art-src/tools/hvbv_artifact_skin_export.py` → `original-artifact-skins.json`, thêm DropID 29100 vào `original-drops.json`.

| Phần | Nguồn gốc | Cài đặt |
|---|---|---|
| Kích hoạt 6.000 Huyễn Hồn Thần `1054`; tăng cấp 1 → 5, mỗi cấp 1.000 `1054` hoặc 100 Ảo Hồn khuyết thiếu `1134` | `TAB_ArtifactTrans`, `UIMagicMagically.lua` | `GET /artifacts/skins`, `POST /skins/{loại}/activate`, `/level-up?cost=0,1` |
| Mang / hủy ảo hóa; mỗi hình chỉ ở trên một Thần Khí | `ARTIFACT_SKIN_CHANG` | `POST /artifacts/{id}/skin?type=` (0 là hủy) |
| Thuộc tính cộng cho toàn đội ngay khi mở, cộng dồn nhiều Ảo Hóa | `s_TransDes` | `OriginalArtifactSkinService.attrs` → `computeTeamAttrMap` |
| Trong trận: đổi tên, hình `sanim_`, hiệu ứng; kỹ năng giữ của Thần Khí gốc | `Weapon.lua`, `TAB_EffectPerfor` 60006..60014 | thẻ nguồn `ARTIFACT:<id>:<hình>[:E]`, `ARTIFACT_SKIN_FX_TABLE` trong `battle.js` |
| Mở Thần Khí: 4 nhiệm vụ mỗi món, mỗi nhiệm vụ 50 KC, nhận đủ thì tự mở, mở lần lượt | `TAB_ArtifactOpen`, `UIMagic.lua`, `UIMagicShow.lua` | `POST /artifacts/{id}/tasks/{taskId}/claim`, `/unlock` |

- Cung Xạ Thủ giảm **chính xác** 5% → 20% (trước đây cài nhầm thành giảm thủ).
- Chỉ giảm chính xác và choáng chịu Kháng Khống Chế (`TAB_Trigger.OddsType` = 1); Thiêu Đốt và giảm công thì không.
- `original-artifacts.json` để trống tên thuộc tính và client hiểu sai `Percent` = 1 là phần trăm; nay lấy tên từ `TAB_Attribute`, chỉ `Percent` = 2 mới là phần trăm.
- Loại 2 (Tessaiga theo nhiệm vụ) có `Ifhide` = 0 nên không hiện, giống client gốc. Cột mới `original_artifact_states.skins_json`.

**QUY ƯỚC Q47** (phần server gốc không có trong APK)
- Thẻ 7 ngày: dùng ngay trên màn Ảo Hóa, tốn 1 thẻ, có hiệu lực 168 giờ. Hết hạn thì gỡ khỏi Thần Khí và trả `u_Return` (300 `1054`) ở lần mở màn kế tiếp; trong trận hết hiệu lực đúng giờ. Bản 7 ngày không tăng cấp được.
- `academy.dev.keep-resources` hoặc `starter.test-mode` bật thì tự bù 60.000 `1054`, 1.000 `1134` và mỗi loại 1 thẻ khi mở màn Ảo Hóa.
- Tinh Luyện tăng 2% sát thương kỹ năng mỗi cấp là số có từ mục 3al, bảng gốc không ghi con số.
- Nút "Cho ra trận" trên màn Thần Khí là lối tắt thêm; bản gốc chọn ở màn đội hình.
- Điện thoại dài (v275): canvas trận phủ tới mép trên màn hình thay vì dừng ở mốc 1280. Vị trí hiệu ứng theo `Weapon.lua:startEffect` là y = 633 − 50 = 583 (trừ nửa chiều cao `Panel_artifact_effect`), trước đây đặt nhầm 633. Theo `UIFight.csb`, thanh VS và dải đen phía trên nằm đè lên hiệu ứng nên che đầu nhân vật Gậy Thần Quang (60012); chủ dự án muốn thấy trọn hình, nên 6 Ảo Hóa vươn cao (`tall`) tạm ẩn thanh VS khi thi triển, và 60012 tự hạ xuống trên màn ngắn hơn (`headY`).
- Gói Huyễn Hồn Thần trong Shop Đặc Biệt (v239, giá do chủ dự án đặt): 10.000 KC nhận 6.000 `1054`, đổi ở hằng `ARTIFACT_SOUL_*` trong `SpecialShopService`. Bản gốc phát vật phẩm này qua sự kiện, không có trong APK.

**Kiểm chứng:** `OriginalArtifactSkinIntegrationTest`, `CombatMechanicsAndItemBonusesAuditTest`, `F22OriginalArtifactIntegrationTest`, `MultiSystemIntegrationTest`.

## 3bp. Giải Vô Địch Chiến Đấu mỗi ngày (v238, 2026-12-23)

Tab "Đấu Quán Quân" của Đấu Trường: `UIArenaMain` → `UIArenaHigh`. Dữ liệu xuất bằng `art-src/tools/hvbv_champion_export.py` → `original-champion.json`.

| Phần | Nguồn gốc | Cài đặt |
|---|---|---|
| Mở 21:05, dài 33 phút: 11 vòng × (chuẩn bị 20s, dự đoán 60s, thi đấu 100s) | `TAB_GlobleValue[10050]`, `TAB_Champion*` | `OriginalChampionEngine.advance` |
| 6 vòng loại, điểm thắng 100/90/80/70/60/50 → Top 32 → 16 → Tứ kết → Bán kết → Chung kết | `TAB_Champion*`, `UIArenaHigh.lua` | `/bracket`, `/matches/{id}`, `/matches/{id}/replay` |
| Dự đoán: 60 Xu Dự Đoán `8029` mỗi vòng, cược bội số 10, tối đa 3.600, tỉ lệ theo lực chiến | `TAB_ChampionGambling` | `/guess`, `/guesses` |
| Thưởng hạng (thư 21), xu đổi thành Danh Vọng `8009` (thư 22) | `TAB_ChampionReward`, `TAB_Mail` | `finish` |
| Like Top 3, 3 lượt mỗi ngày; bình luận chạy 500 vàng, 40 ký tự, cách nhau 60s | `UIArenaMain.lua`, `UIArenaHighBili` | `/praise/{key}`, `/bullets` |

API gốc: `/api/original/arena/champion`. Bảng mới `original_champion_tournaments`, `_matches`, `_guesses`, `_players` (đã có trong `GuestCleanupService`). Đội hình riêng: loại 7 `CHAMPION`, chưa lưu thì dùng đội Ra Trận.

**QUY ƯỚC Q48** (phần server gốc không có trong APK)
- Bản gốc chỉ mở ngày 3 và 6 của mùa giải; ở đây mở **mỗi ngày** theo yêu cầu chủ dự án.
- Người dự là Top 128 Đấu Trường, thiếu thì thêm đội máy cho đủ 64 (`academy.champion.min-entrants`). Hết vòng loại cộng thêm 2% điểm Đấu Trường vào tổng điểm.
- Ghép cặp so bằng **lực chiến đội** (chủ dự án chốt). Vòng 1: nửa mạnh gặp nửa yếu (1–33, 2–34…). Vòng 2–6: cùng điểm gặp nhau, trong đó lực chiến sát nhau, tránh gặp lại đối thủ cũ; lẻ người thì người thừa được tính thắng.
- 32 người điểm cao nhất đi tiếp (bằng điểm thì xét lực chiến), hạt giống 1–32 xếp theo lực chiến, rải hình rắn vào 4 nhóm; trong nhóm 1–8, 4–5, 2–7, 3–6. Bán kết A–D, B–C nên hạt giống 1 và 2 chỉ gặp nhau ở Chung kết.
- Hết giờ trận: bên gây nhiều sát thương hơn thắng. Kết quả chỉ trả về trong 60s cuối của vòng.
- Trận dự đoán ưu tiên người chơi thật, rồi lực chiến sát nhau, rồi lực chiến cao. Xu phát từ vòng đầu tiên người chơi mở màn.
- Server bật sau khi giải đã hết giờ thì bỏ ngày đó; tắt giữa chừng thì bật lại chạy tiếp. Giữ 7 ngày lịch sử. Bình luận chạy chỉ ở bộ nhớ.
- Bảng nhắc hiện từ 21:00 tại Thành Chính, mỗi ngày một lần. Võ Đạo liên server chưa làm.
- Cấu hình: `academy.champion.enabled`, `min-entrants`, `tick-ms`.

**Kiểm chứng:** `OriginalChampionIntegrationTest`.

## 3bq. Cách nhận vật phẩm và Tiệm Vật Liệu Hiếm (v240, 2026-12-23)

Popup `UIGetAway` cho mọi vật phẩm (`screens/get-away.js`). Dữ liệu xuất bằng `art-src/tools/hvbv_item_source_export.py` → `original-item-sources.json` (`TAB_Item.u_SourceID`, `TAB_Source`).

| Nơi mở | Cài đặt |
|---|---|
| Nút kính lúp "Cách nhận" trên `UITipsItem` (Túi, ô thưởng) | `attachSourceButton` |
| Thông báo thiếu ("Không đủ …") có nút "Cách nhận" | `setToastAction` trong `core/state.js`, dò tên vật phẩm trong câu báo |
| Chạm biểu tượng chi phí hoặc ô vật phẩm chưa có thao tác riêng | `initGetAway` |
| "Đi tới" mở đúng màn / đúng thẻ tiệm | `TARGET_BY_ID`, `sourceScreens` trong `main.js` |

- `UIShopCentre` thêm năm thẻ: Vật Phẩm (tiệm gốc #2), Guild (#6, trả bằng Cống Hiến, v241), Bậc (#8), Võ Đạo (#14), Hiếm (#9001); dải thẻ cuộn ngang. Tên món trước đây bị cắt mất, nay đã hiện.
- `TAB_Goods.LimitType`: 1 theo ngày, 2 theo tuần, 3 theo tháng. Trước đây tiệm nào cũng trả lại lượt mua mỗi ngày.
- Tiệm Bậc ghi trùng dòng trong `TAB_Goods`, chỉ bày một lần.

**QUY ƯỚC Q49**
- Nguồn game chưa làm hiện nhãn "Chưa mở", và chỉ hiện khi vật phẩm không còn nguồn nào khác. Nguồn chưa đủ cấp hiện "Lv.X mở"; bản gốc ẩn hẳn.
- Tiệm Vật Liệu Hiếm (`rare-material-shop.json`, 25 món, trả bằng Kim Cương) thay cho nguồn chưa làm (Mê Cung Bàn Cờ, Ma Thuật Chiến, gói Tự chọn…) hoặc chỉ nhận được một lần. Linh Hồn Ấn Ký (1057) mua 10 lượt mỗi kỳ, chủ dự án nâng từ 2 (2026-12-25).
- Giá quy đổi qua món bán chung giữa các tiệm gốc: 5 điểm Bàn Cờ / Quyết Đấu / Ma Thuật / Suton = 1 KC, 12 điểm Xeno = 1 KC. Đối chiếu: Thiên Niên Tích Mộc và Chìa Khóa Ngàn Năm ra đúng giá KC gốc; vật liệu Thần Khí, Thánh Văn khớp gói `TAB_ExtraGift` 21, 28. Món cùng rương tự chọn 3611 / 3612 thì cùng giá trị.
- Giá tự đặt vì không có số để quy đổi: Lệnh Chú, Xu Bảo Kiếm. Ảo Hồn khuyết thiếu tính theo tỉ lệ 1 : 10 với Huyễn Hồn Thần. Hạn mua mỗi tuần của món không có trong tiệm gốc cũng tự đặt.
- Chưa có nguồn: Huyễn Lệnh Thần và 9 vật phẩm sự kiện chỉ dùng để Luyện Hóa ra Huyễn Hồn Thần.

**Chạy thử kinh tế** (tắt `academy.dev.keep-resources` và `player-level`, bot chơi 45 ngày qua API): ngày 1 Lv.26, ngày 30 Lv.80, ngày 45 Lv.92 và ải 286, có tướng 8★. Tốc độ qua ải do cấp mở ải quyết định, không do thiếu nguyên liệu. Kim Cương miễn phí khoảng 11.000 trong 7 ngày đầu (gồm 1.500 có sẵn), sau đó còn dư khoảng 570 mỗi ngày sau khi trừ lượt Tốc chiến trả tiền (đo 30 ngày). Khi đó Đá Thánh Văn chỉ có nguồn mua, cần tổng 25.134 viên mỗi hệ tới cấp tối đa; từ v242 có nguồn miễn phí ở Thế Giới Hỗn Loạn (mục 3br).

**Kiểm chứng:** `ItemSourceIntegrationTest`.

## 3br. Thế Giới Hỗn Loạn (F44, v242, 2026-12-23)

Vào từ thẻ "Hỗn Loạn" ở Mạo Hiểm, hoặc "Cách nhận" của Đá Thánh Văn. Bảng `TAB_ChaosType`, `TAB_ChaosLevel`, `TAB_ChaosReward`, xuất bằng `art-src/tools/hvbv_chaos_export.py` → `original-chaos.json` và 106 nhóm thưởng thêm vào `original-drops.json`.

| Phần | Cài đặt |
|---|---|
| Mở cấp 78; 5 thế giới × 10 tầng; mỗi thế giới mở một ngày trong tuần và cuối tuần | `OriginalChaosService`, `/api/original/chaos` |
| 10 lượt mỗi ngày dùng chung, mua thêm 2 (20, 30 Kim Cương); thua không mất lượt | `challenge`, `buy` |
| Vượt lần đầu trong tuần: 30–106 Đá Thánh Văn và 2–20 Đá Tiến Bậc; càn quét: 6–21 và 1 | `firstDrop`, `sweepDrop` |
| Khiêu chiến nhanh: từng vượt đủ 10 tầng thì dùng hết lượt, dư thì càn quét tầng 10 | `fast` |
| Tướng phe ta đúng hệ +50% công suốt trận (kỹ năng 51001…55001) | `CombatUnit.fieldAtkPct` |
| Boss gây thêm 25% sát thương lên một hệ (kỹ năng 12511…12551) | `CombatUnit.slayerBonusAgainst` |
| 0h thứ Hai: thưởng hạng 1–50 qua thư 36, xóa tiến độ tuần; tầng cao nhất từng đạt giữ lại | `settleWeek` |
| Đội hình riêng loại 13; thành tựu loại 72 | |
| `UIChaos`, `UIChaosMain`, `UIChaosTips`, `UIMartialArtsBuy`, `UIChaosRank` | `screens/chaos.js` |

**QUY ƯỚC Q50**
- Số tầng theo bảng là 10; luật gốc ghi 12 nên câu chữ sửa thành 10.
- Bằng số ải thì ai đạt trước xếp trên. Chỉ người chơi thật lên bảng, không tính bot.
- Tổng kết chạy mỗi phút và trước mỗi yêu cầu, nên server tắt qua thứ Hai vẫn phát đủ thưởng khi bật lại.
- Mô tả kỹ năng 12551 ghi "Khoa Học" (chép nhầm), hiểu là Ác Ma theo số thứ tự.
- Đặc quyền Hỗn Loạn (gói nạp, thêm lượt) không làm.
- Trận 20 hiệp theo `TAB_FightGround.Round` (từ v243, `fightWithTeam(…, maxRounds, …)`); chế độ khác vẫn 15.

**Kiểm chứng:** `OriginalChaosIntegrationTest`.

## 3bs. Cổng Mạo Hiểm, Khiêu Chiến Giới Hạn, Thánh Điện Dũng Sĩ (v243, 2026-12-23)

**Cổng Mạo Hiểm** (`UIAdventure`, `screens/adventure-hub.js`): danh sách chế độ theo `TAB_Adventure`; thay dải thẻ gộp trong màn Phó Bản Ngày. Phái Cử vào từ Thành Chính.

**Khiêu Chiến Giới Hạn** (F38, `OriginalTrialService`, `/api/original/trial`, `screens/trial.js`; dữ liệu `hvbv_trial_export.py`)

| Phần | Cài đặt |
|---|---|
| 1.500 ải, không giới hạn lượt; HP, người đã gục và hồi chiêu giữ sang ải sau | `RunTeamService` (dùng lại cho các chế độ nhiều trận), `CombatUnit.carryIn` |
| Vào chặng và sau mỗi 5 ải chọn 1 trong 3 buff, cộng dồn hết chặng | `CombatUnit.boostStat` |
| Thưởng ngày mỗi ải một lần, trả khi chặng kết thúc; thưởng vượt lần đầu mỗi 5 ải; thưởng hạng 0h qua thư 12 | `settleRun`, `claimFirst`, `settleDay` |
| Mượn tướng bạn bè không quá 120% tướng mạnh nhất; chủ tướng nhận thư 17 | `OriginalHeroLeaseService` |

**Thánh Điện Dũng Sĩ** (F40, `OriginalTempleService`, `/api/original/temple`, `screens/temple.js`; dữ liệu `hvbv_temple_export.py`)
- 6 thần vị chung cả server; điều kiện hạng Đấu Trường 10 / 20 / 20 / 50 / 100 / không giới hạn. Thắng thì chiếm ghế, Boss tiến hóa thêm 1, 10 hoặc 50 lần; thua chờ 20 phút.
- Tôn hiệu gốc `TAB_RoleTitle` 101–106 (`OriginalRoleTitleService`): 101–103 theo ghế đang giữ, 104–106 cho hạng 1–3 Giải Vô Địch gần nhất. Đeo ở Hồ sơ › Tôn hiệu, cả đội được cộng thuộc tính; hết điều kiện thì hết hiệu lực ngay.

**QUY ƯỚC Q51** (Khiêu Chiến Giới Hạn)
- Ải khởi điểm = kỷ lục − 10. Bản dịch luật 10 ghi "cộng thêm 10 ải", hiểu là lùi lại vì cộng thêm thì bỏ qua thưởng và không đánh nổi.
- Buff né ghi 5% ở chữ và 10% ở bảng: theo chữ.
- Chỉ người có đánh trong ngày mới nhận thưởng hạng; hạng tính theo kỷ lục, bằng nhau thì ai đạt trước.
- Thư cảm ơn cho chủ tướng gồm 20 Quà Bạn Bè, mỗi người mượn một lần mỗi ngày. Kích hệ chỉ tính tướng của mình.

**QUY ƯỚC Q52** (Thánh Điện)
- Thuộc tính Boss nhân lũy tiến `(hệ số / 10000)^số lần tiến hóa` với HP, Công, Tốc Độ. Đội Boss luôn là đội trong bảng, không phải đội của người giữ ghế.
- Tài khoản giữ ghế bị xóa thì ghế về thủ vệ, giữ nguyên số lần tiến hóa.

**Kiểm chứng:** `OriginalTrialIntegrationTest`, `OriginalTempleIntegrationTest`.

## 3bt. Xâm Lược Xeno (v245, 2026-12-23)

F39, `OriginalConquerService`, `/api/original/conquer`, `screens/xeno.js`; dữ liệu `hvbv_conquer_export.py` → `original-conquer.json`.

| Phần | Cài đặt |
|---|---|
| Kỳ 48 giờ, 3 tầng × 19 ô theo `TAB_ConquerMap` / `ConquerPoint`; đi tới ô kề, các ô cùng hàng vỡ | `drawFloor`, `occupy`, `claimRow` |
| 8 độ khó D → ACE: vượt 3 tầng +1, có đánh mà chưa vượt tầng 1 thì −1, càn quét giữ nguyên | `nextDifficulty` |
| Thủ Vệ = 30–89% lực chiến phe ta; Thủ Lĩnh theo cấp tướng; trận 20 hiệp; HP hai bên giữ lại sau trận | `RivalSquadService`, `RunTeamService.build` |
| 108 Chip Khuếch Đại, thắng Thủ Vệ chọn 1 trong 3 | `RunRelicKit` (phần chỉ số cộng trước trận, phần còn lại kích hoạt trong trận) |
| Đánh thuê, suối, hộp hồi sinh, máy bán hàng, Đá HP, càn quét VIP 8, Tiệm Xeno (tiệm #4) | cùng service; thẻ Xeno trong Cửa Hàng |

Dữ liệu chặng lưu ở `original_mode_runs` (`ModeRunStore`), dùng chung cho các chế độ bản đồ sau này.

**QUY ƯỚC Q53**
- Lực chiến phe ta là đội 5 tướng từ cấp 20 mạnh nhất, chốt ở đầu mỗi tầng. Đội Thủ Vệ lấy tên và tướng của người chơi trong Đấu Trường (thiếu người thì tướng ngẫu nhiên), nhân đều HP / Công / Thủ cho đúng lực chiến.
- `TAB_ConquerEmploy` là thứ hạng: tướng thuê ngang cấp, sao, lực chiến với tướng mạnh thứ N của mình; chỉ xếp vào đội chính.
- Cấp Thủ Lĩnh = cấp trung bình 5 tướng mạnh nhất + `ReviseLv`.
- Suối hồi 50% theo `TAB_GlobleValue[10046]` (chữ gốc ghi 30%), chữ trên màn sửa theo số.
- Máy bán hàng: mỗi ô mua một lần. Chip đã có thì không ra lại. Kỳ không tham gia thì giữ nguyên độ khó.
- Chip 1007x (Bạo Truy) chỉ cho Chiến Binh theo mô tả. Chip 1012x: đầu lượt có tỉ lệ tăng 20% sát thương của lượt đó.

**Kiểm chứng:** `OriginalConquerIntegrationTest`.

## 3bu. Mê Cung Ảo Cảnh (v246, 2026-12-23)

F41 phần 1, `OriginalMazeService`, `/api/original/maze`, `screens/maze.js`; dữ liệu `hvbv_maze_export.py` → `original-maze.json`.

| Phần | Cài đặt |
|---|---|
| 180 tầng × 25 ô theo `TAB_LabyrinthMap` / `Mould`; hạ Thủ Vệ thì mở các ô nó canh, đủ 4 thì hiện Boss | `Ctx.open`, `killed` |
| Vòng 2 ngày, chọn 5 tướng, đánh 1 đấu 1 tối đa 15 hiệp, HP hai bên giữ lại; vòng sau lùi 5 tầng từ kỷ lục | `duel`, `Ctx` |
| Ô tự nhận: thưởng, 8 loại buff, thuốc, Tiệm; ô phải bấm: Đố Vui, Poker, kho báu và chìa khóa | `collect`, `answer`, `divine`, `openBox` |
| Thuốc HP 50% và Thanh Tẩy, mỗi loại 5 lần / vòng (Thanh Tẩy mua 30 KC); 5 mốc hạ Thủ Vệ; thành tựu loại 40 | `usePotion`, `usePoison`, `claimGoal` |
| Tự trả lời từ 2.000.000 lực chiến, càn quét từ 4.000.000 (6 lượt / vòng), bỏ qua trận sau tầng 2 | `sweep`, `fight(skip)` |
| Bảng xếp hạng 15: tầng cao nhất, sau đó số ô khám phá | `RankService` board `MAZE` |

`ModeItemService` gom phần phát thưởng, trả giá và tiệm trong chế độ cho các chế độ mới.

**QUY ƯỚC Q54**
- Lực chiến mở tự trả lời / càn quét là lực chiến đội đang ra trận.
- Mỗi món trong Tiệm Ảo Cảnh mua một lần. Tự đặt cược chọn mức cao nhất còn đủ tiền.
- `TAB_LabyrinthProblem.correct` luôn bằng 1 nên màn hình xáo thứ tự đáp án.
- Bảng xếp hạng không có thưởng vì bảng gốc không có dòng thưởng cho bảng 15.

**Kiểm chứng:** `OriginalMazeIntegrationTest`.

## 3bv. Rà soát tác dụng chiêu chủ động của 97 tướng (v247, 2026-12-23)

Đối chiếu từng cấp của mọi `TAB_Skill` Type 2 với `TAB_Effect`, `TAB_Buffer`, `TAB_EffectShow` và 53 biên bản trận gốc `report_*`. Trước đó khoảng 100 chiêu bị thiếu hoặc sai một phần.

**Cài đặt:** từ v254 các chiêu chạy thẳng kịch bản gốc (mục 3cc), `ActiveSkillBook` và `ActiveSkillKit` đã bỏ. Bảng chọn mục tiêu dưới đây vẫn dùng (`SkillScriptRunner.targets`, `CombatEngineService.resolveTargets`).

**Mục tiêu theo mã `$`** (số lần khớp trong biên bản gốc)

| Mã | Mục tiêu | Khớp |
|---|---|---|
| `$1` | Hàng dọc của mình trước, từ trước ra sau, hết mới sang hàng bên | 175/180, còn lại do Khiêu Khích |
| `$2` | Hàng ngang đầu trước | 633/639 |
| `$3` | Hàng cuối, làn gần nhất | 64/65 |
| `$4` | Cả hàng dọc của mục tiêu `$1` | 10/10 |
| `$6` | Hàng ngang cuối còn người | 24/24 |
| `$7` | 1 địch ngẫu nhiên ở hàng đầu hoặc hàng ngay sau | có |
| `$10` / `$12` | Hàng đầu và hàng ngay sau / hàng cuối và hàng ngay trước (2 địch ngẫu nhiên) | có |
| `$24` / `$26` | 1 / 3 địch có tỉ lệ HP thấp nhất | có |
| `$76` | Hàng dọc đông địch nhất | có |
| `$5` | Không có biên bản, giữ hàng ngang đầu | không |

**Còn giữ từ đợt này**
- Số theo cấp của Asta (hút HP, hồi sinh, Phản Ma Pháp) và Asuka (Sứ Đồ Hóa): `CombatUnit.TransformPassive`.
- Khiên không thể xua tan: mọi buffer Khiên có `Flag` 0. Giam Cầm không tăng sát thương phải chịu.
- Bản chiêu riêng của boss (`TAB_Monster`) chạy theo dòng `TAB_Skill` của chính nó; chiêu "tiêu diệt" của boss Saitama không bị khiên đỡ.
- `buff_82.png` (Chúc Phúc Ngai Vàng) và `buff_84.png` (Phục Hồi Chậm) không có trong APK; HUD hiện dấu chấm.

**QUY ƯỚC Q55**
- Mê Hoặc: đánh thường 1 đơn vị ngẫu nhiên trên sân, trừ chính mình.
- Mệnh Lệnh Chiến Thuật: mục tiêu mang ấn luôn nằm trong danh sách bị đánh, thay chỗ mục tiêu cuối.
- Homura và Akuma: mỗi nhánh 50% vì hai nhánh có trọng số bằng nhau.

**Kiểm chứng:** `OriginalActiveSkillCombatTest`.

## 3bw. Mê Cung Bàn Cờ (v248, 2026-12-23)

F43, `OriginalChessService`, `/api/original/chess`, `screens/chess.js`; dữ liệu `hvbv_chess_export.py` → `original-chess.json`.

| Phần gốc | Đã dựng |
|---|---|
| Mở cấp 70, từ 5:00 thứ Hai đến 23:00 Chủ Nhật (`TAB_GlobleValue` 10303, 10313, 10314) | có |
| 17 ô, quân cờ, rương, ô 666, Thủ Vệ (`TAB_ChessFloor`, `TAB_ChessEvent`) | 500 tầng theo bảng |
| Xúc xắc trắng: đầu 5, 0:00 và 12:00 mỗi lần 5, chứa 20, mua 100 KC mỗi viên, 6 lượt mỗi ngày, VIP 8 thêm 6 | có |
| Xúc xắc đỏ (vật phẩm 1123) dùng khi hết xúc xắc trắng | có; chỗ mua đỏ là hoạt động nạp nên ẩn |
| Ô 666: tướng từ 10 sao có vũ khí chuyên thuộc, tính như tướng hơn 1 sao tới hết tuần | `OriginalHeroExpansionService.withExclusives`, chỉ áp khi dựng đội của chế độ này |
| Trận: FightGround 18000, 10 hiệp, nền 128 | có |
| Bảng xếp hạng, thư 64 lúc 23:00 Chủ Nhật, lùi tầng tuần sau (`TAB_ChessRank`, `TAB_ChessGoback`) | board `CHESS` |
| Tiệm Bàn Cờ (tiệm #39, Điểm Bàn Cờ 1120) | thẻ Bàn Cờ trong Cửa Hàng |
| Nhiệm vụ loại 98 (tung xúc xắc), 99 (hạ Thủ Vệ) | có |

**QUY ƯỚC Q56** (server gốc không có trong APK):
- Mặt xúc xắc đều 1..6; quá ô 17 thì dừng ở ô 17.
- Thua Thủ Vệ: về ô đầu, bàn cài lại, buff quân cờ của các lượt trước cộng dồn như cách `UIChessResultList` đếm `challenge_count`.
- Điểm xếp hạng là số tầng đã vượt; chỉ tính người đã vượt ít nhất 1 tầng trong tuần. Tuần sau lùi tính từ tầng đang đứng.
- Máy chủ tắt lúc 23:00 Chủ Nhật thì phát bù khi chạy lại, mỗi tuần một lần (`original_mode_run.settled_day`, cột mới cho phép null).

**Kiểm chứng:** `OriginalChessIntegrationTest`.

## 3bx. Đảo Di Tích và Vương Quốc Quyết Đấu (v249, 2026-12-23)

F41 phần 2, F46. Đảo Di Tích: `screens/island.js` (UIIsland, `TAB_Island`), mở từ nút Đảo Di Tích ở Thành Chính; Ain Grande dùng lại màn có sẵn, Edo Tensei và Suton Oshan chưa mở.
Vương Quốc Quyết Đấu: `OriginalDuelKingService`, `/api/original/duelking`, `screens/duelking.js`; dữ liệu `hvbv_duelking_export.py` → `original-duelking.json`.

| Phần gốc | Đã dựng |
|---|---|
| Cấp 120, 11 tầng × 5 thủ vệ, 1 đến 3 đội mỗi thủ vệ (`TAB_DuelgradeFloor`, `DuelGrade`, `DuelLevel`) | đội i đánh đội i, phải thắng hết |
| Tướng chỉ tính theo sao, trần sao theo tầng | cấp theo sao lấy từ `TAB_DuelAssistance`; không tính trang bị, thần khí, tiếp ứng, chiến xa |
| Anh hùng trợ chiến, mỗi tầng chọn 1 | có, xếp vào đội chính |
| Thắng thì chọn 1 trong 2 thẻ (tối đa 4), thủ vệ còn lại nhận buff | `OriginalDuelDiskService.loanedSpec`; chỉ số đĩa là bình quân tướng ra trận |
| Điểm = 16.000 − 1.000 × lượt − 100 × tử vong cho mỗi đội | có |
| Cài lại tầng, thưởng vượt tầng mỗi tuần một lần, thư 63 theo `TAB_DuelPrice` | có |
| Càn quét đầu tuần tới tầng (kỷ lục tuần trước − 1) khi tuần trước đạt từ tầng 3 (`TAB_GlobleValue` 10414, 10415) | có |
| Bảng tổng và bảng từng tầng kèm đội hình, buff địch | board `DUELKING`, `/floor-rank` |
| Tiệm Quyết Đấu (#38, 1118), nhiệm vụ loại 96, 97 | có |

`ModeWeek` là tuần chơi chung (5:00 thứ Hai đến 23:00 Chủ Nhật) của Bàn Cờ và Quyết Đấu.

**QUY ƯỚC Q57**
- Mỗi tầng chọn ngẫu nhiên 1 trong 5 bộ thủ vệ khi mở, giữ nguyên tới hết tuần (kể cả khi cài lại).
- Sao nằm giữa hai mốc của `TAB_DuelAssistance` (14–17, 19–22, dưới 5) thì nội suy cấp.
- Một tướng gốc chỉ ra trận ở một đội; xếp vào đội này thì tự rời đội khác. Điều chỉnh đội hình được giữa các thủ vệ.
- Điểm cao nhất của tầng chỉ ghi khi hạ đủ 5 thủ vệ. Xếp hạng theo tổng điểm các tầng.
- Luật gốc ghi đóng lúc 11:00 Chủ Nhật ở một dòng và 23:00 ở dòng khác; dùng 23:00 như phần phát thưởng.

**Kiểm chứng:** `OriginalDuelKingIntegrationTest`.

## 3by. Edo Tensei (v250, 2026-12-23)

F41 phần 3, `OriginalRebornService`, `/api/original/reborn`, `screens/reborn.js`; dữ liệu `hvbv_reborn_export.py` → `original-reborn.json`. Bảng mới `original_reborn_bosses` (9 dòng, cả server dùng chung).

| Phần gốc | Đã dựng |
|---|---|
| Cấp 150, 9 Boss theo Cấp Thế Giới (`TAB_RebornBoss`) | có; Cấp Thế Giới dùng lại của Mạnh Hơn |
| HP chung cả server, tự hồi trong trận không tính lại vào HP chung | có, khóa dòng khi đánh |
| 5 lượt, 3 giờ hồi 1 lượt (`TAB_GlobleValue` 10360, 10361); đánh lại cùng Boss sau 60 giây | có |
| Thưởng tham gia mỗi trận, thưởng kích sát qua thư 71 | có |
| Thưởng hạng tổng sát thương (`TAB_RebornBossRank`) qua thư 72 khi Boss gục hoặc 18:00 | có |
| Hồi sinh sau 2 đến 4 giờ (`RebornCD`) | có |

**QUY ƯỚC Q58**
- Luật ghi liên server; ở đây là cả server. Kỳ tính từ 18:00 tới 18:00 hôm sau, lúc làm mới lấy lại bộ Boss theo Cấp Thế Giới hiện tại.
- Boss gục thì phát thưởng hạng ngay rồi xóa bảng sát thương.
- Sát thương tính theo sát thương gây ra, tối đa bằng HP còn lại của Boss.

**Kiểm chứng:** `OriginalRebornIntegrationTest`.

## 3bz. Suton Oshan (v251, 2026-12-23)

F41 phần cuối, `OriginalOceanService`, `/api/original/ocean`, `screens/ocean.js`; dữ liệu `hvbv_ocean_export.py` → `original-ocean.json.gz` (2360 quái, nén vì lớn; `OriginalMonsterBook` đọc được `.gz`). Tiến độ lưu ở `original_mode_runs` với mode `OCEAN`.

| Phần gốc | Đã dựng |
|---|---|
| Cấp 160, 10 tầng, mỗi tầng 3 đường 4 ải và 1 Boss | có |
| Độ khó chốt theo lực chiến đầu tháng, cài lại 0h ngày 1 | có |
| Đường giữa mở trước, vượt xong mới mở hai bên và Boss | có |
| Giới hạn đội hình từng ải, Hỗn Độn tối đa 2 | có, server kiểm tra |
| 5 lượt mỗi ngày, tối đa 15, 3 ngày cuối tháng không giới hạn; Boss không tốn lượt | có |
| Mọi tướng ra trận phải sống mới tính vượt ải | có |
| Chọn kỹ năng cho Boss để tăng sao, mỗi mốc sao thưởng 1 lần, JOJO hỗ trợ | có |
| Xếp hạng từ 10 sao, theo độ khó rồi số sao | có, bảng `OCEAN` |
| Tiệm #42 (khóa món theo số sao), tiệm SAO #44 | có, thêm thẻ trong Tiệm |

**QUY ƯỚC Q59**
- Lượt chỉ trừ khi vượt được ải lần đầu; thua không mất lượt.
- Điểm xếp hạng = độ khó × 1000 + tổng sao trong tháng.
- `limitType` 4 của tiệm hiểu là giới hạn trọn đời.
- Nhân vật đứng trên bản đồ là tướng đầu đội PvE, đứng thẳng tại ải cao nhất (không dựng đoạn chạy giữa các ải).

**Kiểm chứng:** `OriginalOceanIntegrationTest`.

## 3ca. Viễn Chinh Bụi Sao (v252, 2026-12-23)

F48, `OriginalExpedCatalog` + `OriginalExpedService`, `/api/original/exped`, `screens/exped.js`; dữ liệu `hvbv_exped_export.py` (TAB_Expedition* và bản đồ `res/maps/*.tmx`) → `original-exped.json.gz`. Tiến độ ở `original_mode_runs` mode `EXPED`. Nút vào nằm ở mép trái màn Ra Trận (UIHookFunction).

| Phần gốc | Đã dựng |
|---|---|
| 15 bản đồ lục giác, 3 quyển, mở theo ải chính (76 trở lên) | có, vẽ đúng gạch của file tmx |
| Đi trên bản đồ, địch chặn đường, HP hai bên giữ giữa các trận | có, đường đi do server tìm |
| Hạ địch chọn 1 chiến lợi phẩm, cộng dồn tới khi rút lui | có, 150 loại |
| Bệnh viện, suối hồi sinh, điện thoại mời tướng, Ninja, nút và chướng ngại, cơ quan mở cổng, bẫy tăng sức Thủ Vệ Cuối | có |
| Song Sinh Ám Ảnh hồi sinh khi bản thể còn sống, phục binh, lính gác mở chướng ngại | có |
| Rương mở 1 lần trọn đời, rút lui cài lại phần còn lại, địch từng hạ được bỏ qua chiến đấu | có |
| Lời thoại bản đồ và sự kiện | có |

**QUY ƯỚC Q60**
- Mỗi trận thắng đưa ra 3 chiến lợi phẩm khác nhau, bốc theo Weight.
- Tướng mời qua điện thoại có cấp, sao và lực chiến ngang tướng mạnh nhất của người chơi; mỗi máy bốc 1 nhóm trong u_Param.
- Suối hồi sinh cứu tướng nguy kịch có lực chiến cao nhất. Bệnh viện và suối không cho dùng khi không ai cần.
- Phi tiêu của Ninja trừ 25% HP tối đa nhưng chừa lại 1%.
- Đường đi ưu tiên né bẫy và cổng; chỉ giẫm bẫy khi không còn lối khác hoặc người chơi chạm thẳng vào bẫy.
- Rương 38 của bảng thưởng không có trên bản đồ 4 nên không tính vào tiến độ.

**Chưa dựng:** hiệu ứng ModelAdd dưới chân một số địch.

**Sửa kèm:** ô thưởng là mảnh tướng trong các chế độ Mạo Hiểm từng để trống icon, nay dùng ảnh đầu tướng; danh sách thưởng sao của Boss Suton Oshan từng gộp nhầm các món thành một.

**Kiểm chứng:** `OriginalExpedIntegrationTest` (7 ca).

## 3cb. Đấu Trường Toàn Dân (v253, 2026-12-23)

F49, `OriginalNationalCatalog` + `OriginalNationalService`, `/api/original/national`, `screens/national.js`; dữ liệu `hvbv_national_export.py` → `original-national.json`. Trạng thái ở `original_mode_runs` mode `NATIONAL`. Vào từ thanh hoạt động ở Thành Chính, nút "Toàn Dân", mở cấp 50.

| Phần gốc | Đã dựng |
|---|---|
| 63 tướng mượn, cấp, sao, thiên phú và Thần Khí theo 9 bậc | có |
| 1, 2 rồi 3 đội theo bậc, đánh luân phiên giữ HP và hồi chiêu | có |
| 20 hiệp, hết hiệp thì bên sát thương cao hơn thắng | có |
| Bắt cặp theo điểm (TAB_NationalSearch), bắt cặp lại 3 lần, 180 giây tự vào trận | có |
| Điểm công và thủ theo TAB_NationalFight, bên thủ mỗi ngày đổi tối đa 600 mỗi chiều | có |
| Thua liền 3 trận thì công, thủ +5% | có |
| 5 lượt miễn phí, mua thêm 15 lượt theo TAB_PurchaseTimes[17] | có |
| Rương bậc, thưởng ngày, thưởng cuối mùa theo %, thư 51 và 52 | có |
| Chiến báo, xem lại, thư viện tướng, danh sách người theo bậc | có |

**QUY ƯỚC Q61**
- Bản gốc là sự kiện do vận hành mở. Ở đây mỗi mùa dài một tuần: 5:00 thứ Hai đến 23:00 Chủ Nhật, mùa mới về 1200 điểm.
- Thiếu người chơi cùng số đội thì máy bù cho đủ 30 ứng viên; người thật cùng bậc được ưu tiên.
- Nhiệm vụ ngày do server gốc gửi nên không có trong bảng: tự đặt đánh 1/3/5 trận và thắng 1/3/5 trận, thưởng Đá Tiến Bậc.
- Thuộc tính cộng từ cả 5 Thần Khí ở cấp của bậc; kỹ năng dùng Thần Khí chọn cho từng đội.
- Bản ghi trận chỉ lưu đội hình và seed, xem lại thì dựng lại trận. Sửa cơ chế chiến đấu có thể làm bản ghi cũ ra kết quả khác.
- Tên 9 bậc lấy theo Luật 78 vì cột s_Name lặp tên.

**Sửa kèm (ảnh hưởng Đấu Trường, Giải Vô Địch):** thêm BalanceRound của TAB_FightGround cho các trận người với người: từ hiệp 12, mỗi hiệp hai bên tăng thêm 20% sát thương (Buffer 1112005).

**Kiểm chứng:** `OriginalNationalIntegrationTest` (4 ca).

## 3cc. Buff và kỹ năng chạy thẳng từ bảng gốc (v254, 2026-12-23)

Kỹ năng không còn được dịch từ câu mô tả mà chạy kịch bản `TAB_Skill.s_Script` → `TAB_Trigger` → `TAB_Buffer` → `TAB_Effect`.

- Xuất dữ liệu: `art-src/tools/hvbv_combat_script_export.py` → `data/original-combat-script.json`. Nạp: `CombatScript`. Chạy: `SkillScriptRunner`. Buffer thành chỉ số: `ScriptBuffs`.
- Áp dụng cho: chiêu và tuyệt kỹ của tướng (cả dạng biến hình; quái dùng chung), thẻ Duel Disk, Tiếp Ứng, Linh Sủng, Thẻ Tarot, Máy Dẫn Lực, Thế Thân. Nội tại vẫn ở `HeroPassiveKit`, trừ 425151, 515091, 435011 nay do kịch bản lo.

**Cơ chế chung**
- Thời hạn = số hiệp, tính cả hiệp vừa gắn, hết ở cuối hiệp (`LastTime`). Rơi HP, Phục Hồi Chậm và Lời Nguyền tính ở cuối hiệp; Kết Giới Linh Hồn còn thì chia.
- Cộng dồn theo `CoexistType`: 1 cùng buffer thì thay; 2 mỗi lần một thể (`CoexistValue` > 0 là số thể tối đa); 3 và 6 mỗi loại một thể; 5 cộng tầng tới `CoexistValue`.
- Kháng khống chỉ xét khi `OddsType = 1`. Thanh tẩy và xóa buff theo `Flag` (3 là không thể thanh tẩy).
- Thứ tự một đòn: trigger `[2]` → sát thương → `[41,1]` → hạ gục `[7]` → `[4,k,0,20]` từng mục tiêu → `[4,k,0,1]` một lần.
- {Mê Hoặc}: đánh thường vào một đơn vị bất kỳ trên sân. Bỏ các số tự đặt trước đây (Đóng Băng +15% ST, bạo kích của chiêu +15%).
- Khiên cộng nhiều lớp, mỗi lớp thời hạn riêng. `FREEZE` trên màn hình nay ghi "Giam Cầm", đúng `TAB_Buffer.Type = 56`.

**Trang bị**
- Thẻ Duel Disk: sát thương, hồi HP và tốc độ = % trong mô tả × công / HP / tốc độ của Duel Disk (`duelSpd` mới có); bỏ công thức tự đặt. `$45` = 4 đơn vị HP thấp nhất (đối chiếu `itemDescribe` thẻ 3850).
- Tiếp Ứng: `700000 + thứ tự` theo cấp; Linh Sủng 10 / 20 / 40% theo sao. Không có gì để thanh tẩy thì vẫn hiện lượt xuất chiêu.
- Thẻ Tarot (`TAB_TotemGrade.u_Skill`): buffer nền cả trận, đầu mỗi hiệp cộng một tầng, tối đa 10. Phẩm Thần Thoại có thêm hiệu quả riêng.
- Máy Dẫn Lực (`TAB_OrbmentSkill`): cấp kỹ năng theo tổng cấp ngọc; ra đòn sau khi tướng hành động ở hiệp 2, 5, 8…
- Thế Thân (`TAB_StandGrade.u_Skill`): 30 / 60% đánh thêm sau đánh thường. Kỹ năng của bậc cao thay hẳn bậc thấp.
- Tinh luyện Ấn Ký (`TAB_RuneRefine`, `UITipsRunes.lua`): cấp 1 thay trị số dòng phẳng của ấn; cấp 2 thêm đúng 1 dòng % theo trọng số (cột mới `refine_attr`); cấp 3 cộng bậc kỹ năng một lần. Trước đây cộng cả 4 dòng và cộng bậc hai lần.
- Thuộc tính 16, 17, 112, 120–127 tách riêng (`HeroStatsDto.Extra`): miễn vật lý, miễn ma pháp, được trị liệu, miễn giảm bạo thương, phòng ST khác thường. 121–126 chỉ có tác dụng trong `simulateVersus` (Đấu Trường, Giải Vô Địch, So Tài); PvE và đội đối thủ dựng sẵn (Xeno) gọi `simulateBattle`.

**QUY ƯỚC Q62** — cấu trúc (hiệu ứng, mục tiêu, cộng dồn) theo bảng. Con số mà mô tả ghi rõ khác bảng thì theo mô tả; danh sách sửa nằm trong `hvbv_combat_script_export.py`. Ví dụ: Venom Vamdemon 255% (bảng 122%), Kaminote Blow +5% mỗi debuff, Star Platinum bậc 4 chịu thêm 5% ST.

**QUY ƯỚC Q63** — Ấn Bạo Kích và Khống Chế không có dòng phẳng: tinh luyện cấp 1 nhận Công 4.746 và HP 47.756. Ấn đã tinh luyện cấp 2 trước v254 lấy dòng % cố định theo mã ấn.

**Chỗ mô tả và bảng khác nhau về cấu trúc, đang theo bảng:** Thẻ Tarot 1315 và 1316 mô tả "tất cả mục tiêu của phe ta" nhưng `TAB_Trigger` chỉ gắn cho người mang.

**Không làm, đúng bản gốc:** ghép Tiếp Ứng phụ (`TAB_HeartenCombination`, `TAB_Hearten.CombinationSkill`, kỹ năng 710001–710010). Client gốc không có màn hình, giao thức (`hearten_pb.lua`) hay dòng Lua nào dùng tới các bảng này.

**Độ khó sau khi đổi** (46 ải chính tuyến × 3 đội mẫu, không tính nội tại và trang bị): sức mạnh cần để thắng lệch trung bình −8% đến +4% so với v253, từng ải trong khoảng −26% đến +23%.

**Bảng xếp hạng:** `OriginalHeroCombatProfileService.getOwnedProfile` có `noRollbackFor`. Trước đó một người chơi có tướng hỏng dữ liệu làm mọi bảng xếp hạng trả 500 cho tất cả người chơi. Kiểm chứng: `F13OriginalTowerIntegrationTest.ranksSurviveAPlayerWithABrokenHero`.

## 3cd. Thợ Săn × Thí Luyện và Thảo Phạt × Vua Kiến (v255, 2026-12-23)

F50, `OriginalHunterCatalog` + `OriginalHunterService`, `/api/original/hunter` và `/api/original/antman`, `screens/hunter.js` và `screens/antman.js`; dữ liệu `hvbv_hunter_export.py` → `original-hunter.json.gz`. Trạng thái ở `original_mode_runs` mode `HUNTER` và `ANTMAN`, `score` là số ải đã vượt. Vào từ mép trái màn Ra Trận.

| Phần gốc | Đã dựng |
|---|---|
| 1500 ải Thợ Săn, đội Ra Trận, 20 hiệp, thưởng lần đầu | có |
| 30 lượt mỗi ngày, sau ải 600 không hạn chế | có |
| Càn quét 2 lần mỗi ngày theo ải cao nhất đã vượt | có |
| Sân chạy, trạng thái cắm trại khi hết lượt, "Bỏ qua bày trận" | có |
| Tiệm #40: 120 món mở theo số ải (TAB_GoodsLimit) | có |
| 90 ải Vua Kiến, 3 đội đều phải thắng, Buff ba hộ vệ theo ải | có |
| 5 AVA Vua Kiến ở ải 30/45/60/75/90 | có |
| Xếp hạng cả hai lối chơi | có |
| Quà nạp ở tiệm, Chiến Lệnh Thí Luyện / Vua Kiến | không, thuộc sự kiện nạp tiền |

**QUY ƯỚC Q64**
- Chỉ lần thắng mới trừ lượt ngày của Thợ Săn; bảng gốc chỉ ghi "số lần khiêu chiến".
- Hộ vệ thứ i chỉ cộng Buff cho đội địch thứ i, theo cách màn gốc xếp cột.
- Vua Kiến dừng ở đội thua đầu tiên, vì thua một đội là không vượt ải.
- Luật 110 nói mở sau Viễn Chinh, nút và bảng lại đòi số ải Thợ Săn (NeedLv, từ 550). Ở đây theo bảng.

**Sửa kèm:** sân chạy treo máy tách sang `engine/run-field.js`, dùng chung với Ra Trận; bảng xếp hạng theo ải tách sang `screens/level-rank.js`, dùng chung với Suton Oshan; tiệm mở hàng theo mốc không còn bị cắt ở 30 món.

**Kiểm chứng:** `OriginalHunterIntegrationTest` (6 ca).

## 3ce. Mở khóa Viện Quân (v257, 2026-12-23)

`OriginalReliefUnlockService`, `/api/original/support-vehicle/relief-unlock`, `screens/help-task.js` (`UIHelpTask`, `UISupportOpen`); số liệu ở khối `reliefUnlock` của `original-support-vehicle.json`. Trạng thái ở cột `relief_tasks_claimed`, `relief_unlocked` của `original_support_states`.

| Bản gốc | Nguồn | Đã dựng |
|---|---|---|
| Dưới cấp 90 ẩn cả cụm Chiến Xa / Viện Quân ở màn Bày Trận | `TAB_Source[114]`, `UILine.lua` | có |
| Từ cấp 90: xe và người bóng đen, chữ "Viện quân", chấm đỏ khi có thưởng, chạm để mở nhiệm vụ | `UILine.lua:2684-2737` | có |
| 4 nhiệm vụ: cấp 100, Tháp 300 tầng, vượt 305 ải, Triệu Hồi Hệ 10 lần; mỗi cái 50 Kim Cương | `TAB_SupportTask`, gói rơi 29100 | có |
| Nhận đủ 4 thưởng thì mở ô, hiện màn Viện Quân rồi hình bay về ô | `MissionCache.isRelieferOpen`, `UISupportOpen.lua` | có |
| Cấp 130 mới cường hóa Chiến Xa, nút Chiến Xa ở túi tướng chỉ hiện khi đủ cấp và đã mở | `TAB_GlobleValue[10353]`, `UIMyHeroHelpUp.lua`, `UIMyHeroBag.lua` | có |
| Đấu Trường Toàn Dân luôn có ô Viện Quân | `FIGHT_TYPE_10002` | có |

**QUY ƯỚC Q65**
- Tài khoản đã xếp Viện Quân, hoặc đã cường hóa / cải tạo Chiến Xa trước khi có nhiệm vụ này thì coi như đã mở.
- Chưa mở khóa thì trong trận không có Chiến Xa. Lưu đội hình kèm Viện Quân bị từ chối; các chế độ có đội riêng và đội thủ Đấu Trường chỉ bỏ ô thứ 6.
- Cải tạo Chiến Xa cũng cần cấp 130, vì màn cải tạo mở từ màn cường hóa.

**Kiểm chứng:** `OriginalReliefUnlockIntegrationTest` (3 ca); đã chạy cả luồng trên trình duyệt với backend H2.

## 3cf. Lên cấp nhân vật (v259, 2026-12-23)

F51, `OriginalGrowthCatalog`, `OriginalRewardService.addPlayerExp`, `screens/growth.js` (`UILevelUp`); dữ liệu `hvbv_growth_export.py` → `original-growth.json`.

- Lên mỗi cấp nhận TAB_RoleExp.HeroLvDrop: 10 Kim Cương ở cấp 2–10, cứ thêm 10 cấp thì tăng 10. Server cộng ngay lúc lên cấp.
- Màn UILevelUp hiện cấp cũ → mới, thưởng và 2 chức năng sắp mở (TAB_Source.LevelShow). Bỏ các giải liên server chưa có.
- `UIOpenSystem`, `UILevelRewardBox`, `UIPlayerLevelUp`, `UIOffLine` không làm: client gốc không nơi nào mở; `TAB_OpenSystem` còn là dữ liệu tiếng Trung của game khác.

**QUY ƯỚC Q66** — lên nhiều cấp một lúc thì cộng thưởng từng cấp và hiện một bảng tổng.

**Kiểm chứng:** `OriginalLevelRewardIntegrationTest`.

## 3cg. Diễn hoạt hồi sinh và khiên kèm đòn (v259, 2026-12-23)

Chỉ sửa giao diện: `battle.js` (`releaseWithRebirth`, `rebirth`, `isCastExtra`), `battle-preload.js`.

| Bản gốc | Nguồn | Đã dựng |
|---|---|---|
| Thần Hộ, Hộ Mệnh, Bảo Hộ, Akuma: ngã xuống, `seffect_100180111` `animation_0` chạy hết ở chân, rồi mới hiện lại và có HP | `TAB_Effect` loại 96 → `TAB_EffectPerfor[1091110]`, `Hero.lua:rebirth` | có |
| Khiên / buff / hồi máu kèm đòn sát thương (Homura `545061`) là hệ quả của đòn, không phải lần ra chiêu mới | `TAB_Trigger[54506110]` loại `{4,2,0,1}` | có |
| Asta hồi sinh bằng động tác riêng (`TAB_EffectPerfor[51519211]`, ActionType 9) | | chưa, đang dùng hiệu ứng chung |

- Thánh Linh không thấy mã diễn hoạt hồi sinh trong bảng, nên dùng chung `1091110`.

## 3ch. Trận mở đầu và cốt truyện Đi Ải (v261, 2026-12-23)

F52, `screens/story.js`, dữ liệu `hvbv_story_export.py` → `original-story.json`. Không có API mới.

| Phần gốc | Đã dựng |
|---|---|
| UITheFirst: 3 trận theo kịch bản TAB_FirstFightPlay, lời thoại, câu nói trên đầu tướng, giọng đọc | có, chạy bằng màn chiến đấu chung |
| Super Saiyan, Thần Khí Kiếm Thạch Trung kết trận | có |
| Bỏ qua | có ở cả lời thoại lẫn trận (bản gốc chỉ hiện từ trận 3) |
| TAB_MainStory: lời thoại trước và sau khi thắng ở ải 1, 4, 6, 8, 10 | có |
| TAB_DueldiskStory | không: chỉ dùng cho bài tập Duel Disk của bản gốc |

**QUY ƯỚC Q67**
- Trận mở đầu chỉ hiện một lần, cho tài khoản chưa qua ải nào, chưa xem hướng dẫn Thành Chính và chưa tắt hướng dẫn. Trạng thái dùng chung với hướng dẫn tân thủ, khóa `prologue`.
- Lời thoại là sự kiện `STORY` chèn vào danh sách sự kiện của trận ở client. Bấm Bỏ qua trận thì bỏ luôn lời thoại sau trận.

**Sửa kèm:** Thợ Săn và Vua Kiến dùng đúng nền sân 6 và 142; lời thoại Suton Oshan dùng chung `openStory`.

**Kiểm chứng:** diễn 3 trận mở đầu trên trình duyệt với backend H2 tới đoạn Ainz nói ở hiệp 2 trận 3.

## 3ci. Rimuru ở ô Viện Quân (v260, 2026-12-23)

Trước đây hiểu nhầm là Rimuru đứng trong sân thì hỗ trợ. Đối chiếu `report_63501`, `report_2075`, `UIFight.lua` (`SpecialCase = 1` → `helperskill`): Rimuru là tướng duy nhất tung chiêu ngay từ ô Viện Quân.

| Lúc nào | Việc | Nguồn |
|---|---|---|
| Đang ở ô Viện Quân, hiệp 1, 3, 5..., tới lượt theo tốc độ | Hồi % HP tối đa; Chiến Binh / Pháp Sư tăng công, Tank / Hỗ Trợ tăng thủ theo chỉ số của Rimuru, 2 lượt, xua tan được | `TAB_Skill` 635016 |
| Có đồng đội tử vong, tới lượt Viện Quân | Hồi sinh 1 người thay vì vào sân, mỗi trận 1 lần, từ hiệp 2 (`StartRound` 2) | 635015 |
| Có người tử vong lần nữa | Rimuru vào sân như Viện Quân thường | `atype` 3 |
| Ở trong sân từ đầu trận hoặc vừa vào sân | Cả đội Miễn S.Thương 2 lượt, chỉ một lần; không hồi HP, không hồi sinh | 635014 |

- Số liệu chạy thẳng từ kịch bản gốc (`SkillScriptRunner.castExternal`), gọi trong `CombatEngineService` (`castRaphael`, `raphaelRevives`). Diễn hoạt 63501510 / 63501511, động tác `helper_skill`, chờ bằng `helper_holdon`. Buff công / thủ kèm hào quang `sbuff_33` (v264).
- Hào quang buff riêng của từng tướng nằm ở `HERO_AURAS` trong `screens/battle.js` (v265, `TAB_Buffer.u_BuffEffect`): Rimuru 33, Beerus 31 (51508411), Madoka 5 (44508134), Gojo 42 (52517311). Lục Nhãn của Gojo nay có biểu tượng 5 tầng Miễn S.Thương trong 4 hiệp và tối đa 3 tầng Tăng Công, khớp `report_52517`.

**QUY ƯỚC Q68**
- Đồng đội gục ngay hiệp 1 thì Rimuru vào sân luôn, vì chiêu hồi sinh có `StartRound` 2; không có biên bản gốc cho trường hợp này.
- Tốc độ cộng thêm của Chiến Xa có tính khi xếp lượt cho Rimuru ở ô Viện Quân.
- Lượt Viện Quân của bản gốc nằm cuối hiệp, ở đây là đầu hiệp sau (như Q32).

## 3cj. Asuka Langley: Bạo tẩu, Ấn Ký Sứ Đồ, khiên Vách Tim (v262, 2026-12-23)

Bổ sung và thay phần Asuka ở mục 3av.

| Bản gốc | Nguồn | Trước đây | Nay |
|---|---|---|---|
| Đánh thường cường hóa có động tác `superskill`, EVA hiện trên sân | `TAB_EffectPerfor[43517050]` | phát động tác đánh thường | đúng `perf.ult` |
| Khiên Vách Tim có hình riêng, phần Bảo vệ không có hình | `TAB_Buffer[435171x1]` → `sbuff_46`; `[43517110]` | dùng khiên xanh và tia sét của Thor | đúng |
| {Ấn Ký Sứ Đồ} hiện icon, số tầng, hình ở chân | `TAB_Buffer` Type 132, icon 132, `sbuff_47` | không hiện gì | `StatusEffectType.APOSTLE_MARK` |
| Tỉ lệ, giảm kháng bạo, % nổ của Bạo tẩu theo cấp kỹ năng 3 | `TAB_Trigger[435175x0]` | lấy nhầm theo cấp nội tại 4 | theo cấp kỹ năng 3 |
| Từ 8 tầng: đòn Bạo tẩu kế tiếp kích nổ trước khi trúng | `TAB_Trigger[435175x0]` mốc `[2]`, điều kiện `{132, 8}` | nổ ngay khi đủ 8, kể cả do bị đánh | đúng |
| Tối đa 10 tầng | `CoexistValue` 10 | 8 | 10 |
| Không có màn biến hình | `TAB_Buffer[435173x0]`, `IsShow` 0 | tự thêm động tác, rung màn | chỉ hiện chữ |

- Mô tả kỹ năng 435173 ghi "3 mục tiêu ngẫu nhiên", mô tả đòn 435175x ghi "hàng có số người nhiều nhất". Đang theo 3 mục tiêu ngẫu nhiên, vì mã `$17` ở mọi kỹ năng khác đều là 3 mục tiêu ngẫu nhiên.

**Kiểm chứng:** `AsukaCombatTest` (4 ca); đã xem Vách Tim, Bạo tẩu, ấn ký và lúc nổ trên trình duyệt bằng trận mẫu.

## 3ck. Chat riêng và danh sách đen (v263, 2026-12-23)

`PrivateChatService`, `/api/chat/private`, `/api/chat/blocks`, `screens/chat.js` (thẻ "Chat riêng" của UIChat), `screens/friends.js` (thẻ thứ 4 của UIFriend), `screens/player-detail.js`. Bảng mới `chat_blocks`; `chat_messages` thêm cột null được `receiver_id`, `seen`, `hidden_by_sender`, `hidden_by_receiver`.

| Phần gốc | Đã dựng |
|---|---|
| Hàng đầu người đã nhắn, khung tin, xóa cuộc trò chuyện, chấm đỏ tin chưa đọc | có |
| Mở từ danh sách bạn, từ Chi tiết người chơi | có |
| Cấp 10, chênh không quá 30 cấp, ải 131 hoặc VIP3 (TAB_Chat[5], TAB_GlobleValue 10055, 10170, 10171), giữ 50 tin | có |
| Danh sách đen 100 người, chặn thì hủy bạn bè | có |
| Chat liên server, cùng tỉnh, báo cáo người chơi | không |

**QUY ƯỚC Q69**
- Bạn bè nhắn cho nhau chỉ cần cấp 10; các điều kiện còn lại dành cho người lạ, để chống làm phiền.
- Chặn là một chiều: mình không thấy tin của họ ở mọi kênh, họ không nhắn và không kết bạn với mình được.
- Xóa cuộc trò chuyện chỉ ẩn ở phía mình.
- Lời mời đã gửi chuyển sang thẻ Lời mời, nhường thẻ thứ 4 cho danh sách đen như bản gốc.
- CSB không có nút chat ở Chi tiết người chơi (mã gốc gọi `Button_sparring_0`), nên dựng thêm nút "Nhắn tin" cạnh So tài.

**Kiểm chứng:** `PrivateChatIntegrationTest` (3 ca), `Group3SocialApiIntegrationTest`.

## 3cl. Nối tiến độ chế độ mới, liên server, mảnh nhỏ (v266, 2026-12-23)

**Huy Hiệu Thợ Săn (`TAB_MainQuestAdv`) đọc đúng nguồn, bỏ quy đổi ở Q21 điểm 1:**

| Loại | Nhiệm vụ | Nguồn |
|---|---|---|
| 28 | Khiêu chiến Thánh Điện | bộ đếm tích lũy 28 |
| 39 | Mê Cung Ảo Cảnh | tầng cao nhất (`original_mode_runs` MAZE); việc "vượt 1 tầng" tính khi đã sang tầng 2 |
| 60 | Khiêu Chiến Giới Hạn | ải cao nhất (`OriginalTrialState.maxLevel`); việc "tham gia 1 lần" tính bộ đếm 8 |
| 105 | Thợ Săn x Thí Luyện | ải cao nhất (HUNTER) |
| 106 | Tiêu Kim Cương ở tiệm | bộ đếm 106, bỏ ước lượng 100 KC mỗi lần mua |
| 107 | Phụ bản EXP | bộ đếm 107 mới (trước đếm chung mọi phụ bản) |
| 111 | Viễn Chinh vượt N bản đồ | số bản đồ mở hết rương, ghi khi mở rương và khi vào màn |
| 114 | Mua Vàng | bộ đếm 114 (trước cộng cả phụ bản Vàng) |

`TAB_MainTask` loại 82: tham số 2 là phụ bản EXP, còn lại là phụ bản Vàng. Nút "Đi ngay" trước phát sự kiện không ai nghe nên không chuyển màn; nay mở đúng màn.

**Liên server ("Sắp ra mắt"):** Võ Đạo ở Thành Chính, Guild Chiến, Xếp hạng liên server, kênh Liên SV trong Chat, các nguồn 68/96/115/121/154/163/340/343/374/375 ở "Cách nhận". Tiệm Võ Đạo vẫn mở vì Điểm Võ Đạo nhận được từ Giải Vô Địch.

**Mảnh nhỏ:** vòng sáng dưới chân thủ vệ Viễn Chinh (`ModelAdd` → `sbuff_21`, `sbuff_33`); tiệm mỗi ô một món bày đủ hàng (Đổi Thứ Nguyên 53 món).

**QUY ƯỚC Q70**
- Người đã nhận thưởng theo cách tính cũ giữ nguyên phần thưởng; nhiệm vụ chưa nhận tính lại theo nguồn đúng nên số đang hiện có thể giảm.
- Báo cáo người chơi không làm: nút gốc luôn xám và hàm xử lý rỗng (`UIChatAdd:reporting`).
- Đánh bán tự động (BL-47) không làm: bản gốc không có, trận do server tính xong rồi phát lại.

**Kiểm chứng:** `HunterBadgeModeProgressIntegrationTest` và các bộ test Viễn Chinh, Mê Cung, nhiệm vụ, phụ bản, tiệm.

## 3cm. Sự kiện có đủ số liệu trong APK (v268, 2026-12-23)

`OriginalEventCatalog/Service/ApiController`, `OriginalPrivilegeService`, `screens/events.js`, `original-events.json.gz` (xuất bằng `art-src/tools/hvbv_event_export.py`). Tiến trình lưu ở `original_mode_runs` (`EVENT_GIFT`, `EVENT_TRAINING`, `EVENT_THOUSAND`, `PRIVILEGE`), không thêm bảng. Danh sách toàn bộ sự kiện gốc và phần còn thiếu: `docs/SU_KIEN_HVBV.md`.

| Sự kiện | Bảng gốc | Luật |
|---|---|---|
| Mạnh Hơn (502, cấp 30) | `TAB_ExtraGift` 57 dòng | 8 loại, mỗi loại 7 gói mua lần lượt bằng Kim Cương, cài lại mỗi ngày; loại Bồi dưỡng có gói miễn phí lúc 0h, 12h, 18h |
| Huấn Luyện Cực Hạn (6001, cấp 20) | `TAB_ExtremeTraining` 14 ải × 3 boss | Ải i mở và hết hạn theo giờ trong bảng, hạ lần lượt Thường, Khó, Ác Mộng; 20 hiệp, nền trận 106 |
| Rút 1000 (6008, cấp 9) | `TAB_Thousand` | Mỗi vòng rút 3 lượt × 10 tướng, giữ một lượt; nhận khi đủ cấp của vòng |
| Đặc quyền Lịch Luyện (501, cấp 6) | `TAB_ActivityChargegift` 22004, 22005; `TAB_GlobleValue` 10037, 10038; `TAB_RandType` 4, 5 | 980 / 1.980 KC, vĩnh viễn: lượt làm mới trả phí thứ 1 chắc chắn có nhiệm vụ Tím, thứ 3 chắc chắn có nhiệm vụ Cam |

**QUY ƯỚC Q71**
- Huấn Luyện Cực Hạn tính giờ riêng cho từng người, từ lần đầu mở màn (server gốc mở theo lịch chung).
- Rút 1000: cặp `u_Drop` đọc là 1 tướng ở nhóm 5★ và 9 tướng ở nhóm 3–4★. Chỉ mở các vòng tới cấp nhân vật tối đa 200; số lượt hiện trên bảng vẫn tính theo 1.020 của bản gốc.
- Lượt rút ở Rút 1000 không tính vào nhiệm vụ triệu hồi (Luật 91).
- Các sự kiện nằm sau một nút "Sự Kiện" ở Thành Chính (bản gốc mỗi sự kiện một nút) để không che bản đồ.
- Sáu đặc quyền còn lại bán bằng tiền thật, APK không có giá nên chưa làm.

**Kiểm chứng:** `OriginalEventIntegrationTest` (4 ca), `F16OriginalRisksIntegrationTest`.

## 3cn. Làm mới mọi cửa hàng trong Tiệm (v269, 2026-12-23)

**QUY ƯỚC Q72** (chủ dự án yêu cầu, khác bản gốc: `TAB_Shop` chỉ cho tiệm 1, 3, 7 làm mới)
- Cả 17 thẻ của màn Tiệm (tiệm 1–8, 14, 19, 23, 38, 39, 42, 44, Hiếm 9001 và Tiệm Xu Bang) làm mới riêng từng tiệm: 100 lượt mỗi ngày, 20 Kim Cương mỗi lượt. Tiệm 3 và 7 trước đây tốn Xu Hồn / Điểm Tầm Bảo, nay cũng 20 Kim Cương.
- Làm mới là bày lại hàng: hạn mua ngày, tuần, tháng của tiệm đó tính lại từ đầu. Hàng giới hạn trọn đời (`LimitType` 4) và món theo tuần 696 của Tiệm Điều Trả không tính lại.
- Tiệm Cung Hades (21, 22) và Tiệm Thí Luyện (40) nằm ngoài màn Tiệm nên không có nút này.
- Lượt làm mới Tiệm Xu Bang đếm chung ở `shop_refresh_json` với mã 9002.

**Kiểm chứng:** `ShopRefreshIntegrationTest` (3 ca), `F11OriginalTreasureAndLuckyIntegrationTest`.

## 3co. Đặc quyền, thẻ và gói quà bán bằng Kim Cương (v270, 2026-12-23)

`EventStoreCatalog`, `OriginalPrivilegeService`, `/api/original/events/store`, `screens/events.js` (`openPrivileges`, layout UIRechargeTitle), dữ liệu `static/classic/data/event-store.json`. Sửa giá hoặc nội dung chỉ cần sửa tệp JSON.

| Đặc quyền | Hiệu lực (`TAB_Vip` loại 2–8) |
|---|---|
| Tốc chiến | +2 lượt miễn phí, +5 lượt mua mỗi ngày |
| Hỗn Loạn | +2 lượt miễn phí (cộng ngay khi mua), +8 lượt mua |
| Bàn Cờ | +1 xúc xắc mỗi 0h và 12h, +6 lượt mua |
| Triệu Hồi / Giám Định | mỗi ngày 2 Vé Triệu Hồi Cao Cấp / 2 Thẻ Di Tích |
| Lịch Luyện Cao Cấp / Hào Hoa | như mục 3cm, vĩnh viễn |

**QUY ƯỚC Q73** (chủ dự án cho tự đặt, khung 5.000–10.000 KC)
- Mọi gói nạp tiền thật của bản gốc đổi thành Kim Cương. Hai đặc quyền Lịch Luyện giữ giá gốc 980 / 1.980 KC.
- Đặc quyền có hạn 30 ngày (bản gốc Triệu Hồi và Giám Định chỉ 7 ngày) cho xứng giá. Mua khi còn hạn thì cộng dồn ngày.
- Thẻ Tháng 5.000, Bạch Kim 10.000, ba Thẻ Tuần 5.000: phải vào nhận mỗi ngày, bỏ ngày nào mất ngày đó.
- Gói quà giới hạn theo tuần, tháng hoặc một lần; nội dung quy theo giá Kim Cương của `TAB_ExtraGift` và các tiệm, lời khoảng 1,3–2 lần.
- Đặc quyền Tiếp Ứng (Độ Thiện Cảm Emilia) không bán vì Emilia đã mở sẵn (Q14).

**Kiểm chứng:** `OriginalEventIntegrationTest` (6 ca), các bộ test Hỗn Loạn, Bàn Cờ, chính tuyến, Lịch Luyện.

## 3cp. Sự kiện theo mốc và sự kiện quay thưởng (v271, 2026-12-24)

**Theo mốc:** `EventGoalCatalog`, `EventGoalService`, `/api/original/events/goals`, `openEventGoals` trong `screens/events.js`, dữ liệu `event-goals.json` (28 sự kiện). Dùng chung một khung cho các màn UIActivityTitle*. Tiến độ là phần tăng thêm của bộ đếm nhiệm vụ kể từ lần đầu vào game trong kỳ.

**QUY ƯỚC Q74** (chủ dự án cho tự đặt mốc và quà)
- Luôn mở: Quà Tăng Cấp, Tiêu KC Mỗi Ngày, Đổi Hạn Giờ; Mục Tiêu 7 Ngày mở 10 ngày từ lúc đạt cấp.
- Xoay vòng 4 tuần, mỗi tuần 3 sự kiện; thêm một chủ đề Đoạt Bảo trong vòng 12 tuần. Tuần tính từ 0h thứ Hai giờ Việt Nam.
- Sự kiện tích nạp của bản gốc đổi thành tích tiêu Kim Cương (cột mới `gems_spent`, cho phép rỗng).

**Quay thưởng:** `EventPlayCatalog`, `EventPlayService`, `/api/original/events/play`, `screens/event-play.js`; phần bảng gốc ở `original-events.json.gz`, giá và quà ở `event-play.json`.

| Sự kiện | Theo bản gốc | Tự đặt (QUY ƯỚC Q75) |
|---|---|---|
| 1067 Xem Bói | 28 ô, tỉ lệ, ô ×N thắp thêm N ô, giải lớn 10–40 ô, 500 điểm mở rương (`TAB_ActivityLottery`, `TAB_ActivityLotteryTimes`, `TAB_GlobleValue` 10425–10429) | Thủy Tinh Xem Bói 50 KC, 100 viên/ngày |
| 1066 Luân Hồi | giá = chênh lệch giá trị × (1 + bản thể đã dùng), tối thiểu 20 (`TAB_ActivityHeroExchange`, 10436–10438) | 1183 giá 100 KC, 200 cái/ngày; mỗi tháng 6 tướng đích giá trị từ 100; nguồn 5★–13★, không khóa, chưa làm Kế Hoạch Hoàn Thiện. Giữ nguyên sao, cấp, bậc, trang bị |
| 1030 Lật Thẻ | 9 mẫu bàn, 7 tổ hợp trúng, 4 hạng (`TAB_ActivityHeartenCard`, `TAB_ActivityHeartenPrice`) | 50 KC một thẻ, 20 bàn/ngày, cài lại 20 KC tối đa 100 lượt; mẫu bốc đều nhau |
| 6004 Lật Trứng | 35 ô, chọn trước quà lớn, 18 chủ đề | 80 KC một ô, 5 vòng/ngày, đổi chủ đề mỗi tuần |
| 1040 Cầu Nguyện | chọn tướng, có mốc chắc chắn | 200 KC một lượt; 5★ 6% (một phần tư là tướng chọn), 10 lượt chắc 5★, 100 lượt chắc tướng chọn; 6 tướng mỗi tuần |

**Kiểm chứng:** `EventGoalIntegrationTest` (4 ca), `EventPlayIntegrationTest` (6 ca).

## 3cq. Đơn Ước Nguyện, Quẻ, Quà Mừng, Game Quốc Vương (v273, 2026-12-24)

`EventBoardCatalog`, `EventBoardService`, `/api/original/events/play`, `screens/event-board.js`, dữ liệu `event-play.json`. Thêm hai sự kiện đếm tướng vào `event-goals.json`: Tăng Sao Có Quà (1064), Sự Kiện Thu Thập (1047).

| Sự kiện | Theo bản gốc | Tự đặt (QUY ƯỚC Q76) |
|---|---|---|
| 6002 Đơn Ước Nguyện | chọn năm món, chốt rồi không đổi, đủ điểm thì nhận, ngày cuối mua bù; 24 chủ đề lễ | kỳ một tuần; điểm từ nhiệm vụ hằng ngày thay cho vật phẩm rơi khi treo máy; mốc 30 / 90 / 180 / 300 / 450; mua bù 20 KC một điểm |
| 6003 Quẻ | tám quẻ bốn hạng (1, 1, 3, 3), có mốc chắc chắn, có làm mới | 80 KC một lượt, 50 lượt chắc Quẻ Cực Phẩm, 3 lần làm mới miễn phí rồi 20 KC, tối đa 100 |
| 6009, 1058 Quà Mừng | mười món xếp tháp, rút không lặp, lượt đầu miễn phí | tổng 3.150 KC cho cả mười món, làm mới mỗi tuần |
| 1062 Game Quốc Vương | tám quân, Quốc Vương được giữ lại, thưởng theo số Quốc Vương | 20% mỗi quân, ba ván một ngày, hai lượt miễn phí rồi 60 KC |

**Kiểm chứng:** `EventBoardIntegrationTest` (5 ca).

## 3cr. Rà từng tướng 5 sao (v274–v278, 2026-12-24)

Đối chiếu script, `TAB_Trigger`, `TAB_Buffer`, `TAB_Effect`, mô tả mọi cấp, Vũ Khí Độc Quyền và biên bản `report_*` của 64 tướng 5 sao. Kế hoạch và phần còn lại: `docs/KE_HOACH_RA_TUONG_5_SAO.md`.

**Chung cho mọi tướng**
- Đòn chia sát thương (`TAB_Effect` Type 101 `{19, trần, phạm vi}`): phạm vi 1 = mọi địch (Gilgamesh `425023`), 2 = cùng hàng dọc (Songoku `51502x`). Tính một lần trên mục tiêu chính `$1`, mọi con chịu cùng con số và cùng bạo kích (report_1065, 1068, 1061).
- Buff chính xác +200% (`TAB_Effect[108200]`) có hiệu lực trước lúc xét né của mục tiêu đầu tiên.
- Mọi mục tiêu đều né thì vẫn có sự kiện ra chiêu (sát thương 0, "nhưng bị né").
- `battle.js`: phần kèm của chiêu bị sự kiện khác chen giữa (Bảo Vệ, Ấn Ký Sứ Đồ, biến hình...) chỉ hiện buff, không diễn lại chiêu (`lastCast`); hai chiêu khác tên liền nhau không gộp.
- Hiệu ứng "khi tấn công" (trigger `{2}`: Angemon, Athena, Rei, Sebastian, Sesshomaru, Akame, DIO) gắn trước khi tính sát thương nên chính đòn đó đã hưởng; sự kiện vẫn hiện sau đòn (`HeroPassiveEngine.beforeHit`).
- Hiệu ứng phủ kín sân (Kaguya, Yhwach, Gojo...) che luôn thanh máu như `Panel_up_effect_layer` z 999 của bản gốc (`SpineStage.onScreenFilled`).
- Chờ hiệu ứng chỉ tới lúc hết hình (`animVisibleEnd`): Railgun của Mikoto tắt ở 0,7 giây nhưng clip dài 3,2 giây, trước đây cả sân đứng yên chờ.

| Tướng | Trước | Nay |
|---|---|---|
| Gilgamesh | Enuma Elish đánh 1 hàng dọc; buff công chỉ phát đầu trận; khiên hiện là Khiên Lửa | mọi địch; Viện Quân vào sau cũng nhận, Gilgamesh gục thì hiệp sau hết; {Dáng Dấp Vương Giả} (`KING_GUARD`, sbuff_34) |
| Gojo | Lĩnh Vực tăng sát thương cho cả đội | chỉ cho Gojo (`TAB_Trigger[525174]` đích 2, Type 57); chữ nổi trên địch hiện màu debuff |
| DIO, Akame | Nội Thương / Trầm Mặc của nội tại bỏ qua kháng khống | tính Khống Chế và Kháng Khống Chế (`OddsType` 1) |
| DIO | Nội Thương thanh tẩy được | không thể thanh tẩy (cờ 0); của Akuma vẫn thanh tẩy được |
| Ishtar | Viện Quân vào sau không có {Vương Miện Lấp Lánh} | có |
| Hades | Vũ Khí Bậc 4 vẫn bị {Suy yếu} | hết |
| Iori | Yatagarasu +10% bạo kích ở mọi cấp | +10% / +15% / +20% từ Lv.3 |
| Yhwach | hút 20% công mỗi đồng đội, đồng đội không mất gì | hút 10%, đồng đội mất 5% |
| Sasuke | Viêm Độn kích hoạt truy kích | không |
| Kuroki Gai | không bao giờ được +35% Choáng lên địch Thiêu Đốt | có |
| Madoka | +10% trị liệu mỗi Ấn Ký Linh Hồn | +15% |
| Angemon | Cấm Trị Liệu 100% ở Lv.1, Lv.2 | 60% / 80% |
| Tsunade | sát thương phải chịu Lv.4–8 dừng ở 31–35% | 32–40% |
| Rem | nội tại tăng bạo kích 2 người ở mọi cấp | từ Lv.2 là 3 người |
| Rei | tốc độ và công có thể vào hai nhóm khác nhau | cùng 2 người (report_1086, 1117) |
| Hiei | không ưu tiên địch {Mất HP} | có |
| Titania | phản kích 80% công | 100% |

**QUY ƯỚC Q77** — ba chỗ bảng và mô tả lệch, đã phân xử:
- Yhwach `615034`: theo bảng. `TAB_Effect[61503431]` = `{3,3,100,20000}{2,1,19,500}`: mỗi đồng đội mất 5% công, Yhwach nhận 200% phần đó = 10% công của họ; mô tả "10% x2" đã tính sẵn hệ số 2. `report_61503`: sát thương Kurumi còn đúng 0,9500 lần sau khi bị thu hồn; Yhwach tăng 1,159 lần nhờ Ishtar và Kurumi (nếu là 20% thì riêng Kurumi đã hơn mức này). Trước đây code cộng 20% và không trừ công đồng đội.
- Esdese `225161` Lv.4–8: theo bảng (62 / 65 / 67 / 70 / 72%). 69 / 70 kỹ năng có tỉ lệ tăng theo cấp ghi số tăng trong mô tả, riêng Esdese chữ đứng yên ở 60%, tức mô tả chưa cập nhật.
- Iori `515153` Lv.1–2: theo mô tả (10% / 15%, từ Lv.3 là 20%) như Q62. Bảng cho mọi cấp chung buffer `51515310`; exporter tách buffer riêng và ghi vào `scriptFixes`. Các biên bản chỉ có Iori Lv.3 nên không kiểm chứng được Lv.1–2 trên server gốc.

**Buff và debuff (v278):** đối chiếu 239 buffer hiện hình của 64 tướng, danh sách và các lỗi đã sửa ở `docs/DOI_CHIEU_BUFF_5_SAO.md`. Tên trạng thái đổi về `TAB_Buffer.s_Show`; buff cùng loại mà chiêu có tên, icon, hình riêng thì khai trong `SKILL_BUFF_LOOK` (`battle.js`).

**Cỡ và chỗ đặt hình buff (v279):** theo `Hero:changeBuffEffectPoint` (`Hero.lua` 2380–2420): hình `sbuff_*` là con của skeleton tướng nên cỡ bằng cỡ tướng (0,30), đặt đúng `BuffPoint` (1 đầu, 2 thân, 3 chân), không dịch thêm. Trước đó 11 trạng thái (Khiên, Khiêu Khích, Bị khiêu khích, Choáng, Trầm Mặc, Thiêu Đốt, Mất HP, Nội Thương Mất HP, Trúng Độc, Lời Nguyền, Cấm Trị Liệu) bị thu nhỏ 13–43%, đa số còn bị dịch chỗ; hào quang Hình thái Ác Ma của Asta nhỏ 8%. `STATUS_META` không còn `sc`, `dx`, `dy`. Lời Nguyền vẫn một hình, ở chân. Chưa làm: quái có `Size` 125 / 150 (`TAB_Monster` 7 con, `TAB_MonsterEX` 260 con) web vẫn vẽ cỡ 100 (chủ dự án quyết định không làm).

**Hiệu ứng trong trận (v280),** đối chiếu cỡ, chỗ đặt, chiều lật và lớp với `Hero.lua`, `Weapon.lua`, `Hearten.lua`, `UIFight.lua`:

| Chỗ | Trước | Nay (theo bản gốc) |
|---|---|---|
| Cánh Bổ Hoàn (`Hero:addAidEffect`) | không có | hiệp 1, trước lượt đầu: tướng có `TAB_AidProject.Round` > 0 xòe cánh sau lưng một lần; mức 1–3 `uieffect_187`, 4–6 `uieffect_246`. BE gửi `BattleUnitSnapshotDto.aidRound` |
| Vòng Chiến Xa mở trận (`uieffect_241`) | hai phe chồng nhau giữa sân, cỡ 0,95 | mỗi phe một bên (360 ± 200, 1040), cỡ 1, chạy hết mới đánh |
| Hình buff bám theo tướng | nổi trên mọi tướng | nằm sát tướng mang buff, tướng đứng trước che được (`attach` trong `spine-stage.js`) |
| Lớp hiệu ứng chiêu | trúng đòn đè lên khởi phát, cảnh nền nằm dưới | trúng đòn < khởi phát < cảnh nền (5 / 990 / 999) |

**Chữ buff, debuff (v286, chủ dự án yêu cầu):** mỗi tướng một hàng chờ (`bubble` trong `battle.js`); từng dòng nổi từ người lên một điểm cố định trên đầu rồi dừng, dòng sau tới thì dòng trước tan, cách nhau 0,32 giây (gốc: chung một chỗ, cách 0,3 giây, `Hero:playBuffActionText`). Tướng đứng sát nhau có điểm dừng lệch cao thấp.

Hình chiêu, đạn, trúng đòn, Thần Khí, Tiếp Ứng: cỡ và chỗ đặt đã khớp. Khác bản gốc và giữ nguyên: hồi máu không có `u_HitEffect` web vẫn hiện `seffect_24510110111`.

**Diễn nhầm buff thành đòn (v281):** cho 4.352 trận thử (96 tướng) chạy qua bộ phát biên bản của `battle.js`, ghi lại mọi lần diễn chiêu rồi so với `TAB_Effect.PerforID`.

| Chỗ | Trước | Nay (theo bảng) |
|---|---|---|
| Homura chiêu 3, nhánh hồi máu (`54506338`) | diễn nhánh đánh, nổ giữa đội địch | `54506315`, ở đội mình |
| Sát thương kèm thêm Type 41 (Orochi, Luffy, Iori, Asuna, Shinsuke), đòn lan Mikasa (103), trảm sát Sesshomaru (107): `PerforID = 0` | mỗi mục tiêu thêm một cú đánh thường | chỉ nhảy số |
| Iori {Banned} | đánh thường lần nữa | `51515410` |
| Lelouch Freyja | hình của chiêu 1 / chiêu 3 | `42515410` |
| Kaguya trì hoãn tử vong | chỉ có chữ | `64502410` |
| Yhwach {Khắc Ấn Chữ Thánh} | chỉ có chữ | `61503410` |
| Phần buff đi kèm khi Gojo truy kích chen giữa chiêu (Kaguya, Sasuke) | diễn lại cả chiêu cho đội mình | chỉ hiện buff (`lastCasts` nhớ theo từng tướng) |
| Mốc sự kiện trùng khung cuối clip | runtime Spine bỏ qua (sai số float32), 73 clip | được phát (`spine-stage.js`) |

**Chia sát thương của Belldandy và Thor (v282):** trong biên bản gốc phần chia (`44506331`, `43513410`) mang `byeffectid` = đòn gốc, client trừ máu cả đội ngay nhịp trúng đòn (`Hero:runChufaEffectById`) và chỉ nhảy số.

| Chỗ | Trước | Nay |
|---|---|---|
| Thứ tự sự kiện (`applyDirectDamage`) | phần chia và phản ứng của người gánh ghi trước đòn gốc | ghi ngay sau đòn gốc; số liệu trận không đổi |
| Phát trận (`gatherShares` trong `battle.js`) | gặp phản ứng (Khiên Lửa, Ấn Ký, Mất HP...) là xả phần chia, từng tướng một | cả đội nhảy số cùng nhịp trúng đòn, phản ứng dồn ra sau |
| Rơi HP cuối hiệp có chia | từng tướng một | cùng một nhịp |
| Người gánh | nổ hình trúng đòn, đạn bay tới, nhảy chữ tên buff | chỉ nhảy số |
| Thanh máu | có lúc nhảy ngược lên giữa đòn | chỉ giảm |

Video ghi trước v282 giữ cách phát cũ (`sharesFollow`).

Diễn hoạt thêm nằm ở `extra_pids` của `hvbv_classic_effects.py`. Chưa làm: nhịp phụ trong chuỗi đòn của Mikasa (`11512311`, `11512312`), Akuma (`33508115`), Yhwach (`61503315`).

**Kiểm chứng:** `FiveStarHeroAuditTest` (18 ca); phát lại trận mẫu của đủ 64 tướng trên Chrome và xem ảnh chụp từng chiêu: 0 ảnh thiếu, 0 lỗi JS.

## 3cs. Lực chiến gồm Viện Quân ở mọi nơi (v277, 2026-12-24)

Lực chiến đội = tướng trên sân + Viện Quân, một nguồn là `TeamBuild.totalPower`; trong biên bản trận là `BattleReportDto.teamPower(phe)`, client cộng bằng `sidePower` (`battle.js`).

| Chỗ sai | Trước | Nay |
|---|---|---|
| Thanh VS trong mọi trận (So tài, Đấu Trường, ải…) | chỉ cộng `initialUnits` | cộng cả `playerReinforcement` / `enemyReinforcement` |
| Video | lưu thiếu Viện Quân | đủ; video cũ tự sửa số khi có người xem lại |
| Đánh ải và các API trận đời cũ | gắn thưởng thì rơi Viện Quân, Chiến Xa khỏi biên bản | `BattleReportDto.withRewards` giữ nguyên mọi trường |
| `RunTeamService.build`, Đấu Trường Toàn Dân | không cộng Viện Quân | có |

**Kiểm chứng:** `FormationPowerPreviewIntegrationTest` (sảnh = bày trận = So tài hai phe = video = đánh ải).

## 3ct. Xếp hạng Grand của Tùy Tùng (v283, 2026-12-25)

`OriginalFollowerRankService`, `GET /api/original/follower-rank`, `screens/follower-rank.js` (`UIMyHeroFollowerRank`, `UIMyHeroFollowerRankList`).

**Theo bản gốc**
- Vào bảng: tướng có Tùy Tùng bậc 6 (Grand Servant). Hạng tính riêng trong từng tướng, theo lực chiến giảm dần (`RankCache.getFollowerRankbyHeroid`).
- Bảng chính: mỗi tướng hiện người mạnh nhất, lọc theo hệ, tối đa 60 ô, ô trống là bóng đen `sbody_100000`. Nút "Grand dự khuyết" mở danh sách của tướng đó.
- Nhãn chỉ có ở hạng 1–10 (`TAB_GlobleValue[10418]`): "Hạng x Toàn SV" (`TAB_Describe` 4473–4482) dưới ô tướng của mình, "Grand No.x" (4339) khi xem tướng.

**QUY ƯỚC Q78** (phần server không có trong APK)
- Lực chiến là lực chiến riêng của tướng, cùng số với màn xem tướng; tính lại mỗi lần mở bảng. Bằng nhau thì tướng có trước đứng trước.
- Tướng Grand xem được chi tiết dù không nằm trong đội hình nào.
- Có một máy chủ nên không ghi tên máy chủ trước tên người chơi.
- Có nhiều bản cùng một tướng Grand thì hàng "Bản thân" hiện bản hạng cao nhất (client gốc lấy bản duyệt sau cùng).

**Kiểm chứng:** `OriginalFollowerRankIntegrationTest` (1 ca, chưa chạy); xem hai màn và hai loại nhãn trên Chrome với dữ liệu giả.

## 3cu. Màn nâng cấp Vũ Khí Độc Quyền, Tùy Tùng, Thẻ Tarot theo bố cục gốc (v284, 2026-12-25)

| Màn | Trước | Nay |
|---|---|---|
| Vũ Khí Độc Quyền | khung tự dựng | `UIHeroUniqueRaise`, `UIHeroUniqueUp`, `UIHeroUniqueOpen`, `UIHeroUniqueRaiseSuc`, `UIHeroUniqueSell`, `UIHeroUniqueDataList` (`screens/hero-raise.js`); giữ nút Tăng cấp để lên liên tục |
| Tùy Tùng | khung tự dựng | `UIMyHeroFollower` hai trang, `UIMyHeroFollowerUp`, `UIMyHeroFollowerResolve` (`screens/hero-raise.js`) |
| Thẻ Tarot | đúng CSB nhưng dời chữ, nút khỏi chỗ gốc | giữ vị trí CSB, thêm số xanh của cấp / bậc sau; cài lại bằng `UICardRaiseSell` |

- Bố cục CSB chỉ lưu vị trí bắt đầu hoạt cảnh; vị trí cuối của `UIMyHeroFollower` lấy từ `windows_action` trong tệp `.csb`.
- PVP tăng / giảm ST của Tùy Tùng cộng dồn 1% mỗi bậc, bậc 6 là 6% (`UIMyHeroFollower.getPvPbasic`). Trước đây mọi bậc chỉ được 1%, trong trận cũng vậy.
- Tăng bậc Vũ Khí Độc Quyền đòi đủ sao của tướng (`TAB_ExclusiveGrade.HeroStar`), trước đây server không kiểm.
- API mới: `POST …/exclusive/reset` (100 KC, `TAB_GlobleValue[10301]`, hoàn 100% vật liệu), `POST …/follower/recycle` (`u_ReturnCost` 100 KC mỗi bậc, hoàn `u_Return`, không hoàn phần xây dựng khế ước).

**Kiểm chứng:** `OriginalHeroExpansionIntegrationTest.raiseScreensPreviewNextStepAndRefundInFull` (chưa chạy); xem mọi màn trên Chrome với dữ liệu giả.

## 3cv. Nút trò chuyện nổi và màn UIChat theo bố cục gốc (v285, 2026-12-25)

- **Nút nổi** (`UIMainHomeChat`, `screens/chat-bubble.js`): từ Lv.10 (`TAB_Source[74]`), mặc định ở (135, 640), kéo được, lệch dưới 5 điểm tính là bấm, nhớ vị trí theo từng người chơi trên máy. Số đỏ = tin Thế giới + Guild + riêng chưa đọc, quá 99 hiện "...". Ẩn khi màn trò chuyện đang mở; nằm dưới các popup và trận đấu.
- **Màn trò chuyện** (`screens/chat.js`): thẻ kênh, hàng tin, đầu tướng kèm khung, bảng 24 biểu cảm (`#01#`..`#24#`, cả tin thành một hình), số đỏ từng thẻ, nút Gửi đếm lùi đều theo CSB. Mở từ nút nổi thì vào kênh đầu tiên có tin chưa đọc.
- `GET /api/chat/unread?world=&guild=` trả số tin sau mốc đã đọc; mốc Thế giới và Guild lưu ở máy người chơi như bản gốc, tin riêng dùng cột `seen`.

**QUY ƯỚC Q79:** hỏi tin mới mỗi 8 giây (bản gốc server đẩy); mỗi kênh đếm tối đa 50 tin. Thời gian chờ giữ 3 giây cho mọi kênh (gốc 5 giây ở Thế giới). Chưa có chia sẻ vật phẩm, trang bị nên ẩn ba thẻ đó trong bảng biểu cảm; kênh Liên SV báo "Sắp ra mắt".

**Kiểm chứng:** `PrivateChatIntegrationTest.bubbleCountsOnlyNewMessagesFromOthers` (chưa chạy); xem trên Chrome với dữ liệu giả.

## 3cw. Thêm tướng Uzumaki Naruto 51518 từ APK 2.2121.4 (v287, 2026-12-25)

- **Tách dữ liệu:** `art-src/tools/hvbv_hero_patch.py <assets APK mới> <assets cũ> <heroId>` ghi bảng bổ sung `TAB_*_51518.lua`, `animation_config_51518.lua` và 37 tệp hình / Spine / âm thanh vào bộ assets cũ, không sửa bảng gốc. Phải chạy cho cả `Downloads\game\assets` (nơi server phục vụ `/classic-game/**`) lẫn bản sao trong repo.
- **Chiêu chủ động:** Rasengan (515181), Bom Vĩ Thú (515183) chạy thẳng từ script gốc.
- **Nội tại:** `CombatEngineService.narutoRoundStart` chạy trigger {12} của Trạng thái Tiên Nhân (515184, một lần khi vào trận) và Áo Vĩ Thú (515182, từ Lv.3 mỗi hiệp một tầng, tối đa 5).
- **Nguồn nhận:** APK chỉ có `TAB_WishTotal`, nên vào danh sách sự kiện Ước Nguyện (`event-play.json`); không có trong triệu hồi thường, đổi tướng.

**QUY ƯỚC Q80:** chỗ bảng lệch mô tả thì theo mô tả: Rasengan bỏ qua 10% / 20% thủ ở Lv.1 / Lv.2 (bảng 30%); Tiên Nhân Lv.1 hút HP 8% (bảng 5%) và đồng đội chưa tăng được trị liệu. Vũ khí Băng Đeo Trán: bậc 0 và 5 trỏ tới kỹ năng không có trong bảng, bậc 1 trỏ nhầm "Công +3%"; đã đặt theo mô tả (công 3%, miễn vật lý / ma pháp 10%, kháng bạo 10%). "Rasengan tăng 10% bạo kích, 3 lượt" cộng sau khi thi triển, như các vũ khí khác. Đội máy không dùng tướng này để giữ nguyên đội hình cũ. Hai trạng thái mới dùng chung ảnh `buff_31` vì APK không có ảnh `buff_112`.

**Kiểm chứng:** `NarutoHeroTest`; chưa xem trên trình duyệt.

**QUY ƯỚC Q81 (v288):** Naruto bán ở Tiệm hệ giá 110 Thẻ Anh Hùng theo yêu cầu chủ dự án. `TAB_ActivityHeroExchange` không có dòng này; giá lấy bằng Asta, Gojo, Bayonetta (cùng Ám, Thần Cấp). Chỉ thêm ở `original-faction-summon.json` (id 66), xuất lại file từ bảng gốc thì phải thêm lại.

## 3cx. Âm thanh chiến đấu gốc từ APK 2.2121.4 (v289, 2026-12-25)

- Thêm 256 tệp `.ogg` gốc vào `res/music/effect` (cả `Downloads\game\assets` lẫn bản sao trong repo): 153 giọng chiêu thay cho bản `.mp3` chủ dự án tự thêm, 103 tệp trước đây thiếu (`StartSound_*`, `HitSound_*`, giọng 60012–60014, 70001–70010...). Đủ mọi mã mà `TAB_EffectPerfor` trỏ tới.
- Bản `.mp3` đã thay cất ở `Downloads\game\assets\_voice_tu_them`. Muốn dùng lại thì chép về `res/music/effect`, bỏ tệp `.ogg` cùng tên rồi chạy `hvbv_audio_map.mjs`.
- `HitSound` dùng tệp gốc, không mượn `StartSound` của tướng khác nữa.
- Còn 70 `.mp3` tự thêm, phần lớn là giọng chiêu 1: bảng gốc để `BigSound = 0`, tức bản gốc không có giọng ở các chiêu đó.
- **Ngoại lệ Songoku (v290, chủ dự án yêu cầu):** `515021`, `515022` dùng lại bản `.mp3` tự thêm; bản `.ogg` gốc cất ở `Downloads\game\assets\_voice_goc`. Đừng chép lại `.ogg` vào `res/music/effect`, vì `hvbv_audio_map.mjs` ưu tiên `.ogg`.

## 3cy. Phòng ST khác thường giảm theo tỉ lệ (2026-12-25)

**QUY ƯỚC Q82:** ST khác thường (Lời Nguyền, Thiêu Đốt, Mất HP, Trúng Độc) nhân với `1500 / (1500 + tổng điểm phòng ST khác thường)`, trước đây trừ thẳng số điểm nên gần như vô dụng khi sát thương lên hàng triệu. `TAB_Describe[4443]` chỉ ghi "Cách tính tương tự phòng", công thức nằm ở server gốc; số 1500 do chủ dự án chốt, không phải số gốc. Dị Phòng I–IV (200 / 400 / 600 / 800 điểm, đúng bảng) giảm 11,8% / 21,1% / 28,6% / 34,8%. Asuka, Bổ Hoàn Thiên Sứ Sa Ngã, ngọc Máy Dẫn Lực cộng chung điểm.

**Bảng thuộc tính chi tiết (v291):** `UIMyHeroAttribute` hiện thêm Miễn vật lý (16), Miễn ma pháp (17), Phòng ST khác thường (127), gồm cả phần từ thiên phú (`StatCalculatorService.withDisplayedGuards`, chỉ để hiển thị). Sửa các dòng Khống chế, Kháng khống, Né, Trị liệu, Được trị liệu, Kháng ST bạo đọc sai tên trường nên luôn là 0%.

**Miễn thương với ST khác thường (2026-12-25):** theo `TAB_Describe[4411]`, `[4420]`, `[4428]`, `[4430]`, Lời Nguyền và mọi loại rơi HP cuối hiệp chịu Miễn thương chung (tối đa 60%), không chịu miễn vật lý / ma pháp. Trước đây rơi HP bỏ qua Miễn thương, còn Lời Nguyền bị miễn vật lý giảm (`CombatUnit.getAbnormalDamageReductionMultiplier`).

**Thẻ trung tâm (v292):** biểu tượng vàng `attribute_1001` và hiệu ứng `uieffect_107` ở màn tướng, Thư Viện chỉ theo `TAB_Hero.IsCoreHero` (`UIMyHero.lua:1142`, `UIHandbook.lua:322`), 36 tướng. Trước đây 5 sao hoặc tư chất từ 14 cũng bị tính.

**Danh sách tướng và dấu "Thẻ Trung Tâm" (v293):** lưới `UIMyHeroBag` 5 cột trải hết 640px như `g_createListViewItemNew`, huy hiệu "Trận" và nhãn hạng về đúng chỗ CSB. Dấu "Thẻ Trung Tâm" ở màn tướng luôn hiện với thẻ trung tâm; bản gốc ẩn từ Lv.150 để nhường chỗ huy hiệu Tùy Tùng, ở đây dời xuống dưới huy hiệu (khác bản gốc, chủ dự án yêu cầu).

**Thư Viện (v294):** dựng theo `UIMyHeroBag.lua:updateHeroBookType` / `updateHeroBook`: ô lớn `Panel_heroitem_big`, 4 ô mỗi hàng, chia nhóm độ hiếm (`getQualityLevel`), sao / cấp / nền / thứ tự lấy từ dòng `TAB_StarModel` có `HandbookDisplay` (trường `handbook`, `showQuality` trong `hero-catalog.json`). Khác bản gốc: tab Tất cả vẫn hiện nhóm Hỗn Loạn để khớp số đếm và phần thưởng; giữ nhãn thưởng Kim Cương; chưa có hiệu ứng viền động `uieffect_303` / `uieffect_100`.

## 3cz. Trần bạo kích, {Triệt tiêu} của thẻ Hamon, vũ khí Orihime Bậc 2 (2026-12-26)

**QUY ƯỚC Q83:** tỉ lệ bạo trong trận = bạo kích (cộng đủ mọi buff, không chặn trần) − kháng bạo của mục tiêu, sau đó mới giới hạn tối đa 95% (`CombatEngineService.MAX_CRIT_CHANCE`). Trước đây chặn 95% (cả chỉ số ngoài trận lẫn trong trận), trừ kháng bạo rồi chặn tiếp 85%, nên phần vượt trần bị mất. Bảng gốc không ghi trần bạo kích; các chỉ số đối kháng có trong bảng đều trừ trước, giới hạn sau (`TAB_GlobleValue[5]`, `[10]`). Số 95% do chủ dự án chốt, không phải số gốc. Kháng bạo vẫn tối đa 60%. Chỉ số ngoài trận (`OriginalHeroStatCalculatorService`, `StatCalculatorService`) không chặn trần, bảng thuộc tính có thể hiện trên 95%; lực chiến chỉ cộng 5 điểm cho mỗi 1% bạo.

**Thẻ Hamon (`TAB_DuelCard` 3910–3955):** `TAB_Buffer` 1239110 / 1239120 → `TAB_Effect` 1239111 / 1239121 (Type 135) nuốt 1 / 2 buff nhận sau đó, thuộc các `TAB_Buffer.Type` ghi trong bảng (28 bạo kích, 31 công, 32 khiên, 34, 40 miễn thương / thủ, 43, 45, 49, 50, 62, 66, 72 tốc độ, 75–79). Trước đây chỉ hiện biểu tượng.

| Thẻ | Sát thương | Tỉ lệ | Số buff bị nuốt | Mục tiêu |
|---|---|---|---|---|
| 1–4 sao (3910–3940) | 190 / 243 / 312 / 399% | 60 / 70 / 80 / 90% | 1 | công cao nhất |
| 5 sao (3950) | 510% | 100% | 2 | công cao nhất |
| Tiến hóa 1–3 (3951–3953) | ST thực 110 / 118 / 126% | 100% | 2 | công cao nhất |
| Tiến hóa 4–5 (3954, 3955) | ST thực 134 / 142% | 100% | 2 | 2 người công cao nhất |

**QUY ƯỚC Q84:** {Triệt tiêu} chỉ nuốt buff người chơi nhìn thấy. Buffer ẩn (`IsShow = 0`, phần cộng nội bộ của một đòn như "Chắc chắn Bạo Kích") không bị nuốt và không trừ lượt chặn. Bản đồ loại cho buff gắn thẳng bằng trạng thái: `CombatUnit.buffTypeCode`.

**Orihime Bậc 2 (14451621):** `TAB_Effect[144516210]` Type 125 `{445161, 38, 40}` đổi nhóm mục tiêu của chính buff bạo trong chiêu từ 1 lên 3 đồng đội công cao nhất (`CastEffect.swapTargets`). Trước đây cộng thêm một buff 20% riêng, nên người công cao nhất nhận hai lần.

**Kiểm chứng:** `HamonBuffBlockAndCritTest` (đủ 10 cấp thẻ Hamon).

## 3da. Lời Nguyền không thể giải (v295, 2026-12-26)

**QUY ƯỚC Q85 (chủ dự án chốt 2026-12-26):** không hình thức giải nào gỡ được Lời Nguyền. Khác bảng gốc: mọi dòng `TAB_Buffer.Type = 48` có `Flag = 2` (thanh tẩy được), và mô tả Inori `545144` phải ghi riêng "ngoại trừ {Lời nguyền}".

- Lời Nguyền chỉ mất khi bộc phát cuối hiệp thứ 2, bị kích nổ (Meliodas, Ainz), hoặc người mang tử vong rồi hồi sinh.
- Chặn ở một chỗ: `StatusEffectType.isUncleansable()`. Áp dụng cho Tịnh Hóa, Thanh Tâm, Thiên Sứ Mưa, biến hình của Songoku / Asta, `TAB_Effect` Type 53, chiêu 1 của Ainz, thẻ Rồng Tinh Quang, Vũ Khí Độc Quyền, thánh vật xóa debuff.
- Lời Nguyền không chiếm lượt: "xóa 1 debuff" chọn trong các debuff còn lại. Thanh Tâm chỉ chọn đồng đội còn debuff giải được (`hasCleansableDebuff`), trước đây có thể báo "xóa 0 trạng thái xấu".
- Chặn được, không giải được (chủ dự án chốt): Miễn Nhiễm và Kháng / Triệt Tiêu Debuff chặn Lời Nguyền lúc gắn; đã dính rồi thì các hiệu ứng này không gỡ.
- Không đổi: chiêu cuối của Orochi vẫn tính Lời Nguyền là debuff để tăng hệ số (`cleansableStacks`).

**Kiểm chứng:** `OriginalCurseMechanicTest.noCleanseEverRemovesTheCurse`, `purifyTalentLeavesTheCurseToBurst`, `deathStillClearsTheCurse`.

## 3db. Kế Thừa Trang Bị và Tháp Cộng Hưởng theo bản gốc (v303, 2026-12-26)

Nguồn: `UIResonance.lua`, `UIResonanceSelect`, `UIResonanceEquip`, `UIResonanceShow`, `UIResonanceUnloads`, `UIResonanceIncrease`, `ResonanceCache.lua`, `TAB_Resonance*`, `TAB_Arrang.IsResonance`.

**Kế thừa trang bị**
- Tướng Con dùng đồ của tướng Cha theo từng ô: trang bị, Ấn Ký, Phụ Linh, Thiên Phú, Bảo Khí. Mỗi ô Ấn Ký / Thiên Phú / Bảo Khí có thể đổi riêng sang đồ của Con (bitmask `Rune` / `Fixed_skill` / `Treasure`, bit bật = dùng đồ của Con).
- Chỉ đồ đạt phẩm chất trong `TAB_ResonanceEquip` mới truyền: trang bị đỏ 3★, Bảo Khí `{4,3}`, Ấn Ký V, Thiên Phú cao cấp. Trước đây đòi nhầm Ấn Ký VI.
- Đổi loại khi Cha và Con khác nhóm sát thương (`HeroType` 1, 3 vật lý; 2, 4 phép), giữ nguyên bậc:
  - Thiên Phú và kỹ năng Ấn Ký theo `TAB_ResonanceSkill`: 10902 ↔ 10903, 10905 ↔ 10914, 10917 ↔ 10922, 10924 ↔ 10918.
  - Thuộc tính theo `TAB_ResonanceAtt`: 14 ↔ 15.
  - Đổi trên bản sao lúc tính, không ghi vào đồ của Cha.
- Cha và Con không ra trận chung, trừ chế độ có `TAB_Arrang.IsResonance = 1`.
- API: `GET /api/resonance/equip/groups/{p}/lineup-check`, `PUT .../children/{c}/toggle?kind=&slot=&own=`. Mọi API mặc, tháo, nâng cấp ở ô đang kế thừa đều bị chặn. Loadout trả `inherited`, `inheritParentId`, `inheritedRelicSlots`, `gearInherited`.

**Tháp Cộng Hưởng**
- Ô mở bằng Đá Cộng Hưởng `1014` theo `TAB_Resonance`, bỏ cách mở 500 KC. Tài khoản mới có 1 ô.
- Trần biên độ tính theo sao trong lịch sử của Tháp (`tower_history_json`), không tính theo tướng đang có.

**QUY ƯỚC Q86 (khác bản gốc hoặc server gốc không có trong APK):**
1. Thẻ Tarot và Máy Dẫn Lực cũng kế thừa (chủ dự án yêu cầu 2026-12-26). Bản gốc chỉ có 5 loại ở trên.
2. Ô kế thừa có thêm ổ khóa `common_194`, ngoài khung gốc `common_394`.
3. Đồ riêng của Con được giữ nguyên, tạm ẩn và khóa, tự trở lại khi gỡ kế thừa; không tốn KC cài lại như `TAB_Describe[1326]`.
4. Ô Cha để trống hoặc không đạt phẩm chất thì ô của Con trống và vẫn khóa.
5. Tài khoản có từ trước giữ 6 ô mở sẵn (`base_slots`). Tháp đã Tăng Biên Độ từ trước được ghi các tướng 12★ trở lên đang có vào lịch sử một lần.
6. Chủ Tháp cùng cấp xếp theo sao; bản gốc xếp theo lực chiến. Chưa sửa.

**Chưa làm:** viền sáng `uieffect_26` ở màn Cài kế thừa.

**Kiểm chứng:** `OriginalEquipInheritanceIntegrationTest`, `F20OriginalResonanceIntegrationTest`, `ResonanceServiceTest`, `OriginalHeroSoulIntegrationTest`.

## 3dd. Kiểm tra thiên phú Dị Phòng (2026-12-28)

Theo bảng gốc trong APK, Chip Dị Phòng (`TAB_Item[1000949]`, SkillID 10949) có bốn cấp bị động (`TAB_Skill[6109491..6109494]`). Mỗi cấp I–IV lần lượt cho 200, 400, 600, 800 điểm Phòng ST khác thường (`TAB_Attribute[127]`). Khi Chip và Ấn Ký cùng có Dị Phòng, chỉ cấp cao nhất có hiệu lực. Đội thủ giữ nguyên cấp này.

Theo Q82, hệ số sát thương khác thường phải chịu là `1500 / (1500 + tổng điểm 127)`. Riêng Dị Phòng IV cho hệ số `1500 / 2300` khi Trúng Độc, Chảy Máu, Nội Thương và khi kích nổ Lời Nguyền. Sát thương thường giữ nguyên.

Đã sửa hai nguồn điểm cộng chung với Dị Phòng.

- Thiên Sứ Sa Ngã (Bổ Hoàn 14181/14182) đã cộng 200/280 điểm qua thuộc tính kỹ năng. Bỏ phần cộng lần hai theo cấp Bổ Hoàn trong `CombatUnit.getAbnormalGuard()`, đưa 400/560 điểm trong trận về đúng 200/280.
- Tư Thế Vạn Giải 18★/23★ (ví dụ `TAB_Skill[30111/30112]`) trước đây chỉ tính điểm này vào lực chiến. `OriginalHeroStatCalculatorService` nay cộng 100/200 điểm vào thuộc tính 127 dùng chung cho bảng thuộc tính và trận đấu. Công thức lực chiến giữ nguyên.

**Kiểm chứng:** `OddGuardTalentOriginalTest` dựng đội từ tướng và trang bị lưu trong H2. `OriginalCurseMechanicTest` kiểm tra riêng trường hợp chỉ có cấp Bổ Hoàn mà chưa có thuộc tính 127.
