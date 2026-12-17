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
| **Tháp / Phó bản / Boss** | `tower` (`TAB_ClimbTower` 6.500, `TAB_PurgatoryTower`), `instance` (`TAB_Instance`), `boss` (`TAB_BossLevel`) | ✅ Tháp Vô Tận (Type 1) + Phó bản ngày theo bảng gốc. Cung Hades xong (đợt 3). Còn thiếu: tháp hệ (Type 2–6 / `racetower`), Boss thế giới | 50% |
| **Đấu trường** | `arena` (`TAB_ArenaMonster`/`ArenaRankAward`/`ArenaAwardEveryday`) | 🟡 `ArenaService` prototype | 0% |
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
| `boss` | 5 | BOSS_CHALLENGE / PLAY_BACK | BossLevel, BossLevelReward | `/api/pve/boss/**` prototype | 🟡 |
| `arena` | 34 | RANK_CHALLENGE, RANK_REWARD, PRAISE, CHAMP_* | ArenaMonster, ArenaRandom, ArenaRankAward, ArenaAwardEveryday, ArenaUpAward | `ArenaService` prototype | 🟡 |
| `shop` | 10 | BUY_GOODS, RENOVATE, SIMPLE_BUY | Shop, Goods, GoodsLimit | `ShopService` prototype | 🟡 |
| `mail` | 8 | MAIL_LOAD/READ/ALL_READ/DELETE | Mail (114), GlobleValue (60=40 thư, 61=30 ngày) | `/api/original/mail/**` (`OriginalMailService` + `OriginalMailCatalog`, FE `UIMail`/`UIMailReward`) | ✅ |
| `nfriend` | 29 | APPLY, FIND, PRESENT… | — | `SocialService` | 🟡 |
| `chat` | 7 | CHAT_CHANNEL | — | `ChatService` | 🟡 |
| `faction` | 82 | Guild: CREATE/BUILD/DONE/BOSS/SKILL… | Guild*, GuildBoss*, GuildSkill | `GuildService` prototype | 🟡 |
| `rank` / `ranking` / `worldrank` | 19 | RANKING_INFO, WORSHIP, BOX | GuildRank, ActivityRank | `RankService` | 🟡 |
| `artifact` | 28 | ARTIFACT_UP_LV/SKILL/REFINE/SEAL/SKIN… | Artifact* | `ArtifactService` prototype | 🟡 |
| `dueldisk` | 3 | (UPDATE) | Dueldisk* | `DuelDiskService` | 🟡 |
| `treasure` | 31 | TREASURE_CHALLENGE, LUCKDRAW, WASH… | Treasure* | `TreasureHuntService` (Tầm Bảo prototype) | 🟡 |
| `adventure` | 8 | ADVENTURE_START/AWARD/SPEEDUP | Adventure, AdventureMission, AdventureType | `BountyService` prototype | 🟡 |
| `recharge` | 17 | RECHARGE_BUY, VIPGIFT, GETVIPGIFT, LVGIFT | Recharge, Vip (451), VipPrivilege (22), VipShow (25), GlobleValue[10393]=18 | `/api/original/vip/**` (`OriginalVipService` + `OriginalVipCatalog`, FE tab Quà VIP `misc.js`) | ➖ (không nạp thật) / ✅ quà VIP |
| `activity` | 124 | Sự kiện: 7 ngày, quay, đầu tư, CDK… | Activity* | Giftcode `/api/welfare/giftcode/redeem` | 🟡 |
| `hallow` | 15 | Thánh vật: LEVEL/ADV/STRENG/MISSION | Hallows*, HallowStrengthen | — | ⬜ |
| `totem` | 11 | TOTEM_LEVEL/GRADE/ATTACH | Totem* | — | ⬜ |
| `card` | 18 | Thẻ bài: IDENTIFY/UP_STAR/INLAY | DuelCard* | — | ⬜ |
| `orbment` | 22 | Đạo cụ ma pháp: ACTIVATE/UPSTAR/GEM | Orbment* | — | ⬜ |
| `resonate` | 26 | Cộng hưởng: GRID/ATTACH/UPLV | — | — | ⬜ |
| `stand` | 9 | Stand: ACTIVATE/ADDATT/UPGRADE | Stand* | — | ⬜ |
| `inheritance` | 14 | Truyền thừa | Inheritance | — | ⬜ |
| `exclusive` | 10 | Vũ khí độc quyền | Exclusive* | — | ⬜ |
| `hearten` | 26 | Hearten (Tinh linh) | Hearten* | — | ⬜ |
| `favour` | 7 | Hảo cảm | Favour* | — | ⬜ |
| `expedition` | 23 | Viễn chinh | Expedition* | — | ⬜ |
| `maze` | 21 | Mê cung | Maze* | — | ⬜ |
| `chessboard` | 19 | Bàn cờ | Chess* | — | ⬜ |
| `hunt` / `huntertrial` | 15 | Săn bắt / Thí luyện thợ săn | Hunt*, HunterTrial | — | ⬜ |
| `infinitetrial` / `racetower` / `degenerator` / `chaos` / `jiuzhou` / `multiple` / `aingrade` / `explorer` / `exploration` / `planewar` / `dimensional` / `temple` / `rebornboss` / `stone(ocean)` / `minigame` / `turntable` / `prayhouse` / `pikachu` / `supportvehicle` / `herosave` / `conquer` / `chase` | — | Chế độ phụ/sự kiện | tương ứng | — | ⬜ |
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
