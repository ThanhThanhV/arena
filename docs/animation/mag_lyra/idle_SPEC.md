# ANIMATION SPECIFICATION — `mag_lyra` · `idle`

> STEP 2 – Animation Design · Claude (Animation Director) · 2026-12-14
> Trạng thái: **ĐÃ DUYỆT — Cổng 2 (2026-12-14)**: phương án A (20 khung, 12,5 fps), ô 256×256, quả cầu chỉ sáng bên trong, tính cách/biên độ như §2–3. Mục 8.5 (cách nộp ảnh) vẫn TBD. Phụ thuộc: `CHARACTER_SPEC.md` (Cổng 1 đã duyệt 2026-12-14: khóa theo sprite trận R1/R2, mắt xám tím, mũ + trượng bắt buộc mọi khung).
> Nhãn: **[XÁC NHẬN]** · **[ĐỀ XUẤT]** · **[TBD]**.

## 1. Mục đích & nơi hiển thị [XÁC NHẬN từ code]

Vòng lặp đứng chờ, dùng ở: trận đấu (giữa các lượt), chi tiết tướng (chế độ Chibi), Đội Hình, Thành Chính (tướng đồng hành), Thức Tỉnh. Tất cả gọi `drawSilkyIdle()` trong `idle-animator.js`.

**Ràng buộc quan trọng từ code:** sheet idle **≥ 16 khung** được phát **nguyên khung, tuần tự, 12,5 fps**, **không** có thở / chớp mắt / ổn định chân do code thêm vào. → Mọi chuyển động (kể cả chớp mắt nếu muốn) **phải nằm sẵn trong khung**, và chân/thân **phải đứng yên tuyệt đối** giữa các khung.

## 2. Tính cách chuyển động [ĐỀ XUẤT]

Học giả điềm tĩnh, phép thuật thiên văn: nhịp chậm, mềm, “lơ lửng” nhẹ — không nhún nhảy. Phép tỏa ra từ quả cầu trên trượng, không từ tay.

## 3. Thành phần chuyển động [ĐỀ XUẤT]

| Lớp | Bộ phận | Chuyển động | Biên độ (ô 256 px) | Pha |
|---|---|---|---|---|
| Chính | Thân trên (ngực → đầu → mũ) | Thở: nâng lên rồi hạ | 1–2 px theo trục dọc | sin, chu kỳ = cả vòng lặp |
| Chính | Chân, ủng, hông | **Đứng yên** | 0 px | — |
| Chính | Tay + trượng | Theo thân trên (cùng nâng/hạ), không xoay | ≤ 1 px, xoay ≤ 1° | cùng pha thở |
| Phụ | Đuôi tóc, lọn má | Lắc nhẹ, trễ sau thở | 2–3 px ở ngọn tóc | trễ ~3 khung |
| Phụ | Dải lụa tay áo, vạt áo khoác vai | Bay nhẹ | 2–4 px ở mép | trễ ~4–5 khung |
| Phụ | Chóp mũ | Nghiêng theo quán tính | ≤ 2 px ở đầu chóp | trễ ~3 khung |
| Nhấn | Quả cầu xanh ngọc | Sáng lên rồi dịu (chỉ trong quả cầu, không tỏa hạt ra ngoài) | độ sáng ±15% | cùng pha thở |
| Nhấn | Mắt | Chớp 1 lần / vòng lặp (nếu chọn phương án có chớp mắt) | mở → khép nửa → nhắm → khép nửa → mở | xem §5 |

Đường cong: tất cả dùng **ease-in-out (dạng sin)**; không có điểm dừng gắt; khung cuối nối liền khung đầu.

## 4. Thông số kỹ thuật

| Thông số | Giá trị | Trạng thái |
|---|---|---|
| Ô khung | 256×256, dải ngang, không lề | [XÁC NHẬN] code |
| Nền | PNG RGBA trong suốt, không bóng đổ, không viền nền | [XÁC NHẬN] code |
| Hướng | Mặt + trượng hướng phải | [XÁC NHẬN] code |
| Tốc độ | 12,5 fps (cố định trong code với sheet ≥ 16 khung) | [XÁC NHẬN] code |
| Số khung | **Chọn ở §5** | [TBD → chờ duyệt] |
| Neo / vị trí | Đế ủng y = 249 ± 1 px; đỉnh mũ y ≈ 60 px ở khung 1; tâm thân trùng R1 khung 0 (sai lệch ≤ 1 px mọi khung) | [XÁC NHẬN đo R1] |
| Lặp | Vòng kín: khung N → khung 1 không giật | [ĐỀ XUẤT] |
| Khung 1 | Trùng tư thế R1 khung 0 (để chuyển từ/đến tư thế chiến đấu sheet khung 0/10 không nhảy hình) | [ĐỀ XUẤT] |
| Hiệu ứng (VFX) | Chỉ ánh sáng trong quả cầu, vẽ trong khung; không hạt/vệt ngoài thân (code vẽ VFX riêng) | [ĐỀ XUẤT] |
| Tên file | `mag_lyra_idle_<N>f.png` → `assets/sprites/`, khai báo `idleSheets.mag_lyra` trong manifest; giữ file 6 khung cũ | [XÁC NHẬN theo quy ước Tohka/Gilgamesh] |

## 5. Phương án số khung — cần bạn chọn

| Phương án | Số khung | Độ dài vòng | Chớp mắt | Nhận xét |
|---|---|---|---|---|
| **A** | 20 | 1,6 s | Không | Giống chuẩn Tohka/Gilgamesh. Không chớp mắt (code không tự thêm ở sheet ≥16 khung). |
| **B** | 32 | 2,56 s | 1 lần (khung ~24–28) | Thở chậm, tự nhiên hơn; Gemini phải sinh nhiều khung hơn → rủi ro lệch nhận diện cao hơn. |
| **C** | 20 | 1,6 s | 1 lần mỗi vòng | Chớp mắt 1,6 s/lần — **dày, trông giật** → không khuyến nghị. |

**[ĐỀ XUẤT] Phương án A** cho lượt đầu: ít khung nhất để kiểm chứng quy trình Gemini (độ ổn định nhân vật giữa các khung là rủi ro lớn nhất). Nếu đạt, có thể nâng lên B ở lượt sau.

## 6. Kế hoạch khung sơ bộ (với phương án A — chi tiết ở STEP 3)

- **4 keyframe** (Gemini sinh trước, cổng duyệt 4): K1 khung 1 (trung tính, = R1 khung 0) · K2 khung 6 (hít vào tối đa, thân cao nhất, cầu sáng nhất) · K3 khung 11 (trung tính đi xuống) · K4 khung 16 (thở ra tối đa, thân thấp nhất, tóc/lụa lệch về phía ngược) · khung 20 → nối K1.
- **16 khung trung gian** sinh sau khi keyframe được duyệt.

## 7. Tiêu chí đạt (sẽ dùng ở STEP 8)

1. Nhận diện: khớp toàn bộ mục 4 Character Spec ở **mọi** khung (mũ, sao vàng, trượng trăng khuyết + cầu xanh, ủng, màu mắt xám tím).
2. Kỹ thuật (đo bằng công cụ): kích thước file đúng N×256 × 256; nền trong suốt; đế ủng y = 249 ± 1; lệch tâm thân ≤ 1 px; không pixel lạc ngoài vùng nhân vật.
3. Chuyển động (xem GIF ở 12,5 fps): vòng lặp liền, không nhảy hình, không biến dạng mặt/tay, phần phụ trễ pha đúng.
4. Người dùng duyệt cuối.

## 8. Câu hỏi duyệt Cổng 2

1. Chọn phương án **A / B / C** (mục 5)? [ĐỀ XUẤT: A]
2. Giữ ô **256×256**? [ĐỀ XUẤT: giữ]
3. Đồng ý **ánh sáng quả cầu vẽ trong khung, không hạt ngoài thân**? [ĐỀ XUẤT: đồng ý]
4. Đồng ý tính cách chuyển động và biên độ ở mục 2–3?
5. Cách ảnh Gemini đến tay Claude: **Gemini lưu vào `art-src/animation/mag_lyra/idle/`** hay **bạn tải lên chat**? [TBD — bắt buộc trả lời trước STEP 4]
