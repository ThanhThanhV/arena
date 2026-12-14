# FRAME BREAKDOWN — `mag_lyra` · `idle` · 20 khung

> STEP 3 · Claude (Animation Director) · 2026-12-14
> Trạng thái: **ĐÃ DUYỆT — Cổng 3 (2026-12-14)**: bảng 20 khung + 4 keyframe; P1–P4 duyệt; P5 được phép làm dự phòng (Claude báo trước khi dùng); Gemini nộp ảnh vào `art-src/animation/mag_lyra/idle/`. Phụ thuộc: `idle_SPEC.md` (Cổng 2 đã duyệt 2026-12-14: phương án A — 20 khung, 12,5 fps, 1,6 s/vòng, không chớp mắt; ô 256×256; quả cầu chỉ sáng bên trong; tính cách + biên độ như spec).
> Nhãn: **[XÁC NHẬN]** · **[ĐỀ XUẤT]** · **[TBD]**.

## 1. Quy ước đọc bảng

- Mọi độ lệch tính **so với khung 1 (= R1 khung 0)**, đơn vị **pixel ở ô 256×256**.
- Trục: **x dương = sang phải** (phía nhân vật đang nhìn); **y âm = đi lên**.
- Cột “Thân trên”: độ dịch dọc của ngực + vai + đầu + mũ + hai tay + trượng (cùng một khối, không xoay).
- **Cổng 4 (2026-12-14) đổi hướng tóc:** cột “Ngọn tóc” = độ **xòe ra ngoài (sang trái + hơi lên)** ở ngọn tóc, theo nét Gemini đã vẽ ở K3 (giá trị lớn = xòe nhiều). Lụa và chóp mũ giữ hướng sang phải như cũ.
- Tóc / lụa / chóp mũ: độ dịch ngang ở **phần ngọn** (gốc gắn với thân, chỉ ngọn chuyển động; càng xa gốc càng lệch nhiều).
- Quả cầu: độ sáng so với khung 1.
- **Hông, chân, ủng, vạt áo dưới hông: 0 ở mọi khung.**
- Biên độ lắc quanh vị trí nghỉ: tóc ±2,5 · lụa ±3,0 · chóp mũ ±1,5 (đúng spec); vì khung 1 không nằm ở vị trí nghỉ nên giá trị so với khung 1 đi từ 0 đến khoảng 2× biên độ.
- Dung sai: ±0,5 px (vì ô 256 px chỉ thể hiện được nửa pixel bằng khử răng cưa).

## 2. Bảng khung

Chu kỳ thở sin 20 khung; tóc + chóp mũ trễ 3 khung; lụa tay áo + vạt áo khoác vai trễ 4,5 khung.

| Khung | Loại | Thân trên Δy | Ngọn tóc Δx | Lụa / vạt áo Δx | Chóp mũ Δx | Quả cầu | Ghi chú |
|---|---|---|---|---|---|---|---|
| 1 | **K1** | 0.0 | +0.0 | +0.0 | +0.0 | +0% | = R1 khung 0 (trung tính) |
| 2 | trung gian | -0.5 | +0.6 | +0.3 | +0.3 | +5% |  |
| 3 | trung gian | -0.9 | +1.2 | +0.8 | +0.8 | +9% |  |
| 4 | trung gian | -1.2 | +2.0 | +1.6 | +1.2 | +12% |  |
| 5 | trung gian | -1.4 | +2.8 | +2.5 | +1.7 | +14% |  |
| 6 | **K2** | -1.5 | +3.5 | +3.4 | +2.1 | +15% | hít vào tối đa, cầu sáng nhất |
| 7 | trung gian | -1.4 | +4.0 | +4.3 | +2.4 | +14% |  |
| 8 | trung gian | -1.2 | +4.4 | +5.1 | +2.6 | +12% |  |
| 9 | trung gian | -0.9 | +4.5 | +5.6 | +2.7 | +9% |  |
| 10 | trung gian | -0.5 | +4.4 | +5.9 | +2.6 | +5% |  |
| 11 | **K3** | 0.0 | +4.0 | +5.9 | +2.4 | +0% | trung tính, thân đang hạ |
| 12 | trung gian | +0.5 | +3.5 | +5.6 | +2.1 | -5% |  |
| 13 | trung gian | +0.9 | +2.8 | +5.1 | +1.7 | -9% |  |
| 14 | trung gian | +1.2 | +2.0 | +4.3 | +1.2 | -12% |  |
| 15 | trung gian | +1.4 | +1.3 | +3.4 | +0.8 | -14% |  |
| 16 | **K4** | +1.5 | +0.6 | +2.5 | +0.3 | -15% | thở ra tối đa, cầu dịu nhất |
| 17 | trung gian | +1.4 | +0.0 | +1.6 | +0.0 | -14% |  |
| 18 | trung gian | +1.2 | -0.4 | +0.8 | -0.2 | -12% |  |
| 19 | trung gian | +0.9 | -0.5 | +0.3 | -0.3 | -9% |  |
| 20 | trung gian | +0.5 | -0.4 | +0.0 | -0.2 | -5% | nối liền về khung 1 |

Tóm tắt keyframe:
- **K1 (khung 1)** — tư thế R1 khung 0 nguyên vẹn.
- **K2 (khung 6)** — thân trên cao nhất (−1,5 px), quả cầu sáng nhất (+15%); ngọn tóc +3,5 px, lụa +3,4 px, chóp mũ +2,1 px.
- **K3 (khung 11)** — thân trên về vị trí gốc; tóc +4,0 px, lụa +5,9 px (gần xa nhất về bên phải), chóp mũ +2,4 px.
- **K4 (khung 16)** — thân trên thấp nhất (+1,5 px), quả cầu dịu nhất (−15%); tóc +0,6 px, lụa +2,5 px, chóp mũ +0,3 px (đang trở về).

## 2b. Phân công sau Cổng 4 (Phương án 1 — đã duyệt 2026-12-14)

| Thành phần | Ai làm | Cách |
|---|---|---|
| Thở (cột “Thân trên Δy”) | **Claude** | Công cụ `art-src/animation/tools/lyra_idle_assemble.py`: dịch khối trên eo (y<728 @1024), dải chuyển tiếp 64 px dưới eo |
| Quả cầu (cột “Quả cầu”) | **Claude** | Dán quả cầu K1 gốc (tâm 747,529, r 33 @1024) rồi chỉnh độ sáng HSV |
| Vùng khóa chân-ủng | **Claude** | Dán từ K1, viền mềm 10 px (P3) |
| Tách nền + khử ám xanh, thu về 256 | **Claude** | Cùng công cụ |
| Ngọn tóc / lụa / chóp mũ | **Gemini** | Chỉ vẽ phần này, mọi thứ khác giữ như K1 |

## 3. Pha sinh ảnh (tách bước để giảm rủi ro)

| Bước | Ai | Việc | Cổng |
|---|---|---|---|
| 5 | Gemini | Sinh **K2, K3, K4** bằng cách **chỉnh sửa ảnh R1 khung 0** (K1 lấy thẳng từ R1, không sinh lại) | **Cổng 4** — bạn + Claude duyệt |
| 6 | Gemini | Sinh 16 khung trung gian, mỗi khung kèm 2 keyframe kề bên làm tham chiếu | — |
| 7 | Claude | Lắp ráp, chuẩn hóa (§4) | — |
| 8 | Claude | QA theo `idle_SPEC.md` §7 | — |

## 4. Đề xuất kỹ thuật cho sinh ảnh & lắp ráp — cần duyệt

| # | Nội dung | Lý do | Trạng thái |
|---|---|---|---|
| P1 | Gemini làm việc ở **1024×1024 (gấp 4)**, Claude thu về 256×256 khi lắp ráp | Gemini không vẽ chính xác từng pixel ở 256 px | [ĐỀ XUẤT] |
| P2 | Nền **xanh lá phẳng #00FF00**, Claude tách nền thành trong suốt | Gemini khó xuất PNG trong suốt ổn định; xanh lá xa màu tím/bạc của Lyra nhất. Lưu ý quả cầu xanh ngọc → Claude bảo vệ riêng vùng quả cầu khi tách nền | [ĐỀ XUẤT] |
| P3 | **Khóa vùng tĩnh**: Claude dán lại nguyên vùng hông-chân-ủng từ K1 cho mọi khung | Ảnh AI vẽ lại sẽ làm chi tiết “sôi”/nhấp nháy giữa các khung dù chỉ khác 1 px; vùng này theo spec phải đứng yên tuyệt đối | [ĐỀ XUẤT] |
| P4 | Căn khung theo đế ủng (y = 249) và tâm thân của K1 | Đảm bảo không trôi vị trí | [XÁC NHẬN theo spec] |
| P5 | Nếu Gemini không giữ được độ lệch 1–2 px ổn định, phương án dự phòng: Claude dựng chuyển động thở/tóc/lụa bằng biến dạng ảnh từ K1–K4 thay cho khung trung gian do Gemini vẽ | Giảm “sôi” chi tiết; vẫn dùng ảnh do Gemini vẽ | [ĐỀ XUẤT — chỉ dùng khi bạn cho phép] |

## 5. Còn thiếu trước STEP 4

- ✅ Đã chốt: Gemini lưu vào `art-src/animation/mag_lyra/idle/` (keyframes/, inbetweens/, reports/).

## 6. Câu hỏi duyệt Cổng 3

1. Đồng ý bảng 20 khung và 4 keyframe ở §2?
2. Đồng ý P1–P4 ở §4? Cho phép P5 khi cần?
3. Trả lời mục TBD ở §5.
