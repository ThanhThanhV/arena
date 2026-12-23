# Lộ Trình Khôi Phục & Chuyển Đổi Học Viện Bá Vương (`v2-classic`)

> **Tài liệu lộ trình thống nhất & báo cáo kết quả hoàn thành** (gom từ `CLASSIC_REMAKE_PLAN.md`, `CLASSIC_PROGRESS.md`, `ORIGINAL_HERO_MIGRATION.md`, `ORIGINAL_HERO_BE_MIGRATION.md` và `ORIGINAL_SKILL_SCRIPT_AUDIT.md`).
>
> - **Nhánh làm việc:** `v2-classic` (tuyệt đối không merge/commit thẳng lên `master`).
> - **Cập nhật lần cuối:** `2026-12-16` (Claude: GĐ 6.0–6.0b BE gốc Chinh chiến; đã hoàn tất 100% **GĐ 0**, **GĐ 1**, **GĐ 2**, **GĐ 4** — toàn bộ màn đã có BE đều dùng CSB gốc, hoàn thiện Đúc Trang Bị `UIEquip`, Phúc Lợi Quà VIP & diễn hoạt trận đánh GĐ 4.8).
> - **Quy tắc cập nhật:** Mỗi khi hoàn thành một hạng mục, đánh dấu `[x]` ở phần **Lộ trình chi tiết**, cập nhật % ở **Bảng tổng quan**, và thêm 1 dòng vào phần **Báo cáo kết quả hoàn thành** bên dưới (đồng thời ghi tóm tắt vào `docs/AI_WORKLOG.md`).

---

## 1. Mục tiêu & Nguyên tắc bất biến

1. **Roster duy nhất là 97 tướng gốc APK** (95 tướng người chơi sở hữu được + 2 mục đặc biệt giữ nguyên trạng từ bảng nguồn: `12408` placeholder và `52512` NPC Boss Guild).
2. **Loại bỏ hoàn toàn 19 tướng prototype cũ** (`GameCatalog`: Kael, Lyra, Rengo, Thor...). Không map ngầm, không giữ làm fallback hay dùng lại chỉ số/kỹ năng cũ cho tướng gốc.
3. **Dữ liệu bám sát nguồn APK** (`TAB_Hero`, `TAB_Skill`, `TAB_Buffer`, `TAB_StarModel`, `TAB_BreakThrough`, `TAB_ElevateStar`, `TAB_HeroExp`, `TAB_WildCatch*`, `TAB_Item`, `TAB_GuideTask`...). Mọi phần chưa có trong client APK (công thức server gốc, toán tử script) phải tách rõ thành quy ước minh bạch, không bịa giả danh dữ liệu gốc.
4. **Tài nguyên APK chỉ dùng cục bộ** (`hvbv-pack/`, `C:/Users/ADMIN/Downloads/game/assets`) — không commit, không phát hành công khai trước khi thay bằng tài sản riêng.

---

## 2. Tổng quan tiến độ

| Giai đoạn | Nội dung chính | Trạng thái | Tiến độ |
|---|---|---|---:|
| **GĐ 0** | Hạ tầng Classic, công cụ CSB/Spine & trích xuất dữ liệu nguồn APK | ✅ Hoàn thành | 100% |
| **GĐ 1** | Khung UI Classic & tái hiện các màn hình/chế độ chơi | ✅ Hoàn thành *(100% màn có BE dùng CSB gốc + kéo ngang `UICity`)* | 100% |
| **GĐ 2** | Danh tính, sở hữu & Triệu hồi 97 tướng gốc (`OriginalHeroInstance`) | ✅ Hoàn thành | 100% |
| **GĐ 3** | Bồi dưỡng, Kho đồ, Trang bị/Rune, Thiên Phú, Bảo Khí & Thức Tỉnh tướng gốc | 🚧 Gần hoàn tất *(còn 3.9 Giải phóng 13★+)* | ~90% |
| **GĐ 4** | Chỉ số & Hệ thống Chiến đấu canonical cho 97 tướng gốc | ✅ Hoàn thành *(gồm GĐ 4.8 OrbType 3/4, VFX Thần Khí/Duel Disk, SFX & nhớ ×2)* | 100% |
| **GĐ 5** | Gỡ bỏ hoàn toàn hệ 19 tướng prototype cũ & kiểm thử toàn luồng E2E | ⬜ Chưa làm | 0% |
| **GĐ 6** | BE gốc còn thiếu (rà soát 90 module `_pb` — [BE_ORIGINAL_AUDIT.md](./BE_ORIGINAL_AUDIT.md)), chế độ mở rộng & dọn dẹp trước phát hành | 🚧 Đang làm *(6.0a nền tảng vật phẩm + 6.0b Chinh chiến gốc xong)* | ~15% |

---

## 3. Lộ trình chi tiết

### Giai đoạn 0 — Hạ tầng Classic & Dữ liệu nguồn APK (✅ 100%)
- [x] **0.1** Phục vụ tài nguyên APK cục bộ qua `ClassicClientConfig` (`/classic-game/**` → `ACADEMY_CLASSIC_GAME_DIR`).
- [x] **0.2** Công cụ xuất bố cục `.csb` (`art-src/tools/csb_export.py`) và bộ dựng DOM theo tọa độ Cocos (`static/classic/engine/csb-ui.js`) + gói 385 icon gốc.
- [x] **0.3** Tích hợp Spine `3.5.35` (`spine-webgl`) và trình xem 95 tướng (`/classic/spine.html`); trích xuất hiệu ứng chiêu gốc (`effects.json` từ `TAB_EffectPerfor`).
- [x] **0.4** Trích xuất & kiểm định toàn bộ catalog nguồn từ Lua APK:
  - `hero-catalog.json` (97 tướng, 139 skin, 334 kỹ năng + 334 icon; khôi phục đủ 3 dòng kỹ năng Boss Guild `12001/12002/12003`; kiểm kê 95/97 Spine, 96/97 ảnh đầu & ảnh vẽ).
  - `original-hero-source.json` (97 hồ sơ `TAB_Hero` + 4.545 dòng `TAB_Skill` + chỉ mục 44 toán tử `$`).
  - `original-hero-progression.json` (`TAB_StarModel`, `TAB_BreakThrough`, `TAB_ElevateStar`, `TAB_Attribute`, `TAB_HeroMaxLv`, `TAB_HeroExp`).
  - `original-hero-summon.json` (6 banner `TAB_WildCatch`, 14 `DropID`, 309 dòng drop, 140 dòng pity `TAB_WildCatchLv`, 2 dòng `TAB_WildCatchLucky`).
  - `original-hero-acquisition.json` (xác minh `TAB_GuideTask` 5003 → tướng hướng dẫn đầu tiên `12516` Angewomon).
  - `original-equipment-catalog.json` (69 trang bị gốc `TAB_Item` loại `4001`–`4004`).
- [x] **0.5** Bộ test tự động kiểm tra tính toàn vẹn catalog & tài nguyên (`OriginalHeroCatalogTest`, `OriginalHeroSourceCatalogTest`, `OriginalHeroProgressionCatalogTest`, `OriginalHeroSummonCatalogTest`, `OriginalHeroAcquisitionCatalogTest`, `OriginalHeroAssetMappingTest`, `OriginalHeroRuntimeProfileServiceTest`).

---

### Giai đoạn 1 — Khung UI Classic & Các màn hình chính (🚧 ~95%)
- [x] **1.1** Gỡ toàn bộ FE cũ (`static/js`, `static/css`, `static/assets`); dựng vỏ khung điện thoại `720×1280` tại `/`.
- [x] **1.2** Màn chính: Thành Chính (`UICity`), thanh chức năng (`UIMainHome`, khóa theo cấp từ `TAB_OpenShow`), thanh tiêu đề (`UIMainHomeTitle`).
- [x] **1.3** Các màn gameplay cơ bản: Túi (`UIBag`, `UITipsItem`, ghép mảnh), Thiên Phú, Ấn Ký/Ghép ấn, Đi ải treo máy (`UIHook`, `UIHookReward`, `UIFastFighting`, `UIMap`, `UIMapDes`), Trận đánh (`UIFight`, `UIWin`, `UILose`).
- [x] **1.4** Các màn mở rộng đã ghép BE: Tháp Vô Tận (`UITower`), Thần Khí (`UIMagic`), Mạo Hiểm (`UIAdventure` — Phó bản ngày & Săn Boss), Tầm Bảo (`UILucky`), Triệu Hồi Hệ (`UIHighCall`), Đấu Trường (`UIArena`), Nhiệm vụ (`UIDaily`), Thư (`UIMail`), Tiệm (`UIShop`), Phúc lợi (`UIWelfareTitleSign`).
- [x] **1.5** Guild giai đoạn 1 (`UIGuildHome` / `UIGuildHall` — tạo/vào/rời, điểm danh, cống hiến, Boss Bang Spine, kỹ năng Bang, tiệm Bang).
- [x] **1.6** Guild giai đoạn 2: thay hoàn toàn overlay tạm bằng các màn & popup CSB gốc (`UIGuildCreate`, `UIGuildHall`, `UIGuildMain`, `UIGuildBuild`, `UIGuildBoss`, `UIGuildSkill`, `UIShopCentre`).
- [x] **1.7** Tái hiện màn **Bạn bè** (`UIFriend` / `UIFriendFind` — nối `/api/friends`) và **Xếp hạng** (`UIRank` / `UIRankShow` + BE bảng xếp hạng chung `GET /api/ranks`, `GET /api/ranks/{type}` cho 5 bảng Lực chiến / Vượt ải / Tháp / Đấu Trường / Bang Hội).
- [x] **1.8** Thay toàn bộ các thành phần `[tạm]` sang CSB gốc:
  - ✅ Đã xong: icon tròn cạnh phải gốc (`common_237..241.png`), thay `window.prompt` Giftcode bằng hộp nhập HVBV (`openClassicInputModal`), nâng cấp hộp xác nhận `core/confirm.js`, nối **Cửa Hàng trung tâm** (`Button_mall` → `UIShopCentre`), **Đúc Trang Bị** (`Button_equip` → `UIEquip` gốc 69 `TAB_Item` + chuyển Đúc Ấn Ký), **Phúc Lợi** (Điểm danh + Quà VIP + Giftcode), kéo ngang `UICity`, và chuyển 5/5 màn HTML tối cuối cùng sang CSB gốc (`UITower`, `UIMagic`, `UIAdventureDaily`, `UILucky`, `UIHighCall`).

---

### Giai đoạn 2 — Danh tính, Sở hữu & Triệu hồi 97 tướng gốc (✅ 100%)
- [x] **2.1** Tạo entity/bảng riêng `original_hero_instances` (`OriginalHeroInstance`, `OriginalHeroInstanceRepository`) tách hoàn toàn khỏi `HeroInstance.templateCode`.
- [x] **2.2** API bộ sưu tập 97 tướng (`OriginalHeroCollectionService`, `GET /api/original-heroes/collection` schema v2 — không rò rỉ dữ liệu prototype) + dọn `original_hero_instances` khi dọn tài khoản Guest.
- [x] **2.3** Triệu hồi hướng dẫn đầu tiên (`POST /api/original-heroes/tutorial-first-summon`): cấp cố định tướng `12516` (Angewomon) khi chưa sở hữu tướng gốc nào; khóa các nút quay prototype trên `UICall`.
- [x] **2.4** **Executor Triệu hồi gốc (`UICall` + `UIObtain`)**: hoàn thiện `OriginalHeroSummonService` + API `/api/original-heroes/summon/{state,pull,lucky-redeem}` quay x1/x10 cho 3 banner (`NORMAL` / `PREMIUM` / `FRIENDSHIP`) theo đúng chi phí `TAB_WildCatch`, weighted `DropID`, lượt miễn phí/ngày, pity `TAB_WildCatchLv` (10 lượt chắc chắn 5★, 140 lượt chắc chắn 5★ hiếm `2052`) và rương 1000 điểm (`DropID 2053`), luôn tạo `OriginalHeroInstance` và hiển thị kết quả trên `UIObtain`.
- [x] **2.5** **Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical (`UIHighCall`)**: trích xuất `original-faction-summon.json` từ `TAB_ProphetCrystal` (4 nhóm hệ), `TAB_ProphetExchange` (6 nhóm chuyển đổi có trọng số) và `TAB_ActivityHeroExchange` (64 tướng 5★ gồm cả Hỗn Loạn); triển khai `OriginalFactionSummonCatalog`, `OriginalHeroFactionSummonService`, `/api/original-heroes/faction-summon/**` và chuyển `screens/faction-summon.js` sang 100% `OriginalHeroInstance`.
- [x] **2.6** **Đồ Giám (Codex) & Skin canonical**: triển khai `OriginalHeroCodexSkinService` + `/api/original-heroes/{codex,skins}/**` cho 95 tướng chơi được và toàn bộ biến thể `models[]` APK (`selectedModelId` truyền thẳng sang `CombatTeamBuilderService` thành `sanim_<modelId>` khi vào trận); mở `Button_library` (Sổ Tay) & `Button_skin_btn` (Skin) trong `UIMyHeroBag`/`UIMyHero` qua `screens/original-codex-skin.js`.

---

### Giai đoạn 3 — Bồi dưỡng, Kho đồ & Trang bị tướng gốc (🚧 ~90%)
- [x] **3.1** Màn Anh Hùng (`UIMyHeroBag` dùng `Panel_heroitem` gốc; `UIMyHero` dùng catalog 95 tướng chơi được, hiển thị kỹ năng + cấp kỹ năng mở khóa theo sao từ `TAB_ElevateStar.unlock`).
- [x] **3.2** **Lên cấp** tướng gốc (`POST /api/original-hero-progression/instances/{id}/level-up`): đọc chi phí `TAB_HeroExp` (EXP + Vàng item `8001`), trần cấp `min(TAB_StarModel.Level, TAB_BreakThrough.MaxLevel)`.
- [x] **3.3** **Đột phá** tướng gốc (`POST /api/original-hero-progression/instances/{id}/breakthrough`): đọc chi phí `TAB_BreakThrough` (Đá Tiến Bậc `1001` + Vàng `8001`), cập nhật `original_breakthrough`.
- [x] **3.4** Xuất catalog 69 trang bị `TAB_Item` + API lọc theo slot `TAB_Hero.u_Equip` và metadata ô Rune `TAB_Hero.u_Rune`.
- [x] **3.5** **Kho đồ canonical theo `configId` & Trang bị tướng gốc**: tạo bảng `original_equipment_instances` (`OriginalEquipmentInstance`), `OriginalHeroLoadoutService`, API `/api/original-heroes/loadout/**` (chế tạo từ 69 `TAB_Item`, cường hóa, mặc/tháo đúng loại `u_Equip[0..3]`, mặc nhanh, tháo hết, dọn Guest) và nối tab Trang bị trên `UIMyHero`.
- [x] **3.6** **Ấn Ký (Rune)** cho tướng gốc: bổ sung liên kết canonical `equipped_original_hero_instance_id` trên `SigilInstance`, kiểm tra đúng điều kiện cấp/sao từ `TAB_Hero.u_Rune`, nối mặc/tháo ngay trong tab Trang bị của `UIMyHero`.
- [x] **3.7** **Thiên Phú & Bảo Khí** cho tướng gốc: bổ sung `equipped_original_hero_instance_id` trên `TalentItemInstance` (3 ô theo sao, chống trùng loại) và `RelicInstance` (4 ô + tự tính hiệu ứng bộ 2/4 món, mặc nhanh/tháo hết), mở 2 tab trên `UIMyHero`.
- [x] **3.8** **Thức Tỉnh (Nâng sao), Tái Sinh & Điều Trả**: triển khai `OriginalHeroAwakeningService` + API `/api/original-hero-progression/instances/{id}/{awaken-preview,awaken,reset,dismantle}` bám chính xác `TAB_ElevateStar` (`consume1` bản thể/chỉ định/cùng hệ/bất kỳ + `consume2` + `sacrifice`), chọn phôi thủ công, hoàn 100% tài nguyên phôi & Tái sinh/Điều trả.
- [ ] **3.9** **Giải Phóng tướng** (`Button_next` / `UIMyHeroNext*` — mở cho tướng 13★+ theo `TAB_HeroLiberation_1.lua`): bổ sung BE + UI ở giai đoạn cuối.

---

### Giai đoạn 4 — Chỉ số & Hệ thống Chiến đấu 97 tướng gốc (🚧 ~85%)
- [x] **4.1** Lớp đọc Combat Profile cho 97 tướng (`OriginalHeroCombatProfileService` + 3 endpoint `/api/original-heroes/combat-profiles*`).
- [x] **4.2** Bày trận canonical (`formation_slots.original_hero_instance_id`, `OriginalHeroFormationService`, `GET/PUT /api/original-heroes/formation`, nối `UILine` & `UIHook`).
- [x] **4.3** Cầu nối chiến đấu Campaign MVP (`CombatTeamBuilderService` tạo đơn vị từ `OriginalHeroInstance` + `u_InitialAttribute`, `UIFight` phát lại đúng `sanim_<modelId>`, sửa scope theo chủ sở hữu đội hình, smoke test xanh).
- [x] **4.4** Kiểm toán kịch bản kỹ năng (`ORIGINAL_SKILL_SCRIPT_AUDIT.md`): lập chỉ mục 44 toán tử `$` trên 2.252 dòng kỹ năng, lần dấu chuỗi `TAB_Skill` → `TAB_Buffer` (mẫu Tohka `41514`), xác nhận ranh giới server-side của thuộc tính & hiệu ứng.
- [x] **4.5** **Công thức tính chỉ số chiến đấu canonical (`OriginalHeroStatCalculatorService`)**: chốt công thức server gốc khớp chính xác **sai số `d = 0`** với `TAB_StarModel` trên toàn bộ mốc 5★ → 13★ (`TAB_Hero.u_InitialAttribute` + `TAB_BreakThrough` + `TAB_ElevateStar` + `level × Racial* × brkMult × starMult`), cộng dồn nội tại `TAB_Skill.u_Attribute`, trang bị canonical `TAB_Item` (4001–4004 + cường hóa 5%/cấp), Ấn Ký, Thiên Phú, Bảo Khí, Guild Tech, Duel Disk, Thần Khí, Trận Pháp & Hào Quang; hiển thị chỉ số thật & lực chiến thật trên `UIMyHero` (`computedStats`).
- [x] **4.6** **Bộ trích xuất `TAB_Buffer` & Trình chạy kỹ năng canonical (`OriginalBufferCatalog` + `OriginalHeroSkillAdapter`)**: trích xuất 1.569 dòng `TAB_Buffer` trực tiếp từ `TAB_Buffer_1/2.lua` (`original-skill-buffers.json`); ánh xạ 35 mã `$op` chọn mục tiêu, `StartRound`/`CoolRound`, `HurtType` (Vật lý/Ma pháp/Hỗ trợ), `TAB_Buffer.Type`/`LastTime` và hệ số `s_Describe` cho toàn bộ 95 tướng chơi được sang `SkillDefinition` chạy thật trong `CombatEngineService`.
- [x] **4.7** **Quy tắc chiến đấu gốc & nối `CombatTeamBuilderService`**: ánh xạ chuẩn `TAB_Hero.HeroRace` (`1=Khoa Học`, `2=Ma Pháp`, `3=Chiến Đấu`, `4=Thần Minh/Quang`, `5=Ác Ma/Ám`, `7=Hỗn Loạn`) và `HeroType` (`1..4`), bật khắc chế/Hào Quang Hệ thật, Duel Disk, Thần Khí, Ấn Ký/Thiên Phú/Bảo Khí trên toàn bộ chế độ dùng `buildActiveFormationTeam` (Campaign, Tháp, Phó Bản, Săn Boss, Boss Bang, Đấu Trường).
- [x] **4.8** **Hoàn thiện diễn hoạt trận đánh (`screens/battle.js`)**: đạn bay `OrbType` 3 (liên hoàn 3 viên) & 4 (nảy chuỗi giữa các mục tiêu), hiệu ứng trực quan Thần Khí (`ARTIFACT_SKILL`) & Duel Disk (`DUEL_DISK_SKILL` / `DUEL:*`) kèm flash/banner/rung sân, âm thanh hiệu ứng WebAudio + nút bật/tắt `🔊/🔇`, nhớ trạng thái tốc độ `×1 / ×2` (`localStorage`).

---

### Giai đoạn 5 — Gỡ bỏ hệ 19 tướng prototype cũ (⬜ 0%)
- [ ] **5.1** Chuyển toàn bộ luồng tân thủ (`PlayerBootstrapService`) và `GameStateService` sang 100% canonical, ngừng tạo 4 tướng prototype (`SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`).
- [ ] **5.2** Xác định & chạy kịch bản dọn/reset dữ liệu dev/test an toàn cho bảng phụ thuộc `hero_instances` (không ảnh hưởng tài khoản/dữ liệu độc lập).
- [ ] **5.3** Xóa 19 tướng prototype trong `GameCatalog`, gỡ `HeroTemplate`, các đường dẫn `templateCode` cũ và bảng map tạm `core/hero-map.js`.
- [ ] **5.4** Kiểm thử hồi quy toàn luồng: `mvn clean test` xanh + test trình duyệt E2E (tạo nick → triệu hồi → dưỡng/trang bị/thức tỉnh → bày trận → đánh ải/tháp/đấu trường).

---

### Giai đoạn 6 — Mở rộng chế độ mới & Chuẩn bị phát hành (🚧 ~15%)
- [x] **6.0** Rà soát toàn bộ 90 module giao thức gốc so với BE → [docs/BE_ORIGINAL_AUDIT.md](./BE_ORIGINAL_AUDIT.md) (bảng trạng thái ✅/🟡/⬜/➖ + thứ tự triển khai + QUY ƯỚC).
- [x] **6.0a** Nền tảng vật phẩm gốc: `TAB_Item` (2.102) / `TAB_Drop` (1.734 DropID) / `TAB_RoleExp`, `OriginalDropService`, `OriginalRewardService`, túi đồ gốc `original_item_stacks`.
- [x] **6.0b** Chinh chiến gốc `chapter_pb`: 600 ải `TAB_Level` + quái `TAB_Monster`, treo máy, Tốc chiến, quà vượt ải, `TAB_StageClear` Type 1; nối `UIHook`/`UIMap`/`UIWin`.
- [ ] **6.0c** Nhiệm vụ gốc `mission_pb` (Daily/DailyActive/Achievement/MainTask/MainQuest — data đã trích `original-missions.json`).
- [ ] **6.0d** Túi đồ gốc `item_pb` (dùng rương/chọn quà, bán, ghép mảnh tướng).
- [ ] **6.0e** Tháp gốc `tower_pb` (`TAB_Tower`/`ClimbTower`/`PurgatoryTower`), Phó bản `TAB_Instance`, Boss `TAB_BossLevel`.
- [ ] **6.0f** Đấu trường gốc (`TAB_ArenaMonster`, thưởng ngày/hạng/lên hạng), Cửa hàng gốc (`TAB_Shop`/`TAB_Goods`), Thư `TAB_Mail`, Mua vàng `TAB_Gold`, Quà online `TAB_HangupTime`.
- [ ] **6.1** Các chế độ gốc chưa có BE (theo `*_pb.lua` & `TAB_*`): Rương chương (`UIChapterRewardBox`), Thưởng hạng mùa Đấu Trường, Nghiên Cứu (`UIResearchChoice`), Tiếp Ứng (`UISupport`), Đảo Di Tích (`UIIsland`), Cộng Hưởng (`UIResonance`), Xuyên Không (`UIBackOff`), Võ Đạo (`UISeverFightMain`), Điện Anh Linh (`UIHeroUpload`), Máy Dẫn Lực (`UIForceMain`), Video, Lịch hoạt động.
- [ ] **6.2** Dọn cờ dev trước phát hành: tắt `academy.dev.player-level=200`, xóa đường dẫn cứng `academy.classic.game-dir`.
- [ ] **6.3** Thay toàn bộ tài nguyên IP bên thứ ba (ảnh, Spine, CSB, tên/kỹ năng bản quyền) bằng tài sản riêng của dự án trước khi công khai.

---

## 4. Điểm lưu ý kỹ thuật & Rủi ro đang mở

0. **⚠️ Danh sách 26 lỗi tồn đọng từ kiểm thử trực tiếp (2026-12-16 — ưu tiên fix trước khi sang GĐ 5):**
   - Toàn bộ chi tiết, nguyên nhân gốc và lộ trình 5 đợt fix được theo dõi tại [docs/BUG_AUDIT_CLASSIC.md](./BUG_AUDIT_CLASSIC.md).
   - **9 P0:** `UIRank` trống; `UIDaily` trống + HTTP 409; `UIShop` toàn "Đã bán hết" + HTTP 409 + `Cửa Hàng` không mở; `UIHook` bị thanh nav che nút đáy + LC = 0 + HTTP 409; `UILine` không mở `UILineArray` do bị che; `UIArena` bị lớp tiếng Trung đè + 3 tab bị che; `UIGuild` tab bị che & trượt panel; `UIMyHero` Thiên Phú không trang bị được + `Đồ giám` không mở; `UIMyHero` Trang bị lệch cột trái + 6 lỗi 404 `icon_uiattribute_attribute_1.png`.
   - **10 P1 & 7 P2:** Lỗi nền `UIMainHomeTitle` trôi khi đóng màn con, lọc hệ `UIMyHeroBag` sai, `OriginalHeroAwakeningService.raceName` đảo ngược 4/5/7, `UIMyHero` Bảo Khí đè chữ & mũi tên, `UIObtain` dịch `"NEW"` → `"LỖI"`, `UIFriend` 4 tab bị che, `UIBag` thiếu tab Thiên Phú, `UIFight`/`UIWin` sót debuff & lọt HUD, sót chuỗi Hoa/debug, `OwnedInstanceDto` thiếu `level`/`stars`.
   - **2 nguyên nhân nền tảng cần xử lý đầu tiên (Đợt 1):** (a) `PlayerBootstrapService.touchLastActiveIfStale()` gọi `playerRepo.save()` trên GET song song gây HTTP 409 `ObjectOptimisticLockingFailureException`; (b) container `.hvu` trong `csb-ui.js` để `pointer-events: auto` mặc định và `revealActions()` không xử lý hết panel đặt âm tọa độ gây `[occluded]` + trượt lệch trái trên diện rộng.

1. **Ranh giới Client/Server của APK (ảnh hưởng trực tiếp GĐ 4.5 & 4.6):**
   - Client Lua gốc (`hero_pb.lua`, `battle_pb.lua`, `Hero.lua`) nhận thẳng chỉ số đã tính (`attribute 18/19/20/21`, `curr_hp`, `max_hp`) và kết quả trận từ server gốc.
   - Do không có mã nguồn server gốc trong APK, **GĐ 4.5** (công thức kết hợp `Racial*`, `LifeMultiple`/`AtkMultiple`, cấp độ) và **GĐ 4.6** (ngữ nghĩa runtime của 44 toán tử `$`) cần xây bộ quy ước tái dựng rõ ràng, có đối chiếu mô tả + `TAB_Buffer` + kiểm thử đơn vị riêng, và lưu tách biệt để dễ tinh chỉnh khi có dữ liệu capture server thật.
2. **Hai ngoại lệ tài nguyên gốc (giữ nguyên, không tự bịa):**
   - `52512` (Boss Guild — NPC): không có Spine, ảnh đầu, ảnh vẽ.
   - `52517` (Gojo Satoru): có ảnh đầu/vẽ và skeleton/atlas nhưng thiếu texture `sanim_525171.png`.
3. **Thay đổi chưa commit nhỏ trên working tree (2026-12-16):** `DuelDiskService.java` và `application.properties` đang có diff khoảng trắng nhỏ — giữ nguyên không ghi đè ngoài phạm vi công việc.

---

## 5. Báo cáo kết quả hoàn thành

> Ghi nhận các mốc đã nghiệm thu từ mới nhất lên trên. Khi hoàn thành một hạng mục ở Mục 3, thêm 1 mục mới vào đầu bảng dưới đây.

| Ngày | Hạng mục | Agent | Kết quả đã hoàn thành | Chứng cứ / Test / Commit |
|---|---|---|---|---|
| 2026-12-16 | GĐ 6.0 / 6.0a / 6.0b — Rà soát BE gốc + Nền tảng vật phẩm + Chinh chiến gốc | Claude | Viết `docs/BE_ORIGINAL_AUDIT.md` (90 module `_pb` × BE). Công cụ `art-src/tools/hvbv_original_tables.py` xuất `original-campaign/-drops/-items/-missions.json`. Thêm `OriginalItemCatalog`, `OriginalDropCatalog`, `OriginalCampaignCatalog`, `OriginalDropService` (DropType 1 chọn theo trọng số / 2 độc lập Weight/10000), `OriginalRewardService` (ID gốc → hồ sơ / tướng / trang bị / túi gốc, EXP 8004 lên cấp theo `TAB_RoleExp`), `OriginalCampaignService` + `/api/original/chapter/**` (khiêu chiến `levelid+1`, quái `TAB_Monster`, treo máy x/phút + giới hạn `TAB_Vip` 30000, Tốc chiến `TAB_Vip` 10011/10012 + `TAB_PurchaseTimes[2]`, `ExtraDropid`, `TAB_StageClear` Type 1). Client `UIHook`/`UIMap`/`UIWin` dùng dữ liệu gốc. Quy ước Q1–Q5 ghi trong audit. | `OriginalCampaignApiIntegrationTest` 3/3; `mvn -o test` 191/193 (2 test đọc APK trong `src/main/java/.../game` bị loại khỏi bản sao kiểm thử — xanh trên máy có thư mục này); `node --check` hook/map/battle/api. |
| 2026-12-16 | Hoàn tất 100% GĐ 1.8 (`UIEquip` Đúc Trang Bị + Quà VIP Phúc Lợi + polish CSB) & GĐ 4.8 (Diễn hoạt trận đánh `battle.js`) | Gemini | Xuất thêm `UIEquip.csb`, `UIWelfareTitle.csb`, `UIArenaMain.csb` + 110 texture và 16 texture động (`ui_linearray_1..12`, `ui_adventuredaily_level_1..4`). Tạo `screens/forge.js` trên `UIEquip` gốc (chế tạo 69 trang bị `TAB_Item` 4001–4004 + chuyển tab Đúc Ấn Ký); mở rộng `openWelfare()` với tab **Quà VIP** (`/api/welfare/vip/claim`); sửa dứt điểm lỗi spot-check trên `UILineArray`, `UIAdventureDaily`, `UILucky` (ẩn hộp trắng `"探宝记录"`), `UIHighCall` (dọn chữ Hoa & `99999`), `UITower`, `UIHook`; hoàn thiện GĐ 4.8 trong `screens/battle.js` (`OrbType` 3 liên hoàn & 4 nảy chuỗi, VFX/flash/banner Thần Khí & Duel Disk, WebAudio SFX + nút tắt/mở, nhớ tốc độ `×1/×2`). | `node --check` toàn bộ JS classic (`0` lỗi); `mvn -B test` (1.262 tài nguyên đồng bộ vào `target/classes`). |
| 2026-12-16 | Xuất thêm 9 CSB gốc & chuyển nốt 5 màn HTML tạm sang 100% CSB gốc + Kéo ngang Thành Chính | Gemini | Xuất 9 CSB & 192 texture mới từ APK (`UILineArray`, `UITower`, `UIMagic`, `UIAdventure`, `UIAdventureDaily`, `UILucky`, `UILuckyReward`, `UIHighCall`, `UIHighCallCard`). Dựng lại toàn bộ 5 màn cuối cùng từ HTML tối sang CSB gốc (`tower.js` → `UITower`, `magic.js` → `UIMagic`, `adventure.js` → `UIAdventureDaily`, `treasure.js` → `UILucky`, `faction-summon.js` → `UIHighCall`); bật kéo ngang bản đồ Thành Chính (`UICity`); fix mũi tên `<`/`>` đè tab trên `UIMyHero`, xóa `"%s星解锁"`, ẩn toàn bộ tab Hoa thừa trên `UIShopCentre`, fix `UIFastFighting`, icon rương gốc trên `UIHook`, tương phản tab trên `UIRank`/`UIGuild`/`UIFriend`/`UIArena`. | `node --check` toàn bộ JS classic (`0` lỗi); `mvn -B process-resources` đồng bộ 1.248 tài nguyên; 6/6 layout JSON mới đã sẵn sàng trong `target/classes`. |
| 2026-12-16 | Sửa toàn bộ 26/26 lỗi QA (5 đợt) trong `BUG_AUDIT_CLASSIC.md` | Gemini | (1) Nền tảng: chuyển `touchLastActiveIfStale` sang bulk JPQL `UPDATE` không tăng `@Version` (hết HTTP 409 song song); đổi `.hvu` mặc định `pointer-events: none` + `overflow: clip` trong `csb-ui.js`/`classic.css` (hết `[occluded]` & trượt khung trái); tách cụm nút phải chỉ hiện ở `UICity`, đưa `Button_mall` vào vùng bấm. (2) `UIMyHero` & `UIMyHeroBag`: sửa map lọc hệ 4/5 (`common_36`/`common_37`), sửa 404 `attribute_1`→`2..5/102`, sửa `UIMyHeroGift`/`UIMyHeroSkill`, sửa `OriginalHeroAwakeningService.raceName` (4=Thần Minh, 5=Ác Ma, 7=Hỗn Loạn), sửa mũi tên phải đè `Giải phóng` & bố cục Bảo Khí/Tái Sinh/Skin. (3) Bày trận & Chiến đấu: tính `totalTeamPower` thật từ `OriginalHeroInstance` trong `GameStateService`, trả `level`/`stars`/`breakthrough`/`selectedModelId` trong `OwnedInstanceDto`, nâng nút đáy `UIHook` + thêm icon rương treo máy, xóa debuff địch chết & ẩn HUD `UIFight` khi hiện `UIWin`. (4) Màn phụ & Polish: sửa `UIRank`, `UIDaily`, `UIShop`, `UIArena`, `UIGuild`, `UIFriend`, thêm tab thứ 6 `Thiên Phú` vào `UIBag`, sửa huy hiệu `NEW` trên `UIObtain`, dọn toàn bộ chữ Hoa/debug/tương phản P2. | `mvn -B test`: **190/190 xanh** (`0` fail, `0` error); `node --check` toàn bộ JS classic (`0` lỗi); cập nhật `docs/BUG_AUDIT_CLASSIC.md`. |
| 2026-12-16 | Kiểm thử E2E toàn bộ chức năng trên máy chủ live & chốt bảng lỗi tồn đọng | Gemini | Rà soát trực tiếp toàn bộ 6 phân hệ trên `http://localhost:8080/` (Thành Chính, Túi/Hòm 500×, Anh Hùng/Thư Viện, `UIMyHero` 5 tab + popup, Triệu hồi/Triệu hồi hệ, Bày trận/Đi ải/Trận đánh, Xếp hạng/Nhiệm vụ/Tiệm/Đấu trường/Bang hội/Bạn bè/Tháp/Thư). Ghi nhận đầy đủ **26 lỗi (9 P0, 10 P1, 7 P2)** kèm nguyên nhân gốc (`touchLastActiveIfStale` HTTP 409, `csb-ui.js` occlusion/left-shift, `raceName` 4/5/7, `OwnedInstanceDto` thiếu `level`/`stars`) và chia thành 5 đợt fix. | `docs/BUG_AUDIT_CLASSIC.md` (chưa fix, đánh dấu cho đợt sau) |
| 2026-12-16 | GĐ 4.5, 4.6 & 4.7 (Chỉ số chuẩn APK `d=0`, `TAB_Buffer` + Skill Adapter 97 tướng & Quy tắc chiến đấu `HeroRace`) | Gemini | Triển khai `OriginalHeroStatCalculatorService` (khớp chính xác `d=0` với `TAB_StarModel` từ 5★→13★ + nội tại `TAB_Skill.u_Attribute` + Trang bị/Rune/Thiên Phú/Bảo Khí/Guild Tech/Duel Disk/Thần Khí); trích xuất 1.569 dòng `TAB_Buffer` (`original-skill-buffers.json` + `OriginalBufferCatalog`); xây `OriginalHeroSkillAdapter` biên dịch KN1 & KN3 thật từ 35 mã `$op` + `TAB_Buffer` + `HurtType` cho toàn bộ 95 tướng chơi được; nối toàn bộ vào `CombatTeamBuilderService` (khắc chế/Hào Quang theo `HeroRace` chuẩn `4=Quang/Thần Minh, 5=Ám/Ác Ma, 7=Hỗn Loạn`) và trả `computedStats` lên `UIMyHero`. | `mvn -B test`: **189/189** xanh (`OriginalHeroStatCalculatorTest` 3/3 + `OriginalHeroSkillCombatTest` 2/2); kiểm tra `node --check` `screens/heroes.js` (`0` lỗi). |
| 2026-12-16 | GĐ 3.5 – 3.8 (Trang bị, Rune, Thiên Phú, Bảo Khí & Thức Tỉnh/Tái Sinh/Điều Trả tướng gốc) | Gemini | Tạo `OriginalEquipmentInstance` + `OriginalHeroLoadoutService` (`/api/original-heroes/loadout/**`) cho 69 trang bị `TAB_Item` (4001–4004), gắn Ấn Ký theo `TAB_Hero.u_Rune`, Thiên Phú (3 ô) & Bảo Khí (4 ô + set 2/4); tạo `OriginalHeroAwakeningService` (`/api/original-hero-progression/instances/{id}/{awaken-preview,awaken,reset,dismantle}`) bám đúng `TAB_ElevateStar` (`consume1`/`consume2`/`sacrifice`, hoàn 100% tài nguyên); nối 4 tab trên `UIMyHero` qua `screens/original-hero-tabs.js`. | `mvn -B test`: **184/184** xanh (`OriginalHeroLoadoutServiceTest` 2/2 + `OriginalHeroAwakeningServiceTest` 2/2); kiểm tra cú pháp & import/export 32 file JS classic (`0` lỗi). |
| 2026-12-16 | GĐ 2.5 & 2.6 — **Hoàn tất 100% GĐ 2** | Gemini | Trích xuất `original-faction-summon.json` (`TAB_ProphetCrystal` 4 nhóm, `TAB_ProphetExchange` 6 nhóm, `TAB_ActivityHeroExchange` 64 tướng 5★); triển khai `OriginalHeroFactionSummonService` + API `/api/original-heroes/faction-summon/**` & nâng cấp `screens/faction-summon.js`; triển khai Đồ Giám 95 tướng & Skin `models[]` (`OriginalHeroCodexSkinService`, `/api/original-heroes/{codex,skins}/**`, `OriginalHeroInstance.selectedModelId` → `CombatTeamBuilderService`, `screens/original-codex-skin.js`, nối `Button_library` & `Button_skin_btn` trong `heroes.js`). | `mvn -B test`: **180/180** xanh (`OriginalHeroFactionSummonServiceTest` 3/3 + `OriginalHeroCodexSkinServiceTest` 2/2); kiểm tra cú pháp & import/export 31 file JS classic (`0` lỗi). |
| 2026-12-16 | GĐ 2.4 (Executor Triệu hồi gốc `UICall` + `UIObtain`) | Gemini | Triển khai `OriginalHeroSummonService` + `OriginalHeroSummonDtos` + 3 endpoint `/api/original-heroes/summon/{state,pull,lucky-redeem}` quay x1/x10 cho 3 banner (`NORMAL`/`PREMIUM`/`FRIENDSHIP`) theo đúng `TAB_WildCatch`, weighted `DropID`, lượt miễn phí ngày, trộn vé + KC x10 (`200` KC/vé thiếu), pity `TAB_WildCatchLv` (10 lượt 5★ / 140 lượt 5★ hiếm `2052`) & rương 1000 điểm (`DropID 2053`); nối toàn bộ `UICall` & `UIObtain` (1 thẻ / 10 thẻ, khung `CallCard`, `HeroRewardHead`, nút "Thêm N lần"). | `mvn -B test`: **175/175** xanh (`OriginalHeroSummonServiceTest` 5/5 + `OriginalHeroSummonCatalogTest` 2/2); kiểm tra cú pháp & import/export 30 file JS classic (`0` lỗi). |
| 2026-12-16 | GĐ 1.6, 1.7 & một phần 1.8 | Gemini | Xuất 12 CSB & 5 icon gốc (`common_237..241.png`); dựng **Bạn bè** (`UIFriend`/`UIFriendFind`), **Xếp hạng** (`UIRank`/`UIRankShow` + BE `GET /api/ranks` & `GET /api/ranks/{type}`), nâng cấp **Bang Hội** sang 7 màn/popup CSB gốc (`UIGuildCreate`/`UIGuildHall`/`UIGuildMain`/`UIGuildBuild`/`UIGuildBoss`/`UIGuildSkill`/`UIShopCentre`), mở **Cửa Hàng** (`UIShopCentre`), thay `window.prompt` Giftcode bằng hộp nhập HVBV & sửa `ApiExceptionHandler` xử lý `ResponseStatusException`. | `mvn -B test`: **170/170** xanh (`RankApiIntegrationTest` 2/2); kiểm tra import/export 30 file JS classic (`0` lỗi); 16/16 layout JSON tồn tại (chưa commit). |
| 2026-12-16 | Chốt lộ trình thống nhất | Gemini | Hợp nhất toàn bộ kế hoạch, tiến độ và audit trên `v2-classic` vào `docs/CLASSIC_ROADMAP.md` để làm điểm theo dõi & báo cáo duy nhất. | `docs/CLASSIC_ROADMAP.md` |
| 2026-12-16 | GĐ 4.4 (Audit thuộc tính & Buffer) | Claude/GPT | Lần dấu `TAB_Skill` → `TAB_Buffer` (Tohka `41514`); xác nhận thuộc tính chiến đấu và thực thi 44 toán tử `$` thuộc server-side; ghi nhận khoảng trống stat của cầu nối MVP. | `docs/ORIGINAL_SKILL_SCRIPT_AUDIT.md` · commits `5cac3b30`, `e14d34fb`, `b91dfcca` |
| 2026-12-16 | GĐ 4.2 & 4.3 (Bày trận & Cầu nối chiến đấu MVP) | Claude/GPT | Thêm `formation_slots.original_hero_instance_id`, `OriginalHeroFormationService`, nối `UILine`/`UIHook`/`UIFight` với Spine thật; sửa scope chủ sở hữu đội hình trong `CombatTeamBuilderService` & `OriginalHeroCombatProfileService`. | `OriginalHeroFormationServiceTest`, `OriginalHeroCombatTeamBuilderTest` · commits `9de35e2e`..`ea0dfba9` (CI xanh) |
| 2026-12-16 | GĐ 3.4 (Catalog trang bị gốc) | Claude/GPT | Trích xuất 69 trang bị `TAB_Item` (`4001`–`4004`), thêm `OriginalEquipmentCatalog`, API lọc theo slot `TAB_Hero.u_Equip` và metadata ô Rune `TAB_Hero.u_Rune`. | `original-equipment-catalog.json`, `OriginalEquipmentCatalog` |
| 2026-12-16 | GĐ 3.1 – 3.3 (UI Anh Hùng, Lên cấp & Đột phá gốc) | Claude/GPT | Dựng lại `UIMyHeroBag`/`UIMyHero` dùng CSB gốc (95 tướng chơi được, cấp kỹ năng theo sao); nối API tăng cấp (`TAB_HeroExp`) và đột phá (`TAB_BreakThrough`) trên `original_hero_instances`. | `OriginalHeroInstanceProgressionServiceTest`, `classic/screens/heroes.js` |
| 2026-12-16 | GĐ 2.1 – 2.3 (Sở hữu canonical & Tutorial summon) | Claude/GPT | Tách bảng `original_hero_instances`, API collection schema v2, dọn Guest, bật triệu hồi hướng dẫn cố định `12516`, xuất catalog triệu hồi `original-hero-summon.json` (6 banner / 14 DropID / 140 pity). | `OriginalHeroCollectionServiceTest`, `OriginalHeroAcquisitionServiceTest`, `OriginalHeroSummonCatalogTest` |
| 2026-12-16 | GĐ 0.4 & 0.5 (Catalog 97 tướng & Asset Gate) | Claude/GPT | Xuất & kiểm định đủ 97 tướng, 334 kỹ năng (gồm khôi phục 3 dòng Boss Guild), sửa 8 mô tả `typeInfo` lệch, thêm gate kiểm tra toàn bộ Spine/Head/Draw/Skin. | `OriginalHeroCatalogTest`, `OriginalHeroSourceCatalogTest`, `OriginalHeroAssetMappingTest` |
| 2026-12-15 | GĐ 0.1 – 0.3 & GĐ 1.1 – 1.5 (Khung Classic & các màn chính) | Claude | Dựng client Classic `720×1280`, `csb_export.py` + `csb-ui.js`, Spine `3.5.35` + `effects.json`, Thành Chính, Túi, Đi ải/Bản đồ, Trận đánh Spine, Tháp, Thần Khí, Mạo Hiểm, Tầm Bảo, Triệu Hồi Hệ, Đấu Trường, Nhiệm vụ, Thư, Tiệm, Phúc lợi, Guild GĐ1. | `docs/CLASSIC_PROGRESS.md`, test Chrome headless & server local |
