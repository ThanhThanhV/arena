# Hero Idle (tên tạm)

Game đấu tướng theo đội kết hợp treo máy. Server tính trận, client diễn lại biên bản. Trạng thái và quyết định ở `PROJECT.md`.

| Thư mục | Nội dung | Trạng thái |
|---|---|---|
| `battle-core/` | Bộ tính trận, Java 21 thuần | Chạy được, có test |
| `server/` | Spring Boot: controller, service, dto, config | Có API thử trận; chưa có tài khoản, treo máy, đấu trường |
| `client/` | Màn xếp đội (Svelte) và màn trận (PixiJS) | Chạy được |
| `assets/` | Ảnh tạm lấy từ prototype cũ | Chưa rõ nguồn, phải thay trước khi phát hành |
| `docs/` | Luật trận, cấu trúc core, cấu trúc client, danh sách việc | |

## Xem trận
```
.\run.ps1
```
Cần JDK 21, Maven, Node 22.12 trở lên. Mở http://localhost:8090. Hai trận "Đủ cơ chế" cộng lại cho thấy mọi buff, debuff, combo và kiểu dời chỗ.

Chạy bằng IntelliJ: đồng bộ Maven, chọn cấu hình **Hero Idle** (class `HeroIdleApplication`) rồi Run. Cần build client một lần trước đó: `cd client`, `npm ci`, `npm run build`.

Sửa giao diện thì để server chạy, mở cửa sổ khác: `cd client`, `npm run dev`.

## Lệnh
```
mvn -B test
java -cp "battle-core/target/classes;battle-core/target/test-classes" com.heroidle.battle.Simulation 10000
```
Trên Linux, macOS thay `;` bằng `:`.
