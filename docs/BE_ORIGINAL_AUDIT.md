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
| `tower` | 24 | TOWER_CHALLENGE/FAST, PURGATORY_* | Tower, ClimbTower, PurgatoryTower/Task/Price, StageClear(Type 2) | `/api/original/tower/**` (Type 1 + mốc Type 2); Purgatory chưa | ✅ một phần |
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
- **QUY ƯỚC Q15:**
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
