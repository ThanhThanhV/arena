# Tiến độ tái hiện Học Viện Bá Vương (nhánh `v2-classic`)

Cập nhật: 2026-12-15. Kế hoạch tổng ở `docs/CLASSIC_REMAKE_PLAN.md`.

> Tài nguyên gốc (ảnh, csb, Spine, runtime Spine) chỉ dùng **cục bộ**: nằm trong `hvbv-pack/` (gitignore) hoặc phục vụ thẳng từ thư mục APK giải nén qua `/classic-game/**`. Không commit, không phát hành.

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

- Danh sách tướng gốc (đầu tướng `HeroHead`, cấp, sao, hệ, dấu đang ra trận), lọc theo hệ.
- Màn tướng gốc: ảnh `HeroDraw`, tên, sao, chuyển tướng ◀ ▶.
  - **Dưỡng**: lực chiến, cấp/tối đa, bậc, HP/Công/Thủ/Tốc, 4 kỹ năng (icon gốc), **Lên cấp / Đột phá** (EXP + vàng / đá + vàng).
  - **Trang bị**: 4 ô (kiếm, mũ, áo, giày) + 2 ô **Ấn Ký**; chạm ô → **UIMyHeroEquip** (đang mặc + danh sách, điểm, thuộc tính, Mặc/Tháo); **Mặc nhanh**.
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

## Chưa làm / tiếp theo

1. Trận đánh: đạn bay (`OrbType`/`OrbEffect`), hiệu ứng cảnh (`u_SceneEffectId`), biểu tượng buff/debuff trên đầu tướng (`res/sbuff`), âm thanh.
2. Chọn phôi thức tỉnh thủ công, popup chi tiết trang bị gốc (UITipsEquip).
3. Rương chương (UIChapterRewardBox) — backend chưa có API rương chương.
4. Triệu hồi, cửa hàng, nhiệm vụ, thư, bạn bè… (các nút còn báo "chưa tái hiện").
5. Popup chi tiết vật phẩm (UITipsItem).
