# Phiếu làm lại: Roronoa Zoro (11515)

> Gemini: đọc `docs/tuong-moi/HUONG_DAN.md` trước. Tướng này đã có trong game nhưng **chưa đạt**. Làm **chặng 1** (phiếu thiết kế) rồi dừng chờ tao duyệt.

**Ảnh:** dùng tranh đang có `herodraw_115151.png`.
**Hệ:** Phong  **Nghề:** Chiến Binh  **Chi tiết phải giữ:** ba kiếm, một thanh cắn ở miệng; băng đầu xanh; sẹo mắt trái; vết sẹo chéo ngực; đai đỏ.

## Giữ lại
- Rig chibi `sanim_115151` (8 mảnh thân, đủ động tác, khớp nhìn ổn) và bộ tranh.

## Đang sai, phải sửa
Chạy `python art-src/tools/check_new_hero.py 11515` để thấy đủ. Ngày 2026-12-26 ra 9 lỗi, 11 chú ý:

1. Không có file `TAB_*_11515.lua` nào, dữ liệu gõ thẳng vào JSON. Mở game bằng `run-local.ps1` là `effects.json` bị sinh lại, kỹ năng 1 và chiêu cuối của Zoro đều thành đánh thường.
2. Kịch bản chiêu trùng 100% với Levi, chỉ đổi tên.
3. Mô tả Quỷ Trảm ghi "chém xuyên hàng giữa và hàng trước" nhưng script là `$7`, chỉ trúng **1** địch.
4. Chiêu cuối dùng `11513130111` của Levi, trong đó có bóng người lướt qua.
5. Rig chứa hai vệt chém tự vẽ `slash_1`, `slash_2`: bỏ.
6. Bốn icon kỹ năng là bản chép của Levi. Giọng nói và tiếng chiêu cũng của Levi.
7. `herosee_115151.png` và `heromvp_115151.png` còn sót mảng trắng cạnh lưỡi kiếm dưới bên trái, và vệt gió xanh dính vào hình tướng.
8. Chưa có `ZoroHeroTest`.

## Kỹ năng
Phần này tao chốt; chỗ nào còn `<…>` thì hỏi, không tự điền.

| | Tác dụng | Động tác | Hiệu ứng gợi ý (xem ảnh rồi đề xuất thêm) |
|---|---|---|---|
| Đánh thường | 1 địch phía trước, 100% | áp sát, một nhát | trúng: `100110111#3` tia xanh lục |
| Quỷ Trảm (KN1) | <1 địch, hay cả hai hàng trước và giữa?>, <%>; hạ gục thì truy kích 50% công | lao vào, ba kiếm chéo nhau, 3 nhịp | thi triển: `31517110111#0` vòng chém; trúng: `51509210111#3` nổ xanh lục |
| Tam Kiếm Phái (nội tại) | <công, bạo, bạo thương> | | |
| Tam Thiên Thế Giới (chiêu cuối) | <mục tiêu>, <%>, <kèm gì, mấy lượt> | hạ thấp người, xoay kiếm, lướt xuyên qua | thi triển: `31517110111#1` xoay kiếm rồi đâm xuyên; trúng: `31517110112#2` hoặc `51509210111#3` |
| Haki Vũ Trang (nội tại) | <tác dụng riêng, khác Levi> | | |

Kho không có vệt chém màu xanh lục, chỉ có xanh lam, vàng, đỏ, tím. Không tô lại màu; tao chọn trong số đang có.
