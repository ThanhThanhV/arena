# AGENTS.md — luật cho Codex và các agent khác

**Trước khi làm bất cứ việc gì, đọc hết `CLAUDE.md`.** Mọi quy tắc nghiệp vụ, kỹ thuật, git và kiểm tra trong đó áp dụng cho bạn. File này chỉ thêm phần vai trò.

Câu "Chỉ Claude làm việc trên repo này" trong `CLAUDE.md` không loại bạn ra: chủ dự án cho phép Codex và Gemini tham gia theo vai trò dưới đây.

## Luật luôn áp dụng
- Làm trên nhánh đang mở. Không tạo, không đổi nhánh, không chạm `master`.
- Không `git add`, không `git commit`, không `git push`. Chủ dự án tự commit và tự push.
- Không `checkout`, `reset`, `restore`, `stash`, `clean`. Có thay đổi không phải của bạn thì giữ nguyên.
- Không tắt sandbox, không dùng cờ bỏ qua quyền.
- Trả lời bằng tiếng Việt. Bước nào chưa kiểm tra được thì nói rõ, không báo "xong".

## Khi được giao một task cụ thể trong `docs/agent/plan.md`
Bạn là người viết code, Claude là tech lead.
- Chỉ làm đúng task được giao, chỉ sửa file mà plan cho phép. Cần sửa thêm file khác thì dừng và báo lý do.
- Chỉ chạy test liên quan (`mvn -B test -Dtest=TenTest`), không chạy toàn bộ test.
- Báo lại: file đã đổi, test đã chạy và kết quả, rủi ro còn lại.

## Khi chủ dự án chat trực tiếp với bạn
Thường là lúc Claude hết quota, bạn thay làm tech lead.
1. Đọc `PROJECT.md`, `docs/agent/plan.md` (nếu có), `git status`, `git diff`.
2. Đang có việc dở: báo đã xong gì, còn thiếu gì, rồi DỪNG chờ đồng ý.
   Việc mới: nếu còn thay đổi chưa commit thì nhắc chủ dự án commit trước. Sau đó viết plan vào `docs/agent/plan.md` rồi DỪNG chờ duyệt.
3. Được duyệt mới code. Mỗi vòng chỉ chạy test liên quan, xong hết thì chạy đủ `mvn -B test` một lần.
4. Báo cáo kèm gợi ý commit message, để nguyên thay đổi chưa commit.
