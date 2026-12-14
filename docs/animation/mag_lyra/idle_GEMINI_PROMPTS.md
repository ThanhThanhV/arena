# GEMINI PROMPT PACKAGE — `mag_lyra` · `idle` · Keyframes K2–K4

> STEP 4 · Claude (Animation Director) · 2026-12-14
> Phụ thuộc: `CHARACTER_SPEC.md` (Cổng 1 ✅), `idle_SPEC.md` (Cổng 2 ✅), `idle_FRAME_BREAKDOWN.md` (Cổng 3 ✅ — P1–P4 duyệt, P5 dự phòng; ảnh nộp vào repo).
> Phạm vi: **chỉ 3 keyframe K2, K3, K4**. K1 = ảnh idle gốc, Claude đã chuẩn bị sẵn, Gemini **không** vẽ lại.
> Sau khi Gemini nộp → **Cổng 4**: Claude chấm trên ảnh thật + người dùng duyệt. Chưa được sinh khung trung gian.

## 0. Tài liệu tham chiếu (đã có trong repo)

| ID | File | Dùng để |
|---|---|---|
| REF-K1 | `art-src/animation/mag_lyra/reference/mag_lyra_idle_K1_ref_1024_green.png` | **Ảnh gốc để chỉnh sửa** (idle khung 0 phóng 4×, nền #00FF00) |
| REF-GUIDE | `art-src/animation/mag_lyra/reference/mag_lyra_idle_motion_guide_1024.png` | Vùng khóa (khung đỏ), eo y=728, đế ủng y=996, đỉnh mũ y=240, quả cầu (vòng tím) — **chỉ để đọc, không vẽ các đường này** |
| REF-SHEET | `src/main/resources/static/assets/sprites/mag_lyra_sheet.png` | Xem nhân vật ở góc khác — **không** lấy tư thế |
| REF-SPEC | `docs/animation/mag_lyra/CHARACTER_SPEC.md` §4 | Khóa nhận diện |

Tọa độ dưới đây tính ở **1024×1024** (gấp 4 ô game 256). Trục x dương = sang phải, y dương = đi xuống.

## 1. Khối chung dán vào MỌI prompt (identity + technical lock)

```
You are editing an existing pixel-art chibi sprite. This is an EDIT task, not a redesign.
Input image: mag_lyra_idle_K1_ref_1024_green.png (1024x1024, flat #00FF00 background).

IDENTITY LOCK — must stay exactly as in the input image:
- Silver-lavender long wavy hair, side locks framing the face.
- Large chibi eyes with grey-violet irises, calm slight smile, warm light skin.
- Dark indigo witch hat with tiny star dots, plum band with gold trim, big gold 5-point star on the front-left, wide gold-trimmed brim, tip bent back to the left.
- Purple high-collar robe, short gold-trimmed capelet, gold star ornaments, wide sleeves with pink-purple ribbon trails, brown belt, dark short skirt, dark brown boots below the knee.
- Staff: straight brown wooden shaft with gold fittings, gold crescent-moon head holding a teal/cyan orb, gold spear tip at the bottom; held diagonally with BOTH hands, head pointing up-right.
- Same pixel-art chibi rendering, same outline weight, same lighting from top-left, same palette, same size, same facing (character faces right).

TECHNICAL LOCK:
- Output 1024x1024 PNG, background flat pure #00FF00 everywhere outside the character (no gradient, no shadow, no glow on the background, no ground shadow).
- Do NOT move, resize, crop or re-center the character. Boot soles stay on y=996. Hat top stays at y=240 (except the small vertical offset specified below).
- LOCKED REGION (x 312–608, y 820–1008: legs, boots, lower robe hem below the hips): must remain pixel-identical to the input.
- No text, no guide lines, no frame, no extra objects, no particles outside the orb, no motion blur.
```

## 2. Task AA-ANIM-mag_lyra-idle-K-02 (khung 6 · K2 · hít vào tối đa)

| Mục | Nội dung |
|---|---|
| Task ID | `AA-ANIM-mag_lyra-idle-K-02` |
| Character ID | `mag_lyra` |
| Animation ID | `idle` (20 khung, 12,5 fps, lặp) |
| Reference images | REF-K1 (bắt buộc đính kèm), REF-GUIDE (đọc), REF-SHEET (tùy chọn) |
| Objective | Sửa REF-K1 thành tư thế **hít vào tối đa** (khung 6/20) |
| Visual constraints | Khối chung §1 |
| Technical constraints | Khối chung §1 |
| Output | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K2_f06_1024.png` + báo cáo (§5) |

**Frame instructions (copy kèm khối chung):**
```
POSE CHANGE for keyframe K2 (frame 6 of 20, peak inhale). Apply ONLY these changes relative to the input:
1. Upper body block = everything above the waist line y=728 (chest, shoulders, both arms and hands, head, hair roots, hat) AND the whole staff: move UP by 6 px as one rigid block. No rotation, no scaling, hands keep the same grip on the staff.
2. Hair tips (the ends of the long hair on the left side and the side locks): shift RIGHT by about 14 px at the very tips, fading to 0 px where the hair meets the head. Keep the same hair shapes and strand count.
3. Sleeve ribbons and the capelet edges: shift RIGHT by about 14 px at the free ends, fading to 0 px at the attachment points.
4. Hat tip (the bent tip at the back-left of the hat): shift RIGHT by about 8 px at the very tip, fading to 0 px at the hat band.
5. Teal orb inside the crescent: 15% brighter, slightly stronger inner highlight. The glow must stay INSIDE the orb outline.
6. Everything else unchanged. Legs, boots and lower robe hem (locked region) pixel-identical.
```
**Acceptance (Claude đo):** thân trên lên 6 ± 2 px (1024) · vùng khóa giống REF-K1 ≥ 99% pixel · đế ủng y=996 ± 4 · không mất mũ/sao/trượng/cầu · mắt xám tím · nền chỉ #00FF00.

## 3. Task AA-ANIM-mag_lyra-idle-K-03 (khung 11 · K3 · thân về gốc, lụa bay xa nhất)

| Mục | Nội dung |
|---|---|
| Task ID | `AA-ANIM-mag_lyra-idle-K-03` |
| Character ID / Animation ID | `mag_lyra` / `idle` |
| Reference images | REF-K1 (bắt buộc), REF-GUIDE (đọc); **nên đính kèm thêm K2 đã duyệt sơ bộ** nếu có |
| Objective | Sửa REF-K1: thân ở vị trí gốc, phần phụ lệch xa nhất về phải |
| Output | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K3_f11_1024.png` + báo cáo |

```
POSE CHANGE for keyframe K3 (frame 11 of 20, body back at neutral height, secondary motion at its furthest point):
1. Upper body block and staff: NO vertical offset (same position as the input).
2. Hair tips: shift RIGHT by about 16 px at the tips, fading to 0 px at the head.
3. Sleeve ribbons and capelet edges: shift RIGHT by about 24 px at the free ends, fading to 0 px at the attachment points (this is the maximum flutter of the loop).
4. Hat tip: shift RIGHT by about 10 px at the very tip, fading to 0 px at the band.
5. Orb brightness: same as the input.
6. Everything else unchanged; locked region pixel-identical.
```
**Acceptance:** thân trên lệch dọc 0 ± 2 px · ngọn lụa lệch phải rõ rệt hơn K2 · các tiêu chí chung như K2.

## 4. Task AA-ANIM-mag_lyra-idle-K-04 (khung 16 · K4 · thở ra tối đa)

| Mục | Nội dung |
|---|---|
| Task ID | `AA-ANIM-mag_lyra-idle-K-04` |
| Character ID / Animation ID | `mag_lyra` / `idle` |
| Reference images | REF-K1 (bắt buộc), REF-GUIDE (đọc) |
| Objective | Sửa REF-K1 thành tư thế **thở ra tối đa** (khung 16/20) |
| Output | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K4_f16_1024.png` + báo cáo |

```
POSE CHANGE for keyframe K4 (frame 16 of 20, full exhale):
1. Upper body block (above y=728) and staff: move DOWN by 6 px as one rigid block. No rotation, no scaling; the chest must not overlap or deform the belt — the belt and everything below y=728 stay in place.
2. Hair tips: shift RIGHT by about 2 px at the tips (almost back to rest).
3. Sleeve ribbons and capelet edges: shift RIGHT by about 10 px at the free ends, fading to 0 px at the attachment points.
4. Hat tip: essentially unchanged (≤ 1 px).
5. Orb: 15% dimmer than the input, still clearly teal; glow stays inside the orb.
6. Everything else unchanged; locked region pixel-identical.
```
**Acceptance:** thân trên xuống 6 ± 2 px · quả cầu tối hơn REF-K1 · các tiêu chí chung như K2.

## 5. Báo cáo Gemini phải nộp (theo protocol §6)

Lưu `art-src/animation/mag_lyra/idle/reports/gemini_report_K.md`, mỗi task một mục:
```
Task ID:
Output file:
Generated: (mô tả ngắn đã thay đổi gì)
References used: (file nào thật sự được đính kèm)
Specs followed: (liệt kê mục 1–6 đã làm)
Limitations: (vd. không giữ được pixel-identical ở vùng khóa, không đạt kích thước…)
Deviations: (mọi chỗ khác REF-K1 ngoài yêu cầu — kể cả nhỏ)
```
Claude sẽ chấm **trên ảnh thật**, không dựa vào báo cáo.

## 6. Ghi chú cho Claude ở STEP 8 (không gửi Gemini)

- Đo dịch thân trên bằng tương quan ảnh vùng đầu-mũ so với REF-K1; đo vùng khóa bằng so sánh pixel (sau khi thu 256, vùng này sẽ được dán lại từ K1 theo P3).
- Kiểm tra quả cầu xanh ngọc không bị tách nhầm khi khử nền #00FF00.
