## 2026-12-15 — GPT — Serialize social and economy mutations
- BUG-09: tìm thấy nguy cơ race condition khi nhiều request cùng nhận quà, kết bạn, triệu hồi, quay Tầm Bảo, nhận mốc hoặc mua/làm mới Shop.
- Sửa bằng pessimistic write lock trên PlayerProfile qua `findByIdForUpdate` trước các thao tác mutation. Kết bạn/accept/decline/remove khóa hai profile theo thứ tự ID; claimGifts khóa profile người nhận; sendGift khóa profile người gửi. Summon, redeem points, Treasure spin/refresh/claim milestone và Shop get/reset/buy/refresh cũng khóa profile.
- File chạm: `SocialService.java`, `SummonService.java`, `TreasureHuntService.java`, `ShopService.java`, `bugs.md`.
- CI: social commits `84196fb7` và `b225fb08` PASS; CI các commit kinh tế mới nhất còn in progress tại thời điểm ghi log. Chưa chạy browser E2E hoặc concurrency load test.

