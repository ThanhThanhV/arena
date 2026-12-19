# Báo Cáo Kiểm Thử Toàn Hệ Thống — Danh Sách Lỗi Ghi Nhận Cho Gemini Sửa

- **Ngày kiểm thử:** 2026-12-19 (`v148` / nhánh `v2-classic`)
- **Phạm vi đã kiểm thử:**
  1. **Backend Unit & Integration Tests (`mvn -B test`):** **`306/306 PASS`** (`0` fail, `0` error, `2` skipped do thiếu thư mục APK).
  2. **Kiểm tra tĩnh JS & tài nguyên (`audit_deep_v2.mjs`):** **`57/57` file JS**, `0` lỗi cú pháp, `0` import lỗi, `0` out-of-sync trong `target/classes`.
  3. **Quét toàn bộ API trên server chạy thật:**
     - **104 route `GET`:** `0` lỗi `5xx` (`98` mã `2xx`, `6` mã `4xx` đúng kỳ vọng khi dùng ID giả).
     - **316 route ghi (`POST`/`PUT`/`DELETE`/`PATCH`, `426` lượt gọi thử sai tham số/body rỗng):** `0` lỗi `5xx`.
     - **Single-session E2E API:** kiểm chứng toàn bộ luồng nghiệp vụ cốt lõi trên 1 phiên Khách độc lập.
  4. **Kiểm thử giao diện live trên trình duyệt (đơn phiên sạch — Pass A & Pass B + xác minh ảnh chụp màn hình):**
     - Đã xác minh **toàn bộ** hệ thống **Ấn Ký (`v146`) hoạt động bình thường 100%** (Đúc, Xem chi tiết `UITipsRunes` ở cả Túi và Tướng, Đúc Lại `UIRuneRecast` cập nhật cột "Sau khi đúc" + bảo hiểm `0/25→1/25` + hiện nút `Lưu` và áp dụng ngay, Hợp Thành `3→1`, Tinh Luyện `+1`, Phân Giải).
     - Các luồng **Thiên Phú** (`Ghép`, `Ghép Nhanh` lưu bền vững, `Tiệm Kỹ Năng`), **Guild** (`Tìm Bang`, `Tạo Bang`, `Guild Hall`, `Thành viên`, `PB Guild`, `Công nghệ`), **Phái Cử** (`Quét miễn phí` giảm `2→1`, `Phái nhanh` + `Phái đi`), **Chiến Lệnh**, **Máy Dẫn Lực** (`Trang Bị`), **Tầm Bảo**, **Cộng Hưởng**, **Tiếp Ứng**, **Xuyên Không**, **Xếp hạng (`UIRank`)**, **Bạn bè**, **Chat**, **Quà 8 Ngày**, **Thợ Săn**, **Ra Trận (`UIHook` + `UIFight`)**, **Tháp Vô Tận**, **Tháp Hệ**, **Đấu Trường**, **Phó bản ngày (6 loại)**, **Săn Boss** đều **chạy nghiệp vụ thành công**.

> **Ghi chú:** Các lỗi dưới đây đều đã được **tái hiện sạch trên 1 phiên trình duyệt độc lập** (đã loại bỏ hoàn toàn các lỗi giả do chạy đa tab chung cookie `JSESSIONID`) và đối chiếu trực tiếp với mã nguồn + ảnh chụp màn hình.

---

## P0 — Lỗi Chức Năng Nghiêm Trọng (Cần Sửa Ngay)

### 1. Cửa Hàng (`UIShopCentre`) — Bấm vào vật phẩm KHÔNG mua được (dead click)
- **Mức độ:** P0 (chặn hoàn toàn mua hàng trong Cửa Hàng)
- **Hiện tượng:** Mở `Thành Chính` → `Cửa Hàng` (`UIShopCentre`), bấm vào bất kỳ ô vật phẩm nào (`Panel_shop_item_1`, `Panel_shop_item_2`, nhãn giá `240 KC`...) đều không mở popup mua và không gửi request nào. (Nút `Làm mới` hoạt động bình thường.)
- **Nguyên nhân gốc:** `src/main/resources/static/classic/screens/misc.js:1522-1550` chỉ gán `cell.style.cursor = ...` và `cell.onclick = ...` mà **quên thêm `cell.classList.add('hvu-clickable')` và `cell.style.pointerEvents = 'auto'`** (mọi node `.hvu` mặc định có `pointer-events: none` trong `csb-ui.js`).
- **Cách sửa gợi ý:** Thêm `cell.classList.add('hvu-clickable'); cell.style.pointerEvents = 'auto';` cho cả nhánh `origView` (dòng ~1522) và nhánh `offers` (Đấu Trường / Bang Hội, dòng ~1605) trong `screens/misc.js`.

### 2. Xếp Hạng Ải (`UILevelRank`) — Mọi người chơi đều hiện `undefined (Lv.1)` / `undefined (Ải 23)`
- **Mức độ:** P0 (hiển thị hỏng toàn bộ bảng xếp hạng ải)
- **Hiện tượng:** Vào `Ra Trận` (`UIHook`) → `Xếp Hạng Ải` (`UILevelRank`): toàn bộ Top 1–3 bục vinh quang và danh sách bên dưới đều hiện `undefined (Ải 23)`, `undefined (Lv.1)`. Ngoài ra huy hiệu `Hạng 1` đè lên dòng `undefined (Ải 23)`.
- **Nguyên nhân gốc:** `src/main/resources/static/classic/screens/hook.js:782, 825` đọc `entry.username` và `e.playerLevel`, không khớp tên trường JSON mà `GET /api/ranks/CAMPAIGN` (`RankEntryDto`) trả về (cần kiểm tra tên trường thực tế như `playerName` / `level`).
- **Cách sửa gợi ý:** Đối chiếu `RankEntryDto` và sửa field mapping trong `openLevelRankPopup()` (`screens/hook.js`), đồng thời hạ thấp nhẹ `Text_player_name` dưới bục `Hạng 1` để không bị đè.

### 3. HTTP `409 Conflict` ngay lúc tải game do gọi song song `/api/original/signin` & `/api/original/online`
- **Mức độ:** P0 (phát sinh lỗi mạng `409` ngay khi nick mới mở game, khiến chấm đỏ Phúc Lợi cập nhật sai)
- **Hiện tượng:** Mở `http://localhost:8081/` ở tài khoản mới → `GET /api/original/signin` (hoặc `/api/original/online`) trả về HTTP `409` (`Dữ liệu vừa được cập nhật bởi yêu cầu khác`).
- **Nguyên nhân gốc:** `src/main/resources/static/classic/main.js:758-761` dùng `Promise.all([GameApi.getOriginalSignin(), GameApi.getOriginalOnline(), GameApi.getOriginalVip()])` chạy song song. Cả 2 API `/signin` và `/online` đều gọi `OriginalShopExtrasService.getOrResetState(playerId)` cùng lúc khởi tạo/lưu bản ghi `OriginalShopExtrasState` có `@Version`, gây xung đột Optimistic Lock (`409`).
- **Cách sửa gợi ý:** Gọi tuần tự `getOriginalSignin()` rồi `getOriginalOnline()` trong `syncWelfareDots()` (`main.js:758`, giống cách đã làm ở `misc.js:1303`), và cân nhắc dùng `findByPlayerIdForUpdate` hoặc xử lý idempotent ở `OriginalShopExtrasService.getOrResetState`.

---

## P1 — Lỗi Tài Nguyên 404, Dữ Liệu Sai & Khung Hình Lệch Nặng

### 4. Sai đường dẫn icon `HeroHead/` thay vì `Item/` gây hàng loạt HTTP `404` ở 3 màn hình
- **Mức độ:** P1 (rất nhiều ô vật phẩm bị trống trắng + HTTP `404` trên console/network)
- **Hiện tượng & vị trí mã nguồn:**
  1. **Nhiệm vụ (`UIDaily`) — `screens/misc.js:158-160`:** Dùng điều kiện `iconId >= 100000 ? heroHeadUrl(iconId) : Item/item_${iconId}.png` → sai cho toàn bộ trang bị (`1400416`, `1400316`, `1400101`...) gây 3 lỗi `404` `HeroHead/herohead_1400*.png`.
  2. **Xem Rơi Treo Máy (`UIHookDropShow`) — `screens/hook.js:78-84`:** Cùng điều kiện `iconId >= 100000 ? HEAD_ICON : ITEM_ICON` → gây 5 lỗi `404` (`herohead_1600036.png`, `herohead_1400101.png`, `herohead_1400201.png`, `herohead_1400301.png`, `herohead_1400401.png`), để lại 5 ô trống và ô cuối tràn mép phải.
  3. **Cửa Hàng (`UIShopCentre`) — `screens/misc.js:1487-1491`:** Điều kiện `Number(g.itemId) >= 1600000` ép mảnh ngẫu nhiên `1600046` (`Mảnh 4 sao ngẫu nhiên`, `itemType=6009`) và `1600056` (`Mảnh Ngẫu Nhiên 5 sao`, `itemType=6009`) sang `HeroHead/` (HTTP `404`), trong khi ảnh thật nằm ở `Item/item_1600046.png` và `Item/item_1600056.png`.
  4. **Quà Vượt Ải (`UIHookPassReward`) — mốc `Ải 45`:** hiển thị 1 ô thưởng trắng (cùng nguyên nhân icon URL).
- **Cách sửa gợi ý:** Dùng chung 1 helper chuẩn theo `G_ItemAll:icon` của APK (giống `bag.js:19-27`): **chỉ `itemType === 5001 || itemType === 5002`** (thẻ tướng / mảnh tướng cụ thể có `icon` 6 chữ số) mới dùng `HeroHead/herohead_<icon>.png`; toàn bộ vật phẩm khác (`4001..4004`, `6009`, `7001`, `9001`, `10001`...) dùng `Item/item_<icon>.png`.

### 5. Thiếu 2 file texture UI gây HTTP `404` khi mở Bày Trận & Trang Bị Tướng
- **Mức độ:** P1
- **Hiện tượng:**
  1. `GET /assets/hvbv-pack/ui/tex/ui_lineshow_8.png` → **HTTP `404`** mỗi khi mở `UILine` (Bày trận, Đảo Di Tích, Săn Boss...).
  2. `GET /assets/hvbv-pack/ui/tex/icon_uititle_title_19.png` → **HTTP `404`** khi mở `UIMyHero` tab `Trang bị` / `UIMyHeroEquip` (`screens/original-hero-tabs.js:545`).
- **Cách sửa gợi ý:** Xuất bổ sung 2 texture từ APK sang `static/assets/hvbv-pack/ui/tex/` hoặc đổi sang texture sẵn có hợp lệ.

### 6. Phúc Lợi (`UIWelfareTitleSign`) — Rương tích lũy hiện mã vật phẩm thô `#600207`, `#101301` & tràn thanh ngang
- **Mức độ:** P1
- **Hiện tượng:**
  1. Bấm vào các rương tích lũy (`3 / 7 / 12 / 17 / 22 / 27 / 30 ngày`) hiện toast `"Rương tích lũy 3 ngày: #600207 ×2 + #101301 ×5 (cần 3 ngày)"`.
  2. Thanh 7 rương tích lũy có thanh cuộn ngang và cắt mất chip `🔒 30 ngày` ở mép phải.
- **Nguyên nhân gốc:** `600207` và `101301` **chưa có trong `static/classic/data/original-items.json`**, nên `OriginalShopExtrasService.java:568-570` rơi về fallback `"#" + pair[0]`.
- **Cách sửa gợi ý:** Xuất bổ sung 2 item `600207`, `101301` từ `TAB_Item` APK vào `original-items.json`, và thu gọn padding/gap hoặc cho wrap 2 hàng ở `sumBar` (`screens/misc.js:994-1030`) để đủ 7 chip không bị cắt.

### 7. Nghiên Cứu → Giải Ước Anh Hùng (`UIBackOff`) bị trong suốt nền, lộ Thành Chính & đè thanh hoạt động
- **Mức độ:** P1
- **Hiện tượng:** Mở `Thành Chính` → `Nghiên Cứu` → `Giải Ước Anh Hùng (7★–9★)`: nền trên của `UIBackOff` bị trong suốt nên công trình Thành Chính (`Đảo Di Tích`, `Điện Anh Linh`, `Nghiên Cứu`) và thanh trên cùng (`Quà VIP` đè nút `?`, thanh hoạt động đè 3 tab `Giải Ước Anh Hùng` / `Đổi Khế Ước` / `Giải Ước Cao Cấp`) lộ xuyên qua.
- **Nguyên nhân gốc:** Kiểm tra `openBackOff(1)` trong `screens/research.js:1026-1620` và `Image_big_bg` trong `UIBackOff.json` / z-index overlay khi chuyển từ `UIResearchChoice` (`openBackOff` có thể bị thiếu nền kín hoặc z-index nằm dưới `#clCityAct` / `#clHud`).

### 8. Bày Trận (`UILine`) & Túi Tướng (`UIMyHeroBag`) — Lặp đôi nhãn `"Trận"` đè cấp độ/sao + số placeholder ở tab `Duel Disk`
- **Mức độ:** P1
- **Hiện tượng:**
  1. Ở `UILine` (và `UIMyHeroBag`), các tướng đang ra trận bị gắn **2 nhãn `"Trận"` trùng nhau**: 1 cái góc trên-phải đè lên số cấp độ (`100`, `1`), 1 cái góc dưới-phải đè lên dãy sao.
  2. Tab `Duel Disk` trong `UIMyHeroBag` còn sót số placeholder CSB chưa xóa/ẩn (`9`, `99/999`, `99%`, `999/9999`).
- **Cách sửa gợi ý:** Gỡ 1 nhãn `"Trận"` trùng trong `heroItemCell` / `screens/line.js` / `screens/heroes.js` và đặt vị trí không che số cấp & sao; ẩn/xóa các text placeholder trên panel Duel Disk của `UIMyHeroBag`.

### 9. Duel Disk — Lệch hiển thị chi phí `Tăng sao` & luôn hiện huy hiệu `"MAX"` ở cấp thấp
- **Mức độ:** P1
- **Hiện tượng:**
  1. Trong `UIDuelCardEvolution` (`Dưỡng` → `Tăng sao` thẻ `Hắc Long Mắt Đỏ`), UI hiện `Tiêu hao tăng cấp: 0/1 Hắc Long Mắt Đỏ` (do FE trừ 1 thẻ đang dùng), nhưng bấm `Tăng sao` BE trả `409`: `"Không đủ Hắc Long Mắt Đỏ (cần 2, hiện có 1)."` — gây khó hiểu cho người chơi.
  2. Trong màn `Nâng cấp Disk`, huy hiệu `"MAX"` phát sáng giữa bệ Duel Disk ngay cả ở `Lv.1/30` và `Lv.4/30`.
- **Nguyên nhân gốc:** `screens/dueldisk.js:235` luôn gọi `diskFxOverlay.play(195, cxMax, cyMax, { anim: 'animation_1', ... })` bất kể Duel Disk đã max cấp hay chưa.
- **Cách sửa gợi ý:** Chỉ phát hiệu ứng `disk_max` khi `d.level >= d.maxLevelForGrade` (hoặc max bậc/cấp tối đa); đồng bộ thông điệp BE & hiển thị FE cho `Tăng sao` (ví dụ `"Cần 1 bản sao dư (tổng 2 thẻ, hiện có 1)"`).

### 10. Thần Khí (`UIMagic`) — Mất tên thuộc tính trên các dòng chỉ số
- **Mức độ:** P1
- **Hiện tượng:** Mở `Thần Khí` (`UIMagic`), phần `Tổng thuộc tính toàn bộ Thần Khí` và `Hiện tại / Cấp kế` chỉ hiện dấu hai chấm + giá trị mà **thiếu tên thuộc tính** (vd: `: +4.8%`, `: +0.6%`, `: +14.3%`, `: +1.7%`, `" +1% •  +1%"` ở tab `Tinh Luyện`), và chỉ số thứ 2 bị thiếu icon.
- **Cách sửa gợi ý:** Kiểm tra map `ATTR_NAME` / `ATTR_ICON` trong `screens/magic.js` cho các mã thuộc tính mà `/api/original/artifacts` trả về.

---

## P2 — Lỗi UI / UX, Chữ Đè, Cắt Chữ & Hành Vi Nhỏ

### 11. Đúc (`UIEquip` — `screens/forge.js` & `screens/sigil.js`)
- Pill `"Gậy Đặc Chế (1★) • Cần 3× Gậy Tân Thủ"` nằm đè nửa dưới 2 tab `Đúc Trang Bị` / `Đúc Ấn Ký`.
- Khi chuyển sang tab `Đúc Ấn Ký` (`openHvbvRuneCompose`), `Panel_two` bị ẩn hoàn toàn nên **không có cách chuyển lại `Đúc Trang Bị`** ngoài việc đóng ra vào lại.
- Popup xác nhận `Nung chảy` (`UISureAgain`) hiện mã item thô `"(8021)"` trong text.
- Nút `Ghép` / `Ghép nhanh` lúc disabled có vạch 9-slice xám dọc 2 bên.

### 12. Tiệm (`UIShop` — `screens/misc.js:542-673`) & Cửa Hàng (`UIShopCentre`)
- **Tiệm (`UIShop`):**
  - Khi mở lần đầu lúc lượt miễn phí đầy (`5/5`), đồng hồ đếm ngược kẹt ở `00:00:00` (chỉ chạy `00:59:59` sau khi bấm `Làm mới`). Nên hiển thị `"Đã đầy"` hoặc ẩn bộ đếm khi `freeRefreshTokens >= freeRefreshLimit`.
  - Hàng 3 ở đáy kệ bị cắt ngang nửa icon bởi mép gỗ dưới (`ListView_shop` height `620px`).
  - Bảng tên vật phẩm phía trên giá tiền đang trống trắng (không hiện tên món).
- **Cửa Hàng (`UIShopCentre`):** Tiêu đề banner trên cùng hiện `"Tiệm"` thay vì `"Cửa Hàng"` (dùng chung artwork `UIShop`).

### 13. Video (`UIVideo` — `screens/video.js`)
- 6 tab trên cùng (`Đề xuất`, `So tài`, `Đấu trường`, `Chinh chiến`, `Tháp`, `Boss & Bang`) khi chưa chọn có chữ màu tối trên nền xám đậm, rất khó đọc.

### 14. Triệu Hồi (`UICall` / `UICallNew` / `UIObtain` — `screens/summon.js`)
- Trên màn `UICallNew`, 5 ngôi sao vàng bị **dính chồng ngang lên nhau** (do bề rộng khung `Panel_star` quá hẹp so với kích thước sao).
- Popup `Xem thưởng` bị cắt nhẹ phần chân chữ tên tướng.
- DOM của `UIObtain` phía sau còn chứa chữ placeholder `"Tên anh hùng"`.

### 15. Màn Chi Tiết Tướng (`UIMyHero` — `heroes.js`, `original-hero-tabs.js`, `original-hero-popups.js`, `hero-expansions.js`)
- **Tab `Dưỡng`:**
  - Chưa có nút lên cấp nhanh `×5` (chỉ có `Lên cấp` từng cấp `×1`).
  - Popup `Tiến bậc`: chữ `"Tăng mạnh"` đè lên `"Tăng giới hạn cấp & hệ số HP/Công theo bậc đột phá"` và dòng mô tả tràn mép phải.
  - Nút `Tùy Tùng` ở cạnh trái bị chữ xoay `"Servant Frame"` in đè lên icon (`hero-expansions.js`).
- **Tab `Thức Tỉnh`:** Các ô phôi (`0/1 Shinsuke`, `0/3` phôi hệ) hiển thị ô vuông cam trơn, thiếu hình bóng/icon tướng phôi.
- **Tab `Skin` (`UIMyHeroSkin`):** Nền popup bị trong suốt nhẹ nên bảng chỉ số tướng & `"Thẻ Trung Tâm"` phía sau lộ xuyên qua.
- **Tab `Bảo Khí` (`UITipsTreasure`, `UIMyHeroTreasureList`, `Túi → Bảo Khí`):**
  - Tên `"Vương Miện • Liệt Diễm Bá Vương"` bị cắt cụt `"Bá Vương"` trong tips ở Túi.
  - Trong `UIMyHeroTreasureList`, dòng `"Chưa tẩy luyện"` đè lên `"Lễ Trang"`.
  - Lệch tên giữa toast trang bị (`"Vương Miện (Liệt Diễm Bá Vương)"` — tên prototype) và tiêu đề `UITipsTreasure` (`"Lễ Trang Hỏa Diệm 1 sao"` — tên chuẩn `TAB_Treasure`).
- **Tab `Ấn Ký` (`UIMyHeroRune` & `UIRuneRecast`):**
  - Trong `UIMyHeroRune`, nút cam `"Tinh luyện +1"` và chữ `"Miễn Thương: +10%"` bị cắt sát mép phải, còn chữ `"Trang bị"` đè lên dấu `+` xanh.
  - Trong `UIRuneRecast`, mô tả kỹ năng dài (3–4 dòng, vd `Né III`, `thanh tẩy 5 cái`) bị cắt nhẹ mép dưới của khung kỹ năng (`100px`).

### 16. Đồ Giám (`UIHandbook` — `screens/original-codex-skin.js`)
- Nhãn bên cạnh 6 ngọn lửa đột phá đang ghi nhầm là **`"Hệ:"`** thay vì **`"Bậc:"`**.

### 17. Phó Bản Ngày (`UIAdventureDaily` — `screens/adventure.js`) & Tháp Vô Tận (`UITower` — `screens/tower.js`)
- **Phó Bản Ngày:**
  - Nền banner còn watermark chữ Hán mờ từ ảnh gốc.
  - Chữ `"Khiêu chiến"` trong nút vàng hơi lệch phải.
  - Sau khi mở `Càn quét`, chữ `"Miễn phí 1"` đè lên icon Kim Cương.
- **Tháp Vô Tận (`UITower`):** Nút `"? Chi tiết"` đè lên ảnh chân dung quái thứ 4 trên mỗi hàng tầng.

### 18. Điện Anh Linh (`UIHeroUpload` — `screens/hero-upload.js:337`)
- Bấm nút `?` (`Button_ques`) ở góc trên-phải không hiện toast/popup hướng dẫn (cần kiểm tra có bị node khác che `pointer-events` hoặc lệch tọa độ không).

### 19. Chiến Đấu (`UIFight` — `screens/battle.js`) & HUD Chung (`main.js`)
- **Chiến đấu (`UIFight`):** Chữ buff nổi (`Anh Dũng`) đôi lúc đè lên banner chiêu thức (`Mọi Thứ`).
- **HUD & phím `Escape`:**
  - DOM HUD còn giữ text placeholder `"9999"` ẩn dưới Lực Chiến.
  - Các màn `UIMail`, `UIWelfareTitleSign`, `UIVideo`, popup đăng nhập `🔑` không đóng khi nhấn `Escape` (do mở với `touchClose: false` hoặc chưa bắt keydown `Escape`).
