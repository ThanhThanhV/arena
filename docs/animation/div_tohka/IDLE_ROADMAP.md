# Tohka — Idle từ PNG gốc & tích hợp game

- Branch: `v1.0`
- Nguồn nhân vật khóa: `src/main/resources/static/assets/sprites/div_tohka.png` (256×256 RGBA)
- Asset idle đang có: `src/main/resources/static/assets/sprites/div_tohka_idle_20f.png` (20 frame, sheet ngang)
- Trạng thái tổng: **ĐANG TRIỂN KHAI — đã xác nhận pipeline renderer, đang chuyển phần tách layer sang dùng PNG gốc**
- Cập nhật: 2026-12-15

## Mục tiêu

Tạo idle Tohka giữ nguyên artwork nhìn thấy từ PNG gốc, dùng layer/cutout để tạo chuyển động nhẹ, sau đó tích hợp vào Canvas renderer. Không thay thế asset gốc hoặc các sheet đánh thường/kỹ năng hiện có khi chưa QA.

## Lộ trình và tiến độ

| Bước | Nội dung | Trạng thái | Tiêu chí hoàn thành |
|---|---|---|---|
| 0 | Kiểm kê asset, kích thước, manifest và renderer | [x] | Đã xác nhận PNG gốc 256×256; idle sheet 20 frame; asset loader có getter riêng; renderer đã gọi idle animator |
| 1 | Đặc tả chuyển động idle và giới hạn giữ nguyên thiết kế | [x] | Tohka giữ nguyên tóc trắng, giáp vàng, áo choàng xanh, đại kiếm; chuyển động chỉ ở thở, đầu, tóc sau, áo choàng |
| 2 | Tách layer từ đúng PNG gốc | [~] | Tách tối thiểu back-hair, cape, head, torso/arms/sword, lower-body; giữ pixel nguồn, ghi rõ vùng bị che |
| 3 | Phục dựng vùng khuất và kiểm tra viền | [ ] | Không lộ lỗ trong silhouette ở biên độ idle; phần tái tạo phải được phân biệt với pixel gốc |
| 4 | Rig/pivot và thứ tự lớp | [ ] | Pivot ổn định ở cổ, thân, gốc tóc và áo choàng; chân/đế không trượt |
| 5 | Dựng idle loop và GIF preview | [ ] | Loop liền mạch; chuyển động nhẹ; không ghosting, rung thân hoặc méo vũ khí |
| 6 | Tích hợp vào game Canvas | [~] | Dùng asset gốc để tạo layer; renderer chạy idle khi trạng thái IDLE; không ảnh hưởng action sheets |
| 7 | QA trong game và hoàn thiện bàn giao | [ ] | Kiểm tra phe trái/phải, scale, anchor, hit flash, chuyển trạng thái idle→đánh; cập nhật báo cáo |

## Quyết định kỹ thuật đã xác nhận

- Game dùng HTML5 Canvas và ES modules; không có bằng chứng Spine runtime được tích hợp trong pipeline hiện tại.
- `AssetLoader` đã nạp riêng `sprites`, `idleSheets` và `actionSheets`.
- `idle-animator.js` đã route `div_tohka` sang `drawTohkaLive()`.
- `battle/render-units.js` gọi `drawSilkyIdle()` khi renderer nhận được idle sheet.
- Sheet idle 20 frame hiện có được giữ làm fallback/reference; không được mặc định coi đó là layer rig tách từ PNG gốc.
- Các vùng bị che khuất trong ảnh phẳng không thể khôi phục chính xác chỉ bằng cắt pixel. Nếu cần vẽ bù, phải đánh dấu là reconstructed pixels và QA riêng.
- Giữ nguyên các sheet `basic`, `kn1`, `kn3` và cut-in hiện tại trong suốt quá trình tích hợp idle.

## Rủi ro / điểm cần theo dõi

1. PNG gốc là ảnh phẳng; tóc/áo choàng/thân có vùng chồng lấn và pixel bị che.
2. Tách theo vùng tọa độ hoặc màu có thể cắt nhầm viền; phải kiểm tra overlay từng layer.
3. Chuyển động quá biên độ sẽ làm lộ phần ảnh không có trong nguồn; ưu tiên biên độ nhỏ và pivot đúng.
4. Chưa coi GIF/preview là đạt cho đến khi chạy thực tế trên browser/game.

## Nhật ký tiến độ

### 2026-12-15 — Khởi tạo lộ trình và audit tích hợp
- [x] Đọc `ANIMATION_PROTOCOL.md`, `STEP0_PRODUCTION_SETUP.md` và `AGENTS.md`.
- [x] Xác nhận asset gốc và bộ idle 20 frame tồn tại trong nhánh `v1.0`.
- [x] Xác nhận `idle-animator.js` route Tohka qua `tohka-live.js`; battle renderer gọi `drawSilkyIdle()`.
- [x] Cập nhật đường truyền base sprite gốc qua renderer → idle animator → Tohka live decomposition.
- [ ] Chưa xác nhận chất lượng rig thực tế; chưa chạy browser E2E.
- **Kết luận:** cần sửa đường truyền base image để thuật toán layer lấy trực tiếp `div_tohka.png`, không lấy frame đầu của idle sheet làm nguồn phân tách.


### 2026-12-15 — Kết nối PNG gốc vào bộ tách layer
- [x] `battle/render-units.js` truyền `AssetLoader.getHeroSprite('div_tohka')` làm nguồn rig riêng.
- [x] `idle-animator.js` ưu tiên `opts.baseSprite` khi gọi `drawTohkaLive()`.
- [x] Bump query version import renderer để tránh cache module cũ.
- **Ý nghĩa:** thuật toán decompose của Tohka nhận trực tiếp `div_tohka.png` 256×256, không còn lấy frame đầu của `div_tohka_idle_20f.png` làm nguồn tách.
- **Giới hạn còn lại:** các vùng layer vẫn được phân loại bằng heuristic tọa độ trong `tohka-live.js`; chưa phải mask chính xác từng chi tiết và chưa phục dựng pixel bị che.
- **Verification:** đã kiểm tra đường gọi và nguồn asset bằng code; chưa chạy browser/game E2E.
