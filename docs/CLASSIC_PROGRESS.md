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
| Túi | UIBag gốc + các tab vật phẩm/mảnh/chip/ấn ký, ghép ấn ký, tiệm kỹ năng | Xong (popup chi tiết vật phẩm chưa có) |
| Thiên phú / ấn ký | Màn thiên phú, ấn ký, ghép ấn ký theo bố cục gốc | Xong |
| Xem Spine | `/classic/spine.html`: xem 95 tướng, mọi động tác, skin | Xong |
| **Trận đánh** | `screens/battle.js`: UIFight gốc + Spine tướng gốc phát lại `BattleReport` của backend (xem dưới) | **Bản đầu — chạy được** |
| Backend | 48 thiên phú gốc, chia sát thương vật lý/phép, kho 500, gói KC, sửa BUG-30 (mất dữ liệu khi khởi động lại) | Xong |

### Trận đánh (bản đầu)

- Nút **Ra Trận** (`Button_btn_func9`) → `GET /api/campaign/idle-battle` → mở UIFight.
- 18 ô đứng theo `Image_hero_line_1..18` gốc (1–9 phe mình, 10–18 phe địch; cột đầu → sau, hàng trên → dưới).
- Tướng backend → Spine gốc qua `core/hero-map.js` (bảng tạm, sau này thay tướng chỉ cần sửa bảng này).
- Động tác: đánh thường `att` (lướt tới mục tiêu rồi về), kỹ năng `skill`, tuyệt kỹ `ultimateskill` (+ băng rôn tên chiêu), trúng đòn `behit`, chết `death` + mờ dần, thắng `win`.
- Thời điểm trúng đòn lấy từ sự kiện Spine gốc `faqi_*` / `chufa_*`.
- Số sát thương / chí mạng / hồi máu bay lên, thanh máu, "Hiệp N", màn THẮNG/THUA.
- Nút ×2 tốc độ, Bỏ qua, Thoát.
- Đã test trên Chrome headless với báo cáo trận thật sinh từ `CombatEngineService` (5v5, 35 sự kiện).

## Chưa làm / tiếp theo

1. Trận đánh: hiệu ứng đạn/skill (particle `.plist`, hiệu ứng TX), rung màn hình (`shakestart_*`), UIWin/UILose gốc thay cho màn chữ, phần thưởng.
2. UIHook (màn treo máy) + chọn ải → `POST /api/campaign/battle/{n}`.
3. Danh sách tướng / chi tiết tướng (UIMyHero) nối API thật.
4. Triệu hồi, cửa hàng, nhiệm vụ, thư, bạn bè… (các nút còn báo "chưa tái hiện").
5. Popup chi tiết vật phẩm (UITipsItem).
