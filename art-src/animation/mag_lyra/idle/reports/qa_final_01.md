# QA REPORT — FINAL CANDIDATE #01 — `mag_lyra` · `idle` · 20 khung

> STEP 6–8 · Claude (Animation Director) · 2026-12-14
> Cách làm: Phương án A (P5) — 16 khung trung gian = biến dạng optical flow (DIS) giữa 4 keyframe đã duyệt ở Cổng 4 lần 2; không vẽ mới.
> Công cụ: `art-src/animation/tools/lyra_idle_build.py` + `lyra_idle_assemble.py`.
> Sản phẩm: `idle/final_candidate/mag_lyra_idle_20f.png` · xem thử `mag_lyra_idle_20f_preview.gif` · bảng khung `qa_final_contact_20f.png`.

## 1. Kỹ thuật [XÁC NHẬN — đo trên file]

| Tiêu chí (idle_SPEC §7) | Kết quả |
|---|---|
| Kích thước | 5120×256 = 20 × 256×256, PNG RGBA ✅ |
| Nền trong suốt | ✅ không còn điểm lạc (đã lọc cụm ≤4 px mờ) |
| Đế ủng | y = 248 mọi khung ✅ (spec 249 ± 1) |
| Vùng ủng đứng yên | sai lệch so với khung 1 = **0** mọi khung ✅ (đã nới vùng khóa) |
| Thở (đỉnh mũ) | y 58 → 62, bước nguyên pixel ✅ |
| Độ nét | khung trung gian giữ 80–95% độ nét của K1 ✅ |
| Màu tóc giữa các khung | lệch độ sáng ≤ 1,1% ✅ |
| Vòng lặp khung 20 → 1 | chênh lệch tương đương các bước khác ✅ |

## 2. Thay đổi so với spec cần người dùng biết

| # | Nội dung | Lý do |
|---|---|---|
| C1 | **Thở theo bước nguyên pixel** (0 → ±1 → ±2 px ở ô 256), thay cho lệch mịn ±1,5 px | Dịch nửa pixel làm mềm nét pixel-art ~45% (đo độ nét). Bước nguyên pixel là cách làm chuẩn của sprite pixel-art |
| C2 | Quả cầu dùng quả cầu K1, chỉ đổi độ sáng ±15% | Theo Phương án 1 |
| C3 | S1, S2 như Cổng 4 lần 2 | Đã duyệt |

## 3. Quan sát bằng mắt (GIF 12,5 fps, bảng khung)

- Nhận diện giữ ở cả 20 khung: mũ + sao vàng, trượng trăng khuyết + cầu xanh ngọc, mắt xám tím, áo, ủng ✅.
- Tóc xòe – thu và lụa phải đung đưa liền mạch, không thấy bóng đôi (ghosting) ở cỡ 256 ✅.
- Điểm cần bạn để ý khi xem: bước khung 1 ↔ 2 và 20 ↔ 1 chênh nhiều nhất (K1 là sprite gốc, nét pixel cứng hơn ảnh Gemini một chút) — mình đánh giá **không thấy giật** ở 12,5 fps.

## 4. Chưa kiểm (sẽ làm ở STEP 10 sau Cổng 5)

- Hiển thị thật trong game (trận đấu, chi tiết tướng, Đội Hình, Thành Chính).
- Chuyển tiếp idle ↔ tư thế chiến đấu (sheet khung 0/10).

## 5. Kết luận đề xuất

**ĐẠT kỹ thuật + chuyển động** → trình **Cổng 5 (duyệt gói cuối)**.
