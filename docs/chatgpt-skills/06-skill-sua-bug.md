# Skill 06 — Sửa lỗi (task đợt A, lỗi trong `docs/BUG_AUDIT_CLASSIC.md`)

## Quy trình
1. **Tái hiện bằng đọc code:** từ mô tả lỗi (màn nào, bấm gì), lần theo luồng:
   - FE `screens/*.js` → `core/api.js` → controller → service.
   - Ghi giả thuyết nguyên nhân kèm file:dòng.
2. **Đối chiếu bản gốc:** lỗi hiển thị hay logic thì xem `G/app/.../UIxxx.lua` để biết **đúng ra phải thế nào**. Ví dụ lỗi sao 6★: gốc dùng `g_setStar` trong `G/utils/help.lua`.
3. **Sửa tối thiểu** đúng chỗ gây lỗi. Không refactor, không sửa lan sang chức năng khác.
4. **Thêm test** nếu lỗi ở BE: test phải fail với code cũ và pass với code mới.
5. **Ghi lại:**
   - Đánh `[x]` lỗi trong `docs/BUG_AUDIT_CLASSIC.md`, thêm 1 dòng nguyên nhân + cách sửa.
   - Lỗi mới phát hiện thêm: ghi vào file đó (P0/P1/P2, file, nguyên nhân), không tự ý sửa ngoài phạm vi.

## Lỗi hay gặp trong repo này
| Triệu chứng | Thường do |
|---|---|
| Màn kẹt "Đang tải..." | Lỗi cú pháp JS (khai báo trùng `let`), import sai tên — xem Console |
| HTTP 409 khi gọi song song | Ghi DB trong request GET; dùng `findByIdForUpdate` / tránh `save` trong GET |
| HTTP 500 thay vì 400 | Thiếu handler trong `ApiExceptionHandler` |
| Ảnh 404 | Sai thư mục icon (Item / HeroHead) hoặc ảnh chưa xuất khỏi atlas gốc (cần chủ dự án xuất bằng `csb_export.py`) |
| Nút bấm không ăn | Lớp `.hvu` đè (pointer-events), node bị `hvu-hide`, hoặc `ui.click` gán vào node sai tên |
| Số liệu lệch bản gốc | Code tự tính thay vì đọc `TAB_*` — tìm cột đúng trong bảng |
| Chữ Trung còn sót | Text mặc định trong layout JSON (`t`) chưa thay |

## PR sửa lỗi ghi
- Lỗi gì → nguyên nhân (file:dòng) → cách sửa.
- Bước chủ dự án thử lại để xác nhận.
