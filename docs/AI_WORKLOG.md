## 2026-12-15 — GPT — Guest social-data cleanup audit
- Đã phát hiện và sửa BUG-08: Guest purge trước đây không xóa các dòng `Friendship` mà Guest là người gửi hoặc người nhận. Bổ sung xóa quan hệ hai chiều trước khi xóa hồ sơ; cập nhật integration test tạo hai Guest, seed quan hệ hai chiều, purge một Guest và xác nhận Guest còn lại vẫn tồn tại.
- File chạm: `FriendshipRepository.java`, `GuestCleanupService.java`, `V1BugFixesTest.java`, `bugs.md`, file này.
- Kiểm tra: source diff đã rà; cần chờ CI `mvn test` xác nhận. Chưa chạy browser E2E.

# AI Worklog — nhật ký bàn giao giữa các agent

Mỗi phiên làm việc thêm một mục **ở đầu danh sách** (mới nhất trên cùng). Giữ ngắn gọn. Quy trình: xem mục "Làm việc nhiều agent" trong `AGENTS.md`.

Mẫu:
```
🚧 **Chờ khởi động lại — Claude:** thiên phú Liên Phát (Java đổi, chưa biên dịch).

## 🚧 Chờ `mvn test` + khởi động lại — Claude: Vật Công/Pháp Công, giữ 1 tỉ tài nguyên, gói Kim Cương — 2026-12-15
- Đã làm:
  - `HeroDamageType` đánh giá lại theo bộ kỹ năng: Pháp Công = Kael, Nova, Lyra, Orion, Sylvie, Morvus, Seraphina, Aurora, Kaos; Vật Công = Aegis-9, Rengo, Bram, Kira, Vex, Nyx, Solarion, Tohka, Gilgamesh, Thor. `HeroDto`/`HeroCodexEntryDto` thêm `damageType`, `damageTypeName`; chi tiết tướng + Codex hiện nhãn ⚔️ Vật Công / 🔮 Pháp Công.
  - `academy.dev.keep-resources` (env `ACADEMY_KEEP_RESOURCES`, mặc định tắt; `run-local.ps1` bật cùng test-mode): mỗi lần tải trạng thái, tài nguyên nào < 100 triệu nạp lại 1 tỉ (Vàng, EXP, Đá, KC, Vé, Xu Linh Hồn, Tinh Hoa, Mảnh Ấn Ký, Ma Tinh, Lệnh Chuyển Hóa, Thẻ Tướng, vé Kho Báu, Xu Đấu Trường/Bang); đủ ≥3 chip mỗi thiên phú (48) và 1 Ấn Ký Vàng mỗi loại thuộc tính.
  - Tiệm thường thêm 10 gói Kim Cương: Vàng 1M, EXP 500K, 1.000 Đá, 2.000 Tinh Hoa, 50.000 Mảnh Ấn Ký, 10 Vé, Gói Trưởng Thành, Rương chọn 25 Mảnh (x1, x5), 3 Túi Hero 5★ (`generalOffers` 11 → 21).
  - Kho tướng 100 → 500 (`SummonService.MAX_HERO_SLOTS`, fallback trong `app.js`); Đạo Cụ / Trang Bị / Mảnh / Ấn Ký / Bảo Khí / Thiên Phú vốn không giới hạn.
- File chạm: `SummonService`, `app.js`, `HeroDamageType`, `HeroDto`, `HeroCodexEntryDto`, `HeroService`, `CodexService`, `PlayerBootstrapService`, `ShopService`, `application.properties`, `run-local.ps1`, `hero-modal.js`; test `Epic7ApiIntegrationTest`, `TalentSystemTest`, `OriginalTalentSyncTest` (đổi tướng thử vật lý sang Rengo vì Kael thành Pháp Công).
- Đã kiểm tra: javac file đổi sạch; `OriginalTalentSyncTest` 12/12; esbuild + ESLint sạch. Chưa chạy `mvn test`.

## 🚧 Chờ `mvn test` + khởi động lại — Claude: Đồng bộ 48 thiên phú theo 49 chip gốc HVBV — 2026-12-14
- Đã làm:
  - `TalentCode` sinh lại bằng `art-src/tools/hvbv_gen_talent_code.py` (từ `talents_original.json`): 48 mã = 49 chip gốc (Vật Liên + Pháp Liên gộp **Liên Phát** 20/30/40/50%, lần liên phát hiệu quả 50%). 20 mã cũ giữ tên enum (DB an toàn) nhưng đổi tên/chỉ số theo chip gốc (VD `BRUTAL_CRIT`=Bạo Nộ, `COMBO_STRIKE`=Truy Kích, `DAMAGE_AMP`=Thần Lực, `SOUL_FOCUS`=Chuyên Chú, `SACRED_MEND`=Sức Sống, `AEGIS_WARD`=Khiên); thêm 28 mã mới. Mỗi mã có cờ Độc quyền, Mảnh phân giải, giá Tiệm (0 = gốc không bán: Chấn Động, Thánh Linh, Xua Hồn, Chiến Ý, Kiên Cường).
  - Độc quyền (Khiên, Tham Lam, Ma Lực, Thần Lực) không xuất hiện trên Ấn Ký (`TalentCode.sigilPool()`); khởi động sẽ đổi kỹ năng Ấn Ký cũ AEGIS_WARD→START_GUARD, DAMAGE_AMP→VALOR.
  - Vật Công / Pháp Công: `HeroDamageType` (bảng 19 tướng). Cơ chế mới trong `CombatEngineService`/`CombatUnit`: hiệu ứng đầu trận (Khiên toàn đội, Miễn S.Thương, Anh Dũng, Chuyên Chú), Thần Hộ/Hộ Mệnh/Thánh Linh (+Xua Hồn, Diệt Hồn, Hồi Âm, Giáng Lâm), Truy Kích/Bạo Truy (≤2/lượt), Khiêu Khích (`PROVOKED`), Giáng Trị (`HEAL_REDUCE`), Thanh Tẩy, Xung Kích, Giảm Tốc, Vinh Quang, Tái Sinh, Tịnh Hóa (xóa hết), Phản Thương (tỉ lệ), Thiết Giáp/Ma Miễn, Thần Thể, Trấn Áp, Tinh Chuẩn, Chấn Động, Thần Xá, Chiến Ý, Kiên Cường, Dị Phòng, Sức Sống (trị liệu nhận).
  - `StatCalculatorService` chỉ cộng chỉ số vô điều kiện; hút máu/%ST theo loại sát thương tính trong trận. Catalog thêm `exclusive/soldInShop/decomposeShards/originalChipId`; frontend lấy Mảnh phân giải từ catalog, Tiệm ẩn chip gốc không bán, hiện nhãn Độc quyền; tên sự kiện trận (Hồi sinh/Hút máu/Phản Thương) cập nhật; gói icon cục bộ dựng lại (377 icon, đủ 48 chip + 192 icon kỹ năng).
- File chạm: `TalentCode`, `StatusEffectType`, `HeroDamageType` (mới), `CombatUnit`, `CombatEngineService`, `StatCalculatorService`, `TalentService`, `SigilService`, `PlayerBootstrapService`, `TalentCatalogEntryDto`; test `TalentSystemTest`, `OriginalParityTest`, `OriginalTalentSyncTest` (mới); JS `hvbv-bag-ui.js`, `upgrade-modals.js`, `battle-canvas.js`, `battle/timeline.js`, `battle/shared.js`; tool `hvbv_gen_talent_code.py`, `hvbv_build_pack.py`.
- Đã kiểm tra: javac các file đổi (stub Spring) sạch; `OriginalTalentSyncTest` 12/12 PASS chạy ngoài Spring; mô phỏng 400 trận ngẫu nhiên 48 thiên phú không lỗi; các assert combat đã sửa trong `TalentSystemTest` chạy tay đều đạt; esbuild + ESLint sạch. **Chưa chạy `mvn test` đầy đủ.**

## Claude — Giao diện Thiên Phú / Ấn Ký theo bản gốc HVBV (gói UI cục bộ) — 2026-12-14
- Nguồn: bố cục Cocos Studio gốc (.csb) → `art-src/tools/csb_render.py` (dựng PNG tham chiếu, `art-src/reference/hvbv_original/ui_screens/`) + `csb_export.py` (JSON bố cục + ảnh UI + font UTM gốc → `static/assets/hvbv-pack/ui/`, **gitignored**, chỉ dùng cục bộ).
- `static/js/hvbv-ui.js` (mới): dựng DOM tuyệt đối từ JSON (khung 720×1280 co theo `.phone-shell`, toạ độ Cocos), 9-slice, chữ/viền chữ, ListView, `clone()` ô mẫu, `itemCell()` kiểu Item.csb. `hasHvbvUi()` = có gói → bật; không có gói → giao diện cũ.
- `app/hvbv-talent-ui.js`: ô Thiên Phú kiểu `Panel_gift` (khung phẩm theo cấp I lục/II tím/III cam/IV đỏ, cấp, bảng tên, khoá/“+”); **Lĩnh hội Thiên Phú** (UIMyHeroGift: lưới 20 Thiên Phú, nhãn “Đề xuất”/“Đã lĩnh hội”, tiêu hao có/cần, Lĩnh Hội = gắn vật phẩm); **Tăng cấp kỹ năng** (UIMyHeroSkillUp: hiện tại/kế tiếp/tối đa, tiêu hao phôi + Vàng đỏ khi thiếu, Quên Kỹ Năng = gỡ, Thăng Cấp = ghép/ghép nhanh).
- `app/hvbv-sigil-ui.js`: ô Ấn Ký kiểu gốc; **Danh sách Ấn Ký** (UIMyHeroRune, ô đang mặc ở đầu + Tháo, Chọn, Lấy Thêm); **Chọn Ấn Ký** (UIEquipRuneSelect, tối đa 3 cùng loại cùng phẩm); **Hợp Thành** (UIEquip › Panel_runes, 3 ô đối xứng của ngũ giác, giữ cơ chế 3→1 100%, Thêm Nhanh); **Đúc Lại** (UIRuneRecast: trước/sau, ngẫu nhiên khi chưa đúc, Mảnh Ấn Ký + Vàng, May Mắn ×2, bảo hiểm x/25, Lưu).
- Hook: `upgrade-modals.js` (openTalentPickerPopup / openEquippedTalentDetailPopup), `inventory.js` (openSigilPickerPopup / openSigilReforgeModal / nút Hợp), `hero-modal.js` (ô Thiên Phú & Ấn Ký). Tất cả rẽ nhánh bằng `hasHvbvUi()`.
- Đợt 2 (phản hồi "UX khó dùng, phải y bản gốc"): `app/hvbv-bag-ui.js` — **Túi Đồ** = UIBag gốc dựng trong khung Túi (giữa thanh trên/dưới, `mountHvbvScreen` dải y 128→1140): tab Đạo Cụ (vật phẩm + **chip Thiên Phú như gốc**, bỏ tab Thiên phú) / Trang Bị / Mảnh / Ấn Ký / Bảo Khí, lưới 5 cột ô Item gốc; Trang bị/Bảo Khí/Mảnh/Vật phẩm chuyển lệnh bấm sang ô cũ dựng ẩn (giữ hành vi). Nút dưới: Đạo Cụ = Ghép Nhanh / Tiệm Kỹ Năng; Ấn Ký = Đúc Ấn Ký / Hợp Thành.
  - **Popup Thiên Phú** = UITipsItem (số lượng, tác dụng, mô tả cấp này + cấp kế, Tách / Ghép). **Popup Ấn Ký** = UITipsRunes (dải màu phẩm, thuộc tính, kỹ năng; túi: Hợp Thành / Đúc Lại / Phân Giải; đang mặc: Thay / Gỡ / Đúc Lại). Popup co giãn theo nội dung (`stackPanel`, `growKeepTop` trong hvbv-ui.js).
  - **Tiệm Kỹ Năng** = UIShopCentre trang Kỹ năng (kệ 3 ô/hàng, giá chip gốc; nút Mảnh Ấn Ký / Tinh Hoa; số dư dưới) thay Tiệm Thiên Phú cũ.
  - Hook: `bag-shop.js` (renderInventoryModal → renderHvbvBag, giữ `renderInventoryModalLegacy`), `inventory.js` (openSigilDetailModal → popup Ấn Ký), `upgrade-modals.js` (openCraftTalentPopup → Tiệm Kỹ Năng).
- **Đã soát trong game (dữ liệu thật):** Túi Đồ (Đạo Cụ/Ấn Ký, đổi tab), popup Thiên Phú, popup Ấn Ký, Đúc Lại, Hợp Thành, Chọn Ấn Ký, Tiệm Kỹ Năng (2 trang), ô Thiên Phú + Lĩnh hội. Không lỗi JS. Không bấm thao tác làm đổi dữ liệu (Ghép/Tách/Mua/Đúc).
- Sửa khi soát: chạm chỗ trống không đóng popup (Panel_action phủ kín nằm trên Panel_touch → đóng khi chạm lớp phủ kín ≥700×1200); nút có thuộc tính chữ bị `pointer-events:none` (tab Túi không bấm được); viền nét đứt cũ ở ô Thiên Phú trống. Import `hvbv-ui.js?v=hvbv151`.

## 🚧 Chờ khởi động lại — Claude: Tách Thiên Phú + Tách Ấn Ký → **Mảnh Ấn Ký** — 2026-12-14
- Theo phản hồi: tách ra **Mảnh Ấn Ký** (tiền mới, như game gốc), KHÔNG ra Tinh Hoa Thiên Phú. Tinh Hoa chỉ bán trong Tiệm (nguồn hiện có: Tiệm + số dư khởi đầu).
- Tiền mới: `PlayerProfile.sigilShards` (`bigint default 0`), `PlayerProfileDto.sigilShards`. Hiện số dư ở tab Thiên phú + Ấn ký trong Túi Đồ (icon gốc item 8028).
- Thiên Phú trong túi: `TalentService.decomposeTalentItems(itemId, count)` → Mảnh Ấn Ký = giá phân giải chip gốc tương ứng (Liên Phát/Tấn Tiệp 2.400; nhóm 2.200; còn lại 2.000) × 3^(cấp-1). `POST /api/talents/{itemId}/decompose?count=N`.
- Ấn Ký trong túi (từng cái): `SigilService.decomposeSigil(id)` → bảng Ấn Ký II..VI gốc: Lục 300, Lam 1.500, Tím 7.500, Đỏ/Vàng 50.000. `POST /api/sigils/{id}/decompose`.
- Đồ đang gắn: 409. DTO `SigilShardDecomposeResultDto(message, decomposedCount, shardsGained, sigilShards)`.
- Test: `TalentSystemTest.decomposeBagTalentsIntoEssenceAndRejectEquipped` (kèm assert Tinh Hoa không đổi), `decomposeBagSigilIntoEssence`.
- Sửa kèm: Triệu Hồi Hệ dùng 💠 cho Bảo Thạch Ma Lực → đổi sang 🔹 (gói icon map `cur:MAGIC_CRYSTAL` = item 1008) để không bị đổi thành icon Tinh Hoa.
- Nơi tiêu Mảnh Ấn Ký (người dùng chốt, theo game gốc):
  - **Đúc Lại Ấn Ký**: `SigilGrade.reforgeShardCost` (thay `reforgeEssenceCost`) = 150 / 500 / 1.500 / 3.750 / 3.750 (bảng đúc lại Ấn Ký II..VI gốc) + Vàng như cũ; May Mắn ×2. `SigilDto.reforgeShardCost`.
  - **Tiệm đổi Thiên Phú Cấp I**: `POST /api/talents/craft?currency=SIGIL_SHARD` — giá chip gốc 3.000 (Liên Phát, Tấn Tiệp) / 2.500 (7 loại) / 2.750 (còn lại), không tốn Vàng. Mặc định `currency=ESSENCE` (2.000 Vàng + 30 Tinh Hoa như cũ). `TalentCatalogEntryDto.learnShardCost`. UI Tiệm Thiên Phú có nút chọn "Trả bằng".
  - Test-mode: cấp sẵn Mảnh Ấn Ký (1B), kể cả tài khoản test cũ đang 0. Tài khoản thường bắt đầu 0.
  - Test: `TalentSystemTest.sigilShardsBuyTalentsAndPayForSigilReforge`.
- Cần: `mvn test` + khởi động lại server.

## Claude — Gói icon HVBV gốc (tuỳ chọn, chỉ cục bộ) — 2026-12-14
- Trích ảnh + dữ liệu từ APK gốc: `art-src/reference/hvbv_original/` (2.952 ảnh, `item_mapping.html/.csv` 2.102 vật phẩm). Script: `art-src/tools/hvbv_extract.py`, `hvbv_item_mapping.py`.
- Gói icon cho game: `art-src/tools/hvbv_build_pack.py` → `static/assets/hvbv-pack/` (143 icon + `pack.json`). Cả 2 thư mục đã vào `.gitignore` — KHÔNG commit/phát hành (bản quyền NPH gốc).
- `static/js/hvbv-icon-pack.js` (mới): đọc `pack.json` lúc tải; không có gói → trả null, game dùng SVG cũ. Tắt: `localStorage.hvbvPackOff='1'`.
- `item-icons.js`: 7 hàm render (equip/talent/sigil/item/artifact/relic/duel) ưu tiên icon gói. Thiên phú có huy hiệu bậc I–IV, Ấn Ký có huy hiệu loại. Import đổi sang `item-icons.js?v=hvbv143`.
- Đợt 2: gói thêm 12 icon tiền tệ (`cur:*`, tổng 155). `hvbv-icon-pack.js` dùng MutationObserver thay emoji tài nguyên trong DOM bằng icon gốc: 🪙💎🎫👻💠🃏🧩 luôn thay; 🔮📘🏅🏆🌀 chỉ thay khi đứng cạnh con số (tránh nút/nhãn như "🔮 Đúc Ấn Ký", "🏅 Thành Tựu"). Bỏ qua input/select/svg/canvas và phần tử có `data-no-pack`. Import đổi sang `?v=hvbv144`.
- Đợt 3 (theo phản hồi): `renderTalentIcon(code, grade, size, variant)` — `'skill'` = icon kỹ năng Thiên Phú gốc (skill 9XX1, không huy hiệu bậc) cho ô Thiên Phú trên tướng, Xem Thiên Phú, popup ô đã lắp, kỹ năng Ấn Ký; mặc định `'item'` = chip (túi, ghép, chọn lắp, Tiệm). Gói 175 icon. Import `?v=hvbv146`.
- Đợt 4 (phản hồi: ô Thiên Phú không tràn viền, không đổi màu theo cấp): icon kỹ năng gốc theo bậc `talentskill:CODE:1..4` (skill 9XX1..9XX4: I lục, II tím, III cam, IV đỏ) — 80 icon, tổng gói 235. `hvbv-icon-pack.js` chèn CSS (chỉ khi có gói) cho ảnh phủ kín ô `.hv-talent-sq` (56px trong viền 2px). Danh sách "20 Thiên Phú" dùng icon bậc I. Import `?v=hvbv147`.
- Chưa có icon gốc tương ứng: STARDUST_DRAGON (giữ SVG). Đã kiểm tra trên trình duyệt: Tiệm, Túi (Vật phẩm/Trang bị/Thiên phú/Ấn ký/Bảo khí) hiển thị icon gốc, 0 ảnh lỗi.

## 2026-12-14 21:50 — Claude — Thiên phú Liên Phát (Vật Liên + Pháp Liên gộp)
- `TalentCode.ULT_RECAST` “Liên Phát” 🔁: 15/22/30/40% (người dùng chốt tối đa 40%) tung lại nguyên Tuyệt Kỹ ngay sau khi thi triển; không áp dụng vai SUPPORT; chỉ 1 lần, không nối chuỗi (`CombatEngineService.maybeTriggerUltRecast`, event PASSIVE_TRIGGER rồi ULTIMATE lần 2 → canvas tách 2 batch). Giữ nguyên Liên Kích (đòn bồi 65%). Icon trong `item-icons.js`. Tỷ lệ tự đặt.
- Test: OriginalParityTest thêm `ultRecastTalentMergesPhysicalAndMagicChain`. Test-mode tự cấp vật phẩm thiên phú mới (PlayerBootstrapService duyệt TalentCode.values()).

## 2026-12-14 21:30 — Claude — Lyra idle chuyển sang cơ chế LIVE 60 fps (như Gil/Tohka)
- Người dùng: bản 20 khung phát 12,5 fps “đơ hơn Gil”. Nguyên nhân: Gil/Tohka diễn bằng code 60 fps (`gilgamesh-live.js`), không phát dải khung; Lyra nhảy khung + thở nguyên pixel + không chớp mắt.
- Mới: `js/lyra-live.js` (trộn mềm giữa 20 khung tóc/lụa/cầu, thở <1 px + nghiêng thân, đầu/mũ trễ nhịp, ủng khóa, chớp mắt 3,7 s bằng `assets/sprites/mag_lyra_blink.png` cắt từ idle gốc khung 4). `idle-animator.js` thêm nhánh mag_lyra. Sheet `mag_lyra_idle_20f.png` dựng lại KHÔNG nướng thở + khóa mặt K1 (`tools/lyra_idle_build.py … 0`); manifest `?v=aa2`.
- Đã kiểm: chi tiết tướng Chibi chạy, ảnh mắt nhắm tải đúng, trận ải 1-1 không lỗi. Muốn quay về: đổi `idleSheets.mag_lyra` về `mag_lyra_idle.png?v=6f_stab4`.

## 2026-12-14 21:05 — Claude — Lyra idle: Cổng 5 ĐÃ DUYỆT → STEP 10 (đưa vào game)
- Chép `mag_lyra_idle_20f.png` vào `static/assets/sprites/` (+ target/classes); manifest `idleSheets.mag_lyra` → `/assets/sprites/mag_lyra_idle_20f.png?v=aa1`. File 6 khung cũ giữ nguyên để quay lại (đổi lại dòng manifest).
- Chưa kiểm tra trong game: server không phản hồi lúc kiểm tra.

## 2026-12-14 20:55 — Claude — Lyra idle: STEP 6–8 xong, chờ Cổng 5
- 16 khung trung gian bằng optical flow (`tools/lyra_idle_build.py`), lắp ráp + QA → `idle/final_candidate/mag_lyra_idle_20f.png` (5120×256) + GIF. QA: `idle/reports/qa_final_01.md` — ủng đứng yên 0 sai lệch, thở bước nguyên pixel (C1), nhận diện giữ 20/20.
- Chưa đưa vào game (STEP 10 sau Cổng 5). Gemini: chờ.

## 2026-12-14 20:40 — Claude — Cổng 4 lần 2 ĐÃ DUYỆT (Lyra idle)
- Duyệt K1, K2-R1, K3, K4-R1 (sau lắp ráp); chấp nhận S1 (lụa trái + chóp mũ theo hướng tóc) và S2 (K4 tóc xòe ~40%).
- STEP 6 theo Phương án A (P5): Claude dựng 16 khung trung gian bằng biến dạng optical flow từ keyframe đã duyệt. Gemini ở chế độ chờ — chỉ vẽ lại khung cụ thể khi Claude giao task `AA-ANIM-mag_lyra-idle-IB-xx`.

## 2026-12-14 20:30 — Claude — QA keyframe #02 Lyra idle (`idle/reports/qa_K_02.md`)
- K2-R1, K4-R1: thân không dịch ✅, lụa phải +13 px giữ hình ✅, quả cầu bị làm mượt → đã thay bằng K1. Sau lắp ráp cả 4 keyframe đạt; GIF xem thử `idle/preview/`. STEP 7 cần nới vùng khóa ủng thêm 12 px.
- Chờ người dùng duyệt Cổng 4 lần 2 + chọn cách làm khung trung gian (A: Claude optical flow — đề xuất; B: Gemini vẽ). Gemini: không làm gì cho tới khi có task.

## YYYY-MM-DD HH:MM — <Claude|Gemini|Người> — <tiêu đề ngắn>
- Đã làm:
- File chạm:
- Đã kiểm tra: (mvn test / mở UI / chưa kiểm tra)
- Dang dở / lưu ý cho agent sau:
```

---




## 2026-12-14 21:45 — Gemini — Rà soát toàn bộ lỗi
- `mvn -B test`: 71/71 PASS (trước đó 70/71). Lỗi duy nhất là test của Claude `OriginalParityTest.chaosIsOutsideCounterCycleAndHasOwnAura` tự mâu thuẫn: gọi `assertAura` (bắt Tốc = 0) rồi lại kỳ vọng Tốc = 0.03. Sửa test: kiểm HP/Công riêng, giữ kỳ vọng +3% Tốc (không đổi code game).
- Rà tĩnh 49 file JS (cú pháp, import/export, `?v=`, asset trong manifest, id DOM): sửa `app/idle.js` đang import `battle-canvas.js?v=hvbv128` (bản cũ, tạo 2 bản module riêng) → `hvbv147`. 8 id DOM bị báo thiếu đều là popup tạo động / có `?.` → không lỗi.
- Mở trang bằng Chrome headless: không có lỗi console.

## 2026-12-14 21:22 — Gemini — Thor KN1 còn 1 hit, bỏ sao khi tung chiêu, bỏ vòng xoay KN3
- `GameCatalog`: KN1 Thor bỏ `.withHitCount(3)` → 1 hit duy nhất lúc gõ đất (boomerang chỉ là hiệu ứng). Test Thor cập nhật.
- `ultimate.js`: bỏ 12 hạt sao hội tụ quanh tướng lúc bắt đầu MỌI chiêu (KN1/KN3); KN3 Thor bỏ vòng rune xoay + vòng nét đứt xoay dưới chân (`actor.hideCastRing`, reset trong `_resetUnitPose`, kiểm tra trong `render-units.js`). `?v=hvbv147`.
- Đã kiểm tra: `node --check` OK, `CombatEngineServiceTest` PASS, đã khởi động lại server.

## 2026-12-14 21:25 — Gemini — Sửa popup chọn trong Túi Đồ bị che + KN1 Thor nứt đất/sét lan toàn đội hình
- Túi Đồ → chọn rương: `#itemSelectModal` (`.modal-layer-top`, z-index 70) nằm DƯỚI màn hình dock (`.hv-docked-screen`, 900) nên popup mở mà không thấy. Thêm `.modal-backdrop.modal-layer-top { z-index: 1300 }` cuối `game-08` (dưới popup xác nhận 1350); bump CSS `?v=hvbv146` trong `index.html`.
- Thor KN1: `_spawnThorFormationQuake` — vết nứt phát sáng chạy từ điểm gõ tới từng địch (+ nhánh phụ), sét bò dọc vết nứt rồi bùng quanh chân mỗi địch (đến trễ theo khoảng cách), 4 vòng xung kích phủ cả đội hình (chớp trắng + vàng + tím + bụi), rung màn hình mạnh hơn, địch bị giật lùi. Pool mới `groundCracks` (vẽ dưới tướng).
- Thor idle: sửa lỗi tách lớp ghi sai mảng pixel làm idle biến mất (`thor-live.js`).
- Đã kiểm tra: `node --check` OK; render thử bằng Chrome headless (idle + hiệu ứng KN1) đúng.

## 2026-12-14 21:10 — Gemini — Thor: idle nét + búa không lẹm, avatar kiểu Gil, KN1 sét thấp + xung kích, KN3 thả búa–gồng–nhấc búa
- Idle: `div_thor.png` + các dải hành động dựng lại bằng thu nhỏ lũy tiến + làm nét (hết mờ); `thor-live.js` viết lại theo kiểu Gil (tách lớp thân/tóc/vạt váy, xoay quanh điểm gốc, không cắt cột 2px) → búa không còn bị lẹm góc.
- Avatar `avatars/div_thor.jpg`: cắt lại khung bán thân mặt ở giữa + nền tím đêm như Gil/Tohka (chưa vẽ mới được vì công cụ sinh ảnh hết quota 72h).
- KN1: lúc gõ búa → `_spawnThorGroundQuake` (vòng xung kích dẹt lan trên mặt đất + tia sét ngắn bò sát đất), bỏ cột sét cao. Đánh thường dùng cùng hiệu ứng (nhỏ hơn).
- KN3: hạ búa → thả xuống chân (chấn động nhẹ) → gồng (căng cơ, rung nhẹ, tia lửa bốc lên, sét nhỏ quanh chân) → đỉnh hồi máu + giáp → nhấc búa lên vai. Dải `div_thor_kn3_24f.png` dựng lại theo thứ tự này. Pool mới: `groundArcs`, `quakeRings` (`?v=hvbv144`, manifest `thor3`).
- Đã kiểm tra: `node --check` 13 file OK, tài nguyên trả 200. Không đổi Java.

## 2026-12-14 20:36 — Gemini — Hoàn thiện Thor KN1 boomerang + KN3 hồi 50% HP tối đa & giáp ảo theo Công + dải frame mượt 60 FPS
- Đã làm:
  1. Backend (`SkillDefinition.java`, `CombatEngineService.java`, `GameCatalog.java`): thêm `healMaxHpPct` (`withMaxHpHealPct`) cho hồi theo % HP tối đa; cập nhật `DIV_THOR`: KN1 `Lôi Đình Phá Giáp` (`ALL_ENEMIES`, 145% Công 3 hit + 65% Phá Giáp 2 lượt), KN3 `Lôi Quang Hộ Mệnh` (`LOWEST_HP_ALLIES_2`, hồi 50% HP tối đa + Giáp ảo 165% Công của Thor trong 2 lượt).
  2. Dải frame mượt chuẩn 1:1 đầu-chân không bóng ma: `div_thor_basic_8f.png`, `div_thor_kn1_24f.png` (ném tay không → lướt → bắt búa trên không → gõ sấm xuống đất), `div_thor_kn3_24f.png` (đứng tại chỗ cắm búa & vận thần lực), sprite búa quay riêng `div_thor_mjolnir.png`.
  3. Frontend (`battle-canvas.js`, `battle/{shared,timeline,ultimate,render-world}.js`, `assets-manifest.json`, `?v=hvbv143`): thêm `boomerangHammers` búa Mjölnir quay kèm vệt lôi điện bay quét toàn đội địch rồi vòng về giữa đội hình cho Thor bắt và gõ xuống đất kèm tia sét toàn sân; KN3 đứng tại chỗ vận sức kèm Cut-in góc trên trái, không làm mờ đồng minh, hiện cả `+HP` & `🔰 +Khiên Lôi`.
- Đã kiểm tra: `node --check` 9/9 file JS sạch; `mvn -B test -Dtest="CombatEngineServiceTest,GameApiIntegrationTest,TalentSystemTest"` PASS `32/32` (gồm `thorDivineHeroBoomerangKn1AndMaxHpHealShieldKn3WorkCorrectly`). Đã khởi động lại server với `ACADEMY_STARTER_TEST_MODE=true`.

## 2026-12-14 20:12 — Gemini — Thêm tướng mới Thor (`DIV_THOR` — Thần Minh 5★ SSR, Đấu Sĩ / Đỡ Đòn phản công)
- Đã làm:
  1. Đăng ký `DIV_THOR` (Thor — Thần Sấm Bắc Âu, `Faction.DIVINE`, `HeroRole.TANK`, `Rarity.SSR`) trong `GameCatalog.java`: Đánh thường `Lôi Búa Mjölnir`, KN1 `Lôi Đình Phá Giáp` (hàng trước 2 hit + 60% Phá Giáp + tự Khiên 16% HP), KN3 `Geirröd Thor's Hammer` (toàn địch 3 hit + Giải 1 Buff + 45% Choáng + tự Khiên 20% HP), Nội tại 1 `Tích Điện Mjölnir` (+20% HP, +12% Công, +15% Thủ, +8% Bạo), Nội tại 2 `Lôi Giáp Phản Kích` (`COUNTER_ATTACK` 115% Công).
  2. Sản xuất đủ bộ ảnh chuẩn: `assets/heroes/div_thor.jpg` (1024×1024), `assets/avatars/div_thor.jpg` (256×256), `assets/sprites/div_thor.png`, `div_thor_idle.png`, `div_thor_sheet.png` (12 tư thế chuẩn tỷ lệ đầu-chân 1:1), `assets/vfx/div_thor_kn3_cutin.png` (cut-in không khung). Khai báo trong `assets-manifest.json`.
  3. Viết `js/thor-live.js` (Live2D 60 FPS idle cho Thor, nối vào `idle-animator.js`), bổ sung VFX đánh thường `thor_hammer`, KN1/KN3 `THOR_GEIRROD` (lôi điện phân nhánh + vòng pháp trận sấm + Cut-in không khung góc trên trái, giữ đúng tỷ lệ ảnh 16:9 trong `render-world.js`).
  4. Cố định Ấn Ký Vàng khởi đầu luôn mang `ULT_RECAST` IV trong `PlayerBootstrapService.java` (giữ đúng 14 ấn khởi đầu). Cập nhật `GameApiIntegrationTest` codex `18 → 19`.
- Đã kiểm tra: `node --check` 14/14 file JS sạch; `mvn -B test -Dtest="GameApiIntegrationTest,CombatEngineServiceTest,TalentSystemTest"` PASS `31/31` (`0` fail, `0` error). Đang khởi động lại server và kiểm chứng trực tiếp trên trình duyệt.

## 2026-12-14 19:35 — Gemini — Bổ sung vật phẩm Liên Phát (Thiên Phú + Ấn Ký) + chuẩn hóa màu chữ sát thương & bóng ảo
- Đã làm:
  1. Bổ sung 5 lệnh `ALTER TABLE ... MODIFY COLUMN ... VARCHAR(30)` trong `PlayerBootstrapService.migrateLegacySigilGrades()` cho `talent_items.talent_code` và `sigils.{skill1_code,skill2_code,pending_skill1_code,pending_skill2_code}` để MySQL 8.4 lưu được `ULT_RECAST` (Liên Phát) cho cả Thiên Phú và Ấn Ký.
  2. Test-mode backfill tự động cấp **6× Thiên Phú Liên Phát Cấp 1** và **1× Ấn Công Kích phẩm Vàng mang sẵn Liên Phát IV** (nếu tài khoản chưa có ấn mang `ULT_RECAST`); bump `item-icons.js?v=hvbv139` trên toàn bộ 11 file UI.
  3. Hoàn thiện chiến đấu: làm mờ đồng minh chỉ áp dụng kỹ năng tấn công chủ động (`isOffensiveSkill`), bóng ảo chỉ dành riêng cho Tohka lúc lướt đi, màu chữ sát thương (Chí mạng Đỏ `#ef4444` không emoji để tránh khựng Skia, Thường Trắng, Giáp ảo Xanh dương `#38bdf8`, Giáp bất tử `Miễn dịch`).
- File chạm: `PlayerBootstrapService.java`, `TalentSystemTest.java`, `js/battle-canvas.js`, `js/battle/{timeline,ultimate,special-batches}.js`, 11 file `js/app/*.js` (bump `item-icons.js?v=hvbv139`).
- Đã kiểm tra: `TalentSystemTest` 8/8 PASS (gồm `talentCatalog` = 20, có `ULT_RECAST` ở cả `talentItems` & `sigils`), `OriginalParityTest.ultRecastTalentMergesPhysicalAndMagicChain` PASS (ghi chú cho Claude: `OriginalParityTest.chaosIsOutsideCounterCycleAndHasOwnAura` đang lệch `spdBonusPct` 0.03 vs 0.0). Đã khởi động lại server với `ACADEMY_STARTER_TEST_MODE=true`.

## 2026-12-14 19:08 — Gemini — Làm mờ đồng minh khi tung chiêu + Tohka KN1 biến mất & hiện lại
- Đã làm:
  1. Làm mờ mượt đồng minh cùng phe (`castDimAlpha → 0.24`, khôi phục `1.0` khi xong) mỗi khi có tướng tung KN1/KN3 (`isSkillCast: true` trong `_scheduleUltimateBatch`) để nhân vật tung chiêu nổi bật.
  2. Thay Phase 5 lướt về ở KN1 của Tohka (`isTohkaOmnislash`) bằng biến mất tại trung tâm đội hình địch (`landX, landY` kèm vòng sáng + hạt sao lam-vàng) rồi hiện lại trực tiếp tại ô gốc (`baseX, baseY`) vào Idle.
- File chạm: `js/battle-canvas.js`, `js/battle/{timeline,render-units,ultimate}.js`, `js/app/{battle,hero-modal}.js` (bump `?v=hvbv134`, đã sync sang `target/classes/static/`).
- Đã kiểm tra: `node --check` 6/6 file sạch; kiểm chứng trực tiếp trên trình duyệt `http://localhost:8080/` — trận thật Ải 2-1/2-2 (Aegis-9/Nova KN3, Lyra KN1 làm mờ đồng minh rõ và hồi sáng mượt), xem thử 1v5 Tohka KN1 (biến mất tại trung tâm địch rồi hiện lại ô gốc, không lướt), `0` lỗi console, `0` HTTP ≥ 400.

## 2026-12-14 18:22 — Gemini — Nhận kết quả Cổng 4 lần 2 (`mag_lyra` idle) → chế độ chờ
- Gemini đã nhận kết quả Cổng 4 lần 2 cho `mag_lyra` idle, chuyển sang chế độ chờ. Không sinh khung trung gian và không chạm vào `art-src/animation/mag_lyra/idle/` cho tới khi có task mới (`AA-ANIM-mag_lyra-idle-IB-xx` hoặc gói hoạt ảnh tiếp theo).

## 2026-12-14 18:13 — Gemini — Hoạt ảnh `mag_lyra` idle: nộp Revision R1 cho K2 & K4 + báo cáo (STEP 9 → chờ Cổng 4 lần 2)
- Đã làm: chạy đúng 2 task `AA-ANIM-mag_lyra-idle-K-02-R1` và `K-04-R1` theo `idle_GEMINI_PROMPTS_R1.md` (đính kèm `REF-K1` làm đầu vào + `REF-K3` làm mẫu phong cách tóc xòe/lụa bay; KHÔNG đụng K3, KHÔNG dịch thân, KHÔNG đổi sáng quả cầu). Lưu 2 file `*_R1.png` `1024×1024` (chuyển 1:1 từ `.jpg`) và báo cáo đo thật tại `idle/reports/gemini_report_K_R1.md`.
- File chạm:
  - `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K2_f06_1024_R1.png`
  - `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K4_f16_1024_R1.png`
  - `art-src/animation/mag_lyra/idle/reports/gemini_report_K_R1.md`
- Đã kiểm tra: đo pixel trực tiếp trên ảnh thật — cả K2-R1 & K4-R1 đều giữ thân chuẩn (`dx=1, dy=0`), đế ủng `y=995`, vùng khóa `91,65%` / `91,70%` (`≥ 90%`), tóc xòe đúng hướng K3 với thứ tự tăng dần (`K4-R1 24,25% < K2-R1 27,26% < K3 38,21%`), dải lụa phải lệch phải `+13 px` giữ nguyên dáng K1 (sửa lỗi D6/D8), dải lụa trái K4-R1 lệch phải `+4 px`.
- Dang dở / lưu ý cho Claude (STEP 8 / lắp ráp `lyra_idle_assemble.py`): ghi nhận trung thực các sai lệch nhỏ — quả cầu không bị vẽ vòng/đổi màu nhưng pixel highlight mịn hơn K1 (`diff>10`: K2-R1 `53,9%`, K4-R1 `42,5%` — cần dán quả cầu K1 khi lắp ráp); K2-R1 chóp mũ/lụa trái hơi nghiêng trái theo gió tóc (`-8 px` / `-4 px`, lượt thử 2 gặp 503); K4-R1 tóc xòe ở mức ~35–50% K3 thay vì 15%, chóp mũ `-4 px`. Chờ Claude chấm ảnh thật và lắp GIF thử cho Cổng 4 lần 2.

## 2026-12-14 20:10 — Claude — Cổng 4 lần 1: người dùng duyệt Phương án 1
- K2 ❌, K3 ⚠️ giữ, K4 ❌; chấp nhận tóc xòe ra ngoài (Frame Breakdown cập nhật + mục 2b phân công).
- Công cụ lắp ráp `art-src/animation/tools/lyra_idle_assemble.py` (tách nền + khử ám xanh, dán quả cầu K1 + chỉnh sáng, dán vùng khóa, thở dịch khối trên eo, thu 256). Kiểm chứng: K1 khứ hồi sai lệch TB 0,48/255; K3 đã lắp → `idle/assembled/mag_lyra_idle_f11_K3_256.png`.

## 2026-12-14 19:55 — Claude — QA keyframe #01 Lyra idle (`idle/reports/qa_K_01.md`)
- Đo trên ảnh thật: K2/K4 thân trên dịch 0 px (yêu cầu ±6) → ❌; K2 vẽ lại quả cầu khác thiết kế; K3 đạt có điều kiện (tóc/lụa tự nhiên, quả cầu bạc màu); tóc xòe ra ngoài ngược spec; xuất JPEG → nhiễu nền. Nhận diện giữ tốt.
- Đề xuất Phương án 1: Claude làm thở ±6 px + độ sáng quả cầu + vùng khóa + tách nền bằng công cụ; Gemini chỉ vẽ tóc/lụa/chóp mũ. Chờ người dùng chọn. Gemini: KHÔNG làm gì thêm cho tới khi có task mới.

## 2026-12-14 17:35 — Gemini — Hoạt ảnh `mag_lyra` idle: nộp 3 keyframe K2–K4 + báo cáo (STEP 5, chờ Cổng 4)
- Đã làm: chạy tuần tự 3 task `AA-ANIM-mag_lyra-idle-K-02` → `K-03` → `K-04` từ `mag_lyra_idle_K1_ref_1024_green.png` (K3 đính kèm thêm K2), lưu 3 file PNG `1024×1024` (chuyển 1:1 từ output `.jpg` của `generate_image`, không chỉnh tay/dán lại pixel) và viết báo cáo đo đạc thật tại `gemini_report_K.md`. KHÔNG sinh khung trung gian trước Cổng 4.
- File chạm:
  - `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K2_f06_1024.png`
  - `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K3_f11_1024.png`
  - `art-src/animation/mag_lyra/idle/keyframes/mag_lyra_idle_K4_f16_1024.png`
  - `art-src/animation/mag_lyra/idle/reports/gemini_report_K.md`
- Đã kiểm tra: xem trực tiếp cả 3 ảnh + đo pixel so với `REF-K1` (`1024×1024`, giữ nhận diện rất sát; K2 quả cầu sáng lõi trắng-xanh ngọc rõ; K3 thân `dy=0`, đuôi lụa trái lệch phải `+11 px` (`x=164→175`) và dải lụa phải phất rõ, quả cầu về mức chuẩn; K4 quả cầu dịu `-16,6%`).
- Dang dở / lưu ý cho Claude (STEP 8 / Cổng 4): ghi nhận giới hạn rõ của `generate_image` — khi khóa nhận diện pixel-art mạnh ở 1024×1024, dịch khối cứng vi mô (`±6 px` thân trên K2/K4 = `0,58%` chiều cao) bị model giữ nguyên `dy=0`, và định dạng gốc là `.jpg` nên nền `#00FF00` có nhiễu nén `±1..3` và vùng khóa không tuyệt đối 100% pixel-identical. Chờ Claude chấm trực tiếp trên ảnh thật.

## 2026-12-14 19:40 — Claude — Hoạt ảnh Lyra idle: Cổng 2, 3 đã duyệt → STEP 4 prompt package
- Cổng 2: phương án A (20 khung, 12,5 fps), 256×256, quả cầu sáng trong. Cổng 3: bảng 20 khung, P1–P4, P5 dự phòng, nộp ảnh vào repo.
- Đã tạo `art-src/animation/mag_lyra/{reference,idle/keyframes,idle/inbetweens,idle/reports}`; ảnh tham chiếu K1 1024 nền xanh + ảnh hướng dẫn vùng khóa.

## 2026-12-14 19:20 — Claude — Hoạt ảnh: STEP 1 Character Spec `mag_lyra` (chờ Cổng 1)
- Người dùng chốt dùng ảnh trong repo. Tướng Lyra (đề xuất, người dùng chưa phản đối). `docs/animation/mag_lyra/CHARACTER_SPEC.md` + `lyra_reference_compare.png`.
- Phát hiện: splash (không mũ, không trượng, mắt tím, tỷ lệ anime) ≠ sprite trận (chibi, mũ phù thủy, trượng trăng khuyết, mắt xám tím). Đề xuất khóa theo sprite trận. Gemini: CHƯA giao việc.

## 2026-12-14 19:05 — Claude — Hoạt ảnh: STEP 0 (Production Setup)
- Lưu protocol vào `docs/animation/ANIMATION_PROTOCOL.md`; lập `docs/animation/STEP0_PRODUCTION_SETUP.md` (tài sản hiện có, ràng buộc kỹ thuật đo từ code: ô 256×256 dải ngang, PNG RGBA trong suốt, quay phải, bảng 12 tư thế, idle 12,5 fps; thư mục + quy ước tên; 8 mục TBD). AGENTS.md thêm mục “Sản xuất hoạt ảnh”.
- Gemini: chưa sinh ảnh — chờ người dùng trả lời TBD và duyệt Character Spec (STEP 1).

## 2026-12-14 18:50 — Claude — Đã kiểm tra Chiến Lệnh + Hỗn Loạn + Skin trên trình duyệt
- Java biên dịch OK. Chiến Lệnh: mua 1 cấp → nhận ô cấp 1 Thường; trận ải +2 XP. Skin Lyra: mua → ảnh đổi tông ở chi tiết tướng. Hỗn Loạn: lọc 🌀 trong Sổ Tay, "Nhận thử" Kaos, xếp vào đội, đánh ải 1-1 (ô "KA" màu cam, sát mép trái màn hình).
- Chưa chạy mvn test cho BL-50 trở đi; chưa commit.

## 2026-12-14 18:30 — Claude — Demo cơ chế: Hệ Hỗn Loạn + Skin tướng (+3% chỉ số riêng)
- `Faction.CHAOS` (#f97316, ngoài vòng khắc chế, `isCore()`=false). Không có Tháp hệ / Triệu hồi hệ / Lịch Luyện / bể triệu hồi thường (GameCatalog.getHeroesByRarity chỉ hệ chính). Aura Hỗn Loạn 2..5 tướng (mốc 5 = HP+35% Công+25% theo bản gốc, 2..4 tự đặt), không tính vào Hòa Hợp. Đủ 5 tướng cùng hệ: +3% chỉ số riêng (tự đặt: KH/HL→Tốc, MP/ÁM→Công, CĐ/TM→HP) — dùng trường spdBonusPct sẵn có.
- Tướng mẫu `CHA_KAOS` (chưa có ảnh `cha_kaos`, UI/trận vẽ ô màu + chữ). Test-mode: POST /api/dev/grant-hero/{code} + nút "🧪 Nhận thử" trong Sổ Tay cho tướng chưa có.
- Skin: `SkinService` (2 skin mẫu Lyra/Kael, mua 500💎, sở hữu theo tài khoản, mặc/tháo từng bản thể; ảnh mẫu = CSS filter, có chỗ assetKey cho ảnh thật). HeroInstance.skinCode, PlayerProfile.ownedSkins, HeroDto thêm skinCode/skinName/skinFilter. Nút "Skin" trong chi tiết tướng (`js/app/skins.js`). Chưa cộng chỉ số, chưa đổi hình trong trận.
- Test: OriginalParityTest cập nhật (5 MP → Công 19%, 5 TM → HP 33%, thêm test Hỗn Loạn), GameApiIntegrationTest codex 17→18, DemoMechanicsApiIntegrationTest mới.

## 2026-12-14 18:05 — Claude — BL-64 Chiến Lệnh
- `BattlePassService` + `BattlePassApiController` (/api/battle-pass, claim/{lv}?premium, claim-all, unlock-premium, buy-level), `BattlePassDtos`. PlayerProfile thêm pass* (7 cột). QuestService gọi `addQuestXp` khi nhận nhiệm vụ ngày/tuần và `addBattleXp` trong recordBattle (mọi nơi gọi đều @Transactional → cùng entity).
- Số tự đặt: mùa 28 ngày (mốc 2026-01-05), 30 cấp × 100 XP; NV ngày +20, tuần +60, trận +2 (tối đa 40/ngày); mở Cao cấp 1000💎, mua cấp 100💎; bảng thưởng sinh theo công thức trong service.
- Frontend: `js/app/battle-pass.js`, icon "Chiến Lệnh" ở màn Ra Trận (#btnIdlePass, chấm đỏ khi có thưởng). Test: BattlePassApiIntegrationTest (chưa chạy).

## 2026-12-14 17:45 — Claude — Nhóm 3 phần A đã chạy
- Java biên dịch OK sau khởi động lại; 5 API mới trả 200. UI 400x700: tab Tìm bạn, gửi lời mời (hiện ở "Đã gửi"), gửi chat Thế giới, Đấu Trường hiện 2 đối thủ người chơi thật (ID 141, 142), đánh ô 1 → VS → thắng +25.
- Thêm hiển thị "ID n" cạnh tên (mọi Guest đều tên "Học Viên #01" — không đổi gốc vì test GameApiIntegrationTest/Epic9 phụ thuộc tên này).
- Chưa kiểm tra trên UI: nhận lời mời / tặng-nhận quà giữa 2 người, thành viên bang (cần 2 phiên) — có trong Group3SocialApiIntegrationTest, chưa chạy.

## 2026-12-14 17:20 — Claude — Nhóm 3 / Epic 15 phần A (BL-70…73)
- Bảng mới (ddl-auto): `friendships` (2 dòng/1 cặp bạn, PENDING/ACCEPTED, quà tình bạn), `chat_messages` (WORLD/GUILD). PlayerProfile thêm `friendGiftDate`, `friendGiftClaims`.
- Java mới: Friendship, ChatMessage, FriendshipRepository, ChatMessageRepository, SocialDtos, SocialService, ChatService, SocialApiController (/api/friends*, /api/chat, /api/guild/members). PlayerExtrasService: `getProfileCardOf`, `titleNameOf`; GET /api/profile-card/player/{id}.
- Đấu Trường: ô 1–2 thay bằng đội thủ người chơi thật gần điểm nhất (xoay theo Làm mới); ô 0 luôn NPC. Người thủ bị -10/+5 điểm + dòng lịch sử. `CombatTeamBuilderService.buildEnemyTeamFromSlotHeroIds` (phía địch, không Duel Disk). `OpponentDto` thêm `realPlayer`, `playerId`.
- Số tự đặt: 30 bạn, quà 5 điểm, nhận 20 quà/ngày; chat 120 ký tự, 3 giây/tin, giữ 3 ngày; người thủ -10/+5.
- Frontend: `js/app/social-hub.js` (popup Bạn bè 3 tab, thẻ người chơi khác, khung chat polling 4s, dải chat ở Thành Chính, thành viên bang); nút tròn "Bạn" thay "Thư Viện"; Bang Hội có nút Thành viên / Chat bang; Cài đặt có "Vào thẳng trận".
- Test mới: `Group3SocialApiIntegrationTest` (chưa chạy). Không sửa GuestCleanupService: dòng bạn bè trỏ tới Guest đã xóa được dọn khi đọc.

## 2026-12-14 16:40 — Claude — Nhóm 2 / Epic 14 (BL-66…69)
- Đã làm: màn VS trước trận (`js/app/vs-intro.js`, gọi trong `battle.js` launchArenaReport; localStorage `hv.skipVsIntro`); sao độ hiếm + Tư chất (`shell.js` rarityStarLabel/heroAptitude, số tự đặt 3★=10/4★=12/5★=15); Đội hình tiến cử + popup Hào Quang (`js/app/team-tools.js`, thử mọi tổ hợp 5 trong 12 tướng mạnh nhất); icon sự kiện đếm ngược (`js/app/lobby-events.js`).
- File chạm: app.js, app/{battle,heroes,hero-modal,shell,idle}.js, index.html (bump hvbv129), game-08 CSS (cuối file). Biển Tháp Vô Tận/Bang Hội dịch nhẹ để chừa chỗ hàng sự kiện.
- Đã kiểm tra: esbuild + ESLint sạch; UI 400x700 không lỗi console (VS → Ra trận nhanh / Khiêu chiến, popup tiến cử, popup Hào Quang, chi tiết tướng). Chưa có thay đổi Java.
- Lưu ý: chưa có `mvn test` cho BL-50 trở đi; chưa commit.

## 2026-12-14 — [claude] Epic 13B đã kiểm tra trên trình duyệt
- Đã gọi đủ 4 API: client-config, mail, main-quest, profile-card (đều 200). Đã xem trên UI: marquee, 18+, popup Thư/Online, thẻ cá nhân, pill NV chính. Console không lỗi.
- Fix CSS: marquee nằm trong luồng dưới HUD, dời badge 18+ (game-08).
- Còn lại: user chạy `mvn test` rồi commit.

## 2026-12-14 17:55 — Claude — Epic 13 phần B: khung giao diện theo bản gốc (BL-63, một phần BL-64)
- Đã làm (`PlayerExtrasService` + `PlayerExtrasApiController`, DTO `Epic13BDtos`, `js/app/extras.js`):
  - **Marquee** dưới HUD (tip hệ thống + "May mắn ập đến! … nhận được anh hùng 5 sao …" khi người chơi ra SSR), nút loa ẩn/hiện.
  - **Nhãn 18+** "Chơi game quá 180 phút…" ở Sảnh và màn Ra Trận.
  - **Thưởng online**: heartbeat 60s (`POST /api/online/heartbeat`, chỉ cộng khi khoảng cách ≤150s), mốc 5/15/30/60/120 phút; nút tròn "Online" ở Sảnh (đếm ngược / "Nhận!").
  - **Hộp thư**: 3 thư hệ thống có quà đính kèm (đọc, nhận, nhận tất cả); nút tròn "Thư" thay "Quà" (Phúc Lợi vẫn ở hàng icon trên).
  - **Nhiệm vụ chính**: chuỗi 10 nhiệm vụ (ải / cấp tướng / số tướng / sao), thanh "📜 Nhiệm vụ chính" ở màn Ra Trận, bấm để nhận.
  - **Thông tin cá nhân**: bấm avatar → Cấp, ID, Guild, Tôn hiệu, Đổi quà (→ Phúc Lợi/Giftcode), Tôn hiệu (5 danh hiệu theo tiến độ, lưu `titleCode`), Cài đặt (localStorage: ẩn marquee, mặc định bỏ qua hoạt ảnh triệu hồi, tắt âm thanh — chờ BL-49), 5 anh hùng hiển thị.
  - **Mở khóa theo cấp** (cấp = 1 + ải/2, tối đa 8 → quy đổi mốc bản gốc): Tháp/Thức Tỉnh/Mạo Hiểm Lv2, Đấu Trường/Tầm Bảo/Lịch Luyện Lv3, Bang Hội Lv4, Triệu Hồi Hệ Lv5. **Chỉ chặn ở giao diện** (API không chặn để giữ test cũ); `academy.starter.test-mode=true` thì mở hết (`GET /api/client-config`).
  - `PlayerProfile` thêm: `onlineDate/onlineSeconds/onlineLastBeat/onlineClaimed`, `mainQuestIndex`, `mailClaimed/mailRead`, `titleCode`. `core.refreshState` phát sự kiện `hv:state-refreshed`.
- Test mới: `Epic13BApiIntegrationTest`.
- Còn lại của BL-64: Chiến Lệnh, Skin, hướng dẫn tân thủ (cần nội dung/ảnh); BL-62 Hỗn Loạn (cần tướng + ảnh); BL-65 (cần server nhiều người chơi).

🚧 **Chờ `mvn test` — Claude:** Epic 11–13A (`BL-50`…`BL-61`) đã chạy thử UI trên server (Java biên dịch OK), chưa có kết quả `mvn test`.

## 2026-12-14 17:20 — Claude — Epic 13 phần A: Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện
- Đã làm:
  - `BL-59` Tầm Bảo (`TreasureHuntService`, `js/app/treasure.js`): vòng 8 ô Thường/Cao cấp (ô quay ngẫu nhiên có trọng số từ pool), quay x1/x10 (Thường: Vé Tầm Bảo hoặc 5.000 Vàng; Cao cấp: Vé Tầm Bảo Cao Cấp hoặc 50💎), May mắn +2/+10 mỗi lượt, rương mốc 100/300/500/700/1000 (đủ 1000 reset), làm mới vòng miễn phí mỗi 3h (không thì 20💎), Lịch sử Tầm Bảo. Hiệu ứng ô sáng chạy vòng rồi dừng ở ô trúng.
  - `BL-60` Triệu Hồi Hệ (`FactionSummonService`, `js/app/faction-summon.js`): tab Triệu Hồi Hệ (chọn thẻ hệ, 1 💠 Bảo Thạch Ma Lực → tướng 4★ 80% / 5★ 20% của hệ, +10 🃏), Chuyển đổi (🌀 Lệnh Xuyên Không: 4★ 1 lệnh, 5★ 2 lệnh; đổi sang tướng khác cùng hệ cùng độ hiếm, giữ cấp/bậc/sao; tướng đang ra trận bị chặn), Tiệm hệ (300 🃏 → tướng 5★ tự chọn). `SummonService.grantHero(...)` mở public có lọc hệ / mã tướng.
  - `BL-61` Lịch Luyện (`BountyService`, `js/app/bounty.js`): bảng 6 nhiệm vụ/ngày (1–5★, 1h–8h, 1–3 tướng, sao tối thiểu, hệ yêu cầu), Phái nhanh / Phái đi (khay chọn tướng + lọc hệ, báo "Đạt điều kiện"), đếm ngược, Nhận thưởng (Vàng/EXP/Đá/💠/💎+Vé), Làm mới 20💎 (giữ nhiệm vụ đang làm). Icon "Lịch Luyện" ở màn Ra Trận như bản gốc.
  - Lưu trữ: toàn bộ trong `PlayerProfile` (12 cột mới: `treasure*`, `magicCrystals`, `transmuteOrders`, `heroCards`, `bountyBoard`, `bountyDate`) → **không thêm bảng, không phải sửa `GuestCleanupService`**. API ở `Epic13ApiController` (`/api/treasure*`, `/api/faction-summon*`, `/api/bounty*`), DTO gom trong `Epic13Dtos`.
  - Sảnh: thêm biển "Tầm Bảo" và "Triệu Hồi Hệ". Màn dock mới: `treasure`, `fsummon`, `bounty` (`js/app/screens.js` tiện ích chung).
- Test mới: `Epic13ApiIntegrationTest`.
- Đã kiểm tra trên localhost:8080 (400×700, 0 lỗi console): 3 API trả 200; Tầm Bảo quay x1 trúng ô, May mắn 2/1000, lịch sử; Triệu Hồi Hệ hiện 5 thẻ hệ + 3 tab; Lịch Luyện 6 nhiệm vụ, Phái nhanh → đếm ngược 1h. Chưa bấm thử Triệu hồi hệ / Chuyển đổi / Tiệm hệ trên UI (tài khoản chưa có 💠🌀🃏) — có trong test.
- Lưu ý: tỷ lệ, giá, phần thưởng đều là giá trị tự đặt; nguồn 💠🌀🃏 hiện là Tầm Bảo + Lịch Luyện.


## 2026-12-14 16:30 — Claude — Epic 12 (Đợt 2 bám bản gốc): BL-54…BL-58
- Đã làm:
  - `BL-54` Ra Trận = cảnh treo máy sống: `GET /api/campaign/idle-battle` (`CampaignService.previewIdleBattle`, tách `simulateStageBattle`; chỉ xem, không thưởng). `js/app/idle.js`: canvas `#idleCanvas` lặp trận liên tục, đống vàng 💰 (to dần theo thời gian treo máy, bấm mở popup Lợi ích treo máy), "Bắt đầu chiến" (ải kế), Tốc chiến, Đội hình, Nhiệm vụ ngày, Bản đồ ải. `index.html`: `#idleView` trong `#tab-battle`; `campaignListView` ẩn mặc định.
  - `BL-55` Thanh dưới: "Đội Hình" → **Mạo Hiểm** (`#btnNavAdventure`, mở Tháp/Tháp Hệ/Phó Bản/Boss). `state.battleView` = `idle` | `list`; `idle.showBattleHome()` thay mọi chỗ cũ bật `campaignListView`. Bày trận vào từ Anh Hùng hoặc nút "Đội hình" ở Ra Trận. *Bản gốc chưa có ảnh tab Mạo Hiểm — nội dung là suy đoán.*
  - `BL-56` Cửa hàng: kệ 3 cột (`renderShopOfferList` → `.hv-shelf-*`, dùng chung cho Shop Đấu Trường/Bang), tag giảm giá (`ShopService.DISCOUNTS`), "Hạn mua x/1", dấu "Đã bán hết". Tiệm: 5 lượt làm mới miễn phí, hồi 1/giờ (`ShopDailyState.freeRefreshTokens/tokensUpdatedAt`), tối đa 100 lượt/ngày; DTO thêm `freeRefreshTokens`, `secondsToNextFreeRefresh`, `maxDailyRefreshes`, offer `discountPct`, `purchaseLimit`. Cửa hàng mở dạng màn (dock).
  - `BL-57` Màn Đúc riêng `js/app/forge.js` (dock `forgeScreen`): tab Trang Bị/Ấn Ký, buồng lục giác 3→1, tỉ lệ 100%, chi phí, −/+ số lần, Thêm nhanh, Ghép, Tái luyện Ấn Ký → Túi/Ấn ký. Dùng API có sẵn (`/equipment/{id}/forge`, `/sigils/{id}/synthesize`). Biển "Đúc" ở sảnh mở màn này.
  - `BL-58` Đấu Trường toàn màn (dock `pvpModal`): tab Khiêu chiến / BXH / Đội hình thủ / Lịch sử / Tiệm ĐT; đối thủ có avatar, nút xanh "Khiêu chiến miễn phí"; **3 lượt miễn phí/ngày** rồi Vé Khiêu Chiến (mua 50💎, `POST /api/arena/tickets/buy`); "Bỏ qua chiến đấu" mở sau 10 trận; "Làm mới" (`POST /api/arena/refresh`, xoay nhóm đối thủ); Lịch sử 10 trận; Rương Mùa Đấu (mùa = tuần, mốc 10/20/35/50/70/90/120, `POST /api/arena/season-chest/{i}/claim`). `ArenaProfile` thêm `challengeTickets`, `battleHistory`, `seasonBattles`, `seasonChestsClaimed`, `seasonStart`, `opponentShift`.
- File chạm (Java): `CampaignService`, `GameApiController`, `ShopService`, `ShopDailyState`, `ShopStateDto`, `ArenaService`, `ArenaProfile`, `ArenaOverviewDto`, `ArenaApiController`, `GuildService` (ctor ShopOfferDto); test mới `Epic12ApiIntegrationTest`. (JS/CSS/HTML): `idle.js`, `forge.js` (mới), `app.js`, `api.js`, `app/{shell,battle,account,pve,bag-shop,social}.js`, `index.html`, CSS `game-04/05/08`.
- Đã kiểm tra trên localhost:8080 (400×700, 0 lỗi console): cảnh treo máy lặp trận + đống vàng + Bắt đầu chiến; Mạo Hiểm sáng đúng nút; kệ 3 cột (đã sửa tràn cột); màn Đúc ghép thật 1 lần (6→3 nguyên liệu); Đấu Trường toàn màn (avatar, 0/3, vé, rương mùa). Đã sửa: tên ải lặp, nút Bắt đầu chiến quá rộng, chữ chân Cửa hàng.
- Lưu ý: giá vé khiêu chiến, thưởng rương mùa, % giảm giá là giá trị tự đặt. Cảnh treo máy gọi `/api/campaign/idle-battle` mỗi trận (~vài chục giây/lần).


## 2026-12-14 15:40 — Claude — Epic 11 (Đợt 1 bám bản gốc): BL-50…BL-53
- Đã làm:
  - `BL-50`: `Faction` đổi màu theo bản gốc (Khoa Học `#38bdf8`, Ma Pháp `#22c55e`, Chiến Đấu `#ef4444`, Ác Ma `#a855f7`); khắc chế = +25% ST **+20% Chính xác** (bỏ +10% bạo; chính xác trừ vào tỉ lệ né, `CombatEngineService.COUNTER_*`). `StatCalculatorService.computeFactionAura` viết lại: buff từng hệ cộng dồn cho cả đội (KH/MP/CĐ từ 2 tướng: 7/5 → 11/8 → 16/12 → 22/16; ÁM/TM từ 1 tướng, mốc 2–4 **nội suy** 6n/4n), đủ 5 hệ = **Hòa Hợp** HP+17% Công+12%. Bản xem trước ở `js/app/formation.js` cùng công thức. Chưa làm: +3% chỉ số riêng khi 5 tướng cùng hệ.
  - `BL-51`: `SummonBanner` (NORMAL/PREMIUM/FRIENDSHIP), `PlayerProfile` thêm `normalSummonTickets`, `summonPoints`, `friendshipPoints`, `lastFreeNormalSummon`, `lastFreePremiumSummon`. API: `POST /api/summon?count=&banner=` (mặc định PREMIUM — tương thích test cũ), `GET /api/summon/info`, `POST /api/summon/points/redeem`. Cao cấp: bảo hiểm **10 lượt** (bản gốc), tỷ lệ 10/13/77. Mỗi ngày 1 lượt miễn phí Thường + 1 Cao cấp. UI: 3 tab thật, đồng hồ "Miễn phí sau", 💝 x/1000 bấm để đổi tướng 5★.
  - `BL-52`: Tốc chiến 1 miễn phí + 3 lần KC (50/80/120), `MAX_DAILY_QUICK_BATTLES=4` (+VIP). Treo máy rơi thêm 1 Vé Thường/120 phút, 1 Điểm Tình Bạn/30 phút (nguồn tạm cho 2 banner mới cho tới khi có Bạn bè — BL-65). Popup mới `js/app/afk.js`: "Lợi ích treo máy" & "Tốc chiến".
  - `BL-53`: Túi & Bang Hội mở dạng màn nằm giữa HUD và thanh dưới (`shell.dockScreen/undockScreen`, CSS `.hv-docked-screen` cuối `game-08`), nút ở thanh dưới sáng khi đang mở.
- File chạm: `Faction.java`, `SummonBanner.java` (mới), `PlayerProfile.java` (thêm trường cuối class, không đụng phần `lastActiveAt` của Gemini), `CombatEngineService.java`, `StatCalculatorService.java`, `AfkService.java`, `SummonService.java`, `GameApiController.java`, `AfkStatusDto`, `AfkClaimResultDto`, `SummonResultDto`, `SummonInfoDto` (mới); test mới `OriginalParityTest`, `Epic11ApiIntegrationTest`; JS `api.js`, `app.js`, `app/{afk(mới),battle,shell,inventory,social,formation,awaken-lab}.js`, `battle-canvas.js` (màu hệ bản demo); `index.html`; CSS `game-04/05/08`; `README.md`, `BACKLOG.md`.
- Đã kiểm tra: esbuild bundle + ESLint `no-undef` sạch; server đã khởi động lại (Java biên dịch OK) và chạy thử trên localhost:8080 khung 400×700: 3 tab Triệu Hồi + lượt miễn phí + điểm 20/1000 + đếm ngược; popup Lợi ích treo máy & Tốc chiến; Túi & Bang Hội nằm giữa HUD và thanh dưới; hào quang 2 Khoa Học = HP+7%/Công+5%; 0 lỗi console. **Chưa**: `mvn test`.
- Lưu ý kỹ thuật: server (`spring-boot:run`) phục vụ file tĩnh từ `target/classes`, không phải `src` — sửa JS/CSS khi server đang chạy phải build lại (IntelliJ Build) hoặc chép sang `target/classes/static/...` mới thấy.
- Lưu ý cho agent sau: số lượt Tốc chiến/giá KC, tỷ lệ rơi vé/điểm tình bạn là giá trị tự đặt (bản gốc không công bố) — chỉnh ở `AfkService`.

## 2026-12-14 13:55 — Claude — Đối chiếu với Học Viện Bá Vương bản gốc
- Đã làm: viết `docs/HVBV_GAP_ANALYSIS.md` — so 24 ảnh game gốc (BlueStacks, bản 2022) với ảnh chụp từng màn của dự án + rà code. Chia 3 nhóm: A. đã đáp ứng · B. khớp UI/UX · C. lệch (C1 thiếu hẳn, C2 sai cơ chế/số liệu, C3 lệch UI theo màn) + đề xuất 3 đợt làm.
- File chạm: `docs/HVBV_GAP_ANALYSIS.md` (mới), file này. Không sửa code.
- Đã kiểm tra: chụp màn trên localhost:8080 (khung 400×700). Lưu ý: trong lúc chụp đã bấm "Nhận" AFK và vào 1 trận Ải 1-1 trên tài khoản Khách hiện tại.
- Dang dở / lưu ý cho agent sau: mục "cần ảnh" (tab Mạo Hiểm, Thần Khí bản gốc) chờ người dùng gửi ảnh → `docs/reference/`. Chưa chuyển đề xuất thành backlog — chờ người dùng chọn đợt.

## 2026-12-14 12:12 — Gemini — Sửa BUG-01…BUG-07 và cập nhật test tích hợp (`v1.0`)
- Đã làm:
  - `BUG-01`: thêm cột nullable `lastActiveAt` trong `PlayerProfile`, cập nhật throttle 60s trong `PlayerBootstrapService`, đổi truy vấn dọn Guest quá hạn sang `COALESCE(p.lastActiveAt, p.lastAfkClaimAt) < :cutoff`.
  - `BUG-02`: thêm `deleteByPlayerId` cho `SigilRepository`, `RelicRepository`, `DuelDiskProfileRepository`, `DuelMonsterRepository` và dọn sạch đầy đủ trong `GuestCleanupService.purgeOrphanGuest`.
  - `BUG-03`: dùng `findByIdForUpdate` (`PESSIMISTIC_WRITE`) ở cả `claimOrCreateProfileForRegistration` và `purgeOrphanGuest` để chống race condition giữa đăng ký và dọn Guest.
  - `BUG-04`: mặc định `academy.starter.test-mode=${ACADEMY_STARTER_TEST_MODE:false}` trong `application.properties` & `PlayerBootstrapService`, bật `true` riêng trong `src/test/resources/application.properties`.
  - `BUG-05`: chặn trùng `slotIndex` trong `FormationService.updateFormation` (trả `400 Bad Request`).
  - `BUG-06` & `BUG-07`: đồng bộ quy tắc quay ra bản thể + tách mảnh và số lượng **17 tướng** trong `BACKLOG.md`, `README.md`, `bugs.md`, `GameApiIntegrationTest` (đổi tên test `heroCodexReturnsAll17HeroesAndClaimsFirstTimeGemRewards`).
  - Cập nhật `Epic7ApiIntegrationTest` (`$.generalOffers` size `11` + kiểm thử mua/mở 4 gói quà Kim Cương tự chọn & ghép 50 mảnh) và thêm mới `V1BugFixesTest` (5 test cho `BUG-01`…`BUG-05`).
- File chạm: `PlayerProfile.java`, `PlayerProfileRepository.java`, `SigilRepository.java`, `RelicRepository.java`, `DuelDiskProfileRepository.java`, `DuelMonsterRepository.java`, `PlayerBootstrapService.java`, `GuestCleanupService.java`, `FormationService.java`, `application.properties`, `src/test/resources/application.properties`, `.github/workflows/ci.yml`, `Epic7ApiIntegrationTest.java`, `GameApiIntegrationTest.java`, `V1BugFixesTest.java`, `BACKLOG.md`, `README.md`, `bugs.md`, `docs/AI_WORKLOG.md`.
- Đã kiểm tra: `mvn -B test` — **46/46 PASS (`0` fail, `0` error)**; `node --check` 32/32 file JS sạch (`0` lỗi import/export, `0` asset thiếu, `0` DOM ID thiếu, `0` TDZ top-level, `?v=` đồng bộ); E2E trực tiếp trên trình duyệt `http://localhost:8080/` qua cả 7 luồng (Sảnh, Tiệm + 4 gói tự chọn Đỏ & ghép 50 mảnh, Anh Hùng/Chibi/1v5, Bày Trận, Thức Tỉnh/Điều Trả, Triệu Hồi x10, Chiến Đấu thật + Tốc x2 + Bỏ qua) đạt **7/7 PASS, 0 lỗi console, 0 HTTP >= 400**. Thêm guard `ALTER TABLE ... VARCHAR` cho `equipment_instances.grade` & `inventory_items.item_code` trên MySQL cũ và thêm `'v*'` vào trigger push của `.github/workflows/ci.yml`.
- Dang dở / lưu ý cho agent sau:
  - Cả nhóm file phối hợp của Claude (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `docs/AI_WORKLOG.md`, `.gitattributes`) và nhóm file sửa `BUG-01…07` của Gemini đều đang **chưa commit** trên `v1.0` — nên tách thành 2 commit riêng (`[claude] ...` và `[gemini] ...`) khi người dùng xác nhận.
  - Lưu ý `js/app/*.js` hiện có 38 vòng import vòng (chạy ổn vì chỉ gọi trong hàm hoisted), tránh đọc biến `const`/`let` imported ở top-level module.

## 2026-12-14 12:10 — Claude — Thiết lập phối hợp nhiều agent
- Đã làm: tạo `AGENTS.md` (chuyển toàn bộ nội dung `CLAUDE.md`, giữ các sửa đổi mới về test-mode & 17 tướng, thêm quy trình nhiều agent); `CLAUDE.md` và `GEMINI.md` giờ chỉ trỏ về `AGENTS.md`; tạo file worklog này; thêm `.gitattributes` (`* text=auto`) để hết diff rác CRLF/LF.
- File chạm: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `docs/AI_WORKLOG.md`, `.gitattributes`. Không chạm file nào khác.
- Lưu ý: lúc này working tree đang có thay đổi **chưa commit** của agent khác cho `bugs.md` BUG-01…07 (GuestCleanupService, PlayerBootstrapService, FormationService, các Repository, PlayerProfile, test Epic7/GameApi, `V1BugFixesTest.java` mới, `application.properties` test-mode). Claude không chạm vào các file đó.

## 2026-12-14 11:50 — Claude — Tách file frontend lớn (đã commit trong `c736f19`)
- Đã làm: `app.js` (10.2k dòng) → entry + 18 module `js/app/*.js`; `battle-canvas.js` (7k) → class lõi + mixin `js/battle/*.js`; `game.css` (14k) → `css/game-01…08-*.css` nạp theo thứ tự trong `index.html`. Code giữ nguyên từng câu lệnh (đã đối chiếu tự động). Thêm `cache-control no-cache` cho static.
- Đã kiểm tra: esbuild + ESLint sạch; mở game thật trên localhost:8080 — 7 tab, 7 màn ở Sảnh, modal tướng, 1 trận Tháp: không lỗi console.
- Dang dở: chưa xác nhận `mvn test` sau thay đổi; `battle/ultimate.js` (~1.8k dòng) và `app/hero-modal.js` (~1.4k) vẫn dài.
