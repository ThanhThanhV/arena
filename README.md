# Hero Idle (tên tạm)

Game đấu tướng theo đội kết hợp treo máy. Server tính trận, client diễn lại biên bản.

| Thư mục | Nội dung | Trạng thái |
|---|---|---|
| `battle-core/` | Bộ tính trận, Java 21 thuần | Chạy được, có test |
| `battle-lab/` | Server nhỏ để thử trận trên máy, Java 21 thuần | Chạy được, có test; không dùng cho bản phát hành |
| `client/` | Màn xếp đội (Svelte) và màn trận (PixiJS) | Chạy được |
| `assets/` | Ảnh tạm lấy từ prototype cũ | Chưa rõ nguồn, phải thay trước khi phát hành |
| `docs/battle-core.md` | Cấu trúc core và cách mở rộng | |
| server | Spring Boot: tài khoản, treo máy, đấu trường | Chưa có |

## Xem trận
```
.\run-lab.ps1
```
Cần JDK 21, Maven, Node 22.12 trở lên. Mở http://localhost:8090. Hai trận "Đủ cơ chế" cộng lại cho thấy mọi buff, debuff, combo và kiểu dời chỗ.

Sửa giao diện thì để server chạy, mở cửa sổ khác: `cd client`, `npm run dev`.

## Lệnh
```
mvn -B test
java -cp "battle-core/target/classes;battle-core/target/test-classes" com.heroidle.battle.Simulation 10000
```
Trên Linux, macOS thay `;` bằng `:`.
