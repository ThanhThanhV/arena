# Product Backlog — Học Viện Chiến Đấu (Academy Arena)

- **Thư mục dự án:** `C:\Users\ADMIN\IdeaProjects\academy-arena`
- **Tiến độ tổng thể:** `69 / 77` backlog đã hoàn thành (Giai đoạn 0, Giai đoạn 1 - MVP, Epic 6, Epic 7, Epic 8, Epic 9 & `BL-48`)
- **Cập nhật lần cuối:** 2026-12-12
- **Quy ước:** Mỗi khi cập nhật code hoặc hoàn thành tính năng mới, cập nhật lại trạng thái `[x]` và tiến độ trong file này. *(Đã hoàn tất rà soát tổng thể Epic 1–9, nâng cấp giao diện theo chuẩn Học Viện Bá Vương và sửa dứt điểm các lỗi tồn đọng.)*

---

## Epic 1: Hạ Tầng & Dữ Liệu Nền (Đã xong)
- [x] `BL-01` Khởi tạo project Spring Boot + Thymeleaf + H2 File DB + script chạy local
- [x] `BL-01b` Kết nối runtime database sang MySQL 8.4 (`localhost:3306/academy_arena`) cho MySQL Workbench
- [x] `BL-02` Thiết kế model dữ liệu người chơi, tướng sở hữu và đội hình 5 tướng trên lưới 3×3
- [x] `BL-03` Xây dựng catalog 19 tướng (6 hệ, 4 vai trò, R/SR/SSR — đã bổ sung `DIV_TOHKA`, `DIV_GILGAMESH`, `DIV_THOR` và tướng mẫu `CHA_KAOS`)
- [x] `BL-04` Xây dựng catalog 15 ải chiến dịch (3 chương, có ải Boss)
- [x] `BL-05` Tự động khởi tạo tài khoản tân thủ (tài nguyên & 4 tướng mặc định)
- [x] `BL-06` Viết test tự động (Combat Engine + API) và xác minh chạy `localhost:8080`

## Epic 2: Sảnh Chính & Treo Máy AFK (Đã xong)
- [x] `BL-07` Màn hình Sảnh chính hiển thị thanh tài nguyên, lực chiến và ải hiện tại
- [x] `BL-08` Logic tích lũy rương AFK theo thời gian thực (tối đa 12 giờ) theo ải cao nhất
- [x] `BL-09` Chức năng Nhận Rương AFK & Tác Chiến Nhanh (+2 giờ, 3 lượt/ngày)

## Epic 3: Anh Hùng & Đội Hình (Đã xong)
- [x] `BL-10` Màn hình Kho Tướng & bộ lọc theo 5 hệ
- [x] `BL-11` Chi tiết Tướng (chỉ số, 4 kỹ năng: 2 chủ động + 2 bị động) & tính năng Nâng cấp (+1 / +5 cấp)
- [x] `BL-12` Tính năng Đột Phá bậc (mở giới hạn cấp & mở Nội Tại ở Bậc 2)
- [x] `BL-13` Tính năng Tái Sinh (Reset tướng hoàn 100% tài nguyên)
- [x] `BL-14` Màn hình xếp đội hình 5 tướng lưới 3×3 ngang (Hàng trước / giữa / sau)
- [x] `BL-15` Hệ thống 6 Trận Pháp & tự động kích hoạt Hào Quang Hệ

## Epic 4: Triệu Hồi Gacha (Đã xong)
- [x] `BL-16` Banner Chiêu Mộ x1 / x10 (dùng Vé hoặc Kim Cương)
- [x] `BL-17` Cơ chế bảo hiểm chắc chắn SSR sau 30 lượt (Pity)
- [x] `BL-18` Mỗi lượt quay nhận trực tiếp bản thể tướng thực sự (dùng làm phôi Thức Tỉnh) & bổ sung tính năng Tách bản thể Lv.1 thành Mảnh để Tăng Sao (`BL-28`)

## Epic 5: Chiến Đấu & HTML5 Canvas (Đã xong)
- [x] `BL-19` Combat Engine phía server (5v5 theo lượt chuẩn Học Viện Bá Vương: Tốc Độ, hồi chiêu theo hiệp không Nộ, 2 kỹ năng chủ động + 2 nội tại, Khắc chế 5 hệ)
- [x] `BL-20` Hệ thống hiệu ứng chiến đấu mở rộng (Choáng, Đóng Băng, Câm Lặng, Cấm Hồi, Thiêu Đốt, Chảy Máu, Trúng Độc, Khiêu Khích, Miễn Nhiễm, Khiên, Hồi máu, Thanh Tẩy, Giải Buff, Buff/Debuff Công/Thủ/Tốc/Bạo)
- [x] `BL-21` Màn hình chọn 15 ải & trao thưởng vượt ải lần đầu / đánh lại
- [x] `BL-22` Diễn hoạt trận đấu 60fps trên HTML5 Canvas (sprite 12 frame, sát thương đa hit, VFX theo tướng, HP/Khiên/Trạng thái)
- [x] `BL-23` Điều khiển trận đấu (tốc độ x1/x2/x3, Skip, Nhật ký chiến đấu, Đánh lại / Ải tiếp)
- [x] `BL-24` Cơ chế nạp ảnh rời qua `assets-manifest.json` (fallback vẽ Canvas khi chưa có ảnh)

---

## Epic 6: Trang Bị, Thần Khí & Nâng Sao Sâu (Đã xong)
- [x] `BL-25` Thiết kế dữ liệu & 4–6 ô Trang bị cho từng tướng
- [x] `BL-26` Kích hoạt hiệu ứng Bộ Trang Bị (Set 2 món / 4 món)
- [x] `BL-27` Cường hóa & ghép nâng bậc Trang bị
- [x] `BL-28` Giao diện Tăng Sao nâng cao (dùng bản sao + tướng phôi cùng hệ)
- [x] `BL-29` Tính năng Phân Rã tướng dư thành Xu đổi mảnh
- [x] `BL-30` Hệ thống Thần Khí / Bổ trợ chiến đấu (kỹ năng kích hoạt theo lượt trong Combat)

## Epic 7: PvE Mở Rộng & Kinh Tế (Đã xong)
- [x] `BL-31` Chế độ Tháp Thử Thách (leo tầng vô cực tăng dần độ khó)
- [x] `BL-32` Chế độ Tháp Hệ (giới hạn chỉ dùng tướng cùng hệ)
- [x] `BL-33` Phó bản ngày (Vàng, EXP, Mảnh tướng, Đá đột phá — giới hạn lượt/ngày)
- [x] `BL-34` Chế độ Săn Boss (tính tổng sát thương nhận mốc thưởng)
- [x] `BL-35` Màn hình Túi Đồ (quản lý vật phẩm, mảnh tướng, rương chọn)
- [x] `BL-36` Hệ thống Cửa Hàng (Shop thường, Shop Phân rã, làm mới theo ngày)

## Epic 8: PvP & Bang Hội (Đã xong — Bản Local/Bot & NPC)
- [x] `BL-37` Đấu Trường PvP (xếp đội hình Thủ/Công, khiêu chiến Bot theo Rank/Lực chiến; mở rộng ghép người chơi thật ở `BL-45`)
- [x] `BL-38` Bảng xếp hạng Đấu Trường, thưởng ngày & Shop Đấu Trường (BXH NPC + người chơi; mở rộng mùa giải đa người chơi ở `BL-45`)
- [x] `BL-39` Bang Hội cơ bản (tạo/gia nhập/rời Bang, điểm danh, cống hiến Vàng/Kim Cương tự tăng cấp)
- [x] `BL-40` Boss Bang Hội (HP lưu xuyên trận, thưởng kết liễu) & Shop Bang
- [x] `BL-41` Kỹ năng Bang Hội (nâng chỉ số vĩnh viễn theo vai trò tướng `TANK/DPS/CONTROL/SUPPORT`)

## Epic 9: Nhiệm Vụ, Phúc Lợi & Tài Khoản (Đã xong)
- [x] `BL-42` Hệ thống Nhiệm vụ ngày / Nhiệm vụ tuần / Thành tựu
- [x] `BL-43` Điểm danh 7 ngày tân thủ & tích điểm VIP cày chay
- [x] `BL-44` Hệ thống nhập Giftcode nhận quà
- [x] `BL-45` Đăng ký / Đăng nhập nhiều tài khoản (Spring Security + Session & phân tách người chơi trên BXH PvP)

## Epic 10: Tùy Biến Cơ Chế Riêng, Đồ Họa & Âm Thanh (Giai đoạn 3)
- [ ] `BL-46` Chốt & tích hợp các cơ chế chiến đấu mới khác biệt theo thiết kế riêng
- [ ] `BL-47` Chế độ đánh bán tự động / thủ công (chủ động chọn mục tiêu & bấm Tuyệt Kỹ trên Canvas)
- [x] `BL-48` Thay bộ ảnh chính thức cho 18 tướng (trừ tướng mẫu `CHA_KAOS` chưa có ảnh) (chân dung + sprite sheet 12 frame), nền sảnh Thành Chính, 3 nền sân đấu và bộ icon UI vào `static/assets/`
- [ ] `BL-49` Thêm hiệu ứng âm thanh (đánh, tung chiêu, quay gacha, thắng/thua) và nhạc nền.

## Epic 11: Bám sát bản gốc — Đợt 1: sửa cái đã có (Đã xong UI — chờ `mvn test`) (chi tiết: `docs/HVBV_GAP_ANALYSIS.md`)
- [x] `BL-50` Màu hệ theo bản gốc (Ma Pháp xanh lá, Chiến Đấu đỏ, Ác Ma tím), khắc chế +25% ST **+20% Chính xác**, buff hệ theo số người cùng hệ + Hòa Hợp (C2.3–C2.5)
- [x] `BL-51` Triệu Hồi 3 banner thật: Thường / Cao cấp / Tình bạn, lượt miễn phí mỗi ngày + đếm ngược, điểm triệu hồi 1000 đổi 1 tướng 5★ (C2.1, C3.10)
- [x] `BL-52` Popup "Lợi ích treo máy" trước khi nhận AFK; Tốc chiến 1 lần miễn phí + mua 3 lần bằng Kim Cương (C2.6, C2.9)
- [x] `BL-53` Túi & Bang Hội thành màn có thanh trên + thanh dưới (không phải popup toàn màn) (C3.5, C3.9)

## Epic 12: Bám sát bản gốc — Đợt 2: dựng lại màn lệch nặng (Đã xong UI — chờ `mvn test`)
- [x] `BL-54` Ra Trận = cảnh treo máy sống (đội đánh quái liên tục, vàng tích dần, "Bắt đầu chiến", Tốc chiến, Đội hình tiến cử), danh sách ải chuyển vào bản đồ vùng (C3.1)
- [x] `BL-55` Thanh dưới: thay "Đội Hình" bằng **Mạo Hiểm** (gom Tháp/Tháp Hệ/Phó Bản/Boss), Bày trận chuyển vào Anh Hùng — cần ảnh tab Mạo Hiểm (C3.2)
- [x] `BL-56` Cửa hàng & Tiệm dạng kệ 3 cột, tag giảm giá, giới hạn mua; Tiệm làm mới mỗi giờ (tích 5 lượt) (C3.6, C2.7, C2.8)
- [x] `BL-57` Đúc thành màn riêng (ghép lục giác 3→1, tỉ lệ thành công, Điểm đúc, Thêm nhanh) (C3.7)
- [x] `BL-58` Đấu Trường toàn màn: avatar đối thủ, Làm mới, Lịch sử, Rương Mùa Đấu, vé khiêu chiến, bỏ qua sau 10 lần (C3.8, C1.13)

## Epic 13: Bám sát bản gốc — Đợt 3: hệ thống còn thiếu
- [x] `BL-59` Tầm Bảo (vòng quay Thường/Cao cấp, thanh May mắn 1000 + rương mốc, Tiệm Tầm Bảo)
- [x] `BL-60` Triệu Hồi Hệ + Chuyển đổi + Tiệm hệ
- [x] `BL-61` Lịch Luyện (phái tướng làm nhiệm vụ theo giờ)
- [ ] `BL-62` Hệ Hỗn Loạn (hệ thứ 6, ngoài vòng khắc, buff riêng)
- [x] `BL-63` Hộp thư · Thông tin cá nhân (Đổi quà, Tôn hiệu, Cài đặt) · Thưởng online · Nhiệm vụ chính · Mở khóa theo cấp
- [ ] `BL-64` ~~Chiến Lệnh~~ ✅ · Skin tướng (✅ cơ chế demo, chờ ảnh/số liệu) · Hướng dẫn tân thủ · ~~marquee thông báo~~ ✅ · ~~nhãn 18+~~ ✅ (còn Hướng dẫn)
- [ ] `BL-65` Bạn bè (Quà bạn bè cho Triệu hồi Tình bạn), chat, liên server — cần kiến trúc nhiều người chơi thật

## Epic 14: Bám sát bản gốc — Nhóm 2: chi tiết UI/UX
- [x] `BL-66` Màn chuẩn bị trận: VS + đội địch trên sân, "Khiêu chiến" / "Ra trận nhanh", tùy chọn vào thẳng trận
- [x] `BL-67` Độ hiếm hiển thị bằng sao (3★/4★/5★) + dòng "Tư chất" trong chi tiết tướng
- [x] `BL-68` Đội hình tiến cử (Anh Hùng, Ra Trận, Triệu Hồi) + popup Hào Quang & Khắc chế (tag Kích hoạt, Tổng hiệu quả Buff)
- [x] `BL-69` Hàng icon sự kiện có đếm ngược ở Thành Chính (Triệu hồi miễn phí, Mùa Đấu, reset ngày)

## Epic 15: Nhóm 3 — Xã hội trên 1 server
- [ ] `BL-70` Bạn bè: lời mời, tìm theo tên/ID, gợi ý người chơi hoạt động, tặng/nhận Quà tình bạn → Điểm Tình Bạn (chờ kiểm tra sau khởi động lại)
- [x] `BL-71` Chat Thế giới / Bang hội (polling), lọc từ thô, chống spam, dải chat ở Thành Chính
- [ ] `BL-72` Bang hội: danh sách thành viên thật, xem thẻ người chơi khác
- [x] `BL-73` Đấu Trường đánh đội thủ của người chơi thật, người thủ bị trừ/cộng điểm

## Epic 16: Demo cơ chế chờ dữ liệu thật
- [x] `BL-74` Hệ Hỗn Loạn (hệ 6): ngoài vòng khắc chế, hào quang riêng, tướng mẫu CHA_KAOS (chưa ảnh), nút "Nhận thử" test-mode
- [x] `BL-75` Skin tướng: mua/mặc/tháo, skin mẫu bằng bộ lọc màu (chờ ảnh thật, chưa cộng chỉ số/đổi hình trong trận)
- [x] `BL-76` +3% chỉ số riêng khi đủ 5 tướng cùng hệ (bảng hệ → chỉ số tự đặt)
