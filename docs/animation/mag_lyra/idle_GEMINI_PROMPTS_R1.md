# GEMINI PROMPT PACKAGE — REVISION R1 — `mag_lyra` · `idle` · K2, K4

> STEP 9 (Revision) · Claude (Animation Director) · 2026-12-14
> Căn cứ: `art-src/animation/mag_lyra/idle/reports/qa_K_01.md` — Cổng 4: K2 ❌, K3 ⚠️ (giữ, Claude thay quả cầu), K4 ❌; người dùng chọn **Phương án 1** + chấp nhận **tóc xòe ra ngoài**.
> **Phân công mới:** Gemini **chỉ** vẽ chuyển động phụ (ngọn tóc, dải lụa/vạt áo khoác vai, chóp mũ). Thở (dịch thân), độ sáng quả cầu, vùng chân-ủng, tách nền: **Claude làm bằng công cụ** — Gemini **không** được làm những việc này.
> K3 **không** làm lại.

## 0. Tham chiếu

| ID | File | Dùng để |
|---|---|---|
| REF-K1 | `art-src/animation/mag_lyra/reference/mag_lyra_idle_K1_ref_1024_green.png` | **Ảnh đầu vào để chỉnh** |
| REF-K3 | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K3_f11_1024.png` | **Mẫu phong cách tóc xòe + lụa bay đã được duyệt** — đính kèm làm tham chiếu thứ 2, KHÔNG dùng làm đầu vào |
| REF-GUIDE | `art-src/animation/mag_lyra/reference/mag_lyra_idle_motion_guide_1024.png` | Đọc vùng khóa |

## 1. Khối chung (dán vào mọi prompt)

```
This is an EDIT of the input image, not a redesign. Input: mag_lyra_idle_K1_ref_1024_green.png (1024x1024, flat #00FF00 background).
Second reference (style only): mag_lyra_idle_K3_f11_1024.png — shows the approved way the hair tips flare outward and the sleeve ribbons flutter.

ONLY THESE PARTS MAY CHANGE: the free ends of the long hair, the sleeve ribbons / capelet edges, and the bent hat tip.

MUST STAY EXACTLY AS IN THE INPUT (do not redraw, do not "improve"):
- The orb on the staff: same size, same shape, same colors, same highlights, same brightness. Do NOT add any ring, glow or outline to it.
- Face, eyes (grey-violet), hat body, gold star, staff, hands, torso, belt — same position, same pixels as far as possible.
- Legs, boots, lower robe hem (x 312–608, y 820–1008).
- Character position and size: boot soles on y=996, hat top on y=240. Do NOT move the body up or down.

Output: 1024x1024 PNG, flat pure #00FF00 background, no shadow, no text, no guide lines, no particles.
```

## 2. Task `AA-ANIM-mag_lyra-idle-K-02-R1` (khung 6 · K2)

| Mục | Nội dung |
|---|---|
| Task ID | `AA-ANIM-mag_lyra-idle-K-02-R1` (thay `K-02`) |
| Character / Animation | `mag_lyra` / `idle` |
| Reference images | REF-K1 (đầu vào), REF-K3 (mẫu phong cách), REF-GUIDE (đọc) |
| Objective | Chuyển động phụ ở khung 6: tóc gần xòe tối đa, lụa đang bay ra |
| Output | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K2_f06_1024_R1.png` + mục báo cáo trong `idle/reports/gemini_report_K_R1.md` |

```
SECONDARY MOTION for keyframe K2 (frame 6 of 20):
1. Hair tips: flare OUTWARD (to the left and slightly up) in the same style as the K3 reference, at about 85% of K3's flare. Roots stay attached to the head unchanged.
2. Sleeve ribbons and capelet free ends: swing to the RIGHT by about 14 px at the free tips, fading to 0 at the attachment points. Keep the ribbon SHAPE the same as the input — do not lift, fold or bend it into a new shape.
3. Hat tip (bent tip at the back-left): swing RIGHT by about 8 px at the very tip, fading to 0 at the hat band.
4. Nothing else changes.
```
**Acceptance (Claude đo):** thân/đầu/mũ dịch ≤ 1 px so với K1 · quả cầu khác K1 ≤ 5% pixel · tóc xòe theo hướng K3, mức nhỏ hơn K3 · lụa giữ hình dạng K1 · vùng khóa ≥ 90% giống (Claude sẽ dán lại) · nhận diện giữ nguyên.

## 3. Task `AA-ANIM-mag_lyra-idle-K-04-R1` (khung 16 · K4)

| Mục | Nội dung |
|---|---|
| Task ID | `AA-ANIM-mag_lyra-idle-K-04-R1` (thay `K-04`) |
| Character / Animation | `mag_lyra` / `idle` |
| Reference images | REF-K1 (đầu vào), REF-K3 (mẫu phong cách), REF-GUIDE (đọc) |
| Objective | Chuyển động phụ ở khung 16: tóc gần về nghỉ, lụa đang về |
| Output | `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K4_f16_1024_R1.png` + mục báo cáo |

```
SECONDARY MOTION for keyframe K4 (frame 16 of 20):
1. Hair tips: only a very slight outward flare (about 15% of the K3 reference) — almost back to the input.
2. Sleeve ribbons and capelet free ends: swing to the RIGHT by about 10 px at the free tips, fading to 0 at the attachment points. Same ribbon shape as the input.
3. Hat tip: unchanged.
4. Nothing else changes. Do NOT dim or recolor the orb — keep it identical to the input.
```
**Acceptance:** như K2-R1, nhưng tóc gần như K1 và lụa lệch phải rõ hơn K1.

## 4. Báo cáo

`art-src/animation/mag_lyra/idle/reports/gemini_report_K_R1.md` — cùng mẫu 7 dòng như lần trước (Task ID, Output, Generated, References used, Specs followed, Limitations, Deviations). Ghi rõ nếu quả cầu hoặc thân bị thay đổi.

## 5. Sau R1 (Claude)

Lắp ráp K2/K3/K4 bằng `lyra_idle_assemble.py` (K2: dy −6, cầu ×1,15 · K3: dy 0, cầu ×1,0 · K4: dy +6, cầu ×0,85) → bản 256 → Cổng 4 lần 2 (người dùng xem cả ảnh tĩnh và GIF thở thử K1→K2→K3→K4).
