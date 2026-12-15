## 2026-12-16 — GPT — Classic: tách roster 97 tướng khỏi card template backend
- Thay card tướng gốc trong `screens/heroes.js`: trước đây mỗi mục roster 97 tướng clone `Panel_heroitem` của roster BE, chỉ thay icon / tên / sao; cách này vẫn phụ thuộc kích thước và cấu trúc UI backend.
- Tạo card DOM riêng cho roster gốc: khung phẩm chất, portrait theo HeroHead (fallback HeroDraw), biểu tượng hệ, sao, ID và tên; lưới responsive 4 cột (3 cột màn hẹp). Không lấy danh sách tướng, template hoặc chỉ số từ BE.
- Giữ trang chi tiết Spine / kỹ năng / skin gốc hiện có; không đổi mapping gameplay BE và không đưa tướng BE vào roster gốc.
- Catalog đã kiểm: 97 tướng; 95 có Spine; Gojo Satoru có ảnh head/draw nhưng thiếu Spine; Boss Guild thiếu Spine và cả head/draw. Hai trường hợp này cần xử lý bằng tài nguyên thay thế/animation riêng, không được báo là đã hoàn thành.
- Verification: đã đọc generator `hvbv_classic_data.py` và đối chiếu schema catalog. Chưa chạy browser/E2E hoặc xác minh render thực tế trong APK local; cần kiểm tra trên máy có `ACADEMY_CLASSIC_GAME_DIR` trỏ tới APK đã giải nén.
- Commit code: `9eac0aa6d110469a046feed94f93a18853afadc0`.

## 2026-12-15 — GPT — Classic: tích hợp Tầm Bảo và Triệu Hồi Hệ
- Tạo `screens/treasure.js`: vòng quay thường/cao cấp 8 ô, chi phí vé/vàng/kim cương, spin x1/x10, điểm May Mắn, 5 mốc nhận thưởng, làm mới miễn phí/theo phí và lịch sử.
- Tạo `screens/faction-summon.js`: triệu hồi 5 hệ x1/x10, kết quả tướng, chuyển đổi tướng chưa ra trận (giữ nguyên điều kiện backend), tiệm đổi tướng 5★ bằng Thẻ Anh Hùng.
- Nối `UILucky` và `UIHighCall` trong `main.js`; đóng overlay khi chuyển màn. Chỉ gọi các API đã có trong `GameApi`; không sửa backend.
- Kiểm tra: đối chiếu controller/service/DTO và `Epic13ApiIntegrationTest`; CI cần chạy lại sau commit. Chưa kiểm tra UI trực tiếp trên trình duyệt; hai màn hiện là panel classic tự dựng, chưa khôi phục CSB gốc.

## 2026-12-15 — GPT — Classic: tích hợp Mạo Hiểm (Phó Bản Ngày + Săn Boss)
- Tạo `screens/adventure.js`: 4 phó bản × 3 độ khó, lượt dùng trong ngày, lực chiến đề xuất và phần thưởng; Săn Boss có lượt còn lại, sát thương ngày/kỷ lục, thanh tiến độ và nhận mốc thưởng.
- Tái sử dụng `playBattle()` cho kết quả phó bản/Boss; làm mới state + overview sau trận; claim milestone qua API backend.
- Nối `UIAdventure` trong `main.js`, đóng các overlay classic khác khi chuyển màn. Không thay đổi backend.
- Kiểm tra: đối chiếu DTO/controller/service/API client; CI #268 PASS cho commit trước (Maven tests). Commit này cần CI chạy lại; chưa kiểm tra UI thực tế trên trình duyệt.

## 2026-12-15 — GPT — Classic: tích hợp Tháp Vô Tận và Thần Khí
- Tạo `screens/tower.js`: hiển thị tầng đã qua / tầng kế tiếp / lực chiến đề xuất; gọi `GET /api/pve/overview` và `POST /api/pve/tower/battle`; dùng lại `screens/battle.js`, làm mới state sau trận và hỗ trợ đánh lại.
- Tạo `screens/magic.js`: danh sách Thần Khí từ `state.data.artifacts`; mở khóa, trang bị, nâng cấp qua các API hiện có; kiểm tra tài nguyên, làm mới state sau thao tác.
- Nối hai màn theo `f.ui` (`UITower`, `UIMagic`) trong `main.js`; đóng màn classic khác khi chuyển màn.
- Kiểm tra: đối chiếu route/controller/DTO/service/API client và luồng `playBattle`; chưa chạy `mvn test` hoặc UI browser trong môi trường này. Lưu ý: bố cục hiện là panel classic tự dựng, chưa phải CSB gốc UITower/UIMagic.

## 2026-12-15 — Claude — Nhánh v2-classic: bỏ giao diện cũ, client tái hiện bản gốc làm giao diện chính
- Gỡ toàn bộ FE cũ (`static/js|css|tools|assets`, `templates/index.html`). `/` = client classic (`templates/index.html` + `static/classic/`). Backend không đổi.
- Màn chính: UICity + UIMainHome + UIMainHomeTitle gốc; tên nút / cấp mở từ `TAB_OpenShow`. Đã chạy: Thành Chính, Túi Đồ (UIBag + popup Thiên Phú / Ấn Ký + Tiệm Kỹ Năng), Hợp Thành Ấn Ký, xem Spine tướng gốc. Nút khác báo "chưa tái hiện".
- `GameApiIntegrationTest`: trang gốc kiểm `classicRoot` thay `battleCanvas`. ESLint + esbuild sạch; chụp thử Chrome headless với API giả lập (Thành Chính, Túi Đồ hiển thị đúng).
- Lưu ý: cần `mvn clean` để bỏ file FE cũ còn trong `target/classes`. Gói gốc (`hvbv-pack`, gitignore) phải có: layout `UICity/UIMainHome/UIMainHomeTitle` + `classic/openshow.json`.

## 2026-12-15 — Claude — Classic: bắt đầu tái hiện client gốc HVBV (giai đoạn 1)
- Kế hoạch & kiến trúc: `docs/CLASSIC_REMAKE_PLAN.md` (chỉ dùng cục bộ, tài nguyên gốc không vào repo).
- `config/ClassicClientConfig`: map `/classic-game/**` → `academy.classic.game-dir` (env `ACADEMY_CLASSIC_GAME_DIR`, `run-local.ps1` đặt sẵn; trống = tắt).
- Trình xem Spine tướng gốc `/classic/index.html` (`static/classic/`), runtime spine-webgl 3.5.51 ở `hvbv-pack/vendor/` (gitignore), dữ liệu `hvbv-pack/classic/heroes.json` từ `art-src/tools/hvbv_classic_data.py` (95/97 tướng có Spine). Đã chụp thử bằng Chrome headless: Gilgamesh 15 động tác, hiển thị đúng khi tắt alpha nhân sẵn.
- Cần khởi động lại server (có Java mới).

## 2026-12-15 — Claude — Ghép icon gốc HVBV cho toàn bộ tài nguyên / vật phẩm còn thiếu
- Gói icon cục bộ (385 icon): Vé Chiêu Mộ đổi sang Vé Triệu Hồi Cao cấp (1003); thêm Vé Triệu Hồi Thường 1002, Vé Tầm Bảo 1004 / Cao Cấp 1005, Điểm Tình Bạn 8027, Điểm Triệu Hồi 8006, Mảnh Ấn Ký 8028, EXP VIP 8038; thẻ Duel `STARDUST_DRAGON` (gốc không có → Cyber End Dragon 1720101).
- Chuẩn hóa emoji ↔ tài nguyên (1 emoji = 1 loại) để gói tự thay ảnh gốc: 🎫 Vé Chiêu Mộ, 🎟️ Vé Triệu Hồi Thường, 🧧/🎏 Vé Tầm Bảo thường/cao cấp, 🔹 Bảo Thạch Ma Lực (trước lẫn với 💠 Tinh Hoa), 💗 Điểm Tình Bạn, 💝 Điểm Triệu Hồi, ✴️ Mảnh Ấn Ký (cạnh số), 🧰 Rương Trang Bị, 📦 Rương Chọn Mảnh (cạnh số). Sửa nhãn ở `BattlePassService` (đảo 🎫/🎟️), `PlayerExtrasService`, `BountyService`, `TreasureHuntService`, `QuestService`, `WelfareService`, `PveModeService`; JS `battle.js` (icon vé 2 banner bị đảo), `treasure.js` (vé Tầm Bảo + ô vòng quay là vật phẩm dùng `renderItemIcon`), `social-hub.js` (💝 nút quà → 🎁/💌), `account.js` + `index.html` (Giftcode 🎟️ → 🏷️).
- Đã kiểm tra: esbuild + ESLint sạch; xem trước ảnh 10 icon tiền tệ mới. Chưa xem trong game (server đang tắt) — cần khởi động lại vì có đổi Java.

## 2026-12-15 — Claude — Rà soát v1.0 + BUG-30 (Khách mất dữ liệu khi khởi động lại server)
- Đồng bộ bản cục bộ với `origin/v1.0` (`b0463e4`, trước đó chậm 115 commit; fast-forward, không có thay đổi cục bộ). CI run #251 tại `b0463e4` PASS.
- BUG-30: `GuestSessionCleanupListener` xóa hồ sơ Khách khi phiên hủy; Tomcat (session không persistent) hủy mọi phiên khi tắt server → mất dữ liệu Khách mỗi lần restart, sau 30 phút không thao tác, hoặc đóng trình duyệt. Sửa: `server.servlet.session.persistent=true`, `timeout=30d`, `cookie.max-age=30d`, `academy.guest.stale-after=30d` (mới trong `GuestCleanupService`, mặc định code 24h cho test).
- Rà soát: ESLint + esbuild toàn bộ JS sạch; import `?v=` nhất quán (52 module); mọi `findByIdForUpdate` đều nằm trong transaction; không còn `LocalDate.now()` lệch múi giờ. Cập nhật trạng thái `bugs.md` (các mục "pending" → CI PASS tại `b0463e4`), `BACKLOG.md` (19 tướng; Kaos mẫu chưa có ảnh).
- Chưa làm: chưa chạy CI cho BUG-30 (chưa push); chưa test E2E tắt/bật server thật.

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

## 2026-12-15 — GPT — Serialize reward, PvE and account progression entry points
- Mở rộng BUG-10 sau khi audit các đường grant/drop theo playerId: khóa profile trước khi cập nhật trong `CampaignService`, `FactionSummonService`, `QuestService`, `BattlePassService`, `PlayerExtrasService`, `GuildService`, `AfkService`, `ArenaService`, `ArtifactService`, `BountyService`, `DuelDiskService`, `PveModeService`, `WelfareService` và `CodexService`.
- Các luồng được bao phủ gồm campaign first/repeat clear và equipment drop, faction summon/transmute/shop, quest/battle pass claims, online/main quest/mailbox, guild check-in/donate/boss/shop/tech, AFK/quick battle, arena battle/daily/shop/ticket/season chest, artifact unlock/upgrade, bounty refresh/dispatch/claim, Duel Disk upgrade/appraise/deploy, PvE tower/dungeon/world boss/milestone, welfare check-in/VIP/giftcode và Codex reward/unlock sync.
- Xử lý một lỗi cấu trúc Java phát sinh trong quá trình patch hàng loạt: khôi phục các service về bản nguồn trước đợt patch, áp dụng lại lock bằng thay thế trực tiếp để giữ nguyên ranh giới method. Không giữ lại các bản trung gian lỗi cú pháp.
- Integrity review: `InventoryItem` có unique player+item và `@Version`; `HeroShardStash` có unique player+template; `GuildMember`, `QuestProgress`, `ArenaProfile`, `PveProgress`, `WelfareState` có unique player và `@Version`. `HeroShardStash`/ `DuelDiskProfile` chưa có `@Version`, đang dựa trên player lock.
- CI HEAD `7c21ee02` PASS (GitHub Actions job `test`, run 49478375167). Chưa chạy concurrency load test/browser E2E.
- Commits chính của đợt này: `2e71ea60`, `306c8cb5`, `071b4e64`, `ade0a0f4`, `81054b39`, `63b0c184`, `64580f89`, `2170e989`, `9ea9f7e3`, `2628732d`, `1f8119cc`, `4719c517`, `12706ee4`, `03fb0c3c`, `7c21ee02`.


## 2026-12-15 — GPT — Enforce hero capacity at shared grant boundary
- BUG-11: phát hiện SummonService.grantHero() là public shared helper tạo HeroInstance nhưng không tự kiểm tra sức chứa. Các caller hiện tại đã pre-check, nhưng caller tương lai có thể bỏ qua và vượt cap 500.
- Thêm @Transactional, lock PlayerProfile bằng findByIdForUpdate(), rồi ensureHeroSlots(profile, 1) ngay trong grantHero() trước khi tạo bản thể. Giữ batch pre-check ở Summon/Faction Summon để chặn sớm trước khi trừ vé/tiền.
- Bổ sung @Version cho HeroInstance, HeroShardStash và DuelDiskProfile; Hibernate ddl-auto=update sẽ quản lý cột version khi deploy.
- Thêm integration test bug11SharedHeroGrantEntryPointCannotBypassFiveHundredSlotLimit: tạo đủ 500 bản thể, gọi thẳng grantHero và xác nhận throw, count không đổi.
- CI đầu tiên thất bại do thiếu import HeroInstance/Rarity trong test; đã bổ sung ở commit 9e0ec06f. CI mới đang chạy, chưa kết luận PASS.
- Commits code: 6818cbc2, abc8cd70, 4bcd0b76, 03aeeece, 16dda51b, b2d2e0f8, 9e0ec06f. Docs: bugs.md 08540f2d.
- Chưa chạy concurrency load test hoặc kiểm thử trực tiếp trên production database.

- Follow-up test correction: Guest starter profile already owns 4 heroes, so the first version of the test accidentally created 504 and failed its setup assertion. Test now creates only (500 - existingHeroes), reaches exactly 500, then direct grant is rejected. CI PASS at code commit 714c1952, run 49479449095 (test job success).

- Optimistic version columns được khai báo với default 0 để tránh thêm cột NOT NULL không có default trên bảng đã tồn tại khi Hibernate ddl-auto=update. CI xác nhận tại commit 5595b597: 87 tests, 0 failures, 0 errors (run 49479834037).


## 2026-12-15 — GPT — Bootstrap and guild shared-state concurrency
- BUG-12: `getOrCreateDefaultPlayer()` used local session synchronization but did not acquire a DB row lock before `ensureEpic6Backfill()` for authenticated profiles, existing session Guests, or fallback Guest. Added `findByIdForUpdate()` at each existing-profile entry point so count-then-create starter backfills are serialized across application instances.
- `InventoryService.getInventory()` changed from `@Transactional(readOnly = true)` to `@Transactional`: it calls bootstrap, which can update last-active/backfill state and now performs a pessimistic lock. This avoids running the locking bootstrap query inside a read-only transaction.
- Added `bug12RepeatedBootstrapDoesNotDuplicateStarterBackfill`; after correcting table name `artifact_instances`, CI passed at `1de954a2`: 88 tests, 0 failures, 0 errors (run `49481420922`).
- BUG-13: added `GuildRepository.findByIdForUpdate()` and applied Guild row locks to join, leave, check-in, donation, and Guild Boss battle. This serializes shared guild aggregate changes across different players. Retained Guild `@Version` as a secondary guard. Lock order is player then guild.
- Code commits: `2e96ef2d` (bootstrap), `316dad42` (backfill test), `98d6aa2a` (inventory transaction mode), `ca310c87` (Guild repository lock), `68d29570` (Guild service lock), `1de954a2` (test table correction). Docs commit: `316421de`.
- CI PASS for combined code state at `1de954a2`, run `49481420922` (88 tests, 0 failures, 0 errors).
- Remaining: no multi-instance bootstrap stress test, no concurrent multi-player Guild Boss/join load test, and no production database verification yet.


## 2026-12-15 — GPT — Friendship gift cross-player row race
- BUG-14: `sendGift()` and `claimGifts()` previously locked different PlayerProfile rows but both updated the same Friendship row (`giftSentDate` / `giftUnclaimed`), allowing a stale write/lost gift under concurrent sender-recipient activity.
- Added `FriendshipRepository.findByPlayerIdForUpdate()` for sender's outgoing rows and `findByFriendIdAndGiftUnclaimedTrueForUpdate()` for recipient's pending gift rows; wired both into SocialService gift flows.
- Added `@Version` default 0 to Friendship as a secondary optimistic guard.
- Code commits: `16dc475b` (repository row locks), `57950afb` (Friendship version), `6051bdf5` (SocialService wiring). `bugs.md` updated at `5ce3ebc0`.
- CI PASS for code commit `6051bdf5` at run `49481885332`; social integration flow and all tests passed.
- Remaining: no concurrent sender/recipient stress test; existing Group3SocialApiIntegrationTest covers the ordinary send/claim flow.

## 2026-12-15 — [claude] v2-classic: màn trận đánh gốc
- `static/classic/screens/battle.js`: UIFight gốc + Spine 3.5 tướng gốc phát lại `BattleReportDto` (att/skill/ultimateskill/behit/death/win, mốc trúng đòn từ sự kiện Spine faqi_/chufa_), số sát thương, thanh máu, hiệp, ×2/Bỏ qua/Thoát, kết quả UIWin (MVP + phần thưởng) / UILose (máu còn lại).
- `static/classic/core/hero-map.js`: bảng tạm tướng backend → mẫu Spine gốc.
- `main.js`: nút Ra Trận (`Button_btn_func9`) → `GET /api/campaign/idle-battle`.
- `spine-viewer.js`: bỏ qua attachment thiếu vùng atlas.
- `docs/CLASSIC_PROGRESS.md`: báo cáo tiến độ.
- Kiểm tra: ESLint sạch, esbuild bundle sạch, chạy Chrome headless với báo cáo trận 5v5 sinh từ CombatEngineService.

## 2026-12-15 — [claude] v2-classic: hiệu ứng chiêu gốc trong trận
- `art-src/tools/hvbv_classic_effects.py` → `hvbv-pack/classic/effects.json` (local, gitignore): TAB_EffectPerfor của 95 tướng (khởi phát, trúng đòn, di chuyển, màn tối, cắt cảnh).
- `screens/battle.js`: hiệu ứng Spine `res/seffect`, nhịp trúng đòn theo sự kiện faqi/chufa/qishou (chia sát thương nhiều nhịp), di chuyển WhetherMove + SkillOffset, màn tối + cắt cảnh tuyệt kỹ, rung màn hình shakestart_N, tỉ lệ 0.3 như Hero.lua.
- Kiểm tra: ESLint/esbuild sạch; Chrome headless với Spine + hiệu ứng thật Gilgamesh/Kirito.

## 2026-12-15 — [claude] v2-classic: đi ải, Anh Hùng, trang bị, thiên phú, ấn ký
- `engine/spine-stage.js`: tách sân khấu Spine dùng chung (trận đánh + treo máy).
- `screens/hook.js`: UIHook (nền chạy, đội hình đánh quái), khiêu chiến ải thật, UIHookReward, UIFastFighting.
- `screens/heroes.js`: UIMyHeroBag + UIMyHero (Dưỡng / Trang bị + Ấn Ký / Thiên phú), UIMyHeroEquip, mặc nhanh.
- `engine/csb-ui.js`: popup gốc có Panel_action trong suốt → hiện dần.
- Bố cục xuất thêm (local): UIMyHeroBag, UIMyHeroEquip, UIHookReward, UIFastFighting, UILine, ItemHero, UITipsEquip, UIReward.
- Kiểm tra: ESLint/esbuild sạch; thao tác thật trên server local của người dùng (qua ải 1-1, lên cấp, mặc trang bị, lĩnh hội thiên phú, mặc ấn ký), không lỗi JS.

## 2026-12-15 — [claude] v2-classic: Bày trận (UILine) + Thức tỉnh
- `screens/line.js`: UILine — sân Spine 9 ô, trận hình backend, chọn tướng, Tự xếp, Lưu (PUT /api/formation); mở từ Ra Trận và Anh Hùng.
- `screens/hook.js`: nạp lại đội chạy sau khi lưu đội hình.
- `screens/heroes.js`: trang Thức tỉnh (Panel_star_up) với tự chọn phôi.
- Kiểm tra trên server local: đổi trận hình, lưu đội hình, mở Thức tỉnh (báo thiếu phôi đúng); không lỗi JS.

## 2026-12-15 — [claude] v2-classic: tên tướng gốc + Triệu hồi
- `core/hero-map.js`: tên gốc từ heroes.json; `core/state.js` đổi tên sau mỗi lần nạp state; `battle.js` đổi tên đơn vị trong báo cáo trận.
- `screens/summon.js`: UICall + UIObtain (xuất thêm UICall, UICallShowTips, UIObtain vào pack local).
- Kiểm tra trên server local: tên hiện Shana / Asuka Langley / Kirito / Ayanami Rei; triệu hồi cao cấp miễn phí ra Angewomon; không lỗi JS.

## 2026-12-15 — [claude] v2-classic: Bảo Khí + cường hoá trang bị
- `screens/heroes.js`: trang Bảo Khí (Panel_treasure), popup chọn dùng chung trang bị / Bảo Khí, nút Cường hoá / Rèn / Thăng sao cho món đang mặc.
- Kiểm tra trên server local: mặc nhanh Bảo Khí (kích hoạt bộ 2 món), cường hoá vũ khí +0 → +1; không lỗi JS.

## 2026-12-15 — [claude] v2-classic: bản đồ chương (UIMap / UIMapDes)
- `screens/map.js`: bản đồ chương gốc + danh sách ải + chi tiết ải → khiêu chiến ải bất kỳ đã mở; `hook.js`: nhãn ải mở bản đồ, `challenge(stageNumber)`.
- Bố cục xuất thêm (local): UIMap, UIMapDes, UIChapterRewardBox.
- Kiểm tra trên server local: mở bản đồ, chương 1–3 hiện đúng tiến độ, mở chi tiết ải 1-5 BOSS; không lỗi JS.

## 2026-12-15 — [claude] v2-classic: dùng vật phẩm trong Túi
- `screens/itemtips.js`: UITipsItem cho vật phẩm (Dùng → /api/inventory/open, hỏi tướng / bộ trang bị / loại Ấn Ký / bộ Bảo Khí / tướng 5★ khi cần), ghép tướng từ mảnh.
- `screens/bag.js`: bỏ chuyển lệnh sang giao diện cũ; mảnh tướng dùng ảnh đầu + tên gốc.
- Kiểm tra trên server local: mở Rương Trang Bị Lam/Tím (rương biến mất khỏi túi), Rương Chọn 25 Mảnh hiện hộp chọn 5 tướng tên gốc (huỷ, chưa dùng); không lỗi JS.

## 2026-12-15 — [claude] v2-classic: Nhiệm vụ, Thư, Tiệm
- `screens/misc.js`: UIDaily (nhiệm vụ ngày/tuần/thành tựu), UIMail, UIShop; `main.js`: nút Tiệm / Nhiệm vụ ở Thành Chính, nút tròn Nhiệm vụ / Thư cạnh phải.
- `engine/icon-pack.js`: `emojiIconKey`; `engine/csb-ui.js`: đưa Panel_aciton lệch màn về giữa.
- Bố cục xuất thêm (local): UIDaily, UIMail, UIShop.
- Kiểm tra trên server local: nhận 1 nhiệm vụ ngày, mở 3 thư, mở tiệm 6 món; không lỗi JS.

## 2026-12-15 — [claude] v2-classic: Phúc lợi (điểm danh tân thủ + Giftcode)
- `screens/misc.js`: `openWelfare` dùng UIWelfareTitleSign; nút Phúc lợi cạnh phải. Bố cục xuất thêm (local): UIWelfareTitle, UIWelfareTitleSign.
- Kiểm tra trên server local: điểm danh ngày 1 (đã nhận 1/7); không lỗi JS.

## 2026-12-15 — [claude] v2-classic: cấp người chơi tạm thời 200
- `academy.dev.player-level` (mặc định `${ACADEMY_DEV_PLAYER_LEVEL:200}` trong application.properties; @Value mặc định 0 nên test không bị ảnh hưởng): PlayerBootstrapService nâng cấp người chơi lên tối thiểu mức này mỗi lần nạp hồ sơ → mở mọi chức năng khoá theo TAB_OpenShow.
- CampaignService: qua ải lần đầu không còn hạ cấp người chơi (`max(cấp hiện tại, 1 + ải/2)`).
- Cần khởi động lại server. Đặt `ACADEMY_DEV_PLAYER_LEVEL=0` để tắt.

## 2026-12-15 — [claude] v2-classic: Đấu trường (UIArena)
- `screens/arena.js`: UIArena (Khiêu chiến / Xếp hạng / Thưởng ngày), trận dùng battle.js; nút Button_arena ở Thành Chính. Bố cục xuất thêm (local): UIArena, UIArenaMain.
- Kiểm tra trên server local: mở 3 thẻ, 3 đối thủ, 7 dòng xếp hạng, 7 rương mùa; chưa đánh trận (hết vé); không lỗi JS.


## 2026-12-15 — GPT — Classic: tích hợp Bang Hội giai đoạn 1
- Đọc Lua gốc `UIGuildHome.lua` / `UIGuildHall.lua` để xác nhận điểm vào, các nút và luồng Bang; đối chiếu `GuildApiController`, `GuildService`, `GuildOverviewDto`, `GuildBossBattleReportDto` và `GameApi`.
- Thêm `screens/guild.js`: dùng nền CSB gốc `UIGuildHome/UIGuildHall`, hiển thị danh sách Bang, tạo/gia nhập/rời Bang, điểm danh, cống hiến vàng/kim cương, nghiên cứu kỹ năng theo vai trò, tiệm Bang và đánh Boss phát lại bằng `playBattle()`.
- Nối chức năng `UIGuildHome/UIGuildHall` từ `TAB_OpenShow` trong `main.js`; đóng overlay Bang khi chuyển màn.
- Cập nhật `docs/CLASSIC_PROGRESS.md`. Các popup con vẫn là overlay HTML tạm; chưa thay bằng CSB gốc `UIGuildBuild/UIGuildBoss/UIGuildSkill` và cần tiếp tục khớp từng node/hiệu ứng.
- Verification: đối chiếu DTO/API và trường `bossDefeated`; chưa chạy Maven/ESLint hoặc browser E2E trong môi trường này. Cần chạy local với `hvbv-pack` đã export và kiểm tra tạo/gia nhập, cống hiến, Boss, thoát/chuyển màn.


## 2026-12-15 — Battle playback: Thần Khí và Duel Disk

- Ưu tiên gameplay theo yêu cầu: tiếp tục rà luồng combat trước các màn xã hội/phụ.
- Sửa `classic/screens/battle.js`: phân biệt sự kiện Thần Khí/Duel Disk theo HP trước và sau khi áp dụng.
- Hồi máu hiển thị số xanh; sự kiện tạo khiên/buff/giảm hồi chiêu không còn bị hiểu nhầm là sát thương; sự kiện gây sát thương vẫn hiển thị damage như cũ.
- Chưa chạy browser E2E hoặc kiểm thử trực tiếp trong game; cần kiểm tra thực tế cả Thần Khí hồi máu/tạo khiên và Duel Disk (Winged Kuriboh, Stardust Dragon).

- Rà sâu hơn phần kết quả chiến đấu: renderer giờ lấy chênh lệch HP/khiên thực tế để hiển thị damage, heal và shield; sửa thêm lỗi MVP cộng cả DoT tự gây/buff đồng minh vào sát thương cá nhân. Duel Disk hồi máu/tạo khiên và passive shield cũng không còn hiện nhầm thành damage.

- Backend gameplay fix: `CombatEngineService.isPlayerDamageAgainstEnemy()` now counts player Duel Disk attack events (actor tag `DUEL:...`) against enemy targets. This corrects World Boss daily damage totals and milestone progression. Added a JUnit regression test verifying enemy damage is counted while an allied Duel Disk heal is not.

## 2026-12-16 — GPT — Classic: hiển thị trạng thái buff/debuff trong trận
- `battle.js`: thêm dải biểu tượng trạng thái cho từng tướng; map đủ các `StatusEffectType` backend (buff, khống chế, DOT, giảm chỉ số, cấm hồi, khiên...).
- Đồng bộ từ `targetStatuses` và `actorStatuses` trên cả luồng sự kiện thường (`applyResult`) lẫn các nhịp đánh gom (`makeHitter`), nên trạng thái cập nhật ngay khi hiệu ứng được áp dụng/thanh tẩy; tooltip hiển thị tên trạng thái.
- Chỉ đọc trạng thái từ `BattleEventDto`, không tự suy đoán hiệu ứng hoặc thay đổi luật chiến đấu/backend.
- Chưa chạy Maven/ESLint hoặc kiểm tra trực tiếp trên trình duyệt trong phiên này; cần kiểm tra hiển thị với trận có buff, debuff, khiên và thanh tẩy.

## 2026-12-16 — GPT — Classic: khôi phục hiệu ứng cảnh trong trận
- Đối chiếu trực tiếp `src/.../app/fight/Hero.lua` (`startEffect`) với `TAB_EffectPerfor` và extractor `hvbv_classic_effects.py`.
- `battle.js`: runtime bắt đầu phát `pf.scene` (`u_SceneEffectId`) bằng Spine effect, đúng animation index và z-layer; hỗ trợ vị trí mặc định giữa màn hình, tâm phe địch (mode 3), tâm sân (mode 4), tâm phe thi triển (mode 5), trước cột mục tiêu (mode 6), `SceneEffectIdOffset` và `SceneReversal`.
- Không thêm tài nguyên vào Git; vẫn tải `seffect` từ thư mục game cục bộ qua `/classic-game/**`.
- Đã sửa vị trí mode 3 sau khi rà lại hướng phe; chưa chạy kiểm thử trình duyệt vì không có runtime APK/asset local trong phiên này.

## 2026-12-16 — GPT — Classic: khôi phục đạn bay theo TAB_EffectPerfor
- Đối chiếu `Hero.lua:orbEffect` và `Hero.lua:getBeHitPos`; extractor `hvbv_classic_effects.py` nay xuất thêm `OrbType`/`OrbEffect` vào effects.json cục bộ.
- `SpineStage.addEffect` hỗ trợ animation loop mà không tự kết thúc ở event complete của mỗi vòng.
- `battle.js`: OrbType 1 bay theo đường cong parabol, OrbType 2 bay thẳng; sát thương/HP chỉ cập nhật khi projectile tới mục tiêu, vẫn giữ kết quả backend nếu asset đạn thiếu. Sửa mapping HitEffectType: 1 thân, 2 chân, 3 đầu theo Hero.lua.
- OrbType 3 (liên hoàn) và 4 (nảy) chưa triển khai; điểm xuất phát hiện dùng vị trí xấp xỉ trên actor thay vì event attachment chính xác từ `g_animation_config`.
- Chưa chạy browser test do thiếu thư mục APK local trong phiên; cần chạy lại `python3 -I art-src/tools/hvbv_classic_effects.py <game/assets> src/main/resources/static/assets/hvbv-pack` để tái sinh effects.json cục bộ sau khi cập nhật extractor.


## 2026-12-16 — GPT — Classic: dựng lại roster Học Viện từ APK
- Đối chiếu `TAB_Hero` (97 cấu hình), `TAB_Shero` (139 skin/model entries; 131 model skin đủ Spine), toàn bộ các chunk `TAB_Skill` và các bảng `datai` (334 kỹ năng chính + 3 kỹ năng viện quân của Rimuru, 332 icon chính). Xác định model Spine theo skill ID đầu tiên trong `u_SkillID`, tránh lỗi ánh xạ bằng `heroId * 10 + 1` (ví dụ Boss Guild và các hero alias).
- Tạo `src/main/resources/static/classic/data/hero-catalog.json` với đủ 97 tướng, tên/mô tả Việt hóa khi có, class/race/star/quality, skill IDs, skill names/descriptions/icons, model ID, trạng thái asset và skin variants.
- Đổi Học Viện Classic sang catalog APK, không dùng danh sách 19 template BE. Thêm lọc 7 nút theo HeroRace (nút 6 = tất cả), preview Spine idle, kỹ năng gốc và chọn skin Spine trong popup.
- Audit tài nguyên: 95/97 có Spine; 96/97 có ảnh đầu và ảnh vẽ. Boss Guild thiếu model/ảnh; Gojo Satoru thiếu Spine. 12408 và 2B cùng dùng model 114071 đúng theo TAB_Hero.
- Cập nhật `hvbv_classic_data.py` để xuất catalog cùng schema ra local pack và static client, giữ cả record thiếu tài nguyên để không biến mất khỏi Học Viện.
- Chưa runtime-test trong trình duyệt; phần preview phụ thuộc cấu hình `academy.classic.game-dir` trỏ tới thư mục APK đã giải nén. Các action BE (level/equip/star/formation/battle roster) chưa được migrate sang heroId gốc.


## 2026-12-16 — GPT — Classic: fallback rõ ràng cho tướng thiếu ảnh/Spine
- Tiếp tục roster độc lập 97 tướng APK trên `v2-classic`; không dùng card của roster BE.
- Card tướng nay có placeholder chữ viết tắt nếu cả ảnh đầu/ảnh vẽ không tồn tại hoặc ảnh lỗi tải; màn chi tiết cũng có placeholder riêng cho trường hợp thiếu ảnh vẽ, đồng thời giữ nguyên hồ sơ kỹ năng.
- Khi Spine load thành công, placeholder và ảnh vẽ được ẩn để chỉ còn stage animation.
- CI của commit roster trước đó thất bại tại `Epic13BApiIntegrationTest.clientConfigOnlineMailMainQuestAndProfile`: endpoint nhận thưởng online trả 409 "Cần online đủ 5 phút." thay vì 200. Đây là lỗi kiểm thử backend hiện hữu, không liên quan thay đổi giao diện roster; chưa sửa test/luật online để tránh thay đổi gameplay ngoài phạm vi.
- Chưa chạy browser/E2E vì môi trường hiện tại không có APK assets local. Cần kiểm tra Boss Guild (không có ảnh/Spine) và Gojo Satoru (có ảnh, thiếu Spine) khi chạy với `ACADEMY_CLASSIC_GAME_DIR`.


## 2026-12-16 — GPT — Classic: preview animation gốc theo SkeletonData
- Màn chi tiết tướng gốc tự liệt kê chính xác các animation name có trong Spine `SkeletonData`; người dùng có thể bấm từng animation để preview trực tiếp.
- Không hard-code các tên như attack/skill/ultimate vì mỗi model APK có thể đặt tên khác nhau; loop chỉ bật cho tên có dấu hiệu holdon/idle/stand/loop, animation còn lại phát một lần.
- Thêm sequence token để kết quả tải model/skin cũ không ghi đè lựa chọn mới khi người dùng chuyển skin liên tục.
- Cần browser-test với model có nhiều animation và model chỉ có idle; chưa xác nhận bằng APK local trong phiên này.
