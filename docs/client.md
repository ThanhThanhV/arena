# client: cấu trúc và cách mở rộng

Svelte 5 lo menu, PixiJS 8 lo màn trận. Client chỉ đọc biên bản, không tính luật.

## Từ server tới màn hình
`GET /api/data` trả về tướng, buff, hệ đúng như core đang dùng. `POST /api/battle` nhận `{seed, attackers, defenders}`, mỗi tướng là `{hero, cell, level}`, trả về `{report, finalHp}`. `finalHp` để màn trận tự kiểm tra: diễn xong mà máu lệch thì hiện báo lỗi đỏ.

## Cấu trúc `src/`
| File | Việc |
|---|---|
| `battle/Stage.ts` | Dựng cảnh, nạp ảnh, chạy vòng khung hình, dọn dẹp |
| `battle/Director.ts` | Đổi sự kiện thành hoạt cảnh |
| `battle/Clock.ts` | Đồng hồ duy nhất: tạm dừng, tốc độ, bỏ qua |
| `battle/UnitView.ts` | Một tướng trên sân: máu, khiên, buff, dấu hệ, vị trí |
| `battle/HeroView.ts` | Hình của tướng. Interface chung cho sheet và Spine |
| `battle/Fx.ts` | Hiệu ứng và số bay, dùng lại đối tượng cũ |
| `battle/Field.ts` | Ô trên sân, vùng chiêu, ô bị phủ hiệu ứng |
| `battle/layout.ts` | Tọa độ trên khung thiết kế 540×960 |
| `battle/textures.ts` | Nạp và cắt ảnh |
| `components/` | Màn xếp đội, màn trận, thông tin tướng |
| `data/heroes.ts` | Hình, kiểu ra đòn, tên chiêu của từng tướng |
| `data/labels.ts` | Màu hệ, tên và chữ tắt của buff, kiểu dời chỗ |
| `lib/describe.ts` | Sinh mô tả chiêu và nhật ký từ JSON |

## Biên bản thành hoạt cảnh
`Director` cắt biên bản thành từng nhịp. `CAST` mở một nhịp; mọi sự kiện sau nó tới nhịp kế là hệ quả của chiêu đó. `ROUND`, `SKIP`, `DOT`, `MOVE_RESET`, `END` cũng tự mở nhịp.

Trong một nhịp, nhiều mục tiêu trúng đòn cùng lúc, nhiều đòn vào một người thì nối nhau. Thứ tự sự kiện của từng tướng luôn giữ nguyên, nhờ vậy bỏ qua hay xem hết đều ra cùng trạng thái.

## Muốn thêm thì làm gì
| Thêm | Sửa ở đâu |
|---|---|
| Hình cho tướng mới | Hai ảnh trong `assets/sprites/` và một mục ở `data/heroes.ts` |
| Buff, debuff mới | Chữ tắt ở `STATUS_ICONS`; quan trọng thì thêm vào `LOUD_STATUSES` |
| Sự kiện mới | `lib/types.ts`, một nhánh trong `Director.apply`, một dòng trong `lib/describe.ts` |
| Loại hiệu ứng, kiểu dời chỗ mới | Câu mô tả ở `describeEffect`, tên ở `MOVES` |
| Đổi sang Spine | Một class mới trong `HeroView.ts`, chọn ở `createHeroView` |
| Trận mẫu | `data/samples.ts` |

## Quy cách ảnh tướng
- `<tên>.png`: 256×256, nền trong suốt, dáng đứng, mặt quay phải.
- `<tên>_sheet.png`: 1024×256, 4 khung theo thứ tự lấy đà, ra đòn, thu đòn, trúng đòn.
- Chân chạm đất ở y = 250, thân ở giữa khung theo chiều ngang. Bên địch tự lật ngang.
- Chân dung cắt từ phần đầu của dáng đứng, không cần ảnh riêng.

## Kiểm tra
1. `npm run build`: kiểm tra kiểu rồi build, không được có lỗi hay cảnh báo.
2. Xem hết hai trận "Đủ cơ chế" ở màn xếp đội: không có báo lỗi đỏ, bảng cuối trận báo đủ cơ chế.
3. Đổi số của tướng thì diễn biến trận mẫu đổi theo. Bảng báo thiếu thì tìm seed khác.
