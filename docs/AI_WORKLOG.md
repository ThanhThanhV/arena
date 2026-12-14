# AI Worklog — nhật ký bàn giao giữa các agent

Mỗi phiên làm việc thêm một mục **ở đầu danh sách** (mới nhất trên cùng). Giữ ngắn gọn. Quy trình: xem mục "Làm việc nhiều agent" trong `AGENTS.md`.

Mẫu:
```
## YYYY-MM-DD HH:MM — <Claude|Gemini|Người> — <tiêu đề ngắn>
- Đã làm:
- File chạm:
- Đã kiểm tra: (mvn test / mở UI / chưa kiểm tra)
- Dang dở / lưu ý cho agent sau:
```

---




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
