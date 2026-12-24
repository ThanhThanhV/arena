# Trạng thái dự án

Ghi đè file này sau mỗi đợt việc; lịch sử nằm trong git. Cập nhật lần cuối: 24/12/2026.

## Đang làm game gì
Game đấu tướng theo đội kết hợp treo máy, màn hình dọc, trên điện thoại. Tên "Hero Idle" chỉ là tên tạm.

## Quyết định đã chốt
| Điểm | Chốt |
|---|---|
| Người làm | Cá nhân ở Việt Nam, tự phát hành, không qua nhà phát hành |
| Thu tiền | Không bán sức mạnh |
| Vòng chơi | Đánh ải, treo máy, phụ bản, tháp |
| Online | Guild, boss guild, đấu trường với đội đã lưu; đối thủ không cần online |
| Tính trận | Server tính trọn trận, client diễn lại biên bản |
| Công nghệ | Java 21, Spring Boot cho server; Svelte, TypeScript cho menu; PixiJS cho trận; Capacitor để đóng gói |
| Hình tướng | Ảnh sheet trước, Spine sau. Chủ dự án tạo từng ảnh rời bằng Gemini, Claude ghép sheet |
| Nhân vật | Tướng, chiêu, tên gọi tự thiết kế |

## Đề xuất của Claude, chủ dự án chưa chốt
- Phát hành Android trước, ở nước ngoài trước, vì phát hành trong nước cần doanh nghiệp và giấy phép.
- Thu tiền bằng quảng cáo nhận thưởng và gói bỏ quảng cáo, về sau thêm trang phục.
- Phạm vi chức năng ở cuối `docs/cong-viec.md`.

## Đang có gì
| Phần | Tình trạng |
|---|---|
| Bộ tính trận `battle-core` | Xong: 19 buff, 20 debuff, 15 loại hiệu ứng, 6 combo, 6 kiểu dời chỗ, 11 thời điểm nội tại |
| Tướng | 10 tướng mẫu, chiêu viết mới, hình mượn từ prototype |
| Màn xếp đội, màn trận | Chạy được trên trình duyệt |
| `server` | Spring Boot 3.4, mới có 2 API thử trận |
| Tài khoản, database, treo máy | Chưa có |

Số đo gần nhất: 106 test đạt. Mô phỏng 10.000 trận cấp 10: bên tấn công thắng 46,9%, hết giờ 12,3%, từng tướng thắng từ 43% (Seraphina) đến 53% (Kael).

## Làm tiếp
Danh sách đầy đủ ở `docs/cong-viec.md`. Thứ tự đề xuất:
1. Đo trận nặng nhất trên điện thoại thật (P2-07, P2-08), để chốt PixiJS trước khi làm nhiều màn (P2-09).
2. Thêm database có migration và tài khoản vào `server` (P0-06, P3-03).
3. Vòng chơi đầu tiên: ải, treo máy, nâng cấp tướng (P3-04, P3-05, P3-09).
4. Song song: chủ dự án thiết kế tướng và làm ảnh thử cho 1 tướng (P5-01, P5-02).

## Chờ chủ dự án quyết
- Tên game và bối cảnh.
- Dàn tướng thật thay cho 10 tướng mẫu.
- Ảnh icon buff; hiện dùng chữ viết tắt.

## Vấn đề đã biết
- Chưa đo độ mượt trên điện thoại thật. Ảnh đã nạp trước trận, nhưng chưa ép đưa lên GPU trước, nên lần đầu một tư thế hiện ra có thể khựng nhẹ.
- `server` mặc định chỉ máy đang chạy mở được. Muốn mở bằng điện thoại cùng wifi thì thêm `--server.address=0.0.0.0`; chưa ai thử.
- `run.ps1` chưa có ai xác nhận đã chạy trên Windows.
- Mọi ảnh trong `assets/` chưa rõ nguồn và giấy phép, phải thay hết trước khi phát hành.
- Chưa tướng nào dùng nội tại `ROUND_END`; mới có test.
- Thư mục `android-client/`, `art-src/` còn sót từ nhánh cũ, không thuộc dự án này. `android-client/signing/` chứa khóa ký app và mật khẩu: không đọc, không commit.
