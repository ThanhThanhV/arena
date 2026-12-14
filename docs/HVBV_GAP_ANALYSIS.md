# Đối chiếu với Học Viện Bá Vương (bản gốc) — Chức năng & UI/UX

> Cập nhật: 2026-12-14 · Người viết: Claude · Nhánh: `v1.0`
>
> **Cách làm:** đặt 24 ảnh chụp game thật (bản 2022, từ bài hướng dẫn tân thủ của BlueStacks) cạnh ảnh chụp từng màn của dự án ở khung 400×700, và rà code (API, `index.html`, `js/app/*`).
> Bản gốc hiện tại có thể đã khác ảnh 2022. Mục ghi **"cần ảnh"** là chưa có nguồn — nên chụp game thật bỏ vào `docs/reference/` rồi cập nhật file này.
>
> Ba nhóm: **A. Đã đáp ứng** (chức năng có) · **B. Khớp UI/UX** (nhìn & thao tác giống bản gốc) · **C. Lệch** (khác hoặc thiếu).

## Tóm tắt

- **Khớp tốt nhất:** chi tiết tướng, Thức Tỉnh, Triệu Hồi (bố cục), lưới Anh Hùng, khung 3 phần + thanh dưới, màn VS khi đánh.
- **Lệch lớn nhất:** Ra Trận không phải cảnh treo máy; thiếu Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện, Chiến Lệnh, Hộp thư, Bạn bè; Triệu Hồi chỉ có 1 banner (tab là hình trang trí); Cửa hàng/Đúc/Túi/Đấu Trường/Bang Hội là popup hoặc danh sách thay vì màn hình riêng như bản gốc; màu & số liệu hệ phái khác.

---

## A. Đã đáp ứng (chức năng có trong dự án)

| Tính năng bản gốc | Dự án |
|---|---|
| Treo máy AFK tích tài nguyên theo thời gian, có giới hạn | Rương AFK tối đa 12h theo ải cao nhất |
| Tốc chiến (nhận ngay 120 phút AFK) | "Tác Chiến Nhanh" +2h, 3 lượt/ngày |
| Chiến dịch nhiều ải, độ khó tăng dần | 15 ải / 3 chương, có ải Boss |
| Chiến đấu tự động theo lượt, tăng tốc, bỏ qua | Có, x1/x2/x3, Bỏ qua, nhật ký |
| Đội hình 5 tướng, 6 trận hình, 4 class, 5 hệ khắc chế | 5 tướng trên lưới 3×3, 6 trận pháp, 4 vai trò, 5 hệ |
| Buff theo số tướng cùng hệ, buff đủ 5 hệ | Hào Quang Hệ (Thuần hệ, Cộng hưởng, Song hệ, Ngũ Hệ Hợp Nhất) |
| Tăng cấp (vàng + EXP), Tiến bậc cần Đá tiến bậc | Nâng cấp +1/+5, Đột phá bậc |
| Thức tỉnh (tăng sao bằng tướng nguyên liệu) | Phòng Thức Tỉnh |
| Điều trả (sa thải tướng lấy vật liệu), Trùng sinh | Điều Trả, Tái Sinh hoàn 100% |
| Trang bị, ghép trang bị cấp cao | 4–6 ô, set 2/4 món, cường hóa, ghép bậc |
| Ấn Ký, ghép & tái luyện Ấn Ký | Ấn (sigil): ghép, đúc lại |
| Thần Khí tăng sức mạnh cả đội | Thần Khí kích hoạt theo lượt |
| Triệu hồi x1 / x10 | Có, bảo hiểm SSR sau 30 lượt |
| Túi đồ | 6 tab (thêm Thiên phú, Bảo khí) |
| Cửa hàng, Tiệm làm mới | Shop thường / Linh Hồn / Quà Ưu Đãi, làm mới theo ngày |
| Đấu Trường PvP: 3 đối thủ, đội hình thủ, BXH, thưởng ngày, tiệm đấu trường | Có (đối thủ là Bot/NPC + tài khoản local) |
| Leo Tháp, Săn Boss, Phụ bản | Tháp Thử Thách, Tháp Hệ, Phó bản ngày, Săn Boss |
| Guild: tạo/vào, hoạt động guild, boss | Bang hội: điểm danh, cống hiến, Boss Bang, Kỹ năng Bang |
| Nhiệm vụ ngày, VIP, Quà 7 ngày, Giftcode | Nhiệm vụ ngày/tuần/thành tựu, VIP cày chay, 7 ngày, Giftcode |
| Sổ tay (đồ giám) tướng | Sổ Tay + thưởng mở lần đầu |
| Đội hình tiến cử | Có nút ở Triệu Hồi |

➕ Dự án có thêm (không thấy trong nguồn 2022 — cần xác nhận với game hiện tại): **Duel Disk, Bảo Khí, Thiên phú, Hình thái, Chibi**.

## B. Khớp UI/UX với bản gốc

| Màn | Điểm khớp |
|---|---|
| Khung chung | Màn dọc 3 phần; thanh trên có avatar + VIP, Lv, LỰC CHIẾN, Vàng/Kim cương có nút **+** vàng; thanh dưới 7 nút với **Ra Trận** to ở giữa; mũi tên vàng quay lại góc dưới-trái; chấm đỏ thông báo; popup "Nhấp vào chỗ trống để đóng" |
| Thành Chính | Biển hiệu nổi trên ảnh nền dẫn vào từng công trình (Tháp Vô Tận, Đấu Trường, Tiệm, Đúc, Triệu Hồi…); hàng nút tròn phía dưới |
| Anh Hùng (danh sách) | Tab Anh Hùng / Sổ Tay; hàng quả cầu lọc hệ + nút "Bày trận"; lưới 5 cột (chân dung, cấp, sao, icon hệ); ô sức chứa x/100 có nút **+** |
| Chi tiết tướng | Art tràn màn; băng tên vàng + sao ở trên; cụm nút tròn góc trên-phải; LỰC CHIẾN, nghề, Cấp x/y, pip Tiến bậc, HP/Công/Thủ/Tốc Độ; 4 kỹ năng lưới 2×2; rail dọc bên phải (Dưỡng, Trang bị, Thức tỉnh…); mũi tên ‹ › đổi tướng; nút "Tăng cấp" dưới cùng — **gần như đúng ảnh gốc** |
| Thức Tỉnh | Tab Thức Tỉnh / Điều Trả; cột chỉ số bên trái có mũi tên xanh; chibi đứng giữa; ô nguyên liệu x/y; nút xanh "Thức Tỉnh"; danh sách "Anh hùng thức tỉnh nhận được" có thanh x/6; hàng lọc hệ dưới — **gần như đúng ảnh gốc** |
| Triệu Hồi | 3 tab trên cùng; art tướng lớn giữa màn; ô "Bỏ qua"; số vé; dòng "N lần triệu hồi nhận anh hùng…"; 2 nút vàng "Triệu hồi 1 lần" / "Triệu hồi 10 lần"; "Đội hình tiến cử" bên phải — **bố cục khớp** |
| Màn đánh | Header VS: tên + LỰC CHIẾN hai phe; thanh máu trên đầu tướng |
| Đội Hình | Tướng đứng trên sân, khay chọn tướng có lọc hệ, nút "Lưu bày trận" / "Ra trận nhanh" (giống khay ở màn chuẩn bị trận bản gốc) |

## C. Lệch so với bản gốc

### C1. Thiếu hẳn (chức năng)

| # | Tính năng bản gốc | Mô tả bản gốc |
|---|---|---|
| 1 | **Tầm Bảo** | Vòng quay 8 ô, tab Thường/Cao cấp; thanh May mắn 0/1000 + rương mốc 100/300/500/700/1000; Lịch sử; Tiệm Tầm Bảo; quay 1 lần / 15 lần; làm mới miễn phí mỗi 3h |
| 2 | **Triệu Hồi Hệ** | 3 tab: Triệu hồi hệ (chọn thẻ hệ, tốn Bảo Thạch Ma Lực) · **Chuyển đổi** (Lệnh Xuyên Không đổi tướng cùng hệ) · **Tiệm hệ** (Thẻ Anh Hùng đổi tướng 5★) |
| 3 | **Lịch Luyện** | Phái tướng làm nhiệm vụ có hẹn giờ, điều kiện sao/hệ, nút "Phái nhanh" / "Phái đi" |
| 4 | **Chiến Lệnh** (battle pass) | Biểu tượng trong màn Ra Trận |
| 5 | **Nhiệm vụ chính** | Ngoài nhiệm vụ ngày |
| 6 | **Hộp thư** & **Bạn bè** | Nút tròn "Thư", "Bạn" ở sảnh; Quà bạn bè dùng cho Triệu hồi Tình bạn |
| 7 | **Thưởng online** | Nhận quà khi online đủ thời gian |
| 8 | **Skin** tướng | Nút "Skin" trong chi tiết tướng; sự kiện bán skin |
| 9 | **Hệ Hỗn Loạn** | Hệ thứ 6, ngoài vòng khắc chế, có buff riêng (5 người: HP +35%, Công +25%) |
| 10 | **Mở khóa theo cấp** | Ví dụ Phụ bản & Guild mở ở Lv15; công trình hiện "Lv40" khi còn khóa |
| 11 | **Thông tin cá nhân** | Bấm avatar: ảnh bìa, Cấp, ID, Guild, Bậc, **Đổi quà**, **Tôn hiệu**, **Cài đặt**, hiển thị 5 tướng |
| 12 | **Hướng dẫn tân thủ**, **Cài đặt**, **âm thanh/nhạc** | (âm thanh = `BL-49`) |
| 13 | **Rương Mùa Đấu**, **Lịch sử**, **Vé khiêu chiến**, **đếm ngược mùa** (Đấu Trường) | Thanh mốc 10→120 trận; 3 lượt miễn phí/ngày rồi dùng vé; "Bỏ qua chiến đấu" sau 10 lần |
| 14 | **Dòng thông báo chạy** (marquee) | "May mắn ập đến! <tên> trong Triệu Hồi đã nhận được…" + nút loa |
| 15 | **Đấu liên server**, chat | Cần server thật — có thể để giai đoạn sau |
| 16 | Nhãn **18+ / "Chơi game quá 180 phút…"** | Bắt buộc nếu phát hành tại VN |

### C2. Có nhưng sai cơ chế / số liệu

| # | Chỗ lệch | Bản gốc | Dự án |
|---|---|---|---|
| 1 | Triệu Hồi | 3 loại thật: **Thường** (1 miễn phí/ngày, +1 điểm) · **Cao cấp** (1 miễn phí/ngày, +20 điểm) · **Tình bạn** (+2 điểm); đủ **1000 điểm** đổi 1 tướng 5★; đếm ngược lượt miễn phí | Tab "Triệu hồi / Cao cấp / Thần Ma" **chỉ là hình, bấm không có tác dụng**; API chỉ `POST /api/summon?count=`; không có lượt miễn phí; bảo hiểm 30 lượt thay cho 1000 điểm |
| 2 | Độ hiếm | Theo **sao 1★–5★** (tỷ lệ Thường 5★ 0,4%; Cao cấp 5★ 10%) | Nhãn **R/SR/SSR** (SSR 8%), huy hiệu "SSR" trong chi tiết tướng |
| 3 | Màu hệ | Khoa Học xanh dương · **Ma Pháp xanh lá** · **Chiến Đấu đỏ** · **Ác Ma tím** · Thần Minh vàng | Ma Pháp **tím**, Chiến Đấu **cam**, Ác Ma **đỏ** (`Faction.java`) |
| 4 | Khắc chế | Sát thương +25%, **Chính xác +20%** | +25% ST, **+10% Bạo kích** |
| 5 | Buff hệ | Theo số người cùng hệ 2→5 (vd Ma Pháp HP +7/11/16/22%, Công +5/8/12/16%); Ác Ma/Thần Minh tính từ 1 người; **Hòa Hợp** HP +17% Công +12% và tắt buff Ác Ma/Thần Minh | Bộ hào quang riêng, Ngũ Hệ Hợp Nhất +15% Công… |
| 6 | Tốc chiến | 1 miễn phí/ngày + mua 3 lần bằng KC (+ gói đặc quyền) | 3 lượt/ngày |
| 7 | Tiệm | Làm mới **mỗi giờ**, tích tối đa 5 lượt miễn phí, "Lượt đã làm mới x/100" | Làm mới theo ngày |
| 8 | Cửa hàng | Tab **Vật phẩm / Anh Hùng / Điểm / Kỹ năng** | Tiệm / Linh Hồn / Quà Ưu Đãi / Triệu Hồi / Miễn phí |
| 9 | Nhận AFK | Bấm mở popup **"Lợi ích treo máy"** (thời gian tích lũy, tốc độ/phút, danh sách vật phẩm) rồi mới Nhận | Bấm "Nhận" là nhận luôn, chỉ có toast |
| 10 | Nội dung | 100+ tướng, rất nhiều ải theo vùng ("Vượt 90 ải tặng Mảnh Thần Khí") | 17 tướng, 15 ải |

### C3. Lệch UI/UX (theo màn hình)

| # | Màn | Bản gốc | Dự án | Mức |
|---|---|---|---|---|
| 1 | **Ra Trận** | **Cảnh treo máy sống**: đội ta đánh quái liên tục trên đồng cỏ, đống vàng tích dần + đồng hồ, nút "Bắt đầu chiến"; góc trên có Chiến Lệnh, Nhiệm vụ ngày, bản đồ vùng ("Lưu Vực Sương Mù"), Lịch Luyện; hai bên dưới: Tốc chiến, Đội hình tiến cử | Danh sách thẻ ải + tab Ải/Tháp/Tháp Hệ/Phó Bản/Boss; rương AFK nằm ở sảnh | 🔴 Cao — đây là màn chính của game idle |
| 2 | **Thanh dưới** | Thành Chính · Anh Hùng · Túi · Ra Trận · **Mạo Hiểm** · Guild · Thần Khí | … · **Đội Hình** · Bang Hội · … | 🔴 thiếu tab Mạo Hiểm (nội dung: **cần ảnh**); Bày trận ở bản gốc nằm trong Anh Hùng |
| 3 | Icon thanh dưới | Icon vẽ tay (lâu đài, chân dung tướng, cuộn giấy, la bàn, khiên…) | Icon emoji-style | 🟡 |
| 4 | **Thành Chính** | Thành phố **kéo ngang**, phong cách phố Nhật + núi tuyết; 2 hàng icon sự kiện có **đồng hồ đếm ngược**; marquee; góc dưới-trái ô "Tạo hoặc vào Guild"; nút tròn Thư · Bạn · Video · Ngày | Ảnh nền cố định (lâu đài châu Âu); 6 icon tiện ích không đếm ngược; thanh AFK ở dưới; nút tròn Hạng · Quà · Đội · Thư Viện · Ngày; thêm hàng tài nguyên phụ + nút "Khách" dưới HUD | 🟡 |
| 5 | **Túi** | Là **tab** (vẫn thấy thanh trên & thanh dưới); 4 tab Trang bị / Vật phẩm / Mảnh / Ấn Ký | **Popup toàn màn** che mất thanh trên & thanh dưới | 🟡 |
| 6 | **Cửa hàng / Tiệm** | **Kệ gỗ 3 cột**, tag giảm giá "70%", "Hạn mua mỗi ngày 0/5", dấu "Đã bán hết"; Tiệm có NPC bán hàng + đồng hồ làm mới | **Danh sách thẻ dọc** có mô tả dài + nút giá; popup toàn màn | 🔴 |
| 7 | **Đúc** | Màn riêng: lưới lục giác ghép 3→1, tỉ lệ thành công, Điểm đúc, Thêm nhanh / Ghép, chọn số lượng, Tái luyện Ấn Ký | Biển "Đúc" chỉ mở Túi ở tab Trang bị | 🔴 |
| 8 | **Đấu Trường** | **Màn toàn màn**, tab Khiêu chiến / BXH / Thưởng ngày / Thưởng xếp hạng; đối thủ có **avatar**, điểm, lực chiến, nút xanh "Khiêu chiến miễn phí"; Đội hình thủ / Lịch sử / Tiệm Đấu Trường; ô "Bỏ qua chiến đấu"; nút Làm mới; Rương Mùa Đấu | **Popup nhỏ**, tab Chiến / Thủ / Hạng / Shop; đối thủ không avatar, nút "Đấu" xanh dương | 🔴 |
| 9 | **Bang Hội** | Tab ở thanh dưới (màn riêng) | Bấm nút ở thanh dưới lại mở **popup** | 🟡 |
| 10 | Triệu Hồi | Tab 3 là **Tình bạn**; biểu tượng điểm **842/1000**; dòng đếm ngược "Miễn phí triệu hồi" | Tab 3 là "Thần Ma"; rương 0/30 (bảo hiểm) | 🟡 |
| 11 | Chi tiết tướng | Góc trên-phải: **Skin**, **Cài đặt**; rail: **Trùng sinh**, Dưỡng, Trang bị, Thức tỉnh; có dòng **Tư chất** | Chibi, Tách, Tái sinh; rail có thêm Thiên phú, Bảo khí, Kỹ năng; huy hiệu SSR | 🟡 |
| 12 | Danh sách tướng | Lọc **6 hệ**; nút "Đội hình tiến cử" góc dưới-phải | 5 hệ; nút "Thần Khí" ở vị trí đó | 🟢 nhỏ |
| 13 | Màn chuẩn bị trận | Trước khi đánh hiện **VS + đội địch trên sân** + khay chọn tướng, nút "Khiêu chiến" / "Ra trận nhanh" | Bấm "Chiến đấu" vào thẳng trận; xếp đội ở tab Đội Hình riêng | 🟡 |
| 14 | Màn đánh | Nền đồng cỏ sáng, 5v5 dày đặc | Nền lâu đài tối | 🟢 theo ảnh nền |
| 15 | Popup Khắc chế | Tab Đội hình / Khắc chế; sơ đồ tam giác màu + cặp Ác Ma/Thần Minh; dòng "Tổng hiệu quả Buff"; mỗi hào quang có tag "Kích hoạt" | Có modal Hào Quang & Khắc Hệ (màu hệ khác — xem C2.3) | 🟢 |
| 16 | Thần Khí | **cần ảnh** bản gốc | Danh sách thẻ dọc | — |

---

## Đề xuất thứ tự làm

**Đợt 1 — Sửa cho đúng những gì đã có (rẻ, tác động lớn)**
1. Màu hệ & số liệu khắc chế / buff hệ theo bản gốc (C2.3–C2.5).
2. Triệu Hồi: làm 3 banner thật (Thường / Cao cấp / Tình bạn), lượt miễn phí mỗi ngày + đếm ngược, điểm 1000 đổi tướng 5★ (C2.1, C3.10).
3. Popup "Lợi ích treo máy" trước khi nhận AFK; Tốc chiến 1 miễn phí + 3 lần KC (C2.6, C2.9).
4. Túi, Bang Hội thành màn có thanh trên + thanh dưới thay vì popup (C3.5, C3.9).

**Đợt 2 — Dựng lại các màn lệch nặng**
5. **Ra Trận = cảnh treo máy sống** (dùng lại `BattleCanvasRenderer` ở chế độ loop), đưa danh sách ải vào bản đồ vùng (C3.1).
6. Thanh dưới: thay "Đội Hình" bằng **Mạo Hiểm** (gom Tháp, Tháp Hệ, Phó Bản, Boss) và chuyển Bày trận vào Anh Hùng — cần ảnh tab Mạo Hiểm để làm đúng (C3.2).
7. Cửa hàng/Tiệm dạng kệ 3 cột + giảm giá + giới hạn mua; Tiệm làm mới theo giờ (C3.6, C2.7, C2.8).
8. Đúc thành màn riêng (ghép lục giác) (C3.7).
9. Đấu Trường toàn màn + Lịch sử + Rương Mùa + vé khiêu chiến (C3.8, C1.13).

**Đợt 3 — Thêm hệ thống còn thiếu**
10. Tầm Bảo · Triệu Hồi Hệ (+ Chuyển đổi, Tiệm hệ) · Lịch Luyện · Hệ Hỗn Loạn.
11. Hộp thư · Thông tin cá nhân (Đổi quà, Tôn hiệu, Cài đặt) · Mở khóa theo cấp · Thưởng online · Nhiệm vụ chính.
12. Chiến Lệnh · Skin · Hướng dẫn tân thủ · âm thanh (`BL-49`) · marquee · nhãn 18+.
13. Bạn bè, chat, liên server — cần kiến trúc nhiều người chơi thật, để sau cùng.

Gợi ý: đưa các mục trên vào `BACKLOG.md` thành Epic 11+ để Claude/Gemini chia việc.
