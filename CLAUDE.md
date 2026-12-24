# CLAUDE.md

Trả lời, tài liệu và chú thích bằng tiếng Việt. Tên class, biến và khóa cấu hình bằng tiếng Anh.

## Nguồn nội dung
- Không chép hoặc dịch code, số liệu, câu chữ, hình ảnh từ game khác, kể cả từ các nhánh cũ `v1.x`, `v2`, `v2-classic`.
- Không dùng tên hoặc tạo hình nhân vật có thật của game, phim, truyện. Cơ chế chung như phản kích, hút máu, choáng thì dùng thoải mái.
- Ảnh trong `assets/` chỉ để tạm. File mới phải ghi nguồn và giấy phép.

## Luật core
- Luật trận theo tài liệu "Thiết kế core trận đấu". Đổi luật thì sửa tài liệu trước, sửa code sau, rồi tăng `Rules.VERSION`.
- `battle-core` không phụ thuộc Spring, database, đồng hồ hệ thống hay thư viện ngoài.
- Không viết tên tướng, tên buff, tên hệ trong code Java. Chúng là dữ liệu.
- Mọi may rủi lấy từ `BattleContext`, để cùng seed luôn ra cùng biên bản.
- Mỗi buff, debuff, combo, thời điểm nội tại phải có test cùng tên; thiếu thì test tự báo hỏng.

## Luật client
- Client chỉ diễn lại biên bản, không tính luật. Máu, khiên, vị trí luôn lấy từ sự kiện.
- Mọi hoạt cảnh trong trận chạy qua `Clock`; không dùng `setTimeout`, để tạm dừng, đổi tốc độ và bỏ qua luôn đúng.
- Hình tướng nằm sau interface `HeroView`; đổi sang Spine thì chỉ sửa `HeroView.ts`.
- Mô tả chiêu sinh từ JSON của core (`lib/describe.ts`), không viết tay con số.

## Trước khi báo xong
1. `mvn -B test` không có lỗi; sửa client thì `npm run build` không có lỗi hay cảnh báo, và xem thử trên trình duyệt.
2. Có đổi số hoặc thêm tướng thì chạy `Simulation` và báo tỷ lệ thắng.
3. Bước nào chưa làm được thì nói rõ.

## Git
- Chỉ commit khi được yêu cầu, không push khi chưa được yêu cầu.
- Commit message ghi rõ sửa gì và vì sao.
