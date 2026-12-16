# Bộ skill cho ChatGPT (bản chat web có kết nối GitHub) — Academy Arena `v2-classic`

ChatGPT **đọc repo và commit qua GitHub**, nhưng **không chạy được** Maven, server hay Python trên máy chủ dự án. Bộ skill này được viết theo đúng điều kiện đó.

## Chuẩn bị (chủ dự án làm 1 lần)
1. **Commit + push toàn bộ việc đang dở** trên máy (của Claude/Gemini) lên `origin/v2-classic`. ChatGPT chỉ thấy những gì đã push.
2. Repo `ThanhThanhV/arena` phải **private**: trong repo có APK gốc (`src/main/java/com/academy/arena/game/`) — đây chính là nguồn để ChatGPT đọc logic gốc.
3. (Nên làm) cho ChatGPT thấy layout màn hình:
   - Bỏ ignore riêng thư mục `src/main/resources/static/assets/hvbv-pack/ui/layouts/` (chỉ JSON cây giao diện, nhẹ) rồi push.
   - Không làm thì mỗi task FE phải dán tên node trong layout cho nó.
4. Tạo **ChatGPT Project**:
   - Dán `01-CHI-DAN-HE-THONG.md` vào **Instructions**.
   - Upload `02`–`08` vào **Project files**.
   - Kết nối GitHub repo `ThanhThanhV/arena`.
5. Bộ này cũng nằm trong repo ở `docs/chatgpt-skills/`.

## Skill nào dùng khi nào
| File | Dùng khi |
|---|---|
| `01-CHI-DAN-HE-THONG.md` | Luôn luôn |
| `02-skill-tim-logic-goc.md` | Trước mọi task có BE / logic game |
| `03-skill-xuat-du-lieu.md` | Cần bảng `TAB_*` mới |
| `04-skill-be-module.md` | Viết API / service / entity |
| `05-skill-fe-man-hinh.md` | Dựng / sửa màn hình |
| `06-skill-sua-bug.md` | Task sửa lỗi |
| `07-skill-kiem-tra-ban-giao.md` | Trước khi báo xong + quy trình branch / commit |
| `08-mau-prompt.md` | Câu giao việc mẫu |

## Vòng lặp mỗi task
1. Giao task bằng mẫu `08`.
2. ChatGPT trả **bảng logic gốc** → mày duyệt.
3. ChatGPT code + commit lên branch `gpt/<mã-task>`, mở PR vào `v2-classic`.
4. Xem CI GitHub (`mvn -B test`).
5. Mày pull branch về máy:
   - chạy script xuất dữ liệu nếu task yêu cầu;
   - restart server, thử `http://localhost:8080`.
6. Ổn thì merge PR. Các agent khác (Claude/Gemini) **pull trước khi làm tiếp**.
