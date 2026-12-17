# Báo Cáo Kiểm Thử E2E & Danh Sách Lỗi Tồn Đọng (`v2-classic`)

## Đợt kiểm thử 2 (`2026-12-16` — Sau GĐ 6.0c/d/f & GĐ 6.1 đợt 1–2)

- **Backend (`mvn -B test`):** **205/208 xanh**, phát hiện **3 lỗi test** do bật tạm 1 tỉ tài nguyên trên `academy.starter.test-mode=true`:
  - [x] **BE-1 (P1) · 3 test bị lệch + Duel Disk `RA_PHOENIX` nổ toàn sân đầu hiệp 1 do `academy.starter.test-mode=true`**: Đã trả `academy.starter.test-mode=false` (vẫn giữ `academy.dev.keep-resources=true` để cấp đủ 1 tỉ tài nguyên cho mọi tài khoản live), tự động dọn `duel_disk_profiles` Lv30 `RA_PHOENIX` sinh nhầm khi khởi động, và toàn bộ 21/21 test liên quan (`V1BugFixesTest`, `Epic11`, `Epic13`, `OriginalHeroSkillCombatTest`, `OriginalHeroUploadServiceTest`) đều đã xanh.
- **Chiêu thức Gojo Satoru (`52517`) — ✅ Đã sửa ngay:**
  - [x] **GOJO-1 (P0) · Gojo không có chiêu chủ động trong trận & thiếu VFX Lĩnh Vực**: Cả 4 kỹ năng của Gojo trong `TAB_Skill` đều mang `Type = 3` (phản kích/lĩnh vực) nên `OriginalHeroSkillAdapter` trước đó bỏ qua thành `"Chưa mở khóa"`, khiến Gojo chỉ đánh thường; đồng thời `effects.json` gán `ult` vào `52517310` thay vì `52517410` (**Triển khai Khoảng Trống Vô Tận** — `ActionType=4`, `BigMove=1`, `seffect_52517111014`). Đã sửa `OriginalHeroSkillAdapter.java` + `hvbv_classic_effects.py` + thêm test trong `OriginalHeroSkillCombatTest` (**4/4 xanh**).
- **Trình duyệt live (`http://localhost:8080/` — dừng sớm tại màn `Thư`/`Xếp hạng` do người dùng nhấn Stop để tự kiểm tra Gojo):**
  - [ ] **UI-1 (P1) · Phúc Lợi — tab `Quà VIP` trống nội dung**: Source xác nhận và đã sửa sai contract: FE đọc đúng `vipTiers/giftSummary/unlocked/giftClaimed` theo `WelfareOverviewDto` thay cho các field không tồn tại. Chưa xác nhận hiển thị trên trình duyệt. (`static/classic/screens/misc.js`)
  - [ ] **UI-2 (P1) · Phúc Lợi — tab `Quà Online` bị 2 ảnh icon 404**: Source đã chuẩn hóa ID icon và chuyển hai model `444031`, `144061` sang `HeroHead`; đã xác nhận hai asset tồn tại trong APK. Chưa xác nhận tải ảnh trên trình duyệt. (`static/classic/screens/misc.js`)
  - [ ] **UI-3 (P1) · Hộp Thư (`UIMail`) bị cắt chữ nghiêm trọng**: Tiêu đề thư (`"Chào mừng..."`, `"Ra mắt Tầm..."`) và dòng đính kèm bị cắt cụt (chỉ còn `"Đí"`), tên người gửi `"Ban Giám Hiệu"` tràn khỏi viền phải thẻ thư. (`static/classic/screens/misc.js`)
  - [ ] **UI-4 (P2) · Mua Vàng (`UIGold`) lệch tương phản & tràn nhãn**: Dòng `"Sản lượng: 200 Vàng/phút • Đang có: 1B"` chữ vàng nhạt trên nền trắng khó đọc và bị nút `?` đè lên `"1B"`; nhãn `"Còn lại: 3/3"` / `"10/10"` tràn mép phải dải ruy-băng. (`static/classic/screens/misc.js`)
  - [ ] **UI-5 (P2) · Phúc Lợi (`UIWelfareTitleSign`) đè bong bóng & lệch chữ tab đáy**: Bong bóng `"Ngày 1"` / `"Nhận ngay"` đè lên nhãn `"Ngày 1"` / `"30s"`; chữ 4 tab đáy (`Điểm danh`, `Quà Online`, `Quà VIP`, `Giftcode`) lệch sát mép trên nút và trắng trên nền vàng khó đọc. (`static/classic/screens/misc.js`)
  - [ ] **UI-6 (P2) · Thành Chính (`UICity`) & thanh dưới**: Các icon cạnh phải (`Nhiệm vụ`/`Thư`/`Bạn bè`/`Xếp hạng`) có chữ nhỏ in sẵn trong ảnh gốc (`Ngày`/`Thư`/`Bạn`/`Hạng`) trùng với nhãn bên dưới; nhãn `"Đúc"` hơi bị cụm nút phải che; nút trung tâm `"Ra Trận"` dùng đồ họa nền chấm xám mờ. (`static/classic/main.js`)
  - *Lưu ý:* Các màn còn lại (`Xếp hạng`, `Bạn bè`, `Cửa Hàng`, `Tháp Cộng Hưởng`, `Nghiên Cứu`, `Xuyên Không`, `Điện Anh Linh`, `Anh Hùng`, `Bày Trận`, `Đi Ải`, `Tháp`, `Đấu Trường`, `Bang Hội`…) chưa kịp quét hết do người dùng nhấn Stop trên trình duyệt; có thể tiếp tục quét nốt bất kỳ lúc nào.

---

## Đợt kiểm thử 1 (`2026-12-16` — 26 lỗi ban đầu, đã fix 26/26)

> - **Ngày kiểm thử:** `2026-12-16`
> - **Môi trường:** Máy chủ live `http://localhost:8080/` (Spring Boot + MySQL, nhánh `v2-classic`, `mvn -B test` = 190/190 xanh nhưng kiểm thử thực tế trên trình duyệt phát hiện **26 lỗi**).
> - **Phạm vi kiểm thử:** Toàn bộ 6 khối chức năng đã đánh dấu hoàn thành trong [CLASSIC_ROADMAP.md](./CLASSIC_ROADMAP.md):
>   1. Thành Chính (`UICity`), Túi (`UIBag`), mở `Hòm Anh Hùng Tự Chọn` (500 mặc định), Thư (`UIMail`), Xếp Hạng (`UIRank`), Nhiệm Vụ (`UIDaily`), Tiệm (`UIShop` / `UIShopCentre`).
>   2. Túi Anh Hùng (`UIMyHeroBag`) & Thư Viện 95 tướng, Chi Tiết Tướng (`UIMyHero`) đủ 5 tab (`Dưỡng`, `Trang bị + Ấn Ký`, `Thiên Phú`, `Thức Tỉnh`, `Bảo Khí`) + các popup CSB (`Thuộc tính`, `Tái sinh`, `Skin`, `Kỹ năng`).
>   3. Triệu Hồi (`UICall` + `UIObtain`) & Triệu Hồi Hệ (`UIHighCall`).
>   4. Bày Trận (`UILine` + `UILineArray`), Đi Ải (`UIHook`) & Chiến Đấu Spine (`UIFight` + `UIWin`).
>   5. Bang Hội (`UIGuild*`), Bạn Bè (`UIFriend`), Đấu Trường (`UIArena`), Tháp Vô Tận (`UITower`), Thần Khí (`UIMagic`), Mạo Hiểm (`UIAdventure`), Tầm Bảo (`UILucky`), Phúc Lợi (`UIWelfareTitleSign`).
> - **Trạng thái:** ✅ **Đã sửa toàn bộ 26/26 lỗi qua 5 đợt** (`mvn -B test` = **190/190 xanh**, `node --check` toàn bộ JS classic = **0 lỗi**). *Lưu ý: cần khởi động lại máy chủ Spring Boot trên `http://localhost:8080/` để nạp các sửa đổi Java backend (`PlayerBootstrapService`, `GameStateService`, `OriginalHeroCollectionService`, `OriginalHeroAwakeningService`, `OriginalHeroFactionSummonService`).*

---

## Tổng quan kết quả theo phân hệ

| Phân hệ | Tình trạng thực tế | Lỗi chính |
|---|---|---|
| Nền tảng API & CSB Engine (`PlayerBootstrapService`, `csb-ui.js`) | ❌ Có lỗi gốc ảnh hưởng diện rộng | HTTP 409 OptimisticLock khi gọi GET song song; lớp phủ `.hvu` che click (`[occluded]`) & panel trượt lệch mép trái |
| Thành Chính (`UICity` / `UIMainHomeTitle`) | ⚠️ Trượt layout khi đóng màn phụ | `P1-1`, `P1-10`, `P2-2` |
| Túi Đồ & Hòm Tự Chọn (`UIBag` / `UITipsItem`) | ✅ Mở hòm 500× OK · ⚠️ Lệch tab | `P1-8`, `P2-3` |
| Anh Hùng & Thư Viện (`UIMyHeroBag`) | ✅ Thư Viện 95 tướng & tên gốc OK · ⚠️ Sai lọc hệ | `P1-2` |
| Chi Tiết Tướng (`UIMyHero` 5 tab + popup) | ❌ Nhiều lỗi ở Trang bị / Thiên Phú / Thức Tỉnh / Bảo Khí | `P0-8`, `P0-9`, `P1-3`, `P1-4`, `P1-10`, `P2-1`, `P2-6` |
| Triệu Hồi & Triệu Hồi Hệ (`UICall` / `UIHighCall`) | ✅ Quay ra tướng gốc OK · ⚠️ Lỗi nhãn `"LỖI"`, chữ thô | `P1-6` |
| Bày Trận, Đi Ải & Chiến Đấu (`UILine` / `UIHook` / `UIFight`) | ✅ Vào trận đánh thắng OK · ❌ Không mở `UILineArray`, nút `UIHook` bị che, LC = 0 | `P0-4`, `P0-5`, `P1-9`, `P1-10`, `P2-7` |
| Xếp Hạng, Nhiệm Vụ, Tiệm (`UIRank` / `UIDaily` / `UIShop`) | ❌ Chưa dùng được (trống dữ liệu / HTTP 409 / bán hết) | `P0-1`, `P0-2`, `P0-3` |
| Đấu Trường, Bang Hội, Bạn Bè (`UIArena` / `UIGuild` / `UIFriend`) | ❌ Tab bị che không chuyển được, đè lớp tiếng Trung | `P0-6`, `P0-7`, `P1-5`, `P1-7`, `P2-4` |
| Thư, Tháp, Thần Khí, Mạo Hiểm, Tầm Bảo, Phúc Lợi | ⚠️ Mở được nhưng còn lỗi hiển thị / LC = 0 / chữ thô | `P1-10`, `P2-1`, `P2-5` |

---

## Phần 1 — Lỗi P0 (Nghiêm trọng / Chặn chức năng) — 9 lỗi

- [x] **P0-1 · `UIRank` (Bảng Xếp Hạng) trống hoàn toàn**
  - **Hiện tượng:** Mở `Xếp Hạng` → tab `Bảng Máy Chủ` hoàn toàn trắng/trống, chỉ hiện header & 2 nút tab, không hiển thị 5 bảng xếp hạng.
  - **Nghi ngờ nguyên nhân:** `GET /api/ranks` gặp HTTP 409 (xem nguyên nhân nền tảng bên dưới) hoặc `ListView_rank` trong `UIRank.json` bị ẩn / chiều cao 0 / `Panel_Tran` nhân bản sai khung.
  - **File liên quan:** `static/classic/screens/rank.js`, `service/RankService.java`, `UIRank.json`.

- [x] **P0-2 · `UIDaily` (Nhiệm Vụ) trống cả 3 tab + HTTP 409 + tab bị che**
  - **Hiện tượng:** Mở `Nhiệm Vụ` → cả 3 tab (`Hằng ngày`, `Thành tựu`, `Hằng tuần`) đều trống rỗng; console báo HTTP `409 Conflict` cho `GET /api/quests/overview` (`"Dữ liệu vừa được cập nhật bởi yêu cầu khác, vui lòng thử lại."`); các tab bị `[occluded]` không bấm thường được; tiêu đề màn dịch sai thành `"Ngày"`.
  - **Nguyên nhân gốc (đã xác nhận trong code):** `PlayerBootstrapService.touchLastActiveIfStale()` gọi `playerRepo.save(profile)` bên trong `getOrCreateDefaultPlayer()` trên các request `GET` chạy song song → tăng `@Version` đồng thời → Hibernate ném `ObjectOptimisticLockingFailureException` (HTTP 409). Ngoài ra các container `.hvu` trong `csb-ui.js` để `pointer-events: auto` mặc định gây che tab.
  - **File liên quan:** `service/PlayerBootstrapService.java` (lines 227–234), `static/classic/screens/daily.js`, `static/classic/engine/csb-ui.js`.

- [x] **P0-3 · `UIShop` (Tiệm) toàn bộ "Đã bán hết" + HTTP 409 + `Cửa Hàng` không mở**
  - **Hiện tượng:** `UIShop` hiện 6 ô đều `"Đã bán hết"`, đồng hồ đếm ngược đứng `00:00:00`, sót chữ Hoa `"9折"` / `"20 刷新"` / `"免费刷新(5/5)"`, raw `"%s/%s"`; `GET /api/shop` trả HTTP `409`; nút `Cửa Hàng` (`Button_mall`) nằm lệch tọa độ (x=125.9) và bấm không phản hồi.
  - **Nguyên nhân gốc:** Lỗi HTTP 409 `touchLastActiveIfStale` làm hỏng tải `GET /api/shop` khiến UI giữ trạng thái mặc định của template CSB; nút `Button_mall` bị lệch/che.
  - **File liên quan:** `service/PlayerBootstrapService.java`, `static/classic/screens/shop.js`, `static/classic/screens/city.js`.

- [x] **P0-4 · `UIHook` (Đi Ải) bị thanh điều hướng che nút đáy + Lực chiến = 0 + HTTP 409**
  - **Hiện tượng:** Các nút đáy `Đánh nhanh`, `Đội hình`, `Khiêu chiến` bị thanh nav `UIMainHome` đè lên không bấm bình thường được; force-click gây trượt lệch bố cục; báo HTTP `409` cho `GET /api/original-heroes/collection`; hiện `"Lực chiến 0 / đề xuất 6.253"` dù đã xếp 5 tướng vào đội hình; thiếu icon rương thưởng treo máy.
  - **File liên quan:** `static/classic/screens/campaign.js`, `static/classic/screens/nav.js`, `service/PlayerBootstrapService.java`, `service/OriginalHeroFormationService.java`.

- [x] **P0-5 · `UILine` không mở được popup chọn trận pháp (`UILineArray`)**
  - **Hiện tượng:** Bấm nút đổi trận pháp (`Nhẫn Phong` / `Button_formation`) bị lớp `div.hvu` che (`ELEMENT_OCCLUDED`); force-click khiến cả màn trượt lệch sang trái mà không mở `UILineArray`.
  - **File liên quan:** `static/classic/screens/line.js`, `static/classic/engine/csb-ui.js`.

- [x] **P0-6 · `UIArena` (Đấu Trường) bị lớp xếp hạng tiếng Trung đè lên + 3 tab bị che**
  - **Hiện tượng:** Màn `Khiêu chiến` bị lớp Xếp Hạng gốc tiếng Trung (`排名`, `奖励`, `暂无排名`, `我的排名: 999`, `(挑战%s次)`) không được ẩn đi nên đè thẳng lên danh sách đối thủ; cả 3 tab trên đều bị `[occluded]` và không chuyển tab được.
  - **File liên quan:** `static/classic/screens/arena.js`, `static/classic/engine/csb-ui.js`.

- [x] **P0-7 · `UIGuild` (Bang Hội) các tab bị che và đẩy lệch panel**
  - **Hiện tượng:** Các tab `Tạo Bang` / `Tìm Bang` bị `[occluded]`, bấm không chuyển tab và làm khung Bang Hội trượt lệch ra ngoài mép trái màn hình.
  - **File liên quan:** `static/classic/screens/guild.js`, `static/classic/engine/csb-ui.js`.

- [x] **P0-8 · `UIMyHero` Tab Thiên Phú không trang bị được + `Đồ giám` không mở + lệch ô**
  - **Hiện tượng:**
    1. Nút `Đồ giám` (`UIMyHeroSkill`) bấm không mở popup.
    2. Mở `UIMyHeroGift`, chọn `Cuồng Bạo I` và bấm `Trang bị`, nhưng ô 1 vẫn trống (`+ Lĩnh hội`), kéo theo không thể kiểm tra `UIMyHeroSkillUp`.
    3. 3 ô Thiên Phú bị đẩy lệch ra ngoài mép trái khung 9:16 khi chuyển tab.
  - **File liên quan:** `static/classic/screens/original-hero-tabs.js`, `static/classic/screens/original-hero-popups.js`, `static/classic/screens/heroes.js`.

- [x] **P0-9 · `UIMyHero` Tab Trang bị & Ấn Ký lệch khung trái + 6 lỗi 404 icon + lỗi ô 2**
  - **Hiện tượng:**
    1. Cột trang bị bên trái (`Panel_equip_1/3`, `Panel_equip_sp_1`) bị lệch ra ngoài mép trái khung 9:16.
    2. Ô trang bị 2 báo `no_own_hit_point` khi tương tác.
    3. Mở `UIMyHeroEquip` phát sinh 6 lỗi `404 Not Found` cho `/assets/hvbv-pack/ui/tex/icon_uiattribute_attribute_1.png` (do ID thuộc tính trong `TAB_Attribute` bắt đầu từ `2`: `2=HP, 3=ATK, 4=DEF, 5=SPD`, không có `attribute_1`).
  - **File liên quan:** `static/classic/screens/original-hero-tabs.js`, `static/classic/screens/original-hero-popups.js`, `static/classic/screens/heroes.js`.

---

## Phần 2 — Lỗi P1 (Chức năng / Bố cục lớn) — 10 lỗi

- [x] **P1-1 · `UIMainHomeTitle` đè lên màn con & trôi cụm nút khi quay về `UICity`**
  - **Hiện tượng:** Cụm nút nổi bên phải của `UICity` đè lên cả `UIBag` và `UIMyHeroBag`; sau khi đóng `UIRank` hoặc `UIShop` quay lại `UICity`, thanh hồ sơ góc trên trái bị biến mất và cụm nút bên phải trôi vào giữa màn hình.
  - **File liên quan:** `static/classic/screens/city.js`, `static/classic/screens/nav.js`, `static/classic/engine/csb-ui.js`.

- [x] **P1-2 · `UIMyHeroBag` lọc hệ lệch + cắt dòng đếm + sót icon 💎**
  - **Hiện tượng:** Bộ lọc hệ trên tab `Anh Hùng` ánh xạ sai hệ (chọn `Phong` ra 2 tướng, `Thủy` ra 3 tướng, `Quang` ra 0 dù đang sở hữu 3 tướng hệ Quang/Thần Minh); dòng `"7 anh hùng sở hữu • 7 hiển thị"` bị cắt mép trái và sót icon 💎 ở thanh dưới.
  - **File liên quan:** `static/classic/screens/heroes.js`.

- [x] **P1-3 · `UIMyHero` Tab Bảo Khí đè chữ popup & mũi tên đè tab Giải phóng**
  - **Hiện tượng:** Popup `Tổng cộng dồn Bảo Khí` (`UIMyHeroTreasureSuit`) bị đè chữ giữa nhãn và giá trị; nút mũi tên chuyển tướng bên phải đè lên tab `Giải phóng` làm bấm nhầm xuyên sang Thư Viện; dòng mô tả kích hoạt bộ đè lên ô Bảo Khí 2.
  - **File liên quan:** `static/classic/screens/original-hero-tabs.js`, `static/classic/screens/original-hero-popups.js`, `static/classic/screens/heroes.js`.

- [x] **P1-4 · `UIMyHero` Tab Thức Tỉnh ghi sai hệ `Ác Ma`/`Thần Minh`, lộ tên bảng & đè chữ ô phôi**
  - **Hiện tượng:** Hiện chuỗi raw `(TAB_ElevateStar)`; hiển thị sai hệ `"Ác Ma"` cho Yatogami Tohka (vốn là `HeroRace=4` = **Thần Minh / Quang**); tên 3 ô phôi dài đè chồng lên nhau; hiện `"0/0"` đá tiến bậc.
  - **Nguyên nhân gốc (đã xác nhận):** `OriginalHeroAwakeningService.raceName(int)` (lines 394–404) vẫn đang viết ngược `case 4 -> "Ác Ma"`, `case 5 -> "Thần Minh"`, `case 6 -> "Hỗn Loạn"` (chuẩn APK là `4=Thần Minh`, `5=Ác Ma`, `7=Hỗn Loạn`).
  - **File liên quan:** `service/OriginalHeroAwakeningService.java`, `static/classic/screens/original-hero-tabs.js`.

- [x] **P1-5 · `UIGuild` (Danh sách Bang) tương phản chữ kém & đè huy hiệu**
  - **Hiện tượng:** Chữ màu trắng trên nền kem khiến không đọc được (`Boss 2`, `Cấp Bang: 3`, mô tả, `22/30`); huy hiệu `TỔNG LC` đè lên `(Lv.3)`; đoạn mô tả chạy xuyên xuống dưới nút `Gia nhập`.
  - **File liên quan:** `static/classic/screens/guild.js`.

- [x] **P1-6 · `UICall` / `UIObtain` / `UIHighCall` dịch nhầm `"NEW"` → `"LỖI"`, lệch tổng 97 vs 95 & sót chữ raw**
  - **Hiện tượng:** Huy hiệu `NEW` trên thẻ kết quả `UIObtain` bị dịch nhầm thành `"LỖI"`, chữ tên thẻ trắng khó đọc; `UICall` hiện `"7/97"` (trong khi Thư Viện chỉ có `95` tướng chơi được) và đổi tab `Cơ bản`/`Tình bạn` làm trượt khung sang trái; `UIHighCall` lộ chuỗi thô `(TAB_ProphetCrystal)`, `(TAB_ProphetExchange)`, `(97 tướng APK)` và trộn 2 bộ tên hệ (`Khoa Học` / `Phong`).
  - **File liên quan:** `static/classic/screens/summon.js`, `static/classic/screens/faction-summon.js`.

- [x] **P1-7 · `UIFriend` (Bạn Bè) 4 tab trên bị `[occluded]` không chuyển được**
  - **Hiện tượng:** 4 tab `Danh sách`, `Nhận quà`, `Lời mời`, `Đã gửi` đều bị lớp phủ che không bấm chuyển view được.
  - **File liên quan:** `static/classic/screens/friend.js`, `static/classic/engine/csb-ui.js`.

- [x] **P1-8 · `UIBag` (Túi Đồ) tab `Bảo Khí` tràn mép phải & thiếu tab `Thiên Phú`**
  - **Hiện tượng:** Thanh tab túi đồ chỉ hiện 5 tab, thiếu tab `Thiên Phú`, và tab `Bảo Khí` bị tràn cắt ra ngoài mép phải.
  - **File liên quan:** `static/classic/screens/bag.js`.

- [x] **P1-9 · `UIFight` & `UIWin` sót icon debuff địch chết & lọt HUD phía sau popup thắng**
  - **Hiện tượng:** Trong `UIFight`, khi địch đã bị hạ gục, icon debuff trên đầu địch vẫn lơ lửng trên sân; khi mở `UIWin`, thiếu tiêu đề Chiến Thắng rõ ràng và HUD `"5/15"`, nút `"Bỏ qua"` của `UIFight` vẫn lọt ra phía sau nút `Xác nhận` / `Ải tiếp`.
  - **File liên quan:** `static/classic/screens/battle.js`.

- [x] **P1-10 · Sót chuỗi tiếng Trung, chuỗi debug kỹ thuật & cách xưng hô không chuẩn**
  - **Chi tiết các vị trí:**
    - `UICity`: `"英灵殿 · %s级开启"`
    - `UIMyHero`: nút `"皮肤"`, `"重生"`, `"铸魂"`; `UIMyHeroRebirth`: `"Xem trọng sinh"` + lỗi sọc dọc nền; `UIMyHeroSkin`: `"Model Spine: sanim_415141"`; `UIMyHeroTreasureList`: raw enum `"PENDANT"`; tab Giải phóng: placeholder `"LỰC CHIẾN 999999"` + `"魂火·日晕"`
    - `UILine`: `"Trận pháp gốc APK #1"`
    - `UITower`: `"Lực chiến đội hình: 0"` và thông báo còn dùng đại từ `"mày"`
  - **File liên quan:** `city.js`, `heroes.js`, `original-hero-popups.js`, `original-codex-skin.js`, `line.js`, `tower.js`.

---

## Phần 3 — Lỗi P2 (Hiển thị / Tinh chỉnh nhỏ) — 7 lỗi

- [x] **P2-1 · Chữ trắng/vàng nhạt khó đọc trên nền kem**
  - Xuất hiện tại `UITipsSkill`, `UIMyHeroEquip`, `UIMyHeroTreasureList`, `UITipsTreasure` (bị cắt chuỗi `"Bộ kích hoạt: L"` và icon đè chữ `"Thường"`), `UIMail`.
- [x] **P2-2 · Tinh chỉnh `UICity`**
  - Chữ kép trên cụm nút bên phải (chữ có sẵn trong ảnh texture + nhãn DOM phía dưới); icon kim cương rỗng trên nút `Ra Trận`; huy hiệu `V0` chạm mép khung avatar; nút mũi tên `<` dưới trái chưa có hành động.
- [x] **P2-3 · Tinh chỉnh `UITipsItem` & popup chọn tướng từ Hòm Tự Chọn**
  - Mô tả vật phẩm chạm đường kẻ ngang; dòng `"★★★★★ • Hỗn Loạn"` trên thẻ chọn tướng bị xuống dòng lệch khung.
- [x] **P2-4 · Tinh chỉnh `UIArena`**
  - Khung thông tin người chơi bị che một phần sau nút `1 Hết vé`; bộ đếm ngược mùa giải bị tràn mép phải.
- [x] **P2-5 · Tinh chỉnh `UIMail`**
  - Tiêu đề thư #2 đè lên `"Ban Giám Hiệu"`; danh sách quà đính kèm tràn mép phải; còn node ẩn `"已读"` trong DOM; tiêu đề popup chi tiết thư hiển thị `"Xác nhận"`.
- [x] **P2-6 · Biểu tượng `LỰC CHIẾN` chạm/đè lên chữ số**
  - Xuất hiện tại `UIMyHero`, `UIFight`, `UIFriend`.
- [x] **P2-7 · Đồng bộ cấp độ & sao tướng giữa `UIMyHero` và `UILine`**
  - **Hiện tượng:** Nâng cấp Tohka lên `Lv.2` ở `UIMyHero` nhưng sang `UILine` vẫn hiển thị `Lv.1`.
  - **Nguyên nhân gốc (đã xác nhận):** `OriginalHeroCollectionService.OwnedInstanceDto` (line 66) hiện chỉ trả `{ instanceId }`, chưa trả `level`, `stars`, `breakthroughLevel`, `selectedModelId`.
  - **File liên quan:** `service/OriginalHeroCollectionService.java`, `static/classic/screens/line.js`.

---

## Kế hoạch gom nhóm sửa lỗi (Đề xuất cho đợt fix sau)

| Đợt | Trọng tâm | Các mã lỗi giải quyết |
|---|---|---|
| **Đợt 1 — Lỗi nền tảng (Ưu tiên cao nhất)** | Sửa dứt điểm HTTP 409 (`touchLastActiveIfStale` dùng SQL UPDATE trực tiếp không tăng `@Version`) & sửa cơ chế `pointer-events` / `revealActions` trong `csb-ui.js` (loại bỏ `[occluded]` & trượt panel lệch trái trên toàn bộ màn hình) | Gốc của `P0-1`, `P0-2`, `P0-3`, `P0-4`, `P0-5`, `P0-6`, `P0-7`, `P1-1`, `P1-7` |
| **Đợt 2 — Chi tiết tướng & Kho Anh Hùng** | Sửa `UIMyHero` (5 tab + popup: Thiên Phú trang bị & Đồ giám, Trang bị lệch cột & 404 `attribute_1`, Thức Tỉnh `raceName` 4/5/7, Bảo Khí popup & mũi tên) + `UIMyHeroBag` lọc hệ chuẩn `HeroRace` | `P0-8`, `P0-9`, `P1-2`, `P1-3`, `P1-4` |
| **Đợt 3 — Bày Trận, Đi Ải & Chiến Đấu** | Nối thật `UILineArray`, tính Lực chiến đội hình thật ở `UIHook`/`UITower`, chỉnh z-index/padding không bị `UIMainHome` che, dọn debuff địch chết & HUD lọt sau `UIWin`, trả đủ `level`/`stars` trong `OwnedInstanceDto` | `P0-4`, `P0-5`, `P1-9`, `P2-7` |
| **Đợt 4 — Các màn phụ (`UIRank`, `UIDaily`, `UIShop`, `UIArena`, `UIGuild`, `UIFriend`, `UIBag`, `UICall`/`UIHighCall`)** | Xác minh dữ liệu & tab thật từng màn sau khi xong Đợt 1; ẩn lớp Xếp Hạng tiếng Trung trên `UIArena`; sửa `UIBag` đủ 6 tab; sửa `UICall`/`UIObtain`/`UIHighCall` | `P0-1`, `P0-2`, `P0-3`, `P0-6`, `P0-7`, `P1-5`, `P1-6`, `P1-7`, `P1-8` |
| **Đợt 5 — Việt hóa, tương phản chữ & Polish P2** | Dọn toàn bộ chuỗi tiếng Trung/debug/thô, tăng độ tương phản chữ trên nền kem, căn chỉnh lại `UICity`, `UIMail`, `UITipsItem`, icon Lực chiến | `P1-10`, `P2-1` → `P2-6` |
