# QA REPORT #01 — `mag_lyra` · `idle` · Keyframes K2–K4

> STEP 8 (chấm keyframe) · Claude (Animation Director) · 2026-12-14
> Chấm trên **ảnh thật** trong `idle/keyframes/` (đo bằng OpenCV/Pillow), đối chiếu báo cáo Gemini `gemini_report_K.md`.
> Ảnh so sánh: `qa_keyframes_K_01.png` (hàng trên: ảnh; hàng dưới: bản đồ khác biệt so với K1, càng sáng càng khác).

## 1. Kết quả đo [XÁC NHẬN]

| Tiêu chí | Yêu cầu | K2 (f06) | K3 (f11) | K4 (f16) |
|---|---|---|---|---|
| Kích thước | 1024×1024 | ✅ | ✅ | ✅ |
| Dịch thân trên (đầu + mũ, tương quan pha) | −6 / 0 / +6 px ±2 | ❌ **0,0** | ✅ 0,0 | ❌ **0,0** |
| Đế ủng / đỉnh mũ | y 996 / 240 | ✅ 995 / 240 | ✅ | ✅ |
| Vùng khóa giống K1 (≤10 mức) | ≥ 99% | ❌ 84,4% | ❌ 83,3% | ❌ 91,6% |
| Quả cầu (độ sáng TB so K1) | +15% / 0% / −15% | ❌ −2% (nhưng **đổi thiết kế**) | ⚠️ +1% (nhưng **bạc màu, trắng ngà**) | ⚠️ −9% |
| Nền #00FF00 | phẳng | ⚠️ lệch tối đa 79 mức ở mép (nhiễu JPEG) | ⚠️ như K2 | ⚠️ như K2 |
| Nhận diện (mũ, sao, trượng, mắt, áo, ủng) | giữ nguyên | ✅ | ✅ | ✅ |

## 2. Lỗi phát hiện (nhìn trực tiếp ảnh)

| Mã | Khung | Lỗi | Mức |
|---|---|---|---|
| D1 | K2, K4 | **Không có chuyển động thở**: thân trên không dịch chuyển (Gemini cũng xác nhận). Đây là chuyển động chính của idle. | Nghiêm trọng |
| D2 | K2 | **Quả cầu bị vẽ lại khác thiết kế**: to hơn, có vòng viền xanh sáng bên ngoài, hoa văn trong khác K1. | Trung bình (vi phạm khóa nhận diện) |
| D3 | K3 | Quả cầu bạc màu thành trắng ngà, mất sắc xanh ngọc. | Trung bình |
| D4 | K4 | Quả cầu tối hơn nhưng hoa văn trong bị đổi. | Nhẹ |
| D5 | K2, K3 | **Tóc bay ngược hướng spec**: ngọn tóc xòe ra trái/lên trên (như gió thổi), spec yêu cầu dịch sang phải. Bản thân nét vẽ tóc đẹp, liền mạch. | Cần quyết định (§4) |
| D6 | K2 | Dải lụa trái bị nâng lên và gập khúc (đổi hình), không chỉ dịch ngang. | Nhẹ |
| D7 | K3 | Lụa vạt dưới dịch phải +11 px (yêu cầu +24); chóp mũ không đổi (yêu cầu +10). | Nhẹ |
| D8 | K4 | Tóc / lụa gần như không đổi (yêu cầu +2 / +10). | Nhẹ |
| D9 | cả 3 | Ảnh xuất qua JPEG → nhiễu nền, viền nhân vật nhiễm xanh, vùng khóa “sôi” nhẹ. Công cụ của Gemini chỉ xuất JPEG. | Xử lý được ở lắp ráp |

## 3. Kết luận Cổng 4 (đề xuất)

- **K2: KHÔNG ĐẠT** (D1, D2).
- **K3: ĐẠT CÓ ĐIỀU KIỆN** — dùng được phần tóc/lụa nếu chấp nhận hướng bay ở D5; quả cầu phải thay bằng quả cầu K1.
- **K4: KHÔNG ĐẠT** (D1, D8).
- Nhận định chung: Gemini **giữ nhận diện rất tốt** và vẽ chuyển động phụ (tóc, lụa) **tự nhiên**, nhưng **không thực hiện được dịch chuyển chính xác vài pixel** và **tự ý vẽ lại quả cầu**. Đúng như giới hạn Gemini tự báo cáo.

## 4. Phương án sửa — cần người dùng chọn

### Phương án 1 — Chia việc lại theo thế mạnh [ĐỀ XUẤT]
| Việc | Ai | Ghi chú |
|---|---|---|
| Thở (thân trên ±6 px @1024 = ±1,5 px @256) | **Claude, công cụ** — dịch chính xác khối trên eo, vá mép eo | Dùng quyền P5 đã duyệt |
| Độ sáng quả cầu ±15% | **Claude, công cụ** — giữ nguyên hình quả cầu K1, chỉ chỉnh độ sáng | Sửa D2–D4 |
| Vùng chân-ủng | **Claude** dán từ K1 (P3) | Sửa vùng khóa |
| Tóc / lụa / chóp mũ | **Gemini** — chỉ vẽ chuyển động phụ | Thế mạnh của Gemini |
| Nền, viền xanh | **Claude** tách nền + khử ám xanh | Sửa D9 |

Kèm theo: **chấp nhận hướng tóc xòe ra ngoài như Gemini vẽ** (đổi dấu cột “Ngọn tóc” trong Frame Breakdown: tóc xòe ra trái/lên rồi về) — vì nét vẽ tự nhiên và nhất quán giữa K2–K3. Lụa và chóp mũ giữ hướng như spec.
→ Gemini làm lại: K2 và K4 chỉ phần tóc/lụa/chóp mũ (nhận ảnh đầu vào K1 gốc, **giữ nguyên quả cầu và thân**); K3 giữ, chỉ thay quả cầu.

### Phương án 2 — Giữ nguyên phân công, Gemini làm lại cả 3
Claude tạo ảnh đầu vào đã dịch sẵn ±6 px cho K2/K4, Gemini chỉ vá mép eo + vẽ chuyển động phụ + đổi độ sáng quả cầu. Rủi ro: quả cầu tiếp tục bị vẽ lại, vùng khóa tiếp tục “sôi”.

## 5. Câu hỏi Cổng 4

1. Đồng ý kết luận K2 ❌ / K3 ⚠️ / K4 ❌?
2. Chọn **Phương án 1** hay **2**? [ĐỀ XUẤT: 1]
3. Chấp nhận **tóc xòe ra ngoài** (D5) thay cho hướng trong spec? [ĐỀ XUẤT: chấp nhận]
