# Báo Cáo Kiểm Thử Toàn Hệ Thống (QA) — Danh Sách Lỗi Để Gemini Sửa

> **Cập nhật:** 2026-12-19 (Đợt rà soát sâu lần 2: quét toàn bộ 57 ES module, CSB layouts, tài sản đĩa & E2E session đơn sạch) · **Nhánh:** `v2-classic` · **Phiên bản FE:** `v148`  
> **Kết quả kiểm chứng tổng thể:**
> - **Backend (`mvn -B -o test`):** **306/306 PASS** (`0 Failures`, `0 Errors`, `2 Skipped` sẵn có).
> - **Frontend tĩnh:** `57/57` ES modules đúng cú pháp, `0` lỗi import/export, `292/292` hàm `GameApi.*` khớp định nghĩa, `0` layout CSB bị thiếu, `0` đường dẫn `uiTex(...)` tĩnh bị gãy, `0` lời gọi API prototype (`/api/heroes/**`, `/api/inventory`) còn sót ở màn hình.
> - **API E2E (session đơn sạch trên `http://localhost:8080/`):** Toàn bộ luồng chính hoạt động `200 OK` (**0 lỗi 5xx**), gồm: Chiến Dịch, Tháp Vô Tận, Tháp Hệ, Phó Bản Ngày, Đấu Trường, Guild (gia nhập / xây dựng / PB Guild / Thủ Lĩnh Guild / khách chưa vào bang), Tiếp Ứng (`unlock-all`, `date`, `gift`, `refine`, `deploy`, `equips/upgrade`, `daily-reward`), Thần Khí, Tầm Bảo (quay + làm mới giữ nguyên Điểm TB & lịch sử), Triệu Hồi & Triệu Hồi Hệ & Chuyển Đổi, Đồ Giám (nhận thưởng), Hảo Cảm, Cộng Hưởng, Điện Anh Linh, Phái Cử, Tiệm (1/3/5/19 & Kimono `/api/shop` lưu trạng thái làm mới), Nhiệm Vụ, Thư, Bạn Bè, Chat, Điểm Danh, Online, VIP, Video, Hướng Dẫn.
> - **Trình duyệt live:** `0` lỗi Console / Page error, `0` thẻ `#C(`. *(2 trong 4 luồng trình duyệt song song chạm quota `429` Flash ở ~95% cuối phiên; các lỗi nghi vấn do 4 trình duyệt dùng chung cookie jar đã được kiểm chứng lại trên session đơn sạch và loại bỏ khỏi danh sách lỗi giả.)*

---

## P1 — Lỗi Chức Năng, Popup Trống & Tài Nguyên 404 (Cần sửa trước)

- [ ] **BUG-01 · 5 popup xác nhận (`openComicConfirmModal`) bị TRỐNG MÔ TẢ do truyền sai key `message:` thay vì `desc:`**
  - **File & vị trí:**
    1. `screens/heroes.js:246` — Nút `+` mở rộng sức chứa Túi Anh Hùng (dùng sai cả `message` lẫn `confirmText` thay vì `desc` và `confirmLabel`).
    2. `screens/risks.js:1177` — Tăng Tốc Lịch Luyện (Phái Cử).
    3. `screens/risks.js:1394` — Xác Nhận Làm Mới (cảnh báo nhiệm vụ Lịch Luyện Tím chưa nhận).
    4. `screens/risks.js:1406` — Làm Mới Nhiệm Vụ bằng Kim Cương.
    5. `screens/support.js:2067` — Mở khóa Tiếp Ứng bằng Kim Cương (`Dùng X Kim Cương để kết duyên...`).
  - **Cách sửa:** Đổi `message` → `desc`, `confirmText` → `confirmLabel` (hoặc hỗ trợ thêm fallback `o.desc || o.message` và `o.confirmLabel || o.confirmText` ngay trong `core/confirm.js` để chống tái diễn).

- [ ] **BUG-02 · 8 popup Quy tắc (`openRuleModal`) bị TRỐNG NỘI DUNG do truyền `body:` thay vì `lines:`**
  - **Nguyên nhân:** `core/confirm.js:266` chỉ lặp `(sec.lines || [])`, hoàn toàn bỏ qua thuộc tính `sec.body`.
  - **File & vị trí bị ảnh hưởng (8 nút `?`):**
    1. `screens/faction-summon.js:973` — Quy tắc Triệu Hồi Hệ.
    2. `screens/faction-summon.js:980` — Quy tắc Chuyển Đổi Anh Hùng.
    3. `screens/research.js:857` — Thông tin Thức Tỉnh.
    4. `screens/research.js:867` — Quy tắc Thức Tỉnh.
    5. `screens/research.js:874` — Quy tắc Điều Trả Anh Hùng.
    6. `screens/research.js:1643` — Quy tắc Giải Ước Anh Hùng (7★–9★).
    7. `screens/research.js:1649` — Quy tắc Đổi Khế Ước (10★+).
    8. `screens/research.js:1655` — Quy tắc Giải Ước Cao Cấp (10★+ → 9★).
  - **Cách sửa:** Trong `core/confirm.js:266`, hỗ trợ cả `sec.lines` và `sec.body` (`const rows = Array.isArray(sec.lines) ? sec.lines : (sec.body ? String(sec.body).split('\n') : []);`) đồng thời chuẩn hóa lại các caller.

- [ ] **BUG-03 · Xuyên Không (`UIBackOff`) chồng lấn cả 3 tab & nền trong suốt lộ Thành Chính**
  - **File:** `screens/research.js` (`openBackOff`, dòng `1026–1673`)
  - **Hiện tượng:** Xác nhận qua ảnh `step_76_shot_1.png`: khi mở `Xuyên Không`, cả 3 panel (`Panel_hero_return`, `Panel_cont_conver`, `Panel_space_time_return`) hiển thị chồng lên nhau và `Image_big_bg` trong suốt lộ bản đồ Thành Chính phía sau.
  - **Nguyên nhân:** `openBackOff()` dựng `UIBackOff` trước rồi mới `await reloadAll()` rồi mới gọi `switchPage(page)` để ẩn 2 panel kia và gán ảnh nền `UIBackOff/backoff_bg_${page}.png` (file ảnh đã tồn tại trên đĩa).
  - **Cách sửa:** Ẩn ngay 2 panel không chọn và gán `Image_big_bg` ngay sau `openHvbvScreen('UIBackOff')`, trước khi chờ `await reloadAll()`.

- [ ] **BUG-04 · Hàng loạt ảnh icon/texture trả `HTTP 404` do heuristic `iconId >= 100000` và thiếu `ui_lineshow_8.png`**
  1. **`screens/hook.js:81, 414, 443, 559` (Quà vượt ải / Quà Tokyo 10):**
     - Dùng `iconId >= 100000` (không chặn `<= 999999`) làm trang bị `1400112` ("Đao Ám Dạ" mốc Ải 45) gọi `HeroHead/herohead_1400112.png` → **404** (file thật là `Item/item_1400112.png`).
     - Dòng `450` dùng sai đường dẫn `/assets/hvbv-pack/ui/extra/quality_bg_${q}.png` → **404** (file thật nằm ở `ui/tex/` qua `uiTex(...)`).
  2. **`screens/misc.js:158` (Nhiệm vụ `openTasks`):**
     - Dùng `iconId >= 100000` làm toàn bộ trang bị thưởng (`1400101`, `1400316`, `1400416`...) gọi `HeroHead/herohead_1400xxx.png` → **404** (file thật ở `Item/item_1400xxx.png`).
  3. **`screens/misc.js:1487–1488` (Tiệm Đấu Trường — 6 ô mảnh trống):**
     - `isHeroShard = Number(g.itemId) >= 1600000` làm 6 mặt hàng (`goodsId 708..713`: `1600044/45/51/52/53/56`) gọi `HeroHead/herohead_1600046.png` & `herohead_1600056.png` → **404** (file thật ở `Item/item_1600046.png` & `item_1600056.png`).
  4. **`screens/line.js:901` (Bày Trận — Đội hình `Linh Du`):**
     - Gọi `ui_lineshow_8.png` → **404** (thư mục `ui/tex/` chỉ có `ui_lineshow_7.png`). Cần export bổ sung `ui_lineshow_8.png` từ APK hoặc ánh xạ lại `pattern.background`.
  - **Khuyến nghị chung:** Tạo 1 hàm dùng chung (như `originalItemIconUrl(it)` trong `bag.js:20`: chỉ dùng `HeroHead/` khi `itemType === 5001 || itemType === 5002` hoặc `100000 <= iconId <= 999999`) và áp dụng đồng bộ cho `hook.js`, `misc.js`, `stage-clear-box.js`, `treasure.js`, `activity.js`.

- [ ] **BUG-05 · `PB Guild` & `Thủ Lĩnh Guild` lộ dữ liệu mẫu CSB và nút chết khi `data.copy`/`data.boss` null**
  - **File:** `screens/guild-original.js` (`openGuildCopies` dòng `305–342`, `openGuildWorldBoss` dòng `443+`)
  - **Hiện tượng:** Nếu `data?.copy` hoặc `data?.boss` null (chưa vào Bang hoặc lỗi đồng bộ), `render()` `return` sớm để lộ nguyên template CSB mẫu (`90%` HP kèm chữ `"Đã đánh bại"`, `×99` / `×99999`, khung Boss trống, nút không phản hồi).
  - **Cách sửa:** Kiểm tra dữ liệu trước khi mở màn; nếu thiếu thì đóng màn và `showToast` thông báo rõ.

- [ ] **BUG-06 · Cạnh tranh `HTTP 409` (`@Version` optimistic lock) khi gọi song song các API `GET`**
  - **Endpoints:** `GET /api/original/signin`, `GET /api/original/online`, `GET /api/profile-card`, `GET /api/state/summary`
  - **Nguyên nhân:** Các hàm `GET` ghi/tạo bản ghi mới trên entity có `@Version` (`OriginalShopExtrasState`, `PlayerProfile`) không qua khóa nên nhiều tab/request đồng thời gây `ObjectOptimisticLockingFailureException` → HTTP `409`.
  - **Cách sửa:** Tránh ghi khi dữ liệu đã sẵn có, hoặc đồng bộ hóa khởi tạo / retry nhẹ ở BE.

- [ ] **BUG-07 · `Võ Đạo` trên Thành Chính mở trùng màn `Đấu Trường`**
  - **File:** `main.js:476` (`Button_violent: () => openArenaScreen()`)
  - **Hiện tượng:** Bấm công trình `Võ Đạo` mở thẳng màn `Đấu Trường` giống nút `Đấu trường`.

---

## P2 — Lỗi Hiển Thị UI, Node CSB Sai Tên & Chữ Hán (Trung bình)

- [ ] **BUG-08 · Banner `Phụ bản EXP` còn chữ Hán `"经验副本"`**
  - **File:** `screens/adventure.js` (texture nền banner PB EXP — xác nhận qua ảnh `step_79.png`)
  - **Cách sửa:** Che/thay nền banner hồng sạch không còn chữ Trung `"经验副本"`.

- [ ] **BUG-09 · 3 màn gán text vào tên node CSB không tồn tại (mất nhãn hiển thị)**
  1. `screens/force.js:486` (`UIForceMain`): `ui.text('Text_resonance', 'Buff Cộng Hưởng')` — node không tồn tại trong `UIForceMain.json`.
  2. `screens/hero-expansions.js:583, 585` (`UICardRaise`): `Text_level_num`, `Text_class_num` — không tồn tại trong `UICardRaise.json` (mất hiển thị cấp/bậc Thẻ Bài Tarot).
  3. `screens/purgatory.js:281–290` (`UITowerChoice`): `Text_settle`, `Text_settle_num`, `Text_surplus`, `Text_surplus_num` — không tồn tại trong `UITowerChoice.json` (mất hiển thị lượt càn quét/mua Cung Hades ở màn Chọn Tháp).

- [ ] **BUG-10 · `Thánh Đường` (`force.js`) — Tab `Nhiệm vụ` bị thanh chỉ số đè lên thẻ mốc `Lv.10..Lv.50` & số thô**
  - **File:** `screens/force.js` (xác nhận rõ qua ảnh `step_62_shot_1.png`)
  - **Hiện tượng:** Dải nền đen `Công +74 (+10) | HP +978 (+100) | Khắc chế chính xác +0.2%` đè trực tiếp lên dòng `Lv.10..Lv.40`; số Vàng hiển thị thô `500000`, `1000000`, `1500000` chưa qua `fmtCompact`; chữ nút `Tổng quan` quá nhỏ và sát dấu `>>`.

- [ ] **BUG-11 · `Đồ Giám / Thư Viện` (`original-codex-skin.js`) — Nhãn `"Hệ:"` đặt nhầm ở dãy ngọn lửa & nút `!` đè ngọn lửa cuối**
  - **File:** `screens/original-codex-skin.js:173, 181–182` (xác nhận qua ảnh `step_32.png`)
  - **Hiện tượng:** Dòng `181` ghi `"Hệ:"` bên cạnh 6 ngọn lửa tiến bậc, và nút `!` (`Button_culture_mark`) đè lên ngọn lửa thứ 6; tướng `Yhwach` hiện `"Tư chất: ???"`.

- [ ] **BUG-12 · `Đúc` (`forge.js`) — Banner công thức đè đáy tab `Đúc Trang Bị / Đúc Ấn Ký`**
  - **File:** `screens/forge.js` (xác nhận qua ảnh `step_146.png`)
  - **Hiện tượng:** Thanh mô tả công thức (`"Bộ Đồ Đặc Chế (1★) • Cần 3× Bộ Đồ Tân Thủ"`) nằm sát lên viền dưới thanh tab trên cùng.

- [ ] **BUG-13 · `Guild` — Đè chữ ở `Tiệm Bang` và `Kỹ năng Guild`**
  - **File:** `screens/guild.js`
  - **Hiện tượng:** Ruy-băng `"Tiệm"` đè chữ lên `"TIỆM BANG HỘI • ĐỔI VẬT PHẨM BẰNG XU BANG"`; ở `Kỹ năng Guild`, số `"0"` đè lên `"Đỡ Đòn • Cấp 0/20"`.

- [ ] **BUG-14 · `Bảng Xếp Hạng` (`rank.js`) — Cắt biên `"Hạng bạn: #535 ›"` & avatar fallback chữ `"H"`**
  - **File:** `screens/rank.js`
  - **Hiện tượng:** Dòng `"Hạng bạn: #535 ›"` bị cắt ở mép phải; một số dòng Top 1 Bảng Vượt Ải / Tháp Vô Tận hiện avatar chữ `"H"` thay vì ảnh tướng; thông báo Liên Server còn lưu lại ở đầu khung.

- [ ] **BUG-15 · `Duel Disk` (`dueldisk.js`) — Modal `Tổng bậc` nền trong suốt & lỗi xuống dòng `"caonBất"`**
  - **File:** `screens/dueldisk.js` & mô tả thẻ `Rồng Trắng Mắt Xanh`
  - **Hiện tượng:** Modal `Xem tổng tiến bậc` có nền quá trong suốt để lộ chữ giao diện phía sau; mô tả thẻ `Rồng Trắng Mắt Xanh` dính chuỗi `"lực công caonBất cứ đối thủ nào"` do thiếu xử lý ký tự `\n`.

- [ ] **BUG-16 · `Cố Vấn Emilia` (`guide-catalog.js`, `guide.js`) — Sai tên PB Ngày & bật lại sau khi `Bỏ qua`**
  - **File:** `core/guide-catalog.js:214`, `core/guide.js`
  - **Hiện tượng:** Hướng dẫn `adventure` ghi `(Vàng, EXP, Anh Hùng, Đột Phá, Trang Bị, Thiên Phú)` sai so với thực tế `(Vàng, EXP, Anh Hùng, Thần Khí, Ấn Ký, Lễ Vật)`; một số màn (Mạo Hiểm, Bày Trận, Triệu Hồi) bật lại tutorial dù đã bấm `Bỏ qua`.

- [ ] **BUG-17 · Thống nhất tên 6 hệ Anh Hùng giữa các màn**
  - **Hiện tượng:** Hiện đang tồn tại song song 2 bộ tên cho cùng 5 hệ `HeroRace 1..5`:
    - `source.raceName` / Túi Anh Hùng / Thư Viện: `Phong / Thủy / Hỏa / Quang / Ám` (nhưng icon `common_33..37.png` là Khoa Học / Ma Pháp / Chiến Đấu / Thần Minh / Ác Ma!).
    - Tháp Hệ / Triệu Hồi Hệ / Phái Cử / Thánh Đường / Nghiên Cứu: `Khoa Học / Ma Pháp / Chiến Đấu / Thần Minh / Ác Ma`.
  - **Cách sửa:** Thống nhất dùng 1 bộ tên chuẩn theo APK (`Khoa Học, Ma Pháp, Chiến Đấu, Thần Minh, Ác Ma, Hỗn Loạn`) để tránh gây hiểu nhầm khi lọc hệ và vào Tháp Hệ.

---

## P3 — Lộ Chuỗi Dev, Lỗi Hiển Thị Nhỏ & Hiệu Năng

- [ ] **BUG-18 · Lộ chuỗi nội bộ dev (`TAB_*`, `DropID`, mã vật phẩm `(\d{4})`) trên UI**
  - `screens/misc.js:1178` (`TAB_Gold`)
  - `screens/summon.js:1265` (`DropID 2053 của APK`)
  - `screens/forge.js:102, 285` (`(8021)`)
  - `screens/favor.js:50` (`TAB_PlayerFavorLv`)
  - `screens/hallows.js:232` (`TAB_HallowStrengthen`)
  - `screens/hero-upload.js:337` (`TAB_HeroSoulReward`)
  - `screens/hook.js:225` (`TAB_Level ExtraAward`)
  - `screens/original-hero-popups.js:541` (`TAB_Item`)
  - `screens/original-hero-tabs.js:740, 1354, 1672` (`TAB_RuneRefine`, `(1032)`, `TAB_ElevateStar`)
  - `screens/research.js:870, 1646, 1652, 1658` (`TAB_ElevateStar`, `(1020)`, `(1021)`)
  - `screens/faction-summon.js:977` (`(8020)`)

- [ ] **BUG-19 · Các lỗi hiển thị nhỏ lẻ trên UI**
  - **Chi tiết ải Tokyo 1 (`hook.js`):** Dải ruy-băng tiêu đề đỏ trên cùng modal bị trống chữ.
  - **Chiến đấu & Replay (`battle.js`):** Số sát thương / `Choáng!` đôi lúc đè nhẹ rìa dưới banner kỹ năng.
  - **Video Replay (`video.js`):** Trận `Tháp Khoa Học • Tầng 1` bị gắn nhãn mode `"Tháp Vô Tận"`.
  - **Đấu Trường (`arena.js`):** Tên đối thủ thứ 3 bị cắt bằng `...`.
  - **Tiệm (`misc.js`):** Tab `Triệu Hồi` chữ `"300 Lệnh Xuyên Không"` chạm icon xu trái; tab `Tinh Linh` chữ `"50.000 EXP Anh Hùng"` tràn nhẹ thẻ giá; nút `Tiệm` và `Cửa Hàng` trên Thành Chính cùng tiêu đề `"Tiệm"` dễ nhầm, và `Cửa Hàng` bị thanh icon đáy che khi chưa kéo bản đồ.
  - **Triệu Hồi (`summon.js`):** Popup `Xem thưởng` tên tướng dưới avatar chạm viền dưới hàng.
  - **Điện Anh Linh (`hero-upload.js`):** Toast đỏ đè lên dòng tiêu đề `"Chọn Anh Hùng từ 5★..."` trong modal `Tải Anh Hùng`.
  - **Thành Chính (`main.js`):** Bảng tên công trình sát rìa (`Cộng Hưởng`, `Tiếp Ứng`, `Nghiên Cứu`) bị cắt nửa khung ngay cả khi kéo hết giới hạn ngang.
  - *(Ghi chú: `"Điều Trả"` là thuật ngữ chuẩn bản Việt hóa HVBV gốc — không phải lỗi chính tả.)*

- [ ] **BUG-20 · Hiệu năng 2 API lần gọi đầu còn chậm (`> 800 ms`)**
  - `GET /api/ranks`: **~1.818 ms**
  - `GET /api/original/arena`: **~996 ms**
  - *(Tất cả các API khác đều phản hồi `5–115 ms`.)*
