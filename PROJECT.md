# PROJECT.md — Bản đồ nhanh & trạng thái hiện tại

> Đọc đầu mỗi chat. Giữ dưới ~100 dòng: ghi đè mục cũ, không viết nhật ký.
> Quy tắc và lệnh chạy: `CLAUDE.md`. Cập nhật lần cuối: 2026-12-23.

## 1. Tài liệu
| File | Dùng khi |
|---|---|
| `docs/BE_ORIGINAL_AUDIT.md` | Tra logic gốc và `QUY ƯỚC Qxx` (~170 KB, chỉ grep) |
| `docs/TINH_NANG_CHUA_LAM.md` | Bắt đầu một tính năng mới |
| `docs/KE_HOACH_RA_TUONG_5_SAO.md` | Rà tướng 5 sao: tiến độ, việc còn lại |
| `docs/DOI_CHIEU_BUFF_5_SAO.md` | Đối chiếu buff và debuff của 64 tướng 5 sao: bảng gốc, BE, FE |
| `docs/animation/` | Làm hoạt ảnh tướng |
| `docs/archive/` | Lịch sử, không đọc trừ khi cần tra |

## 2. Không mở nguyên file, chỉ grep rồi đọc đúng đoạn
- `CombatEngineService.java` (~228 KB), `screens/battle.js` (~253 KB)
- `static/classic/data/*.json` (có file tới 4 MB)

**Bỏ qua khi tìm kiếm, trừ khi việc cần tới:** `src/main/java/com/academy/arena/game/` (~1,4 GB tài sản APK), `static/assets/hvbv-pack/`, `art-src/`, `target/`, `Claude outputs/`, `docs/archive/`.

## 3. Việc nào ở file nào
Đường dẫn gốc: BE `src/main/java/com/academy/arena/`, FE `src/main/resources/static/classic/`.

| Việc | File chính |
|---|---|
| Tính toán trận đấu | `service/CombatEngineService.java`, `service/CombatTeamBuilderService.java` |
| Tác dụng chiêu, buff, trang bị trong trận | `service/SkillScriptRunner.java`, `ScriptBuffs.java`, `CombatScript.java`; số liệu từ `art-src/tools/hvbv_combat_script_export.py` |
| Hiển thị trận, hiệu ứng, màn chờ, nạp trước | `screens/battle.js`, `screens/battle-loading.js`, `screens/battle-preload.js`, `engine/spine-stage.js` |
| Bày trận | `screens/line.js`, `controller/OriginalHeroFormationApiController.java` |
| Shop Đặc Biệt | `screens/special-shop.js`, `service/SpecialShopService.java` |
| Màn tướng | `screens/heroes.js`, `original-hero-tabs.js`, `original-hero-popups.js` |
| Bảo Khí (`screens/treasure.js` là Tầm Bảo) | `screens/relic-popups.js`, `domain/catalog/OriginalC10Catalog.java`, `service/TreasureSuitKit.java` |
| Dựng giao diện CSB gốc | `engine/csb-ui.js` |
| Đăng nhập, ghi nhớ thiết bị | `screens/login.js`, `screens/account.js`, `core/remember.js`, `service/AuthService.java`, `LoginTokenService.java` |
| Gọi API, trạng thái FE | `core/api.js`, `core/state.js` |
| Thưởng, tiêu hao vật phẩm | `service/OriginalRewardService.java` |
| Khởi tạo người chơi, dữ liệu test | `service/PlayerBootstrapService.java` |
| App Android (vỏ WebView), nút Back, build APK | `android-client/` (đọc `README.md` trong đó) |

## 4. Trạng thái hiện tại
Tổng hợp từ tài liệu cũ và git log ngày 2026-12-22; chưa chạy lại để kiểm chứng.

**Đã code, chờ CI hoặc xem trên trình duyệt:**
- Bày trận, Chiến Xa, Viện Quân làm lại theo bản gốc (v208, mục 3az, Q32): icon phái đúng và bằng cỡ icon hệ, Chiến Xa ở màn bày trận nâng cao hơn CSB để không che đội hình, nút Thoát / loa trong trận dời xuống góc phải dưới, kéo-thả ô Viện Quân, buff 2 hiệp đầu, vào sân hiệp sau; test đã qua, đã xem màn bày trận và trận mẫu trên trình duyệt, chưa đánh trận thật với backend mới
- Shop Đặc Biệt: gói trọn bộ 4 trang bị đỏ
- Nguyên liệu Phụ Linh dev 99.999
- Màn đăng nhập gốc `UILoginMain` khi mở game (v236, `screens/login.js`, `core/remember.js`, `LoginTokenService`, mục 3bn, Q46): đăng nhập / đăng ký / chơi khách, thiết bị nhớ tài khoản 30 ngày bằng mã do server cấp (không lưu mật khẩu), đăng xuất về lại màn này; test đã qua, đã đi thử trọn luồng trên trình duyệt với server H2, chưa thử với server thật
- Sửa trận (v236, mục 3bn): kỹ năng Hoàn Thiện "Khi tấn công" (Mây Màu, Nước, Lực, Ban Mai, Ngư) có hiệu lực ở mọi loại đòn của mọi tướng, gồm phản kích của Gojo; {Bình tĩnh} của Mikasa có tác dụng và hiệu ứng; hiện hiệu ứng Kết Giới (Belldandy), Hiệp Trợ (Thor); Thor và Belldandy phe máy / quái có đủ cơ chế. Test đã qua, đã xem trận mẫu trên trình duyệt. Songoku, Asta, Orochi, Asuka trong đội máy (Đấu Trường, Giải Vô Địch) giờ cũng biến hình và có đủ nội tại chung (phản công, khiên đầu lượt…). Chủ dự án quyết định 2026-12-23: giữ đội máy trong Đấu Trường, bỏ khi đông người chơi
- PERF-1: cache `/api/original-heroes/collection`
- Lời Nguyền phe Ám làm lại theo bản gốc, kèm chọn kỹ năng Bổ Hoàn (`TAB_AidProject`) chạy trong trận (v202): bộc phát cuối hiệp thứ 2, cộng dồn từng tầng, kích nổ, nội tại 5 tướng (`docs/BE_ORIGINAL_AUDIT.md` mục 3aw, Q29); test đã qua, chưa xem trên trình duyệt
- Vũ Khí Độc Quyền đủ bậc 0–5 (thuộc tính + kỹ năng trong trận) và Bổ Hoàn cộng dồn hai cây, quy đổi tăng trưởng đúng client (v203, mục 3ax, Q30); test đã qua, đã xem màn Bổ Hoàn trên trình duyệt
- Hiệu ứng nền của Saber / Esdese / Mikoto / Ishtar / Yhwach / DIO (v204, `SkillExtraKit`, mục 3ay, Q31); test đã qua, đã xem trận Săn Boss và màn Bổ Hoàn trên trình duyệt
- Liên Phát theo bản gốc (mục 3ba, Q33): đánh thường và kỹ năng thường cũng liên phát, kỹ năng hồi máu / buff thì không, mỗi lượt tối đa 2 trong 3 loại Liên Phát / Truy Kích / Bạo Truy; chưa xem trên trình duyệt
- So Tài và đội thủ Đấu Trường (người chơi thật): đối thủ dùng đủ Thần Khí, Duel Disk, Tiếp Ứng, Chiến Xa, Viện Quân (v207, mục 3bb, Q34); test đã qua, đã xem trận So Tài mẫu trên trình duyệt, chưa xem trận Đấu Trường
- Hiệu ứng buff trong trận hiện đồng loạt (v209, `battle.js`: `holdEffects` / `releaseEffects` / `effectsAfter`): buff đầu trận của hai phe và Chiến Xa hiện cùng lúc; buff/debuff do chiêu hiện cùng lúc sau khi thi triển xong; đã xem trận mẫu trên trình duyệt, chưa xem trận thật với backend
- Bảo Khí theo bảng gốc (v232, `OriginalC10Catalog`, `TreasureSuitKit`, `relic-popups.js`, mục 3bk, Q43): chỉ số đúng bảng, đủ 12 bộ và 8 kỹ năng bộ trong trận, tẩy khóa dòng, ghép chọn thuộc tính, đổi, bán; test đã qua, đã xem trên trình duyệt với dữ liệu mẫu, chưa thử với server thật. Còn thiếu: Quản lý bộ đồ, chặn cấp mở
- Nguồn Bảo Khí (v234, `OriginalGrailService`, `/api/original/grail`, `screens/grail.js`, mục 3bl, Q44): Trận Chiến Chén Thánh (tab Chén Thánh trong Mạo Hiểm), Kho Báu Đế Vương, Cửa Hàng Bảo Khí, BXH `GRAIL`; Shop Đặc Biệt có gói Trọn Bộ Bảo Khí Tự Chọn 1.000 KC (Hoàn Mỹ 1 sao). Test đã qua, đã xem trên trình duyệt với server thử H2, chưa thử trên máy chủ dự án. Chưa có Chiến Lệnh Chén Thánh
- Giftcode `code999` (`WelfareService.ALL_RESOURCES_CODE`, chủ dự án yêu cầu): mỗi tài khoản dùng 1 lần, +1 tỷ mọi tài nguyên cộng dồn được (`OriginalItemCatalog.resources()`). Không gồm tướng, trang bị, Ấn Ký, Chip, Bảo Khí, rương, khung, danh hiệu, EXP nhân vật / VIP. Ai biết mã cũng dùng được: gỡ trước khi mở cho người ngoài
- Thần Khí và Ảo Hóa (v237, `OriginalArtifactService`, `OriginalArtifactSkinService`, `screens/magic.js`, `screens/magic-skins.js`, mục 3bo, Q47): 9 Ảo Hóa cộng thuộc tính, đổi hình và hiệu ứng ra chiêu cả hai phe; mở Thần Khí 2..5 bằng nhiệm vụ gốc. Test đã qua, đã xem trên trình duyệt với server thử H2, chưa thử trên máy chủ dự án. Hình Ảo Hóa cao hiện trọn trên điện thoại dài (v275). Huyễn Hồn Thần (1054) mua ở Shop Đặc Biệt, 10.000 KC / 6.000 viên (v239). Chưa có nguồn cho Ảo Hồn khuyết thiếu (1134) và thẻ 7 ngày: bản gốc phát qua sự kiện
- Giải Vô Địch Chiến Đấu (v238, `OriginalChampionEngine`, `OriginalChampionService`, `/api/original/arena/champion`, `screens/arena-champion.js`, mục 3bp, Q48): mở 21:05 mỗi ngày, 11 vòng, dự đoán, nhánh đấu, thưởng thư, bù đội máy cho đủ 64. Test đã qua, đã xem trên trình duyệt với server thử H2, chưa thử trên máy chủ dự án. Chưa có Võ Đạo liên server
- Cách nhận vật phẩm (v240, `screens/get-away.js`, `original-item-sources.json`, mục 3bq, Q49): mở từ Túi, ô chi phí và thông báo thiếu; thêm thẻ tiệm Vật Phẩm, Hiếm, Guild (v241), Võ Đạo, Bậc; hạn mua theo tuần / tháng. Test đã qua, đã xem trên trình duyệt với server thử H2, chưa thử trên máy chủ dự án
- Dẫn đường tân thủ theo Nhiệm Vụ Chính (v235, `core/journey*.js`, mục 3bm, Q45): thanh nhiệm vụ ở Thành Chính, tay chỉ từng nút, thua ải thì dẫn đi nâng cấp tướng; ô tích "Bỏ qua tất cả hướng dẫn" (v256), mở lại ở Cài đặt; đã đi thử trên trình duyệt với server H2, chưa thử với server thật
- Sửa 5 lỗi thiên phú và bật thiên phú cho quái (mục 3bj, Q42, chỉ sửa server); test đã qua, chưa thử với server thật
- Bảng Xếp Hạng theo `UIRank` + màn riêng từng bảng (v224, `rank.js`, `RankService`, mục 3bh, Q40); test đã qua, đã xem trên trình duyệt với dữ liệu mẫu, chưa xem với server thật
- Chi tiết tướng của người chơi khác theo `UISpaceHeroMessage` (v223, `player-hero.js`, mục 3bg, Q39); test đã qua, đã xem trên trình duyệt với dữ liệu mẫu, chưa xem với server thật
- Chi tiết người chơi khác theo `UIChatAdd` (v221, `player-detail.js`, `OriginalPlayerViewService`, mục 3bf, Q38); test đã qua, đã xem trên trình duyệt với dữ liệu mẫu, chưa xem với server thật
- Màn trận đánh xếp lại theo ảnh trận gốc + `UIFight.csb` / `Hero.csb` (v220, mục 3be, Q37); đã xem trên trình duyệt với dữ liệu mẫu, chưa xem với server thật
- Màn chi tiết tướng dựng lại đúng `UIMyHero.csb` và Kế Hoạch Hoàn Thiện đủ 4 màn gốc + tốn bản thể 6★ + hoàn trả khi Giải Ước (v218, `aid-project.js`, `OriginalAidRefundService`, mục 3bd, Q36); test đã qua, đã xem trên trình duyệt với dữ liệu mẫu, chưa xem với server thật
- Đòn lan / phản thương / nổ ấn ký / cảm điện không còn phát thành lượt đánh riêng, Truy Kích / Bạo Truy phát trọn động tác (v216, `battle.js`: `isSplashHit` / `takeSplash` / `NO_PERFORM_HITS`, mục 3bc); đã xem trên trình duyệt với trận mẫu
- DIO: đánh thường nhắm địch HP thấp nhất, diễn hoạt riêng cho phản kích và trảm sát (cuối mục 3bc); test đã qua, đã xem trận mẫu trên trình duyệt
- Nội tại riêng của tướng, 3 đợt (v213, `HeroPassiveKit` / `HeroPassiveEngine`, mục 3bc, Q35) và 7 tướng có kỹ năng "tăng miễn S.Thương" bị tính nhầm thành Tăng Thủ; test đã qua, đã chạy 4.000 trận ngẫu nhiên và xem trận mẫu trên trình duyệt, chưa đánh trận thật
- PERF-4 (v212): giảm RAM trình duyệt — `SpineStage.dispose()` hủy WebGL ngay (canvas đã dispose không dùng lại được), 3 lớp hiệu ứng phụ trong trận tắt khử răng cưa, chỉ giữ bài nhạc nền đang phát; đã đo trên Chrome: trận thứ 3 từ ~1,9 GB còn ~1,2 GB
- PERF-5 (v217): `engine/perf.js` — giới hạn FPS nhịp đều, luôn ≥ 60 (màn 120/240 Hz → 60, 75/90 Hz giữ nguyên, 144 Hz → 72; không ép đúng 60 vì bỏ khung lệch nhịp gây giật), đạn bay/di chuyển/quái chạy vào tính theo thời gian thật; riêng điện thoại (cảm ứng) hạ canvas 1080×1920 và 720×1280, nạp ảnh tướng 3/4 cỡ, ảnh chiêu 1/2 cỡ, mỗi khung nạp 1 ảnh. `?fps=1`/`?fps=0` bật/tắt ô FPS, `?gfx=low|high|auto` ép mức đồ họa. Chưa đo trên điện thoại thật
- PERF-6 (v219): giảm khựng đầu hiệp — thanh HP không còn ép tính lại bố cục, `releaseEffects` gom mỗi tướng vẽ một lần (`uiBatch`), nạp trước hiệu ứng Duel Disk/Thần Khí có trong trận, dựng xương Spine chia theo khung (`queueLoad`). Chưa đo trên điện thoại thật
- PERF-7 (v222): giảm RAM trong trận, cả máy tính — sân khấu Spine phía sau nghỉ khi đánh (`suspendLiveStages`), canvas không vượt điểm ảnh thật, ảnh nạp qua `createImageBitmap` và thu 3/4 cỡ, lớp cắt cảnh chỉ còn dải 150px (`band`), lớp phủ rảnh thì ẩn, nhạc nền giải nén dần (`openBgmStream`). Đo máy tạm: trong trận ~1,43 GB còn ~1,08 GB. `?gfx=high` giữ cỡ ảnh gốc để so
- PERF-8 (v225): chống giật giữa trận — chờ (tối đa 2,5 giây) mọi hiệu ứng nạp xong mới vào hiệp 1 (`settled`), dựng sẵn lớp cắt cảnh (`prepareCutIn`), đẩy ảnh lên card đồ họa trước khi dùng (`warmTexture`). Chưa đo trên máy có card đồ họa
- PERF-10 (v227): lúc Tiếp Ứng / Linh Sủng tung chiêu, lớp tướng phía sau nền tối vẽ cách khung (`halfRate`); viền sáng ô Tiếp Ứng là bóng tĩnh, không đổi `filter` mỗi khung. Chưa đo FPS cả trận trên máy thật
- PERF-9 (v226): `SpineStage` gửi đỉnh bằng `STREAM_DRAW` và tắt MSAA mặc định; đo trên Intel UHD thật (12 tướng + 1 Tiếp Ứng, 1080×1920): trung vị 9,4 → 4,1 ms mỗi khung, tệ nhất 23,3 → 6,1 (10 vòng xen kẽ). Bài học: tối ưu GPU phải đo trên card thật, máy tạm không có card không lộ ra
- Màn chờ trước trận (v228, `battle-loading.js`, mục 3bi, Q41): hai đội, trang bị và nút hiện cùng lúc thay vì từng tướng; chờ hiệu ứng hiệp 1 tối đa 8 giây (thay mốc 2,5 giây của PERF-8); đã xem trên trình duyệt cỡ điện thoại với server thật, chưa xem trên điện thoại thật
- PERF-11 (v230): vào trận nhanh hơn — chỉ nạp hiệu ứng có trong biên bản trận, chờ phần hiệp 1, các hiệp sau nạp dần (`battle-preload.js`); giữ sân khấu trận giữa các trận (`takeBattleStage` / `parkBattleStage`, mức giữ `KEEP_BYTES`), mỗi trận mượn qua `openStageSession` để việc dở của trận cũ không lọt sang trận sau. Trình duyệt giả lập điện thoại, trận 4 đấu 4: trận đầu ~9,5 → 6,9 giây, từ trận 2 ~7 → 1,2 giây. Chưa đo trên điện thoại thật
- PERF-12 (v233): vào trận khoảng 1 giây — `warmTeam` nạp sẵn đội mình ở sảnh (danh sách nhớ trong `localStorage` `hvbv_battle_team` sau mỗi trận), `warmFoes(modelIds)` nạp đội địch khi mở chi tiết người chơi, đối thủ Đấu Trường, tầng Tháp, màn Ra Trận; vào trận nạp tướng song song với dựng giao diện, sau màn chờ không vẽ tướng (`stage.covered`), âm thanh nạp sau hình. Server thật, trình duyệt trên PC: 0,65 giây khi đã xem đối thủ. Ô FPS (`?fps=1`) có dòng "Vào trận". Màn khác muốn nhanh thì gọi `warmFoes`: Tháp Hệ, Cung Hades, Mạo Hiểm, boss Guild chưa nối. Đã loại: ảnh WebP thu nhỏ sẵn (giải nén chậm hơn PNG 8-bit gốc). Chưa đo trên điện thoại thật
- App Android (`android-client/`, v1.3.0): vỏ WebView vào thẳng `https://arena-academy.ap.vn` (hằng `SERVER` trong `MainActivity.java`, không còn ô nhập địa chỉ), có sẵn 11.029 file hình ảnh / âm thanh / bố cục trong APK (~910 MB, `tools/add_assets.py`). Khi mở, app so CRC với `/client/files.txt` (`ClientPackController`), hiện thanh "Đang tải bản cập nhật", tải hết phần khác rồi lưu hẳn trong máy (`PackStore.java`), nên sửa / thêm ảnh trên server không cần build lại. Bản lite ~100 KB tải tất cả từ server. Test server đã qua, phần tải đã thử với server H2 (tắt giữa chừng, mất mạng, file hỏng, sửa đè, gỡ file); **chưa cài lên điện thoại thật** (v1.0.0 đã chạy được ngày 2026-12-22)
- PERF-13 (v267): đỡ nóng máy — mọi sân khấu Spine dùng chung một vòng vẽ (`pump` / `kick` trong `spine-stage.js`), không có gì để vẽ thì ngừng hẳn; đóng màn bằng cách nào cũng dọn sân khấu bên trong (`disposeStagesIn`, trước đây Đội Hình và Triệu Hồi vẽ ngầm mãi). `isEco()` (`perf.js`, `localStorage` `classic_low_gfx`, ô "Tiết kiệm pin" ở Cài đặt, iPhone bật sẵn): 30 FPS, sau popup còn 10 FPS, tắt ánh sáng nhấp nháy trang trí. Đã chạy trên Chromium giả iPhone và WebKitGTK; **chưa đo nhiệt trên iPhone thật**
- iPhone (v244): không có app riêng, chơi bằng Safari rồi "Thêm vào MH chính"; `templates/index.html` + `static/assets/app/` (manifest, icon cắt từ icon gốc trong APK) để mở toàn màn hình. Đã chạy trên WebKitGTK 2.52 (cùng bộ máy với Safari): đăng nhập, Thành Chính, trận, âm thanh; **chưa thử trên iPhone thật**. File `.ogg` cần iOS 18.4 trở lên. Thử bằng WebKitGTK phải đặt `WEBKIT_SKIA_ENABLE_CPU_RENDERING=1`, không thì tướng bị đen (lỗi riêng của bản Linux)
- Thế Giới Hỗn Loạn (v242, mục 3br, Q50): 5 thế giới × 10 tầng, BXH tuần; nguồn miễn phí của Đá Thánh Văn
- Cổng Mạo Hiểm, Khiêu Chiến Giới Hạn, Thánh Điện Dũng Sĩ, tôn hiệu gốc (v243, mục 3bs, Q51–Q52); `RunTeamService` giữ HP giữa các trận, `core/mode-ui.js` là phần giao diện chung của các chế độ
- Xâm Lược Xeno (v245, mục 3bt, Q53); `ModeRunStore` lưu chặng của các chế độ bản đồ, `RivalSquadService` dựng đội đối thủ theo lực chiến, `RunRelicKit` là vật phẩm chỉ có tác dụng trong chặng
- Mê Cung Ảo Cảnh (v246, mục 3bu, Q54); `ModeItemService` là phần thưởng / giá / tiệm chung của các chế độ
- Buff và kỹ năng trong trận chạy thẳng từ bảng gốc (v254, mục 3cc, Q62–Q63; chọn mục tiêu theo biên bản gốc ở mục 3bv): tướng, boss, thẻ Duel Disk, Tiếp Ứng, Linh Sủng, Thẻ Tarot, Máy Dẫn Lực, Thế Thân. Thời hạn, rơi HP và Lời Nguyền tính cuối hiệp; tinh luyện Ấn Ký và thuộc tính PvP đúng bảng. Sửa số thì sửa script xuất, không sửa JSON tay. Thiếu ảnh `buff_82`, `buff_84`
- Mê Cung Bàn Cờ (v248, mục 3bw, Q56); `ModeRunStore.settle` phát thưởng hạng đúng một lần mỗi kỳ
- Đảo Di Tích và Vương Quốc Quyết Đấu (v249, mục 3bx, Q57)
- Rimuru ở ô Viện Quân (v260, mục 3ci, Q68): hồi HP + buff cách hiệp, hồi sinh 1 lần rồi mới vào sân; đã xem trận mẫu trên trình duyệt với server H2
- Edo Tensei (v250, mục 3by, Q58): Boss chung cả server ở bảng `original_reborn_bosses`
- Suton Oshan (v251, mục 3bz, Q59): dữ liệu quái nén `original-ocean.json.gz`, tiến độ trong `original_mode_runs` mode `OCEAN`
- Viễn Chinh Bụi Sao (v252, mục 3ca, Q60): bản đồ lục giác từ `res/maps/*.tmx`, tiến độ trong `original_mode_runs` mode `EXPED`
- Đấu Trường Toàn Dân (v253, mục 3cb, Q61): trạng thái trong `original_mode_runs` mode `NATIONAL`, bản ghi trận dựng lại từ seed
- Thợ Săn × Thí Luyện, Thảo Phạt × Vua Kiến (v255, mục 3cd, Q64): `original_mode_runs` mode `HUNTER` / `ANTMAN`; sân chạy chung `engine/run-field.js`
- Asuka Langley (v262, mục 3cj): động tác Bạo tẩu, khiên Vách Tim, {Ấn Ký Sứ Đồ} hiện tầng; đã xem trận mẫu trên trình duyệt
- Mở khóa Viện Quân (v257, mục 3ce, Q65): cấp 90 + 4 nhiệm vụ (`UIHelpTask`), cấp 130 mới cường hóa Chiến Xa; tài khoản đã dùng Viện Quân từ trước vẫn mở. Chế độ mới có ô Viện Quân thì hỏi `RunTeamService.reliefOpen`
- Lên cấp nhân vật (v259, mục 3cf, Q66): thưởng TAB_RoleExp, màn `UILevelUp` ở `screens/growth.js`
- Diễn hoạt hồi sinh của thiên phú và khiên kèm đòn của Homura (v259, `battle.js`: `releaseWithRebirth`, `isCastExtra`, mục 3cg); đã xem trận mẫu trên trình duyệt, chưa xem trận thật. Asta hồi sinh chưa có động tác riêng
- Trận mở đầu và cốt truyện (v261, mục 3ch, Q67): `screens/story.js`, sự kiện `STORY` trong `playBattle`, khóa hướng dẫn `prologue`
- Chat riêng và danh sách đen (v263, mục 3ck, Q69): `PrivateChatService`, bảng `chat_blocks`, cột mới null được ở `chat_messages`
- Tiến độ Huy Hiệu Thợ Săn đọc đúng chế độ, lối vào liên server báo "Sắp ra mắt" qua `crossServerSoon` (v266, mục 3cl, Q70)
- Sự kiện: Mạnh Hơn, Huấn Luyện Cực Hạn, Rút 1000, đặc quyền Lịch Luyện (v268, mục 3cm, Q71); danh sách sự kiện gốc ở `docs/SU_KIEN_HVBV.md`
- Mọi cửa hàng trong Tiệm làm mới 100 lượt/ngày, 20 KC một lượt (v269, mục 3cn, Q72)
- Đặc quyền, thẻ tháng / tuần, gói quà bán bằng KC: `event-store.json`, `OriginalPrivilegeService` (v270, mục 3co, Q73)
- Sự kiện theo mốc: `event-goals.json`, `EventGoalService`; sự kiện quay thưởng: `event-play.json`, `EventPlayService`, `screens/event-play.js` (v271, mục 3cp, Q74–Q75)
- Đơn Ước Nguyện, Quẻ, Quà Mừng, Game Quốc Vương: `EventBoardService`, `screens/event-board.js` (v273, mục 3cq, Q76)
- Chữ to hơn trên điện thoại (v272, `engine/readable-text.js`): chữ gốc dưới 34px phóng tới 1,3 lần, tự dừng khi chạm mép khung, chữ hoặc icon bên cạnh; chỉ chạy khi con trỏ là ngón tay và khung hẹp ≤ 560px. Trong trận đặt cỡ bằng `@media` ở `screens/battle.js`. So sánh bằng `?text=normal` / `?text=big` / `?text=auto`. Đã xem trên trình duyệt cỡ điện thoại 390×844, chưa xem trên điện thoại thật
- Rà 64 tướng 5 sao so với bảng gốc (v282, mục 3cr, Q77): sửa lỗi trong trận, đối chiếu 239 buff, debuff với bảng gốc, đưa cỡ và chỗ đặt hình buff về đúng bản gốc, thêm cánh Bổ Hoàn đầu trận. Đã chạy các bộ test trận bằng khung rút gọn và xem trận mẫu của đủ 64 tướng trên Chrome; chưa chạy `mvn test`, chưa đánh trên server dự án
- Lực chiến gồm Viện Quân ở mọi nơi (v277, mục 3cs): thanh VS trong trận, video, đánh ải, đội mang HP giữa các trận, Đấu Trường Toàn Dân. Nguồn chung `TeamBuild.totalPower` / `BattleReportDto.teamPower`, gắn thưởng vào biên bản bằng `withRewards` để không rơi Viện Quân; test đã qua, chưa xem trên trình duyệt

**Chưa làm** (đặc tả trong `docs/TINH_NANG_CHUA_LAM.md`):
- Sự kiện
- Chờ chủ dự án quyết định: Võ Đạo (liên server; đấu bot hay bỏ), đánh bán tự động (BL-47)

**Trước khi public:** gỡ APK khỏi git và lịch sử git; tắt `academy.dev.player-level`, `academy.dev.keep-resources`; thay tài sản bản quyền.

## 5. Việc tiếp theo
- [ ] (chủ dự án điền)
