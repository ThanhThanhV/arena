# Danh sách việc

Cột mốc: **Bản thử** là bản chơi được đầu tiên, **Ra mắt** là bản lên store. Làm xong việc nào thì sửa cột Trạng thái tại đây.

## P0 Nền móng

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P0-01 | Nhánh `hero-idle` không kế thừa lịch sử git | Bản thử | Claude | Xong |  | Chạy được, test đạt |
| P0-02 | Viết `CLAUDE.md` mới | Bản thử | Claude | Xong | P0-01 | File luật nằm trong repo |
| P0-03 | Gỡ nhân vật và tên gọi có sẵn của game, phim khác | Bản thử | Claude | Xong | P0-01 | Tìm toàn repo không còn kết quả |
| P0-04 | Đổi 5 hệ, vòng khắc chế và 4 vai trò | Bản thử | Cả hai | Xong | P0-01 | Bảng khắc hệ được duyệt |
| P0-05 | Chốt bối cảnh, tỷ lệ nhân vật, tên game | Ra mắt | Chủ dự án | Chưa làm |  | Đã kiểm tra trùng tên trên hai store |
| P0-06 | Quản lý thay đổi database bằng migration | Ra mắt | Claude | Chưa làm | P0-01 | Dựng database trống bằng một lệnh |

## P1 Luật trận

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P1-01 | Chốt luật trận | Bản thử | Chủ dự án | Xong |  | Bản luật một trang được duyệt |
| P1-02 | Lập kho cơ chế: buff, debuff, hiệu ứng, dời chỗ | Bản thử | Cả hai | Xong | P1-01 | Mỗi cơ chế có luật và ví dụ số |
| P1-03 | Chốt định dạng biên bản trận | Bản thử | Cả hai | Xong | P1-01 | Có biên bản mẫu cho cả BE và FE |
| P1-04 | Viết bộ tính trận, không phụ thuộc database | Bản thử | Claude | Xong | P1-02, P1-03 | Cùng đội, seed, phiên bản luật cho cùng kết quả |
| P1-05 | Tướng và chiêu đọc từ file cấu hình | Bản thử | Claude | Xong | P1-04 | Thêm tướng mới không phải sửa code |
| P1-06 | Combo giữa các hệ | Bản thử | Claude | Xong | P1-04 | Có test cho từng cặp combo |
| P1-07 | Thiết kế tướng cho bản thử | Bản thử | Chủ dự án | Tạm: 10 tướng mẫu, chờ tướng thật | P1-02 | Đủ vai trò, bộ chiêu tự ghép |
| P1-08 | Công cụ mô phỏng hàng nghìn trận | Bản thử | Claude | Xong | P1-05 | Xuất tỷ lệ thắng theo tướng và đội |
| P1-09 | Cân bằng tướng đầu tiên | Bản thử | Cả hai | Xong cho 10 tướng mẫu | P1-07, P1-08 | Không đội nào thắng áp đảo mọi đội khác |

## P2 Phần vẽ trận

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P2-01 | Dựng khung Svelte, TypeScript, PixiJS | Bản thử | Claude | Xong; chưa thử trên điện thoại thật | P0-01 | Mở được trên trình duyệt điện thoại |
| P2-02 | Khung nhân vật dùng chung cho sheet và Spine | Bản thử | Claude | Xong | P2-01 | Đổi loại nhân vật chỉ bằng cấu hình |
| P2-03 | Khối chuẩn bị: nạp, giải nén, đưa ảnh lên GPU | Bản thử | Claude | Một phần: chưa đưa ảnh lên GPU trước | P1-03, P2-01 | Trong trận không nạp thêm file |
| P2-04 | Khối đạo diễn với một đồng hồ chung | Bản thử | Claude | Xong | P1-03, P2-02 | x2, tạm dừng, bỏ qua đều đúng kết quả |
| P2-05 | Kho hiệu ứng: hạt, vòng phép, nổ, rung, lóe sáng | Bản thử | Claude | Một phần: chưa ghép chiêu bằng cấu hình | P2-01 | Một chiêu ghép được từ cấu hình |
| P2-06 | Màn trận: thanh máu, số sát thương, kết quả | Bản thử | Claude | Xong | P2-04 | Diễn trọn một biên bản mẫu |
| P2-07 | Ba mức đồ họa và ô đo FPS | Bản thử | Claude | Chưa làm | P2-06 | Ghi lại khung hình chậm nhất |
| P2-08 | Đo trận nặng nhất trên điện thoại thật | Bản thử | Cả hai | Chưa làm | P2-03, P2-05, P2-07 | 60 FPS, không khựng quá 50 ms, RAM không tăng sau 10 trận |
| P2-09 | Quyết định giữ PixiJS hay đổi sang Godot | Bản thử | Chủ dự án | Chưa làm | P2-08 | Có số đo kèm quyết định |

## P3 Vòng chơi chính

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P3-01 | Bộ 10-12 khối giao diện dùng chung | Bản thử | Claude | Chưa làm | P2-01 | Có trang xem thử mọi khối |
| P3-02 | Khung 5 tab và thanh tài nguyên | Bản thử | Claude | Chưa làm | P3-01 | Vừa màn hình nhỏ và dài |
| P3-03 | Đăng nhập, chơi khách, nhớ thiết bị | Ra mắt | Claude | Chưa làm | P0-01 | Chuyển khách thành tài khoản không mất dữ liệu |
| P3-04 | Ải và chương: 10 ải cho bản thử, 50 ải khi ra mắt | Bản thử | Cả hai | Chưa làm | P1-05 | Qua được hết mà không cần nạp |
| P3-05 | Treo máy: thưởng theo thời gian và ải cao nhất | Bản thử | Claude | Chưa làm | P3-04 | Server tính, có giới hạn giờ |
| P3-06 | Trang chính: đội tự đánh, rương thưởng, mục tiêu kế | Bản thử | Claude | Chưa làm | P2-06, P3-05 | Mở game là thấy việc cần làm |
| P3-07 | Đội hình: xếp, lưu, hiện combo đang có | Bản thử | Claude | Một phần: chạm để xếp; chưa kéo thả, chưa lưu, chưa hiện combo | P1-06, P3-01 | Kéo thả được trên điện thoại |
| P3-08 | Danh sách và chi tiết tướng | Bản thử | Claude | Chưa làm | P3-01 | Lọc theo hệ và vai trò |
| P3-09 | Nâng cấp và tăng sao tướng | Bản thử | Claude | Chưa làm | P3-08 | Xem trước chỉ số trước khi nâng |
| P3-10 | Vật phẩm, túi đồ và một cửa trao thưởng | Ra mắt | Claude | Chưa làm | P0-06 | Mọi thay đổi vật phẩm có nhật ký |
| P3-11 | Trang bị: một hệ duy nhất | Ra mắt | Claude | Chưa làm | P3-10 | Mặc nhanh, tháo nhanh |
| P3-12 | Triệu hồi bằng tài nguyên trong game, hiện tỷ lệ | Ra mắt | Claude | Chưa làm | P3-10 | Có bảo hiểm, tỷ lệ hiển thị đúng thực tế |
| P3-13 | Nhiệm vụ chính và nhiệm vụ ngày | Ra mắt | Claude | Chưa làm | P3-10 | Reset đúng giờ |
| P3-14 | Phụ bản nguyên liệu: 3 loại | Ra mắt | Cả hai | Chưa làm | P3-04, P3-10 | Mỗi loại đòi một cách xếp đội khác |
| P3-15 | Tháp 100 tầng | Ra mắt | Cả hai | Chưa làm | P3-04 | Boss mỗi 10 tầng |
| P3-16 | Cửa hàng bằng tiền trong game | Ra mắt | Claude | Chưa làm | P3-10 | Giới hạn mua chạy ở server |
| P3-17 | Hộp thư và quà đền bù | Ra mắt | Claude | Chưa làm | P3-10 | Nhận một lần duy nhất |
| P3-18 | Hướng dẫn 10 phút đầu | Ra mắt | Cả hai | Chưa làm | P3-06, P3-07, P3-09 | Người lạ tự chơi được không cần giải thích |
| P3-19 | Cân bằng kinh tế 14 ngày đầu | Ra mắt | Cả hai | Chưa làm | P1-08, P3-11, P3-12, P3-14 | Mô phỏng người chơi không nạp không bị kẹt |

## P4 Online

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P4-01 | Đấu trường với đội đã lưu | Ra mắt | Claude | Chưa làm | P1-04, P3-07 | Đối thủ không cần online |
| P4-02 | Bảng xếp hạng và thưởng mùa | Ra mắt | Claude | Chưa làm | P4-01, P3-17 | Phát thưởng đúng một lần |
| P4-03 | Bạn bè và mượn tướng | Sau ra mắt | Claude | Chưa làm | P3-08 | Giới hạn lượt mượn mỗi ngày |
| P4-04 | Guild: tạo, vào, góp công | Ra mắt | Claude | Chưa làm | P3-10 | Đủ quyền trưởng, phó, thành viên |
| P4-05 | Boss guild | Ra mắt | Claude | Chưa làm | P4-04 | Cộng sát thương đúng khi nhiều người đánh cùng lúc |
| P4-06 | Chat guild kèm lọc từ, báo cáo, chặn | Sau ra mắt | Claude | Chưa làm | P4-04 | Có chỗ xử lý báo cáo |
| P4-07 | Chống gian lận: giới hạn tần suất, nhật ký giao dịch | Ra mắt | Claude | Chưa làm | P3-10 | Gửi lặp yêu cầu không nhận thưởng hai lần |
| P4-08 | Trang quản trị: khóa tài khoản, đền bù, giftcode | Ra mắt | Claude | Chưa làm | P3-17 | Mọi thao tác quản trị có nhật ký |

## P5 Nội dung, hình

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P5-01 | Quy cách ảnh, công cụ tách nền, căn chân, ghép sheet | Bản thử | Claude | Chưa làm | P2-02 | Đưa ảnh rời vào ra sheet dùng được |
| P5-02 | Ảnh thử cho 1 tướng: đứng, giơ vũ khí, đánh xong | Bản thử | Chủ dự án | Chưa làm | P5-01 | Cú đánh nhìn mượt trong trận thử |
| P5-03 | Thiết kế đủ 15 tướng | Ra mắt | Chủ dự án | Chưa làm | P1-09 | Không tướng nào bê nguyên bộ chiêu cũ |
| P5-04 | Ảnh 15 tướng: 3 dáng và chân dung | Ra mắt | Chủ dự án | Chưa làm | P5-02, P5-03 | Nhìn như cùng một họa sĩ |
| P5-05 | Icon, nền trận, khung giao diện | Ra mắt | Chủ dự án | Chưa làm | P3-01 | Không còn hình tạm |
| P5-06 | Âm thanh và nhạc có giấy phép | Ra mắt | Chủ dự án | Chưa làm | P2-05 | Mỗi chiêu lớn có tiếng riêng |
| P5-07 | Câu chữ tiếng Việt và tiếng Anh | Ra mắt | Cả hai | Chưa làm | P3-18 | Không có chữ viết cứng trong code |
| P5-08 | Hồ sơ nguồn gốc hình, âm thanh, font | Ra mắt | Chủ dự án | Chưa làm | P5-04, P5-05, P5-06 | Mỗi file có nguồn và giấy phép |
| P5-09 | Thử Spine cho 1 tướng | Sau ra mắt | Thuê ngoài | Chưa làm | P2-09 | So sánh trực tiếp với bản sheet |

## P6 Phát hành

| Mã | Việc | Mốc | Ai lo | Trạng thái | Làm sau | Xong khi |
|---|---|---|---|---|---|---|
| P6-01 | Hỏi chuyên gia về giấy phép game và bản quyền | Ra mắt | Thuê ngoài | Chưa làm | P5-03 | Có câu trả lời bằng văn bản |
| P6-02 | Mở và xác minh tài khoản Google Play | Ra mắt | Chủ dự án | Chưa làm |  | Tài khoản dùng được |
| P6-03 | Đóng gói Android bằng Capacitor | Ra mắt | Claude | Chưa làm | P2-09 | File AAB chạy từ Google Play |
| P6-04 | Server, tên miền, sao lưu, giám sát | Ra mắt | Cả hai | Chưa làm | P4-07 | Đã thử khôi phục từ bản sao lưu |
| P6-05 | Quảng cáo nhận thưởng và gói bỏ quảng cáo | Ra mắt | Claude | Chưa làm | P6-03 | Server xác minh giao dịch |
| P6-06 | Chính sách quyền riêng tư và xóa tài khoản | Ra mắt | Cả hai | Chưa làm | P3-03 | Xóa được cả trong app và trên web |
| P6-07 | Trang store: ảnh, mô tả, khai báo | Ra mắt | Chủ dự án | Chưa làm | P5-05 | Google chấp nhận hồ sơ |
| P6-08 | Test tải server | Ra mắt | Claude | Chưa làm | P6-04 | Chịu được số người dự kiến ngày đầu |
| P6-09 | Test kín: 12 người trở lên, liên tục 14 ngày | Ra mắt | Chủ dự án | Chưa làm | P6-02, P6-03, P6-07 | Được cấp quyền phát hành |
| P6-10 | Phát hành ở một nước trước | Ra mắt | Chủ dự án | Chưa làm | P6-01, P6-05, P6-08, P6-09 | Game có trên store |
| P6-11 | Đo tỷ lệ quay lại và sửa trong 4 tuần | Sau ra mắt | Cả hai | Chưa làm | P6-10 | Có quyết định mở rộng hoặc đổi hướng |
| P6-12 | Bản iPhone | Sau ra mắt | Claude | Chưa làm | P6-11 | Apple duyệt |

## Phạm vi chức năng

Đề xuất, chủ dự án chưa duyệt từng mục.

**Có khi ra mắt:** đánh ải, treo máy, đội hình, nâng cấp và tăng sao, triệu hồi bằng tài nguyên trong game, một hệ trang bị, túi đồ, nhiệm vụ, 3 phụ bản nguyên liệu, tháp 100 tầng, một cửa hàng, hộp thư, hướng dẫn 10 phút đầu, đấu trường, bảng xếp hạng, guild và boss guild.

**Để sau:** bạn bè, chat, boss chung toàn server, phái cử thám hiểm, sự kiện, xem lại trận, trang phục, giải đấu.

**Không làm:** VIP, gói quà bán sức mạnh, và mọi lớp chỉ số phụ như thú nuôi, xe, ấn, bùa, vũ khí riêng. Mọi nguồn sức mạnh đều cộng vào 8 chỉ số đã có.
