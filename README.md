# Hero Idle (tên tạm)

Game đấu tướng theo đội kết hợp treo máy. Server tính trận, client diễn lại biên bản.

| Thư mục | Nội dung | Trạng thái |
|---|---|---|
| `battle-core/` | Bộ tính trận, Java 21 thuần | Chạy được, có test |
| `assets/` | Ảnh tạm lấy từ prototype cũ | Chưa rõ nguồn, phải thay trước khi phát hành |
| `docs/battle-core.md` | Cấu trúc core và cách mở rộng | |
| server, client | Spring Boot; Svelte và PixiJS | Chưa có |

## Lệnh
```
mvn -B test
java -cp "battle-core/target/classes;battle-core/target/test-classes" com.heroidle.battle.Simulation 10000
```
Trên Linux, macOS thay `;` bằng `:`.
