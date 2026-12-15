## 2026-12-15 — GPT — Serialize social and economy mutations
- BUG-09: tìm thấy nguy cơ race condition khi nhiều request cùng nhận quà, kết bạn, triệu hồi, quay Tầm Bảo, nhận mốc hoặc mua/làm mới Shop.
- Sửa bằng pessimistic write lock trên PlayerProfile qua `findByIdForUpdate` trước các thao tác mutation. Kết bạn/accept/decline/remove khóa hai profile theo thứ tự ID; claimGifts khóa profile người nhận; sendGift khóa profile người gửi. Summon, redeem points, Treasure spin/refresh/claim milestone và Shop get/reset/buy/refresh cũng khóa profile.
- File chạm: `SocialService.java`, `SummonService.java`, `TreasureHuntService.java`, `ShopService.java`, `bugs.md`.
- CI: social commits `84196fb7` và `b225fb08` PASS; CI các commit kinh tế mới nhất còn in progress tại thời điểm ghi log. Chưa chạy browser E2E hoặc concurrency load test.


## 2026-12-15 — GPT — Serialize hero progression and inventory mutations
- BUG-10: mở rộng audit race condition sang vòng đời tướng, đội hình, trang bị, Bảo Khí, Ấn Ký, Thiên Phú, kho vật phẩm và skin. Nhiều mutation trước đó vẫn đọc PlayerProfile không khóa trước khi kiểm tra/cập nhật tài nguyên.
- Thêm pessimistic write lock qua `PlayerProfileRepository.findByIdForUpdate()` trong các mutation của `HeroService`, `FormationService`, `EquipmentService`, `RelicService`, `SigilService`, `TalentService`, `InventoryService` và `SkinService`. `InventoryService.addItem` cũng khóa profile theo playerId trước khi cập nhật stack để tuần tự hóa cả trường hợp tạo stack đầu tiên.
- Các commit code: `21b660d4`, `399c2ac4`, `08de7b71`, `b117aa20`, `f97f02ad`, `246a2a63`, `0d4d6f63`, `0b24a6bb`. Cập nhật BUG-10 trong `bugs.md`.
- Verification: chưa xác nhận CI/test suite cho loạt commit này; chưa chạy concurrency load test hoặc browser E2E. Tiếp tục audit các luồng grant/drop và kiểm tra unique constraint/optimistic locking ở bảng item và shard stash.

- CI feedback: workflow của các commit trung gian bắt được lỗi Java do biến `profile` bị gán lại rồi được capture trong lambda ở `RelicService` và `InventoryService`. Đã sửa bằng cách khởi tạo trực tiếp biến profile từ kết quả `findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())`, giữ biến effectively-final; áp dụng đồng nhất cho các service liên quan. Commit sửa compile gần nhất: `d24e65e7`. Chờ workflow của HEAD mới nhất để xác nhận build/test xanh.
