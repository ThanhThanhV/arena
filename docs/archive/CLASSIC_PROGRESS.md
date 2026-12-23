# Tiến độ tái hiện Học Viện Bá Vương (nhánh `v2-classic`)

Cập nhật: 2026-12-16. Kế hoạch tổng ở `docs/CLASSIC_REMAKE_PLAN.md`.

> Tài nguyên gốc (ảnh, csb, Spine, runtime Spine) nằm trong `hvbv-pack/` hoặc phục vụ thẳng từ thư mục APK giải nén qua `/classic-game/**`. Được phép commit (chủ dự án quyết định 2026-12-22); không phát hành.

## Khôi phục UI Anh Hùng — 2026-12-16

Đã sửa trên `v2-classic` tại `classic/screens/heroes.js`:

- Gỡ roster card HTML/CSS tự dựng (`hv-roster-card`, `hv-original-grid`); danh sách dùng lại `Panel_heroitem` clone từ CSB `UIMyHeroBag`.
- Bỏ ép chiều cao, vị trí, số cột và khoảng cách của `ListView_page1`; để bộ dựng CSB giữ nguyên hình học gốc.
- Bỏ popup chi tiết tự dựng; mở CSB `UIMyHero`, đưa tên, ảnh, hệ, sao và kỹ năng từ catalog 97 tướng gốc vào các widget tương ứng.
- Không lấy dữ liệu kỹ năng/chỉ số từ 19 prototype cũ. Chỉ hiển thị dữ liệu tiến trình khi đọc được từ catalog APK theo `originalHeroId`.
- Đã nối điều hướng trái/phải và sáu tab của `UIMyHero`. Collection backend trả `instances[].instanceId` (không phải `id`); client đã sửa đúng field và gọi `GET /api/original-hero-progression/instances/{instanceId}`.
- Endpoint instance progression đã tồn tại ở backend và đọc trực tiếp bảng APK theo `HeroInstance.originalHeroId`; trước đây client không dùng endpoint này và còn tìm bản thể trong `/api/state`, dễ rơi vào renderer prototype. Client hiện dùng endpoint source-backed để hiển thị cấp/bậc/sao; không gọi `renderCulture`, `renderEquip`, `renderGift`, `renderStar` hoặc `renderTreasure` prototype cho hồ sơ tướng gốc.
- Tiến trình instance hiện trả thêm thuộc tính theo tên lấy trực tiếp từ `attributeDefinitions` của APK; tab Dưỡng hiển thị HP/Công/Thủ/Tốc từ `starModel.attributes`, không lấy chỉ số tính từ `HeroTemplate` prototype.
- Tách riêng `original_level`, `original_breakthrough`, `original_stars`, `original_shards` trên `HeroInstance`; endpoint chỉ đọc các trường canonical này. Khi instance gốc chưa có dữ liệu canonical, khởi tạo cấp 1/bậc 0/sao khởi đầu/mảnh 0 theo catalog 97 tướng. Không đọc `level/tier/stars/shards` prototype để suy ra tiến trình gốc.
- Đã nối riêng thao tác **Lên cấp** với `original_hero_instances` và `TAB_HeroExp`; chi phí mỗi cấp là EXP Tướng + Vàng item 8001, khóa hồ sơ người chơi khi trừ tài nguyên, chỉ tăng tối đa 20 cấp/lần và không gọi `HeroService` prototype. Giới hạn cấp tuân đúng `UIMyHero.lua`: `min(TAB_StarModel.Level, TAB_BreakThrough.MaxLevel)`.
- Đã nối **Đột phá** cho tướng gốc: khi chạm giới hạn bậc hiện tại nhưng chưa chạm giới hạn sao, nút đổi thành Đột phá; client hiển thị xác nhận chi phí. Backend đọc chi phí từ `TAB_BreakThrough` của chính tướng, trừ item 1001 (Đá Tiến Bậc) và item 8001 (Vàng), khóa hồ sơ người chơi, tăng `original_breakthrough`, rồi trả lại tiến trình mới. API: `POST /api/original-hero-progression/instances/{instanceId}/breakthrough`. Có kiểm tra sở hữu, giới hạn cấp, bậc tiếp theo và số dư; không gọi API prototype.
- **Trang bị / Ấn Ký / Thiên Phú / Bảo Khí / Thức Tỉnh / Giải Phóng** vẫn chưa có đầy đủ service source-backed cho roster gốc; các nút tương ứng tiếp tục bị khóa, không gọi nhầm API prototype.
- Đã đối chiếu luồng trang bị gốc trong `UIMyHero.lua` + `UIMyHeroEquip.lua`: 4 ô trang bị lấy loại hợp lệ theo `TAB_Hero.u_Equip[1..4]`, lọc túi bằng `TAB_Item.ItemType` và chỉ chọn món chưa gắn (`heroid == 0`)); gắn/tháo gửi request theo `hero instance + slot index`. Hai ô đặc biệt là **Rune/Ấn Ký** (`Panel_equip_sp_1..2`), không phải hai ô trang bị thường; số ô thực tế phụ thuộc `TAB_Hero.u_Rune`, điều kiện mở theo cấp/sao, dữ liệu đang gắn ở `rune_hole`. Backend hiện chỉ có `EquipmentInstance` prototype (không lưu `TAB_Item.configid`) và `SigilInstance` prototype (không có liên kết `originalHeroId + rune slot`), nên chưa được phép tái sử dụng chúng cho tướng gốc. Cần bổ sung kho item theo config ID và bảng gắn trang bị/rune canonical trước khi bật thao tác; không sinh item ngẫu nhiên hay map enum prototype sang ID APK. `OriginalHeroBaseProfile` và `GET /api/original-heroes/{id}/base-profile` hiện trả thêm `equipmentTypes` và `runeSlots` theo đúng thứ tự/điều kiện mở từ `TAB_Hero.u_Equip` và `TAB_Hero.u_Rune`; đây mới là metadata nguồn chỉ đọc, chưa phải kho đồ hoặc thao tác mặc.
- Thức tỉnh vẫn ở chế độ đọc và khóa nút xác nhận: logic chọn phôi cũ dựa trên `templateCode` prototype, chưa chứng minh được mapping phôi cho 97 tướng gốc.
- Khi thao tác cập nhật state, màn chi tiết đang mở tự render lại. Hồ sơ catalog của tướng chưa sở hữu không hiển thị nút thao tác giả.

**Còn phải khôi phục tiếp:** Trang bị/Ấn Ký, Thiên Phú, Bảo Khí, xác minh nghiệp vụ thức tỉnh/phôi cho 97 tướng gốc, khôi phục Giải Phóng; kiểm tra hình học và thứ tự cell trực tiếp với gói CSB/APK cục bộ. Chưa đánh dấu Anh Hùng hoàn tất cho tới khi kiểm tra được toàn bộ luồng trên client.

## Đã xong

| Hạng mục | Nội dung | Trạng thái |
|---|---|---|
| Phục vụ tài nguyên gốc | `ClassicClientConfig`: `/classic-game/**` → `academy.classic.game-dir` (env `ACADEMY_CLASSIC_GAME_DIR`) | Xong |
| Xuất bố cục csb | `art-src/tools/csb_export.py` → JSON; đã xuất UICity, UIMainHome, UIMainHomeTitle, UIBag, UITipsItem, UITipsRunes, UIMyHero*, UIEquip*, UIRuneRecast, UIShopCentre/Buy, **UIFight, UIHook, UIWin, UILose** | Xong |
| Bộ dựng UI | `engine/csb-ui.js`: dựng DOM theo toạ độ Cocos, nút, chữ, ẩn/hiện, cell vật phẩm | Xong |
| Dữ liệu gốc | `hvbv_classic_data.py` → `heroes.json` (95 tướng có Spine), `openshow.json` (30 chức năng + cấp mở) | Xong |
| Icon | Gói 385 icon gốc, ánh xạ toàn bộ tiền tệ/vật phẩm/chip/ấn ký | Xong |
| Bỏ FE cũ | Nhánh `v2-classic` xoá toàn bộ `static/js`, `static/css`, `static/assets` cũ; `/` là vỏ điện thoại 720×1280 | Xong |
| Màn chính | Thành phố (UICity), thanh chức năng (UIMainHome) có tên tiếng Việt + khoá theo cấp, thanh tiêu đề (tên, cấp, vàng, KC, VIP, lực chiến) | Xong |
| Túi | UIBag gốc + các tab vật phẩm/mảnh/chip/ấn ký, ghép ấn ký, tiệm kỹ năng; **dùng vật phẩm** (UITipsItem + hộp chọn tướng / bộ / loại khi cần), **ghép tướng từ mảnh** (đủ 50) | Xong |
| Thiên phú / ấn ký | Màn thiên phú, ấn ký, ghép ấn ký theo bố cục gốc | Xong |
| Xem Spine | `/classic/spine.html`: xem 95 tướng, mọi động tác, skin | Xong |
| **Trận đánh** | `screens/battle.js`: UIFight gốc + Spine tướng gốc + hiệu ứng chiêu gốc phát lại `BattleReport` của backend, kết quả UIWin/UILose gốc (xem dưới) | **Chạy được** |
| Backend | 48 thiên phú gốc, chia sát thương vật lý/phép, kho 500, gói KC, sửa BUG-30 (mất dữ liệu khi khởi động lại) | Xong |

### Trận đánh (bản đầu)

- Nút **Ra Trận** (`Button_btn_func9`) → `GET /api/campaign/idle-battle` → mở UIFight.
- 18 ô đứng theo `Image_hero_line_1..18` gốc (1–9 phe mình, 10–18 phe địch; cột đầu → sau, hàng trên → dưới).
- Tướng backend → Spine gốc qua `core/hero-map.js` (bảng tạm, sau này thay tướng chỉ cần sửa bảng này).
- Động tác: đánh thường `att` (lướt tới mục tiêu rồi về), kỹ năng `skill`, tuyệt kỹ `ultimateskill` (+ băng rôn tên chiêu), trúng đòn `behit`, chết `death` + mờ dần, thắng `win`.
- Thời điểm trúng đòn lấy từ sự kiện Spine gốc `faqi_*` / `chufa_*`.
- Số sát thương / chí mạng / hồi máu bay lên, thanh máu, "Hiệp N", màn THẮNG/THUA.
- Nút ×2 tốc độ, Bỏ qua, Thoát.
- **Hiệu ứng chiêu gốc** (`effects.json` sinh bởi `art-src/tools/hvbv_classic_effects.py` từ `TAB_EffectPerfor`):
  - PerforID = heroId×1000 + 10/110/310 (đánh thường / kỹ năng / tuyệt kỹ).
  - Hiệu ứng khởi phát (`u_StartEffect`, vị trí theo StartEffectType 1/2/3/8/9), hiệu ứng trúng đòn (`u_HitEffect` theo HitEffectType) — Spine `res/seffect`.
  - Nhịp trúng đòn theo sự kiện gốc: `faqi_*` / `chufa_<nhóm>_<tổng>_<lượt>` của tướng, `qishou_*` của hiệu ứng → chia sát thương thành nhiều nhịp, máu tụt dần.
  - Di chuyển khi ra chiêu theo `WhetherMove` (0 tại chỗ, 1 trước mục tiêu, 2/3 giữa đội địch, 4 giữa màn, 5 giữa đội mình, 6 trước hàng, 7/8 trước cột) + `SkillOffset`.
  - Tuyệt kỹ: màn tối (`Dark` → Panel_fight_black, chỉ phủ nền), cắt cảnh ảnh tướng (`BigMove` → ảnh `HeroMvp`), rung màn hình theo `shakestart_N`.
  - Tướng và hiệu ứng tỉ lệ 0.3 như `Hero.lua`.
- Đã test trên Chrome headless với báo cáo trận thật sinh từ `CombatEngineService` (5v5) + Spine/hiệu ứng thật của Gilgamesh và Kirito.

### Đi ải (Ra Trận — UIHook)

- Nút **Ra Trận** mở màn treo máy gốc: nền chạy ngang (map_down/up), đội hình đang lưu chạy + gặp quái + đánh (Spine gốc, hiệu ứng trúng đòn gốc).
- Nhãn ải kế tiếp + lực chiến đề xuất; **Bắt đầu chiến** → `POST /api/campaign/battle/{n}` → trận đánh → UIWin/UILose; thắng mở ải sau, nút "Ải tiếp".
- Thanh tích luỹ treo máy (thời gian / tối đa); chạm rương → **UIHookReward** (thu nhập/phút, đã tích luỹ, Nhận → `/api/afk/claim`).
- **Đánh nhanh** → **UIFastFighting** (lượt còn lại, giá kim cương, `/api/afk/quick-battle`).

- **Bản đồ chương (UIMap)**: chạm nhãn ải ở màn treo máy → bản đồ gốc cuộn ngang, 8 vùng chương (vùng chưa mở phủ mây), tên + tiến độ + "Đã qua" từng chương, đầu đội trưởng đánh dấu chương hiện tại; dải ải của chương (ải kế tiếp sáng + "New!"); chạm ải → **UIMapDes** (số quái, lực chiến đề xuất so với đội, thưởng lần đầu) → **Khiêu chiến** đúng ải đó (đánh lại ải đã qua được).

### Anh Hùng (UIMyHeroBag → UIMyHero)

- Danh sách tướng gốc dùng `Panel_heroitem` từ CSB `UIMyHeroBag`; catalog vẫn giữ đủ 97 entry nguồn nhưng roster có thể chọn chỉ hiển thị 95 tướng `playable=true` (ẩn placeholder 12408 và NPC Boss Guild 52512), bộ đếm sở hữu và điều hướng trái/phải cũng chỉ tính 95 tướng có thể chơi. Có đầu tướng `HeroHead`, sao, hệ và lọc theo hệ.
- Đã nối tăng cấp tướng gốc: `POST /api/original-hero-progression/instances/{instanceId}/level-up?times=1` dùng `original_hero_instances` và chi phí từng cấp lấy trực tiếp từ `TAB_HeroExp` (EXP Tướng + Vàng item 8001); client chỉ hiện nút tăng cấp khi có bản thể và còn cấp trong bậc. Không gọi `HeroService` của 19 prototype.
- Màn tướng gốc: ảnh `HeroDraw`, tên, sao, chuyển tướng ◀ ▶.
  - **Dưỡng**: cấp/tối đa và bậc theo bảng APK; HP/Công/Thủ/Tốc hiện lấy từ `TAB_StarModel` (chưa phải chỉ số cuối cùng sau tăng cấp/trang bị); 4 kỹ năng dùng icon gốc; **Lên cấp** đã nối API nguồn, **Đột phá** đã nối chi phí `TAB_BreakThrough` (item 1001 + 8001), chỉ hiện khi chạm giới hạn cấp của bậc hiện tại.
  - **Trang bị**: UI gốc có 4 ô trang bị theo `TAB_Hero.u_Equip` + tối đa 2 ô **Rune/Ấn Ký** theo `TAB_Hero.u_Rune`; chạm ô → `UIMyHeroEquip` (đang mặc + danh sách, điểm, thuộc tính, Mặc/Tháo); **Mặc nhanh**. Phần hiển thị/nghiệp vụ canonical hiện chưa bật; dòng này mô tả đích khôi phục theo APK, không phải trạng thái đã hoàn tất.
  - **Bảo Khí**: 4 ô (vương miện, mặt dây, sách, chén) → chọn Bảo Khí trong UIMyHeroEquip; hiệu ứng bộ 2/4 món đang kích hoạt; **Mặc nhanh** / **Tháo hết**.
  - Popup chọn trang bị / Bảo Khí: món đang mặc có thêm **Cường hoá** (+1, hiện giá vàng; trang bị tối đa cấp → **Rèn**; Bảo Khí hết cường hoá → **Thăng sao**), bấm liên tục không đóng popup.
  - **Thiên phú**: 3 ô (khoá theo sao) → Lĩnh hội (**UIMyHeroGift**) / nâng cấp (**UIMyHeroSkillUp**); Tiệm kỹ năng.
  - **Thức tỉnh**: sao hiện tại → sau, cấp tối đa, cấp kỹ năng, % Công/HP; tự chọn phôi (bản thể, tướng chỉ định hoặc mảnh, phôi cùng hệ hoặc mảnh) như backend; báo thiếu gì; xác nhận → `/api/heroes/{id}/awaken`.
- **Bày trận (UILine)**: sân 9 ô với Spine tướng, 6 trận hình của backend (nút Trận hình đổi kiểu), danh sách tướng lọc theo hệ, chạm để thêm/rút, **Tự xếp** (tank lên hàng trước), **Lưu** → `PUT /api/formation`. Mở từ Ra Trận (Đội hình) và Anh Hùng (Bày trận); lưu xong đội chạy ở màn treo máy cập nhật ngay.
- Đã test trên server local thật: qua ải 1-1 nhận thưởng, lên cấp, mặc nhanh 4 trang bị, lĩnh hội thiên phú, mặc ấn ký.

### Tên tướng gốc

- Toàn bộ client classic hiển thị **tên tướng gốc** (TAB_Hero.s_Name qua `heroes.json`) cho tướng được ghép (`core/hero-map.js`: `originalName`, `applyOriginalNames`): danh sách tướng, màn tướng, thức tỉnh, đồ giám, trận đánh (tên trên đầu, MVP), triệu hồi. Backend giữ nguyên tên của mình.

### Triệu hồi (UICall → UIObtain)

- Nút **Triệu Hồi** ở Thành Chính mở UICall gốc: 3 loại Cơ bản / Cao cấp / Tình bạn (SummonBanner backend), lượt miễn phí + đếm ngược, giá vé / kim cương / điểm tình bạn, số đang có, "còn N lần chắc chắn 5 sao", rương điểm triệu hồi.
- Kết quả UIObtain gốc: thẻ 1 / 10 tướng (ảnh `HeroRewardHead`, khung `CallCard/quality_N`, hệ, sao, tên gốc, Mới / +mảnh), lật lần lượt, "Thêm N lần".

### Chức năng cơ bản

- **Nhiệm vụ (UIDaily)**: nút Nhiệm vụ cạnh phải + nhiệm vụ chính ở Thành Chính; 3 thẻ Hằng ngày / Thành tựu / Hằng tuần; tiến độ, phần thưởng, **Nhận** (`/api/quests/claim/{code}`), dấu đã nhận.
- **Thư (UIMail)**: nút Thư cạnh phải; danh sách thư (đính kèm, người gửi, đã đọc); mở thư → đọc + **Nhận** đính kèm; **Nhận hết**.
- **Tiệm (UIShop)**: nút Tiệm ở Thành Chính; kệ 3 món/hàng (icon gốc, giá theo vàng/kim cương, giảm giá, đã bán), mua có xác nhận; làm mới miễn phí (tích theo giờ) / bằng kim cương, đếm ngược, số lần đã làm mới.
- **Phúc lợi (UIWelfareTitleSign)**: nút Phúc lợi cạnh phải; điểm danh tân thủ 7 ngày (ô thưởng icon gốc, ngày nhận được hôm nay nổi bật, dấu đã nhận), VIP / EXP / thưởng treo máy, nhập **Giftcode**.
- **Đấu trường (UIArena)**: nút Đấu trường ở Thành Chính; thẻ **Khiêu chiến** (hạng, điểm, vé + mua vé, 3 đối thủ với đầu tướng / điểm / lực chiến, khiêu chiến → trận đánh gốc → báo +/− điểm và xu; làm mới; đặt đội phòng thủ = đội hình hiện tại; lịch sử; cửa hàng đấu trường; rương mùa theo số trận + đếm ngược mùa), **Xếp hạng** (top 3 huy hiệu gốc, bản thân tô vàng), **Thưởng ngày** (thưởng theo hạng, Nhận).
- Popup gốc có khung đặt lệch ngoài màn (Panel_aciton) tự trượt vào giữa.

## Việc cần làm (cập nhật 2026-12-16)

Đánh dấu: **[BE]** cần thêm/sửa backend, **[tạm]** đang làm tạm cần thay bằng bản gốc, **[gỡ]** phải gỡ trước khi phát hành.

### A. Màn chưa tái hiện (nút còn báo "chưa tái hiện")

> Đã hoàn thành trong đợt classic ngày 2026-12-15: **Tháp Vô Tận**, **Thần Khí**, **Mạo Hiểm**, **Tầm Bảo** và **Triệu Hồi Hệ**. Các màn dùng API backend hiện hữu, không tạo endpoint giả; xem ghi chú trong `docs/AI_WORKLOG.md`.

| Chức năng (TAB_OpenShow) | Màn gốc | Backend | Ghi chú |
|---|---|---|---|
| Tháp Vô Tận | UITower | có (`GET /api/pve/overview`, `POST /api/pve/tower/battle`) | Classic UI đã tích hợp; tầng tiếp theo do backend xác định |
| Thần Khí | UIMagic | có trong `/api/state`; thao tác `/api/artifacts/{code}/unlock|equip|upgrade` | Classic UI đã tích hợp |
| Mạo Hiểm | UIAdventure | có (`GET /api/pve/overview`, `POST /api/pve/dungeon/{type}/battle`, `POST /api/pve/boss/battle`, `POST /api/pve/boss/claim/{milestoneIndex}`) | Classic UI đã tích hợp Phó Bản Ngày và Săn Boss |
| Guild | UIGuildHome / UIGuildHall | có (`/api/guild/**`) | Classic UI giai đoạn 1: tạo/gia nhập/rời Bang, điểm danh, cống hiến, Boss Bang phát lại bằng Spine, nghiên cứu vai trò, tiệm Bang. Dùng nền CSB gốc; bảng thao tác hiện là overlay tạm, cần thay bằng các popup CSB con (UIGuildBuild/UIGuildBoss/UIGuildSkill/UIShopCentre) để đạt độ khớp hoàn chỉnh. |
| Tầm Bảo | UILucky | có (`GET /api/treasure`, spin/refresh/milestone) | Classic UI đã tích hợp vòng quay thường/cao cấp, May Mắn, mốc thưởng, lịch sử |
| Triệu Hồi Hệ | UIHighCall | có (`GET/POST /api/faction-summon`, transmute, shop) | Classic UI đã tích hợp triệu hồi 5 hệ, chuyển đổi tướng, tiệm hệ |
| Bạn bè | UIFriend / UIFriendFind | có (`/api/friends`) | Chưa tái hiện; cần ánh xạ danh sách, lời mời, tặng/nhận quà và tìm người chơi theo Lua gốc. |
| Xếp hạng | UIRank | một phần (bảng xếp hạng đấu trường) | **[BE]** bảng xếp hạng chung |
| Cửa Hàng (trung tâm) | UIShopCentre | có (tiệm kỹ năng đã dùng UIShopCentre) | gộp các tiệm |
| Đúc | UIEquip | đang mở Hợp Thành Ấn Ký | **[tạm]** |
| Nghiên Cứu, Tiếp Ứng, Đảo Di Tích, Cộng Hưởng, Xuyên Không, Võ Đạo, Điện Anh Linh, Máy Dẫn Lực, Video, Ngày (lịch hoạt động) | UIResearchChoice, UISupport, UIIsland, UIResonance, UIBackOff, UISeverFightMain, UIHeroUpload, UIForceMain, UIVideo, UIDaily thẻ 4 | **[BE]** chưa có | làm sau khi xong phần cơ bản |
| Giải phóng tướng (Button_next) | UIMyHeroNext* | **[BE]** chưa có | |
| Rương chương | UIChapterRewardBox | **[BE]** chưa có API | |
| Thưởng hạng mùa đấu trường (thẻ 4) | UIArena Panel_arena_4 | **[BE]** chưa có dữ liệu | |

### B. Phần đã có nhưng còn tạm / thiếu

- **[tạm]** Hộp xác nhận / hộp chọn dùng `core/confirm.js` và hộp chọn trong `itemtips.js` → thay bằng popup gốc (UITips…).
- **[tạm]** Nút tròn Nhiệm vụ / Thư / Phúc lợi cạnh phải dùng ký tự (✔ ✉ 🎁) → xuất icon gốc (common_238 / 241 …) và đặt đúng vị trí nút chức năng loại 1 của UIMainHome.
- **[tạm]** Giftcode dùng `window.prompt` → popup nhập gốc.
- **[tạm]** Đấu trường: Lịch sử, Cửa hàng đấu trường, Phòng thủ dùng hộp xác nhận; phòng thủ = đội hình hiện tại → làm UIArenaHigh*/UILine chế độ phòng thủ, sảnh UIArenaMain (top 3, bái lạy).
- **[tạm]** Phúc lợi: chỉ có điểm danh tân thủ; thiếu khung thẻ UIWelfareTitle (VIP, quà VIP, thẻ tháng…).
- **[tạm]** Thức tỉnh tự chọn phôi → thêm chọn phôi thủ công.
- Trang bị/Rune: popup chi tiết gốc (UITipsEquip), hiệu ứng bộ trang bị trên màn tướng; cần kho item config ID và bảng liên kết canonical trước khi nối thao tác.
- Túi: chạm trang bị / Bảo Khí trong túi mới chỉ hiện dòng thông tin.
- Trận đánh: **biểu tượng buff/debuff/khiên theo trạng thái backend đã cập nhật trực tiếp trên từng tướng; hiệu ứng cảnh `u_SceneEffectId` đã được khôi phục theo `Hero.lua`** (tâm sân, tâm phe, trước cột mục tiêu, offset và đảo chiều). Đạn bay gốc `OrbType` 1 (parabol) và 2 (đường thẳng) đã có runtime; còn thiếu OrbType 3 (liên hoàn), 4 (nảy), hiệu ứng thần khí / thẻ bài (DUEL_DISK_SKILL đang chỉ hiện chữ), âm thanh / nhạc nền, màn nhanh x2 lưu lại.
- Màn treo máy: quái theo ải thật (đang lấy đội địch trận treo máy), rơi đồ bay vào rương.
- Triệu hồi: chưa thử màn 10 thẻ; hoạt ảnh triệu hồi gốc.
- Tên kỹ năng: đang dùng tên backend (tên tướng đã theo bản gốc).

### C. Thay tướng / kỹ năng (khi chuyển sang tướng riêng)

- `core/hero-map.js` là bảng ghép tạm tướng backend → mẫu Spine + tên gốc. Thay tướng: sửa bảng này hoặc trỏ tới Spine riêng; `originalName` sẽ lấy theo bảng.
- Hiệu ứng chiêu lấy theo PerforID của tướng được ghép (`effects.json`) → tướng riêng cần bảng hiệu ứng riêng.

### D. Kỹ thuật / dọn dẹp

- **[gỡ]** `academy.dev.player-level=200` (application.properties) — đặt 0 hoặc xoá trước khi phát hành.
- **[gỡ]** `academy.classic.game-dir` mặc định trỏ `C:/Users/ADMIN/Downloads/game/assets` — chỉ dùng cục bộ.
- Chạy `mvn clean test` cho nhánh `v2-classic` (chưa chạy cho các thay đổi backend: player-level, CampaignService) và thêm test cho chúng.
- Bản quyền: tài nguyên gốc (ảnh, csb, Spine, runtime Spine) chỉ cục bộ — không commit, không phát hành; tướng là IP bên thứ ba → phải thay trước khi công khai.
- Server chạy từ IntelliJ đọc file tĩnh trong `target/classes` → sau khi sửa `static/` cần build lại (hoặc chép sang) mới thấy.
- Thêm gói bố cục mới: `python3 -I art-src/tools/csb_export.py <game>/assets src/main/resources/static/assets/hvbv-pack Ten.csb`.

### E. Thứ tự đề xuất

1. Tháp Vô Tận, Thần Khí, Mạo Hiểm (Phó Bản Ngày + Săn Boss) — Classic UI đã tích hợp.
2. Tầm Bảo, Triệu Hồi Hệ — Classic UI đã tích hợp.
3. Guild, Bạn bè, Xếp hạng.
4. Thay các phần **[tạm]** ở mục B bằng popup gốc.
5. Trận đánh: buff/debuff, đạn bay, âm thanh.
6. Các chức năng cần **[BE]** mới.


| Battle playback | Đang sửa | Đã sửa phân loại sự kiện ARTIFACT_SKILL và DUEL_DISK_SKILL theo HP delta: hồi máu, hỗ trợ và sát thương không còn dùng chung cách hiển thị. Cần kiểm thử trong game các kỹ năng hồi máu/khiên/buff. |


## Học Viện — roster tướng gốc APK (đang triển khai)
- Học Viện Classic đã chuyển nguồn danh sách sang catalog sinh từ `TAB_Hero`, không còn lấy `state.data.heroes` / 19 template của BE để quyết định roster.
- Catalog hiện có **97 cấu hình tướng gốc**, **139 dòng TAB_Shero** (trong đó 131 model skin có đủ Spine), và **334 kỹ năng chính + 3 kỹ năng viện quân** (332 icon kỹ năng chính có sẵn). Tên/mô tả/loại tướng ưu tiên `datai`, kỹ năng lấy từ toàn bộ các chunk `TAB_Skill` và `TAB_Skill(datai)`.
- Audit tài nguyên theo model ID lấy từ phần tử đầu của `u_SkillID`: 95/97 tướng có đủ Spine JSON + atlas + texture; 96/97 có HeroHead và HeroDraw. Hai skill của Boss Guild chưa có bản ghi/icon trong `TAB_Skill`. Boss Guild (model 120021) hiện thiếu cả Spine và ảnh; Gojo Satoru (525171) có ảnh nhưng thiếu Spine. ID 12408 dùng chung model 114071 theo cấu hình APK, không tự tạo model riêng.
- Danh sách Học Viện hiển thị toàn bộ catalog gốc, lọc theo HeroRace; nút hệ số 6 là “Tất cả”, hệ số 7 là Hỗn Loạn. Bấm tướng mở preview Spine idle, ảnh minh họa dự phòng, kỹ năng gốc và các skin có Spine.
- Đã thêm `classic/data/hero-catalog.json` làm catalog tĩnh và cập nhật `hvbv_classic_data.py` để tái sinh catalog từ APK (không loại bỏ tướng thiếu Spine; không còn suy model bằng `heroId * 10 + 1`).
- **Giới hạn hiện tại:** trang Học Viện đang là catalog/preview đọc dữ liệu APK. Các thao tác nâng cấp, trang bị, thức tỉnh và chiến đấu vẫn thuộc luồng BE cũ, chưa được chuyển sang 97 cấu hình gốc; không được xem là đã hoàn tất gameplay tướng.


## Học Viện — tách bản thể tướng gốc khỏi prototype (2026-12-16)

- Đã tạo bảng/entity riêng `original_hero_instances` và repository `OriginalHeroInstanceRepository`. Bản thể tướng APK lưu `originalHeroId`, cấp, đột phá, sao và mảnh độc lập; không còn phải nhét ID tướng gốc vào `HeroInstance.templateCode` hoặc dùng 4 trường tiến trình prototype.
- `OriginalHeroCollectionService` chỉ đọc bảng bản thể gốc. Danh sách vẫn trả đủ 97 cấu hình; trạng thái sở hữu và `instanceId` chỉ đến từ bản thể canonical. Dữ liệu 19 tướng prototype không thể tự xuất hiện thành sở hữu tướng APK.
- `OriginalHeroInstanceProgressionService` đã chuyển sang repository/entity canonical mới và resolve cấp/sao/đột phá/chỉ số từ `original-hero-progression.json`. API cũ giữ nguyên URL để client không phải đổi luồng.
- Đã thêm `POST /api/original-heroes/tutorial-first-summon`: chỉ cấp tướng cố định được xác nhận từ bảng hướng dẫn APK, dùng làm đường nhận tướng đầu tiên; gọi lại không tạo thêm bản thể trùng của phần thưởng hướng dẫn.
- Đã bổ sung client API gọi endpoint nguồn `GET /api/original-heroes/{id}/source-data` vốn đã có trong `OriginalHeroSourceApiController`; endpoint nguồn không bị nhân đôi.
- Đã thêm test cho collection 97 tướng, tiến trình bản thể canonical và phần thưởng triệu hồi hướng dẫn. CI đã compile/test được các test mới ở commit trước; đang kiểm tra lại toàn bộ suite sau khi tách route nguồn và bổ sung dọn dữ liệu Guest.
- **Chưa hoàn tất gameplay 97 tướng:** triệu hồi thường/cao cấp/tình bạn hiện vẫn dùng pool prototype; chưa tìm thấy bảng nguồn xác thực cho tỷ lệ/pool gacha để thay thế. Đội hình, GameState, trang bị và CombatEngine vẫn còn phụ thuộc `HeroInstance`/`HeroTemplate` cũ. Không được bật các luồng này cho tướng gốc bằng cách gán template hoặc chỉ số prototype.
- Bước tiếp theo bắt buộc: xác minh toàn bộ bảng Drop/guide/shop liên quan tới nguồn nhận tướng; chuyển FormationSlot và GameState sang ID bản thể canonical; sau đó xây adapter combat chạy theo skill group và chỉ số APK cho đủ 97 ID. Chỉ khi các luồng đó được nối và kiểm thử mới đánh dấu hoàn thành toàn bộ tướng.

- Luồng dọn Guest đã được mở rộng để xóa cả `original_hero_instances`, tránh bản thể tướng gốc bị mồ côi khi hồ sơ khách hết hạn.

- **Hoàn tất khôi phục 3 dòng kỹ năng Boss Guild bị đánh dấu thiếu:** `TAB_Hero.u_SkillID` của Boss Guild tham chiếu trực tiếp các khóa dòng `TAB_Skill` (`120021`, `120031`, `120011`), trong khi dữ liệu trước đây chỉ tra theo `GroupID`. Đã bổ sung `referenceId` riêng, resolve sang GroupID thật (`12002`, `12003`, `12001`), khôi phục đủ normal attack và 2 skill source rows; danh sách missing skill/normal attack hiện rỗng. Bộ trích xuất `hvbv_classic_data.py` cũng được sửa để lần tái sinh dữ liệu sau không tái tạo lỗi này.
- Runtime profile giờ phân biệt rõ `skillReferenceIds` (khóa TAB_Hero) và `skillGroupIds` (GroupID dùng truy xuất cấp kỹ năng). Việc phân biệt này áp dụng chung cho toàn roster, không chỉ Boss Guild.

- Đã bổ sung `groupId` chuẩn vào từng thẻ kỹ năng của visual catalog; `referenceId` vẫn giữ khóa TAB_Hero. Kiểm tra dữ liệu hiện tại: 97 tướng, 334 kỹ năng chính, không còn mục thiếu tên/mô tả và đủ 334 icon kỹ năng.
- Tiến trình bản thể trả thêm `skillLevels`, giải từ các cặp [vị trí kỹ năng, cấp kỹ năng] trong `TAB_ElevateStar.unlock`, ánh xạ qua GroupID nguồn. Màn chi tiết `UIMyHero` hiển thị cấp kỹ năng thực tế theo số sao thay vì để trống hoặc lấy cấp từ prototype.
- Hai ngoại lệ asset vẫn còn: Boss Guild là NPC không có bộ Spine/ảnh chân dung; Gojo Satoru có skeleton/atlas và ảnh head/draw nhưng thiếu texture `sanim_525171.png`, nên chưa được đánh dấu có model Spine hoàn chỉnh. Không lấy texture của tướng khác để lấp.
- Kiểm tra 97/97 bảng sao ban đầu cho thấy mọi kỹ năng chính đều mở ở cấp 1. Danh mục chưa sở hữu hiển thị cấp 1 theo dữ liệu nguồn; bản thể đã sở hữu lấy cấp kỹ năng thực tế theo số sao hiện tại.
- Màn `UICall` không còn gọi `SummonService` prototype. Giao diện gốc hiển thị số tướng đã sở hữu, số tướng trong từng pool và chi phí chính xác từ `TAB_WildCatch`. Nút quay vẫn tạm khóa trong lúc xác minh cách server xử lý pity (`TAB_WildCatchLv`), điểm tích lũy (`TAB_WildCatchLucky`) và các lượt thưởng đặc biệt.
- Đã lần theo `UICall.lua` tới `TAB_WildCatch`: pool chính Thường=`1050`, Tình bạn=`3050`, Cao cấp=`2050/2051/2040/2030/2052`; các pool `1001/1002/1003` và `2001/2002/2004` là các lượt thưởng đặc biệt (first-free/daily-free/first-paid). Các nhóm `1002/1003` vì vậy không phải pool banner chính.
- Phần thưởng tutorial được giới hạn thêm: nếu tài khoản đã sở hữu bất kỳ bản thể tướng gốc nào thì không thể gọi endpoint để nhận thêm; nếu đã sở hữu đúng tướng hướng dẫn thì endpoint chỉ trả lại bản thể cũ.
- Đã tạo `original-hero-summon.json`, `OriginalHeroSummonCatalog` và API đọc catalog. Kiểm tra nguồn hiện tại: 6 dòng banner, 14 DropID liên quan, 140 mức `TAB_WildCatchLv`, 61 dòng hiển thị odds; mọi item type hero trong các pool đều map được vào roster 97 tướng. Pool chính phủ 75 tướng thường, 72 tình bạn và 69 cao cấp.

## Rà soát nguồn dữ liệu 97 tướng và luồng chiến đấu — 2026-12-16

- HEAD đã có mô hình sở hữu riêng `OriginalHeroInstance` / bảng `original_hero_instances`; không dùng `HeroInstance.templateCode` cho tướng gốc. Tiến trình cấp/bậc/sao/mảnh của bản thể gốc được lưu độc lập.
- `OriginalHeroSourceCatalog` đã nạp và kiểm tra đủ 97 hồ sơ TAB_Hero, 97 bộ chỉ số gốc, nhóm đánh thường/kỹ năng và các cấp kỹ năng. `OriginalHeroRuntimeProfileService` xuất đủ 97 runtime identity; các ID tham chiếu TAB_Hero và GroupID TAB_Skill được giữ riêng.
- `hero-catalog.json`: 97 nhân vật, 334 icon kỹ năng; 95/97 có Spine mặc định, 96/97 có ảnh đầu và ảnh vẽ; 128 model variants, trong đó 126 có Spine. Hai trường hợp thiếu asset được đánh dấu rõ, không tự ghép nhầm model.
- `original-hero-summon.json` đã chứa 6 banner, 14 DropID được tham chiếu, 309 dòng drop (hiện đều là type tướng), 140 dòng pity và 2 dòng lucky reward. Hợp của các pool hiện có 75 ID tướng khác nhau; không được tự đưa 22 ID còn lại vào pool khi APK không có dòng drop tương ứng.
- CI tại HEAD `aa36c99` đã hoàn tất thành công (GitHub Actions run 49738443587).
- **Chưa hoàn tất gameplay tướng gốc:** `GameStateService`, `FormationService`, `CombatTeamBuilderService` và `CombatEngineService` vẫn lấy đội hình/đơn vị từ `HeroInstance` + `HeroTemplate` prototype. Vì vậy không được coi việc có đủ source profile là đã đưa 97 tướng vào chiến đấu.
- **Triệu hồi gốc chưa được bật:** frontend `classic/screens/summon.js` hiện chỉ đọc catalog và khóa thao tác. Không gọi `SummonService` prototype vì service đó tạo `HeroInstance` và có thể cấp nhầm 19 tướng cũ. Trước khi bật phải triển khai executor dùng `OriginalHeroInstance`, đọc đúng weighted DropID và diễn giải bảng pity/lucky reward theo thuật toán APK; không thay bằng tỷ lệ tự đặt.
- Thứ tự triển khai tiếp theo: (1) runtime chiến đấu độc lập cho source skill và stat của 97 tướng; (2) đội hình canonical lưu `OriginalHeroInstance`; (3) nối Campaign/PvE/Arena sang team builder canonical; (4) executor triệu hồi gốc theo DropID/pity; (5) các thao tác tăng cấp/đột phá/sao/phôi và giải phóng theo bảng gốc; (6) test tích hợp toàn luồng, không chỉ test catalog.
- Mở rộng kiểm kê nguồn nhận tướng: `TAB_ActivityHeroExchange` có 64 mục, `TAB_ProphetExchange` có 6 nhóm/39 ứng viên. Hợp nhất các nguồn này với các pool triệu hồi cho thấy 95/95 tướng có thể chơi đều có ít nhất một đường nhận theo dữ liệu APK. Hai mục còn lại trong danh sách 97 là `12408` (thẻ placeholder “Anh Hùng Vô Hiệu”) và `52512` (NPC Boss Guild), không phải tướng người chơi có thể sở hữu.


## Trang bị gốc — catalog TAB_Item (2026-12-16)

- Đã trích xuất trực tiếp 69 cấu hình trang bị từ `TAB_Item` gốc: loại `4001` có 18 món, `4002` có 17, `4003` có 17 và `4004` có 17. Catalog giữ nguyên config ID, tên, phẩm chất, sao, loại, thứ tự, icon, giá bán và các thuộc tính nguồn.
- Thêm `original-equipment-catalog.json` và `OriginalEquipmentCatalog`, có kiểm tra schema, số lượng, config ID trùng, loại trang bị hợp lệ và thuộc tính.
- API `GET /api/original-heroes/{originalHeroId}/equipment-catalog/{slotIndex}` trả các định nghĩa thuộc đúng `TAB_Hero.u_Equip[slotIndex]`; thứ tự 4 slot và loại item đều lấy từ hero gốc. API chỉ là catalog tham chiếu, không giả lập quyền sở hữu vật phẩm hay trạng thái đang mặc.
- Lua gốc `UIMyHeroEquip.lua` lọc đồ bằng `TAB_Item.ItemType == TAB_Hero.u_Equip[index]` và chỉ hiển thị item chưa gắn (`heroid == 0`). Vì BE hiện chưa có inventory lưu `configId` và chưa có bảng liên kết bản thể tướng + slot + item config ID, chưa bật nút mặc/tháo đồ. Bước tiếp theo là bổ sung kho item canonical theo config ID và persistence trang bị theo `originalHeroInstanceId + slotIndex + itemConfigId`; Rune/Ấn Ký cần mô hình riêng theo `rune_hole` và điều kiện cấp/sao.
