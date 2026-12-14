# Academy Arena — STEP 0: Production Setup (Animation)

> Thuộc `docs/animation/ANIMATION_PROTOCOL.md`. Người lập: Claude (Animation Director), 2026-12-14.
> Trạng thái: **NHÁP — chờ người dùng trả lời các mục TBD (§6)**. Chưa qua cổng duyệt nào.

## 1. Vai trò & kênh trao đổi

| Vai trò | Ai | Nơi làm việc |
|---|---|---|
| Animation Director / QC | Claude | Viết spec + prompt Gemini vào `docs/animation/<hero>/`, chấm ảnh thật đã sinh |
| Sprite Artist | Gemini | Sinh ảnh theo prompt package, nộp vào `art-src/animation/<hero>/<anim>/` + báo cáo |
| Game Designer / duyệt cuối | Người dùng | Cấp ảnh gốc, duyệt 5 cổng (§5 protocol) |

Nhật ký chung vẫn ở `docs/AI_WORKLOG.md` (quy tắc trong `AGENTS.md`).

## 2. Tài sản tham chiếu hiện có (đã kiểm tra trong repo)

17 tướng, mỗi tướng có đủ bộ sau (khóa trong `static/assets/assets-manifest.json`):

| Loại | Đường dẫn | Kích thước thật | Định dạng |
|---|---|---|---|
| Ảnh chân dung (splash) | `assets/heroes/<key>.jpg` | 1024×1024 | JPG |
| Avatar | `assets/avatars/<key>.jpg` | 256×256 | JPG |
| Sprite đứng (1 khung) | `assets/sprites/<key>.png` | 256×256 | PNG RGBA (nền trong suốt) |
| Idle 6 khung | `assets/sprites/<key>_idle.png` | 1536×256 (6 × 256) | PNG RGBA, dải ngang |
| Sheet tư thế 12 khung | `assets/sprites/<key>_sheet.png` | 3072×256 (12 × 256) | PNG RGBA, dải ngang |

Riêng **Gilgamesh** và **Tohka** có thêm bộ “chuyển động mượt”: `_idle_20f` (20 khung), `_basic_8f` (8), `_kn1_24f` (24), `_kn3_24f/_32f/_36f` (24–36), cut-in tuyệt kỹ `assets/vfx/<key>_kn3_cutin.png`.

`<key>` = mã tướng viết thường: `sci_kael`, `mag_lyra`, `div_tohka`… Tướng mẫu Hỗn Loạn `cha_kaos` **chưa có ảnh nào**.

## 3. Ràng buộc kỹ thuật đã xác nhận từ code (không phải giả định)

- **Ô khung vuông 256×256**, xếp **1 hàng ngang**; số khung = chiều rộng ÷ chiều cao (`idle-animator.js`, `battle-canvas.js`). → Mọi sheet mới phải giữ ô vuông, không chừa lề giữa các ô.
- **Nền trong suốt bắt buộc**: neo (pivot) và chiều cao thân được tính tự động từ vùng alpha của khung (`minX/maxX/minY/maxY/coreCx/bodyH`). Viền mờ, bóng đổ, hay nền màu sẽ làm lệch neo.
- **Hướng nhìn**: vẽ tướng **quay sang phải**; phe địch được lật ngang bằng `scale(-1, 1)` khi vẽ.
- **Idle**: sheet ≥ 16 khung phát tuần tự **12,5 fps**; sheet 6 khung được nội suy + thở/chớp mắt bằng code (chớp mắt dựa trên vị trí mắt ước lượng ~16–44% chiều cao thân tính từ đỉnh đầu).
- **Sheet 12 tư thế** — chỉ số khung được code gọi (suy ra từ `battle/timeline.js`, `battle/ultimate.js`):

  | Khung | Dùng ở đâu | Ý nghĩa suy ra |
  |---|---|---|
  | 0–2 | lao lên đánh thường (MOVE → ATTACK) | chạy/lướt tới |
  | 3 | lùi về sau đòn | lùi / bật nhảy về |
  | 4, 8, 9 | `ultimate.js` (vd. Kael “quỳ nạp đạn” = 8) | tư thế tuyệt kỹ riêng từng tướng |
  | 5 | ATTACK bắt đầu | vung / lấy đà |
  | 6 | đòn chính | ra đòn |
  | 7 | sau đòn | theo đà (follow-through) |
  | 10 | tiếp đất / thu thế | hồi tư thế |
  | 11 | trúng đòn / gục | hurt / death |

  → Thứ tự này đang được code dùng; **không đổi chỉ số khung** nếu không sửa code cùng lúc.
- Bộ “mượt” của Gilgamesh/Tohka dùng **keyframe track trong `battle/shared.js` (`SMOOTH_ACTION_TRACKS`)**, tham chiếu các tư thế ở trên.

## 4. Cấu trúc thư mục đề xuất

```
art-src/animation/<key>/                  ← nguồn làm việc (KHÔNG được game nạp)
    reference/                            ← ảnh gốc người dùng cấp (khóa, không sửa)
    <anim>/keyframes/  <key>_<anim>_k01.png …
    <anim>/inbetweens/ <key>_<anim>_f001.png …
    <anim>/reports/    gemini_report_<n>.md, qa_<n>.md
docs/animation/
    ANIMATION_PROTOCOL.md                 ← protocol tổng (bản lưu)
    STEP0_PRODUCTION_SETUP.md             ← file này
    <key>/CHARACTER_SPEC.md               ← STEP 1 (cổng duyệt)
    <key>/<anim>_SPEC.md                  ← STEP 2–3 (cổng duyệt)
    <key>/<anim>_GEMINI_PROMPTS.md        ← STEP 4
src/main/resources/static/assets/sprites/ ← CHỈ file đã duyệt cuối (STEP 10)
```

**Tên file giao game (giữ quy ước hiện có):** `<key>_<anim>_<N>f.png` (vd. `mag_lyra_kn1_24f.png`), dải ngang 256×256/khung, PNG RGBA. Khai báo trong `assets-manifest.json` kèm `?v=` mới.

## 5. Công cụ lắp ráp & kiểm tra (Claude chạy được)

- Cắt/căn/chuẩn hóa khung, ghép dải, kiểm tra kênh alpha, đo lệch neo giữa các khung (Python + Pillow/OpenCV trong workspace).
- Xuất ảnh xem trước (contact sheet, GIF) để người dùng duyệt.
- Kiểm tra trong game bằng trình duyệt nội bộ (`localhost:8080`, màn chi tiết tướng / trận đấu).

## 6. Mục TBD — cần người dùng quyết định trước STEP 1

| # | Câu hỏi | Ghi chú |
|---|---|---|
| T1 | Tướng nào làm trước? | Đề xuất 1 tướng đã có đủ ảnh để thử quy trình |
| T2 | Hoạt ảnh nào làm trước? (idle / đánh thường / kỹ năng 1 / tuyệt kỹ / trúng đòn / chết / chạy) | |
| T3 | Ảnh tham chiếu gốc: dùng ảnh đang có trong repo, hay bạn cấp ảnh gốc khác? | Protocol yêu cầu người dùng cấp |
| T4 | Số khung & FPS mục tiêu cho hoạt ảnh mới | Hiện có: idle 6 hoặc 20 khung @12,5 fps; đánh thường 8; KN1 24; KN3 24–36 |
| T5 | Giữ ô 256×256 hay tăng độ phân giải (vd. 512×512)? | Tăng thì code vẽ vẫn tự co, nhưng file nặng gấp 4 |
| T6 | Giữ tỷ lệ/khung hình như sprite hiện tại (toàn thân, cùng cỡ) hay vẽ lại kiểu mới? | Ảnh hưởng tới căn neo giữa các tướng |
| T7 | Gemini nộp ảnh bằng cách nào? (lưu vào thư mục repo / bạn tải lên chat cho Claude) | Claude phải chấm ảnh thật |
| T8 | Hiệu ứng (VFX) vẽ chung trong khung hay để code vẽ riêng như hiện nay? | Hiện tại VFX do canvas vẽ |

## 7. Mẫu bàn giao cho Gemini (bắt buộc đủ 10 mục)

```
TASK ID:            AA-ANIM-<key>-<anim>-<step>-<nn>     (vd. AA-ANIM-mag_lyra-idle-K-01)
CHARACTER ID:       <key>  (vd. mag_lyra)
ANIMATION ID:       <anim> (idle | basic | kn1 | kn3 | hurt | death | move)
REFERENCE IMAGES:   danh sách file bắt buộc đính kèm (đường dẫn trong repo)
OBJECTIVE:          1–2 câu: sinh cái gì, cho bước nào
FRAME INSTRUCTIONS: bảng khung → tư thế, độ lệch so với khung trước
VISUAL CONSTRAINTS: danh sách khóa nhận diện (Character Spec) — không được đổi
TECHNICAL:          kích thước ô, nền, hướng nhìn, vị trí chân/đỉnh đầu, định dạng
ACCEPTANCE:         tiêu chí đạt/không đạt kiểm được bằng mắt hoặc bằng công cụ
OUTPUT FORMAT:      tên file, thư mục, + báo cáo theo §6 protocol (đã sinh gì, tham chiếu nào, giới hạn, sai lệch)
```

## 8. Phân loại thông tin trong mọi tài liệu hoạt ảnh

- **[XÁC NHẬN]** — đọc từ code/file thật hoặc người dùng đã chốt.
- **[GIẢ ĐỊNH]** — suy luận, cần xác nhận trước khi dùng làm ràng buộc.
- **[ĐỀ XUẤT]** — gợi ý của Claude, chờ người dùng duyệt.
- **[TBD]** — chưa biết, không được tự điền.
