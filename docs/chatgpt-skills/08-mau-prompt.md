# Skill 08 — Mẫu câu giao việc cho ChatGPT

## A. Mở đầu phiên (1 lần)
```
Đọc docs/chatgpt-skills/01-CHI-DAN-HE-THONG.md và docs/KE_HOACH_CHATGPT.md (Phần 0, Phần 1, Phần 5).
Tóm tắt lại cho tao trong 10 dòng: luật bất biến, quy trình 1 task, branch/commit thế nào.
Chưa code gì.
```

## B. Giao 1 task (bước 1: chỉ phân tích)
```
Làm task <MÃ> trong docs/KE_HOACH_CHATGPT.md.
Bước này CHƯA code. Theo skill 02:
- liệt kê file gốc đã đọc (G/app/..., G/<module>_pb.lua, TAB_*, TAB_Rule id)
- viết bảng: Message gốc (tham số) | Endpoint | Kiểm tra | Xử lý/kết quả | Nguồn
- liệt kê QUY ƯỚC đề xuất (phần không có nguồn) kèm lý do
- liệt kê file sẽ tạo/sửa
Gửi tao duyệt.
```

## C. Duyệt xong → code
```
Duyệt (sửa: <ghi chú nếu có>). Code task <MÃ> theo skill 03/04/05.
Branch gpt/<MÃ>-<tên-ngắn> từ v2-classic mới nhất, commit [gpt] <MÃ>: ..., mở PR vào v2-classic.
Mô tả PR theo mẫu skill 07, ghi rõ tao cần chạy lệnh gì và thử bấm gì.
```

## D. Sửa lỗi
```
Sửa lỗi <mã lỗi, vd A1 / UI-3> theo skill 06.
Trước khi sửa: nêu nguyên nhân kèm file:dòng và bản gốc làm thế nào (G/app/...).
Sau đó sửa tối thiểu, branch gpt/<mã>-fix, PR vào v2-classic.
```

## E. Báo kết quả thử cho ChatGPT
```
Tao đã chạy:
- CI / mvn: <xanh / đỏ + log lỗi>
- Script dữ liệu: <ok / lỗi>
- Thử trên localhost: <bước, thấy gì, ảnh chụp, lỗi Console/Network>
Sửa tiếp trên cùng branch.
```

## F. Rà lại khi nghi ngờ
```
Đối chiếu lại phần <X> với bản gốc: chỉ ra dòng Lua / cột TAB_* chứng minh từng con số và từng điều kiện.
Chỗ nào không có nguồn thì đánh dấu QUY ƯỚC.
```

## G. Kết thúc task
```
Task <MÃ> đã thử OK. Cập nhật: đánh [x] trong KE_HOACH_CHATGPT.md, trạng thái trong TONG_HOP_CHUC_NANG_HVBV.md,
thêm mục AI_WORKLOG.md — commit vào cùng branch. Tao sẽ merge.
```
