# QA REPORT #02 — `mag_lyra` · `idle` · Keyframes (Cổng 4 lần 2)

> STEP 8 · Claude (Animation Director) · 2026-12-14
> Chấm trên ảnh thật: `K2_f06_1024_R1.png`, `K3_f11_1024.png` (giữ từ lần 1), `K4_f16_1024_R1.png`, đối chiếu `gemini_report_K_R1.md`.
> Ảnh: `qa_keyframes_K_02_raw.png` (ảnh Gemini) · `qa_keyframes_K_02_assembled.png` (sau công cụ, 256) · `lyra_idle_preview_keyframes.gif` + `lyra_idle_preview_strip_20f.png` (xem thử 20 khung).

## 1. Đo trên ảnh Gemini (trước lắp ráp) [XÁC NHẬN]

| Tiêu chí (R1) | K2-R1 | K4-R1 |
|---|---|---|
| Thân / đầu / mặt không bị dịch (tương quan pha) | ✅ 0,0 px | ✅ 0,0 px |
| Vùng khóa ≤10 mức (Claude dán lại sau) | 91,6% ✅ | 91,7% ✅ |
| Quả cầu không bị vẽ lại | ⚠️ bị làm mượt hoa văn (Gemini tự báo) — **đã thay bằng quả cầu K1** | ⚠️ như K2 — **đã thay** |
| Tóc xòe theo hướng K3 | ✅ mức ~80% K3 | ⚠️ mức ~40% K3 (yêu cầu ~15%) |
| Lụa phải | ✅ +13 px, giữ hình dạng K1 (sửa được D6) | ✅ +13 px |
| Lụa trái / chóp mũ | ⚠️ trôi sang **trái** −4 / −8 px (theo hướng gió của tóc) thay vì sang phải | ⚠️ lụa trái +4 px; chóp mũ −4 px |
| Nhận diện | ✅ | ✅ |

## 2. Sau lắp ráp bằng `lyra_idle_assemble.py` [XÁC NHẬN]

| Kiểm tra | Kết quả |
|---|---|
| Đỉnh mũ qua 20 khung xem thử | y = 59–62 (thở ±1,5 px đúng spec) ✅ |
| Quả cầu | đúng thiết kế K1, sáng/dịu theo bảng ✅ |
| Nền | trong suốt, không viền xanh nhìn thấy ở cỡ 256 ✅ |
| Ủng đứng yên | ⚠️ sai lệch tối đa 0,24 (≈60/255) ở **mép vùng khóa** do viền ghép mềm nằm trong vùng ủng → **sửa ở STEP 7**: nới vùng khóa ra ngoài 12 px để viền mềm nằm ngoài ủng |

## 3. Nhận định chuyển động (xem GIF xem thử)

- Thở, quả cầu, tóc xòe – thu, lụa phải đung đưa đọc rõ và liền mạch ở 12,5 fps.
- Lụa trái + chóp mũ đi theo **hướng gió của tóc** (sang trái) ở K2/K4: biên độ 1–2 px ở cỡ 256, nhìn tự nhiên, không giật.
- GIF xem thử dùng **trộn mờ giữa keyframe** chỉ để xem nhịp — khung trung gian thật sẽ làm ở STEP 6.

## 4. Kết luận đề xuất Cổng 4 lần 2

- **K1 ✅ · K2-R1 ✅ · K3 ✅ · K4-R1 ✅** — đạt **sau lắp ráp** (quả cầu K1 + vùng khóa + thở do công cụ).
- Chấp nhận 2 sai lệch nhỏ, cập nhật Frame Breakdown cho khớp:
  - **S1**: lụa trái + chóp mũ đi theo hướng tóc (xòe trái) thay vì sang phải.
  - **S2**: K4 tóc còn xòe ~40% (thay ~15%).

## 5. STEP 6 — khung trung gian: cần chọn cách làm

| Phương án | Cách | Ưu / nhược |
|---|---|---|
| **A [ĐỀ XUẤT]** | **P5**: Claude dựng 16 khung trung gian bằng **biến dạng theo luồng chuyển động (optical flow)** giữa các keyframe đã duyệt — không vẽ mới, chỉ uốn ảnh Gemini | Chính xác biên độ, không “sôi” chi tiết, nhanh. Nhược: nếu hai keyframe khác hình quá nhiều thì vùng đó có thể mờ → Claude báo, Gemini vẽ lại riêng khung đó |
| B | Gemini vẽ 16 khung trung gian (mặc định của protocol) | Đúng phân vai, nhưng qua 2 lượt Gemini đã cho thấy **không điều khiển được biên độ nhỏ** và **tự vẽ lại chi tiết** → rủi ro nhấp nháy cao, nhiều vòng sửa |
