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
  1. Các nhiệm vụ `TAB_MainQuestAdv` thuộc chế độ mở rộng G1 chưa có (`Type 28/39/60/105/111`: Thánh Điện, Mê Cung, Giới Hạn, Thợ Săn x Thí Luyện, Viễn Chinh) được ánh xạ sang tiến độ PvE thật tương đương (`towerFloor`, `purLayer`, `campaignLevel`) để người chơi có thể hoàn thành đủ cả 32 bậc Huy Hiệu Thợ Săn mà không bị kẹt mềm.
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
    - `72`: Thế Giới Hỗn Loạn → gắn ở **F44**.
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
- Không chia (không phải đòn tấn công): DoT theo lượt, phản sát thương (Gai), Ấn Ký Sứ Đồ phát nổ.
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
- "Sau 2 lượt" = cuối lượt thứ 2 của đơn vị mang lời nguyền (chủ dự án chốt 2026-12-22); dính ngay trong lượt của chính mình thì lượt đó không tính. Bị khống chế vẫn đếm lượt và bộc phát.
- Sát thương chốt lúc gắn theo Công hiện tại và Tăng ST chung của người thi triển; không xét phòng ngự, bạo kích; không chia qua Kết Giới Linh Hồn. Các tầng hết hạn cùng lúc gộp thành một lần mất HP.
- Thanh tẩy gỡ mọi tầng và không gây bộc phát.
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

**Kiểm chứng:** `OriginalCurseMechanicTest` (20 test), `OriginalHeroExpansionIntegrationTest.aidSkillSelectionAndExclusiveCurseReachCombat`.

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
- Asuna Bậc 3: Mất HP 20% Công mỗi lượt (`TAB_Effect[31514131]`). Nội Thương: 7% HP tối đa người gây (`TAB_Effect[33508430]`), trừ ở đầu lượt như các loại rơi HP khác.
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
- Giam cầm dùng chung trạng thái Đóng Băng (`TAB_Buffer` Type 56) của engine.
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
- **Chưa làm:** mở khóa Viện Quân (`TAB_Source[114]` cấp 90 + 4 nhiệm vụ `TAB_SupportTask`, `UIHelpTask`), cấp 130 mới cường hóa Chiến Xa (`TAB_GlobleValue[10353]`), Viện Quân và Chiến Xa bên phòng thủ.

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
- Rimuru: "hồi 2 lượt" = hiệp 1, 4, 7...; % công / thủ là của Rimuru, cộng thẳng cho đồng đội.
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
- Rimuru hồi sinh 1 lần mỗi trận, ở đầu hiệp sau khi có đồng đội tử vong; Viện Quân khi đó đứng vào ô trống bất kỳ.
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
- Chưa có nhãn hạng Tùy Tùng "Grand No.x".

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
- Giảm Tốc nhân hệ số Khống Chế / Kháng Khống Chế như Khiêu Khích, vì cùng `OddsType = 1` trong `TAB_Trigger`.

**Kiểm chứng:** `OriginalTalentIntegrityTest`, `Talent48CatalogAndStatRegressionTest`.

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
- Nút bỏ qua hiện sau 4 giây (gốc 10 giây).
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
- Người dự là Top 128 Đấu Trường, thiếu thì thêm đội máy cho đủ 64 (`academy.champion.min-entrants`). Điểm vào giải bằng 2% điểm Đấu Trường.
- Vòng loại ghép theo điểm, không gặp lại đối thủ cũ; lẻ người thì người lẻ được tính thắng. Hạt giống mỗi nhóm: 1–8, 4–5, 2–7, 3–6.
- Hết giờ trận: bên gây nhiều sát thương hơn thắng. Kết quả chỉ trả về trong 60s cuối của vòng.
- Trận dự đoán ưu tiên người chơi thật, rồi lực chiến sát nhau, rồi lực chiến cao. Xu phát từ vòng đầu tiên người chơi mở màn.
- Server bật sau khi giải đã hết giờ thì bỏ ngày đó; tắt giữa chừng thì bật lại chạy tiếp. Giữ 7 ngày lịch sử. Bình luận chạy chỉ ở bộ nhớ.
- Bảng nhắc hiện từ 21:00 tại Thành Chính, mỗi ngày một lần. Võ Đạo liên server chưa làm.
- Cấu hình: `academy.champion.enabled`, `min-entrants`, `tick-ms`.

**Kiểm chứng:** `OriginalChampionIntegrationTest`.
