# CHARACTER SPECIFICATION — `mag_lyra` (Lyra)

> STEP 1 – Character Analysis · Người lập: Claude (Animation Director) · 2026-12-14
> Trạng thái: **ĐÃ DUYỆT — Cổng 1 (2026-12-14)**: dùng ảnh trong repo; khóa nhận diện theo sprite trận R1/R2; R4 chỉ tra màu/họa tiết; mắt xám tím; mũ + trượng bắt buộc ở mọi khung; không sửa thêm mục 4.
> Nhãn: **[XÁC NHẬN]** đọc từ code/đo trên file · **[QUAN SÁT]** nhìn trực tiếp ảnh · **[ĐỀ XUẤT]** chờ duyệt · **[TBD]** chưa biết.

## 1. Định danh

| Mục | Giá trị | Nguồn |
|---|---|---|
| Character ID | `mag_lyra` (mẫu `MAG_LYRA`) | [XÁC NHẬN] GameCatalog |
| Tên / danh hiệu | Lyra — Học Giả Ánh Sao | [XÁC NHẬN] |
| Hệ / vai trò / độ hiếm | Ma Pháp · Sát thương · 5★ (SSR) | [XÁC NHẬN] |
| Kiểu đánh trong trận | Đánh xa (`RANGED`), đòn thường `shooting_star`, tuyệt kỹ `METEOR_RAIN`, màu hiệu ứng `#e879f9` | [XÁC NHẬN] `battle/shared.js` |

## 2. Ảnh tham chiếu (người dùng chốt: dùng ảnh trong repo)

| # | File | Kích thước | Nội dung |
|---|---|---|---|
| R1 | `assets/sprites/mag_lyra_idle.png` | 1536×256, 6 khung | Idle chibi trong trận |
| R2 | `assets/sprites/mag_lyra_sheet.png` | 3072×256, 12 khung | 12 tư thế chiến đấu |
| R3 | `assets/sprites/mag_lyra.png` | 256×256 | Sprite đứng (tỷ lệ lớn hơn R1/R2) |
| R4 | `assets/heroes/mag_lyra.jpg` | 1024×1024 | Ảnh chân dung (splash) |
| R5 | `assets/avatars/mag_lyra.jpg` | 256×256 | Avatar |

## 3. ⚠️ Mâu thuẫn giữa các tham chiếu — CẦN BẠN QUYẾT ĐỊNH

Ảnh chân dung (R4) và sprite trong trận (R1–R3) là **hai thiết kế khác nhau** [QUAN SÁT]:

| Chi tiết | Sprite trong trận (R1–R3) | Ảnh chân dung (R4) |
|---|---|---|
| Tỷ lệ cơ thể | Chibi (~2,5 đầu, tính cả mũ) | Anime tỷ lệ thật (~7 đầu) |
| Mũ | **Mũ phù thủy** tím than, đai vàng, ngôi sao vàng lớn phía trước, chóp gập ra sau | **Không có mũ**; cài tóc hình trăng khuyết + sao |
| Vũ khí | **Trượng gỗ** dài khoảng 1,1–1,2× chiều cao nhân vật (đo ở khung 8 R2), đầu trăng khuyết vàng ôm quả cầu xanh ngọc, mũi nhọn vàng ở đuôi | **Không có trượng**; phép là các xoáy thiên hà tím từ tay |
| Mắt | Xám tím nhạt | Tím sáng |
| Găng tay | Không thấy rõ (tay trần) | Găng hở ngón màu tối, vòng cổ tay |
| Áo | Áo choàng tím, cổ cao, áo khoác vai ngắn, viền vàng, họa tiết sao, tay áo rộng lót hồng tím | Giống về màu/viền/họa tiết sao + chòm sao trên áo, chữ rune trên viền |

**[ĐỀ XUẤT]** Vì hoạt ảnh là sprite **trong trận**, lấy **R1 + R2 làm tham chiếu chuẩn (khóa nhận diện)**. Chỉ dùng R4 để tra màu và họa tiết trang phục, **không** lấy mũ/không-trượng/màu mắt từ R4. R3 chỉ dùng để xem chi tiết, **không** dùng làm chuẩn tỷ lệ (nhân vật trong R3 to hơn ~25% so với R1/R2).

## 4. Khóa nhận diện (theo R1/R2) — Gemini không được thay đổi

1. **Tóc**: bạc ánh tím nhạt, dài quá vai, gợn sóng, có lọn hai bên má; tóc bay nhẹ sang trái (phía sau lưng).
2. **Mặt**: mắt to kiểu chibi, mống mắt xám tím; biểu cảm mặc định bình thản, cười mỉm nhẹ; da sáng ấm.
3. **Mũ phù thủy**: tím than có chấm sao nhỏ; đai ngang màu mận có viền vàng; **ngôi sao vàng lớn 5 cánh** ở mặt trước bên trái; vành rộng viền vàng; chóp gập cong ra sau-trái.
4. **Trang phục**: áo choàng tím cổ cao; áo khoác vai ngắn viền vàng; nút/hoa văn sao vàng; tay áo rộng, có dải lụa hồng tím bay phía sau; thắt lưng nâu; váy ngắn tối màu; **ủng nâu sẫm cao đến dưới gối**.
5. **Trượng**: thân gỗ nâu thẳng có khớp vàng; **đầu trăng khuyết vàng ôm quả cầu xanh ngọc**; đuôi có mũi nhọn vàng; cầm **bằng hai tay, chéo người**, đầu trượng hướng lên-phải.
6. **Phong cách vẽ**: pixel-art chibi có khử răng cưa nhẹ ở viền (≈8% pixel viền bán trong suốt) [XÁC NHẬN đo]; ánh sáng từ trên-trái; không bóng đổ xuống đất.

### Bảng màu chính (đo trên R1 khung 0, 12 màu chiếm nhiều nhất) [XÁC NHẬN]

`#533655` `#362947` `#6f527d` `#5a4c77` (tím áo/mũ) · `#827185` `#baada5` `#e0ddc8` (tóc bạc) · `#fde4c4` `#e1bc9f` (da) · `#b28e8a` `#a6727f` `#86557b` (lót hồng tím / bóng). Vàng viền và xanh ngọc quả cầu có diện tích nhỏ, không lọt top 12.

## 5. Thông số kỹ thuật đo trên R1/R2 [XÁC NHẬN]

| Thông số | Giá trị |
|---|---|
| Ô khung | 256×256, dải ngang, PNG RGBA nền trong suốt |
| Hướng | Thân xoay 3/4, **mặt và trượng hướng sang phải** |
| Đỉnh mũ | y ≈ 60 px (ổn định cả 6 khung idle) |
| Đường chân (đế ủng) | y ≈ 248–252 px |
| Chiều cao nhân vật (mũ → đế) | ≈ 190 px |
| Bề ngang vùng có hình (gồm trượng) | x ≈ 36–217 px |
| Idle R1 | 6 khung; khung 4 là **chớp mắt** (mắt nhắm); các khung khác chỉ khác rất nhẹ |

## 6. 12 tư thế hiện có trong R2 [QUAN SÁT] (chỉ số khớp code)

| Khung | Mô tả nhìn thấy | Code dùng làm |
|---|---|---|
| 0 | Đứng cầm trượng chéo (gần như idle) | lướt tới (đầu) |
| 1 | Bước chân, trượng chéo | lướt tới |
| 2 | Vung trượng ra sau đầu | lướt tới / lấy đà |
| 3 | Ngả người, trượng hạ thấp phía trước, tóc bay | lùi về |
| 4 | Đứng thẳng, trượng gần thẳng đứng | tuyệt kỹ (riêng) |
| 5 | Hai tay giơ cao, trượng nằm ngang trên đầu, miệng mở | lấy đà |
| 6 | Trượng đâm ngang phía trước | ra đòn |
| 7 | Trượng hạ thấp chéo xuống phải | theo đà |
| 8 | Trượng dựng đứng giơ cao, người thẳng | tuyệt kỹ (riêng) |
| 9 | Cười mở miệng, trượng chéo | tuyệt kỹ (riêng) |
| 10 | Đứng lại tư thế thường | thu thế |
| 11 | Mắt nhắm nhăn mặt, người co | trúng đòn / gục |

## 7. Câu hỏi để duyệt Cổng 1

1. **Tham chiếu chuẩn**: đồng ý lấy sprite trong trận (R1/R2) làm chuẩn nhận diện, R4 chỉ để tra màu/họa tiết? [ĐỀ XUẤT: đồng ý]
2. **Màu mắt**: giữ xám tím như sprite? [ĐỀ XUẤT: giữ]
3. **Mũ và trượng** bắt buộc xuất hiện ở **mọi** khung hoạt ảnh? [ĐỀ XUẤT: bắt buộc]
4. Có chi tiết nào trong mục 4 bạn muốn sửa/bổ sung không?

Sau khi bạn duyệt, mình sang **STEP 2 – Animation Spec**. Đề xuất bắt đầu với **Idle** (giữ thông số [TBD] về số khung/FPS/kích thước để hỏi ở bước đó).
