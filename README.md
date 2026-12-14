# Học Viện Chiến Đấu (Academy Arena) — MVP v1.0

Dự án web game đấu tướng thẻ bài theo lượt kết hợp treo máy **AFK** (bố cục màn hình dọc), xây dựng bằng **Java 21 + Spring Boot 3.4 + Thymeleaf + HTML5 Canvas + MySQL 8.4** chạy hoàn toàn cục bộ.

---

## 1. Cách chạy dự án trên máy local

### Cấu hình MySQL 8.4 (MySQL Workbench)
* **Host / Port:** `localhost:3306`
* **Schema (Database):** `academy_arena` *(tự động tạo khi khởi chạy nếu chưa có)*
* **Tài khoản mặc định:** đọc từ biến môi trường `DB_USERNAME` (mặc định `root`) và `DB_PASSWORD` (mặc định `123456`), hoặc sửa trực tiếp trong [application.properties](src/main/resources/application.properties).

Ví dụ đặt mật khẩu MySQL trước khi chạy bằng PowerShell:
```powershell
$env:DB_USERNAME = "root"
$env:DB_PASSWORD = "your_mysql_password"
.\run-local.ps1
```

Sau khi server khởi động xong:
* **Game UI:** http://localhost:8080
* **MySQL Workbench:** kết nối vào `localhost:3306` và refresh schema **`academy_arena`** để xem trực tiếp các bảng dữ liệu (`player_profiles`, `hero_instances`, `formation_slots`, `equipment_instances`, `artifact_instances`, `pve_progress`, `inventory_items`, `shop_daily_state`, `arena_profiles`, `guilds`, `guild_members`, `guild_techs`).

---

## 2. Các tính năng đã hoàn thiện (MVP Giai đoạn 1)

* **Sảnh chính & Rương AFK:** Tự động tích lũy Vàng, EXP Tướng, Đá Tiến Bậc theo thời gian thực (tối đa 12 giờ) dựa trên ải cao nhất đã vượt + tính năng **Tác Chiến Nhanh** (nhận ngay 2 giờ tài nguyên, 3 lượt/ngày).
* **Hệ thống 17 Tướng gốc (5 Hệ • 4 Vai trò • 3 Độ hiếm R/SR/SSR):**
  * 5 Hệ khắc chế: `Khoa Học > Ma Pháp > Chiến Đấu > Khoa Học`, và `Ác Ma ⇄ Thần Minh` khắc chế chéo (+25% sát thương, +20% chính xác).
  * Nâng cấp (`+1` / `+5` cấp), **Đột Phá** mở khóa kỹ năng Nội Tại (từ Bậc 2), và **Tái Sinh (Reset)** hoàn trả 100% tài nguyên đã đầu tư.
* **Đội hình 6 ô & Trận Pháp:**
  * Xếp 3 ô Hàng Trước / 3 ô Hàng Sau, chọn 3 loại Trận Pháp (*Thăng Bằng*, *Tiền Phong*, *Xung Kích*).
  * Tự động tính **Hào Quang Hệ** theo bản gốc: buff từng hệ cộng dồn cho cả đội (Khoa Học/Ma Pháp/Chiến Đấu từ 2 tướng, Ác Ma/Thần Minh từ 1 tướng), đủ 5 hệ = **Hòa Hợp**.
* **Chiêu Mộ (Gacha):** Quay x1 / x10 dùng Vé hoặc Kim Cương, quay x10 đảm bảo ít nhất 1 thẻ 5★ (SSR), bảo hiểm chắc chắn SSR sau 30 lượt; mỗi lượt quay nhận bản thể tướng thực sự (dùng làm phôi Thức Tỉnh hoặc tách thành Mảnh).
* **Chiến dịch 15 ải & Đấu Trường HTML5 Canvas:**
  * Combat Engine mô phỏng phía server (tối đa 15 hiệp, thứ tự ra đòn theo Tốc Độ, tích Nộ 100 tung Tuyệt Kỹ, hiệu ứng Choáng/Thiêu Đốt/Phá Giáp/Tăng Công/Khiên).
  * Diễn hoạt 60fps trên HTML5 Canvas kèm nút tăng tốc `x1 / x2`, `Skip`, và Nhật ký chiến đấu.

---

## 3. Cách thay bộ hình ảnh riêng của bạn

Bạn **không cần sửa code** khi muốn thay đồ họa:

1. Xem danh sách khóa ảnh trong [assets-manifest.json](src/main/resources/static/assets/assets-manifest.json).
2. Thả file ảnh `.jpg` (hoặc cập nhật đuôi tương ứng trong `assets-manifest.json`) của tướng vào thư mục:
   `src/main/resources/static/assets/heroes/<assetKey>.jpg`
   *(Ví dụ: `sci_kael.jpg`, `mag_lyra.jpg`, `cmb_rengo.jpg`...)*
3. Thả ảnh nền sân đấu vào thư mục:
   `src/main/resources/static/assets/backgrounds/<backgroundKey>.jpg`
   *(Ví dụ: `academy_courtyard.jpg`, `arcane_spire.jpg`, `celestial_ruins.jpg`)*
4. Tải lại trang trình duyệt — hệ thống sẽ tự nhận ảnh mới, còn những vị trí chưa có ảnh vẫn tự động vẽ bằng đồ họa vector trên Canvas.
