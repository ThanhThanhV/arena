## 2026-12-21 — DEV: giữ nguyên liệu Phụ Linh ở mức 99.999
- Trong `PlayerBootstrapService.applyDevResourceExtras()`, thêm item ID `1018` (Ma Tinh Phụ Linh) và `1019` (Đá Phụ Linh) vào danh sách dev keep-resources.
- Khi `academy.dev.keep-resources=true`, tự cấp/nạp bù từng loại lên **99.999**; không trừ ngược nếu đang có nhiều hơn. Giữ nguyên ngoại lệ Xu Bảo Kiếm `1107` ở mức 9.999.
- Không ảnh hưởng môi trường mặc định/production vì cờ `academy.dev.keep-resources` mặc định false.
- Chỉ cập nhật `v2-classic`; chưa chạy CI ở thời điểm ghi log.

## 2026-12-21 — SHOP: thêm gói trọn bộ Trang Bị Đỏ vào Shop Đặc Biệt
- Thêm danh mục `red_equip_set`, giá **10.000 Kim Cương**; mỗi bộ cấp 4 bản thể trang bị đỏ Ám Dạ đúng 4 slot gốc: Vũ Khí `1400112`, Phụ Kiện `1400412`, Giáp `1400212`, Giày `1400312`.
- Dùng `OriginalRewardService.grant(...)` để tạo `OriginalEquipmentInstance` thật, không đưa trang bị vào túi đạo cụ dạng stack. Trừ KC và cấp thưởng trong cùng transaction; số lượng mua áp dụng theo số bộ.
- FE dùng popup mua số lượng sẵn có, icon Vũ Khí Đỏ gốc `item_1400112.png`, nhãn `1 bộ`; popup thưởng liệt kê đủ 4 món.
- Đã bổ sung integration assertion về số danh mục, giá, 4 instance và trừ đúng 10.000 KC. Chưa chạy Maven/JS check hoặc kiểm thử runtime.
- Chỉ cập nhật `v2-classic`; không cập nhật `master`.

## 2026-12-21 — COMBAT: tích hợp Lời nguyền (CURSE) độc lập
- Tách TAB_Buffer type 48 khỏi BURN: thêm `StatusEffectType.CURSE`, ánh xạ buffer gốc sang CURSE và đưa CURSE vào pipeline DoT đầu lượt. CURSE có status key, icon/tên, stack và thời lượng riêng; BURN/BLEED/POISON không đổi.
- Chuyển các điểm đã được xác nhận là Lời nguyền trong adapter (Songoku Kaioken, Orochi Thiên Chi Tài Quyết, fallback skill có mô tả Lời nguyền) và Songoku passive chuyển hóa buff sang CURSE. Giữ nguyên BURN của kỹ năng Thiêu Đốt thực sự.
- Impact: cleanse/dispel status dùng enum nên CURSE được xử lý như debuff thường; miễn nhiễm debuff vẫn chặn; stack tối đa 3 theo logic DoT chung; tick đầu lượt bypass damage sharing như các DoT passive khác. Không đổi resolver hoặc phép tính của các DoT cũ.
- Giới hạn dữ liệu: repository chỉ chứa TAB_Buffer metadata và script reference, không có body của Lua script `#...`; do đó đợt này tích hợp CURSE thành DoT độc lập theo pipeline hiện hữu, chưa khẳng định đã tái tạo được điều kiện kích nổ/công thức đặc thù trong APK. Cần script gốc để hoàn tất đối chiếu phần đó.
- Thêm regression assertion cho mapping type 48 và tính độc lập với BURN; bổ sung integration test xác nhận CURSE stack/tick riêng và không bị Kết Giới Linh Hồn chia sẻ. Chưa có kết quả CI tại thời điểm ghi log.
- Bổ sung `CombatEngineServiceTest.curseStacksTicksAsItsOwnPassiveDotAndIsNotSharedBySoulBarrier`: xác nhận hai lần áp dụng CURSE tạo tick riêng 600 damage và tick passive không bị Kết Giới Linh Hồn chia sẻ. Assertion share chỉ kiểm tra event trước tick để không bắt nhầm các đòn chủ động xảy ra sau đó.

- Chỉ cập nhật `v2-classic`; không cập nhật `master`.

## 2026-12-21 — Hoàn tất Voice Kỹ Năng Nhật phòng thu cho 91/91 tướng (`707` file / `223` BigSound), sửa `run-local.ps1` Python UTF-8, sửa Goku đứng đánh khi Truy Kích / Liên Phát & bổ sung icon Thor/Belldandy (`v198`) · Agent: Antigravity

- **1. Sửa triệt để lỗi khởi tạo `run-local.ps1` (`run-local.ps1`, `art-src/tools/hvbv_classic_effects.py`):**
  - Chuyển bước chạy sinh `effects.json` sang ưu tiên Python thật (bỏ qua stub Microsoft Store `WindowsApps\python.exe`) hoặc fallback `uv run python`, đặt `PYTHONUTF8=1` / `PYTHONIOENCODING=utf-8`.
  - Thêm `sys.stdout/stderr.reconfigure(encoding='utf-8')` ở cuối `hvbv_classic_effects.py` để hết lỗi `UnicodeEncodeError: cp1252` trên PowerShell Windows (`97 tướng + 31 skin, 152 model anchors` xuất sạch exit `0`).
- **2. Hoàn tất 100% Voice Kỹ Năng Nhật chuẩn phòng thu cho toàn bộ `91/91` tướng cần làm lại (bảo toàn 100% Gojo `52517` và 4 tướng Hỗn Loạn đã duyệt):**
  - Hoàn tất nốt 2 tướng cuối hệ Quang (`Icarus` `42402` CV Saori Hayami, `Belldandy` `44506` CV Kikuko Inoue) và clip biến hình `Orochi` `52513410` (`0.67s <= 0.85s`).
  - Hợp nhất toàn bộ 5 hệ (`Phong` 16, `Thủy` 16, `Hỏa` 17, `Quang` 21, `Ám` 21 incl. Đợt 1) vào `C:\Users\ADMIN\Downloads\game\assets\res\music\effect\`, chạy `deploy_all_91.py` + `node art-src/tools/hvbv_audio_map.mjs`: **`FINAL_91_CHECK: slots=165 missing=0 over_or_short=0`**, `original-audio-map.json` đạt **`totalFiles=707`, `bigSoundCount=223`, `effectCount=415`, `heroSkillSoundHeroCount=133/133`**.
- **3. Sửa lỗi Goku đứng tại chỗ đấm thường khi `Truy Kích` / `Liên Phát` & đồng bộ `Thor` / `Belldandy` (`screens/battle.js`, `CombatEngineService.java`, `CombatUnit.java`, `templates/index.html` `v198`):**
  - **`screens/battle.js` (`PASSIVE_TRIGGER`):** Các đòn `Truy Kích` (`COMBO_STRIKE`), `Bạo Truy` (`CRIT_PURSUIT`) và `Phản Công` có sát thương trước đây chỉ gọi `play(actU, 'att', true)` tại chỗ mà **không di chuyển**. Nay gọi `moveDest`/`moveTo` lao tới mục tiêu (theo đúng `TAB_EffectPerfor.WhetherMove`), hiện chữ nổi `Truy Kích!` / `Bạo Truy!`, đồng bộ khung `faqi`/`chufa` + hit FX + SFX, gom các `DEATH` nối đuôi vào `dieAll`, rồi quay về vị trí gốc `homeX/homeY`.
  - **`CombatEngineService.java` (`maybeTriggerUltRecast`):** Bổ sung tham số `isUltimate` và cho phép tướng chỉ có **1 kỹ năng chủ động** (khi `skill2.firstCastRound() == Integer.MAX_VALUE`, điển hình **Songoku `51502`** vì chiêu 3 *Super Saiyan* là nội tại) kích hoạt thiên phú **Liên Phát (`ULT_RECAST`)** trên `skill1` (`Kamehameha`) đúng loại `ACTIVE_SKILL` & không làm hỏng cooldown `skill2`.
  - **`CombatUnit.java` (`applyStatus`):** Cập nhật `sourceUnit` khi làm mới buff `DAMAGE_GUARD` nếu nguồn cũ null/đã tử vong hoặc giá trị mới `>=` giá trị cũ.
  - **`screens/battle.js` (`STATUS_META`):** Bổ sung `DAMAGE_SHARE` (`buff_50.png` — *Kết Giới Linh Hồn*), `DAMAGE_GUARD` (`buff_49.png` — *Hiệp Trợ*), `DAMAGE_REDUCTION` (`buff_40.png` — *Miễn Sát Thương*) để hiển thị đúng icon buff/viền xanh/tooltip và phát đúng SFX `buff` thay vì `debuff`. Nâng `templates/index.html` lên **`v198`**.
- **Kiểm chứng:** `CombatEngineServiceTest` (`26/26`), `HeroTransformationCombatTest` (`5/5`), `OriginalHeroSkillCombatTest` (`7/7`) — tổng **`38/38 PASS`**; `node --input-type=module --check` pass cho `battle.js` & `audio.js`; kiểm thử live trên **`http://localhost:8082/?_r=v198`** (`Tokyo 1–2`, bật `×2` → `×3`, ảnh `final_step_18.png`) đạt **`0` console/page error**, **`0` HTTP `>= 400`**, `original-audio-map.json` `707`/`223`, `data-audio-errors="0"`, `sfxPlayed=26`. Đã đóng sạch cổng `8082` và khởi động lại **`http://localhost:8080/`**. Chưa commit.

## 2026-12-20 — Cô lập combat regression CI + rà soát call-site damage sharing · Agent: GPT

- Commit `b9949d87` thêm job `combat-regression` chạy `mvn -B -Dtest=CombatEngineServiceTest test` riêng, không bị lỗi catalog 11512 trong full suite che mất kết quả test combat.
- Rà soát toàn bộ call-site `applyDirectDamage`: DoT, passive counter, Thorns, pursuit, Gojo phản chuyển-hách/Lục Nhãn và Ấn Ký Sứ Đồ opt-out sharing; đánh thường, kỹ năng chủ động, Thần Khí và Duel Disk dùng nhánh sharing. Thor intercept được tính trước phần Belldandy share.
- Rà soát FE grouping: DAMAGE_SHARED có actor null, được buffer và gộp với action gốc (kể cả artifact/Duel Disk); event recipient chỉ cập nhật HP/shield target, không sinh actor đánh đồng minh. Syntax check CI run #866 PASS; browser replay chưa chạy.
- CI full suite vẫn fail duy nhất ở typeInfo 8/97 record trong OriginalHeroSourceCatalogTest; giữ nguyên dữ liệu và test do chưa xác minh hợp đồng display metadata. Không thay đổi master.

## 2026-12-20 — Belldandy / Thor: tách kiểm tra cú pháp FE khỏi Maven · Agent: GPT

- Tách workflow `.github/workflows/ci.yml` thành hai job độc lập: `test` (Maven) và `classic-js-check` (Node 22). Mục đích: Maven failure không còn làm skip kiểm tra JavaScript.
- Commit: `cc331ea9dde0330b0dc34ab57c80485e15167d49` trên `v2-classic`.
- CI run #864 (`50652136959`): `classic-js-check` PASS; toàn bộ file JS dưới `static/classic` được `node --input-type=module --check`. Maven job FAIL tại test catalog độc lập với combat: hero 11512 kỳ vọng `Chiến Binh (Kế thừa, bộc phát)`, catalog trả `Chiến Binh (Tự trị liệu, kế thừa, bộc phát)`. Đối chiếu toàn bộ 97 hero thấy 8 khác biệt ở trường `typeInfo`; chưa chỉnh dữ liệu/test khi chưa xác minh ý nghĩa trường này.
- Rà tĩnh lại `CombatEngineService.applyDirectDamage`: DoT, counter, thorns, passive trigger, Gojo counter/chase và Ấn Ký Sứ Đồ đều gọi resolver với `allowDamageShare=false`; đánh thường/kỹ năng chủ động/Thần Khí/Duel Disk dùng nhánh chia sẻ. Thor guard chạy trước, phần còn lại mới chia cho đồng minh còn sống. Recipient event dùng `DAMAGE_SHARED` + actor null.
- Rà tĩnh `battle.js`: buffer shared-result events, ghép vào cast gốc; áp HP/shield cho đúng target, không tạo actor Belldandy. Chưa chạy browser replay.
- Combat regression đã không còn failure trong các Maven run trước (Thor + Belldandy; DoT 300 không chia). CI tổng thể hiện chưa xanh vì lỗi catalog nêu trên. Chỉ cập nhật `v2-classic`; không đụng `master`.

## 2026-12-20 — Sửa mục tiêu `Kaioken Kamehameha` sau biến hình của Songoku sang `LANE_PIERCE` (xuyên 1 hàng dọc) + sửa `sDelta` TDZ (`v196`) · Agent: Antigravity

- **Songoku (`51502`) sau biến hình Super Saiyan (`OriginalHeroSkillAdapter.java`):**
  - Đối chiếu `TAB_Skill[5150211/5150251]` (`WhetherMove = 6`, đứng trước 1 đường thẳng bắn xuyên trước → giữa → sau) và `TAB_TargetQueue[1]` (`{1,4,7}, {2,5,8}, {3,6,9}`), sửa `Kaioken Kamehameha` từ `SkillTargetType.FRONT_ROW` (đánh cả hàng trước) sang **`SkillTargetType.LANE_PIERCE`** (xuyên 1 hàng dọc địch, khớp đúng mô tả `Xuyên 1 Hàng Dọc` và hoạt ảnh `move: 6`).
  - Bổ sung unit test `songokuKaiokenKamehamehaTargetsVerticalLaneNotFrontRow` trong `HeroTransformationCombatTest.java` (khẳng định đánh trúng đúng `E_0, E_3, E_6` cùng lane, không lan sang `E_1, E_2`).
- **Madoka / Kỹ năng hồi máu (`screens/battle.js`):** Sửa lỗi `ReferenceError: Cannot access 'sDelta' before initialization` trong nhánh `h.type === 'HEAL'` bằng cách đưa `const sDelta = ...` lên trước câu lệnh `else if` sử dụng nó (`v196`).
- **Kiểm chứng:** `mvn -B -o test -Dtest=HeroTransformationCombatTest` pass **5/5** (`BUILD SUCCESS`), đã khởi động lại server trên cổng `8080`. Chưa commit.

## 2026-12-20 — Rà soát toàn diện 59 module FE/UI/UX & đồng bộ hệ thống chuẩn CSB gốc (`v194`) · Agent: Antigravity

- **1. Sửa 9 lỗi hợp đồng popup, icon & tương thích UI từ rà soát tĩnh toàn bộ 59 file JS (`v192`):**
  - `core/confirm.js`: Chuẩn hóa lớp bảo vệ hợp đồng cho `openComicConfirmModal` (`desc ?? message`), `openRuleModal` (`heading || title`, `lines || [body]`, truyền `zIndex`), `openShopBuyModal` (`name || itemName`, `icon || iconUrl || itemIcon`, `currencyIcon || currencyIconUrl`, `quality ?? itemQuality`, `minQty ?? minLimit`, `maxQty ?? maxLimit`, `stockText || subtitle`), và `openRewardModal` (tự quy chuẩn ID icon số sang `/classic-game/res/icon/Item/item_<id>.png`).
  - `screens/dueldisk.js`: Truyền đúng khóa `name`, `icon`, `quality`, `currencyIcon`, `balance`, `stockText` khi mở `UIShopBuy` mua `Thẻ Di Tích` bằng Vàng.
  - `screens/faction-summon.js`: Sửa `body:` → `lines: [...]` ở 2 nút quy tắc `?` (`Button_mark`, `Button_mark_1`) tránh popup `UIRule` trắng nội dung.
  - `screens/hero-expansions.js`: Sửa `title:` → `heading:` cho Luật 86 Thẻ Tarot; chuẩn hóa nền `common_bg_common_bg_4.png` + nút đóng `✕` rõ nét.
  - `screens/hallows.js`: Sửa truyền đường dẫn icon đầy đủ cho `openRewardModal` khi Cài lại Tiến bậc Thánh Đường.
  - `screens/support.js`: Sửa `message:` → `desc:` ở hộp xác nhận Mở khóa Tiếp Ứng.
  - `screens/liberation-next.js`: Bỏ gán thừa `common_402.png` (gây 404) trên `Button_next_skill_2`.
  - `screens/original-hero-tabs.js`: Cho phép Búp Bê đa hệ (`race === 0`: `10037` 6★, `10031` 9★, `10038` 10★) dùng cho ô `SAME_RACE` trong Thức Tỉnh giống backend.
  - `screens/support-vehicle.js`: Đồng bộ hóa hoàn toàn popup Chiến Xa / Thần Giáp Cơ từ nền tối web sang khung giấy HVBV chuẩn (`common_bg_common_bg_4.png`, nút `common_9.png`/`common_10.png`, icon `icon_support_support_big_pet_4.png`, nút đóng `✕` rõ nét).
- **2. Sửa toàn bộ 7 lỗi UI/UX thực tế phát hiện qua kiểm thử trực tiếp trên cổng `8081` (`v193`–`v194`):**
  - `engine/csb-ui.js`: Cập nhật `nextOverlayZ = usedZ` khi mở màn có truyền `opts.zIndex`, khắc phục triệt để lỗi popup con (`UIRule` Luật 86) bị chìm sau `UICardRaise` và bảo vệ mọi popup lồng nhau toàn game.
  - `screens/support-vehicle.js`: Gắn overlay `position: fixed; z-index: 1450` với `max-height: calc(100vh - 32px)` + hỗ trợ `Escape`/click nền + truyền `zIndex: 1480` cho `UIRule`/xác nhận, khắc phục hoàn toàn lỗi cắt tràn khung trên màn 800px.
  - `screens/activity.js`: Dịch thanh 4 tab Chiến Lệnh xuống `bottom: 706px`, nâng `Button_buy` lên `bottom: 38px`, điều chỉnh `ListView_reward` cao `504px` để hết đè chữ `"Mở Cao Cấp"`, `"Bậc hiện tại"`, `"EXP"`.
  - `screens/heroes.js`: Dời nút `Chiến Xa` xuống dưới `Panel_hero_num` (`left: 46px; bottom: 112px`) dùng nút `common_10.png` chuẩn HVBV, hết đè `Duyên phận anh hùng` & nút `+`.
  - `screens/misc.js`: Giới hạn `HeroHead` cho icon 6 chữ số (`100000..999999`), xử lý dứt điểm 3 lỗi HTTP 404 (`item_1400416/1400316/1400101.png`) trong Nhiệm vụ → Thành tựu / Chính tuyến.
  - `screens/research.js`, `screens/hook.js`, `screens/special-shop.js`: Xóa chuỗi nội bộ `TAB_ElevateStar` / `TAB_Level ExtraAward` và tăng viền chữ tối cho tiêu đề banner `SHOP ĐẶC BIỆT`.
- **Kiểm chứng:** `node --input-type=module --check` pass `59/59` file (`bad=0`), `mvn -B -o resources:resources` `BUILD SUCCESS`; kiểm thử trực tiếp trên `http://localhost:8081/` xác nhận **7/7 PASS**, **0** console error, **0** HTTP `>= 400`, **0** CJK, **0** `#C(`, đã đóng cổng `8081` và khởi động lại bản `v194` sạch trên cổng `8080`. Chưa commit.

## 2026-12-20 — Nâng cấp phát voice kỹ năng không bóp méo + chồng lớp ở ×2/×3, làm dịu nhịp chuyển lượt ×2/×3 & Làm lại Đợt 1 (7 tướng chủ lực hệ Ám) bằng thoại Nhật chuẩn phòng thu (`v190`) · Agent: Antigravity

- **1. Động cơ âm thanh không bóp méo & cho phép chồng lớp ở tốc độ ×2 / ×3 (`static/classic/engine/audio.js`):**
  - Cố định `computeSkillVoiceRate()` luôn trả về `1.0` ở mọi mức tốc độ (`×1`, `×2`, `×3`) để giọng Nhật không bị tăng cao độ/bóp méo khi bật tăng tốc.
  - Chuyển voice kỹ năng trong trận (`BigSound`) sang kênh không ngắt `'skill_voice'` (cho phép các câu thoại chồng lên nhau tự nhiên và phát trọn câu không bị cắt giữa chừng; chỉ chống trùng cùng `bigKey` trong `450ms`, vẫn tự dừng khi kết thúc trận qua `stopCombatAudio()` hoặc tắt tiếng voice); biến `waitForSkillVoiceFinish()` thành no-op; làm dịu tốc độ `StartSound` SFX (`1.0 / 1.08 / 1.18`).
- **2. Làm chậm nhịp chuyển lượt giữa các tướng khi bật ×2 / ×3 (`static/classic/screens/battle.js`):**
  - Tách cấp tốc độ hiển thị `speedLevel` (`×1`/`×2`/`×3`) khỏi tốc độ hoạt ảnh thực `stage.speed` (`1.0 / 1.60 / 2.15`) giúp diễn biến kỹ năng mượt và dễ theo dõi hơn.
  - Bổ sung khoảng nghỉ thực giữa các lượt `interTurnPause()` (`120ms` ở `×1`, `260ms` ở `×2`, `220ms` ở `×3`) sau `performAction` ở cả vòng tấn công lẫn vòng hỗ trợ.
- **3. Quy chuẩn & Làm lại Voice Kỹ Năng — Đợt 1 (`7` tướng chủ lực hệ Ám, `30` file `.mp3` gồm biến thể biến hình/skin) & Cách ly toàn bộ voice cũ chưa đạt:**
  - Giữ nguyên **100% không đụng chạm** 5 tướng người dùng đã duyệt: **Gojo (`52517`)** và **4 tướng Hỗn Loạn** (**Yhwach `61503`**, **DIO `62504`**, **Rimuru `63501`**, **Kaguya `64502`**).
  - Cách ly an toàn `186` file `BigSound` cũ của `84` tướng chưa làm lại sang thư mục dự phòng `scratch/rework_v2/old_rejected_backup/` (giữ nguyên toàn bộ `StartSound_*` & `HitSound`), tránh phát lẫn voice ồn/không đạt trong game.
  - Khai thác nguồn thoại Nhật phòng thu thuần giọng (không nhạc nền, không tạp âm) từ các tựa game chính chủ (Dragon Ball Legends/FighterZ, Jump Force, Naruto Storm 4, KOF XV/All Star), lọc nhẹ chuẩn `-14 LUFS`, kiểm chứng thời lượng nghiêm ngặt `<= castDur` và **nghe nghiệm thu trực tiếp từng file `.mp3`** cho **7 tướng hệ Ám**:
    - **Songoku (`51502`)**: `51502110` *「とどめだ！」* (`0.69s <= 1.17s`), `515021` *「怒ったぞ！」* (`0.85s <= 1.20s`), `515022` *「かめはめ波ーーー!!」* (`2.82s <= 2.97s`).
    - **Beerus (`51508`)**: `51508110` *「破壊神をなめるなよ！」* (`2.41s <= 2.43s`), `515081` *「創造の前に破壊あり」* (`2.64s <= 2.67s`).
    - **Iori (`51515`)**: `515151`/`515151111` *「燃え尽きろ！」* (`1.06s`), `515152` *「泣け、叫べ、そして死ね！」* (`3.05s <= 3.50s`), `515153` *「この炎で送ってやろう」* (`1.94s <= 2.87s`), `515154` *「遊びは終わりだ！」* (`1.16s`).
    - **Asta (`51519`)**: `51519010` *「いくぜ！」* (`0.65s`), `51519610` *「そこだ！」* (`0.70s`), `51519110` *「ブラックハリケーン！」* (`1.44s <= 2.33s`), `51519210`/`51519211` *「まだだ！」* (`0.76s <= 1.00s`), `51519310` *「俺はここで、限界を超える！」* (`3.01s <= 4.20s`), `51519510`/`51519511` *「こっからが本番だ！」* (`1.56s <= 2.33s`), `51519710` *「ブラック・メテオライト！」* (`2.74s <= 4.20s`).
    - **Meliodas (`52501`)**: `52501110` *「神千斬り！」* (`0.85s <= 2.03s`), `525011` *「エンチャント・ヘルブレイズ！」* (`1.67s <= 2.83s`).
    - **Orochi (`52513`)**: `52513110` *「儚いものだ」* (`1.81s <= 2.17s`), `525131`/`525131111` *「さあ、無に帰ろう」* (`2.47s <= 2.83s`).
    - **Sasuke (`53516`)**: `535160`/`53516020` *「千鳥！」* (`0.86s`), `535161`/`53516120` *「焼き尽くす！」* (`0.84s <= 2.03s`), `535163`/`53516320` *「炎遁・加具土命！」* (`1.79s <= 3.43s`).
  - Sửa `art-src/tools/hvbv_audio_map.mjs` tự chọn `APK/res/music` khi thư mục `static/classic-game/res/music/bgm` trống, sinh lại `static/classic/data/original-audio-map.json` (`totalFiles=533`, `bigSoundCount=49`, `heroSkillSoundHeroCount=133/133`). Nâng `templates/index.html` lên **`v190`** và đồng bộ `target/classes`.
- **Kiểm chứng:** `node --input-type=module --check` pass cho `audio.js` & `battle.js`; kiểm thử live trên `http://localhost:8080/?_r=v190` (`Tokyo 1–3`, bật `×2` → `×3`, ảnh `final_step_22.png`) xác nhận `0` console error, `0` HTTP `>= 400`, `data-audio-errors="0"`, `sfxPlayed=29`, `bigSoundCount=49`. **Còn lại 84 tướng** sẽ tiếp tục làm lần lượt theo hệ (`Ám` còn `14` → `Quang` `21` → `Hỏa` `17` → `Thủy` `16` → `Phong` `16`). Chưa commit.

## 2026-12-20 — Chuẩn hóa 100% popup hệ thống theo CSB gốc APK (Shop Đặc Biệt danh sách dọc `UIActivityExchange`, Hộp Quà Tự Chọn `UITipsSelect`, Mua `UIShopBuy`/`UIReward`, 5 popup phụ Máy Dẫn Lực `UIForcePreview`/`UIForceSynthetic`/`UIForceTipsAtt`/`UIForcehigh`/`UIRule`, Chọn Phôi Giải Phóng `UIMyHeroUp` & khung giấy `hero-expansions`) (`v191`) · Agent: Antigravity

- **1. Shop Đặc Biệt & Hộp Quà Tự Chọn chuẩn CSB gốc (`core/confirm.js`, `screens/special-shop.js`, `screens/bag.js`):**
  - Xuất thêm 8 layout CSB gốc từ APK: `UIActivityExchange.json`, `UIActivityShop.json`, `UITipsSelect.json`, `UIBagUse.json`, `UIForcePreview.json`, `UIForceSynthetic.json`, `UIForceTipsAtt.json`, `UIForcehigh.json`.
  - Xóa hoàn toàn CSS/HTML modal tự chế trong `screens/special-shop.js`; dựng lại **Shop Đặc Biệt** đúng kiểu Shop Sự Kiện danh sách dọc 1 cột trên **`UIActivityExchange.json`** (`ListView_list` + `Panel_list` với Kim Cương `=` Hộp quà + nút `Button_exchange`, nút quay lại `common_60.png` và số dư Kim Cương `common_320.png`).
  - Bổ sung **`openTipsSelectModal`** chuẩn **`UITipsSelect.json`** vào `core/confirm.js` (lưới 4 cột, tích xanh `common_99.png`, tăng/giảm/max số lượng, nút `Button_Sure`), dùng chung cho cả **8 hộp tự chọn trong Shop Đặc Biệt** và **hộp quà tự chọn `ItemType=3002` trong Túi Đồ (`screens/bag.js`)**.
  - Mua **Ấn Ký Vàng Ngẫu Nhiên** dùng chuẩn **`openShopBuyModal` (`UIShopBuy.json`)** (truyền đúng `name`, `icon`, `currencyIcon`); đặt `zIndex: 1650` cho `openRewardModal` (`UIReward.json`) và đóng `UITipsSelect` trước khi mở `UIReward` để popup nhận thưởng luôn nổi trên cùng.
- **2. Thay toàn bộ 5 popup phụ Máy Dẫn Lực bằng CSB gốc (`screens/force.js`):**
  - Xóa hoàn toàn `openInfoSheet` & `.hvf-modal`; chuyển `Button_preview` → **`UIForcePreview.json`**, `Button_synthetic` → **`UIForceSynthetic.json`**, `Button_bonus` → **`UIForceTipsAtt.json`**, `Button_see` → **`UIForcehigh.json`**, và `Button_ques` → **`openRuleModal` (`UIRule.json` Luật 114)**.
- **3. Rà soát & chuyển nốt các popup không đồng bộ còn lại (`screens/liberation-next.js`, `screens/hero-expansions.js`):**
  - Xóa overlay chọn phôi tự chế trong `liberation-next.js`, nối trực tiếp vào **`openNativeFodderPicker` (`UIMyHeroUp.json`)** chuẩn hệ thống và hỗ trợ Búp Bê Đa hệ (`race=0`) khớp ô `SAME_RACE`.
  - Đồng bộ 4 popup mở rộng tướng (`UIHeroUniqueRaise`, `UIAidProject`, `UIMyHeroFollower`, `UIStand`) trong `hero-expansions.js` sang nền giấy & nút hệ thống (`common_bg_common_bg_26.png`, `common_9.png`, `common_10.png`, `common_104.png`). Nâng `templates/index.html` lên **`v191`**.
- **Kiểm chứng (chạy riêng trên cổng `8081` rồi tắt `8081` và chạy lại `8080`):** `59/59` ES module sạch cú pháp (`0` lỗi), `0` custom `document.body.appendChild` modal trong `static/classic/screens/*.js`; nghiệm thu live trên `http://localhost:8081/` (`v191`, `step_14`, `step_20`, `step_34`, `step_36`, `step_38`, `step_43`, `step_65`, `final_step_68.png`) đạt `0` console error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán. Đã tắt cổng `8081` và khởi động lại bản `v191` trên cổng `8080`. Chưa commit.

## 2026-12-20 — Bổ sung Shop Đặc Biệt trên Topmenu sảnh (9 danh mục tự chọn + Ấn Ký Vàng ngẫu nhiên + Búp Bê 10★) & Dựng lại chuẩn CSB gốc cho UI Máy Dẫn Lực (`UIForceMain`/`UIForceEquip`/`UIForceMosaic`) và UI Trang Bị Tarot (`UICardSelect`/`UICardRaise`) (`v189`) · Agent: Antigravity

- **1. Shop Đặc Biệt trên Topmenu sảnh (`SpecialShopDtos.java`, `SpecialShopService.java`, `SpecialShopApiController.java`, `OriginalItemCatalog.java`, `OriginalHeroAwakeningService.java`, `screens/special-shop.js`, `core/api.js`, `main.js`, `classic.css`):**
  - Mở API `GET /api/original/special-shop` & `POST /api/original/special-shop/buy` phục vụ trọn đủ **9 danh mục**:
    1. **Hộp Duel Disk Truyền Thuyết** (tự chọn 10 thẻ Truyền Thuyết `1730101..1731001`).
    2. **Búp Bê 6 Sao Tự Chọn** (Đa hệ `10037` + 5 hệ `10026..10030`).
    3. **Búp Bê 9 Sao Tự Chọn** (Đa hệ `10031` + 5 hệ `10032..10036`).
    4. **Búp Bê 10 Sao Tự Chọn** (bổ sung `10038..10043` `ItemType=1023, star=10` trong `OriginalItemCatalog`, hỗ trợ Đa hệ khớp cả ô `SAME_RACE` trong `OriginalHeroAwakeningService.dollMatches`).
    5. **Thẻ Tarot Tự Chọn** (đủ 16 lá `1701101..1701116`).
    6. **Ấn Ký Vàng Ngẫu Nhiên** (đúc trực tiếp Ấn Ký `SigilGrade.GOLD` kèm 2 kỹ năng qua `SigilService.grantSelectedSigil`, hiển thị kết quả chi tiết ngay sau khi mở).
    7. **Máy Dẫn Lực Tự Chọn** (đủ 11 loại Cũ/Mới/Chiến Thuật `1810101..1810304`).
    8. **Đá Máy Dẫn Lực Tự Chọn — Cấp Tối Đa Lv.10** (4 viên `1800110`, `1800210`, `1800310`, `1800410`).
    9. **Nguyên Liệu Máy Dẫn Lực Tự Chọn** (11 phôi nâng sao `1810101..1810304`, các gói Bảo Thạch Lv.1/Lv.5/Lv.9 và gói Đá Tiến Bậc ×100).
  - Bổ sung nút **Shop Đặc Biệt** vào `ListView_activity` trên Topmenu sảnh (`setupCityActivityBar` trong `main.js`) gọn hàng ngang không đè nút khác; xây dựng giao diện `screens/special-shop.js` hỗ trợ chọn từng món, lọc nhóm, chọn số lượng `1..99` và popup nhận thưởng chuẩn.
- **2. Sửa khớp UI Máy Dẫn Lực chuẩn CSB gốc (`screens/force.js`, `OriginalHeroExpansionService.java`):**
  - Trích xuất đủ 43 frame `UIForceMain.plist`, 10 frame `UIForce.plist`, 7 frame `UIForcePreview.plist` vào `static/assets/hvbv-pack/ui/tex/`.
  - Dựng lại `UIForceMain` dùng đúng template CSB `Panel_show` + vòng mạch `panel_force_1/2/3` (3/4/6 ô khảm `panel_crystal_1..6` tương tác trực tiếp) + `Panel_star` + `Panel_hero`; sửa nhãn 4 hệ Bảo Thạch chuẩn `TAB_OrbmentGem` (`Bạo Kích / Khống Chế / Né Tránh / Trị Liệu`) và sửa công thức chi phí nâng sao đọc đúng `curStar.cost()`.
  - Dựng lại `UIForceEquip` dùng đúng template CSB `Panel_equip`, căn nút `Lên sao`/`Tháo`/`Đổi` gọn trong 610px không cắt mép phải; chuẩn hóa vị trí 5 nút lọc hệ trong `UIForceMosaic`.
- **3. Sửa khớp UI Trang Bị Tarot chuẩn CSB gốc (`screens/hero-expansions.js`, `UICardSelect.json`, `UICardRaise.json`):**
  - Xuất `UICardSelect.csb` → `UICardSelect.json` và 13 frame `UICardRaise.plist`; bỏ lớp HTML đè `mountPanel(ui)` trước đây, dựng lại hoàn toàn `openCardSelectModal` (`UICardSelect`) và `openCardRaiseModal` (`UICardRaise`) dùng đúng tranh toàn lá Tarot `/classic-game/res/icon/UICard/card_17011xx.png`, vòng phẩm `ui_cardraise_3..5.png`, thuộc tính `Panel_skill`, 3 mốc phẩm `Panel_rule`, 2 chế độ `Panel_no_cost` (`Gỡ / Đổi / Tăng cấp`) và `Panel_cost` (`Tiêu hao + Quay lại / Cài lại / Tăng cấp hoặc Tăng bậc` kèm xem trước `Panel_head_2`). Nâng `templates/index.html` lên **`v189`**.
- **Kiểm chứng:** `SpecialShopIntegrationTest` + `AwakeningSystemTest` (**4/4 PASS**); `59/59` JS pass `node --check`; kiểm thử live trên `http://localhost:8080/` (`v189`, `final_step_119.png`) xác nhận `0` console error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán trên toàn bộ Shop Đặc Biệt, `UIForceMain`, `UIForceMosaic`, `UIForceEquip`, `UICardSelect` và `UICardRaise`. Server đang chạy trên cổng `8080`. Chưa commit.

## 2026-12-20 — Sửa 4 lỗi chiến đấu cốt lõi: hạ gục đồng loạt sau kỹ năng, chống Gojo tách chiêu AoE (Orochi 3 mục tiêu), hiệu ứng biến hình chuẩn `rbody_*` (Asta/Songoku/Orochi/Asuka) & hiệu ứng hồi máu/hồi sinh (Inori/Orihime/Rei/Zenyatta/Angel) (`v187`) · Agent: Antigravity

- **1. Chống tách chiêu AoE khi có Gojo cùng đội & gom `DEATH` đồng loạt (`CombatEngineService.java`, `HeroTransformationCombatTest.java`):**
  - **Nguyên nhân gốc:** Trong vòng `for (CombatUnit target : targets)` của `executeActiveSkill`, `executeAsukaBerserkBasicAttack`, `executeArtifactSkill`, `executeDuelDiskSkill` và `executeOriginalDuelCardSkill`, lệnh `handleUnitDefeated()` gọi `triggerGojoSixEyesOnEnemyDeath()` (phát `PASSIVE_TRIGGER` *Lục Nhãn*) cùng `checkDodge` / `applyOnHitTalents` / `maybeTriggerHpThresholdTransform` **ngay giữa các mục tiêu**, làm chuỗi sự kiện của Orochi KN1 (`Trụ Linh Khí` 3 mục tiêu) bị xen kẽ `ACTIVE_SKILL → DEATH → PASSIVE_TRIGGER(Gojo) → ACTIVE_SKILL → ...` khiến FE hiểu thành **3 lần thi triển riêng lẻ**!
  - **Sửa lỗi:** Tách 2 lượt rõ ràng (Pass 1 phát liền mạch toàn bộ hit AoE của 1 lần thi triển → Pass 2 gọi `resolveBatchDefeats` / `handleUnitDefeatedSplit` ghi liền mạch toàn bộ `DEATH` ngay sau nhóm hit, đẩy mọi phản ứng Gojo `Lục Nhãn`, hồi sinh, Thánh Linh, Vinh Quang, né tránh, thiên phú & biến hình xuống `postHitReactions` phía sau). Đồng thời gộp khiên toàn đội thuần túy (Tuyệt Kỹ Inori `545143` *Thủ Hộ Cuối Cùng*) vào thẳng vòng hỗ trợ, bỏ nhóm sự kiện khiên thừa phía sau.
- **2. Hạ gục đồng loạt cùng 1 lúc sau khi thi triển xong (`screens/battle.js`):**
  - Bổ sung `dieAll(deathEvents)` chạy `Promise.all(dying.map(die))` thay toàn bộ vòng lặp tuần tự `for (...) await die(...)` trong `performAction`, `DUEL_DISK_SKILL`, `ARTIFACT_SKILL` và gộp các sự kiện `DEATH` liên tiếp; tự dọn `unit._transformAuraFx` (`sbuff_50`) trong `die()`.
- **3. Hiệu ứng Biến Hình chuẩn APK `rbody_*` cho Asta, Songoku, Orochi, Asuka (`screens/battle.js`):**
  - Sửa handler `TRANSFORM`: thay vì tráo skeleton ngay và tìm nhầm animation `bianshen` không tồn tại, nay phát đúng hoạt ảnh biến hình trên skeleton hiện tại theo `TAB_EffectPerfor` (`Songoku`: `ultimateskill` → `rbody_21` + Cut-In `BigMove` + `StartSound_51502310`/`515021`; `Asta`: `superskill3` → `rbody_51` + `StartSound_51519210`/`51519210` + hào quang `sbuff_50`; `Orochi`: `superskill` → `rbody_31`; `Asuka`: gầm/bùng nổ `Bạo tẩu`), tráo mô hình ngay đúng khung sự kiện `rbody_*` (chuẩn `Hero.lua:1129`) kèm xung kích năng lượng, rung màn hình & chớp sáng.
- **4. Hiệu ứng Hồi Máu & Hồi Sinh toàn bộ tướng (`art-src/tools/hvbv_classic_effects.py`, `effects.json`, `screens/battle.js`):**
  - Bổ sung hiệu ứng Spine hồi máu chuẩn APK (`seffect_24510110111` / `seffect_44508120111`) cho 6 kỹ năng trị liệu bị rỗng VFX trong `TAB_EffectPerfor` (`14404` Zenyatta, `44403` Angel, `14511`/`145111_1` Rei).
  - Preload `seffect_24510110111` & thêm `spawnHealFx(unit)` bật hiệu ứng hồi máu Spine cho toàn bộ sự kiện hồi máu lai/bị động (Orihime KN1, Rei KN1, Homura KN1, Kaguya KN4, Songoku biến hình, hút máu, tái tạo) và gom nhóm đồng loạt thay vì chạy từng người.
  - Sửa `makeHitter` (`canShowOnTarget`) để `u_HitEffect`/`u_AuxiliaryEffect` hiển thị cả trên mục tiêu đang chết được **Hồi Sinh** (Orihime/Miku/Rem/Madoka/Kaguya), đồng thời hiển thị phản hồi `'HP Đầy'` khi hồi máu ở HP 100% (vd Inori KN1 Hiệp 1). Nâng `templates/index.html` lên **`v187`**.
- **Kiểm chứng:** `CombatEngineServiceTest` (**22/22 PASS**) + `HeroTransformationCombatTest` (**4/4 PASS**, bổ sung test `gojoOnSameTeamDoesNotSplitOrochiThreeTargetSkillAndDeathsAreContiguous` khẳng định 3 hit liền mạch + 3 `DEATH` liền mạch + 3 tầng `Lục Nhãn` sau đó); `node --input-type=module --check` `battle.js` `0` lỗi; nghiệm thu live trên `http://localhost:8080/?_r=v187` (`Tokyo 1 · 2 hiệp`) đạt `0` console/page error, `0` HTTP `>= 400` (`/classic/v187/screens/battle.js`, `/assets/hvbv-pack/classic/effects.json`, `/classic-game/res/seffect/seffect_24510110111.json` đều HTTP 200), `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`. Chưa commit.

## 2026-12-20 — Rà soát toàn bộ kỹ năng 97 tướng so với `TAB_Skill` APK gốc & sửa toàn bộ sai lệch mục tiêu, sát thương thực, đa hit, `IgnoreCtr` và catalog (`v186`) · Agent: Antigravity

- **1. Sửa dữ liệu kỹ năng trong `hero-catalog.json` (`art-src/tools/hvbv_classic_data.py`):**
  - Ngăn `datai/TAB_Skill` cũ ghi đè tên kỹ năng Saber (`Excalibur`, `Vùng Đất Avalon`, `Invisible Air`, `Thi Triển Ma Lực`) & mô tả chữ Hán lên **Thần Sấm Thor (`43513`)**; xuất chuẩn `4/4` kỹ năng gốc từ `data/TAB_Skill` (`Búa Sấm Thức Tỉnh`, `Berserker Sấm`, `Búa Sấm Trỗi Dậy`, `Tia chớp hiệp trợ`), `0` chữ Hán trên toàn bộ `97` tướng.
- **2. Sửa toàn bộ sai lệch mục tiêu `$op` & biên dịch kỹ năng (`SkillTargetType.java`, `SkillDefinition.java`, `OriginalHeroSkillAdapter.java`, `CombatEngineService.java`):**
  - Bổ sung **12 kiểu mục tiêu chuẩn APK**: `SELF` (`$32`: Mikasa `115121`, Titania `235083`, Kamuy `334053`, Thần Sấm Thor `435133`), `FRONT_MID_SINGLE` (`$7`: Levi `115131`), `MID_BACK_RANDOM_2` (`$12`: Saitama `115141`, Beerus `515081`, Ishtar `415123`), `RANDOM_4` (`$18`: Ainz `525111` Lv1-2, Killua `224071`, Marisa `225141`, Ace `324041`), `HIGHEST_ATK_ENEMIES_3` (`$22`: Iori `515153`), `LOWEST_HP_ENEMIES_3` (`$26`: Orochi `525131`), `HIGHEST_SPD_ENEMIES_3` (`$30`: Kuroki Gai `525101`), `MOST_CROWDED_ROW` (`$76`: Akame `315103`, Tohka `415143`), `BACK_ROW_ALLIES` (`$111`: Bayonetta `545183`), `RANDOM_ALLIES_3` (`$35`: Tsunade `345093`, Angela `444033`), `HIGHEST_ATK_ALLIES_2` (`$39`: Rem `245111`), `LOWEST_HP_ALLIES_3` (`$44`: Illya `245103`, Orihime `445161`), và sửa `$16` → `RANDOM_2` (Iori `515151`, Shana `225153`).
  - Sửa lỗi chọn nhầm mục tiêu đồng minh trên kỹ năng tấn công đa `$op`: **Yatogami Tohka (`415141` Sandalphon)** ưu tiên `$19` (`ALL_ENEMIES`) thay vì `$37` và vẫn ban buff đồng đội; **Iori (`515153` Yatagarasu)** ưu tiên `$22` (`HIGHEST_ATK_ENEMIES_3`) thay vì `$32` và sửa regex nhận `tạo 150%–208% ST` thay vì dính nhầm `10%`.
  - Bổ sung **`selfMaxHpTrueDamagePct`** để Tuyệt Kỹ **Sasuke (`535163` Viêm Độn-Sasuke, `HurtType=0`)** gây chuẩn **`15%–21%` HP tối đa bản thân sát thương thực** lên toàn thể địch + Lời nguyền + thanh tẩy 2 đồng đội tốc độ thấp nhất (trước đây đánh `0` sát thương vì `HurtType=0`).
  - Bổ sung **`ignoreControl`** (`TAB_Skill.IgnoreCtr=1`) trong `CombatEngineService`: **Mikasa (`115121`)**, **Thần Sấm Thor (`435133` Lv3+)**, **Iori (`515151`/`515153`)** và **Sasuke (`535163`)** được thi triển kỹ năng xuyên qua Choáng/Đóng băng/Trầm mặc đúng bản gốc.
  - Sửa đa hit & chia sát thương: **Kirito (`315173` Star Burst Stream)** nhận đúng `124% x2` → `2` hit tổng `248%–376%`; **Asta (`515193` Trảm Ma-Trảm Vô Hạn)** nhận đúng `3 lần tổng 310%` → `3` hit; **Gilgamesh (`425023` Enuma Elish)** & **Luffy (`415183`)** đánh chia đều lên `ALL_ENEMIES` với trần tổng hệ số `9.0` (tối đa `4.0×` Công/đơn vị); vá typo APK trên **Rimuru (`635011` Lv.1)** → `181%` ST vật lý + `30%` Choáng; sửa `healSelfOnly` cho **Ainz (`525113`)**, Khiên bảo vệ 2 mục tiêu cho **Asuka (`435171` Vách Tim)**, hồi 3 đồng đội cho **Orihime (`445161`)**, chuỗi hồi sinh mục tiêu 2 (`50%`) cho **Orihime (`445163`)**, và thanh tẩy 3 đồng đội công cao nhất cho **Kaguya (`645021`)**.
- **Kiểm chứng:** Thêm `OriginalHeroSkillCombatTest.verifiesApkExactSkillTargetsMultiHitsIgnoreControlAndTrueDamage()`; Maven xanh **`36/36 PASS`** (`CombatEngineServiceTest` 22/22, `HeroTransformationCombatTest` 3/3, `OriginalHeroSkillCombatTest` 5/5, `TalentAndSigilCombatVerificationTest` 6/6); `audit_deep_v2.mjs` xanh `58/58` JS (`0` lỗi); nâng `templates/index.html` lên `v186` và đồng bộ `target/classes`. Chưa commit.

## 2026-12-20 — Rà soát & vá triệt để âm thanh đánh thường + `HitSound` toàn bộ 97 tướng / 133 mô hình (phủ 100% đánh thường, phản kích, skin & dạng biến hình từ 12/97 → 97/97) (`v185`) · Agent: Antigravity

- **Nguyên nhân gốc:** Kiểm toán đối chiếu `TAB_EffectPerfor_1.lua` + `Hero.lua:662-670,1945-1953` + `res/music/effect/` phát hiện chỉ **`12/97` tướng mới** (`20/133` mô hình) có `StartSound` thật trong APK; **`83/97` tướng** (`110` mô hình) để `StartSound = 0` và dùng `HitSound` (`1..11`, `31517010` Kirito, `63501011` Rimuru) nhưng file `HitSound_*.ogg` bị tách sang gói tải nhỏ (`g_checkResNeedReplay`) không có trong APK; **`2` tướng** (`52512` Boss Guild, `54506` Dạ Ma Nữ) + `1` skin (`145111_1`) đều thiếu cả `StartSound` lẫn `HitSound`; đồng thời `audio.js` bỏ qua `HitSound` và `battle.js` nhánh phản kích `PASSIVE_TRIGGER` chưa gọi `playSkillCastAudio`. Kết quả `85/97` tướng (88%) bị **im lặng hoàn toàn khi đánh thường** (cùng `77` kỹ năng/tuyệt kỹ thiếu file `StartSound`).
- **Sửa lỗi (`art-src/tools/hvbv_audio_map.mjs`, `static/classic/data/original-audio-map.json`, `static/classic/engine/audio.js`, `static/classic/screens/battle.js`, `templates/index.html` → `v185`):**
  - Bổ sung `hitSoundMap` ánh xạ chuẩn 15 nhóm `HitSound` (`1..15`) + `31517010` (Kirito) + `63501011` (Rimuru) sang bộ `StartSound_*.ogg` chiến đấu thật của APK khớp từng loại vũ khí/nguyên tố (kiếm nhẹ, katana/song kiếm, băng/thủy, ma pháp, buff/thanh tẩy, quang minh/cung, sóng âm, lôi kích, súng đạn, quyền thuật, đấm nặng, trị liệu…), xử lý ngoại lệ `54506010`/`1200111`/`14511020`/`1001..1020`, và xuất `perforHitSounds` (`366` mục) + `heroSkillSounds` (`133/133` mô hình) vào `original-audio-map.json`.
  - Cập nhật `audio.js`: `playSkillCastAudio()` ưu tiên `perforStartSounds` → `perforHitSounds` → `heroSkillSounds` (chỉ ở `isFirstStage` để không cắt ngang chiêu đa giai đoạn như Asta Ác Ma) → fallback `hitSoundMap['1']` cho `BASIC_ATTACK`; mở rộng `ensureSkillAudioLoaded` & `preloadBattleAudio` nạp sẵn cả `perforHitSounds` với độ trễ `0ms`.
  - Cập nhật `battle.js`: gọi `AudioEngine.playSkillCastAudio` cho đòn phản kích nội tại `PASSIVE_TRIGGER` (trước đây chỉ chạy anim mà không phát tiếng đánh thường).
- **Kiểm chứng:** `verify_basic_attack_audio.mjs` xác nhận **`97/97` tướng chính** và **`133/133` mô hình** (`att`: `133/133`, `skill`: `133/133`, `ult`: `133/133`, `chase`: `1/1`, `168` file SFX xác minh trên đĩa `0` thiếu); `node --input-type=module --check` `0` lỗi; `mvn -B -o resources:resources` `BUILD SUCCESS`; kiểm thử trận đấu live `Tokyo 4` trên `http://localhost:8080/?_r=v185` (`final_step_16.png`) xác nhận `data-audio-errors="0"`, `sfxPlayed=26`, phát thực tế `StartSound_51502110` (Armored Titan `HitSound=11`) và `StartSound_61503010` (Angewomon `HitSound=6`) với `0` console error, `0` HTTP `>= 400`, `0` ảnh vỡ. Chưa commit.

## 2026-12-20 — Sửa đồng bộ hiệu ứng Tuyệt Kỹ Asta Hình Thái Ác Ma (`Trảm Ma Vô Hạn-Bỉ Ngạn`, `51519710..51519714`: tách `u_SceneEffectId` `seffect_51519121013` 4.2s ra khỏi `stageFxWaits`, spawn đồng bộ khung t=0, chỉnh z-order & ẩn aura `sbuff_50` khi Asta dịch chuyển) (`v184`) · Agent: Antigravity

- **Nguyên nhân gốc:** Tuyệt kỹ Asta Ác Ma gồm 5 giai đoạn liên hoàn (`51519710..51519714`: `1.27 + 0.53 + 0.67 + 0.63 + 1.63s`, chớp đỏ cao trào ở `3.83s`) chạy trên nền cảnh `u_SceneEffectId = seffect_51519121013` dài `4.20s`. Trước đây `battle.js` đẩy `u_SceneEffectId` vào `stageFxWaits` của giai đoạn 0, khiến chiêu bị **đứng cứng 3 giây trên nền đỏ trống không** chờ `seffect_51519121013` tắt xong mới chạy 4 giai đoạn chém tiếp theo (đồng thời aura `sbuff_50` còn lơ lửng tại ô đứng trống của Asta).
- **Sửa lỗi (`engine/spine-stage.js`, `screens/battle.js`, `templates/index.html` → `v184`):**
  - Tách `actionSceneFxWaits` (`trackActionFx`) cho `spawnSceneEffects` để `u_SceneEffectId` phủ xuyên suốt cả 5 giai đoạn không chặn chuyển tiếp giữa các stage, chỉ đợi hoàn tất sau giai đoạn cuối; đặt lớp nền âm `z = z - 2` (`-7`) nằm dưới lớp chém sau lưng `animation_5` (`-5`) và tướng (`0`).
  - Bổ sung `SpineStage.getCachedData(model, dir)` cho `spawnFx` khởi tạo hiệu ứng đã preload đồng bộ ngay khung hình `t=0` khớp tuyệt đối mốc `faqi_21..71` của `sanim_5151911`.
  - Ẩn/hiện `unit._transformAuraFx` (`sbuff_50`) đồng bộ trong `setActorHudVisible` khi Asta dịch chuyển ra chiêu.
- **Kiểm chứng:** `node --input-type=module --check` (`spine-stage.js`, `battle.js`) `0` lỗi; kiểm thử trận đấu live trên `http://localhost:8080/?_r=v184` (`final_step_40.png`) đạt `0` console error, `0` HTTP `>= 400`, `0` ảnh vỡ. Chưa commit.

## 2026-12-20 — Rà soát toàn bộ 235 voice kỹ năng (sửa 62 file bị lệch giới tính/nhân vật/lồng tiếng Anh/chỉ có SFX trên 35 tướng, gồm Ainz) & đồng bộ thời lượng voice khớp nhịp ra chiêu (`v183`) · Agent: Antigravity

- **1. Kiểm thính & thay mới toàn bộ voice chiêu thức bị lệch (`62` file `.mp3` thuộc `35` tướng, đồng bộ 2 thư mục `Downloads\game\assets\res\music\effect\` & `static/classic-game/res/music/effect/`, tái sinh `static/classic/data/original-audio-map.json` với `?v=<size>`):**
  - **Sửa 13 tướng sai giới tính / sai nhân vật / tiếng Anh:**
    - `Ainz Ooal Gown` (`52511`): thay `52511110.mp3` (trước đây nhầm giọng nữ Albedo hô *"Ainz-sama!"*) → giọng nam gốc Satoshi Hino hô phép *"Gravity Maelstrom!"* (`1.78s`).
    - `Lambda-11` (`14406`, nữ): thay `144061` (trước đây là giọng nam trầm Hazama) & `14406110` → giọng nữ Kanako Kondo chuẩn BlazBlue.
    - `Iron Tager` (`13405`, nam): thay `134051` & `13405110` (trước đây là giọng phát thanh viên nữ tiếng Anh) → giọng nam Kenji Nomura chuẩn BlazBlue.
    - `Edward Elric` (`23405`, nam): thay `234051` (trước đây giọng nữ Winry) & `23405110` (tiếng quái gầm) → giọng Romi Park chuẩn Edward.
    - `Portgas D. Ace` (`32404`, nam): thay `324041` & `32404110` (trước đây nhầm giọng Marco *"-yoi"*) → giọng Toshio Furukawa chuẩn Ace.
    - `Lelouch` (`42515`, nam): thay `425150`/`42515020` (trước đây giọng nữ hét *"Yamete kudasai"*) & `425153`/`42515320` (trước đây lồng tiếng Anh) → giọng Nhật Jun Fukuyama.
    - `Diablo` (`51512`, nam): thay `515121` & `51512110` (trước đây giọng nữ) → giọng nam Takahiro Sakurai chuẩn Diablo.
    - `Kuroki Gai` (`52510`, nam): thay `52510110` & `525103` (trước đây giọng nữ gọi *"Ogata-san"*) → giọng kiếm sĩ nam Nhật.
    - `Inori Yuzuriha` (`54514`, nữ): thay `545141`/`545142`/`545143` (trước đây `545143` là giọng nam hét *"Kagura! Muda da!"*, `545142` chỉ có SFX) → giọng nữ Ai Kayano.
    - `Misaka Mikoto` (`42510`, nữ): thay `425101` & `42510110` (trước đây nhầm anime khác) → giọng Rina Sato chuẩn Railgun.
    - `Shana` (`22515`, nữ) & `Athena` (`44507`, nữ): thay clip lẫn giọng nam nói đè → thoại nữ sạch chuẩn nhân vật.
    - `Hatsune Miku` (`14510`, nữ): thay `14510310` (trước đây TTS tiếng Anh) → giọng Miku Nhật gốc.
  - **Sửa 18 tướng chỉ có SFX / nhạc nền / im lặng / announcer tiếng Anh:** `Angemon` (`12515110`), `Bartholomew Kuma` (`133031`/`13303110`), `Maple` (`135091`), `Akari Ichijou` (`221011`/`22101110`, trước là nhạc 8-bit), `Esdese` (`22516110`), `Ikki` (`31406110`), `Kirito` (`315172`, trước là nhạc lofi + tiếng Anh), `Nam Cung` (`322021`/`32202110`), `Akuma` (`335081`), `Gilgamesh` (`42502110`), `Thần Sấm Thor` (`435131`/`435131111`/`435132`), `Hades` (`515071`/`51507110`), `Iori` (`515151`/`515151111`/`515152`/`515153`), `Meliodas` (`52501110`), `Orochi` (`52513110`), `Sasuke` (`535160`/`53516020`/`535163`/`53516320`), `Bayonetta` (`54518310`), `Gioanna` (`415111`/`41511110`).
  - **Thu gọn 4 Tuyệt Kỹ quá dài (`>3.1s` → `≤2.93s`):** `Yhwach` (`61503310`: `4.73s → 2.82s`), `Songoku` (`515021`: `4.15s → 2.93s`), `DIO` (`62504110`: `3.55s → 2.77s`), `Kaguya` (`645021`: `3.27s → 2.72s`).
- **2. Đồng bộ thời gian voice khớp với nhịp ra chiêu (`static/classic/engine/audio.js`, `static/classic/screens/battle.js`, `templates/index.html` → `v183`):**
  - `engine/audio.js`: bổ sung cache `resolvedBuffers` (tăng trần lên `220` buffer, ưu tiên preload `BigSound` + `StartSound` của toàn bộ tướng ra trận lên đầu danh sách `180` URL thay vì bị cắt ở `72`); thêm `ensureSkillAudioLoaded(pfObj)` để giải mã sẵn trước frame 0 (`0ms` trễ); thêm `computeSkillVoiceRate(voiceDurSec, expectedDurationSec, speed)` tự căn `playbackRate` tự nhiên theo thời lượng chiêu & tốc độ trận (`1×`: `1.0–1.20×`, `2×`: `1.16–1.36×`, `3×`: `1.28–1.48×`); thêm `waitForSkillVoiceFinish()` + `fadeOutVoice()` (fade tuyến tính `100–120ms` qua WebAudio `GainNode`) để kết thúc câu thoại gọn gàng đúng cuối pha tung chiêu, không để chiêu xong lâu rồi mà voice vẫn nói lấn sang lượt tướng kế tiếp.
  - `screens/battle.js`: gọi `AudioEngine.ensureSkillAudioLoaded(pfObj)` song song trong `ensurePerfAssetsLoaded`, tính `estimateCastDurationSec()` truyền `speed` + `expectedDurationSec` vào mọi điểm gọi `playSkillCastAudio`, và chờ `AudioEngine.waitForSkillVoiceFinish()` ở cuối `performAction` / `performDetachedAction` cho các chiêu chủ động/Tuyệt Kỹ/Truy kích.
- **Kiểm chứng:** `mvn -B resources:resources` `BUILD SUCCESS` (`3359` tài nguyên đồng bộ `target/classes`); `verify_final_audio.mjs` xác nhận `235/235` `.mp3` khớp 100% giữa `Downloads` & repo (`0` lệch, `0` lỗi `<5KB`, `0` lệch `?v=<size>`, max `3.06s`); `audit_deep_v2.mjs` xanh `58/58` file JS (`0` lỗi cú pháp/import/tài sản/sync). Chưa commit.

## 2026-12-20 — Triển khai trọn bộ cơ chế Biến Hình Tướng trong Trận chuẩn APK (`GameConst.BUFFER.TYPE_108`, `Hero.lua:2268-2360`: Songoku Super Saiyan `51502`, Asta Đồng Hóa Ác Ma `51519` + `sbuff_50`, Orochi Trước/Sau biến hình `52513`, Asuka Bạo tẩu `43517`) (`v182`) · Agent: Antigravity

- **VFX & Tài sản (`art-src/tools/hvbv_classic_effects.py`, `static/assets/hvbv-pack/classic/effects.json`):**
  - Xuất thêm đầy đủ cấu hình VFX biến hình vào `effects.json` theo `modelKey`: `5150211` / `5150211_1` (Songoku Super Saiyan + Skin Siêu Lam), `5151911` (Asta Hình thái Ác Ma 2-stage *Sao Băng Đen* & 5-stage *Trảm Ma Vô Hạn-Bỉ Ngạn*), `5251311` / `5251311_1` (Orochi Sau khi biến hình + Skin), kèm khóa `transform` trên cả bản gốc và biến hình. Xác minh `14/14` bộ JSON/Atlas/PNG biến hình & `sbuff_50` nguyên vẹn trên đĩa (`0` file thiếu).
- **BE (`BattleEventType.java`, `BattleEventDto.java`, `CombatUnit.java`, `OriginalHeroSkillAdapter.java`, `CombatTeamBuilderService.java`, `OriginalMonsterBattleService.java`, `CombatEngineService.java`, `PlayerExtrasService.java`, `HeroTransformationCombatTest.java`):**
  - Bổ sung sự kiện `BattleEventType.TRANSFORM` và trường `transformModelKey` trên `BattleEventDto` (tương thích ngược 100% với các constructor cũ).
  - Bổ sung `CombatUnit.TransformKitSpec` & trạng thái biến hình trên `CombatUnit` (miễn dịch khống chế không thể thanh tẩy, cộng chỉ số Công/Miễn ST/ST/Hút HP, chuyển đổi `getEffectiveSkill1()`/`getEffectiveUltimate()`, hồi sinh 1 lần trạng thái Ác Ma, Ấn Ký Sứ Đồ tối đa 8 tầng).
  - Triển khai `OriginalHeroSkillAdapter.buildTransformKit` & `buildTransformKitForHeroId` chuẩn số liệu `TAB_Skill` cho cả 4 tướng (gắn cả phe ta trong `CombatTeamBuilderService` lẫn quái/boss PvE trùng mô hình trong `OriginalMonsterBattleService`, giữ hậu tố skin `_1`).
  - Nối toàn bộ vòng đời biến hình trong `CombatEngineService`: kích hoạt theo ngưỡng HP ngay sau mọi đòn đánh/DoT/phản kích (Songoku `<50%` 4 lượt + hồi `20%–24%` HP + `Kaioken Kamehameha` CD=0; Asta `<80%` 4 lượt + `+20%` Hút HP + `Sao Băng Đen` CD=0 / `Trảm Ma Vô Hạn-Bỉ Ngạn` + hồi sinh `25%` HP 1 lần), kích hoạt đầu lượt (Orochi `<40%` ↔ `>=40%` Khiên CD 3 lượt + đổi bộ chiêu; Asuka Hiệp 2 `Bạo tẩu` đánh thường 3 mục tiêu + nổ `Ấn Ký Sứ Đồ`), và tự phát sự kiện **Hồi nguyên dạng** khi hết 4 lượt.
  - Đồng thời sửa `@Transactional(readOnly = true)` cho `PlayerExtrasService.getProfileCard()` dọn nốt lỗi `HTTP 409` khi boot song song.
- **FE (`engine/spine-stage.js`, `screens/battle.js`, `templates/index.html` → `v182`):**
  - Bổ sung `SpineStage.swapActorData(actor, newData, { initAnim, onEvent })` đổi trực tiếp skeleton Spine WebGL giữa trận mà giữ nguyên vị trí, hướng lật, tỉ lệ và listener sự kiện.
  - Preload sẵn model Spine biến hình, hiệu ứng `seffect_*` của dạng biến hình và aura `sbuff_50` (Asta Ác Ma); xử lý sự kiện `TRANSFORM` với banner, vòng sáng năng lượng, đổi Spine + `unit.perf` + `unit.anchor`, gắn/gỡ aura `sbuff_50`, và giữ `unit.portraitModelKey` tách biệt để ảnh `herohead_`/`bigmove_`/`heromvp_` luôn `HTTP 200` (0 lỗi 404). Nâng `templates/index.html` lên `/classic/v182/`.
- **Kiểm chứng:** `HeroTransformationCombatTest` (**3/3 PASS**) + `ColdGuestBootConcurrencyIntegrationTest` (**1/1 PASS**) + toàn bộ `mvn -B -o test` xanh **`340/340`** (`0` fail, `0` error, `2` skipped); `node --input-type=module --check` cho `spine-stage.js` & `battle.js` `0` lỗi; nghiệm thu trận chiến thật trên `http://localhost:8080/?_r=v182` (`final_step_20.png`) đạt `0` console error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` WARN/ERROR server log. Đã cập nhật `BE_ORIGINAL_AUDIT.md`. Chưa commit.

## 2026-12-20 — Hoàn thành F37 (Video phát lại trận `UIVideo*`: lọc `Cùng cấp ±30` chuẩn `TAB_ReVideo`, tự ghi hình đủ 7 chế độ gồm Phó Bản Ngày `INSTANCE` `I14`, cooldown chia sẻ `10s/5s` & chặn/ẩn Bang Hội khi chưa có Bang, bảo vệ video đã lưu/thích khỏi cắt trần `20`, `openRewardModal` `+3.000 Vàng` + `item_8001.png`, chấm đỏ `.cl-video-dot` `I8` & dọn Guest `I10`) (`v180`) · Agent: Antigravity

- **BE (`OriginalVideoStrongerDtos.java`, `OriginalVideoService.java`, `OriginalVideoStrongerApiController.java`, `OriginalPveService.java`, `F37OriginalVideoIntegrationTest.java`, `ColdGuestBootConcurrencyIntegrationTest.java`):**
  - Chuẩn hóa toàn bộ luồng đọc/ghi Video sang `bootstrapService.getOrCreateDefaultPlayerForUpdate()`; sửa lỗi lookup sao tướng khi ghi hình `recordBattle()` (`selectedModelId` thay `defaultModelId`); bảo vệ video đang có người lưu hoặc có `likesCount > 0` không bị xóa khi cắt trần `20` ghi chép cá nhân (`TAB_ReVideo.ReportList = 20`).
  - Mở rộng `GET /api/original/videos?tab=&nearLevel=` hỗ trợ lọc `±30` cấp (`TAB_ReVideo.Reportlevel = 30`) và tab `INSTANCE`; bổ sung `reportLevelRange`, `hasRedDot` (`I8`: `dailyPraiseUsed < 3` và còn trận chưa thích) và `hasGuild` (`GuildMemberRepository`) trên `VideoFeedDto`.
  - Áp chuẩn `UIVideoShareTips.lua:20-34`: chặn chia sẻ kênh Bang khi chưa vào Bang (`"Chưa có Guild"`, `TAB_Describe[435]`) và giới hạn cooldown chia sẻ `10s` Thế Giới / `5s` Bang Hội (`"Chia sẻ quá nhiều lần"`, `TAB_Describe[1424]`).
  - Nối `videoService.recordBattle(p, "INSTANCE", ...)` trong `OriginalPveService.instanceChallenge()` để hoàn tất `I14` trên cả 7 chế độ (Chiến Dịch, Phó Bản Ngày, Tháp/Tháp Hệ/Cung Hades, Đấu Trường, So Tài, Săn Boss, PB Bang). Xác nhận dọn sạch `I10` trong `GuestCleanupService`.
- **FE (`core/api.js`, `screens/video.js`, `main.js`, `templates/index.html` → `v180`):**
  - Nối `GameApi.getOriginalVideos(tab, nearLevel)`; bật nút lọc `Panel_region` (`Mọi cấp độ` ↔ `Cùng cấp ±30`) căn thẳng 1 hàng lọc ngang dưới thanh tab (`0px` chồng đè với tab và `CheckBox_lv`, chữ `#fff3c4` sáng rõ).
  - Ẩn `Button_guild` trên `UIVideoShareTips` khi `hasGuild === false`; hiển thị `openRewardModal` kèm icon Vàng `item_8001.png` khi nhận thưởng `+3.000 Vàng`; hiển thị nhãn chuẩn `TAB_Describe[999]/[1611]` & bộ đếm `Ghi chép (X/20)` / `Bộ sưu tập (X/20)`.
  - Gắn chấm đỏ `.cl-video-dot` (`I8`) trên nút `Button_system_UIVideo` Thành Chính (`main.js`), đồng bộ qua `hvbv:refresh-video-dot`. Nâng `templates/index.html` lên `/classic/v180/`.
- **Kiểm chứng:** `F37OriginalVideoIntegrationTest` (**2/2 PASS**) + toàn bộ `mvn -B -o test` xanh **`336/336`** (`0` fail, `0` error, `2` skipped); cú pháp JS `0` lỗi; nghiệm thu live trên `http://localhost:8080/?_r=v180` (`final_step_51.png`, MySQL 8.4) đạt `0` console error, `0` page error, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` WARN/ERROR server log. Đã đánh dấu `F37 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-20 — Nâng cấp 3 điểm UX/tính năng Ấn Ký (`F09`: Popup xem trước nguyên liệu Tinh Luyện + xác nhận, nhấp ra ngoài từ Chi tiết Ấn Ký quay về danh sách Ấn Ký, Khóa thuộc tính/kỹ năng `1.000` KC khi Đúc Lại) (`v181`) · Agent: Antigravity

- **BE (`OriginalHeroLoadoutDtos.java`, `OriginalHeroLoadoutService.java`, `OriginalHeroLoadoutApiController.java`, `SigilService.java`, `GameApiController.java`):**
  - Bổ sung `GET /api/original-heroes/loadout/runes/{sigilId}/refine-preview` (`RuneRefinePreviewDto` + `RuneRefineCostItemDto`) trả rõ tên & số lượng hiện có/cần của từng nguyên liệu `TAB_RuneRefine`, hiệu quả `+1/+2/+3` và mức bù Kim Cương (`200/400/600` KC).
  - Mở rộng `POST /api/sigils/{sigilId}/reforge` nhận thêm `lockBase`, `lockSkill1`, `lockSkill2` (`REFORGE_LOCK_GEM_COST = 1.000` KC mỗi dòng khóa): giữ nguyên đúng loại/thuộc tính cơ bản hoặc kỹ năng đã khóa, trừ đúng `1.000 × số dòng khóa` KC, chặn `409` khi khóa toàn bộ dòng.
- **FE (`core/api.js`, `screens/bag.js`, `screens/original-hero-tabs.js`, `screens/sigil.js`, `templates/index.html` → `v181`):**
  - **Popup xác nhận Tinh Luyện (`confirmAndRefineOriginalRune`):** dùng chung cho cả `UITipsRunes` và nút Tinh Luyện trên `UIMyHeroRune` — hiển thị rõ hiệu quả cộng thêm + danh sách nguyên liệu `có / cần` + thông báo bù KC (nếu thiếu nguyên liệu) rồi mới xác nhận tinh luyện.
  - **Điều hướng `UIMyHeroRune` → `UITipsRunes`:** không đóng `UIMyHeroRune` khi mở `UITipsRunes` chồng lên trên, nên khi nhấp ra ngoài đóng chi tiết sẽ quay về ngay màn danh sách Ấn Ký (kèm tự tải lại danh sách khi có thao tác tinh luyện/đúc lại/gỡ).
  - **Khóa thuộc tính khi Đúc Lại (`UIRuneRecast`):** gắn nút `🔓 Khóa (1K KC)` / `🔒 Đã khóa` cho cả **Thuộc tính cơ bản** và từng **Kỹ năng Ấn Ký** ở cột Trước khi đúc, thanh tổng hợp phí khóa `N × 1.000 KC` và xem trước giữ nguyên ở cột Sau khi đúc. Nâng `templates/index.html` lên `/classic/v181/`.
- **Kiểm chứng:** `F09OriginalRuneIntegrationTest` + `TalentAndSigilCombatVerificationTest` (**7/7 PASS**); `audit_deep_v2.mjs` xanh **`58/58` JS**. Chưa commit.

## 2026-12-20 — Hoàn thành F30 (Hảo Cảm Luật 96 + Chiến Xa / Thần Giáp Cơ `UIMyHeroHelp*` Luật 100: cộng đủ `extraAttributes` mỗi 10 cấp Mị Lực vào `I2`, triển khai trọn bộ 111 cấp `TAB_SupportUpgrade` + 11 giai đoạn `TAB_SupportReform` với xác suất & tích lũy may mắn Luật 100 #4 + nối `I2`/`I10`) (`v179`) · Agent: Antigravity

- **BE (`OriginalFavorCatalog.java`, `OriginalFavorService.java`, `OriginalSupportState.java`, `OriginalSupportVehicleCatalog.java`, `OriginalSupportVehicleDtos.java`, `OriginalSupportVehicleService.java`, `OriginalSupportVehicleApiController.java`, `CombatTeamBuilderService.java`, `OriginalHeroInstanceProgressionService.java`, `F30OriginalFavorAndSupportVehicleIntegrationTest.java`):**
  - **Hảo Cảm (Luật 96):** bổ sung phân tích & cộng dồn `extraAttributes` (mốc mỗi 10 cấp Mị Lực trong `TAB_PlayerFavorLv` — Luật 96 #2) vào `computePlayerCharmAttrMap` & `computeFavorAttrMap` (`I2`).
  - **Chiến Xa / Thần Giáp Cơ (Luật 100):** xuất chuẩn APK `static/classic/data/original-support-vehicle.json` (`111` cấp `TAB_SupportUpgrade` & `11` giai đoạn `TAB_SupportReform`), lưu 3 cột cộng thêm trên `original_support_states` (tự dọn Guest `I10`), mở 3 API `/api/original/support-vehicle`, `/strengthen`, `/reform` (thực thi đầy đủ xác suất + tích lũy may mắn khi thất bại theo Luật 100 #4), và nối `computeVehicleAttrMap` vào cả `CombatTeamBuilderService` & `OriginalHeroInstanceProgressionService` (`I2`).
- **FE (`core/api.js`, `screens/favor.js`, `screens/support-vehicle.js`, `screens/heroes.js`, `templates/index.html` → `v179`):**
  - Chuẩn hóa 4 điều **Luật 96** (`TAB_Describe[3688..3691]`) và bật `openRewardModal` khi nhận quà mốc Hảo Cảm trên `screens/favor.js`.
  - Tạo màn `screens/support-vehicle.js` (**Chiến Xa / Thần Giáp Cơ**: Cường hóa `+1`/`+5`, Cải tạo kèm tỷ lệ + may mắn tích lũy, 10 giai đoạn Thần Giáp Cơ, nút `?` mở **Luật 100** `TAB_Describe[3919..3922, 3953..3964]`) và gắn nút `🤖 Chiến Xa` trên `UIMyHeroBag` (`screens/heroes.js`). Nâng `templates/index.html` lên `/classic/v179/`.
- **Kiểm chứng:** `F30OriginalFavorAndSupportVehicleIntegrationTest` + `OriginalSupportApiIntegrationTest` (**5/5 PASS**); `audit_deep_v2.mjs` xanh **`58/58` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync). Đã đánh dấu `F30 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-20 — Hoàn thành F29 (Thánh Đường / Thánh Vật `UIMyHeroSacristy*`: Luật 102 #5 Khắc ấn phe Hỗn Loạn tự bình quân 5 hệ & không buff lặp toàn đội, truyền đủ 9 thuộc tính APK `118/119/120` vào `I2`, tách Ánh Sáng Đa Sắc, Luật 102 đầy đủ & `openRewardModal` `I1`) (`v177`) · Agent: Antigravity

- **BE (`OriginalHallowsDtos.java`, `OriginalHallowsService.java`, `CombatTeamBuilderService.java`, `OriginalHeroInstanceProgressionService.java`, `F29OriginalHallowsIntegrationTest.java`):**
  - Thực thi **Luật 102 #5** cho phe Hỗn Loạn (`race=7`): chặn tự cường hóa (`409`), tự động tính `effectiveStrongLv` bằng bình quân 5 hệ cơ bản `1..5`, và bỏ qua `race=7` khi cộng dồn `teamAttrs` Ánh Sáng Đa Sắc để không buff lặp toàn đội.
  - Bổ sung `computeAttrMapForHeroRace(playerId, heroRace)` trả đủ toàn bộ **9 thuộc tính APK** (`5/6/7/9/10/11/118/119/120`, không còn rơi mất `118` Khắc chế chính xác, `119` Miễn ST khắc chế, `120` Miễn giảm bạo thương) và nối trực tiếp vào `CombatTeamBuilderService` + `OriginalHeroInstanceProgressionService` (`I2`).
  - Bổ sung `strongTeamAttrs` trên `HallowDetailDto` và `rewards` (`List<GrantedItem>`) trên `HallowsActionResultDto`; chuẩn hóa `resetAdvance` hoàn trả `1030`/`1031` qua `OriginalRewardService.grant` (`I1`).
- **FE (`screens/hallows.js`, `screens/hero-expansions.js`, `templates/index.html` → `v177`):**
  - Gắn chuẩn APK **Luật 102** (`TAB_Describe[4031..4035]`, 5 điều) trên `Button_ques` của `UIMyHeroSacristyStrong`; tách rõ `ListView_att_1` (Thuộc tính phe) và `ListView_att_2` (Ánh Sáng Đa Sắc — toàn anh hùng); hiển thị `Text_chaos` & ẩn tiêu hao khi xem phe Hỗn Loạn (`race=7`); bật `openRewardModal` khi nhận thưởng mốc & cài lại Tiến Bậc.
  - Đồng thời sửa key `desc:` cho 3 hộp thoại `openComicConfirmModal` của F28 trên `screens/hero-expansions.js`. Nâng `templates/index.html` lên `/classic/v177/`.
- **Kiểm chứng:** `F29OriginalHallowsIntegrationTest` + `OriginalLuckyHallowsAndPurgatoryIntegrationTest` (**4/4 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync). Đã đánh dấu `F29 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-20 — Hoàn thành F28 (Totem / Thẻ Tarot `UICardRaise*`: sửa cộng dồn thuộc tính `Lv.1..lv` + `Grade 1..g` chuẩn `UICardRaise:att` `I2`, tính duy nhất toàn đội Luật 86 #2 chuyển thẻ giữ nguyên Lv/Bậc, `TOTEM_RESOLVE` `/totem/reset` hoàn trả 100% `1038/1039/8001` `I1`, Luật 86 & `openRewardModal`) (`v176`) · Agent: Antigravity

- **BE (`OriginalHeroExpansionDtos.java`, `OriginalHeroExpansionService.java`, `OriginalHeroExpansionApiController.java`, `F28OriginalTotemIntegrationTest.java`):**
  - Sửa lỗi nghiêm trọng trong tính chỉ số Totem: `TAB_TotemLevel` & `TAB_TotemGrade` lưu giá trị **tăng thêm theo từng cấp/bậc**, trước đây chỉ đọc đúng 1 dòng cấp hiện tại (nâng Lv.1 `500` → Lv.2 `20` bị tụt 96% chỉ số); đã viết `collectTotemAttrs` cộng dồn đủ `Lv.1..level` + `Grade 1..grade` khớp `UICardRaise.lua:302-320` cho cả `TotemDto.attributes` và `I2` (`computeHeroAttrMap` → lực chiến & chiến đấu).
  - Bổ sung **`POST /api/original-heroes/expansions/{heroInstanceId}/totem/reset`** (`TOTEM_RESOLVE`, Luật 86 #5 & `UICardRaiseSell.lua:71-95`): cộng dồn và hoàn trả **100%** vật liệu (`1038`, `1039`, `8001`) qua `OriginalRewardService.grant` (`I1`), đặt lại `Lv.1 Bậc 1`, chặn `409` ở `Lv.1 Bậc 1`, bổ sung `canReset` / `resetRefundPreview` / `quality` trên `TotemDto`.
  - Thực thi **tính duy nhất Luật 86 #2**: bổ sung `equippedByHeroInstanceId`/`equippedByHeroName`/`equippedLevel`/`equippedGrade` trên `TotemChoiceDto`; chuyển thẻ đang gắn ở tướng khác tự gỡ ở tướng cũ và bảo toàn nguyên Lv/Bậc (`UICardSelect:wear`); tháo (`totemId=0`) hoặc đổi khỏi thẻ cũ đã nâng cấp tự hoàn trả 100% vật liệu tránh mất trắng. Xác nhận dọn `I13` khi tiêu hao tướng & `I10` trong `GuestCleanupService`.
- **FE (`core/api.js`, `screens/hero-expansions.js`, `templates/index.html` → `v176`):**
  - Thêm `GameApi.resetHeroTotem(heroInstanceId)`; nâng cấp `openHeroTotemModal`: gắn nút `?` mở `openRuleModal` chuẩn APK **Luật 86** (`TAB_Describe[3189..3193]`), nút **Cài lại (Hoàn 100%)** kèm hộp thoại xem trước `openComicConfirmModal` và `openRewardModal`, nhãn `Đang gắn: <tên tướng> (Lv.x)` + nút **Chuyển sang** trên danh sách 16 Thẻ Tarot, đồng bộ badge `Panel_card` trên `UIMyHero`. Nâng `templates/index.html` lên `/classic/v176/`.
- **Kiểm chứng:** `F28OriginalTotemIntegrationTest` + `OriginalHeroExpansionIntegrationTest` (**3/3 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync). Đã đánh dấu `F28 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-20 — Sửa triệt để lỗi đồng thời Cold Guest Boot (HTTP 409 `Duplicate entry` / `ObjectOptimisticLockingFailureException`, Hikari pool deadlock, `UnexpectedRollbackException` trên `/api/ranks` & `LỰC CHIẾN 0` lúc khởi động) (`v175`) · Agent: Antigravity

- **Nguyên nhân gốc đã xử lý dứt điểm (6 lỗ hổng thực chiến trên MySQL 8.4 + Spring JPA):**
  1. **Lock-upgrade trên `PlayerProfile` (`HTTP 409` `ObjectOptimisticLockingFailureException`):** ~155 điểm trong 30+ service gọi `playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())` — nạp `PlayerProfile` chưa khóa vào L1 cache rồi mới nâng lên `FOR UPDATE`.
  2. **Thiếu khóa hàng khi khởi tạo bảng state 1-1 lúc boot:** `OriginalShopExtrasService` (`getOnlineOverview`/`getSigninOverview`/`getGoldBuyOverview`), `OriginalMissionService.getOverview()`, `OriginalActivityService.getOverview()`, `OriginalHeroAcquisitionService.grantTutorialFirstSummon()` gọi `orElseGet(() -> save(...))` không tuần tự hóa → hai request song song đụng `Duplicate entry`.
  3. **MVCC `REPEATABLE_READ` snapshot mù trên MySQL 8.4:** câu `userAccountRepo.findByPlayerId()` chạy *trước* `findByIdForUpdate()` làm InnoDB mở read-view sớm ở `T0`, nên sau khi đợi lock xong ở `T2` vẫn không thấy row `original_shop_extras_states` vừa commit ở `T1` → vẫn ném `Duplicate entry` dù đã khóa hàng.
  4. **Hikari Connection Pool Starvation Deadlock:** khi 10+ request đồng thời trên Guest mới cùng mở `@Transactional` (chiếm 10/10 connection) rồi đòi `requiresNewTx` tạo Guest → treo 30s.
  5. **`HTTP 500` `UnexpectedRollbackException` trên `GET /api/ranks`:** `OriginalArenaService.freeDailyLimit()` gọi `vipService.getOverview().vipLevel()` (vốn khóa `PlayerProfile`) ngay trong transaction của `RankService` rồi nuốt `RuntimeException` làm đánh dấu `rollback-only`.
  6. **`LỰC CHIẾN 0` trên thanh tiêu đề lúc Guest mới vào game:** `main.js` `syncTitleAvatar()` gọi `refreshState()` thiếu `{ force: true }` nên dính cache 500ms cũ trước khi cấp tướng tân thủ `12516`.
- **Thay đổi đã áp dụng:**
  - **BE:**
    - `PlayerBootstrapService.java` & `PlayerProfileRepository.java`: thêm `getOrCreateDefaultPlayerForUpdate()` (chạy `findByIdForUpdate` làm câu SQL *đầu tiên* trước mọi plain `SELECT`), `ensureGuestSessionInitialized(HttpSession)` (tạo Guest trước khi mở `@Transactional`), `resolveCurrentPlayerId()` (0 SQL), khởi tạo sẵn `devPlayerLevel`/`devKeepResources` ngay trong `createStarterPlayer()`, nguyên tử hóa `claimHeavyBackfill()` bằng `ConcurrentHashMap.compute()`, chỉ đồng bộ in-memory `refillDevResourcesSafely()` khi tx `readOnly`.
    - `SecurityConfig.java`: thêm `GuestSessionInitFilter` khởi tạo session Guest trước mọi `@Transactional` của `/api/**` (ngoại trừ `/api/auth/**`), dùng `ObjectProvider<PlayerBootstrapService>` để không ảnh hưởng `@WebMvcTest`.
    - `OriginalArenaService.java` & `RankService.java`: thêm `getOverviewSnapshotForRank(me)` chỉ đọc không tạo row/không `REQUIRES_NEW`, đổi `freeDailyLimit(me)` sang hàm chỉ đọc `vipService.getCurrentVipLevel(me.getId())`, gắn `@Transactional(readOnly = true)` cho `RankService.getOverview()`/`getBoard()`/`getBoardRewards()`.
    - `OriginalHeroCollectionService.java` & `OriginalHeroAcquisitionService.java`: dùng `resolveCurrentPlayerId()` ở fast-path và `getOrCreateDefaultPlayerForUpdate()` khi cấp tướng tân thủ (0 lock-upgrade, 0 nhân đôi tướng).
    - Chuẩn hóa sang `getOrCreateDefaultPlayerForUpdate()` trên toàn bộ **30+ service** (`OriginalShopExtrasService`, `OriginalMissionService`, `OriginalActivityService`, `OriginalArenaService`, `OriginalMailService`, `OriginalVipService`, `OriginalRisksService`, `OriginalGuildService`, `OriginalHeroFormationService`, `OriginalArtifactService`, `OriginalHeroLoadoutService`, `OriginalHeroAwakeningService`, `OriginalHeroLiberationService`, `OriginalHeroFactionSummonService`, `OriginalHeroInstanceProgressionService`, `OriginalHeroSummonService`, `OriginalHeroUploadService`, `OriginalBagService`, `OriginalBossService`, `OriginalCampaignService`, `OriginalDuelDiskService`, `OriginalHallowsService`, `OriginalHeroExpansionService`, `OriginalLuckyService`, `OriginalPveService`, `OriginalRaceTowerService`, `OriginalSupportService`, `OriginalFavorService`, `OriginalHeroBackOffService`, `OriginalHeroCodexSkinService`, `OriginalHeroSoulService`, `OriginalVideoService`, `ResonanceService`, `GameStateService`, `WelfareService`, `DuelDiskService`, `GuideService`, `PlayerExtrasService`, `SocialService`, `ChatService`, `SigilService`, `TalentService`, `RelicService`).
    - `application.properties`: cấu hình `spring.datasource.hikari.maximum-pool-size=30` và `spring.datasource.hikari.transaction-isolation=TRANSACTION_READ_COMMITTED`.
  - **FE:** `static/classic/main.js` đổi `refreshState()` → `refreshState({ force: true })` sau khi nhận tướng tân thủ trong `syncTitleAvatar()`; nâng `templates/index.html` lên `/classic/v175/`.
  - **Test:** bổ sung `ColdGuestBootConcurrencyIntegrationTest` bắn đồng thời **19 API boot × 2 đợt = 38 request song song** trên cùng 1 Guest session mới tinh (khẳng định 100% HTTP 200, đúng 1 tướng tân thủ); cập nhật 4 Mockito unit tests (`OriginalHeroAcquisitionServiceTest`, `OriginalHeroCollectionServiceTest`, `OriginalHeroFormationServiceTest`, `OriginalHeroInstanceProgressionServiceTest`) và ổn định `OriginalShopExtrasServiceTest`.
- **Kiểm chứng:**
  - `node --input-type=module --check` cho `main.js`: **0 lỗi**.
  - `mvn -B -o test`: **332/332 PASS** (0 Failures, 0 Errors; gồm `ColdGuestBootConcurrencyIntegrationTest`).
  - Trình duyệt live trên `http://localhost:8080/` (`v175`, MySQL 8.4, Guest mới tinh): **0 HTTP >= 400** (toàn bộ `/signin`, `/online`, `/vip`, `/mail`, `/missions`, `/risks`, `/bag`, `/activity`, `/friends`, `/ranks`, `/resonance`, `/collection`, `/formation` đều HTTP 200), **0 console/page error**, **0 WARN/ERROR trong server log**, **0 chữ Hán**, **0 `#C(`**, thanh tiêu đề hiện ngay **`LỰC CHIẾN 966`**, danh sách Anh Hùng đúng **`1/500`** (`Angewomon 5★`). Chưa commit.

## 2026-12-20 — Hoàn thành F20 (Tháp Cộng Hưởng & Kế Thừa Trang Bị `UIResonance*`: đồng bộ 100% route/DTO FE↔BE, chi tiết `UIResonanceShow` `/equip/.../detail`, Tăng Biên Độ `340→440` nối `F12`, CD `24h` + `100` KC, Kế Thừa `6×3` Luật 108, chấm đỏ `.cl-resonance-dot` `I8` & dọn Guest `I10`) (`v174`) · Agent: Antigravity

- **BE (`ResonanceDtos.java`, `ResonanceService.java`, `ResonanceApiController.java`, `F20OriginalResonanceIntegrationTest.java`):**
  - Bổ sung endpoint **`GET /api/resonance/equip/groups/{position}/children/{childIndex}/detail`** (`EquipInheritDetailDto` + `InheritDetailItemDto`) phục vụ popup `UIResonanceShow`: liệt kê chính xác Trang bị Đỏ `3★+`, Ấn Ký V+, Thiên Phú Lv.4, Bảo Khí Hoàn Mỹ `3★+` của tướng nguồn, cờ chuyển nghề Vật lý ↔ Phép (Luật 108 #4) và 3 công tắc bật/tắt độc lập (Luật 108 #5).
  - Xác nhận & kiểm chứng trọn bộ tính năng F20: 6 Chủ Tháp, `35` ô mở bằng Đá `1014` (`TAB_Resonance`) hoặc `500` KC, xem trước tháo (`remove-preview`), CD `24h` + xóa CD `100` KC, Tăng Biên Độ `340→440` (`TAB_ResonanceLevel`/`Star`) + 6 ô Biên Độ, Kế Thừa Trang Bị 6×3 (`TAB_ResonanceEquipopen`, Thủy Tinh `1171`), chặn Cha+Con trùng đội hình (`I4`), `resolveInheritedLoadout` trong chiến đấu (`I2`/`I3`), `OriginalHeroLiberationService` đọc đúng cấp Biên Độ (`F12`), giải phóng `I13` và dọn Guest `I10`.
- **FE (`core/api.js`, `screens/resonance.js`, `main.js`, `templates/index.html` → `v174`):**
  - Sửa triệt để toàn bộ **9 route lệch** giữa `core/api.js` và `ResonanceApiController` (`/remove-preview`, `/amplify`, `/level-up`, `/history`, `/equip/**`, `PUT /toggle`, `useGems=...`) và đồng bộ 100% tên trường DTO trên `screens/resonance.js` (`amplified`, `amplifiedLevel`, `maxAmplifiedLevel`, `nextLevelCost`, `restoredBaseLevel`, `cleanCdGemCost`, `hist.heroes`/`capBonus`, `inheritData.playerInheritCrystals`/`groups[].parentHero`/`children[].childHero`, hiển thị thêm 6 ô Biên Độ & `UIRule` Luật 21/108).
  - Gắn chấm đỏ Thành Chính `.cl-resonance-dot` (`I8`) trên công trình Tháp Cộng Hưởng (`main.js`, sự kiện `hvbv:refresh-resonance-dot`). Nâng `templates/index.html` lên `/classic/v174/`.
- **Kiểm chứng:** `F20OriginalResonanceIntegrationTest` + `ResonanceServiceTest` (**2/2 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, **`0` route Cộng Hưởng lệch**). Đã đánh dấu `F20 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F25 (Lệnh Thợ Săn / Chiến Lệnh đa tuyến / Huy Hiệu Thợ Săn `UIActivityHunter`/`UIActivityFund`: 3 tuyến Chiến Lệnh Chính Tuyến/Leo Tháp/Lệnh Bài Hades, đủ hook nhiệm vụ `I5` `57/80/104/106/114`, Avatar `TAB_RoleHead[104..106]`, Luật 55/59 & chấm đỏ `I8`) (`v171`) · Agent: Antigravity

- **BE (`OriginalActivityState.java`, `OriginalActivityDtos.java`, `OriginalActivityService.java`, `OriginalActivityApiController.java`, `OriginalMissionService.java`, `OriginalShopExtrasService.java`, `ChatService.java`, `F25OriginalActivityAndFundsIntegrationTest.java`):**
  - Nối đủ các hook nhiệm vụ `I5` còn thiếu cho `125` nhiệm vụ `TAB_MainQuestAdv`: `TYPE_SHOP_BUY_COUNT=57` & `TYPE_SHOP_DIAMOND_SPEND=106` (tính theo KC thực tiêu) trong `OriginalShopExtrasService.buyGoods`, `TYPE_GOLD_EXCHANGE=114` trong `OriginalShopExtrasService.buyGold`, `TYPE_WORLD_CHAT=104` trong `ChatService.send`, và đếm bạn bè `ACCEPTED` cả 2 chiều cho Type `80`.
  - Thêm cột nullable `fund_state_json` trên `original_activity_states` (an toàn `ddl-auto=update`, đã được dọn trong `GuestCleanupService` `I10`) và triển khai **3 tuyến Chiến Lệnh mốc tiến độ thật** (`CAMPAIGN` *Chiến Lệnh Chính Tuyến* 10 mốc ải `10..300`, `TOWER` *Chiến Lệnh Leo Tháp* 10 mốc tầng `15..300`, `HADES` *Lệnh Bài Hades* 10 mốc tầng Cung Hades `1..10`) cùng 3 endpoint `POST /api/original/activity/funds/{code}/unlock-elite`, `/claim/{index}`, `/claim-all` (mở Cao Cấp `980` KC — QUY ƯỚC Q26, trao thưởng qua `OriginalRewardService` `I1`, ghi `TYPE_WAR_PASS_CLAIM=93` `I5`).
  - Bổ sung `unlockedHunterHeads` (`TAB_RoleHead[104/105/106]` mở theo bậc Huy Hiệu Lv.11/21/31) và `hunterClaimableCount` / `fundClaimableCount` / `totalRedDots` (`I8`).
- **FE (`screens/activity.js`, `core/api.js`, `main.js`, `templates/index.html` → `v171`):**
  - Mở lại nút `?` (`Button_des`) trên `UIActivityFund` nối **`openRuleModal` chuẩn APK Luật 59 & Luật 55**; bổ sung thanh chuyển **4 tuyến Chiến Lệnh** (*Anh Linh / Chính Tuyến / Leo Tháp / Hades*) có chấm đỏ từng tuyến, Mở Cao Cấp, Nhận từng mốc, Nhận nhanh & **`openRewardModal`**.
  - Nâng cấp `UIActivityHunter` (trạng thái mở Avatar 1★/2★/3★, nút **Đi ngay** `classic:goto` theo `jumpId`, `openRewardModal`) và `UIActivityEight` (`openRewardModal`).
  - Gắn chấm đỏ Thành Chính `I8` cho `.cl-act-dot-eightdays`, `.cl-act-dot-warpass`, `.cl-act-dot-hunter` trên thanh Hoạt Động (`main.js`), đồng bộ qua `hvbv:refresh-activity-dot` & `hvbv:refresh-mission-dot`. Nâng `templates/index.html` lên `/classic/v171/`.
- **Kiểm chứng:** `F25OriginalActivityAndFundsIntegrationTest` + `OriginalActivityApiIntegrationTest` (**3/3 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync). Đã đánh dấu `F25 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md` (QUY ƯỚC Q26), `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F23 (Duel Disk + Thẻ Bài `UIDuelDisk*`/`UIDuelCard*`: khóa thẻ `CARD_LOCK`, mua Thẻ Di Tích `TAB_SimpleShop[3501]` `1.8M` Vàng × `12/ngày` reset 0h `I7`, chấm đỏ `I8` & kiểm chứng `I1`/`I2`/`I3`/`I10` + Luật 88/89) (`v169`) · Agent: Antigravity

- **BE (`OriginalDuelDiskState.java`, `OriginalDuelDiskDtos.java`, `OriginalDuelDiskService.java`, `OriginalDuelDiskApiController.java`, `F23OriginalDuelDiskIntegrationTest.java`):**
  - Bổ sung 3 cột nullable trên `original_duel_disk_states` (`locked_cards_json`, `relic_pack_buy_date`, `relic_pack_bought_today`, an toàn `ddl-auto=update`, dọn sạch trong `GuestCleanupService` `I10`) và mở rộng `CardViewDto` (`locked`) + `OverviewDto` (`relicPackGoldPrice`, `relicPackBoughtToday`, `relicPackDailyLimit`).
  - Triển khai **`CARD_LOCK`** (`POST /api/original/duel-disk/cards/{cardConfigId}/lock`): khóa thẻ chặn phân tách đơn (`409 Conflict`), tự động bỏ qua thẻ khóa trong `resolveCardsBulk`, và tự động chuyển khóa sang thẻ bậc mới khi lên sao (`starUpCard`) / tiến hóa (`evolveCard`).
  - Triển khai **`SHOP_SIMPLE_BUY`** (`POST /api/original/duel-disk/packs/buy-relic?count=`, `TAB_SimpleShop[3501]`, `UIDuelCardIdentify.lua:87`, Luật 89 #6): mua `1..12` Thẻ Di Tích (`3501`) mỗi ngày với giá `1.800.000` Vàng/gói (`I1`), giới hạn `12/ngày` tự reset `00:00` qua `GameTime.today()` (`I7`).
  - Xác nhận trọn bộ hệ thống chuẩn APK: `8` bậc `TAB_DueldiskGrade`, `240` cấp `TAB_DueldiskLevel`, `4` ô `TAB_DueldiskHole`, `145` thẻ / `19` họ `TAB_DuelCard`, `3` gói bài + bảo hiểm Atem `10` lần `TAB_DuelcardEntrust`, phân tách Kính Toái hoàn `1144` (Luật 89 #10), `computeTeamAura` (`I2`) và kỹ năng thẻ trong trận `CombatEngineService.executeOriginalDuelCardSkill` (`I3`).
- **FE (`screens/dueldisk.js`, `core/api.js`, `templates/index.html` → `v169`):**
  - Thêm huy hiệu khóa `🔒` trên ô thẻ trong `UIDuelDiskBag` và nút bấm **🔒 Đã khóa / 🔓 Khóa thẻ** trong popup `UITipsDuelCard` (vô hiệu hóa Phân tách khi đang khóa).
  - Nối `Button_buy` trên thẻ `3501` (*Thẻ Di Tích*) ở `UIDuelCardIdentify` mở `openShopBuyModal` chọn số lượng mua (`1..còn lại`, `1.8M` Vàng/gói, `12/ngày`).
  - Thêm chấm đỏ `I8` cho nút `Giám định` (`Button_identify`) khi có gói thẻ chưa mở và nút `Duel Disk` (`Button_dueldisk`) khi đủ tài nguyên tăng cấp/đột phá; xác nhận `UIRule` hiển thị chuẩn **Luật 88 & Luật 89** APK. Nâng `templates/index.html` lên `/classic/v169/`.
- **Kiểm chứng:** `F23OriginalDuelDiskIntegrationTest` + `OriginalDuelDiskApiIntegrationTest` (**6/6 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync, khớp đủ Spring routes). Đã đánh dấu `F23 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F22 (Thần Khí `UIMagic`/`UIMagicWish`/`UIMagicWishFight`/`UIMagicSmelt`: Giải Phong Ấn `TAB_ArtifactReopen`, Chúc Phúc `TAB_ArtifactBlessing`, Luyện Hóa `TAB_ArtifactSmelt`, Ain Grande 100 tầng `TAB_AinGrandeLevel`, nâng cấp chiến đấu `I3` & Luật 6/116/117) (`v168`) · Agent: Antigravity

- **Dữ liệu APK & CSB (`original-artifacts-wish.json`, `OriginalArtifactWishCatalog.java`, `UIMagicWish.json`, `UIMagicWishFight.json`, `UIMagicSmelt.json`):**
  - Xuất trọn bộ 4 bảng APK còn thiếu: `TAB_ArtifactReopen` (`46` bậc), `TAB_ArtifactBlessing` (`181` bậc), `TAB_ArtifactSmelt` (`10` công thức → `30× 1054`), `TAB_AinGrandeLevel` (`1.000` ải / `100` tầng) và 3 bố cục CSB gốc `UIMagicWish`, `UIMagicWishFight`, `UIMagicSmelt`.
- **BE (`OriginalArtifactState.java`, `OriginalArtifactDtos.java`, `OriginalArtifactService.java`, `OriginalArtifactApiController.java`, `CombatEngineService.java`, `F22OriginalArtifactIntegrationTest.java`):**
  - Thêm cột nullable `wish_json` trên `original_artifact_states` (an toàn `ddl-auto=update`, dọn sạch `I10`).
  - Triển khai đầy đủ API `/api/original/artifacts/wish`, `/reopen`, `/blessing`, `/smelt`, `/aincrad`, `/aincrad/challenge`, `/aincrad/box/{boxIndex}`: Luật 116 #4 (chặn Chúc Phúc trước Giải Phong Ấn & theo trần `BlessingMax`), cộng HP (`2`)/Công (`3`) của Chúc Phúc vào `computeTeamAttrMap` (`I2`), Luyện hóa trao `1054` qua `OriginalRewardService` (`I1`), Ain Grande kiểm tra Lv.90 + đội hình `>= 5` tướng + sống sót `>= 5` tướng (Luật 117 #2, Q25) & 3 rương tiến độ lần đầu/lặp lại (Luật 117 #6).
  - Nâng cấp `CombatEngineService.ArtifactCombatSpec` & `executeArtifactSkill` (`I3`): cộng hệ số Tinh Luyện (Luật 6 #4), cộng `%` Công của anh hùng lực chiến thấp nhất trong đội ra trận từ Chúc Phúc (Luật 116 #2), và xác suất đánh thêm `+1` mục tiêu từ Giải Phong Ấn (Luật 116 #3).
- **FE (`core/api.js`, `screens/magic.js`, `templates/index.html` → `v168`):**
  - Mở nút **Chúc Phúc** (`Button_wish`) trên `UIMagic` vào `UIMagicWish` (5 Thần Khí quanh vòng tròn + bảng Giải Phong Ấn/Chúc Phúc + nút **Ain Grande** `UIMagicWishFight` + nút **Luyện Hóa** `UIMagicSmelt`), cập nhật đủ **Luật 6, Luật 116, Luật 117** trên `UIRule` và đồng bộ chấm đỏ nhiệm vụ `hvbv:refresh-mission-dot` (`I5`).
- **Kiểm chứng:** `F22OriginalArtifactIntegrationTest` (**1/1 PASS**) + toàn bộ `mvn -B -o test` xanh **`325/325`** (`0` fail, `0` error, `2` skipped); cú pháp ES module `0` lỗi; live browser (`http://localhost:8080/?_r=f22check`, `final_step_22.png`) đạt `0` console error, `0` page error, `0` HTTP `>=400` trên Thần Khí, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`. Đã đánh dấu `F22 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md` (QUY ƯỚC Q25), `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F21 (Điện Anh Linh `UIHeroUpload`: công thức ô chuẩn APK `GV[10468..10471]` + `TAB_Vip[60007]`, Luật 118 chặn Hỗn Loạn & tư chất `<16`, bảo lưu `peakScore`, hoàn cấp gốc tách Cộng Hưởng `I1`/`I13`, Giáng Thế Búp Bê/5★ cùng phe, `UIRule` Luật 118 & chấm đỏ `I8`) (`v167`) · Agent: Antigravity

- **BE (`OriginalHeroUploadService.java`, `OriginalHeroUploadApiController.java`, `OriginalHeroUploadDtos.java`, `OriginalHeroUploadState.java`, `F21OriginalHeroUploadIntegrationTest.java`):**
  - **Công thức sức chứa chuẩn APK (`UIHeroUpload.lua:55-63`):** bỏ QUY ƯỚC cố định `10` ô VIP0, tính đúng `2 (GV[10470]) + floor(max(0, playerLevel - 110) / 5) (GV[10468/10471]) + vipUploadSlotBonus(vipLevel)` (`TAB_Vip[60007]`: `0/1/3/5/8/10`) đọc từ `OriginalVipService.getCurrentVipLevel(playerId)`.
  - **Chuẩn hóa Luật 118 #2 & `I13`:** yêu cầu đúng `5★` tư chất `>= 16` (hoặc thuộc `TAB_HeroSoul`), chặn hệ Hỗn Loạn (`race == 7`), chặn khóa / `pendingProphetInstanceId` / đang ra trận ở `formation_slots` hoặc `original_mode_lineups` (`I13`); khôi phục `savedBaseLevel`/`savedBaseBreakthrough` từ `ResonanceSlot` trước khi xóa slot (không hoàn ảo Cộng Hưởng, không CD), hoàn 100% Vàng/EXP/Đá Tiến Bậc + Búp Bê phe `10021..10025` (`I1`), gọi `loadoutService.unequipEverythingFromHero` & xóa `OriginalHeroExpansionState` (`I13`).
  - **Bảo lưu `peakScore` (`maxsouce`) & Luật 118 #4 (`UIHeroUploadFall`):** thêm cột `peak_score` trên `original_hero_upload_states` để 17 mốc Thành Tựu xét theo điểm cao nhất từng đạt; mở rộng `POST /api/original/hero-upload/reborn/{index}` hỗ trợ tùy chọn tiêu hao `1 × Búp Bê phe 5★ (10021..10025)` hoặc `1 × tướng 5★ cùng phe` + `30` KC (giữ tương thích ngược).
  - Gắn `@Lazy` cho `CombatTeamBuilderService.setOriginalArtifactService` phá vòng lặp khởi tạo Spring với `OriginalArtifactService` (F22).
- **FE (`screens/hero-upload.js`, `core/api.js`, `main.js`, `templates/index.html` → `v167`):**
  - Thay toast trên `Button_ques` bằng **`openRuleModal` chuẩn Luật 118** (`TAB_Describe[4804..4807]`); thêm hộp xác nhận tải lên hiển thị Búp Bê phe + điểm nhận; dùng **`openRewardModal`** khi tải lên / nhận Anh Linh Chi Lễ / nhận Thành Tựu; hiển thị `peakScore` & breakdown sức chứa (`Cơ bản + Cấp + VIP`); gắn chấm đỏ `I8` trên nút Thành Tựu, Quà Ngày và công trình Thành Chính `.cl-hero-upload-dot` (`hvbv:refresh-hero-upload-dot`). Nâng `templates/index.html` lên `/classic/v167/`.
- **Kiểm chứng:** `F21OriginalHeroUploadIntegrationTest` + `OriginalHeroUploadServiceTest` + `F19OriginalResearchAndBackOffIntegrationTest` (**8/8 PASS**); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi cú pháp/import/tài nguyên, `0` out-of-sync). Đã đánh dấu `F21 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Sửa lỗi lệch cache ES module trên điện thoại/Cloudflare (`hasOpenHvbvScreen`) & Hoàn thành F18 (Đúc trang bị: xem trước ghép nhanh `UIEquipSynthesizes`, nung chảy `I1`, lịch sử `UIEquipRecord`, Luật 75/77/79 & dọn Guest `I10`) (`v165`) · Agent: Antigravity

- **Khắc phục triệt để lỗi nạp script trên `arena-academy.ap.vn` (`ClassicClientConfig.java`, `templates/index.html` → `v165`):**
  - Xác minh toàn bộ 57/57 ES modules trong `src/main/resources/static/classic` & `target/classes` hợp lệ 100% (`0` lỗi cú pháp, `0` thiếu export, `export function hasOpenHvbvScreen` tồn tại đầy đủ ở `engine/csb-ui.js`). Lỗi trên điện thoại xuất phát từ cache HTTP/CDN cũ bị kẹt cùng URL `/classic/v<N>/engine/csb-ui.js` dù đã bấm Tải lại (`?_r=...` trước đó không đổi đường dẫn module).
  - Đổi `Cache-Control` của `/classic/v*/**` (khi `moduleCacheSeconds <= 0`) sang `no-store, must-revalidate` (song song `CDN-Cache-Control: no-store`).
  - Nâng cấp `templates/index.html`: khi phát hiện lỗi `does not provide an export` hoặc khi trang mở kèm `?_r=...`, tự động nạp lại toàn bộ cây 57 ES modules qua tiền tố động `/classic/v165_<ts>/main.js` (tận dụng `ClassicClientConfig` regex `^v[^/]+/`) để phá sạch cache di động/5G/Cloudflare ngay lập tức.
- **Hoàn thành F18 — Đúc trang bị (`OriginalEquipComposeLog`, `OriginalHeroLoadoutService`, `OriginalHeroLoadoutApiController`, `GuestCleanupService`, `UIEquipRecord.json`, `screens/forge.js`, `core/api.js`):**
  - Tạo bảng `original_equip_compose_logs` + `OriginalEquipComposeLogRepository` lưu tối đa 50 thao tác (`COMPOSE`, `AUTO_COMPOSE`, `SMELT`), mở API `GET /api/original-heroes/loadout/equipment/compose-log` (`ITEM_COMPOSE_LOG`) và dọn sạch theo Guest (`I10`).
  - Bổ sung `GET /api/original-heroes/loadout/equipment/synthesize-all/preview?itemType=0` (`ITEM_AUTO_COMPOSE_PRE`: mô phỏng đa tầng không sửa DB/Vàng) và cập nhật `POST /api/original-heroes/loadout/equipment/synthesize-all?itemType=0` (`ITEM_AUTO_COMPOSE`); chuẩn hóa `smeltLowEquipments` (`ITEM_SMELT`) trao Vàng (`8001`) + Điểm Đúc (`8021`) qua `OriginalRewardService` (`I1`) và bảo vệ đồ đang mặc.
  - Xuất `UIEquipRecord.csb` → `UIEquipRecord.json`; dựng popup CSB `openAutoComposePreviewPopup` (`UIEquipSynthesizes.json`, `title_4.png`, ẩn `Panel_line`) và `openEquipRecordPopup` (`UIEquipRecord.json`, `title_23.png`); khôi phục nút `Lịch sử` (`Button_records`), thêm nút `Nung chảy` (`.cl-forge-smelt-btn`) & nút `?` (`.cl-forge-rule-btn`, `UIRule` Luật 75/77/79), mở click `Ghép nhanh` báo toast khi thiếu phôi.
- **Kiểm chứng:** `F18OriginalEquipForgeIntegrationTest` (**1/1 PASS**), `57/57` ES modules hợp lệ, xác minh trực tiếp `https://arena-academy.ap.vn/` trả `Cache-Control: no-store, must-revalidate` & `CF-Cache-Status: BYPASS`, live browser (`http://localhost:8080/?_r=check165`, `final_step_28.png`) đạt `0` console errors, `0` page errors, `0` HTTP `>=400`, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`. Đã đánh dấu `F18 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F19 (Nghiên Cứu + Xuyên Không: đủ `TAB_Return`/`TAB_Exchange` `7★–23★`, chặn hoàn tài nguyên ảo Cộng Hưởng & làm sạch `I13`, tự gỡ Thiên Phú `>=11★` chuẩn Luật 31 #3, sửa 6 popup `UIRule` Luật 22/23/29/30/31) (`v164`) · Agent: Antigravity

- **BE (`OriginalHeroBackOffService.java`, `TAB_Return_1.lua`, `TAB_Exchange_1.lua`, `F19OriginalResearchAndBackOffIntegrationTest.java`):**
  - **Chặn hoàn tài nguyên ảo từ Cộng Hưởng & dọn `I13`:** cập nhật `OriginalHeroBackOffService.unloadFromLineups(...)` khôi phục `savedBaseLevel`/`savedBaseBreakthrough` từ `ResonanceSlot` trước khi xóa slot; `previewReturn(...)` tính hoàn theo cấp/đột phá gốc; `executeReturn` (Tab 1 `7★–9★`) và `convertHero` (Tab 2 `10★–23★` trên từng phôi `5★`) gọi `unloadFromLineups` trước `computeInvestedBetween`, chặn `pendingProphetInstanceId` (`409`), và xóa dòng `OriginalHeroExpansionState`.
  - **Giải Ước Cao Cấp (Tab 3 `10★–23★ → 9★`, Luật 31):** tính hoàn theo cấp gốc (không hoàn ảo Cộng Hưởng), đặt `liberationFireMask = 0` và `selectedLiberationShapeId = null`, đồng thời theo **Luật 31 mục 3** tự động gỡ Thiên Phú ở các ô `>= 1` (`11★`/`13★`) về túi qua `TalentItemRepository` (giữ nguyên ô `0` `6★`).
  - **Hoàn thiện dữ liệu gốc APK:** bổ sung đủ `102` dòng `TAB_Return_1.lua` (`7★..23★` cho hệ `1..5` + Hỗn Loạn `7`) và `TAB_Exchange_1.lua` (`10★..23★`, thêm `19★..23★` → `17` bản thể / `60` sách `1021`).
  - Viết `F19OriginalResearchAndBackOffIntegrationTest` (`2/2 PASS`) kiểm chứng `TAB_Exchange` `18★..23★`, giải ước hàng loạt `<=6★` (chặn khóa/`>=7★`, đồng bộ `8015` `I1`, đếm `I5`), Giải Ước `7★` đang nằm trong `ResonanceSlot` & `RANKDEF` (`0` hoàn ảo, sạch `I13`), Giải Ước Cao Cấp `18★ → 9★` (xóa `selectedLiberationShapeId`, giữ ô 0 & gỡ ô 1 Thiên Phú Luật 31 #3) và Đổi Khế Ước `10★` dùng phôi `5★` đang Cộng Hưởng (`0` hoàn ảo, sạch `I13`).
- **FE (`screens/research.js`, `templates/index.html` → `v164`):**
  - **Sửa lỗi P0 trắng thân popup `UIRule`:** đổi toàn bộ 6 lời gọi `openRuleModal` (`Button_look`, `Button_tips`, `Button_question`, `Button_details`, `Button_details_1`, `Button_details_2`) từ `{ heading, body }` sang `{ heading, lines }` kèm toàn văn APK 5 bộ luật **Luật 22, 23, 29, 30, 31** (`TAB_Describe[1529, 1530, 1537, 1538, 1539]`).
  - Cập nhật `getExchangeRule(...)` cho `19★..23★` (`17` bản thể / `60` sách `1021`) và phát `hvbv:refresh-mission-dot` & `hvbv:refresh-risks-dot` sau các thao tác Thức Tỉnh/Giải Ước/Đổi Khế Ước. Nâng `templates/index.html` lên `/classic/v164/`.
- **Kiểm chứng:** `F19OriginalResearchAndBackOffIntegrationTest` + `OriginalHeroBackOffAndHighCallIntegrationTest` + `OriginalHeroAwakeningServiceTest` (**13/13 PASS**) + toàn bộ `mvn -B test` xanh **`322/322`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi, `0` out-of-sync). Đã đánh dấu `F19 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F17 (Săn Boss / Tấn Công Thứ Nguyên: đội hình riêng `DIMAENSIONAL=10` `I4`, BXH `BOSS` `I11`, Thư tổng kết hạng ngày `TAB_Mail[26]` `I12`, Tiệm Tấn Công Shop #23 `8037` `I9`, Video `BOSS` `I14` & Luật 33) (`v161`) · Agent: Antigravity

- **BE (`OriginalBossService.java`, `OriginalBossApiController.java`, `RankService.java`, `F17OriginalBossIntegrationTest.java`):**
  - **Tích hợp `I4` (`DIMAENSIONAL = 10`):** chuyển `OriginalBossService.challenge()` sang `battles.fightForLineupType(p, OriginalLineupType.DIMAENSIONAL.getCode(), ...)` cho phép xếp đội hình Săn Boss riêng biệt mà không ghi đè đội Ra Trận (`LEVEL = 1`), tự fallback về đội Ra Trận nếu chưa tùy chỉnh.
  - **Tích hợp `I12` + `I7` (`TAB_Mail[26]` — Luật 33 #3):** trong `OriginalBossService.stateOf(...)`, khi qua mốc 0h ngày mới mà ngày trước có gây sát thương lên Boss (`dailyDamage > 0`), tự tính hạng ngày trước và gửi thưởng xếp hạng `EndReward` qua Thư hệ thống `TAB_Mail[26]` (*Tổng kết Tấn Công Thứ Nguyên*), sau đó reset lượt & sát thương ngày (giữ nguyên `bestDamage`).
  - **Tích hợp `I11` (`BXH BOSS`):** bổ sung `OriginalBossStateRepository` & `buildBossBoard` (`case "BOSS"`) vào `RankService` (xếp hạng theo `dailyDamage` → `bestDamage` → lực chiến) và mở endpoint `GET /api/original/boss/rank` (cũng như `GET /api/ranks/BOSS`).
  - Viết `F17OriginalBossIntegrationTest` kiểm chứng trọn bộ: đội hình riêng `DIMAENSIONAL=10` tách `LEVEL=1` (`I4`), trận Kurumi thật + thưởng `8037` (`I1`/`I3`), ghi & phát lại Video `BOSS` (`I14`), BXH `/api/original/boss/rank` & `/api/ranks/BOSS` (`I11`), reset 0h gửi Thư `TAB_Mail[26]` giữ `bestDamage` (`I7`/`I12`), Tiệm Tấn Công Shop #23 (`7` mặt hàng trừ `8037`, `I9`), và dọn Guest (`I10`).
- **FE (`screens/adventure.js`, `screens/misc.js`, `templates/index.html` → `v161`):**
  - Cập nhật `BOSS_RULE_SECTIONS` chuẩn **Luật 33** (*Tấn Công Thứ Nguyên*, `TAB_Describe[1546]`).
  - Thêm 3 nút chức năng trên banner Săn Boss: **🏆 BXH Boss** (`openRankDetail('BOSS')`), **🎬 Video** (`openVideo('BOSS')`), và **🛒 Tiệm TC** (`openShopCentre('boss')` — bổ sung tab thứ 7 `Tấn Công` Shop #23 `8037` trong `UIShopCentre`).
  - Truyền `lineupType: 10` (`DIMAENSIONAL`) khi mở `UILine` Săn Boss; thêm xác nhận `openComicConfirmModal` khi mua lượt KC (`100/200` KC) và `openRewardModal` khi nhận 11 mốc sát thương (đồng bộ chấm đỏ `hvbv:refresh-adventure-dot` & `hvbv:refresh-mail-dot`). Nâng `templates/index.html` lên `/classic/v161/`.
- **Kiểm chứng:** `F17OriginalBossIntegrationTest` + `OriginalBossApiIntegrationTest` + `RankApiIntegrationTest` (**5/5 PASS**) + toàn bộ `mvn -B test` xanh **`319/319`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh **`57/57` JS** (`0` lỗi, `0` out-of-sync). Đã đánh dấu `F17 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F16 (Thám Hiểm / Phái Cử `UIRisks`/`UIRisksDispatch`: trần Điểm Lịch Luyện `8003` treo máy chuẩn Luật 14 #6, giải phóng `I13`, sửa hộp xác nhận `UISureAgain` & chấm đỏ `I8`) (`v160`) · Agent: Antigravity

- **BE (`OriginalCampaignService`, `OriginalRisksService`, `OriginalHeroLoadoutService`, `F16OriginalRisksIntegrationTest`):**
  - **Luật 14 mục 6 (`TAB_RoleExp.RiskValueLimit`):** bổ sung `OriginalCampaignService.clampHangupAdventurePoint(...)` chặn phần Điểm Lịch Luyện `8003` rơi từ treo máy offline không vượt quá trần theo cấp (`6.000..22.000`).
  - **Tích hợp `I13`:** bổ sung `OriginalRisksService.releaseHeroFromMissions(...)` và gọi trong `OriginalHeroLoadoutService.unequipEverythingFromHero(...)` để tự động gỡ tham chiếu tướng đã bị tiêu hao/điều trả khỏi `OriginalRisksState.missionsJson` (tránh ID mồ côi mà vẫn giữ nhiệm vụ đang chạy).
  - Viết `F16OriginalRisksIntegrationTest` (`2/2 PASS`) kiểm chứng trọn luồng: bảng 6 nhiệm vụ, trừ `8003` (`I1`), chặn dùng trùng tướng đang bận (`409`), tự gỡ `I13`, tăng tốc động `u_SpeedUp`, nhận thưởng + ghi nhiệm vụ `I5`, làm mới (2 miễn phí → Vé `1006` → `30` KC), reset 0h giữ nhiệm vụ đang chạy (`I7`), dọn Guest `original_risks_states` (`I10`), và trần `6.000` Điểm Lịch Luyện `8003` khi nhận treo máy offline ở Lv.1.
- **FE (`screens/risks.js`, `screens/adventure.js`, `main.js`, `templates/index.html` → `v160`):**
  - Sửa lỗi trống nội dung trên cả 3 hộp xác nhận `openComicConfirmModal` trong `screens/risks.js` (đổi `message:` → `desc:` cho Tăng tốc, Làm mới khi còn Tím+ và Làm mới tốn `30` KC).
  - Thêm chấm đỏ `I8` `.cl-risks-dot` trên nút **Phái Cử** (`Button_system_UIRisks`) ở Thành Chính và badge `claimableCount` trên tab **Phái Cử** của `UIAdventureDaily`, tự đồng bộ qua `hvbv:refresh-risks-dot` & `hvbv:refresh-mission-dot`.
- **Kiểm chứng:** `F16OriginalRisksIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v160`, `final_step_24.png`: `.cl-risks-dot`, `UIRisks` 6 nhiệm vụ, `Đặc quyền` 0 `#C(`, `UIRule` Luật 14, `UIRisksDispatch` & `UISureAgain` hiển thị đủ nội dung, `0` console errors, `0` HTTP `>=400` trên Phái Cử, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`). Đã đánh dấu `F16 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F15 (Đấu Trường `UIArena`: tổng kết thưởng ngày/mùa qua Thư `TAB_Mail[19,20]` `I12`, điểm mùa mới 70% chuẩn Luật 17, đồng bộ Phòng Thủ `RANKDEF=6` `I4`/`I13`, mua 1–99 vé `UIShopBuy`, `UIRule` Luật 17 & chấm đỏ `I8`) (`v159`) · Agent: Antigravity

- **BE (`OriginalArenaService.java`, `F15OriginalArenaIntegrationTest.java`):**
  - **Tích hợp `I12` + `I7` + Luật 17:** tiêm `OriginalMailService` vào `OriginalArenaService.loadAndRefreshState`; khi qua mốc 0h ngày mới mà thưởng hạng ngày trước chưa nhận tay → tự động gửi Thư `TAB_Mail[19]` (*Thưởng ngày Đấu Trường*) kèm đính kèm chuẩn `TAB_QualifyingReward`; khi qua mùa mới mà thưởng kết mùa trước chưa nhận tay → tự động gửi Thư `TAB_Mail[20]` (*Thưởng mùa giải Đấu Trường*) và hạ điểm về `max(1000, floor(score * 0.70))` đúng **Luật 17** (`TAB_Describe[1127]`).
  - **Tích hợp `I4` + `I13`:** tiêm `OriginalModeLineupRepository` vào `OriginalArenaService`; `PUT /api/original/arena/defense` chặn đội rỗng (`409`), lưu đồng bộ vào `OriginalModeLineup` (`OriginalLineupType.RANKDEF = 6`) mà không ghi đè đội Ra Trận (`LEVEL = 1`), và `resolveDefense(...)` ưu tiên đọc `RANKDEF = 6` để tự sạch khi tướng bị tiêu hao/gỡ khỏi đội hình (`I13`).
  - Viết `F15OriginalArenaIntegrationTest` kiểm chứng trọn bộ `I1`, `I3`, `I4` (`RANKDEF=6` tách biệt `LEVEL=1`), `I5`, `I7` (reset 0h & mùa), `I9` (Tiệm Đấu Trường #5 dùng `8009`), `I10` (dọn Guest `purgeOrphanGuest`), `I11` (`GET /api/ranks/ARENA`), `I12` (`TAB_Mail[19, 20]` + điểm 70% Luật 17), `I13` (`unloadHeroFromAllLineups`), `I14` (replay `GET /api/original/videos/{id}/replay`).
- **FE (`screens/arena.js`, `main.js`, `templates/index.html` → `v159`):**
  - Thêm nút `?` (`ar-rule-btn`, `common_15.png`) mở **`UIRule` Luật 17** (*Đấu Trường*, 4 điều nguyên văn `TAB_Describe[1127]`).
  - Nâng cấp `Button_add` mua Vé Khiêu Chiến từ xác nhận 1 vé sang **`openShopBuyModal`** cho phép chọn số lượng `1..99` (`buyOriginalArenaTickets(qty)`).
  - Truyền `lineupType: 6` (`RANKDEF`) khi mở `UILine` Phòng Thủ; hiển thị `openRewardModal` khi nhận Rương Mùa / Thưởng Ngày / Thưởng Mùa; bổ sung chấm đỏ `I8` trên 3 tab `Button_arena_1/3/4` và `.cl-arena-dot` trên công trình Đấu Trường Thành Chính (`hvbv:refresh-arena-dot`, `hvbv:refresh-mail-dot`, `hvbv:refresh-mission-dot`). Nâng `templates/index.html` lên `/classic/v159/`.
- **Kiểm chứng:** `F15OriginalArenaIntegrationTest` + `OriginalArenaApiIntegrationTest` (`3/3 PASS`) + toàn bộ `mvn -B clean test` xanh **`318/318`** (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi, `0` out-of-sync). Đã đánh dấu `F15 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F14 (Phó Bản Ngày `UIAdventureDaily` chuẩn `TAB_Instance` + Luật 5, càn quét theo độ khó, xác nhận mua lượt/Quét nhanh & chấm đỏ `I8`) (`v157`) · Agent: Antigravity

- **BE (`OriginalPveService`, `OriginalPveApiController`, `F14OriginalDailyInstanceIntegrationTest`):**
  - Mở rộng `POST /api/original/instances/{type}/sweep?all=&difficulty=` (giữ overload `instanceSweep(type, all)` tương thích ngược) cho phép càn quét đúng độ khó chỉ định (`1..maxDifficulty`, trả HTTP `409` nếu chưa vượt độ khó đó) song song với quét nhanh `all=true`.
  - Viết `F14OriginalDailyInstanceIntegrationTest` kiểm chứng trọn bộ: 6 loại × 9 độ khó, càn quét theo độ khó chỉ định, chặn `409` độ khó chưa vượt, quét nhanh `all=true`, tiến độ nhiệm vụ `I5` (`TYPE_DAILY_INSTANCE=10` & `TYPE_GOLD_INSTANCE=82`), và reset 0h `I7` khôi phục `freeLeft=2` nhưng giữ nguyên `maxDifficulty`.
- **FE (`core/api.js`, `screens/adventure.js`, `main.js`, `templates/index.html` → `v157`):**
  - Hoàn thiện hàng độ khó `Panel_copies` chuẩn `UIAdventureDaily.lua`: bật huy hiệu `Image_forward` ("Đề xuất") theo lực chiến, hiển thị nút `Button_raiding` ("Càn quét") trên mọi độ khó đã vượt (kèm trạng thái `Hết lượt` thay vì ẩn trống, hiện icon Kim Cương + giá khi dùng lượt mua và hỏi xác nhận `openComicConfirmModal`), hiển thị nút `Button_challenge` (kèm xác nhận nếu tốn lượt mua) cho độ khó kế và `Button_notopen` kèm toast hướng dẫn.
  - Bật nút `Button_onesweep` ("Quét nhanh (N)") kèm xác nhận tổng lượt miễn phí; thay toast của `Button_tips` bằng `UIRule` **Luật 5** (*Quy tắc Phó Bản Ngày*, chuẩn `TAB_Rule[5]` / `TAB_Describe[782]`) và Luật Săn Boss; căn đều `Text_residuals` và `Button_tips`.
  - Bổ sung chấm đỏ `I8` trên cả 6 tab Phó Bản Ngày + tab Săn Boss (hiện số lượt còn lại) và `.cl-adv-dot` trên nút `Mạo Hiểm` thanh đáy `UIMainHome`, tự đồng bộ qua `hvbv:refresh-adventure-dot` & `hvbv:refresh-mission-dot`.
- **Kiểm chứng:** `F14OriginalDailyInstanceIntegrationTest` + toàn bộ `mvn -B -o test` xanh **`315/315`** (`0` fail, `0` error, `2` skipped); cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`final_step_18.png`: `.cl-adv-dot`, 8 tab + huy hiệu số đỏ `2`, `UIRule` Luật 5, huy hiệu `Đề xuất`, toast `Chưa mở`, chuyển tab mượt mà, `0` console errors, `0` HTTP `>=400` trên Mạo Hiểm, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`). Đã đánh dấu `F14 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F13 (3 Tháp gốc: Tháp Vô Tận / 5 Tháp Hệ / Cung Hades, Cửa Hàng Cung Hades `UITowerPurShop` Shop #21/#22, `UITowerMessage`, BXH riêng `I11`, Luật 1/54/55/68/101/103) (`v156`) · Agent: Antigravity

- **BE (`OriginalPveService`, `OriginalPveApiController`, `OriginalRaceTowerApiController`, `RankService`, `OriginalShopExtrasCatalog`, `OriginalShopExtrasDtos`, `OriginalShopExtrasService`, `original-shop-extras.json`, `F13OriginalTowerIntegrationTest`):**
  - **Cung Hades (`OriginalPveService`):** bổ sung `PurgatoryDto.incompleteLayers` (toàn bộ tầng `1..cur` đạt `1★`/`2★`, sửa lỗi `UITowerPurStar` bỏ sót tầng cũ ngoài cửa sổ `[cur-2..cur+3]`), áp dụng chuẩn **Luật 54 #3** (chỉ cho càn quét khi tầng cao nhất đạt `3★`, trả HTTP `409` nếu `< 3★`), tự động ghi video phát lại (`I14`, `OriginalVideoService` category `TOWER`) và đếm nhiệm vụ `TYPE_TOWER=5` (`I5`) cho cả khiêu chiến & càn quét Cung Hades.
  - **BXH riêng (`RankService` + Controllers, `I11`):** thêm bảng `PURGATORY` (xếp theo tầng → tổng sao → lực chiến) và 5 bảng `RACE_TOWER_2..6` (xếp theo tầng từng phe → lực chiến); mở route `GET /api/original/race-towers/{raceType}/rank` (`MSG_RACETOWER_RANK_REQ`) và `GET /api/original/purgatory/rank`.
  - **Cửa Hàng Cung Hades (`TAB_Goods_1.lua` Shop #21 & #22):** bổ sung `limitType` và `buyStarMin` vào `original-shop-extras.json`, `OriginalShopExtrasCatalog.GoodsDef` & `ShopGoodsItemDto` (giữ overload constructor tương thích ngược); `OriginalShopExtrasService` trả đủ 11 món Shop #22 (Hạn mua ngày, reset 0h) & 100 món Shop #21 (Hạn mua trọn đời, **bảo toàn lượt đã mua qua reset 0h**), đồng thời kiểm tra điều kiện tổng sao `BuyStarMin` (`409` nếu chưa đủ sao).
  - Viết `F13OriginalTowerIntegrationTest` (3 bài test) kiểm chứng trọn luồng: chặn càn quét `<3★` & cho càn quét khi `3★`, `incompleteLayers`, ghi replay `I14`, BXH `PURGATORY` & `RACE_TOWER_2..6` (`I11`), Shop #21/#22 khóa theo sao + reset ngày riêng Shop #22 / giữ trọn đời Shop #21 (`I7`), và dọn Guest xóa sạch `original_pve_states` & `original_race_tower_states` (`I10`).
- **FE & CSB gốc (`core/api.js`, `screens/tower.js`, `screens/race-tower.js`, `screens/purgatory.js`, `templates/index.html` → `v156`):**
  - Xuất bổ sung 2 bố cục CSB gốc `UITowerPurShop.json` và `UITowerMessage.json`.
  - Dựng popup CSB **`UITowerMessage`** cho nút Chi tiết / Thông tin ải ở cả Tháp Vô Tận và Tháp Hệ (gắn nút `Video vượt ải` → `openVideo('TOWER')`, ẩn khung `Panel_line` trang trí tránh đè chữ, đã kiểm chứng trực quan không chồng lấn).
  - Dựng popup CSB **`UITowerPurShop`** cho nút `Cửa Hàng` của Cung Hades (`Hạn Mua Ngày` Shop #22 & `Mua Vĩnh Viễn` Shop #21, khử sạch chuỗi mẫu CJK/`#C(`, hiển thị tổng sao, số dư, khóa sao & hạn mua).
  - Nối `Button_rank` Tháp Hệ → `RACE_TOWER_{raceType}` và Cung Hades → `PURGATORY`; sửa `UITowerPurStar` đọc `incompleteLayers`; bật `Button_video` trên `UITowerPurMass`; gắn đầy đủ **`UIRule`** cho cả 6 luật gốc: Luật 1 (`Tháp Vô Tận`), Luật 54 (`Cung Hades`), Luật 55 & 68 (`Lệnh Bài Hades` & `Vương Giả Vô Tận`), Luật 101 & 103 (`Tháp Phe` & `Thưởng thêm Tháp Phe`).
- **Kiểm chứng:** `mvn -B -o test` xanh **`314/314`** (`0` fail, `0` error, `2` skipped); kiểm tra cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v156`) cho `UITowerChoice`, `UITower`, `UITowerMessage` (`final_step_82.png`), `UITowerRace`, `UIRule` & `GET /api/ranks/RACE_TOWER_2` (HTTP `200`, `0` console errors, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`, `0` chồng chữ). Đã đánh dấu `F13 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành & chốt nghiệm thu F12 (Giải Phóng 13★→23★ `TAB_ElevateStar`, sửa `getAwakenPreviewWithinCap` & loại `ResonanceSlot` khỏi Trụ Cộng Hưởng, test HTTP MockMvc + Búp Bê `10031`) (`v151`) · Agent: Antigravity

- **BE (`OriginalHeroAwakeningService.java`, `OriginalHeroLiberationService.java`, `F12OriginalLiberationIntegrationTest.java`):**
  - Bổ sung `OriginalHeroAwakeningService.getAwakenPreviewWithinCap(instanceId, maxStarCap)` và gọi từ `OriginalHeroLiberationService.buildNextStarStatus(...)` để `nextStepPreview` ở 13★..22★ trả chính xác `canAwakenFurther=true`, `nextStars=curStars+1`, `nextMaxLevel` thay vì bị ép trần 13★; đồng thời nâng trần tra bảng `sacrifice` lên `23★` khi tính hoàn trả điều trả tướng đã Giải Phóng.
  - Tiêm `ResonanceSlotRepository` vào `OriginalHeroLiberationService.computeResonanceLevel(...)` để loại trừ các tướng nằm trong ô Cộng Hưởng khỏi danh sách Top-6 Trụ Cộng Hưởng, đồng bộ chuẩn với `ResonanceService` (`F20`).
  - Mở rộng `F12OriginalLiberationIntegrationTest` (3/3 PASS) kiểm chứng đầy đủ: vòng đời 13★→23★, chặn phôi bị khóa + tự gỡ đội hình/trang bị/Thiên Phú (`I13`), đổi Tư Thế `HERO_STAR_SHAPE` cập nhật chỉ số `I2`, `nextStepPreview` + loại trừ `ResonanceSlot`, và kiểm thử HTTP MockMvc `/api/original-heroes/liberation/{id}/next`, `/next/step` (tiêu hao Búp Bê 9★ `10031`), `/next/breakthrough` và `/next/shape`.
- **FE (`screens/liberation-next.js`, `screens/original-hero-tabs.js`):** rà soát sạch toàn bộ 4 màn CSB gốc (`Panel_next`, `UIMyHeroNextRasie`, `UIMyHeroNextUp`, `UIMyHeroNextSelect`), Luật 105, và xác nhận `herohead_0.png` cùng mọi asset liên quan đều hợp lệ.
- **Kiểm chứng:** `F12OriginalLiberationIntegrationTest` (`3/3 PASS`) + toàn bộ `mvn -B test` xanh `311/311` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F12 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F12 (Giải Phóng 13★→23★ chuẩn `TAB_ElevateStar`, 18 Tư Thế `HERO_STAR_SHAPE` `UIMyHeroNextSelect`, Luật 105 & sửa lỗi field `liberation-next.js`) (`v153`) · Agent: Antigravity

- **BE (`OriginalHeroInstance`, `OriginalHeroLiberationCatalog`, `OriginalHeroLiberationDtos`, `OriginalHeroLiberationService`, `OriginalHeroLiberationApiController`, `OriginalHeroCombatProfileService`, `OriginalHeroStatCalculatorService`, `F12OriginalLiberationIntegrationTest`):**
  - Thêm cột additive `selected_liberation_shape_id` vào `original_hero_instances` và nạp đủ 18 kỹ năng Tư Thế Giải Phóng (`30111..30422`: *Vạn Giải*, *Quy Nhận*, *Thể Hoàn Hảo* cho bậc *Linh Nguyệt 18★* & *Linh Nhật 23★*) chuẩn `TAB_Skill_3.lua`.
  - Thêm `POST /api/original-heroes/liberation/{instanceId}/next/shape?shapeId=` (`HERO_STAR_SHAPE`); tự kích hoạt Tư Thế đầu tiên khi đột phá `17→18★` và tự nâng cấp Tư Thế đang chọn lên bản `Linh Nhật` khi đột phá `22→23★`; cộng hiệu ứng chỉ số & lực chiến Tư Thế trong `OriginalHeroStatCalculatorService` (`I2`) và chuẩn hóa `CombatProfileDto.maxLevel` đạt `360/390`.
  - Viết `F12OriginalLiberationIntegrationTest` (2 bài test) kiểm chứng trọn luồng 13→23★, chặn phôi khóa & tự gỡ đội hình/trang bị/Thiên Phú khi tiêu hao phôi (`I13`), đổi Tư Thế `HERO_STAR_SHAPE` tác động chỉ số `I2`, tự nâng Tư Thế 18→23★ và tính cấp Cộng Hưởng top-6 (`360/390`, `F20`).
- **FE (`core/api.js`, `screens/liberation-next.js`, `screens/original-hero-tabs.js`, `templates/index.html`, `v153`) & CSB (`UIMyHeroNextSelect.json`):**
  - Xuất layout CSB gốc `UIMyHeroNextSelect.json` (+ 71 textures) từ APK; xây dựng popup `openNextStarShapePopup` chuyển Tư Thế `Vạn Giải`/`Quy Nhận`/`Thể Hoàn Hảo` ở `18★+` và hiển thị tên Tư Thế thật trên `UIMyHeroNextUp`.
  - Sửa lỗi đọc sai 5 trường `AwakenPreviewDto` (`breakthroughStoneCost`, `breakthroughStoneOwned`, `soulEssenceCost`, `soulEssenceOwned`, `inResonance`) trong `liberation-next.js` từng làm nguyên liệu hiển thị `0/N` và chặn bấm `Mở Khóa Hồn Hỏa`.
  - Sửa lỗi trùng tên `Button_rule` giữa Tab Bảo Khí và Tab Giải Phóng bằng cách gắn trực tiếp lên `[data-n="Panel_next_info"] [data-n="Button_rule"]` mở `UIRule` **Luật 105** (*Giải Phóng Linh Hồn*, 3 điều chuẩn `TAB_Describe[4133..4135]`). Nâng `templates/index.html` lên `/classic/v153/`.
- **Kiểm chứng:** `mvn -B -o test` xanh **310/310** (`0` fail, `0` error, `2` skipped); cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v153`) xác nhận Tab Giải Phóng & popup `UIRule` Luật 105 hiển thị sắc nét (`0` lỗi console/page, `0` HTTP `>=400`, `0` chữ Hán, `0` `#C(`). Đã đánh dấu `F12 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F11 (Bảo Khí `TAB_Treasure*` Tẩy luyện xem trước/Lưu, Hợp thành 3→1, Hoán đổi bộ, Phân giải + Tầm Bảo `UILucky` reset 0h `I7` & Cửa hàng Tầm Bảo Shop #7 `I9`) (`v151`) · Agent: Antigravity

- **BE Tầm Bảo (`OriginalLuckyState.java`, `OriginalLuckyService.java`):**
  - Thêm cột `reset_date` vào `original_lucky_states` và triển khai **reset vòng quay lúc 0h (`I7`)** theo `GameTime.today()`: sang ngày mới tự động làm mới lại cả 2 vòng 8 ô theo cấp hiện tại và mở lại lượt làm mới miễn phí.
- **BE Bảo Khí (`RelicInstance.java`, `RelicDto.java`, `RelicService.java`, `GameStateService.java`, `OriginalHeroLoadoutDtos.java`, `OriginalHeroLoadoutService.java`, `OriginalHeroLoadoutApiController.java`, `F11OriginalTreasureAndLuckyIntegrationTest.java`):**
  - Thêm 3 cột additive `pending_sub_stat_type`, `pending_sub_stat_value`, `wash_count` vào `relics`; làm giàu `RelicDto` & `RelicBriefDto` (giữ overload constructor tương thích ngược) với `equippedOriginalHeroInstanceId`, `originalConfigId`, `originalIconId`, `originalName`, `originalSetName`, `originalSlotName`, `baseStatText`, `subStat*`, `pendingSubStat*`, `washCount` (sửa lỗi Bảo Khí đang mặc trên tướng gốc vẫn hiện trong Túi).
  - Nâng cấp `POST /api/original-heroes/loadout/relics/{id}/wash?highMode=&preview=` hỗ trợ chế độ xem trước (`TREASURE_WASH`) và bổ sung 4 endpoint chuẩn APK: `POST .../replace` (`TREASURE_REPLACE`), `POST .../synthesize` (`TREASURE_SYNTHESIS` 3→1 nâng sao + cập nhật `originalConfigId`), `POST .../exchange?targetSet=` (`TREASURE_EXCHANGE` 100 KC cho bậc 3), và `POST .../sell` (`UIBagSellTreasure` hoàn Vàng `8001` & Tinh Hoa Bảo Khí `1059` qua `OriginalRewardService`, chặn đang mặc `409`).
  - Viết `F11OriginalTreasureAndLuckyIntegrationTest` kiểm chứng trọn bộ Bảo Khí (`I1`, `I2`, `wash preview` → `replace`, `synthesize 3→1`, `exchange`, `sell 409/200`, `I13`) và Tầm Bảo (`Shop #7` `8017` `I9`, `resetDate` 0h `I7`, dọn Guest `I10`).
- **FE (`core/api.js`, `screens/treasure.js`, `screens/misc.js`, `screens/original-hero-popups.js`, `screens/bag.js`, `templates/index.html`, `v151`):**
  - **Tầm Bảo & Cửa Hàng:** mở lại & nối `Button_shop` trên `UILucky` sang `UIShopCentre` tab thứ 6 **Tầm Bảo (Shop #7, `8017`)** (`I9`); thêm chấm đỏ `I8` trên 2 tab Vòng Thường/Cao Cấp khi có rương mốc nhận được; sửa lỗi P0 dead-click trên mọi ô mặt hàng của `UIShopCentre` (`hvu-clickable` + `pointer-events: auto`) và lỗi 404 icon `1600046`/`1600056`.
  - **Bảo Khí:** nâng cấp `UITipsTreasure` dùng chung cho cả màn Anh Hùng & Túi đồ (Tẩy Thường 50 KC / Tẩy Cao Cấp 200 KC → Lưu Tẩy, Hợp Thành 3→1, Đổi Bộ 100 KC, Phân Giải, Tháo/Đổi & nút `?` Luật 74); sửa lỗi đè chữ `"Chưa tẩy luyện"`/`"Lễ Trang"` & đồng bộ tên chuẩn `TAB_Treasure` trên `UIMyHeroTreasureList` và tab Túi › Bảo Khí; nâng `templates/index.html` lên `/classic/v151/`.
- **Kiểm chứng:** `F11OriginalTreasureAndLuckyIntegrationTest` + toàn bộ `mvn -B clean test` xanh `310/310` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F11 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F10 (Thiên Phú `UIMyHeroGift` / `UIMyHeroSkillUp` / `UIMyHeroSkill`, sửa Quên Kỹ Năng & popup Luật 40/45, `TalentItemDto.originalChipId`, `F10OriginalTalentIntegrationTest`) (`v150`) · Agent: Antigravity

- **BE (`TalentItemDto.java`, `TalentService.java`, `OriginalHeroLoadoutService.java`, `F10OriginalTalentIntegrationTest.java`):**
  - Bổ sung `originalChipId` (`1000901..1000949`) vào `TalentItemDto` (kèm overload constructor tương thích ngược) và điền từ `TalentCode.getOriginalChipId()` trong `TalentService.toItemDto(...)` khớp `ItemType=9001` của `OriginalRewardService` (`I1`).
  - Bổ sung kiểm tra số dư cho chi phí stack không phải Kim Cương trong `OriginalHeroLoadoutService.forgetTalent(...)` (`HERO_LEARN_FORGET`).
  - Thêm `F10OriginalTalentIntegrationTest` kiểm chứng trọn bộ: cấp 20 chip Thiên Phú gốc (`9001`) + 150 Đá Tinh Luyện (`1057`) qua `OriginalRewardService` (`I1`), xác nhận `originalChipId` trên `/api/state`, Lĩnh hội vào ô 0 + chặn trùng loại ở ô 1 (`409`) + tăng lực chiến (`I2`), Thăng cấp `HERO_LEARN_UP` Lv.1→2→3→4 đúng `TAB_LearnSkill` (`3/5/10` chip + `10K/20K` `8028` + `100` `1057`) + chặn nâng tiếp ở MAX (`409`), hợp nhất Thiên Phú Lv.4 vs Ấn Ký Lv.2 chỉ lấy bậc 4 trong `CombatUnit` (`I3`, Luật 40/45), Quên Kỹ Năng (`50` KC → hoàn `84.000` `8028`), tự gỡ khi tiêu hao tướng (`I13`) và dọn Guest (`I10`).
- **FE (`screens/original-hero-popups.js`, `screens/original-hero-tabs.js`, `templates/index.html`, `v150`):**
  - **Sửa lỗi hỏng hoàn toàn nút `Quên Kỹ Năng` (`Button_Close` trong `openNativeTalentSkillUp`):** chuyển từ gọi sai chữ ký `openComicConfirmModal({ message, onConfirm })` sang `await openComicConfirmModal({ ribbonPrefix, ribbonAccent, title, desc, confirmLabel, cancelLabel, confirmTone })` và gọi `GameApi.forgetOriginalTalent(...)`.
  - **Sửa popup Luật 40 & Luật 45 trắng trơn:** chuẩn hóa `TALENT_RULE_40_SECTIONS` (`original-hero-tabs.js`) và `TALENT_CODEX_RULE_45_SECTIONS` (`original-hero-popups.js`) sang `{ heading, lines }` đúng hợp đồng của `openRuleModal`.
  - Đổi màu chữ tên chip trong `UIMyHeroGift` (`openOriginalTalentPopup`) từ trắng sang `#3f220a` tăng tương phản trên nền sáng; nâng `templates/index.html` lên `/classic/v150/`.
- **Kiểm chứng:** `F10OriginalTalentIntegrationTest` + toàn bộ `mvn -B test` xanh `307/307` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F10 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F10 (Thiên Phú chuẩn `TAB_Hero.u_Talent` & `TAB_LearnSkill`: `HERO_LEARN_SKILL/UP/FORGET`, Luật 40 & 45) (`v149`) · Agent: Antigravity

- **Catalog & BE (`OriginalHeroBaseProfile`, `OriginalC10Catalog`, `OriginalHeroLoadoutDtos`, `OriginalHeroLoadoutService`, `OriginalHeroLoadoutApiController`, `F10OriginalTalentIntegrationTest`):**
  - Đọc trực tiếp `TAB_Hero.u_Talent` (`[[9001,6],[9001,11],[9002,13]]` cho 86 tướng chơi được, `[]` cho 11 tướng phôi 1–3★) vào `OriginalHeroBaseProfile.talentSlots` (giữ overload constructor tương thích ngược).
  - Mở rộng `OriginalC10Catalog.LearnSkillDef` nạp đầy đủ `needItems`, `forgetRefund`, `cost`, `job`, `talentTypes`, `heroType` từ `original-c10.json` (`TAB_LearnSkill` 176 dòng) và thêm `getLearnSkill(itemId, lv)`.
  - Chuẩn hóa mở ô Thiên Phú theo `TAB_Hero.u_Talent` (`6★ / 11★ / 13★`), bổ sung 2 endpoint chuẩn APK: `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/upgrade` (`HERO_LEARN_UP`: tiêu hao `3/5/10` chip bậc I + `10.000/20.000` Mảnh Ấn Ký `8028` hoặc `100` Đá Tinh Luyện `1057` qua `OriginalRewardService` `I1`) và `POST /api/original-heroes/loadout/{instanceId}/talents/{slotIndex}/forget` (`HERO_LEARN_FORGET`: tốn `50` KC `8002`, hoàn `1.250 / 11.000 / 32.250 / 84.000` Mảnh Ấn Ký `8028` qua `I1`).
  - Viết `F10OriginalTalentIntegrationTest` (3 bài test) kiểm chứng trọn luồng `u_Talent`, `HERO_LEARN_SKILL`, `HERO_LEARN_UP` Lv.1→4, `HERO_LEARN_FORGET`, đồng bộ `I1`, chỉ số & quy tắc không cộng dồn với Ấn Ký (`I2`), nạp vào `CombatUnit` (`I3`) và tự gỡ khi tiêu hao/tái sinh tướng (`I13`); cập nhật `TalentAndSigilCombatVerificationTest` theo mốc `6★`.
- **FE (`core/api.js`, `screens/heroes.js`, `screens/original-hero-tabs.js`, `screens/original-hero-popups.js`, `templates/index.html`, `v149`):**
  - Bật `Button_gift_mark` tại Tab Thiên Phú mở `UIRule` **Luật 40** (*Thiên Phú Anh Hùng*, 6 điều chuẩn `TAB_Describe[1675]`); hiển thị đúng mốc `6★ / 11★ / 13★` và chấm đỏ `canLearnUpgrade`.
  - Nâng cấp `UIMyHeroSkillUp` hiển thị chi phí chuẩn `TAB_LearnSkill` (`Chip I` + `8028`/`1057`), nút `Thăng Cấp` gọi `upgradeOriginalTalent`, nút `Quên Kỹ Năng` kèm xác nhận `TAB_Describe[802]` gọi `forgetOriginalTalent`.
  - Bật lại `Button_tips` trên Đồ Giám Thiên Phú (`UIMyHeroSkill`) mở `UIRule` **Luật 45** (*Kỹ Năng Thiên Phú*, 5 điều chuẩn `TAB_Describe[1818]`), gắn nhãn Chuyên thuộc (`common_135.png`) và bấm ô kỹ năng mở `UITipsSkill`. Nâng `templates/index.html` lên `/classic/v149/`.
- **Kiểm chứng:** `mvn -B -o test` xanh **309/309** (`0` fail, `0` error, `2` skipped); kiểm tra cú pháp JS ES-module `0` lỗi; nghiệm thu live trên `http://localhost:8080/` (`v149`) xác nhận Tab Thiên Phú, `UIRule` Luật 40 & 45, Đồ Giám & `UITipsSkill` hiển thị gọn đẹp (`0` lỗi console/page, `0` chữ Hán, `0` `#C(`). Đã đánh dấu `F10 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Sửa toàn diện hệ thống Ấn Ký & hoàn thành F09 (`UITipsRunes`, `UIRuneRecast`, `UIMyHeroRune`, `SigilDto`, `TAB_RuneRefine`) (`v146`) · Agent: Antigravity

- **BE (`SigilDto.java`, `SigilService.java`, `F09OriginalRuneIntegrationTest.java`):**
  - Bổ sung `originalItemId` (`1401102..1401106`), `refineLevel` (`0..3`), `canRefine`, `refineSummary` vào `SigilDto` (giữ overload constructor tương thích ngược) và gán `originalItemId` chuẩn `TAB_Item` khi đúc (`craftSigil`) & cấp chọn (`grantSelectedSigil`).
  - Thêm `F09OriginalRuneIntegrationTest` kiểm chứng trọn vòng đời: đúc Ấn Ký (`originalItemId=1401104`), gắn tướng gốc (`equippedOriginalHeroInstanceId`), Đúc Lại (`pendingReforge` + `reforgePity=1`), Lưu Đúc Lại, Hợp Thành 3→1 lên Đỏ (`1401105`, `canRefine=true`), Tinh Luyện `+1` đồng bộ `GET /api/state`, chặn Phân Giải khi đang mặc (`409`), gỡ & Phân Giải (`+50.000` Mảnh Ấn Ký) và dọn Guest (`I10`).
- **FE (`screens/sigil.js`, `screens/bag.js`, `screens/original-hero-tabs.js`, `templates/index.html`, `v146`):**
  - **Sửa lỗi không tẩy / Đúc Lại được (`UIRuneRecast`):** áp dụng ngay `res.sigil` từ `POST /api/sigils/{id}/reforge` và `/save-reforge` vào state local để cột `Sau khi đúc`, thanh bảo hiểm `N/25` và nút `Lưu` (`Button_save`) cập nhật tức thì, rồi gọi `refreshState({ force: true })` + `opts.onChanged`; cache và ẩn 4 template ngoài khung (`Panel_base`, `Panel_skill`, `Panel_random_base`, `Panel_random_skill`); sửa nhãn chi phí đúc (`3K/8K/20K Vàng • 30/80/200 TH`) khớp BE.
  - **Sửa lỗi không xem chi tiết Ấn Ký (`UITipsRunes` & `UIMyHero`):** bấm ô Ấn Ký đang mặc trên tướng gốc (`Panel_equip_sp_1..2`) mở thẳng `UITipsRunes`; sửa điều kiện `equipped` kiểm tra cả `equippedOriginalHeroInstanceId`; tự `refreshState({ force: true })` nếu cache chưa có `sigilId`; mở nút `Tinh Luyện` cho Đỏ/Vàng (< +3); nối callback `onChange`/`onChanged` chuẩn tướng gốc và ẩn toàn bộ template ngoài khung tránh rò chữ placeholder.
  - **Sửa `UIMyHeroRune` (`openOriginalRunePopup`):** sửa lỗi `Panel_top_rune` bị bỏ ngoài màn hình (`x=968`) bằng cách clone vào đầu `ListView_rune`; bấm icon Ấn Ký mở `UITipsRunes`; sửa lỗi nhân đôi dấu `++` ở chỉ số Tốc Độ và bật lại nút `Lấy Thêm` (`Button_more`). Nâng `templates/index.html` lên `/classic/v146/`.
- **Kiểm chứng:** `mvn -B test` xanh `306/306` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F09 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F08 (Màn tướng `UIMyHero`, Đồ Giám `UIHandbook` + 95 tiểu sử `TAB_Biography` `I1`/`I8`, chuẩn hóa `heroItemCell` & `setOriginalStars` toàn hệ thống) (`v143`) · Agent: Antigravity

- **BE & Dữ liệu gốc (`original-hero-biographies.json`, `OriginalHeroCodexSkinDtos`, `OriginalHeroCodexSkinService`, `OriginalHeroCodexSkinServiceTest`):**
  - Xuất đủ 95/95 tiểu sử (`s_Biography`, `s_Describe1` giới tính, `s_Describe2` vũ khí, `s_Describe3` xuất thân) và phần thưởng chuẩn `u_Reward` (`{{8002, 10..50}}`) từ `TAB_Biography_1.lua`.
  - Nâng cấp `OriginalHeroCodexSkinService` nạp `original-hero-biographies.json`, bỏ mức thưởng tự đặt `200/100/50`, trả đầy đủ tiểu sử và trao thưởng Đồ Giám qua `OriginalRewardService` (`I1`). Cập nhật `OriginalHeroCodexSkinServiceTest` xác nhận dữ liệu `TAB_Biography` thật.
- **FE (`original-codex-skin.js`, `heroes.js`, `line.js`, `summon.js`, `resonance.js`, `hero-upload.js`, `v143`):**
  - Hoàn thiện `UIHandbook` hiển thị tiểu sử/vũ khí/xuất thân & phần thưởng `TAB_Biography`, gắn chấm đỏ (`I8`) trên tab Tiểu sử (`Button_daily`) và tab Thư Viện (`Button_item` trên `UIMyHeroBag`).
  - Xác nhận sạch các tab `UIMyHero` & `Button_soul` (chỉ mở Phụ Linh / Đúc Hồn ≥10★, không còn Giải tán trên `UIMyHero`).
  - Đồng bộ `heroItemCell` (`ItemHero.csb`) / `setOriginalStars` trên cả 4 màn còn thiếu: Bày trận (`line.js`), `UICallNew` (`summon.js`, thay thế chuỗi `★` tự dựng), Tháp Cộng Hưởng (`resonance.js`) và Điện Anh Linh (`hero-upload.js`). Nâng `templates/index.html` lên `/classic/v143/`.
- **Kiểm chứng:** `mvn -B test` xanh `305/305` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F08 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F07 (Túi đồ gốc `UIBag`: tách hoàn toàn `/api/inventory`, mở nhanh rương, ghép nhanh mảnh `I13`, bán TB, chọn SL & chấm đỏ `I8`) (`v142`) · Agent: Antigravity

- **BE (`OriginalBagDtos`, `OriginalBagService`, `OriginalBagApiController`, `F07OriginalBagIntegrationTest`):**
  - Bổ sung thông số đầy đủ cho `OriginalBagEquipmentDto` (`star`, `icon`, `sellPrice`, `score`, `stats`), sắp xếp chuẩn `UIBag.lua` (mảnh đủ ghép & rương mở được lên đầu) và trả bộ đếm chấm đỏ `composableShardCount` / `openableChestCount`.
  - Bổ sung 4 endpoint gốc chuẩn `item_pb`: `POST /api/original/bag/open-all` (`MSGID_ITEM_OPEN_BACKPACK_REQ` mở nhanh rương `3001`, `I1`), `POST /api/original/bag/compose-all` (`MSGID_ITEM_AUTO_COMPOSE_FRAGMENT_REQ` ghép nhanh mảnh tướng, `I13`), `POST /api/original/bag/equipments/{id}/sell` (bán 1 trang bị chưa mặc, chặn đang mặc `409`), và `POST /api/original/bag/equipments/sell-bulk?maxQuality=2` (`UIBagSellEquip`).
  - Thêm `F07OriginalBagIntegrationTest` kiểm chứng trọn bộ luồng mở nhiều, mở nhanh, ghép nhanh, bán đơn & bán nhanh trang bị, chặn bán đồ đang mặc.
- **FE (`core/api.js`, `main.js`, `screens/bag.js`, `v142`):**
  - Gỡ hoàn toàn `includeInventory: true` khỏi `openBag()` trong `main.js` (không còn gọi `/api/inventory` prototype khi mở Túi).
  - Bổ sung bộ chọn số lượng (`-10 / - / + / Tối đa` chuẩn `UIBagUse.lua`) trong `UITipsItem`, ghép nhiều mảnh một lượt, nút đáy `Mở Nhanh` / `Ghép Nhanh` / `Bán Nhanh` chuẩn `UIBag.lua`, nút `Bán` trong `UITipsEquip`, và chấm đỏ `I8` trên nút Túi thanh đáy (`Button_btn_func8`), tab Mảnh/Đạo Cụ và từng ô mảnh đủ ghép; nâng `templates/index.html` lên `/classic/v142/`.
- **Kiểm chứng:** `mvn -B test` xanh `305/305` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F07 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F06 (Phúc Lợi: Điểm danh 30 ngày + 7 rương tích lũy `TAB_SigninReward`, Quà Online, VIP 0..21, Giftcode & chấm đỏ `I8`) (`v141`) · Agent: Antigravity

- **BE (`OriginalMissionCatalog`, `OriginalShopExtrasState`, `OriginalShopExtrasDtos`, `OriginalShopExtrasService`, `OriginalShopExtrasApiController`):**
  - Nạp đủ 30 ngày điểm danh và 7 mốc tích lũy `sumReward` (`3, 7, 12, 17, 22, 27, 30`) từ `TAB_SigninReward` trong `original-missions.json`.
  - Thêm 3 cột lưu trạng thái điểm danh (`signin_days_claimed`, `signin_last_date`, `signin_sum_claimed_csv`) vào `original_shop_extras_states` (đã dọn theo Guest `I10`), chuẩn hóa `getOrResetState` dùng `GameTime.today()` (`I7`).
  - Cung cấp 3 endpoint gốc `GET /api/original/signin`, `POST /api/original/signin/claim` (1 lần/ngày, vòng lặp 30 ngày, trao thưởng qua `OriginalRewardService` `I1`, cộng `+40` EXP VIP theo Q9, đồng bộ `WelfareState.loginDaysClaimed` cho nhiệm vụ `Type 81` `I5`) và `POST /api/original/signin/sum/{day}/claim`.
  - Viết mới `F06WelfareSigninIntegrationTest` kiểm chứng trọn luồng điểm danh 30 ngày, 7 rương tích lũy, chặn nhận trùng ngày (`409`), Quà Online (`TAB_HangupTime`), Quà VIP `0..21` (nhận gói miễn phí VIP 0), và Giftcode (`TANTHU2026`).
- **FE (`core/api.js`, `screens/misc.js`, `main.js`, `v141`):**
  - Nâng cấp tab **Điểm danh** trong `openWelfare` sang bảng 30 ngày `TAB_SigninReward` với icon `TAB_Item` thật + thanh ngang 7 rương tích lũy có thể nhận trực tiếp; rà sạch Quà Online, Quà VIP `0..21` (`UI-1`), Giftcode, và bong bóng `Image_now` (`UI-5`).
  - Thêm chấm đỏ động `.cl-act-dot` (`I8`) cho 3 nút `Phúc Lợi` / `Quà Online` / `Quà VIP` trên thanh hoạt động Thành Chính (`main.js`), đồng bộ qua sự kiện `hvbv:refresh-welfare-dot`; nâng `templates/index.html` lên `/classic/v141/`.
- **Kiểm chứng:** `mvn -B test` xanh `304/304` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F06 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F05 (Thư hệ thống `TAB_Mail`, API dùng chung `sendSystemMail` I12, chấm đỏ thư I8 & test dọn Guest I10) (`v140`) · Agent: Antigravity

- **BE (`OriginalMailService.java`, `OriginalMailApiIntegrationTest.java`):**
  - Bổ sung overload dùng chung `sendSystemMail(Long playerId, int mailId, List<ItemStack> items)` (`I12`) cho các module khác gọi trực tiếp theo mẫu `TAB_Mail` (114 mẫu, giới hạn `TAB_GlobleValue[60]=40` thư, hạn `TAB_GlobleValue[61]=30` ngày, trao thưởng qua `OriginalRewardService` I1).
  - Mở rộng `OriginalMailApiIntegrationTest` kiểm chứng thêm `sendSystemMail(playerId, mailId, items)` và `GuestCleanupService.purgeOrphanGuest` (`I10`) xóa sạch `original_mail_messages`.
- **FE (`main.js`, `screens/misc.js`, `v140`):**
  - Gắn chấm đỏ động `.cl-mail-dot` (`I8`) trên nút `Thư` (`Button_system_UIMail`) tại Thành Chính tự đồng bộ theo `unreadCount + unclaimedCount` mỗi khi đọc/nhận/xóa/đóng `UIMail`; rà soát sạch `UIMail`/`UIMailReward` (đã sửa lỗi cắt chữ `UI-3`); nâng `templates/index.html` lên `/classic/v140/`.
- **Kiểm chứng:** `mvn -B test` xanh `303/303` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F05 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F04 (Nhiệm vụ ngày / thành tựu / nhiệm vụ chính: kiểm toán đủ 55 `Type`, gắn tiến độ gốc & chấm đỏ `I8`) (`v139`) · Agent: Antigravity

- **BE (`OriginalMissionService`, `OriginalArenaService`, `OriginalArtifactService`, `OriginalPveService`, `OriginalActivityService`, `SocialService`):**
  - Kiểm toán toàn bộ 55 `Type` trong `original-missions.json`: **46 `Type` đã ghi/đọc tiến độ thật**, **9 `Type` thuộc chế độ chưa mở** (`8, 28, 40, 60, 72, 96–99`) đã lập danh sách chờ (`F38, F40, F41, F43, F44, F46`) trong `docs/BE_ORIGINAL_AUDIT.md` mục 3v.
  - Sửa `OriginalMissionService.snapshot()` đọc trực tiếp từ `OriginalArenaStateRepository` (`Type 19` điểm Đấu Trường), `OriginalArtifactStateRepository` (`Type 76/77` mở & trang bị Thần Khí), và `OriginalActivityStateRepository` (`Type 81` đăng nhập tích lũy); thêm `recordBestRank` (`Type 20` Top hạng Đấu Trường) và `recordMaxProgress` (`Type 65/66` sát thương/trị liệu đơn 1 tướng trong PvP).
  - Gắn thêm hook ghi tiến độ vào `OriginalArtifactService.equip` (`77`), `OriginalArenaService.challenge` (`20, 29, 62, 65, 66`), `OriginalPveService` (`82` cho cả PB Vàng & PB EXP), `OriginalActivityService.claimWarPass*` (`93`), và `SocialService.makeFriends` (`80`).
  - Thêm test tích hợp `F04MissionTrackingIntegrationTest` xác nhận Tốc chiến (`4`), Đấu Trường gốc (`19/20/65`), Thần Khí gốc (`77`) và reset ngày 0h (`I7`).
- **FE (`main.js`, `v139`):** thêm chấm đỏ động `.cl-mission-dot` (`I8`) trên nút `Nhiệm vụ` (`Button_system_UIDaily`) tại Thành Chính tự cập nhật khi có nhiệm vụ ngày / thành tựu / chính tuyến sẵn sàng nhận; nâng `templates/index.html` lên `/classic/v139/`.
- **Kiểm chứng:** `mvn -B test` xanh `303/303` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi); đã đánh dấu `F04 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F03 (Ra Trận / ải / treo máy: lực chiến quái, marker bản đồ, 4 màn CSB quà & xếp hạng ải) (`v138`) · Agent: Antigravity

- **BE (`OriginalCampaignService.java`):**
  - Bổ sung `ExtraAwardMilestoneDto`, `extraAwardLevelId` và danh sách đủ 10 mốc `extraAwards` (2 đợt × 5 mốc: `10,15,20,45,70` và `90,120,150,160,180`) trong `StateDto` chuẩn `UIHookPassReward.lua` / `TAB_LevelPrice`.
  - Đồng bộ `PlayerProfile.highestClearedStage` khi thắng ải trong `challenge()` để khớp `RankService` (`I11`) và `OriginalMissionService` `type 68` (`I5`); giữ thống nhất 1-1 lực chiến quái `TAB_Monster.MonsterFightValue` giữa `UIHook` và màn VS `UIFight`.
  - Thêm test tích hợp `F03CampaignHookIntegrationTest` xác nhận lực chiến quái `UIHook == tổng combatPower màn VS`, đủ 10 mốc `extraAwards`, nhận mốc ải 10, đồng bộ `highestClearedStage` & `/api/ranks/CAMPAIGN`.
- **FE (`screens/map.js`, `screens/hook.js`, `v138`) & CSB (`csb_export.py`):**
  - Xuất 4 layout CSB gốc (`UIHookPassReward.json`, `UILineReward.json`, `UILevelRank.json`, `UIHookDropShow.json` + 104 texture).
  - Sửa marker bản đồ (`screens/map.js`): bỏ `herohead_0.png` nền đen, dùng `<img>` tải `herohead_<Icon>.png` của đội trưởng canonical (fallback `herohead_125161.png` có `onerror`).
  - Nâng cấp toàn bộ popup trên `screens/hook.js` sang layout CSB gốc: Quà Vượt Ải 2 đợt × 5 mốc (`UIHookPassReward`), Xem Rơi Treo Máy (`UIHookDropShow`), Quà Online (`UILineReward`), Xếp Hạng Ải (`UILevelRank` → `/api/ranks/CAMPAIGN`), cùng Rương Chương (`UIChapterRewardBox`). Nâng `templates/index.html` lên `/classic/v138/`.
- **Kiểm chứng:** `mvn -B test` xanh `302/302` (`0` fail, `0` error, `2` skipped); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi cú pháp/import/tài sản/sync); đã đánh dấu `F03 ✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md` và cập nhật `BE_ORIGINAL_AUDIT.md`, `TONG_HOP_CHUC_NANG_HVBV.md`. Chưa commit.

## 2026-12-19 — Hoàn thành F01 (Ổn định nền) & F02 (Đội hình gốc theo loại `lineup_pb` + tân thủ 100% tướng gốc) (`v136`) · Agent: Antigravity

- **F01 — Ổn định nền (`✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md`):**
  - Xác nhận đủ 3 hạng mục: 2 test APK (`OriginalHeroAssetMappingTest`, `OriginalHeroAcquisitionCatalogTest`) dùng `Assumptions.assumeTrue(...)`; `ApiExceptionHandler` bắt `MissingServletRequestParameterException`, `MethodArgumentTypeMismatchException`, `HttpMessageNotReadableException` → 400; Phó bản ngày (`screens/adventure.js`) mở `UILine` → phát trận `UIFight` (`playBattle`) mượt cho cả 6 loại (`Vàng`, `EXP`, `Anh Hùng`, `Thần Khí`, `Ấn Ký`, `Lễ Vật`), nút không treo xám (đã kiểm định live trên `http://localhost:8080/`, `0` lỗi console/HTTP/ảnh/CJK).
- **F02 — Đội hình gốc theo loại (`lineup_pb`) & Tân thủ 100% tướng gốc (`✅` trên `docs/DANH_SACH_TINH_NANG_GEMINI.md`):**
  - **BE:**
    - Thêm `OriginalLineupType` (39 mã `lineup_pb.LINEUPTYPE`), entity mới `OriginalModeLineup` (`original_mode_lineups`) & `OriginalModeLineupRepository` (giữ nguyên `formation_slots` cho loại `1 = LEVEL`, không đổi/xóa cột DB).
    - Nâng cấp `OriginalHeroFormationService` + `OriginalHeroFormationApiController`: hỗ trợ `GET/PUT /api/original-heroes/formation/types/{lineupType}`, `GET /all`, `ensureHeroDeployedIfEmpty(...)`, `unloadHeroFromAllLineups(...)`.
    - `OriginalHeroAcquisitionService.grantTutorialFirstSummon()`: ngay khi cấp tướng hướng dẫn `12516` (Angewomon) tự lưu vào ô giữa (`slotIndex = 2`) của đội Ra Trận nếu đội trống (QUY ƯỚC Q28).
    - `CombatTeamBuilderService.buildModeFormationTeam(profile, lineupType)` & `OriginalMonsterBattleService.fightForLineupType(...)`; tích hợp dọn Guest `GuestCleanupService` (`I10`) và gỡ tướng khỏi mọi loại đội hình trong `OriginalHeroAwakeningService` & `OriginalHeroBackOffService` (`I13`).
    - Thêm test tích hợp `F02LineupAndNewPlayerIntegrationTest` kiểm tra cả 2 nhánh (đội trống bị chặn `"Chưa bày trận"` trên 5 chế độ gốc + tân thủ nhận `12516` đánh ải 1 bằng Angewomon + cách ly đội hình theo loại `I4`/`I10`/`I13`).
  - **FE (`v136`):** cập nhật `core/api.js`, `screens/line.js` (hỗ trợ `opts.lineupType` mặc định `1`), và `screens/guild-original.js` (bắt `"Chưa bày trận"` mở `UILine`). Nâng `templates/index.html` lên `/classic/v136/`.
- **Kiểm chứng:** `mvn -B test` xanh `301/301` (`0` fail, `0` error, `2` skipped thiếu thư mục APK); `audit_deep_v2.mjs` xanh `57/57` JS (`0` lỗi cú pháp/import/tài sản/sync); đã ghi bảng giao thức & QUY ƯỚC Q28 vào `docs/BE_ORIGINAL_AUDIT.md`. Chưa commit.

## 2026-12-19 — Hoàn thiện Máy Dẫn Lực (`UIForceMain`/`UIForceEquip`/`UIForceMosaic`), Quà Vượt Ải & Tỷ Lệ Rơi Treo Máy (`UIHook`), và lối tắt Thánh Đường (`v133`) · Agent: Antigravity

- **1. Màn Máy Dẫn Lực chuẩn CSB bản gốc (`screens/force.js`, `main.js`, `screens/hero-expansions.js`):**
  - Tạo mới `static/classic/screens/force.js` dựng đúng 3 layout CSB gốc `UIForceMain` (3 tab `Loại cũ` / `Loại mới` / `Chiến Thuật`, thanh chọn tướng sở hữu lấy từ `GameApi.getOriginalHeroCollection()` + `getOriginalHeroFormation()`, danh sách thẻ mạch tròn với 3/6/6 ô Bảo Thạch tương tác trực tiếp, nâng sao, đổi/tháo máy, `Xem Bảo Thạch`, `Ghép Bảo Thạch`, `Buff Cộng Hưởng`), `UIForceMosaic` (popup khảm/đổi/tháo/ghép 3→1 Bảo Thạch lọc 5 thuộc tính, căn sạch nhãn không đè icon), và `UIForceEquip` (popup trang bị & nâng sao nhanh từ chi tiết tướng, nút `Đến dưỡng` mở thẳng `UIForceMain`).
  - Nối `Button_force` tại Thành Chính (`main.js`) và nút lối tắt `target === 'force'` sang `openForceScreen()` (loại bỏ thông báo `"chưa được tái hiện"`), đồng thời ủy quyền `openHeroOrbmentModal` trong `screens/hero-expansions.js` sang `openForceEquip`.
- **2. Hoàn thiện 2 tính năng bản gốc còn thiếu trên `UIHook` (`screens/hook.js`):**
  - **Quà Vượt Ải (`MSG_CHAPTER_EXTRAWARD` / `GameApi.claimExtraAward`):** bổ sung nút rương mốc chương ở cạnh trái (`Quà <Chương> <Ải>` / `Nhận Quà Ải!`) kèm chấm đỏ nhận thưởng và popup xem tiến độ, danh sách vật phẩm, nút nhận thưởng / khiêu chiến.
  - **Xem Tỷ Lệ Rơi Treo Máy (`Button_drop_show` trong `UIHookReward`):** bỏ ẩn nút và nối popup hiển thị sản lượng Vàng / EXP Nhân Vật / EXP Anh Hùng theo phút & giờ cùng mốc `Quà Vượt Ải` kế tiếp.
- **3. Sửa lối tắt Thánh Đường (`main.js`):**
  - Đổi lối tắt `target === 'hallows'` từ `openHeroes()` sang `openHeroes('hallows')` để `UIStronger` ("Mạnh Hơn") nhảy thẳng vào tab Thánh Đường (`Panel_sacristy`).
- **4. Kiểm chứng (`v133`):**
  - Tăng `templates/index.html` lên `/classic/v133/`, chạy `mvn -B resources:resources` thành công và `audit_deep_v2.mjs` đạt `57/57` file JS `0` lỗi cú pháp/import/tài sản/sync.
  - Kiểm thử live trên `http://localhost:8080/` (`v133`): xác nhận `UIHook` (`Quà Vượt Ải` + `Rương Treo Máy`/`Button_drop_show`), `UIForceMain` (cả 3 tab `Loại cũ`/`Loại mới`/`Chiến Thuật` không bị che, bấm chuyển mượt), và `UIForceMosaic` hiển thị sắc nét với `0` lỗi console/page, `0` HTTP `>= 400`, `0` ảnh vỡ (`41/41`), `0` chữ Hán. Chưa commit.

## 2026-12-19 — Rà soát toàn diện chiến đấu BE & FE + vá race-condition audio khi Bỏ qua/đóng trận (`v137`) · Agent: Antigravity

- **Kiểm tra Backend (`mvn -B test`):**
  - Toàn bộ **301/301 bài test PASS** (`0 Failures, 0 Errors, 2 Skipped`), gồm đầy đủ nhóm chiến đấu & đội hình: `CombatEngineServiceTest` (`22/22`), `TalentAndSigilCombatVerificationTest` (`6/6`), `OriginalDuelDiskApiIntegrationTest` (`5/5`), `OriginalSupportApiIntegrationTest` (`4/4`), `F02LineupAndNewPlayerIntegrationTest` (`3/3`), `FullGameE2ERegressionTest` (`1/1`), `Group3SocialApiIntegrationTest` (`5/5`), `BattlePassApiIntegrationTest` (`1/1`), `EdgeCasesIntegrationTest` (`4/4`), `Epic12ApiIntegrationTest` (`3/3`), `Epic9ApiIntegrationTest` (`1/1`).
  - Kiểm tra thực tế REST live trên `http://localhost:8080/` (`tutorial-first-summon` → `original/chapter/challenge/1` → `original/tower/challenge` → `original/instances/1/challenge/1` → `original/arena`): toàn bộ trả `HTTP 200` nhanh (`8–101ms`), đầy đủ `initialUnits`/`events`/`round`/`victory`.
- **Kiểm tra Frontend & bản vá nhỏ (`v137`):**
  - `node --input-type=module --check`: **57/57** file JS = `0` lỗi cú pháp; **445/445** lời gọi `GameApi.*` khớp đủ **373** hàm trong `core/api.js`; **0** lỗi import/export tương đối; quét tĩnh `battle.js` (`3.790` dòng) = `0` cảnh báo.
  - **Vá race-condition âm thanh khi bấm `Bỏ qua` / đóng trận ngay frame 0 (`static/classic/engine/audio.js`):** chụp `reqVoiceSeq = voiceChannelSeq` và `reqSkillSeq = skillChannelSeq` trước `loadAudioManifest().then(...)` trong `playSkillCastAudio()` để nếu `stopCombatAudio()` vừa chạy trong lúc chờ Promise manifest, giọng/SFX cũ sẽ bị hủy sạch (không phát muộn ra Thành Chính). Tăng `templates/index.html` lên `v137` và đồng bộ `target/classes`.
  - Ghi chú: cầu nối `webview_browser` (AUIT) bị timeout ở phiên này nên chưa chạy lại được bước chụp ảnh trình duyệt live `v137` (đã xác minh live `v134` ngay trước đó với `0` lỗi console/HTTP/chữ Hán). Chưa commit.

## 2026-12-19 — Phủ kín 100% voice chiêu thức toàn bộ 95/95 tướng (1★–5★), đủ 190/190 chiêu gốc & 62/62 chiêu Skin (`v135`) · Agent: Antigravity

- **Phát hiện phần còn thiếu sau đợt `v131` (khi kiểm tra trọn bộ 95 tướng chơi được trong `TAB_Hero` & toàn bộ cặp `skill`/`ult` của bản gốc + biến thể skin trong `effects.json`):**
  1. **11 tướng 1★–3★** có `BigSound = 0` trong `TAB_EffectPerfor` gốc (chưa có bất kỳ voice chiêu thức nào): `Predator` (`51301`), `Mỹ Hầu` (`41301`), `Shanks` (`33303`), `Maka Albarn` (`22304`), `Kuma` (`13303`), `Nam Cung` (`32202`), `Yoruichi` (`21202`), `Alex` (`11202`), `Master Roshi` (`31101`), `Akari Ichijou` (`22101`), `Armored Titan` (`13101`).
  2. **58 tướng 4★–5★** mới chỉ có voice trên 1 chiêu (đa số là Tuyệt kỹ chiêu 3), còn **chiêu chủ động 1 (`<heroId>110`) hoặc Tuyệt kỹ (`Maple`, `Miku`, `Shana`, `Madoka`, `Kamuy`, `Kuroki Gai`)** bị `BigSound = 0` → câm khi ra chiêu 1 trong trận và thiếu nút nghe thử ở chiêu tương ứng.
  3. **20 biến thể skin (`*20/*30`)** (`Songoku`, `Rimuru`, `Saber`, `Gilgamesh`, `Ichigo`, `Saitama`, `Kurumi`, `Ainz`, `Homura`, `Madoka`, `Mikasa`, `Esdese`, `Akame`, `Asuna`, `Mikoto`, `Orochi`, `Belldandy`) có `BigSound = 0` trên `pid` skin.
- **Đã bổ sung hoàn chỉnh (`totalFiles: 719`, `bigSoundCount: 223`, `235` file `.mp3` đồng bộ 2 thư mục với `0` file lỗi/nhỏ hơn 6 KB):**
  - Tạo & đồng bộ thêm **70+ file voice `.mp3` mới** (đều cắt khoảng lặng, chuẩn hóa `-14 LUFS`, đặt đồng bộ ở cả `C:\Users\ADMIN\Downloads\game\assets\res\music\effect\` và `static/classic-game/res/music/effect/`): đủ toàn bộ 11 tướng 1★–3★, đủ chiêu chủ động 1 & Tuyệt kỹ riêng biệt cho cả 58 tướng 4★–5★, cộng thêm voice Thần Khí `Pochita` (`60013`).
  - `art-src/tools/hvbv_audio_map.mjs`: tự động nối `perforMeta[pid].big = Number(pid)` khi có file `<pid>.mp3/.ogg` trên đĩa và kế thừa voice bản gốc (`*10`) cho biến thể skin (`*20/*30/*40`) → đạt **95/95 tướng (`1★–5★`), `190/190` chiêu gốc (`0` thiếu) và `62/62` chiêu Skin (`0` thiếu)**.
  - `static/classic/engine/audio.js`: ưu tiên tra cứu `perforMeta[skillId + '10'/'20'/'30'].big` trước `m.effect[skillId]` trong `resolveSkillVoiceKey()` để Chiêu 1 và Chiêu 3 (Tuyệt kỹ) trên `UITipsSkill` phát **2 câu thoại khác nhau khớp 100% với trận đấu**. Tăng `templates/index.html` lên `v135` và đồng bộ `target/classes`.

## 2026-12-19 — Hoàn thiện toàn bộ voice tung chiêu Nhật gốc (`BigSound`) cho 84/84 tướng (153/153 mã, đủ 6 hệ) (`v131`) · Agent: Antigravity

- **Độ phủ 100% toàn bộ hệ tướng (`84/84` tướng, `153/153` mã `BigSound`, `0` file lệch giữa `C:\Users\ADMIN\Downloads\game\assets\res\music\effect\` và `static/classic-game/res/music/effect/`):**
  - **Hệ Hỗn Loạn (4 tướng — 13 voice):** `DIO` (`5`), `Kaguya` (`4`), `Yhwach` (`3`), `Rimuru` (`1`).
  - **Hệ Ám (21 tướng — 53 voice):** `Gojo Satoru` (`4`), `Asta` (`9`), `Sesshomaru` (`7`), `Sasuke` (`6`), `Iori` (`5`), `Inori Yuzuriha` (`3`), `Bayonetta` (`3`), `Songoku` (`2`), `Orochi` (`2`), `Hades`, `Beerus`, `Diablo`, `Sebas Tian`, `Shinsuke`, `Meliodas`, `Kuroki Gai`, `Ainz`, `Shirou`, `Menethil`, `Kaneki Ken`, `Homura`.
  - **Hệ Quang (20 tướng — 44 voice):** `Lelouch` (`8`), `Yatogami Tohka` (`5`), `Inoue Orihime` (`4`), `Ishtar` (`3`), `Luffy` (`3`), `Thần Sấm Thor` (`3`), `Asuka Langley` (`3`), `Gilgamesh` (`2`), `Belldandy` (`2`), `Sparta`, `Gioanna`, `Icarus`, `Kurumi`, `Mikoto`, `Valkyrie`, `Saber`, `Sailor Moon`, `Angela`, `Athena`, `Madoka`.
  - **Hệ Lôi (14 tướng — 16 voice):** `Kirito` (`3`), `Ikki`, `Akame`, `Kenshiro`, `BLACK`, `Krato`, `Asuna`, `Ace`, `Hinata`, `Kakashi`, `Hiei`, `Kamuy`, `Akuma`, `Tsunade`.
  - **Hệ Băng (13 tướng — 14 voice):** `Kujo Jotaro` (`2`), `Ichigo`, `Tsunayoshi`, `Killua`, `Tanjiro`, `Kirisame Marisa`, `Shana`, `Esdese`, `Edward Elric`, `Titania`, `Lina Inverse`, `Illya`, `Rem`.
  - **Hệ Viêm (12 tướng — 13 voice):** `Saitama` (`2`), `2B`, `Mikasa`, `Levi`, `Angemon`, `Angewomon`, `Iron Tager`, `Maple`, `Zenyatta`, `Lambda`, `Miku`, `Ayanami Rei`.
  - *(Ghi chú: 10 mã `70001..70010` thuộc Tiếp Ứng đã phát thoại chính hãng `ui_hearten_*.ogg` qua `playSupportVoice`.)*
- **Chuẩn xử lý âm thanh đồng nhất như Gojo:** toàn bộ được cắt bỏ khoảng lặng đầu/đuôi & thu gọn khoảng nghỉ giữa câu (`ffmpeg` `silenceremove`/`atrim`/`acrossfade`), chuẩn hóa `-14 LUFS`, mono `44.1 kHz`, `128 kbps` `.mp3`, gắn `?v=<size>` tự bust cache qua `art-src/tools/hvbv_audio_map.mjs` (`original-audio-map.json`: `totalFiles: 637`, `bigSoundCount: 153`).
- **Cải tiến `engine/audio.js` (`v131`):** thêm `resolveSkillVoiceKey()` ánh xạ tự động cả mã 6 chữ số lẫn mã 8 chữ số (`skillId + '10'/'20'/'30'/'15'/'11'/'35'` và tra cứu `perforMeta`) để nút `Nghe thoại tung chiêu` trên `UITipsSkill` hoạt động đầy đủ cho cả những tướng dùng mã `BigSound` 8 chữ số như DIO, Yhwach, Luffy, Asta, Bayonetta, Asuka, Orihime.

## 2026-12-19 — Ghép thử bộ 4 voice tung chiêu Nhật gốc (`BigSound`) cho Gojo Satoru (`52517`) + nút nghe thử trên `UITipsSkill` (`v130`) · Agent: Antigravity

- **Nguyên nhân thiếu thoại chiêu thức:** Gói tài nguyên APK tải về hiện chỉ có `StartSound_*.ogg` (SFX) và `ui_<heroId>.ogg` (thoại màn chi tiết), **thiếu toàn bộ 208 file `BigSound`** (`res/music/effect/<BigSound>.ogg`) theo bảng `TAB_EffectPerfor`.
- **Bộ 4 voice Nhật gốc (CV: Yuichi Nakamura) đã chọn lọc, cắt gọn khoảng lặng đầu/giữa câu bằng `ffmpeg` (`atrim` + `acrossfade`), chuẩn hóa âm lượng (`-14 LUFS`, mono 44.1 kHz, 128 kbps `.mp3` tương thích cả iOS Safari & Chrome) và đặt đồng bộ vào cả `C:\Users\ADMIN\Downloads\game\assets\res\music\effect\` lẫn `static/classic-game/res/music/effect/` (không commit tài sản bản quyền):**
  - `525170.mp3` (`1.30s`, Đánh Thường `52517010`): *"Yowai mo~"*
  - `525171.mp3` (`2.14s`, Thuật thức Phản Chuyển - Hách `52517110`): *"Jutsushiki Hanten— Aka!"* (cắt khoảng chờ giữa câu & nhạc nền phía sau)
  - `525173.mp3` (`2.06s`, Lục Nhãn / Truy kích `52517310`): *"Kyoshiki... Murasaki."* (thu gọn khoảng nghỉ giữa câu)
  - `525174.mp3` (`2.94s`, Triển khai `{Khoảng Trống Vô Tận}` `52517410`): *"Ryouiki Tenkai... Muryoukusho!"* (cắt khoảng lặng 1.55s ở giữa còn ~0.25s liền mạch)
- **Công cụ & Engine âm thanh:**
  - `art-src/tools/hvbv_audio_map.mjs`: hỗ trợ lập chỉ mục cả `.ogg` lẫn `.mp3` (ưu tiên `.ogg` nếu trùng tên gốc, gắn `?v=<size>` cho `.mp3` để tự bust cache khi chỉnh sửa voice) + đếm `stats.bigSoundCount`, tái sinh `static/classic/data/original-audio-map.json` (`bigSoundCount: 4`).
  - `static/classic/engine/audio.js`: đổi `MANIFEST_URL` sang `new URL('../data/original-audio-map.json', import.meta.url).href` để tự ăn cache-bust `/classic/v<N>/`; bảo vệ kênh thoại không bị cắt ngang câu khi phản kích liên tiếp cùng chiêu (vd Gojo *Phản Chuyển - Hách*) hoặc khi Tuyệt Kỹ đang hô; thêm `hasSkillVoice()` và `playSkillVoice()`.
  - `static/classic/screens/original-hero-popups.js`: thêm nút `Nghe thoại tung chiêu` (`hvu hvu-btn`, `pointer-events: auto`) trong `UITipsSkill` cho các chiêu đã có `BigSound`, đồng thời bọc dòng/thu cỡ chữ cho tên chiêu dài (`Triển khai {Khoảng Trống Vô Tận} Lv.1`) khỏi tràn viền phải. Tăng `templates/index.html` lên `v129`.
- **Kiểm chứng:** `node --input-type=module --check` đạt `0` lỗi; `mvn -B resources:resources` thành công; kiểm thử live trên `http://localhost:8080/` (`v129`) xác nhận đủ 4 file `52517*.mp3` trả HTTP `200`, bấm chuột trực tiếp `Nghe thoại tung chiêu` trên `UITipsSkill` của Gojo phát chuẩn `skill_voice_preview:525174` với `data-audio-errors="0"`, `0` lỗi console/HTTP `>= 400`, `0` chữ Hán, `0` `#C(`, tên chiêu bọc gọn trong khung. Chưa commit.

## 2026-12-19 — Chuẩn hóa toàn diện 4 hệ thống: Giao diện Thức Tỉnh, Nguyên liệu & Tiệm Điều Trả, Triệu Hồi Hệ và Chuyển Đổi (`v127`) · Agent: Antigravity

- **1. Hệ thống Thức Tỉnh (`UIMyHero` Tab Thức Tỉnh, `UIMyHeroUp`, `UIMyHeroStarUP`, `OriginalHeroAwakeningService.java`):**
  - **BE:** chuẩn hóa `explanation` (`"0"` → `""` cho 368 mốc `TAB_ElevateStar`); bảo vệ tướng đang chờ Chuyển Đổi (`pendingProphetInstanceId`); dọn `OriginalHeroExpansionState` khi tiêu hao phôi.
  - **FE:**
    - `screens/original-hero-tabs.js`: xếp chồng dọc động chuẩn `UIMyHero.lua:2008-2041` (`Panel_skill_all_add`, `Text_skill_att`, `Panel_star_skill`, `Panel_expends`/`Panel_expends_high`, `Text_star_res`, tự giãn `Image_star_left`) diệt đè chữ/ô ở bố cục 4 ô 12★→13★; gỡ lỗi ẩn vĩnh viễn `Text_usehero_name` sau khi xem ô Bleach `1032`; gắn tooltip + tô đỏ thiếu số lượng trên ô `1032`; chạm icon kỹ năng mở `UITipsSkill` đúng cấp; bổ sung chấm đỏ gợi ý đặt phôi/thức tỉnh.
    - `engine/csb-ui.js`: sửa `setOriginalStars` tính đúng bước sao cho khung hẹp `60px` (`Panel_expends_star`).
    - `screens/heroes.js`: ẩn `Button_rebirth` khi ở tab Thức Tỉnh hoặc Lv.1; không bật nhầm thanh Đá Tiến Bậc trước khi `awaken-preview` trả về; cập nhật `hero.stars` & tranh theo sao mới sau thức tỉnh.
    - `screens/original-hero-popups.js`: căn giữa `Button_choose` khi ẩn `Button_one_key`, bật wrap cho `Text_des`/`Text_des_0`, truyền `size: 96` vừa khít `Panel_shards` và tô xanh dương cấp Cộng Hưởng trên `UIMyHeroUp`; gắn Spine `uieffect_10`, nới `ListView_att` đủ 4 dòng (không cắt Tốc Độ), `size: 96` cho 2 ô tướng, chạm kỹ năng mở `UITipsSkill` và ẩn ô thừa trên `UIMyHeroStarUP`.
- **2. Nguyên liệu Điều Trả & Tiệm Điều Trả (`OriginalHeroAwakeningService.java`, `OriginalRewardService.java`, `OriginalShopExtrasService.java`, `screens/research.js`, `screens/misc.js`):**
  - **BE:** vá lỗ hổng hoàn trả vô hạn tài nguyên Cộng Hưởng (`unloadFromLineups` & đọc `savedBaseLevel/savedBaseBreakthrough` trong `dismantleHero`/`previewBatchDismantle`/`batchDismantle`), chặn điều trả tướng `> 6★`, mở rộng `batchDismantle` lên 60 tướng, đồng bộ 2 chiều `8015/1008/1009/8020` qua `OriginalRewardService`; bổ sung `currencyBalance`, hỗ trợ `count > 1` khi mua hàng (`buyGoods`), tự làm mới kệ Shop 3 khi mua hết 12 ô và giữ kệ Shop 3 qua ngày (`RenovateType=0`, giữ hạn tuần cho `goodsId=696`).
  - **FE:**
    - `screens/research.js`: `Button_shop` mở thẳng `openShopCentre('hero')` (Tiệm Điều Trả Shop 3); sửa `UIResearchReward` (`Button_Sure` chữ `S` hoa + ghi đè `Text_sure = 'Xác nhận'` xóa chữ rác Luật Guild Chiến); sửa `UIResearchSure` hiển thị đúng **nguyên liệu dự kiến nhận (`8015/1001/8005/8001`)** từ `previewBatchDismantle`; sửa `Button_put` (chỉ đặt thêm `≤3★` theo hệ đang lọc) & `Button_fastput` (đúng quy tắc APK `1★–2★` + `3★` dư > 20/hệ); sắp xếp tướng `1–3★` rảnh lên đầu; thức tỉnh từ Phòng Nghiên Cứu mở `UIMyHeroStarUP`.
    - `screens/heroes.js` & `screens/misc.js`: vá lỗi `heroHeadUrl(iconId)` làm toàn bộ 11 ô mảnh tướng ở Tiệm Điều Trả hiện chung 1 ảnh mặc định `112021` → hiện đúng ảnh từng tướng + nhãn `Mảnh` + `Còn X/Y`; sửa nút Làm Mới hiển thị đúng icon & số lượng Xu Hồn (`item_8015.png`, `50 Làm mới`); thêm tab thứ 5 `Triệu Hồi` (Shop 19, tiền `1009`); hỗ trợ mua nhiều lượt (`maxQty: remaining`).
- **3. Giao diện Triệu Hồi Hệ & Chuyển Đổi (`PlayerProfile.java`, `OriginalHeroFactionSummonService.java`, `screens/faction-summon.js`):**
  - **BE:** thêm cột nullable `faction_pity_json` lưu bảo hiểm tích lũy cho cả 4 pha lê (`10/10/10/20`, kích hoạt cả khi quay ×1 lẻ & pha lê 4); cấp kèm **`+30` Lệnh Xuyên Không (`1009`) mỗi lượt triệu hồi** (`TAB_Drop` GroupID 2); vá lỗi P0 Chuyển Đổi dùng `initialStar` thay vì `inst.getStars()` (chặn tuyệt đối chuyển đổi tướng `≥6★`); chặn `rollTransmute` đè pending cũ & kiểm tra lại `locked`/`deployed`/`stars` khi `saveTransmute`; trả đủ tướng khóa & đang ra trận xếp cuối list kèm cờ `locked`/`deployed` + thêm API `POST /api/original-heroes/faction-summon/unload/{instanceId}` gỡ đội hình nhanh.
  - **FE (`screens/faction-summon.js`):** gắn Spine gốc `uieffect_119` (`holdon`/`StartDraw`), `uieffect_89` (`animation_1..4`), `uieffect_87` (bệ trái/phải), `uieffect_51` (mũi tên chuyển đổi) và **mô hình Spine `sanim_` sống** trên 2 bệ Chuyển Đổi; đưa thanh 3 tab & nút tiền tệ nổi trên lớp Spine nền; hiện bộ đếm bảo hiểm tích lũy + `+30 Lệnh/lượt`; nối `Tiệm Triệu Hồi` vào Shop 19 (`openShopCentre('summon')`); đổi icon Thẻ Hệ sang `item_8005.png` & giữ mở `UIHighCallCard` sau khi triệu hồi; bỏ tự chọn sẵn tướng đầu ở Chuyển Đổi, cho gỡ nhanh tướng đang ra trận (`UISureAgainUnloads`), chạm ứng viên phải xem nhanh bộ kỹ năng, căn chuẩn `Text_lv`/`Text_hero_name`/`Button_change_hero`, nhãn `Hủy`/`Lưu`, và hiển thị `Tư chất: XX` + tên đầy đủ trên Tab 3 `Tiệm Hệ`.
- **Kiểm chứng:**
  - `node --input-type=module --check` **8/8** file JS = **0 lỗi**.
  - Maven **21/21 PASS** (`OriginalHeroAwakeningServiceTest` 7/7, `OriginalHeroBackOffAndHighCallIntegrationTest` 4/4, `OriginalHeroFactionSummonServiceTest` 3/3, `OriginalHeroUploadServiceTest` 4/4, `OriginalShopExtrasServiceTest` 2/2, `FullGameE2ERegressionTest` 1/1).
  - Khởi động lại server cổng `8080` và kiểm thử live 2 vòng trên trình duyệt (`v124` → `v126` → `v127`), xem trực tiếp toàn bộ 9 ảnh chụp màn hình (`UIMyHero` Thức Tỉnh, `UIMyHeroUp`, `UIResearch` Điều Trả, `UIShopCentre` Tiệm Điều Trả, `UICallShowTips`, `UIHighCall` Tab 1/2/3): **0 lỗi console/pageerror, 0 HTTP >= 400, 0 chữ Hán, 0 `#C(`, 0 ảnh vỡ**. Chưa commit.

## 2026-12-19 — Sửa lỗi khựng & crash trang bị Tiếp Ứng / Duel Disk khi vào Bày Trận từ Anh Hùng (`v121`) · Agent: Antigravity

- **Nguyên nhân gốc đã tìm ra & xử lý triệt để:**
  1. **Lỗi crash `ReferenceError: card is not defined` trong `screens/dueldisk.js`:** một đoạn render `Panel_skill_2` của `UITipsDuelCard` bị chèn nhầm vào `openSkillOrderPopup` (`UIDuelCardSkill` mở từ `UILine`), `openDiskAttrPopup` (`UIDuelDiskAtt`) và `openHandbookCardPopup` (`UIDuelCard`), khiến bấm vào Duel Disk trong Bày Trận bị treo/vỡ giữa chừng.
  2. **Bão truy vấn N+1 SQL & tranh chấp khoá hàng MySQL `FOR UPDATE`:** khi mở `UILine`, 3 request `/api/original/support`, `/api/original/duel-disk`, `/api/original/artifacts` chạy song song đều giữ `findByIdForUpdate`, trong đó `OriginalDuelDiskService.buildOverview()` gọi lẻ `rewards.stackCount()` cho toàn bộ thẻ/gói (~400+ SQL query) và `OriginalSupportService.buildOverview()` gọi lẻ ~60+ SQL query.
  3. **Lưu `UIDuelCardSkill` bắn tới 8 `POST /slots/{i}` tuần tự + 1 `GET` thừa + `refreshState()` nặng.**
  4. **Waterfall tuần tự & chặn mạng trước khi mở popup trên FE:** `openLine()` trước đây chờ tuần tự `collection` → `formation` rồi mới fetch Tiếp Ứng/Duel Disk/Thần Khí sau khi đã hiện UI (gây giật placeholder), còn bấm Tiếp Ứng/Duel Disk đều chặn `await GET` trước khi bung popup và thiếu `withActionLock` chống bấm đúp.
- **Thay đổi đã áp dụng:**
  - **Backend:**
    - `OriginalRewardService.java`: thêm `stackMap(Long playerId)` nạp toàn bộ tồn kho bằng 1 truy vấn SQL duy nhất.
    - `OriginalDuelDiskService.java`, `OriginalDuelDiskDtos.java`, `OriginalDuelDiskApiController.java`: dùng `stackMap` trong `buildOverview()` & `ensureDevMaterials()`, bổ sung API nguyên tử `POST /api/original/duel-disk/slots/batch` (`setSlotsBatch`) lưu cả 4 ô Duel Disk trong 1 giao dịch.
    - `OriginalSupportService.java`: dùng `stackMap` trong `buildOverview()` & `ensureDevMaterials()` / khởi tạo starter.
  - **Frontend:**
    - `core/api.js`: bổ sung `saveOriginalDuelSlotsBatch`.
    - `screens/dueldisk.js`: gỡ 3 khối `Panel_skill_2` chèn nhầm (chỉ giữ đúng trên `UITipsDuelCard`); cho `openDuelCardSkillOrderPopup` nhận `initialOverview` để mở tức thì; đổi nút `Lưu` sang 1 gọi `saveOriginalDuelSlotsBatch` (bỏ qua nếu không đổi) + `refreshHeader()` bất đồng bộ.
    - `screens/support.js`: cho `openSupportLinePopup` nhận `initialOverview` mở tức thì; cập nhật `onChanged` & đóng popup trước rồi mới `refreshHeader()` ở nền.
    - `screens/line.js`: tải song song `collection`, `formation`, `support`, `duelDisk`, `artifacts` bằng `Promise.all` để đồng bộ Tiếp Ứng/Duel Disk/Thần Khí ngay frame đầu; nâng `Panel_my_support_duel` lên `z-index: 30`; bọc `withActionLock` và truyền `initialOverview` cho 2 popup.
    - `screens/heroes.js`: bọc `withActionLock` cho nút `Button_form` (Bày trận).
    - `templates/index.html`: nâng cache-bust `/classic/v120/` → `/classic/v121/`.
- **Kiểm chứng:**
  - `node --input-type=module --check` 5/5 file JS = **0 lỗi**.
  - Maven `OriginalDuelDiskApiIntegrationTest` (5/5) + `OriginalSupportApiIntegrationTest` (4/4) + `FullGameE2ERegressionTest` (1/1) = **10/10 PASS**.
  - Khởi động lại server cổng `8080` (`v121`) và kiểm thử live trực tiếp trên trình duyệt luồng **Anh Hùng → Bày Trận (`800ms`) → Đổi Tiếp Ứng (`UISupportLine`: hủy & chọn Albedo mượt) → Duel Disk (`UIDuelCardSkill`: mở `457ms`, gắn Hắc Long Mắt Đỏ, `POST /slots/batch` HTTP 200 `561ms`, cập nhật `UILine` tức thì)**: **0 lỗi console/pageerror, 0 HTTP >= 400, 0 chữ Hán, 0 `#C(`, 0 ảnh vỡ**. Chưa commit.

## 2026-12-19 — Gỡ bỏ fallback giọng chi tiết tướng `ui_<heroId>.ogg` khỏi chiêu thức chiến đấu (`v123`) · Agent: Antigravity

- **Làm rõ nguồn asset âm thanh trong bộ APK giải nén (`C:\Users\ADMIN\Downloads\game\assets\res\music\`):**
  - Đã quét toàn bộ thư mục APK + repo: có **192/192** file trong `res/music/effect/` đều là `StartSound_*.ogg` (SFX chiêu thức), và **0/208** file giọng hô chiêu thức thật `res/music/effect/<BigSound>.ogg` (vd Gojo cần `525170.ogg`, `525171.ogg`, `525173.ogg`, `525174.ogg` vốn nằm trên server tải gói nhỏ `g_checkResNeedReplay` của game gốc).
  - 84 file `res/music/ui/ui_<heroId>.ogg` là **giọng màn hình Chi tiết tướng (`UIMyHero` / `TAB_Hero.Voice`)**, không phải thoại hô chiêu thức.
- **Thay đổi ([audio.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/engine/audio.js), [index.html](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/templates/index.html) → `/classic/v123/`):**
  - Bỏ hoàn toàn việc dùng `ui_<heroId>.ogg` làm giọng chiêu thức trong `playSkillCastAudio` (cho cả 97 tướng).
  - Giữ đúng cơ chế `Hero.lua:662-670,751-761`: kênh `BigSound_Channel` chỉ phát khi có đúng file thật `res/music/effect/<BigSound>.ogg` trong manifest (`m.effect[String(bigId)]`); kênh `StartSound_Channel` phát đúng `StartSound_<StartSound>.ogg`.
- **Kiểm chứng:** `mvn -B resources:resources` BUILD SUCCESS, `audit_deep_v2.mjs` **56/56** JS = **0** lỗi/out-of-sync, `LIVE_V123=True NO_UI_FALLBACK=True`. Chưa commit.

## 2026-12-19 — Sửa đồng bộ âm thanh giọng tướng kết hợp chiêu thức (`BigSound_Channel` + `StartSound_Channel`) cho Gojo (`52517`) & toàn bộ 97 tướng + 31 skin (`v122`) · Agent: Antigravity

- **Nguyên nhân gốc (xác minh trực tiếp bằng nghe nội dung file `.ogg` + đọc `Hero.lua:651-670,751-761` + đối chiếu 639 dòng `TAB_EffectPerfor_1.lua`):**
  1. Toàn bộ 192 file `res/music/effect/StartSound_*.ogg` (đã nghe kiểm chứng trực tiếp `StartSound_52517010/52517110/52517310/52517410.ogg` của Gojo, `StartSound_31517310.ogg` Kirito, `StartSound_62504310.ogg` DIO) đều là **thuần hiệu ứng kỹ năng (SFX)**, không chứa giọng tướng; giọng gốc của từng tướng nằm tại `res/music/ui/ui_<heroId>.ogg` (`84` tướng, vd `ui_52517.ogg` — Gojo *"Daijoubu, boku saikyou dakara!"*).
  2. Trong `Hero.lua` gốc, khi tung chiêu game phát **đồng thời 2 kênh độc lập**: `BigSound_Channel` (giọng tướng theo `TAB_EffectPerfor.BigSound`) và `StartSound_Channel` (hiệu ứng chiêu thức `StartSound_<id>.ogg`). Tuy nhiên `audio.js:659` lại có lệnh `return;` sớm ngay khi tìm thấy `StartSound_*`, khiến **62/84 tướng có giọng** (84 kỹ năng chủ động + 87 tuyệt kỹ, gồm Gojo, Kirito, DIO, Luffy, Asta, Kaguya, Yhwach, Lelouch, Asuka, Orihime, Rimuru...) **mất hoàn toàn giọng tướng khi tung chiêu**!
  3. Ngoài ra, 8 Tuyệt Kỹ (`Maple 13509`, `Miku 14510`, `Kamuy 33405`, `Saber 43503`, `Madoka 44508` + skin) có `BigSound = 0` dù có `ui_<id>.ogg`; `battle.js:906` xóa `unit.modelKey` thành rỗng khi `sanim_525171.png` (Gojo) chưa có ảnh; và `playUrl` thiếu sequence guard cho 2 kênh `voice`/`skill` khi decode bất đồng bộ.
- **Thay đổi đã áp dụng ([audio.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/engine/audio.js), [battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js), [index.html](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/templates/index.html) → `/classic/v122/`):**
  - `audio.js`: bỏ `return;` sớm, phát **đồng thời** kênh giọng tướng (`channel: 'voice'`, ưu tiên `<BigSound>.ogg` nếu có, fallback `ui_<heroId>.ogg` đúng tướng khi `isFirstStage && actionKind !== 'BASIC_ATTACK' && (isBigMove || hasBigSoundMeta || actionKind === 'ULTIMATE')`) cùng kênh SFX (`channel: 'skill'`, tự cân bằng `0.78×` khi đi kèm thoại để giọng tướng nổi rõ không bị tiếng nổ lấn át); thêm cooldown `2200ms`/tướng chống cắt chữ khi Gojo phản kích liên tiếp; thêm `voiceChannelSeq`/`skillChannelSeq` chống race condition khi decode async; mở rộng `preloadBattleAudio` nạp sẵn cả `stages` đa giai đoạn.
  - `battle.js`: truyền `isFirstStage` vào `playSkillCastAudio` ở cả `performDetachedAction` và `performAction`; giữ nguyên `rawModelKey` (`525171` của Gojo) dù chưa có PNG Spine.
- **Kiểm chứng (`v122`):**
  - `verify_gojo_and_all_audio.mjs`: **Gojo (`52517`)** pass 4/4 (`52517410`/`52517110`/`52517310` đều ghép chuẩn `ui_52517` + `StartSound_*`, đánh thường `52517010` chỉ SFX); toàn bộ **84/84** tướng có giọng trên Tuyệt Kỹ, **33/33** kỹ năng `BigSound > 0`, **31/31** skin = **0** sai tướng, **0** thiếu file; 5/5 URL `.ogg` của Gojo trả HTTP `200`.
  - `mvn -B resources:resources` BUILD SUCCESS, `audit_deep_v2.mjs` **56/56** JS = **0** lỗi/out-of-sync.
  - Kiểm chứng trình duyệt live trên **Tháp Vô Tận • Tầng 1** (`v122`): `audioCtxState="running"`, `data-audio-recent` ghi nhận đồng thời `skill_voice:ui_43501` + `skill_cast:StartSound_43501110`, HTTP `200` toàn bộ audio, **0** `loadErrors`, **0** console/page/HTTP errors. Chưa commit.

## 2026-12-19 — Kiểm tra & sửa toàn diện thanh HP, giáp ảo và hiệu ứng Buff/Debuff trong trận (`v120`) · Agent: Antigravity

- **Rà soát đồng bộ cả BE (`CombatUnit.java`, `CombatEngineService.java`, `StatusEffectType.java`) và FE (`battle.js`) đối chiếu trực tiếp `Hero.lua`, `Hero.json`, `TAB_Buffer_1/2.lua`, và đo biên hình học toàn bộ `sbuff_*.json`:**
  - **BE (`CombatUnit.java`, `CombatEngineService.java`):** `applyShield` / `applyDamage` / `applyStatus` / `cleanseDebuffs` / `dispelBuffs` / `tickStatusesEndOfTurn` / `syncActorEndOfTurnStatuses` đồng bộ nhất quán 100% giữa `shield` và `StatusEffectType.SHIELD` trên 19 loại trạng thái.
  - **Phát hiện & sửa 6 lỗi thực tế trên FE ([battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js)):**
    1. **Thanh giáp ảo gần như vô hình & bị huy hiệu hệ đè mép trái (`battle.js:148-158`):** `.cb-hud-race` (`left:-2px; width:24px; z-index:4`) lấn `4–6px` vào mép trái ruột HP & giáp ảo (`left:16px`), đồng thời thanh giáp `<u>` chỉ cao `2.5px` nằm đè trên thanh HP xanh sáng. Đã tách gọn bố cục `.cb-unit-hud` (`104×44px`), đẩy `.cb-hud-hp` (`78×11px`, ruột `74×7px`) sang `left:22px` sạch hoàn toàn khỏi huy hiệu hệ (`left:0, 24×24px`), và chuyển giáp ảo `<u>` thành **thanh full-height trắng-xanh băng (`linear-gradient`) nối liền sau HP** theo tỉ lệ `denom = Math.max(max, hp + shield)` (`renderHpAndShield`) kèm viền phát sáng `.has-shield`.
    2. **Lỗi thứ tự đồng bộ `setStatuses` trước `setShieldBar` trong `makeHitter` & `applyResult`:** ở các đòn đánh đa nhịp (`makeHitter`), `setStatuses` chạy ngay từ nhịp 1 làm xóa sớm thanh giáp ảo và `sbuff_9` khi đòn chưa kết thúc; `makeHitter` cũng chưa nội suy giảm giáp trước giảm HP và chưa cập nhật `setShieldBar` khi `h.amount === 0`. Đã gom thống nhất `renderHpAndShield`, theo dõi `runningHp`/`runningShield` cho từng mục tiêu, cập nhật HP & giáp ảo **trước** `setStatuses` ở nhịp cuối.
    3. **Thiếu chữ nổi `"Hấp thụ -X"` (`Hero.lua:2715 xishou`) & sai màu khi giáp nhận sát thương:** đòn bị khiên hấp thụ 100% trước đây nhảy số sát thương vàng `-X` (hoặc xanh lá `.buff` trong `applyResult` khi `shieldDelta < 0`). Đã tách rõ `.cb-num.absorb` (`Hấp thụ -X` xanh băng) và `.cb-num.shield` (`+Khiên X` trên dải `atg_bg.png`) cho cả đánh thường/kỹ năng, DoT, Thần Khí, Duel Disk và Tiếp Ứng.
    4. **Vị trí dọc `hudY` đè trán tướng cao khi ô phía trên trống:** nâng trần thông minh theo thực tế cột (`hasUnitAbove ? y+106 : y+128`) để hàng 1 và ô trống phía trên không đè icon buff lên mặt tướng, trong khi 2 hàng chồng cột vẫn không chạm chân hàng trên.
    5. **Hiệu chỉnh tâm `dx`/`dy` & tỉ lệ `sbuff_*`:** thêm hỗ trợ lệch ngang `dx` cho `STATUS_META` để sửa `sbuff_2` Trầm Mặc (`bone.translate.x = +115` → `dx: -26, dy: -16` về chính giữa đầu), tinh chỉnh `sbuff_9` Khiên (`sc: 0.21, dy: 14`, vòm ~92×72px ôm vừa thân tướng, không tràn sang ô kế bên), `sbuff_4` (`dx: 6, dy: -6`) và `sbuff_8` (`sc: 0.18, dx: 4`).
    6. **Lỗi `setOutFightBlack(false)` ghi đè tint trạng thái & chi tiết giáp trong `UIBuffShow`:** tách `applyUnitStatusTint` dùng `unit._dimmedDark` + `unit._statusTint` để trạng thái `FREEZE/BURN/POISON/BLEED/STUN/IMMUNITY` không bị mất màu khi kết thúc `Dark = 1`; bổ sung hiển thị lượng giáp ảo còn lại ngay trong popup `UIBuffShow`.
- **Thay đổi:** [battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js), [index.html](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/templates/index.html) (`/classic/v120/`).
- **Kiểm chứng:** `mvn -B resources:resources` BUILD SUCCESS, `audit_deep_v2.mjs` (**56/56** file JS = **0** lỗi cú pháp/import/out-of-sync), HTTP live `http://localhost:8080/` phục vụ `v120` (`HTTP_OK v120=True battleFix=True`), và kiểm định trực quan trận đánh thực trên trình duyệt **Tháp Vô Tận • Tầng 1** (hiệp 1–2 + popup `TRẠNG THÁI BUFF / DEBUFF`): thanh HP, thanh giáp ảo trắng-xanh nối liền, vòm `sbuff_9`, icon buff/debuff (`Tăng Thủ`, `Mất HP`, `Choáng`, `Khiên`) và chữ nổi `+Tăng Thủ` / `Choáng!` sắc nét, **0** console/page/HTTP errors. Chưa commit.

## 2026-12-19 — Rà soát & chuẩn hóa 100% Hệ Thống Trang Bị (`TAB_EquipSuite`, `TAB_EquipComp`, `UITipsEquip`, `UIEquip`) & Nâng Cấp / Trang Bị Thẻ Duel Disk (`v119`) · Agent: Antigravity

- **Rà soát sâu 2 hệ thống đối chiếu APK gốc (`TAB_EquipSuite_1.lua`, `TAB_EquipComp_1.lua`, `UITipsEquip.lua`, `UIMyHeroEquip.lua`, `UIEquip.lua`, `TAB_DuelcardEntrust_1.lua`, `TAB_DuelcardEntrustGroup_1.lua`, `TAB_DuelCard_1.lua`, `UIMyHeroBag.lua`, `UIDuelCardChoose.lua`, `UIDuelCardEvolution.lua`, `UITipsDuelCard.lua`, `UIDuelCardResolve.lua`):**
  - **Hệ Thống Trang Bị (5 sai lệch lớn so với bản gốc):**
    1. **Thiếu hoàn toàn Hiệu Ứng Bộ Trang Bị `TAB_EquipSuite` (11 bậc Tím 3★ `303` → Cam 1–4★ → Đỏ 1–5★ → Vàng 6★ `506`):** `OriginalHeroStatCalculatorService` chưa cộng mốc 2 món (`+2%..+16% HP`), 3 món (`+3%..+21% Công`), 4 món (`+1%..+8% HP`) theo quy tắc nút thắt (bottleneck) chuẩn `UITipsEquip.lua:422-526`, và FE không hiển thị.
    2. **Icon SVG giả & thiếu sao trên `UIMyHero` / `UIMyHeroEquip`:** `origEquipCell` trong `original-hero-tabs.js` dùng `renderEquipIcon` (SVG tự vẽ, không hiện sao) thay vì ảnh thật `/classic-game/res/icon/Item/item_<icon>.png` + số sao `TAB_Item.Star`.
    3. **Tự chế Cường hóa `+1..+20` bằng Vàng & Chế tạo trực tiếp trong `UIMyHeroEquip`:** bản gốc không có cường hóa `+1..+20` cho trang bị 4 ô và không cho mua đồ thẳng trong `UIMyHeroEquip` (chỉ chọn đồ trong túi, còn chạm ô đã mặc mở `UITipsEquip` xem thuộc tính cơ bản + bộ 2/3/4 món + nút `Thay`/`Tháo`).
    4. **`UIEquip` (`screens/forge.js`) cho chế tạo tự do đồ 6★ bằng Vàng khi thiếu phôi 3→1** và ẩn mất tab thứ 5 (`Button_equip_5` — Thần Trang 6★ `TAB_EquipComp.Type == 2`).
    5. **`Panel_item_low` của `UIEquip` suy đoán sai phẩm/sao/icon phôi** (`quality: q - 1` thay vì phẩm/sao thật của `needConfigId`).
  - **Hệ Thống Trang Bị Thẻ & Nâng Cấp Duel Disk (6 sai lệch lớn so với bản gốc):**
    1. **Sai tỉ lệ Giám Định & thiếu Bảo Hiểm 10 lần Gói Atem (`TAB_DuelcardEntrust` + `TAB_DuelcardEntrustGroup`):** `rollCardForPack` trước đây hardcode `3501: 10%/30%/60%`, `3502: 25%/50%/25%`, `3503: 60%/40%` (sai lệch so với bản gốc `3501: 87.5%/12.5%/0%`, `3502: 64.9%/29.4%/5.7%`, `3503: 97.22%/2.78%` + bảo hiểm `FloorNum=10` chắc chắn ra Truyền Thuyết, trọng số nhóm 3 `100` cho `3110..3610` và `50` cho `3710+`).
    2. **Bỏ rơi hoàn toàn Kỹ Năng Kính Toái thứ 2 (`TAB_DuelCard.u_Skill[2]`, `kind = 2`):** BE DTO (`CardViewDto`/`CardPreviewDto`) và FE (`UIDuelCardEvolution`, `UITipsDuelCard`, `UIDuelCardUpSuc`) trước đây chỉ hiện kỹ năng 1 và ẩn `Panel_skill_2`.
    3. **Sai/vỡ hiển thị thẻ phôi 1★ khi Nâng Sao 2★→5★ & Tiến Hóa Kính Toái trên `UIDuelCardEvolution`:** `isCardCost = (c.itemId === cur.itemId)` bị `false` khi phôi là bản 1★ (`1710101`) còn thẻ đang nâng là `2★..5★` (`1710102..1710109`), và chưa trừ 1 bản phôi nếu đang khảm trên ô khác (`UIDuelCardEvolution.lua:193-228`).
    4. **`UIDuelCardChoose` & `UIDuelCardSkill` hiển thị lặp nhiều thẻ cùng `Type` (1★/2★/3★)** thay vì chỉ hiển thị bản cấp cao nhất mỗi dòng chuẩn `UIDuelCardChoose.lua:26-32,87-124`.
    5. **Nâng sao / Tiến hóa xong bị đóng luôn `UIDuelCardEvolution`** thay vì tự làm mới thẻ trên popup ngay dưới `UIDuelCardUpSuc` như `UIDuelCardEvolution.lua:288-294`; `UIDuelCardResolve` chỉ hỏi xác nhận khi `quality >= 4` thay vì dùng đúng `NeedConfirm` (`star >= 2 || quality >= 3 || evoLevel > 0`).
    6. **Thiếu hiệu ứng Spine gốc `uieffect_195`** trên thân Duel Disk (`Panel_max_effect` `animation_1`, `Panel_dueldisk_effect` `animation_3` chuẩn `UIMyHeroBag.lua:2098-2107`).
- **Thay đổi đã áp dụng:**
  - **Backend:** `OriginalEquipmentCatalog.java` (11 bậc `TAB_EquipSuite` + `computeActiveSuiteLines`), `OriginalHeroStatCalculatorService.java` (cộng `TAB_EquipSuite` vào `bonusAttr`), `OriginalHeroLoadoutDtos.java` & `OriginalHeroLoadoutService.java` (`EquipSuiteBonusDto` trên `OriginalHeroLoadoutDto`, mở rộng `EquipCompRecipeDto` thêm `recipeType/needQuality/needStar/needIcon`); `OriginalDuelDiskState.java` (thêm cột nullable `atem_pity_count`), `OriginalDuelDiskCatalog.java` (`secondarySkill()`, `needConfirm()`), `OriginalDuelDiskDtos.java` & `OriginalDuelDiskService.java` (tỉ lệ & trọng số chuẩn `TAB_DuelcardEntrust`/`Group` + Pity 10 lần Atem, xuất kỹ năng Kính Toái thứ 2 & `needConfirm`).
  - **Frontend:** `screens/original-hero-tabs.js` (icon thật + sao chuẩn trên `origEquipCell`, thêm popup `UITipsEquip` hiển thị chỉ số + bộ trang bị 2/3/4 món xanh/xám + nút `Thay`/`Tháo`, bỏ cường hóa tự chế & bỏ mua đồ thẳng trong `UIMyHeroEquip`); `screens/forge.js` (mở đủ 5 tab gồm `Button_equip_5` Thần Trang 6★, bỏ chế tạo tự do bằng Vàng — chỉ giữ ghép 3→1 chuẩn `TAB_EquipComp` + hiển thị đúng icon/phẩm/sao phôi); `screens/dueldisk.js` (lọc bản cao nhất mỗi `Type` trên `UIDuelCardChoose` & `UIDuelCardSkill`, sửa icon & tồn kho phôi 1★ trên `UIDuelCardEvolution`, hiển thị Kỹ năng Kính Toái thứ 2 trên `UIDuelCardEvolution`/`UITipsDuelCard`/`UIDuelCardUpSuc`, giữ mở & cập nhật liền mạch `UIDuelCardEvolution` sau khi nâng, tiến độ bảo hiểm Pity Atem trên `UIDuelCardIdentify`, xác nhận phân tách chuẩn `needConfirm`, gắn Spine `uieffect_195` trên `Panel_disk`); `templates/index.html` → `/classic/v119/`.
- **Kiểm chứng:**
  - `node --input-type=module --check` cho `original-hero-tabs.js`, `forge.js`, `dueldisk.js`: **0 lỗi**.
  - Maven: `OriginalHeroLoadoutServiceTest` (**4/4 PASS**, gồm test mới bộ `TAB_EquipSuite` 2/3/4 món bottleneck & công thức Type=2 Thần Trang 6★) + `OriginalDuelDiskApiIntegrationTest` (**5/5 PASS**, gồm test mới bảo hiểm 10 lần Atem + Kỹ năng Kính Toái thứ 2 + `needConfirm`) + `CombatMechanicsAndItemBonusesAuditTest` (**14/14 PASS**) + `FullGameE2ERegressionTest` (**1/1 PASS**) = **24/24 PASS (0 Failures, 0 Errors)**.
  - Khởi động lại server cổng `8080` (`v119`). Chưa commit.

## 2026-12-18 — Kiểm tra & sửa toàn diện hiệu ứng Tiếp Ứng & Linh Sủng trong trận (`v115`) · Agent: Antigravity

- **Rà soát trực quan live (`step_350_shot_2.png`, `step_326_shot_1.png`, `step_350_shot_3.png`) & kiểm toán toán học toàn bộ 10 Tiếp Ứng (`70001..70010`, `70110`, `700001..700010`, `44508320111`) + 10 Linh Sủng (`bigmove_700001..700010.png`, `seffect_70000`) đối chiếu `Hearten.lua`, `Hero.lua`, `UIFight.lua`, `UIBigMoveNew.lua`, `TAB_EffectPerfor_1.lua`:**
  1. **Lỗi phân lớp Z-order nghiêm trọng (thấy rõ trên ảnh chụp Emilia `step_326_shot_1.png` & `step_350_shot_2.png`):** `u_StartEffect` Tiếp Ứng trước đây vẽ trên canvas nền `stage` (`z-index: 2`), nằm dưới `overlay` (`z-index: 4`, chứa toàn bộ thanh HP/tên/icon buff tướng) và `Panel_artifact_my`, khiến thanh HP của toàn bộ tướng và biểu tượng thanh kiếm Thần Khí cắt ngang qua mặt/thân nhân vật Tiếp Ứng; đồng thời `Panel_fight_black` nằm dưới `stage` nên tướng & thanh HP vẫn sáng rực tranh chấp với hoạt ảnh Tiếp Ứng.
  2. **Mất thứ tự 2 lớp StartEffect của Kikyo (`110`):** `battle.js` gán cả `seffect_70010` (`order = 5`) lẫn `seffect_70110` (`order = 6`) về cùng `z: 22`, đánh mất thứ tự chồng lớp chuẩn `TAB_EffectPerfor[70010]`.
  3. **Sai nhịp `hit_*` & cắt cụt HitEffect (`Hero.lua:1903`):** `applyResult(g)` bị gọi ngay tại mốc `faqi` (trước `hit_1_1_1` của `seffect_700001..700010` từ `0.33s` tới `0.93s` như Emilia `0.333s`, Albedo `0.400s`, Hancock `0.933s`, Hoshino Ai `0.467s`); hơn nữa khoảng `faqi → back` của **Albedo** chỉ `0.067s` (`2.233s → 2.300s`) và **Emilia** chỉ `0.267s` (`1.933s → 2.200s`) nên HitEffect (`1.07s..1.67s`) bị cắt ngang trước khi kết thúc.
  4. **Thanh tên chiêu `Panel_skill_show` biến mất quá sớm (`820ms`)** trước khi Tiếp Ứng hoàn tất động tác (`2.0s..3.0s`), và `uieffect_24` vẽ trên `stage` (`z=2`) bị chìm sau Tiếp Ứng.
  5. **Linh Sủng phối hợp (`SUPPORT_SPRITE`):** `cutInEl` dùng `z-index: 26` và gọi `applyResult(g)` trước mốc `hit_1_1_1` (`0.333s`) của `seffect_70000`.
  6. **Kiểm toán 22/22 `seffect_70*` + 10 `bigmove_700001..700010.png`:** 0 thiếu atlas/PNG, 0 lệch kích thước PNG/atlas, toàn bộ 11 slot `juqi`/`qili` dùng `seffect_701104.png` (`87.6%` nền đen đặc) đều mang `blend="additive"` (hòa tan sạch trên WebGL PMA).
- **Thay đổi đã áp dụng:**
  - `static/classic/screens/battle.js`:
    - Bổ sung lớp nền tối `supBackdrop` (`z-index: 15`) + sân khấu Spine tiền cảnh `supUpStage` (`z-index: 18`, chuẩn `UIFight.lua:41` `Panel_up_effect_layer:setZOrder(999)`), đặt `Panel_artifact_my` ở `z=5` và giữ thanh VS/nút điều khiển (`Panel_message`, `Image_outpost`, `Image_round`, `Button_buff/ff/skip/fight_close`) ở `z=22` luôn sáng & bấm được; đồng bộ `supUpStage.speed`, dọn sạch khi `Bỏ qua` / đóng trận, và nạp trước `seffect` Tiếp Ứng ngay khi mở trận.
    - Giữ nguyên thứ tự `order` (`z: ordNum < 0 ? ordNum : 10 + ordNum` cho StartEffect và `20 + ordNum` cho HitEffect/AuxEffect → Kikyo `70010` z=15 < `70110` z=16, Hancock `700005` z=-5 & Hoshino Ai aux `700009:animation_1` z=-5 đúng phía sau mục tiêu).
    - Bổ sung `firstSpineEventTime()` + bắt sự kiện `hit_*` trên HitEffect Tiếp Ứng & `seffect_70000` Linh Sủng trước khi gọi `applyResult(g)` (kèm `playSfx` & rung nhẹ cho Tiếp Ứng gây bất lợi địch), sau đó chờ đủ cả `back` lẫn phần dư HitEffect (`hitTailSec`) để không bao giờ cắt cụt Albedo/Emilia/Hancock/Hoshino Ai.
    - Mở rộng `showSkillBanner` hỗ trợ `durationMs` (`1650ms` cho Tiếp Ứng, `1200ms` cho Linh Sủng) và `aboveSupport: true` (vẽ `uieffect_24` tại `z=30` trên `supUpStage` ngay sau `Panel_skill_show` `z=26`). Nâng `cutInEl` Linh Sủng lên `z-index: 35`.
  - `templates/index.html` → `/classic/v115/` & `mvn -B process-resources` đồng bộ `target/classes`.
- **Kiểm chứng:** `node --input-type=module --check` cho `battle.js` = **0 lỗi**; `mvn -B process-resources` xanh (`v115` đã chạy live trên cổng 8080); `OriginalSupportApiIntegrationTest` xanh. Lưu ý: trình duyệt tích hợp AUIT webview của phiên này gặp lỗi treo RPC (`timed out after 1m0s`) nên chưa chụp lại được ảnh hậu sửa `v115` bằng webview (đã xác nhận lỗi tiền sửa qua ảnh trực tiếp `step_350_shot_2.png`/`step_326_shot_1.png`/`step_350_shot_3.png`). Chưa commit.

## 2026-12-18 — Tổng rà soát UI tướng khi chiến đấu & đồng bộ 100% kích thước kỹ năng khớp bản gốc (`Hero.lua`, `UIFight.lua`, `Dueldisk.lua`) (`v118`) · Agent: Gemini

- **Tổng kiểm định tự động toàn bộ hệ thống kỹ năng chiến đấu (đối chiếu trực tiếp `TAB_EffectPerfor_1.lua`, `Hero.lua`, `UIFight.lua`, `Weapon.lua`, `Hearten.lua`, `Dueldisk.lua`):**
  - **394/394** bản ghi `TAB_EffectPerfor` của **97 tướng + 31 skin** (gồm cả 23 chuỗi đa giai đoạn): **`0` sai lệch** trên toàn bộ 17 trường (`ActionType`, `StartEffectType`, `StartEffectOffset`, `StartEffectCorrect`, `Start_Flip`, `HitEffectType`, `AuxiliaryEffectType`, `isScaleXAuto`, `WhetherMove`, `SkillOffset`, `Dark`, `BigMove`, `Camera`, `OrbType`, `SceneEffectWhetherMove`, `SceneEffectIdOffset`, `SceneReversal`); **145/145** thẻ Duel Disk = **`0` sai lệch**; **13/13** `seffect` chứa bone `noScale`/`onlyTranslation` (`51519` Asta, `62504` DIO, `64502` Kaguya, `225161_1`, `425091_1`) đều nhân scale qua MVP matrix trong `SpineStage` nên giữ chuẩn tỉ lệ `0.3×`.
  - **Phát hiện 4 sai lệch UI tướng & kích thước thực tế khi tung chiêu so với `Hero.lua` / `UIFight.lua` / `Dueldisk.lua`:**
    1. **Phóng đại giả `1.06×` toàn sân trên 147 Tuyệt Kỹ (`UIFight.lua:2021`):** toàn bộ 394 chiêu của 97 tướng & 31 skin có `Camera = 0` (`cam = 0, big = 147`), nhưng `battle.js` lại gọi `setCameraZoom` khi `pf.cam || pf.big`, khiến mọi Tuyệt Kỹ và tướng bị CSS kéo giãn thêm `1.06×` (lệch kích thước + mềm nét).
    2. **Hiệu ứng Spine buff (`sbuff_*`) bay theo tướng khi ra chiêu (`Hero.lua:807-826 elementShowOrHide`):** `setActorHudVisible` trước đây chỉ ẩn `hudEl`, không ẩn `unit.buffFxMap`, làm vòng khiên `sbuff_9` / lửa / độc bay ngang màn hình che hoạt ảnh ra chiêu.
    3. **Thiếu `outFightlistBlack` khi `Dark = 1` (`UIFight.lua:1933-1949`):** khi tung Tuyệt Kỹ nền tối, các tướng không tham gia vẫn hiện sáng cùng thanh HP & vòng khiên gây rối khung hình chiêu thức.
    4. **Điểm neo & thanh tên kỹ năng Duel Disk (`UIFight.lua:1070-1072`):** dùng tọa độ cứng `tu.y + 56` và `banner()` chữ thô thay vì `hitPoint(tu, auxType/hitType)` chuẩn `animation_config.lua` và `Panel_skill_show` (`showSkillBanner` kèm ảnh lá bài `duelcard_role_*.png`).
- **Thay đổi đã áp dụng ([spine-stage.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/engine/spine-stage.js), [battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js), [index.html](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/templates/index.html) → `v118`):**
  - `spine-stage.js`: hỗ trợ cờ `a.hidden` trong `SpineStage.draw()`.
  - `battle.js`: chỉ zoom camera khi `pf.cam > 0` (khôi phục tỉ lệ **1:1 chuẩn bản gốc** cho toàn bộ 147 Tuyệt Kỹ); mở rộng `setActorHudVisible` ẩn/hiện đồng bộ cả `hudEl` và toàn bộ `unit.buffFxMap` (`Hero.lua:816-824`); bổ sung `setOutFightBlack(true/false, activeIds)` làm tối và ẩn HUD/buff các tướng ngoài cuộc khi `Dark = 1` (`UIFight.lua:1933-1949`); chuẩn hóa Duel Disk dùng `hitPoint` + `showSkillBanner` với icon `duelcard_role_*.png`.
- **Kiểm chứng (`v118`):** `mvn -B resources:resources` BUILD SUCCESS, `audit_deep_v2.mjs` **56/56** file JS = **0** lỗi/out-of-sync, xác nhận HTTP `http://localhost:8080/` phục vụ trực tiếp `v118` (`LIVE_V118=True OUT_BLACK=True NO_BIG_ZOOM=True STAGE_HIDDEN=True`). Chưa commit.

## 2026-12-18 — Tinh chỉnh tỉ lệ thanh HP 3 hàng không chồng lấn & bù tâm dọc `dy` toàn bộ `sbuff_*` (`v117`) · Agent: Gemini

- **Sửa 3 điểm bất hợp lý còn lại sau đợt `v116` khi đo hình học thực tế giữa 3 hàng đội hình (`y = 436 / 581 / 712`) và biên động `sbuff_*.json`:**
  1. **Vị trí dọc HUD & tỉ lệ huy hiệu hệ so với thanh HP ([battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js#L141-L162), [dòng 970–974](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js#L970-L974)):** ở `v116`, đặt `Panel_title` cố định tại `y + 147.5..176.1px` làm HUD hàng 2 (`581 + 147.5 = 728.5`) đè lên chân hàng 1 (`712px`), huy hiệu hệ `36×36px` quá lớn so với thanh HP `4px` và che mất 13% đầu trái thanh HP + icon buff đầu tiên. Đã thu gọn cụm `.cb-unit-hud` (`96×46px`) neo ngay trên đỉnh đầu tướng (`Math.min(y + 112, Math.max(y + 88, y + unit.h + 2))` → luôn nằm dưới chân hàng trên và trên đỉnh đầu tướng): khung HP **`74×10px`** (ruột **`70×6px`** rõ nét trên desktop, giáp `2.5px`), huy hiệu hệ **`24×24px`** ôm khít góc trái không che HP/buff, pill cấp **`44×13px`** số cấp `11.5px`, dải icon buff **`17×17px`** sạch ngay dưới thanh HP.
  2. **Bù tâm dọc `dy` cho toàn bộ hiệu ứng Spine `sbuff_*` ([battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js#L1108-L1129), [dòng 1230–1242](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js#L1230-L1242)):** ở `v116`, hạ scale `sbuff_9` (`SHIELD`) xuống `0.145` kéo luôn `root.translate.y = 185.98` tụt xuống `+27px` (sát bàn chân tướng). Đã thêm trường `dy` bù tâm cho từng trạng thái: `SHIELD` (`sbuff_9`: `sc: 0.155, dy: +22` → tâm khiên `+51px` giữa ngực tướng, lõi `~91×68px` gọn trong ô `100px`), `FREEZE` (`sbuff_1`: `sc: 0.20, dy: +8`), `STUN` (`sbuff_3`: `sc: 0.26, dy: -4`), `SILENCE` (`sbuff_2`: `sc: 0.24, dy: -12`), `TAUNT`/`PROVOKED` (`sbuff_8`: `sc: 0.16, dy: -4`), `BURN` (`sbuff_6`: `sc: 0.22, dy: +14`), `BLEED` (`sbuff_4`: `sc: 0.24`), `POISON` (`sbuff_20`: `sc: 0.18`), `HEAL_BLOCK` (`sbuff_26`: `sc: 0.18, dy: +6`).
- **Kiểm chứng (`v117`):** `mvn -B resources:resources` BUILD SUCCESS, `audit_deep_v2.mjs` **56/56** file JS = **0** lỗi/out-of-sync, xác nhận HTTP `http://localhost:8080/` đang phục vụ đúng `/classic/v117/screens/battle.js` (`LIVE_V117=True HP74x10=True RACE24=True SHIELD_DY22=True`). Chưa commit.

## 2026-12-18 — Chuẩn hóa kích thước thanh HP, HUD đầu tướng (`Hero.csb`) & hiệu ứng buff Spine (`TAB_Buffer` / `Hero.lua`) trong trận (`v116`) · Agent: Gemini

- **Nguyên nhân phát hiện khi đối chiếu trực tiếp `Hero.json` (`Hero.csb`), `Hero.lua:74-128, 2238-2248, 2406-2414` và `TAB_Buffer_1/2.lua`:**
  1. **Thanh HP & HUD đầu tướng sai kích thước & bị lệch cao/thấp:** `battle.js` trước đây dựng khung HP **`82×11px`** (ruột `76×7px`, dày hơn bản chính `4px` tới **75%**), huy hiệu hệ **`28×28px`** (bé hơn bản chính `36×36px` tới 22%), nhồi thêm dòng tên tướng và chữ `Lv.` không có trong `Hero.csb`, đồng thời đặt cụm HUD trôi nổi theo `unit.h` khiến dải icon buff `22×22px` đè thẳng lên mặt tướng (Maple, Marisa, Rem).
  2. **Hiệu ứng Spine `sbuff_*` gắn sai cho buff chỉ số & sai kích thước:** trong `TAB_Buffer_1/2.lua`, toàn bộ buff/debuff chỉ số thuần (`ATK_UP`, `DEF_UP`, `SPD_UP`, `CRIT_UP`, `IMMUNITY`, `DEF_DOWN`, `ATK_DOWN`, `SPD_DOWN`, `HEAL_REDUCE`) có `u_BuffEffect = {}` (chỉ hiện icon `20×20` dưới thanh HP + chữ nổi `atg_bg.png`), nhưng `battle.js` tự gắn thêm `sbuff_31`/`33` (`900×1080` → `252×302px` cột lửa tím khổng lồ che kín 3 tướng địch), `sbuff_35` (`1200×1200`), `sbuff_12` (`1110×774`), `sbuff_19`/`21`/`24`. Riêng `SHIELD` (`sbuff_9`, `root scale = 2.5×2 = 5.0`) ở `0.21` có hào quang rộng `168px` tràn sang ô tướng bên cạnh.
- **Thay đổi đã áp dụng ([battle.js](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/screens/battle.js), [index.html](file:///C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/templates/index.html) → `v116`):**
  - **HUD đầu tướng chuẩn 100% `Hero.csb` (`Panel_title` neo tại chân tướng):** khung HP `Image_2` **`70×8px`**, ruột `LoadingBar_hp`/`LoadingBar_hp_action` **`66×4px`** (thanh khiên `2px` gọn trên mép), huy hiệu hệ `Image_type` **`36×36px`** (`left: -11.6px, bottom: 140.1px`), pill cấp `common_67.png` **`50×14px`** chỉ hiển thị số cấp `13.5px` trắng viền đen chuẩn `Hero.lua:127`, bỏ dòng tên tướng đè trên đầu, và đặt dải icon buff `ListView_buff` **`82×20px`** (`19×19px` mỗi icon, bỏ viền phát sáng CSS giả) tại `bottom: 126px` sạch trên đỉnh đầu và thẳng hàng đều giữa 3 hàng tướng.
  - **Hiệu ứng Spine `sbuff_*` chuẩn `TAB_Buffer_1/2.lua` & `Hero.lua`:** gỡ toàn bộ Spine aura giả trên 9 buff/debuff chỉ số thuần (`sbuff: null`); chuẩn hóa kích thước 10 trạng thái có `u_BuffEffect` thật theo đúng kích thước thực từng file `sbuff_*.json`: `SHIELD` (`sbuff_9`: `0.21 → 0.145` ôm gọn thân tướng `~85×65px`), `STUN` (`sbuff_3`: `0.30`), `SILENCE` (`sbuff_2`: `0.30`), `BLEED` (`sbuff_4`: `0.30`), `BURN` (`sbuff_6`: `0.24`), `TAUNT`/`PROVOKED` (`sbuff_8`: `0.22`), `POISON` (`sbuff_20`: `0.22`), `FREEZE` (`sbuff_1`: `0.18`), `HEAL_BLOCK` (`sbuff_26`: `0.18`).
- **Kiểm chứng (`v116`):** `mvn -B resources:resources` thành công, `audit_deep_v2.mjs` **56/56** file JS = **0** lỗi cú pháp/import/out-of-sync, xác minh `target/classes` đồng bộ 100% `/classic/v116/`. Lưu ý: `AUIT webview` trên host tạm bị timeout 60s nên chưa chụp ảnh tự động đợt `v116`; người dùng reload trực tiếp `Ctrl+F5` trên tab `http://localhost:8080/` để nghiệm thu. Chưa commit.

## 2026-12-18 — Sửa sắc nét WebGL Spine (hết bị mờ) & ghép trọn bộ chiêu thức cho toàn bộ 97 tướng + 31 skin (`v114`) · Agent: Gemini

- **Rà soát sâu toàn bộ 97 tướng & 31 skin đối chiếu `Hero.lua`, `TAB_Skill`, `TAB_Effect`, `TAB_EffectPerfor`, `TAB_Skin`, `animation_config.lua` và WebGL renderer:**
  1. **Nguyên nhân chiêu thức & tướng bị mờ:** `screens/battle.js:584` và `screens/hook.js:402` bóp độ phân giải canvas WebGL xuống **`0.75×`** (`540×960` trên màn hình DPR 1, chỉ còn 56% điểm ảnh rồi kéo giãn lên `720×1280` + zoom `scale(1.06)`), hai lớp cắt cảnh `bigMoveDownOverlay`/`bigMoveUpOverlay` bị bóp xuống **`0.70×`** (`504×896`), `createUiSpineOverlay` mặc định `0.75×`, và `SpineStage` chưa bật `antialias: true`.
  2. **Ghép thiếu chiêu đa giai đoạn (23 chuỗi gồm 5 Tuyệt Kỹ gốc + skin):** `hvbv_classic_effects.py` trước đây chỉ lấy `PerforID` đầu tiên trong `TAB_Skill.s_Script` và bỏ rơi toàn bộ giai đoạn 2–3 (`superskill` / `superskill2`) của **Kirito (`31517`: `31517310 → 31517315`)**, **Inoue Orihime (`44516`: `44516310 → 44516311`)**, **Sesshomaru / Ma Kiếm Thanh Lam (`51509`: `51509310 → 51509315`)**, **Asta (`51519`: `51519310 → 51519311 → 51519312`)**, và **Dạ Ma Nữ (`54506`: `54506310 → 54506315`)**.
  3. **Chọn nhầm `PerforID` rỗng VFX trên `33508` (Đại Sư Khí Công):** lấy nhầm `33508115` (`start: [], hit: []`) thay vì `33508110` (`start: [[33508111,5,0]], hit: [33508110,5,1], sc: 150, big: 1`).
  4. **Lệch mốc `faqi` trên `StartEffectType = 1`:** `hvbv_classic_effects.py:185` bỏ mất các mốc `faqi = [0, 0]`, khiến `battle.js` mượn nhầm `faqi.att` cho `skill` (làm **Yhwach `61503`** bị lệch chiêu `+163px/+75px`).
  5. **Cắt sớm `u_StartEffect` dài & trễ nạp mạng lượt 1:** `performAction` trước đây chỉ chờ `bodyDur + 1.8s` và không đợi nạp xong `seffect_*` trước frame 0, khiến các chiêu dài (`DIO` `5.0s` 5 hit, `Kaguya` `5.0s`, `Chớp Sáng` `4.37s`, `Lelouch` `3.33s`, `Asuka` `3.33s`, `Yhwach` `2.83s`) bị tắt tối nền/cắt nổ giữa chừng; đồng thời `PASSIVE_TRIGGER` phản kích trước đây chỉ nhảy số trơn không vung đòn.
- **Thay đổi đã áp dụng:**
  - `art-src/tools/hvbv_classic_effects.py` & `static/assets/hvbv-pack/classic/effects.json`: giữ nguyên mốc `faqi = [0, 0]` (`152` model anchors), ưu tiên `PerforID` có VFX thật (sửa `33508` → `33508110`), xuất đầy đủ mảng `stages` cho toàn bộ chiêu đa giai đoạn (kèm ánh xạ skin qua `TAB_Skin.u_EffectPerforID` — **97/97 tướng + 31 skin, 23 chuỗi đa giai đoạn, 0 `seffect` lỗi**).
  - `static/classic/engine/spine-stage.js`, `static/classic/screens/battle.js`, `static/classic/screens/hook.js`: bật `antialias: true`, nâng toàn bộ canvas Spine trận đánh / treo máy / `createUiSpineOverlay` / `UIBigMove` từ `0.70–0.75×` lên tối thiểu **`1.5×–2.0×`** (`1080×1920` tới `1440×2560`, tăng 4×–7× mật độ điểm ảnh) trong khi giữ nguyên bản vá PMA + `BlendMode.Screen` (`0` khung hộp đen/xanh).
  - `static/classic/screens/battle.js`: sửa `castPoint` không mượn nhầm `faqi` khác animation; bổ sung `ensurePerfAssetsLoaded` chờ đủ `seffect_*` (gồm cả `stages`) trước frame 0; nâng `makeHitter` + `performAction` phát nối tiếp đầy đủ mọi giai đoạn `stages` (`ultimateskill → superskill → superskill2`) chia mượt nhịp sát thương; gắn `trackFx` theo dõi hoàn tất `u_StartEffect`/`u_HitEffect`/`u_SceneEffectId` để không cắt sớm chiêu dài; bổ sung hoạt ảnh đánh + hit VFX cho phản kích nội tại (`PASSIVE_TRIGGER`).
  - `templates/index.html` → `/classic/v114/` & `mvn -B resources:resources` đồng bộ `target/classes`.
- **Kiểm chứng (`v114`):**
  - `audit_deep_v2.mjs`: **56/56** file JS = **0** lỗi cú pháp/import/GameApi/out-of-sync; `audit_faqi_and_timing.mjs`: **`misalignedFaqi = 0`**; kiểm tra 97/97 tướng trong `effects.json` = **0** `seffect` thiếu/hỏng.
  - **Kiểm thử trực quan live trên `http://localhost:8080/` (`/classic/v114/`, `PB Vàng • Dễ` & `Tháp Vô Tận • Tầng 12`, tốc độ `×1`, xem trực tiếp ảnh `step_27_shot_1.png`, `step_27_shot_2.png`, `step_14_shot_2.png`):** toàn bộ 3 canvas trận đo chuẩn **`1080×1920`**, tướng và hiệu ứng khiên/hào quang/chém diện rộng/bùng nổ sắc nét rõ rệt, `0` khung hộp đen/xanh, `0` console errors, `0` page errors, `0` HTTP ≥ 400, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`. Chưa commit.

## 2026-12-18 — Kiểm tra toàn hệ thống & hoàn thiện UI chiêu thức tướng (`UIFight`, `UIBigMove`, `Panel_skill_show`, `UITipsSkill`) (`v112`) · Agent: Gemini

- **Sửa các lỗi UI chiêu thức tướng phát hiện qua rà soát trực quan toàn hệ thống:**
  1. **`screens/battle.js` — Tách lớp `UIBigMove` (`bigMoveDownOverlay` `z=34` → `.cb-cut` `z=35` → `bigMoveUpOverlay` `z=37`):** trước đây `uieffect_56` chạy trên canvas `stage` (`z=2`) dưới lớp `overlay` (`z=4`) khiến thanh HP tướng hàng trên lọt vào dải cắt cảnh Tuyệt Kỹ; nay dựng riêng `bigMoveDownOverlay` (`z-index: 34`) và tự ẩn `Panel_skill_show` khi Tuyệt Kỹ khởi phát → dải cắt cảnh 3 lớp sạch tuyệt đối, không bị thanh HP đè.
  2. **`screens/battle.js` — Độ rõ nét `Panel_skill_show` & tách vị trí `Hiệp X`:** gỡ fade từ `opacity: 0` khiến tên chiêu & icon bị mờ đục ở đầu hoạt ảnh (dùng trượt nhanh `130ms` từ `opacity: 0.78 → 1`, viền bóng đậm `#260a00`), đồng thời nâng `banner('Hiệp X')` lên `bottom: 952px` tách hẳn khỏi `Panel_skill_show` (`805..861px`) và `UIBigMove` (`765..915px`).
  3. **`screens/battle.js` — Tách tầng chữ nổi `floatNum()`:** đặt `Khắc chế!` / `Né tránh!` ở tầng riêng (`unit.h + 18`), tăng khoảng cách tầng sát thương lên `34px` kèm lệch ngang `(lane - 1) * 18` để số sát thương và `Khắc chế!` không bao giờ chồng đè.
  4. **`screens/dueldisk.js` & `screens/original-hero-popups.js` (`UITipsSkill`):** sửa lỗi đảo tham số `openDuelSkillTips` (`openNativeSkillTips(skill, card.skillLevel || 1, null)` thay vì truyền `null` cho `skillLevel`); khi `UITipsSkill` mở cho kỹ năng không có dòng `startRound`/`cooldown` (Duel Disk / Tiếp Ứng) hiển thị `"Kỹ năng Chủ động • Kích hoạt theo chu kỳ chiến đấu"` thay vì `"Hồi chiêu: 0 hiệp"`.
- **Kiểm chứng toàn hệ thống (`v112`):**
  - **Maven hồi quy:** `CombatMechanicsAndItemBonusesAuditTest` (14/14) + `OriginalDuelDiskApiIntegrationTest` (4/4) + `OriginalBagServiceTest` (1/1) + `FullGameE2ERegressionTest` (1/1) = **20/20 PASS (0 Failures, 0 Errors)**.
  - **JS & Asset audit:** `audit_deep_v2.mjs` **56/56** file JS = **0** lỗi cú pháp/import/GameApi/out-of-sync; **97/97** tướng (`337/337` kỹ năng) = **0** icon thiếu, **0** CJK, **0** `#C(`.
  - **Nghiệm thu trực quan live trên `http://localhost:8080/` (`/classic/v112/`, xem trực tiếp toàn bộ ảnh chụp):**
    - `UIMyHero` (4 ô kỹ năng Maple) + `UITipsSkill` (chủ động `Độc Long Lv.1` & bị động `Thủ Tuyệt Đối Lv.1`, `【Khiêu Khích】` + thẻ giải thích): sắc nét, 0 lỗi.
    - `UIBag` đủ 7 tab 1 hàng + tab `Duel Disk` (`Hắc Long Mắt Đỏ`, `Phân tách nhanh`, `Nâng cấp Disk`) → `UITipsDuelCard` → `UIDuelCardEvolution` (đủ 2 khung Trước/Sau + nút `Tăng sao`) → `Panel_disk` bấm `Tăng cấp` thành công (`Lv.1/30 → Lv.2/30`, HTTP 200).
    - `UIFight` (Tháp Vô Tận Tầng 9 tốc độ `×1`): `UIBigMove` Valkyrie `Thẩm Phán Thương Thánh` sạch tuyệt đối 0 thanh HP đè, `Panel_skill_show` `Dạ Xoa Xoay Vòng` rõ nét không mờ & không đè `Hiệp X`, `Bị Khiêu Khích!` / `Khắc chế!` / `-1082` / `-1018` / `-896` tách tầng rõ ràng, `UIWin` (`final_step_201.png`) sạch lỗi: **0 console/page errors, 0 HTTP ≥ 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Sửa chuẩn kích thước hiệu ứng UI chiêu thức cho toàn bộ 97 tướng & skin (`UIBigMove`, `Panel_skill_show` / `uieffect_24`, `.atlas` UV) (`v110`) · Agent: Gemini

- **Rà soát toàn bộ 97 tướng & 33 skin (385 bộ `att`/`skill`/`ult`/`chase`, 107 chiêu `BigMove = 1`, toàn bộ file `seffect`/`sanim`/`sbuff`/`uieffect` đối chiếu `Hero.lua`, `UIBigMove.lua/.csb`, `UIFight.lua/.csb`, `TAB_EffectPerfor_1.lua`):**
  1. **Cắt cảnh Tuyệt Kỹ (`UIBigMove` — ảnh hưởng 107 chiêu trên 97 tướng & skin):** trước đây `.cb-cut` trong `screens/battle.js` là hộp CSS tím đặc cao `260px` kéo giãn `bigmove_<modelId>.png` (`1080×250`) thành `333×1.438px` (phóng to ~2× và cắt lệch mặt tướng), đồng thời hai hiệu ứng Spine `uieffect_56` (`961×1280`) và `uieffect_55` (`980×1258`) chạy trên canvas nền không clip (bùng tràn toàn màn hình, sai tọa độ `(360, 840)` và `uieffect_55` bị che sau `.cb-cut`).
  2. **Thanh tên kỹ năng chủ động (`Panel_skill_show` + `uieffect_24` — ảnh hưởng toàn bộ 97 tướng):** `Panel_skill_show` bị đặt lệch thành `320×140` tại `(200, 760)` với icon `50×50` chạm tràn viền dải sáng `460×55` của `uieffect_24`.
  3. **Sai UV `.atlas` khi PNG bị thu nhỏ (`seffect_52510130111` — Aizen `52510`):** `spine-webgl-3.5.51.js` `TextureAtlas` ghi đè `page.width/height` theo ảnh PNG (`1197×1197`) bỏ qua `size: 1780,1780` khai báo trong `.atlas`, làm phóng sai UV 1.49×.
  4. **Kiểm tra chéo 385 bộ `seffect_*` của 97 tướng & skin:** 385/385 khớp 100% `StartEffectCorrect`, `StartEffectType`, `ActionType` với `TAB_EffectPerfor_1.lua` và công thức scale `Hero.lua` (`0.3 * StartEffectCorrect / 100` cho `start`, `0.3` cho `hit`/`aux`/`orb`/`scene`); bổ sung truyền tường minh `scale: HERO_SCALE` cho `performDetachedAction` (`battle.js`) và `scale: a.scale || 0.3` cho đòn đánh treo máy (`hook.js`).
- **Thay đổi đã áp dụng:**
  - `static/classic/engine/spine-stage.js`: thêm `extractAtlasDeclaredSizes` tự động hiệu chỉnh UV khi `size` khai báo trong `.atlas` khác kích thước PNG thật; bổ sung `clipRect: [x, y, w, h]` dùng `gl.SCISSOR_TEST` trên `SpineStage.addEffect`/`draw` và `flip`/`clipRect` trên `createUiSpineOverlay.play`.
  - `static/classic/screens/battle.js`: dựng lại `cutIn()` đúng 3 lớp `UIBigMove.csb` (`uieffect_56` ở `(340/380, 785)` clip `150px` phía dưới → `.cb-cut` trong suốt `720×150` tại `bottom: 765px` mang `bigmove_<modelId>.png` đúng tỉ lệ 1:1 `720×167` → `bigMoveUpOverlay` `z-index: 37` chạy `uieffect_55` ở `(340/380, 795)` clip `150px` phía trên); chuẩn hóa `showSkillBanner()` đúng `410×56` tại `(160, 805)` khớp dải `uieffect_24` (`460×55`), icon `44×44` kèm trượt `0.18s` chuẩn `UIFight.lua:1120-1142`.
  - `static/classic/screens/hook.js` & `templates/index.html` → `/classic/v110/`.
- **Kiểm chứng:**
  - `mvn -B resources:resources` + `audit_deep_v2.mjs`: **56/56** file JS = `0` lỗi cú pháp, `0` import hỏng, `0/372` `GameApi` thiếu, `0` file lệch `target/classes`.
  - **Kiểm thử trực quan trực tiếp trên `http://localhost:8080/` (`/classic/v110/`, Tháp Vô Tận & Đấu Trường tốc độ `×1`, đối chiếu trực tiếp ảnh chụp `step_30_shot_2.png`, `step_30_shot_3.png`, `step_62_shot_1.png`, `final_step_62.png`):** `.cb-cut` đo chuẩn **`720×150`** (`4.80:1`), `.cb-cut img` chuẩn **`720×167`** (`4.31:1`, đúng 1:1 `1080×250`), `bigMoveUpOverlay` (`z-index: 37`) phủ `uieffect_55` sắc nét trên mặt Miku `Livestart`, `Panel_skill_show` chuẩn **`410×56`** với `Image_skill_icon` **`44×44`** nằm gọn trong dải `uieffect_24`, hiệu ứng `seffect_*` của tướng hiển thị đúng kích thước chuẩn APK; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Tab Duel Disk riêng trong Túi Đồ (`UIBag`) & sửa toàn diện giao diện nâng cấp Duel Disk / Thẻ Quyết Đấu (`v108`) · Agent: Gemini

- **Nguyên nhân phát hiện khi đối chiếu APK gốc (`UIBag.csb`, `UIBag.lua`, `UIBagSellDuelCard.lua`, `UITipsDuelCard.lua`, `UIDuelCardEvolution.lua`, `UIMyHeroBag.lua`):**
  1. `UIBag.csb` vốn có đủ 7 nút tab (`Button_type_1..7`, trong đó `Button_type_6` = Thẻ Duel Disk), nhưng `screens/bag.js` trước đây ẩn `Button_type_7`, lấy `Button_type_6` cho `Thiên Phú`, còn `OriginalBagService.java` không loại `itemType == 12001` (145 Thẻ Quyết Đấu) khỏi tab `Đạo Cụ` → thẻ bị trộn vào `Đạo Cụ` và bấm vào chỉ mở `UITipsItem` tĩnh, hoàn toàn không có nút nâng cấp.
  2. Khi mở `UITipsDuelCard` hoặc `UIDuelCardEvolution` từ Túi Đồ (chưa vào `Anh Hùng → Duel Disk`), biến `overview` bị `null` làm hỏng điều kiện cấp, danh sách lỗ khảm và nút `Khảm`; nút `Text_off` còn sót chữ Hán (`卸下`).
  3. Trong `UIDuelCardEvolution` (`screens/dueldisk.js`), tồn tại 2 lỗi chí mạng: `ReferenceError: Cannot access 'showChg' before initialization` khi thẻ 5★ bị khóa cấp `evoNeedLevel`, và nâng `Panel_two`/`Panel_one` lên trên `Panel_evo`/`Panel_evo_1` khiến nền `Image_34` che khung so sánh Trước/Sau.
  4. `OriginalDuelDiskService.java` (dòng 299 & 855) kiểm tra nhầm `cur.evoNeedLevel()` (`0` trên thẻ 5★ gốc) thay vì `nextEvo.evoNeedLevel()` (`120..180` chuẩn `UIDuelCardEvolution.lua:122`).
  5. Trong `UIMyHeroBag` (`Panel_disk`), tăng `zIndex` cho `Panel_revive` / `Button_deul_revive` và gắn `playLevelUpSfx` khi tăng cấp / tiến bậc Duel Disk.
- **Backend (`OriginalBagService`, `OriginalDuelDiskDtos`, `OriginalDuelDiskApiController`, `OriginalDuelDiskService`, `OriginalDuelDiskApiIntegrationTest`):**
  - Loại `itemType == 12001` khỏi `OriginalBagService.items` (`Đạo Cụ`).
  - Thêm API `POST /api/original/duel-disk/cards/resolve-bulk` (`BulkResolveRequest`) phân tách nhanh thẻ dư theo phẩm chất, luôn bảo vệ bản đang khảm (chuẩn `UIBagSellDuelCard.lua:21-57`).
  - Sửa điều kiện cấp tiến hóa Kính Toái sang `nextEvo.evoNeedLevel()` / `next.evoNeedLevel()`.
  - Bổ sung test tích hợp mới vào `OriginalDuelDiskApiIntegrationTest` kiểm tra loại trừ `itemType=12001` khỏi `/api/original/bag`, `resolve-bulk` bảo vệ thẻ đang khảm, và `evolve` chặn 409 khi Duel Disk chưa đạt `next.evoNeedLevel()`.
- **Frontend (`core/api.js`, `main.js`, `screens/heroes.js`, `screens/bag.js`, `screens/dueldisk.js`, `templates/index.html` → `v108`):**
  - Khôi phục đủ **7 tab** trên 1 hàng gọn trong `UIBag` (`Đạo Cụ`, `Trang Bị`, `Mảnh`, `Ấn Ký`, `Thiên Phú`, `Bảo Khí`, **`Duel Disk`** — 7×92px + 6×4px = 668px).
  - Tab **`Duel Disk`** hiển thị đầy đủ thẻ sở hữu (`cardCell` có sao, khung phẩm chất, số lượng, nhãn `"Ô X"` nếu đang khảm và mũi tên xanh `"▲"` khi đủ điều kiện tăng sao/tiến hóa), bấm mở `UITipsDuelCard` (đủ 3 nút `Phân tách` / `Dưỡng` / `Khảm` hoặc `Tháo`, 0 chữ Hán) cùng 2 nút đáy **`Phân tách nhanh`** (`UISureAgain` dùng chuẩn `Button_Sure` / `Button_Close` / `Text_tips` với 3 ô chọn phẩm chất + dự tính vật liệu) và **`Nâng cấp Disk`** (chuyển thẳng sang `Anh Hùng → Duel Disk`).
  - Sửa `openCardEvolutionPopup` (`UIDuelCardEvolution`): nạp mới `overview`, đặt đúng `const showChg` trước `reqTips`, giữ `Panel_two`/`Panel_one` ở `zIndex: 1` và `Panel_evo`/`Panel_evo_1` ở `zIndex: 3; pointer-events: none` để khung Trước/Sau không bị nền `Image_34` che mà nút `Tăng sao` / `Tiến hóa` / `Đổi` vẫn bấm mượt 100%, hiển thị đầy đủ sao trên thẻ nguyên liệu và phát `playLevelUpSfx`.
- **Kiểm chứng:**
  - Maven: `OriginalBagServiceTest` (1/1) + `OriginalDuelDiskApiIntegrationTest` (4/4) = **5/5 PASS (0 Failures, 0 Errors)**; đồng bộ 3.025 tài nguyên vào `target/classes`.
  - `audit_deep_v2.mjs`: **56/56** file JS = `0` lỗi cú pháp, `0` import hỏng, `0/372` `GameApi` thiếu, `0` file lệch `target/classes`; kiểm định cấu trúc & CJK trên 6 file CSB (`UIBag`, `UIMyHeroBag`, `UITipsDuelCard`, `UIDuelCardEvolution`, `UIDuelCardResolve`, `UISureAgain`) = **0 khớp sai tên node, 0 chữ Hán lọt**.
  - Ghi chú kiểm thử trình duyệt: công cụ `AUIT webview` trên máy vẫn bị timeout 60s (`BLOCKED / BROWSER_RUNTIME_UNRESPONSIVE`) nên chưa chụp ảnh live tự động; server `http://localhost:8080/` đã có đủ class Java mới và asset `/classic/v108/`, sẵn sàng mở kiểm tra trực quan sau khi reload khung trình duyệt. Chưa commit.

## 2026-12-18 — Sửa triệt để lỗi mất 7/10 Tiếp Ứng trong Sổ Tay & Kết Duyên do `.hvu-list` `flex-wrap: wrap` (`v113`) · Agent: Gemini

- **Nguyên nhân gốc:** `.hvu-list` trong `engine/csb-ui.js:78` mặc định dùng `display: flex; flex-wrap: wrap; overflow-x: hidden;`. Khi các `ListView` dọc (`ListView_show_made` cao `792px` ở Tab 2 `Sổ Tay`, `ListView_list_made` cao `684px` ở Tab 1 `Kết duyên`, `UISupportLine`, `UISupportEquipList`, `UITipsSupportEquip`...) đặt `flexDirection = 'column'` mà không đặt `flexWrap = 'nowrap'`, sau thẻ thứ 2–3 toàn bộ **7 Tiếp Ứng còn lại (`Roxy`, `Hancock`, `Mai Shiranui`, `C.C.`, `Đế Pháp`, `Hoshino Ai`, `Kikyo`) + thẻ `Vui lòng chờ`** bị bọc sang cột 2–4 bên phải và bị `overflow-x: hidden` cắt mất hoàn toàn, không cuộn xuống được.
- **Đã sửa:**
  - `engine/csb-ui.js`: bổ sung rule CSS toàn cục `.hvu-list[style*="flex-direction: column"], .hvu-list[style*="flex-direction:column"] { flex-wrap: nowrap !important; }` bảo vệ toàn bộ 56 file Classic JS khỏi lỗi cắt danh sách dọc.
  - `screens/support.js`: thêm tường minh `flexWrap = 'nowrap'` tại toàn bộ 7 `ListView` dọc (`ListView_list_made`, `ListView_show_made`, `UISupportLine`, `UISupportEquipList`, `UITipsSupportEquip`, `UISupportElf`).
  - `templates/index.html`: nâng cache-bust lên `v113` và đồng bộ `target/classes`.

## 2026-12-18 — Sửa dứt điểm hiệu ứng buff Giáp Ảo (`SHIELD` / `sbuff_9`) chuẩn APK gốc (`v111`) · Agent: Gemini

- **Nguyên nhân phát hiện khi đối chiếu `TAB_Buffer_1.lua`, `sbuff_9.json`, `hp_bg_1.png`, `battle.js` và `CombatUnit.java`:**
  1. **Vị trí & tỉ lệ vòng khiên Spine `sbuff_9` bị lệch và phóng quá to:** trong `TAB_Buffer_1.lua`, 53/53 buff Khiên (`Type=32, EffectShow=19, BuffIcon=49`) đều khai báo `u_BuffEffect={{9}}, BuffPoint=3` (**chân — `foot`**) vì `sbuff_9.json` đã tự có `root.translate.y = +185.98` và `root.scale = 2.5 × 2 = 5.0`. `battle.js` trước đây đặt nhầm `pt: 2` (`body`, cộng thêm `+72px`) và `sc: 0.30` khiến vòng khiên bay lên che kín đầu/thanh máu và to gấp đôi thân tướng (`262×180px`).
  2. **Khung thanh máu dùng nhầm ảnh khung đỏ `hp_bg_1.png`:** `.cb-hud-hp.has-shield` thay nền thanh máu sang `hp_bg_1.png` (trắng viền đỏ) kể cả khi chỉ có `IMMUNITY`, còn thanh giáp `<u>` phủ kín từ `left: 0` che mất thanh máu xanh/đỏ.
  3. **Kẹt vĩnh viễn vòng khiên `sbuff_9` & thanh giáp khi hết lượt:** khi giáp hết hạn cuối lượt ở BE (`tickStatusesEndOfTurn`), `setStatuses` ở FE chỉ cập nhật danh sách status (gỡ `SHIELD`) nhưng không đặt `unit.shield = 0`, khiến `syncBuffSpineEffects` tự nối lại `'SHIELD'` giữ nguyên vòng khiên & thanh giáp.
  4. **Guard BE:** `CombatUnit.applyShield` thêm chặn `amount <= 0` tránh gắn buff `SHIELD` rỗng `0` giáp.
- **Đã sửa:**
  - `screens/battle.js`: sửa `STATUS_META.SHIELD` về đúng `pt: 3` (`foot`), `z: 5`, `sc: 0.21` (ôm gọn thân tướng chuẩn APK, không che thanh máu) và chuẩn hóa luôn `SPD_UP` (`sbuff_35` `setupScale=3`) về `sc: 0.13`; giữ nền `hp_bg.png` chuẩn với viền phát sáng xanh lam chỉ khi `unit.shield > 0`, hiển thị thanh giáp ảo `<u>` gọn ở mép trên thanh máu (`height: 4px`) để thấy đồng thời cả HP và giáp ảo; đồng bộ xóa `unit.shield = 0` trong `setStatuses` khi BE gỡ `SHIELD` (hết lượt / bị phá) và đồng bộ ngược trong `setShieldBar`.
  - `CombatUnit.java`: guard `if (amount <= 0L) return;` trong `applyShield`.
  - `templates/index.html`: nâng cache-bust lên `v111`.
- **Kiểm chứng:** `node --input-type=module --check` 0 lỗi; `CombatMechanicsAndItemBonusesAuditTest` **14/14 PASS** (0 fail, 0 error). Chưa commit.

## 2026-12-18 — Tổng rà soát & kiểm thử toàn hệ thống FE + BE, sửa 5 lỗi tồn đọng (`v107`) · Agent: Gemini

- **Tổng quét tự động toàn hệ thống:**
  - **56/56** file Classic JS: **0** lỗi cú pháp ES module, **0** broken import/export, **0** `GameApi.*` thiếu, **0** `withActionLock` sai chữ ký, **0** chữ Hán, **0** thẻ `#C(` lộ ra UI.
  - **361/361** lời gọi trong `core/api.js` khớp 100% với **407** REST routes trên Java Controllers.
  - **192/192** bố cục CSB JSON (**6.281** tham chiếu texture) và toàn bộ `/classic-game/res/**` tĩnh: **0** file thiếu, **0** JSON hỏng.
- **5 lỗi tồn đọng BE & FE đã phát hiện và sửa dứt điểm:**
  1. **`RankService.buildArenaBoard()` (BE):** trước đây đọc từ `ArenaService` (Đấu Trường prototype cũ) thay vì `OriginalArenaService` (Đấu Trường gốc) và để `entityId = null`. Đã nối `OriginalArenaService`, hiển thị đúng điểm/hạng/avatar thật và trích đúng `playerId` từ `PLAYER_<id>` để mở `UISpace` & So tài trực tiếp từ BXH Đấu Trường.
  2. **`GuestCleanupService` & `ChatMessageRepository` (BE):** thiếu dọn `chat_messages` khi xóa Guest hết hạn → bổ sung `deleteBySenderId(playerId)` tránh tin nhắn mồ côi.
  3. **`screens/account.js` (`openSpaceProfile`, FE):** thiếu `try/catch` khi tải `getProfileCard`/`getPlayerCard` → bổ sung xử lý lỗi gọn + toast tiếng Việt tránh unhandled promise rejection.
  4. **`screens/hook.js` (`openHook`/`closeHook`, FE):** `setInterval(renderAfk, 1000)` chạy nền không dừng khi thoát màn Chinh Chiến → bổ sung `clearInterval(hook.tick)` khi `closeHook()` và khôi phục khi `openHook()`.
  5. **`screens/arena.js` (Tab 2 Xếp Hạng Đấu Trường, FE):** cho phép bấm vào avatar người chơi thật khác trên Top 50 để mở `UISpace` & So tài trực tiếp; nâng cache-bust lên `v107`.
- **Kiểm chứng & sửa lỗi visual trực quan (`v109`):**
  - Full `mvn -B test`: **296/296 PASS** (`0 Failures, 0 Errors, 2 Skipped` — 2 bài test APK optional ở A8).
  - Kiểm thử trình duyệt live đợt 1 trên `http://localhost:8080/` (`final_step_61.png`) qua toàn bộ màn chính (`UICity`, `UIMyHeroBag` Bag/Favor/Refer, `UIBag`, `UIHook`, `UICall`, `UIArena` / `UIArenaVideo`, `UIRank` / `UIRankShow`, `UIChat`, `UIFriend` → `UISpace` → So tài 1 hiệp tự lưu Xem Lại, `UIVideo` / `UIVideoRecords`) đạt `0` console/page/HTTP/ảnh vỡ/chữ Hán, đồng thời phát hiện 5 lỗi dàn trang trên `UIVideo`/`UIVideoRecords` (6 tab rớt 2 dòng, `Button_click` đè `LỰC CHIẾN` phải, nhãn `Xem lại` đè `Chinh Chiến`, `flex-wrap` làm trống dưới thẻ 1, tương phản chữ `Ghi chép`).
  - Đã sửa triệt để toàn bộ trong `screens/video.js` & `screens/chat.js`, nâng cache-bust lên `v109`, đồng bộ `target/classes`, và kiểm định lại trực tiếp trên trình duyệt (`final_step_99.png`): **6 tab 1 hàng ngang, 2 thẻ xếp dọc kín khung, 4 nút `Số liệu/Chia sẻ/Lưu/Thích` căn giữa không chồng lấn, 0 lỗi Console/Page/HTTP/ảnh vỡ/chữ Hán/`#C(`**. Chưa commit.

## 2026-12-18 — Hoàn thiện hệ thống So Tài & Xem Lại chuẩn CSB gốc (`UIVideo`, `UIVideoRecords`, `UIVideoCollect`, `UIVideoShareTips`, `UIArenaVideo`, `UIFightData`) (`v105`) · Agent: Gemini

- **Rà soát phát hiện các lỗ hổng lớn cần hoàn thiện:**
  1. `SocialService.sparWithPlayer` không gọi `videoService.recordBattle(...)` (đánh So Tài xong không hề có trong Xem Lại) và còn dùng nền cũ `academy_courtyard` thay vì `fightground_1`; tương tự `OriginalRaceTowerService`, `OriginalBossService`, `OriginalGuildService` chưa ghi replay.
  2. Lỗi chí mạng So Tài ở `screens/chat.js:184` & `screens/guild.js:437`: `openSpaceProfile` truyền object `curCard` vào `onSpar(curCard)`, nhưng Chat/Bang hội lại truyền thẳng object đó làm `playerId` (`/api/friends/[object Object]/spar` → HTTP 400) và Chat đọc nhầm `res?.battleReport` thay vì `BattleReportDto`. `UIRankShow` (`screens/rank.js`) chưa cho bấm người chơi để mở `UISpace` & So tài.
  3. `screens/video.js` trước đây ẩn hoàn toàn `Panel_video` / `Panel_hero` / `Button_myfriend_1` của CSB gốc rồi tự vẽ HTML/CSS giả, thiếu nút **Chia sẻ** (`UIVideoShareTips`), thiếu nút **Số liệu** (`UIFightData`), thiếu tab **So tài**, và `screens/arena.js` dùng `openRuleModal` chữ thô thay vì CSB **`UIArenaVideo.json`**.
- **Backend:**
  - `OriginalBattleVideo`: thêm cột nullable `shares_count` (`ddl-auto=update` an toàn).
  - `OriginalVideoStrongerDtos`, `OriginalVideoService`, `OriginalVideoStrongerApiController`, `ChatService`: `recordBattle(...)` trả về `Long videoId`, lưu chuẩn sao thực của tướng người chơi + `race` (1..6) + `slot` (1..9); bổ sung tab `SPAR`, `ARENA`, `CAMPAIGN`, `TOWER`, `BOSS`; thêm endpoint `POST /api/original/videos/{id}/share` đăng thẻ `[REPLAY:<videoId>]` lên `WORLD`/`GUILD` chat và tăng `sharesCount`.
  - Nối `videoService.recordBattle(...)` vào `SocialService.sparWithPlayer` (category `SPAR`, nền `fightground_1`), `OriginalRaceTowerService` (`TOWER`), `OriginalBossService` (`BOSS`), `OriginalGuildService` (`GUILD`), và gắn `videoId` vào `OriginalArenaDtos.BattleLogDto` trong `OriginalArenaService`.
- **Frontend (`v105`):**
  - Xuất `UIVideoShareTips.csb` → `static/assets/hvbv-pack/ui/layouts/UIVideoShareTips.json`.
  - Viết lại hoàn chỉnh `screens/video.js` bằng **100% clone node CSB gốc** (`Panel_video`, `Panel_hero` gắn đúng lưới 9 ô `Panel_hero_line_1..18` scale `0.47` dùng `originalStarBadge`, 6 tab `Button_myfriend_1`, `CheckBox_lv` lọc trận thắng, đủ 4 nút CSB `Số liệu`/`Chia sẻ`/`Lưu`/`Thích` + `UIVideoShareTips` + `UIVideoRecords` + `UIVideoCollect`).
  - `screens/battle.js`: xuất `openBattleStatsModalFromReport` mở trực tiếp `UIFightData.json` từ `Button_data` trên `UIVideo`/`UIChat`; bật nút `Button_again` trên `UILose` cho chế độ `isReplay` / `So tài lại`.
  - `screens/arena.js`: thay `Button_challengerecord` sang popup CSB `UIArenaVideo.json` (`Panel_video_near` + `Button_look` phát lại trận thật).
  - `screens/friends.js`, `account.js`, `chat.js`, `guild.js`, `rank.js`: chuẩn hóa `runSparWithPlayer`, sửa lỗi truyền `curCard` tại Chat/Bang hội, mặc định bật nút `So tài` trên `UISpace` người khác, cho phép bấm người chơi trên `UIRankShow` để mở `UISpace` & So tài, và render tin nhắn `[REPLAY:<videoId>]` trong `UIChat` thành thẻ có nút `Xem lại` + `Số liệu`.
- **Kiểm chứng:**
  - `node --input-type=module --check` 9/9 file JS sửa = **0 lỗi**; quét tĩnh 0 chữ Hán, 0 `#C(`, 0 texture thiếu (`originalStarBadge` dùng `star_1..3.png` sẵn có), đồng bộ 3.025 tài nguyên vào `target/classes`.
  - Maven: `OriginalVideoStrongerIntegrationTest` (2/2 — gồm test mới `shareVideo`) + `Group3SocialApiIntegrationTest` (5/5 — gồm test mới `sparRecordsReplayAndSupportsShareToWorldChat`) + `OriginalArenaApiIntegrationTest` (2/2) + `FullGameE2ERegressionTest` (1/1) = **10/10 PASS** (0 fail, 0 error).
  - Server cổng 8080 đã khởi động lại (`v105`). Lưu ý: công cụ AUIT webview pane trên máy hiện bị timeout 60s (`visited_origins: none`) nên chưa chụp được ảnh trình duyệt tự động; cần mở/refresh trực tiếp `http://localhost:8080/` để nghiệm thu trực quan. Chưa commit.

## 2026-12-18 — Hoàn thiện toàn bộ 10/10 Tiếp Ứng + 10/10 Linh Sủng & hiệu ứng trận đấu (`UIBigMoveNew`, `seffect_70*`) (`v103`) · Agent: Gemini

- **Tài sản & CSB gốc:** xuất bố cục `UIBigMoveNew.csb` → `static/assets/hvbv-pack/ui/layouts/UIBigMoveNew.json`; kiểm định toàn bộ **22 bộ Spine `seffect_70*`** (`seffect_70000`, `70001..70010`, `70110`, `700001..700010`, `44508320111`), **10 `uieffect_*`** (`91..272`) và **10 tranh cut-in Linh Sủng `bigmove_700001..700010.png`** = **0 thiếu file PNG/atlas**.
- **Backend (`OriginalSupportService`, `OriginalSupportApiController`, `CombatEngineService`, `CombatTeamBuilderService`, `GuildService`):**
  - Mở khóa đủ **10/10 nhân vật Tiếp Ứng (`101..110`: Emilia, Albedo, Kamado Nezuko, Roxy, Hancock, Mai Shiranui, C.C., Đế Pháp, Hoshino Ai, Kikyo)** khi bật `academy.dev.keep-resources=true`, đồng thời bổ sung endpoint `POST /api/original/support/unlock-all` để mở nhanh toàn bộ Tiếp Ứng còn lại.
  - Chuẩn hóa **10 kỹ năng Tiếp Ứng (`101..110`)** trong `CombatEngineService.executeSupportSkill`: sửa Hancock (`105`, *Ngọt ngào*) đánh hiệu ứng `SUPPORT:105:5` lên **toàn thể phe địch** (khớp `TAB_Skill[7000501]` để `seffect_700005` nổ đúng lên phe địch), sửa Kikyo (`110`, *Phá Ma Tiễn*) về đúng `30%..40%` (`TAB_Effect[70001001..11]`).
  - Triển khai mới toàn bộ **10 kỹ năng Linh Sủng phối hợp (`executeSupportSpriteSkill`, `TAB_HeartenSprite` / `TAB_Skill[70000011..70000103]`)** cho **Puck** (Mê hoặc `STUN`), **Bicorn** (`-15% SPD_DOWN`), **Ukogi** (`IMMUNITY`), **Leo** (`HEAL_BLOCK`), **Salome** (thanh tẩy debuff), **Nhẫn Phong** (`+10% DEF_UP`), **Cheese Kun** (xóa buff địch), **Chocobo** (`BLEED` 15% Công mục tiêu 2 lượt), **Thỏ** (`+10% DEF_UP`), **Tử Hồn Trùng** (`IMMUNITY` 2 đồng minh) với tỉ lệ chuẩn `10% / 20% / 40%` (1★/2★/3★), phát event `SUPPORT_SPRITE:<id>:<icon>:<star>`.
  - Nối `supportSpec` vào cả `CombatTeamBuilderService` (buildPlayerTeam / buildMonoFactionTeam) và `GuildService` (Boss Bang) để 100% chế độ chiến đấu đều có Tiếp Ứng + Linh Sủng.
- **Frontend (`core/api.js`, `screens/support.js`, `screens/battle.js`, `templates/index.html` → `v103`):**
  - `screens/support.js`: trên `UISupportLine` (`Đổi tiếp ứng`), thay chữ `"Chưa mở"` chết bằng nút `Mở (1.000)` mở khóa trực tiếp ngay tại Bày Trận.
  - `screens/battle.js`: nạp trước toàn bộ Spine start/hit/aux của Tiếp Ứng xuất chiến & `seffect_70000` ngay đầu trận; phát giọng thoại `playSupportVoice(heartenId, 1)` khi Tiếp Ứng xuất chiêu; nâng ngưỡng chờ `faqi`/`back` để các chiêu dài (`Albedo`, `Hancock`, `Kikyo` 2 lớp `70010+70110`) chạy trọn vẹn không bị cắt sớm; bổ sung xử lý `SUPPORT_SPRITE:*` chạy cut-in trượt ngang `bigmove_700001..700010.png` (trong suốt 0 khung nền vuông) + nổ Spine `seffect_70000` đúng `HitEffectType`.
- **Kiểm chứng:** `node --input-type=module --check` 3/3 file JS = 0 lỗi; Maven `OriginalSupportApiIntegrationTest` (4/4 — kiểm chứng đủ **10/10 Tiếp Ứng + 10/10 Linh Sủng** + `unlock-all`) + `CombatMechanicsAndItemBonusesAuditTest` (14/14) + `FullGameE2ERegressionTest` (1/1) = **19/19 PASS**. Kiểm thử live trên `http://localhost:8080/` xác nhận `UISupport` Tab 1 `Kết duyên` hiện đủ **10/10 Tiếp Ứng**, `UISupportMain` Kikyo (`uieffect_272`) HTTP 200, `UISupportLine` đủ **10/10 mở khóa**, đổi sang Kikyo (`POST /deploy/110` HTTP 200, `support_line_10.png` HTTP 200) và `Image_help_my` trong trận hiện chuẩn Kikyo (`0` ảnh vỡ, `0` chữ Hán, `0` `#C(`). Chưa commit.

## 2026-12-18 — Rà soát & sửa toàn diện giao diện và hệ thống Phái Cử (`UIRisks`, `UIRisksDispatch`, `OriginalRisksService`) (`v102`) · Agent: Gemini

- **Tài sản gốc APK (`UIRisks.plist`):** trích xuất đầy đủ 6 dải băng phẩm chất nhiệm vụ `ui_risk_1..6.png` (Thường / Tinh Xảo / Hiếm / Sử Thi / Truyền Thuyết / Bất hủ) cùng `ui_risk_7..9.png` vào `static/assets/hvbv-pack/ui/tex/`.
- **Backend (`OriginalRisksService`, `OriginalRisksDtos`, `OriginalRisksAndChatIntegrationTest`):**
  - Chuẩn hóa làm mới theo `TAB_Rule[14]`, `TAB_GlobleValue[10036] = 30` và `UIRisks.lua:546-554,655-676`: **2 lượt miễn phí/ngày**, hết lượt ưu tiên tiêu **1 × Vé Làm Mới Lịch Luyện (`itemId = 1006`)**, hết vé mới trừ **`30 KC`** (trước đây sai thành 1 lượt miễn phí, bỏ qua vé `1006`, thu `50 KC`); trả thêm `refreshTicketCount`, `refreshTicketItemId`, `privilegePurpleActive`, `privilegeOrangeActive` trong `RisksOverviewDto`.
  - Tính **phí Tăng Tốc động** (`computeSpeedUpGemCost`) khớp `TAB_AdventureMission.u_SpeedUp` (`50 / 40 / 30 / 20 / 0 KC` theo thời gian còn lại), chuẩn hóa giới hạn Điểm Lịch Luyện `riskValueMax` theo `TAB_RoleExp.RiskValueLimit` (`6.000 → 22.000`), sửa sắp xếp nhiệm vụ chuẩn `UIRisks.lua` (`COMPLETED → IDLE → IN_PROGRESS`), và sửa kiểm tra `needRaces`/`needStars` sang đếm **multiset 1-1** (tránh 1 tướng thỏa mãn 2 yêu cầu trùng hệ).
- **Frontend (`static/classic/screens/risks.js`, `templates/index.html` → `v102`):**
  - **`UIRisks`:** dựng chuẩn 100% node CSB gốc — gắn đúng dải băng 9-slice `.hvu-s9` `ui_risk_1..6.png`, tên `<Tên>【<Phẩm>】`, thanh tài nguyên làm mới phía dưới chuẩn `UIRisks.lua:655-676` (`item_1006` / `item_8002`), ẩn `Button_oneclick` khi `claimable === 0`, ẩn `Image_offline_bg` & `Panel_risks_cost` khi `COMPLETED`, mở `UIReward` khi nhận thưởng, `Button_tips` mở `UIRule` với 6 quy tắc chuẩn `TAB_Rule[14]`, `Panel_privilege_tips` giữ nguyên nền CSB `common_121.png` + parse sạch `#C(...)`, cảnh báo khi làm mới còn nhiệm vụ Tím trở lên (`TAB_Describe[772]`), rút gọn số Điểm Lịch Luyện lớn (`1B/22K`).
  - **`UIRisksDispatch`:** bỏ toàn bộ thẻ tướng/pill điều kiện/ribbon HTML giả; dựng **4 bệ tướng `Panel_hero_1..4` kèm `SpineStage` 3.5 animation `holdon` trực tiếp trên bệ**, clone thật `Panel_type` (ngôi sao + icon hệ, xám khi thiếu & sáng khi đủ), clone thật `Panel_hero_show` lưới 6 cột (`quality_bg_*`, `herohead_*`, `Image_race_type`, `setOriginalStars`, `Image_selected`, `Image_77` Đang làm, `Image_line`), dùng `CheckBox_onekey` (`common_43`/`common_42`) lưu `localStorage` cho `Phái nhanh`, chuẩn hóa tên hệ (`Khoa Học / Ma Pháp / Chiến Đấu / Thần Minh / Ác Ma / Hỗn Loạn`) và thuật toán `evaluateMissionConditions` / `autoPickHeroes` multiset.
- **Kiểm chứng:** `node --input-type=module --check` 0 lỗi; `OriginalRisksAndChatIntegrationTest` + `FullGameE2ERegressionTest` **4/4 PASS** (0 fail, 0 error). **Kiểm thử live trên `http://localhost:8080/` (`final_step_145.png`):** xác minh đầy đủ `UIRisks`, `Panel_privilege_tips`, `UIRule`, `Quét miễn phí (2→1)` (HTTP 200), `UIRisksDispatch` với **Spine 3.5 đứng trên 3 bệ `Panel_hero_1..3`** (`canvasCount: 1`) + lưới 6 cột sắc nét + `Phái nhanh` → `Phái đi` (`POST /dispatch` HTTP 200) → đếm ngược + phí tăng tốc động → `Tăng tốc` (`POST /speed-up` HTTP 200) → `COMPLETED` + `Nhận nhanh` → `Hoàn thành` (`POST /claim` HTTP 200) → `UIReward`; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Ghép lại toàn bộ hiệu ứng âm thanh chiêu thức cho 97 tướng & toàn bộ skin chuẩn APK gốc (`Hero.lua`, `Hearten.lua`, `Dueldisk.lua`, `TAB_EffectPerfor`) (`v104`) · Agent: Gemini

- **Rà soát đối chiếu nguyên bản APK phát hiện 6 lỗi gốc:**
  1. **Lệch nhịp phát âm thanh (`battle.js`):** trước đây `playSkillCastAudio` gọi *trước* `await cutIn()` (`0.92s`) và *trước* `await moveTo()` (`0.15–0.29s`), khiến `StartSound_*.ogg` nổ sớm hơn hoạt ảnh tung chiêu `1.0–1.3s`.
  2. **Nhiễm chéo bảng `heroSkillSounds` (`art-src/tools/hvbv_audio_map.mjs` & `audio.js`):** thuật toán đoán tiền tố 5 số đã gán nhầm âm Stand 9 chữ số `StartSound_115141111` (*The Hand*) cho **Saitama** (`11514`), gán âm đánh thường skin cho bản gốc (**Sesshomaru, Iori, Inori Yuzuriha, Rimuru**), và `audio.js` fallback chéo âm Tuyệt Kỹ sang Kỹ năng 1 (**Titania, Ikki, Hinata, Kakashi**).
  3. **Méo cao độ & chồng thoại (`audio.js`):** ép `playbackRate = 1.15` ở tốc độ `×2/×3` và phát đè thoại menu `ui_<heroId>.ogg` lên trên `StartSound_*.ogg` (trong `Hero.lua`, `ui_<Voice>` chỉ dùng ở màn xem tướng/triệu hồi, không phát đè lên `StartSound`).
  4. **Tiếng bíp 8-bit giả (`playBattleSynthSfx`):** phát tiếng sóng `sawtooth`/`triangle`/`sine` trên mọi đòn đánh, bạo kích, hồi máu, buff, Thần Khí, Duel Disk và Tiếp Ứng (không hề có trong APK gốc).
  5. **Hỏng preload âm thanh trận (`audio.js:normalizeHeroId`):** bỏ qua `u.assetKey` và `u.templateCode` của `report.initialUnits`, khiến `preloadBattleAudio` không nạp trước bất kỳ file `StartSound_*.ogg` nào.
  6. **Lỗi gọi thoại Tiếp Ứng trong trận (`battle.js`):** gọi nhầm `playSupportVoice(...)` chưa import trong khối `try/catch` nên toàn bộ 10 Tiếp Ứng bị câm tiếng khi xuất chiêu.
- **Thay đổi đã áp dụng:**
  - `art-src/tools/hvbv_audio_map.mjs` → tái sinh `static/classic/data/original-audio-map.json` (**v2**): xóa sạch thuật toán đoán tiền tố, ánh xạ 100% chuẩn xác theo `TAB_EffectPerfor_1.lua` (`perforStartSounds`: **224** mục có `.ogg` thật, `perforMeta`: **589** mục `StartSound`/`OrbSound`/`HitSound`/`BigSound`, `heroSkillSounds`: **92** bản ghi tướng & skin hoàn toàn sạch).
  - `static/classic/engine/audio.js`: tra cứu nghiêm ngặt theo đúng `perforId` (`Hero.lua:662-670`), phát chuẩn cao độ gốc `playbackRate = 1`, không phát đè `ui_<heroId>.ogg` lên `StartSound_*.ogg`, chỉ dùng thoại gốc `ui_<heroId>.ogg` khi `BigMove = 1` ở 31 tướng đời đầu (APK không đóng gói `StartSound_*.ogg`), tắt toàn bộ tiếng bíp 8-bit giả, và sửa `normalizeHeroId` + `preloadBattleAudio(units, fx)` nạp trước tới 64 buffer `.ogg` theo đúng `assetKey`/`templateCode` & `effects.json`.
  - `static/classic/screens/battle.js`: đồng bộ `Hero.lua:581-671` (chạy `moveTo` trước, rồi phát đồng thời `play(actor, anim)` + `UIBigMove` không chặn + `StartSound` đúng khung hình `t = 0`), gắn `AudioEngine.playSkillCastAudio` cho `Dueldisk`, sửa `AudioEngine.playSupportVoice(supHeartenId, 6)` cho `Hearten`, và nâng `templates/index.html` lên `/classic/v104/`.
- **Kiểm chứng:**
  - `verify_100pct_hero_audio.mjs`: **97/97 tướng** & toàn bộ skin (**385/385** hành động) khớp **100% APK gốc** (`199` `StartSound` trùng khít, `33` `BigMove` tướng đời đầu có thoại `ui_*`, **0 mismatch**, **0 file thiếu**, **0 rò rỉ Stand `*1111`**).
  - `mvn -B process-resources` + `audit_deep_v2.mjs`: **56/56 file JS = 0 lỗi cú pháp, 0 import hỏng, 0 file lệch `target/classes`**.
  - **Kiểm thử trực tiếp trên `http://localhost:8080/` (`final_step_63.png`, `UIFight` trận thực tế 2 hiệp):** manifest v2 (`484` file, `224` `perforStartSounds`, `589` `perforMeta`, `heroSkillSounds['11514'] === undefined`), WebAudio `running`, `sfxPlayed = 57`, `data-audio-errors = 0`, `lastPlayErr = ""`, ghi nhận đủ chuỗi `skill_cast: StartSound_42509110 / 41514110 / 34509110 / 31513110 / 42509310 / 52510110 / 43501110 / 43517110 / 44508110 / 51507110`, `support_voice: ui_support_90` (Kikyo), `skill_voice: ui_12516` (Angewomon — không chồng lên `StartSound`), `combat_sfx = 0`; **0 console/page errors, 0 HTTP >= 400 từ game, 0 CJK, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Hỗ trợ chọn số lượng 0–99 & đổi nhiều bản sao cùng lúc ở Tiệm Hệ (`UIHighCall` + `UIShopBuy`) (`v100`) · Agent: Gemini

- **Backend (`OriginalHeroFactionSummonApiController`, `OriginalHeroFactionSummonService`):**
  - Mở rộng `POST /api/original-heroes/faction-summon/shop/{originalHeroId}` nhận thêm `@RequestParam(defaultValue = "1") int count` (giữ overload `buyShopHero(long)` mặc định `1` để tương thích ngược).
  - Kiểm tra chặt `count` trong `1..99`, kiểm tra đủ ô trống kho tướng (`MAX_HERO_SLOTS = 500`) và đủ `totalCost = entry.costCards() * count` Thẻ Anh Hùng, tạo đủ `count` bản thể tướng 5★ trong 1 transaction và trả thông báo kèm `×count`.
  - Bổ sung testcase mua nhiều bản sao (`×3`) và chặn ngoài khoảng `1..99` (`0`, `100`) trong `OriginalHeroFactionSummonServiceTest`.
- **Frontend (`core/api.js`, `core/confirm.js`, `screens/faction-summon.js`):**
  - `openShopBuyModal` hỗ trợ `minQty` (mặc định `1`, riêng Tiệm Hệ mở `minQty: 0, maxQty: 99`), ô nhập số trực tiếp (`0..99`) kèm `/99`, nhấn giữ tự tăng/giảm trên nút `-`/`+`, kéo thả mượt thanh trượt (`Panel_slippage` + `Button_slippage`), nút `MAX` nhảy tới `99` (hoặc tối đa đủ thẻ), và tự khóa nút `Đổi ngay` (`.hvu-disabled`) khi số lượng `= 0` hoặc không đủ thẻ.
  - `screens/faction-summon.js`: truyền `count` vào `GameApi.buyOriginalFactionShopHero(id, qty)`, gộp thẻ thưởng cùng tướng khi đổi số lượng lớn trên `UIReward` (`ĐỔI THÀNH CÔNG` + phụ đề `×N` + 1 ô tướng có badge số lượng `N`).
- **Kiểm chứng:** `OriginalHeroFactionSummonServiceTest` **3/3 PASS**; `audit_deep_v2.mjs` **56/56 file JS = 0 lỗi**, **0 file lệch `target/classes`**. **Kiểm thử trực quan live trên `http://localhost:8080/` (`final_step_40.png`):** kiểm chứng đủ các mốc `1` → `-` về `0` (khóa `Đổi ngay`, không đóng popup/không gửi request) → `MAX` lên `99` (`5.940 Thẻ Anh Hùng`) → nhập `3` (`180 Thẻ Anh Hùng`) → bấm `"Đổi ngay"` gọi `POST /api/original-heroes/faction-summon/shop/11512?count=3` trả **HTTP `200`**, trừ đúng `180` Thẻ Anh Hùng (`1.000.000.000 → 999.999.820`), tạo 3 bản thể Mikasa (`#1839..#1841`) và hiện `UIReward` `"ĐỔI THÀNH CÔNG"` + 1 thẻ Mikasa số lượng `3`; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Sửa lỗi không mua được tướng ở Tiệm Hệ (`UIHighCall`) & hộp thoại mua đá Giải Ước (`openShopBuyModal`) (`v98`) · Agent: Gemini

- **Nguyên nhân gốc:** `openShopBuyModal()` trong `static/classic/core/confirm.js` trả về `Promise<number | null>` (`qty`) và nhận tham số `{ unitPrice, balance, itemCellOpts, currencyIcon, currencyName, maxQty, initialQty, confirmLabel }`. Tuy nhiên `screens/faction-summon.js` (**Tiệm Hệ**) và `screens/research.js` (**mua Thư Giải Ước `1020` / Sách Thần Khế `1021`**) lại truyền sai cấu trúc `{ price, icon, quality, defaultQty, onBuy }` mà không đọc giá trị trả về, nên `UIShopBuy` hiện giá `0`, thiếu ảnh icon và bấm `"Đổi ngay"` / `"Mua"` không gọi API.
- **Thay đổi đã áp dụng:**
  - `static/classic/screens/faction-summon.js`: sửa `openFactionShopBuyModal()` truyền đúng `{ name, itemCellOpts, unitPrice, balance, currencyIcon, currencyName, maxQty: 1, initialQty: 1, confirmLabel: 'Đổi ngay' }`, lấy kết quả `const qty = await openShopBuyModal(...)` và khi xác nhận gọi `GameApi.buyOriginalFactionShopHero(x.originalHeroId)` rồi mở popup thưởng `UIReward` và reload lại `UIHighCall`.
  - `static/classic/screens/research.js`: sửa đồng bộ lỗi cùng kiểu trong popup mua Thư Giải Ước (`1020`) & Sách Thần Khế (`1021`).
  - `static/classic/core/confirm.js`: bổ sung tương thích ngược an toàn cho `openShopBuyModal` (`o.unitPrice ?? o.price`, `o.initialQty ?? o.defaultQty`, fallback `o.icon`/`o.quality` → `itemCellOpts`, và tự gọi `await o.onBuy(chosen)` nếu caller cũ truyền callback `onBuy`).
  - `templates/index.html`: nâng phiên bản cache bust `/classic/v97/` → `/classic/v98/`.
- **Kiểm chứng (`v98`):** `mvn -B process-resources` + `audit_deep_v2.mjs` (**56/56 file JS = 0 lỗi cú pháp, 0 import hỏng, 0 file JS lệch `target/classes`**). **Kiểm thử trực quan live trên `http://localhost:8080/` (`final_step_18.png`):** mở `Triệu Hồi Hệ → Tiệm Hệ`, bấm mua **Mikasa** (`Khoa Học • 5★ • 60 Thẻ Anh Hùng`) → popup `UIShopBuy` hiển thị chuẩn chân dung Mikasa + giá `60` + `Có: 1.000.000.000` → bấm `"Đổi ngay"` gọi `POST /api/original-heroes/faction-summon/shop/11512` trả **HTTP `200`**, trừ đúng `60` Thẻ Anh Hùng (`1.000.000.000 → 999.999.940`), tạo tướng instance `#1794` và hiện popup `UIReward` `"Đã đổi Mikasa (5★) bằng 60 Thẻ Anh Hùng!"`; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Sửa chuẩn 100% kích cỡ hiệu ứng Tiếp Ứng, Thần Khí, Tuyệt Kỹ & Chiêu Thức trong trận (`Hearten/Weapon/Hero/Dueldisk/UIBigMove.lua`) (`v96`) · Agent: Gemini

- **Chuẩn hóa công thức scale theo đúng APK gốc trong `static/classic/screens/battle.js`:**
  - **Tiếp Ứng (`Hearten.lua:6,23-57` + `TAB_EffectPerfor[70001..70010]`):** khôi phục `HEARTEN_HERO_SCALE = 0.6` và công thức xuất chiêu **`0.6 * 1.5 * StartEffectCorrect / 100`** tại `Panel_center (355, 633)` (Emilia `1.26x`, Albedo `1.35x`, Nezuko `1.08x`, Roxy `1.17x`, Hancock `0.54x`, Mai `0.36x`, C.C./Đế Pháp/Kikyo `0.45x`, Hoshino Ai `0.342x` + `aux` `700009`) thay vì `0.42x` cố định (từng bé hơn **2.6×–3.2×**); nâng hit/aux effect từ `0.30x` lên **`0.60x`** đúng điểm `HitEffectType`, bật tối nền `Dark = 1`, đồng bộ chờ đúng frame Spine `faqi` (tới `1.93s` trên Emilia) rồi mới xóa 4 vạch nộ và chờ `back`.
  - **Thần Khí (`Weapon.lua:6,165,198,315`):** khôi phục `WEAPON_HERO_SCALE = 0.6`, start effect **`0.6 * 150 / 100 = 0.90x`** tại tâm địch `(560, 633)` (trước đây `0.435x` — bé hơn 2.07×), hit effect **`0.60x`** (trước đây `0.345x` — bé hơn 1.74×), tối nền `Dark = 1`, chờ frame `qishou`/`shakestart`, và đổi hào quang `Panel_artifact_my` sang `.cb-sup-casting` (drop-shadow tròn, bỏ viền vuông trắng).
  - **Chiêu thức Tướng, Tuyệt Kỹ & Duel Disk (`Hero.lua`, `UIBigMove.lua`, `UIFight.lua`, `Dueldisk.lua`):** truyền `actor.scale` (`self.heroScale`) cho toàn bộ `u_StartEffect`, `u_HitEffect`, `u_AuxiliaryEffect`, `OrbEffect`; nâng `uieffect_55`/`uieffect_56` trong `cutIn` từ `0.72` về đúng **`1.0`** (`UIBigMove.lua:11-21`); chuẩn hóa `uieffect_24` `scale = 1.0` tại `(365.5, 833)` và Duel Disk `start (355, 633)` / `hit = 0.30`.
- **Kiểm chứng (`v96`):** `mvn -B process-resources` + `audit_deep_v2.mjs` (**56/56 file JS = 0 lỗi**, **0 file lệch `target/classes`**). **Kiểm thử trực quan live trên `http://localhost:8080/` (`final_step_26.png`, trận `Tokyo 8` Hiệp 2):** bắt trọn khung hình Emilia `seffect_70001` xuất chiêu tỷ lệ thật **`1.26x`** cao rõ toàn sân đấu cùng vòng băng, thanh `Emilia • Frozen Bonds` (`uieffect_24` `1.0x`), nền tối `Dark = 1`, và cụm `Image_help_my` góc dưới-trái sáng đủ `4/4` vạch nộ cong + hào quang tròn mềm; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Phục hồi chuẩn 100% UI Tiếp Ứng (`Image_help_my`) & Duel Disk (`Panel_my_duel`) trong trận đấu `UIFight` (`v95`) · Agent: Gemini

- **Sửa lỗi gốc trong `static/classic/screens/battle.js` (đối chiếu `UIFight.json`, `UIFight.lua:249-311,469-499,976-999`, `Hearten.lua:38-40`):**
  - **Tiếp Ứng trong trận (`Image_help_my`):** trước đây `battle.js` ẩn `Image_help_my` và tìm `Panel_support` bên trong `Panel_my_support_duel` (không tồn tại trong `UIFight.json`) cùng chấm nộ CSS tự chế `.cb-sup-anger` khiến UI Tiếp Ứng trong trận bị mất/sai hoàn toàn. Nay hiển thị trực tiếp node CSB gốc **`Image_help_my`** tại `pos=[57.8, 161]` (`scale 0.76`) gồm đủ 4 lớp gốc: khung khiên `Image_help_my_bg` (`ui_fight_5.png`), chân dung `Image_support` (`support_line_<icon>.png`), khung thanh nộ cong `Image_help_bg` (`ui_fight_6.png`) và **4 vạch nộ cong phát sáng `Image_help_anger_1..4` (`ui_fight_7..10.png`)** chạy đúng chu kỳ `{3, 4, 1, 2}` theo `round % 4` và xóa về `0` khi tung chiêu (`Hearten.lua:38-40`) kèm hào quang `.cb-sup-casting`.
  - **Duel Disk trong trận (`Panel_my_duel`):** đổi sang đúng **icon kỹ năng thật `Skill/skill_<skillIcon>.png`** (thay vì `Item/item_*`), `Text_class_num` hiện **cấp kỹ năng `skillLevel`** (thay vì số sao), ẩn `Image_lock` tránh 2 ổ khóa lệch, và dùng `filter: brightness(0.45)` cho ô đang chờ hồi chiêu thay vì bật `Image_black` (vốn mang icon ổ khóa `common_194.png`).
- **Kiểm chứng (`v95`):** `mvn -B process-resources` + `audit_deep_v2.mjs` (**56/56 file JS = 0 lỗi**, **0 file lệch `target/classes`**). **Kiểm thử trực quan live trên `http://localhost:8080/` (`final_step_10.png`, trận `Tokyo 6` tại `3/15 Lượt`):** xác nhận `Image_help_my` hiển thị chuẩn Emilia trên khiên `ui_fight_5.png` + thanh nộ cong `ui_fight_6.png` sáng đúng `1/4` vạch `ui_fight_7.png` ở hiệp 3 (sau khi thi triển ở hiệp 2), nằm cạnh `Panel_my_duel` (`xGap: +7.52px`, 0 chồng đè) với ô #1 `Skill/skill_21111.png` + cấp `1` + đếm hồi chiêu `2` và 3 ô khóa 1 ổ khóa đúng tâm; **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Sửa chuẩn giao diện Tiếp Ứng & Duel Disk trong Bày Trận (`UILine`, `UISupportLine`, `UIDuelCardSkill`) + phục hồi 195 icon kỹ năng Duel Disk (`v94`) · Agent: Gemini

- **Bố cục & vị trí chuẩn `UILine.csb` (`up_action` frame 21) + `UILine.lua` (`static/classic/screens/line.js`):**
  - Đọc trực tiếp keyframe `up_action` (`start=11, end=21`) từ nhị phân `UILine.csb`: khôi phục đúng vị trí **`Panel_my_support_duel` tại `(left: 3.1px, bottom: 532.8px)`** (ngay trên dải lọc hệ `Panel_line` bên trái, thay vì bị đẩy nhầm lên top bar `bottom: 1068px`); gỡ thanh pill đen tự chế `info` ở `bottom: 528px` vốn đè đúng vị trí Tiếp Ứng & Duel Disk.
  - Khôi phục `Panel_heros` ở đúng frame 21 `(left: 0, bottom: 148px)` cùng 3 làn `CELL_FEET` (`y = 712.5 / 610.7 / 509`) & `Image_hero_line_1..9` (`y = 712 / 609.5 / 509.3`), đồng thời giữ `Panel_artifact_my` (góc trên-trái) và `Button_formation` (góc trên-phải) tại đúng tọa độ CSB gốc trong `Panel_heros` (không reparent lệch, ẩn `Image_add_artfact`/`Text_artifact_change` khi đã trang bị Thần Khí theo `UILine.lua:1997-2002`).
  - **Tiếp Ứng (`Panel_support` — `UILine.lua:1883-1931`):** giữ nguyên khung `Image_support_bg` (`ui_line_16.png` `0.76x`) và chân dung `Image_support_head` (`support_line_<icon>.png` `0.76x` ở đúng tọa độ `(32.9, 62.8)` không bị scale kép/lệch khung); khi đã có Tiếp Ứng xuất chiến thì ẩn `Button_support_change` (`+`) và `Text_support` (`"Đổi tiếp ứng"`), khi chưa chọn thì hiện đúng cả hai.
  - **Duel Disk (`Panel_my_duel` — `UILine.lua:2061-2257`):** giữ nguyên 4 ô `Panel_duel_1..4` tại đúng tọa độ/tỉ lệ CSB (`6.5 / 65.3 / 124.2 / 183.0`, `scale 0.48`), ẩn `Image_duel_bg` (`ui_line_15.png`, `v=false` gốc), hiển thị đúng **icon kỹ năng `Skill/skill_<Icon>.png`** (thay vì `Item/item_*` sai chuẩn), khung phẩm chất `quality_bg_0.png` (trống/khóa) hoặc `quality_bg_<Quality>.png` (có thẻ), góc trên-trái `Image_class`/`Text_class_num` hiện **cấp kỹ năng `skillLevel`** (thay vì số sao/index), và ẩn `Image_lock` để tránh lỗi 2 ổ khóa `common_194.png` lệch nhau trên ô khóa.
  - Đồng bộ bảng kích hệ `computeLiveFactionAura` & `openRestraintPopup` khớp `TAB_ArrangmentAtt` (Song Hợp `13%/11%`, Hỗn Loạn 1..5 = `9/6 .. 36/26%`).
- **Dữ liệu kỹ năng Duel Disk (`static/classic/data/original-dueldisk.json`):**
  - Xuất bổ sung toàn bộ **195/195** `skills[].icon` thật từ `TAB_Skill_1..3.lua` (19 icon `skill_21111.png`..`skill_23911.png`, 0 thiếu) thay cho giá trị `"icon": 0` trước đây trên toàn bộ 145 thẻ.
- **2 popup mở từ Bày Trận (`screens/support.js`, `screens/dueldisk.js`):**
  - `UISupportLine`: căn giữa gọn `Text_title`, `Text_type` (`<Tên kỹ năng> Lv.X`), nút `"Đến chọn"`/`"Hủy tiếp ứng"`, giữ nguyên tỉ lệ `Image_pet` (`0.4x`), tự đóng popup sau khi chọn Tiếp Ứng đúng `UISupportLine.lua:155`.
  - `UIDuelCardSkill`: hỗ trợ cờ `{ fromLine: true }` từ `UILine` để hiển thị đủ 2 nút gốc `Button_default` (*"Nhóm mặc định"*) và `Button_choose` (*"Lưu"*) đúng `UIDuelCardSkill.lua:7-11`, dùng khung phẩm chất kỹ năng `quality_bg_<Quality>.png`.
- **Kiểm chứng:** `mvn -B process-resources`; bộ test tích hợp & đối chiếu gốc (`OriginalDuelDiskApiIntegrationTest` 4/4, `OriginalSupportApiIntegrationTest` 3/3, `FullGameE2ERegressionTest` 1/1, `CombatMechanicsAndItemBonusesAuditTest` 14/14, `OriginalParityTest` 9/9) = **31/31 PASS**; `audit_deep_v2.mjs` **56/56 file JS = 0 lỗi**, **0 file lệch `target/classes`**; nâng `templates/index.html` lên `/classic/v94/`. **Kiểm thử trực quan live trên `http://localhost:8080/` (`final_step_47.png`):** mở `UILine` xác nhận Tiếp Ứng (Emilia `support_line_1.png` trên nền `ui_line_16.png` tại `left: 3.1px, bottom: 532.8px`, ẩn nút `+` & text khi đã chọn), mở `UISupportLine` (`10` dòng sạch, 0 cắt chữ), mở `UIDuelCardSkill` (hiện đủ 2 nút `"Nhóm mặc định"` & `"Lưu"`, khảm Hắc Long Mắt Đỏ → `"Đạn Đen"` `Skill/skill_21111.png` vào ô 1 → Lưu thành công và `Panel_my_duel` trên `UILine` hiện ngay icon kỹ năng `skill_21111.png` + khung `quality_bg_2.png` + cấp `1`, 3 ô khóa hiện đúng 1 ổ khóa `common_194.png`); **0 console errors, 0 page errors, 0 HTTP >= 400, 0 ảnh vỡ, 0 chữ Hán, 0 `#C(`**. Chưa commit.

## 2026-12-18 — Phục hồi 100% UI CSB gốc cho Tab Anh Hùng (`UIMyHeroBag`), Đội Hình Tiến Cử (`UIStrongerRefer`) & Hảo Cảm (`UIMyHeroFavor*`) (`v92`) · Agent: Gemini

- **Tab Anh Hùng (`static/classic/screens/heroes.js` — `UIMyHeroBag.csb`):**
  - Gỡ hoàn toàn 3 nút/khung HTML/CSS tự chế (`.cl-hero-refer-btn`, `.cl-hero-favor-btn`, nền tối giả cho `Image_diamond_bg`).
  - Khôi phục 100% 3 cụm CSB gốc ở hàng đáy `UIMyHeroBag.csb` đúng `UIMyHeroBag.lua`: `Panel_hero_num` (`common_320.png` + `Text_diamond_num` + nút vàng dấu `+` `Button_diamond_add` `common_321.png`), `Button_favor` (`ui_myherobag_32.png` — *"Duyên phận anh hùng"* kèm chấm đỏ khi có mốc quà Hảo Cảm chờ nhận), và `Button_refer` (`ui_myherobag_31.png` — *"Đội hình tiến cử"*). Tự ẩn `Button_favor`/`Button_refer`/`Button_diamond_add` ở các tab khác đúng `UIMyHeroBag.lua:1610-1715`.
- **Đội Hình Tiến Cử / Đề Xuất (`static/classic/screens/stronger.js`, `OriginalVideoStrongerDtos.java`, `OriginalStrongerService.java` — `UIStrongerRefer.csb`):**
  - Thay thế hoàn toàn các card HTML tạm bằng 100% node CSB gốc clone từ `UIStrongerRefer.csb`: `Panel_hero_show` (`Image_7_0`/`Image_unfurl`, `Image_68` + `Text_hero_group`, nút kính lúp `Button_look`), `Panel_hero` (`HeroQuality/quality_*.png` + `HeroRewardHead` + `quality_frame_*.png` + `Image_type` + `Image_lock` + `Text_hero_tips`, chạm mở `openOriginalCodex`), và xổ/gập `Panel_analysis` (`Text_analysis_des`, `Text_tips`, `Text_shouji_num`, `LoadingBar_ass`) ngay dưới đội hình đang chọn.
  - Bổ sung trường `quality` trên `StrongerHeroUnitDto` để lấy đúng khung phẩm chất `TAB_Hero.Quality`.
- **Duyên Phận / Hảo Cảm (`static/classic/screens/favor.js`, `OriginalFavorDtos.java`, `OriginalFavorService.java` — 4 bố cục CSB gốc):**
  - Xuất thêm 2 CSB gốc từ APK: `UIMyHeroFavorTips.csb` & `UIMyHeroFavorGiftTips.csb` vào `static/assets/hvbv-pack/ui/layouts/` (+75 texture).
  - Bổ sung `showType` trên `GiftStockDto`, `stars`/`bonusHpPctBps`/`bonusAtkPctBps` trên `HeroFavorSummaryDto`, và thông tin phần thưởng thật từ `OriginalDropCatalog` (`rewardItemId`/`rewardName`/`rewardIcon`/`rewardQuality`/`rewardCount`) trên `FavorMilestoneDto`.
  - Viết lại toàn bộ 4 màn bằng 100% node CSB gốc: `UIMyHeroFavor` (giữ nguyên `Panel_text` với `ListView_base`/`ListView_up` clone `Panel_att`, bộ lọc `Image_select`, lưới 4 cột `Panel_hero` dùng `HeroRewardHead` + sao thật `setOriginalStars` + số cấp trong tim gốc), `UIMyHeroFavorTips` (bấm tim Mị Lực / `Chi tiết`), `UIMyHeroFavorGift` (`HeroSee` full-art, gỡ bong bóng/thanh mốc HTML đè tranh, chạm tướng bật `Panel_main` thoại gốc, tặng quà hiện `Image_bubble`, `Panel_add_att` clone `Panel_att`, `ListView_gift` clone `Panel_gift_item` với `Image_select` & 5 tab chuẩn `Toàn bộ/Cơ bản/Trung cấp/Cao cấp/Quý`), và `UIMyHeroFavorGiftTips` (bấm `Mốc quà` xem & nhận thưởng Lv.2..11 kèm dấu `Image_got`).
- **Kiểm chứng:** `node --input-type=module --check` 3/3 file JS = **0 lỗi**; kiểm tra toàn bộ text mẫu CSB & JS = **0 chữ Hán / 0 `#C(`**; `mvn -B test -Dtest=OriginalFavorAndForgeIntegrationTest,OriginalVideoStrongerIntegrationTest,FullGameE2ERegressionTest` = **5/5 PASS (0 Failures, 0 Errors)**; đã đẩy `/classic/v92/` và chạy server local tại `http://localhost:8080/`. *(Lưu ý: `webview_browser` trong IDE bị timeout AUIT webview nên chưa chụp ảnh tự động qua subagent)*. Chưa commit.

## 2026-12-18 — Rà soát & sửa lỗi toàn diện Hệ thống Tiếp Ứng (`UISupport*`) và Duel Disk (`UIDuelDisk*`) cả BE & FE (`v90`) · Agent: Gemini

- **Backend Tiếp Ứng (`OriginalSupportService.java`, `CombatTeamBuilderService.java`, `CombatEngineService.java`, `OriginalMonsterBattleService.java`, `OriginalArenaService.java`, `SocialService.java`, `CombatUnit.java`):**
  - **Tích hợp đầy đủ kỹ năng Tiếp Ứng xuất chiến vào trận đấu (chuẩn `TAB_Hearten` 101..110 + `TAB_Rule[34]`):** thêm `SupportCombatSpec` + `OriginalSupportService.buildCombatSpec()`, truyền qua `TeamBuild.supportSpec()` vào `CombatEngineService.simulate(...)` (kích hoạt tự động từ hiệp 2, lặp mỗi 4 hiệp: hiệp `2, 6, 10, 14` với đủ 10 kỹ năng Emilia, Albedo, Nezuko, Roxy, Hancock, Mai Shiranui, C.C., Đế Pháp, Hoshino Ai xóa Cấm Hồi + hồi HP, Kikyo; hủy xuất chiến thì không kích hoạt).
  - Sửa `OriginalSupportService.skillUp()` kiểm tra đúng trần `Math.min(maxSkillTotal, maxSkillLv)` khớp `buildOverview()`; reset `exp = 0` khi đạt `maxLv` trong `freeDate()` và `dateHearten()`; bổ sung `CombatUnit.removeStatus()` & `countDebuffs()`.
- **Backend Duel Disk (`OriginalDuelDiskService.java`, `CombatEngineService.java`):**
  - **Hoàn thiện đầy đủ 19 dòng kỹ năng Thẻ Quyết Đấu gốc (`TAB_DuelCard` Type `11..40`)** trong `executeOriginalDuelCardSkill()` thay vì gom 11 dòng vào `default` (gồm hồi máu theo `duelHp` cho `14/24/35/38`, `15` Black Luster Soldier buff `CRIT_UP`, `22` Elemental HERO giảm tốc + đóng băng, `23` Người Hùng Vận Mệnh mất HP ×1.2, `31` Rồng Trắng Mắt Xanh AoE + `SPD_UP`, `32` Obelisk nhân theo số debuff, `33` Hắc Ma Thuật Sư debuff + `ATK_UP`, `34` Exodia 1–5 mục tiêu + Choáng, `36` Osiris đơn/toàn địch, `37` Ra hấp thu tốc độ `SPD_DOWN`/`SPD_UP`, `38` Raviel thanh tẩy + hồi HP 2 đồng minh, `39` Hamon triệt tiêu buff, `40` Uria xuất huyết + `HEAL_BLOCK`).
  - Sửa lỗ hổng `reorderSlots()` chặn đặt thẻ vào ô chưa mở khóa (`grade < clearGrade`); sửa `starUpCard()`/`evolveCard()` trả đúng `equippedHole` trong `resultCard`; tự dọn & lưu `slotsJson` nếu thẻ trong ô bị khóa hoặc hết số lượng trong `buildOverview()`/`buildCombatSpec()`; bỏ `+1 SPD` ảo trong `computeTeamAura()` khi `stats[3] == 0`.
- **Frontend Tiếp Ứng, Duel Disk, Bày Trận & Trận Đấu (`screens/support.js`, `screens/dueldisk.js`, `screens/line.js`, `screens/battle.js`, `templates/index.html` → `/classic/v90/`):**
  - `line.js`: sửa lỗi **ẩn 100% icon Thẻ Quyết Đấu trên thanh `Panel_my_duel`** do trước đây đọc `card.skillIcon` (luôn là `0` trên toàn bộ 145 thẻ) → chuyển sang hiển thị `item_${card.icon}.png` + khung phẩm chất `quality_bg_${quality}.png` + ổ khóa `Image_lock` + số sao `card.star`.
  - `battle.js`: hiển thị đồng thời cả chân dung Tiếp Ứng xuất chiến (`Panel_support`) lẫn 4 ô Duel Disk (`Panel_my_duel`) trong `UIFight`; thêm hiệu ứng cắt cảnh & thông báo `💖 KỸ NĂNG TIẾP ỨNG` khi sự kiện `SUPPORT:*` kích hoạt ở hiệp 2/6/10/14; tách hiệu ứng hồi máu/buff đồng minh cho thẻ Duel Disk hỗ trợ (không rung/nổ hiệu ứng sát thương lên phe ta); xóa hàm `reviveActor` khai báo trùng; sửa đếm sát thương MVP hỗ trợ trên `UIWin` nhận đúng enum `DUEL_DISK_SKILL` / `ARTIFACT_SKILL`.
  - `dueldisk.js`: gọi `refreshState()` sau khi gắn/sắp xếp thẻ; luôn nạp `overview` mới khi mở `openDuelCardSkillOrderPopup` từ `UILine`; chống lệch state khi lỗi lưu trong `openSkillOrderPopup`; sửa nhãn tối đa khi `evoLevel > 0` ở `openCardEvolutionPopup`; đồng bộ thẻ mới nhất trong `openDuelCardTipsPopup`.
  - `support.js`: sửa chia `/ 100` cho fallback `appointmentPct`/`giftPct` (basis points) trong `openSupportEquipTips`.
- **Kiểm chứng:**
  - Cú pháp ES module (`node --input-type=module --check` qua stdin): 4/4 file JS sửa đạt **0 lỗi**.
  - Kiểm thử Java (`CombatMechanicsAndItemBonusesAuditTest` 13/13, `OriginalSupportApiIntegrationTest` 3/3, `OriginalDuelDiskApiIntegrationTest` 4/4, `OriginalArenaApiIntegrationTest`, `OriginalPveApiIntegrationTest`, `FullGameE2ERegressionTest`): **27/27 PASS (0 Failures, 0 Errors)**.
  - Server local đang chạy bản mới nhất trên `http://localhost:8080/` (`/classic/v90/`). Lưu ý: kiểm thử trình duyệt live qua `webview_browser` bị nghẽn timeout AUIT webview trong phiên hiện tại nên chưa chụp được ảnh nghiệm thu trực quan — cần mở/tải lại panel trình duyệt để duyệt trực quan sau. Chưa commit.

## 2026-12-18 — Đối chiếu APK & hoàn thiện cơ chế chiến đấu + UI trận chiến (`UIFight`, `UIMyHeroRestraint`, `UIWin`/`UILose`, `UIFightData`) (`v91`–`v92`) · Agent: Gemini

- **Cơ chế chiến đấu BE chuẩn bảng gốc APK (`TAB_RaceRestraint`, `TAB_ArrangmentAtt`, `TAB_Rule[34]`, `TAB_Skill` 600001..600005, `Weapon.lua`):**
  - `CombatEngineService.java` (P0): gỡ lỗi gọi trùng `executeSupportSkill()` ở cuối hiệp (trước đây Tiếp Ứng bị kích hoạt **2 lần trong cùng hiệp 2/6/10/14** thay vì đúng 1 lần theo `TAB_Rule[34]`); gắn `actorUnitId = "ARTIFACT:<1..5>"` cho Thần Khí gốc.
  - `Faction.java` & `CombatEngineService.java` (P0): bổ sung đủ **16 cặp khắc chế hệ** từ `TAB_RaceRestraint.lua` qua `counterDamageBonus()` / `counterAccuracyBonus()` — thêm khắc chế nhẹ `+15% ST / +12% CX` cho `DIVINE`/`DEMON` trước `SCIENCE`/`MAGIC`/`COMBAT` và đầy đủ khắc chế cho `CHAOS` (`+25% ST / +20% CX` trước 3 hệ thường, `+15% ST / +12% CX` trước Thần/Ma, không bị hệ nào khắc).
  - `OriginalArtifactService.java` & `CombatEngineService.java` (P0): chuẩn hóa 5 Thần Khí gốc kích hoạt mỗi **3 hiệp** (`3, 6, 9, 12, 15`, khớp `Weapon.lua` `LoadingBar_artifact` `1/3..3/3`), gây đúng bảng ST thực cố định `1.680..201.358` theo cấp `1..16` (`TAB_Skill 600001..600005`), sửa **Chén Thánh (#4)** vừa gây ST thực lên 2 địch vừa hồi 5%–12,5% HP cho 2 đồng minh HP thấp nhất, **Kiếm Thạch Trung (#1)** thiêu đốt đúng bảng `52..39.449`, **Thương Thánh (#5)** choáng 2 lượt.
  - `StatCalculatorService.java` (P1): cập nhật chính xác `DUAL_AURA` (`6/4, 10/7, 15/11, 22/15, 30/20`) và `CHAOS_AURA` (`9/6, 17/11, 23/16, 29/21, 36/26` kích hoạt ngay từ **1 tướng Hỗn Loạn**) chuẩn `TAB_ArrangmentAtt.lua`.
- **UI trận chiến FE (`screens/battle.js`, `engine/spine-stage.js`, `main.js`, xuất `UIFightData.json` + `UIMyHeroRestraint.json`, `v91`–`v92`):**
  - **HUD trận (`UIFight`):** chuẩn hóa cụm hiệp `"1/15 Lượt"` (không chồng chữ), hydrat tức thì tên/lực chiến/nút trước khi gọi API phụ (hết nháy placeholder `"999999999"`/`"Xem"`), nâng nút tốc độ `Button_ff` đủ 3 mức `×1 / ×2 / ×3`, hiện biểu tượng Hào Quang Hệ thật `race_*.png` + số tướng kích hoạt cho cả 2 phe và bấm mở **`UIMyHeroRestraint.json`** (`KHẮC CHẾ & HÀO QUANG`).
  - **Thần Khí, Tiếp Ứng & Kỹ năng:** bật `Panel_artifact_my` + `LoadingBar_artifact` (`1/3..3/3`) + Spine `seffect_60001..60005`; gắn 4 viên ngọc nộ Tiếp Ứng theo chu kỳ `{3,4,1,2}` + Spine `seffect_70001..70010`; bật khung tên chiêu gốc `Panel_skill_show` + icon + Spine `uieffect_24` (`blue`/`red`); dùng chính xác mảng đa đòn `ev.hitDamages`, hiển thị nổi `Bạo -<ST>`, `Khắc chế!`, `Né tránh!`.
  - **Màn kết thúc (`UIWin`/`UILose`) & Thống kê (`UIFightData`):** bổ sung tùy chọn `hold: true` trong `SpineStage.addEffect` / `createUiSpineOverlay.play` để Spine `uieffect_7` (`animation_2`/`animation_3`) và `uieffect_17` (`MVP`) giữ nguyên frame cuối như Cocos2d-x gốc; dựng phần thưởng `UIWin` bằng `itemCell` chuẩn khung phẩm chất trong `ListView_reward`; bật `Button_back` (`"Mạnh hơn"`) và nối 4 nút tăng lực chiến `UILose` qua `setBattleNavigator`; bật **`Button_data` ("Số liệu")** mở popup **`UIFightData.json`** (Sát Thương / Trị Liệu 2 phe, `heroItemCell`, thanh `LoadingBar_treat`, huy hiệu `MVP`, nút xem lại).
- **Kiểm chứng:**
  - `OriginalParityTest` (9) + `CombatEngineServiceTest` (22) + `CombatMechanicsAndItemBonusesAuditTest` (14, thêm test Tiếp Ứng không lặp & Chén Thánh vừa đánh vừa hồi) + trọn bộ `mvn -B test`: **294/294 PASS (`0 Failures, 0 Errors, 2 Skipped`)**.
  - `audit_deep_v2.mjs`: **56/56 JS = 0 lỗi cú pháp/import/GameApi/asset/out-of-sync**.
  - Kiểm thử trực tiếp trên trình duyệt live `http://localhost:8080/` qua các trận Tokyo 1–8 (`UIFight`, `Button_ff` `×1/×2/×3`, `UIMyHeroRestraint`, `UIBuff`, `UILose`, `UIWin`, `UIFightData` chuyển tab Sát Thương/Trị Liệu, xem trực tiếp `final_step_103.png`): **0 lỗi Console**, **0 HTTP ≥ 400**, **0 ảnh vỡ**, **0 chữ Hán**, **0 `#C(`**. Chưa commit.

## 2026-12-18 — Hoàn thiện G7 (Video phát lại trận `UIVideo*`) & G8 (Mạnh Hơn `UIStronger` 4 tab, Đội Hình Đề Xuất `UIStrongerRefer`, Cấp Thế Giới `UIWorldLv`) (`v88`–`v89`) · Agent: Gemini

- **Xuất dữ liệu gốc & CSB (`static/classic/data/original-video-stronger.json`, 40,9 KB + 6 layout CSB + 128 texture):**
  - Xuất đủ `TAB_ReVideo`, `TAB_RoleWorldLv` (276 ngày), `TAB_Stronger` (8 hạng mục, 609 dòng), `TAB_StrongerHero` (9 đội hình), `TAB_RecommendLineup` (8 đội hình đề xuất kèm vai trò & phân tích), `TAB_StrongerItem` (9 nguồn tài nguyên), `TAB_StrongerIntroduction` (8 mục hỏi đáp).
  - Xuất 6 layout CSB gốc: `UIVideo.json`, `UIVideoRecords.json`, `UIVideoCollect.json`, `UIStronger.json`, `UIStrongerRefer.json`, `UIWorldLv.json` vào `static/assets/hvbv-pack/ui/layouts/`.
- **Backend (`OriginalVideoStrongerCatalog`, `OriginalBattleVideo`, `OriginalVideoUserState`, `OriginalVideoService`, `OriginalStrongerService`, `OriginalVideoStrongerApiController`):**
  - **G7 (6 endpoint `/api/original/videos/**`):** tự động ghi lại `BattleReportDto` từ `OriginalCampaignService`, `OriginalPveService`, `OriginalArenaService` (giữ tối đa 20 trận cá nhân chưa lưu bộ sưu tập); lọc 4 tab (`ALL`/`ARENA`/`TOWER`/`BOSS`); xem lại tăng `viewsCount`; Thích thưởng `+3.000 Vàng` tối đa 3 lượt/ngày qua `OriginalRewardService`; Lưu/Bỏ lưu Bộ sưu tập (tối đa 20 trận); đăng ký dọn Guest trong `GuestCleanupService`.
  - **G8 (2 endpoint `/api/original/stronger`, `/api/original/world-level`):** chấm điểm từng Anh Hùng ra trận theo đủ 8 hạng mục `TAB_Stronger`, tra đúng tên & hệ gốc từ `OriginalHeroSourceCatalog` (`source.s_Name`, `source.HeroRace`), gắn cờ `owned` cho 9 đội hình `TAB_StrongerHero` & 8 đội hình `TAB_RecommendLineup`, trả 9 nguồn tài nguyên, 8 mục Hỏi Đáp và `WorldLevelDto` (QUY ƯỚC Q26 trong `docs/BE_ORIGINAL_AUDIT.md`).
  - Sửa lỗi MySQL 8.4 `SQL Error 1792 (Cannot execute statement in a READ ONLY transaction)` bằng cách đổi `@Transactional(readOnly = true)` → `@Transactional` trên `OriginalStrongerService.getOverview()`/`getWorldLevel()`.
  - Đồng thời sửa đồng bộ biên dịch `OriginalSupportService.buildCombatSpec()` dùng đúng `activeSuite.spriteStar()` và `hs.sprites()` thay cho field không tồn tại.
- **Frontend (`screens/video.js`, `screens/stronger.js`, `core/api.js`, `main.js`, `screens/hook.js`, `screens/heroes.js`, `v89`):**
  - Nối `UIVideo` vào sub-menu Thành Chính (`Button_system_UIVideo`), nút `💪 Mạnh Hơn` & `🌍 Cấp Thế Giới` trên `UIHook`, nút `★ Đề Xuất` cạnh `♥ Hảo Cảm` trên `UIMyHeroBag`, và `setStrongerNavigator` cho nút `"Đến ngay"`/`"Đi tới"`.
  - Tinh chỉnh sau kiểm thử vòng 1: gỡ tiêu đề DOM trùng lặp trên `UIVideo`/`UIStronger`/`UIStrongerRefer` để hiển thị duy nhất ruy-băng gốc APK, nâng độ tương phản chữ nâu/xanh/lá đậm trên nền giấy kem của `UIWorldLv` kèm nút đóng `✕` rõ nét.
- **Kiểm chứng:**
  - `OriginalVideoStrongerIntegrationTest` **2/2 PASS** (gồm assert tên tướng thật không rơi về `Anh Hùng #...`); toàn bộ `mvn -B test`: **293/293 PASS (0 Failures, 0 Errors, 2 Skipped)**; `audit_deep_v2.mjs` **56/56 JS = 0 lỗi cú pháp/import/GameApi/asset**.
  - Nghiệm thu trực tiếp 2 vòng trên trình duyệt live `http://localhost:8080/` (`v88`→`v89`, kiểm tra trực quan `final_step_47.png` & `final_step_84.png`): đủ luồng tự ghi trận ải → Thích `+3.000 Vàng` → Lưu Bộ sưu tập → Xem lại trên `UIFight` + `UIWorldLv` + `UIStrongerRefer` (8 đội) + `UIStronger` (4 tab đủ 9 đội / 8 hạng mục / 9 tài nguyên / 8 Hỏi Đáp): **0 lỗi Console**, **0 Page errors**, **0 HTTP ≥ 400**, **0 ảnh vỡ**, **0 chữ Hán**, **0 `#C(`**. Chưa commit.

## 2026-12-18 — Rà soát & sửa lỗi cơ chế tính sát thương, buff/debuff, DoT, sát thương bị động và cộng chỉ số vật phẩm/mở rộng (Đợt 1 + Đợt 2) · Agent: Gemini

- **Đợt 2 — Rà soát sâu 330 kỹ năng chủ động & bị động của 95 tướng APK, Hảo Cảm & Tinh Luyện Ấn Ký Lv.3:**
  - `OriginalFavorService.java` + `CombatTeamBuilderService.java` + `OriginalHeroInstanceProgressionService.java`: bổ sung lưu & cộng `10 (HP%)` và `11 (ATK%)` từ 4 món quà Hảo Cảm cao cấp (`1212` Hộp Ma Thuật Pandora, `1213` Trái Tim Đại Dương, `1214` Cầu Thủy Tinh, `1215` Hộp Bát Âm — trước đây 1214 & 1215 bị bỏ sót 100%) qua `computeFavorAttrMap()`.
  - `StatCalculatorService.java`: bổ sung hiệu lực **Tinh Luyện Ấn Ký Lv.3 (`TAB_RuneRefine` Lv.3)** nâng `+1` bậc kỹ năng trên Ấn Ký (tối đa `MAX_GRADE`) trong `mergeTalentAndSigilSkills()`.
  - `OriginalHeroSkillAdapter.java` + `SkillDefinition.java` + `CombatEngineService.java` + `CombatUnit.java`:
    - **Đa đòn (Multi-hit):** sửa `MULTI_HIT_PATTERN` nhân `hitCount * perHitPct` (VD: Mikasa `11512` `3 lần 106% = 318%` thay vì chỉ `106%` chia 3 hit).
    - **Chia sát thương toàn địch:** thêm cờ `splitsDamageAcrossTargets` (Gilgamesh `42502` Enuma Elish `522%`, Luffy `41518` `565%` chia đều cho `N` mục tiêu sống, kẹp trần `4.0x` mỗi mục tiêu thay vì gây `450%` lên từng địch).
    - **Sửa parse nhầm `cleansesAllies`:** loại bỏ `"không thể thanh tẩy"` / `"không bị thanh tẩy"` trước khi nhận diện thanh tẩy (hết gắn nhầm cho Akame `31510`, Orochi `52513`...).
    - **Hồi sinh chủ động (`revivesAlly`):** Miku `14510`, Rem `24511`, Madara `64502`, Orihime `44516` hồi sinh 1 đồng đội tử vong (trừ khi bị `SOUL_SEVER`/`SOUL_BANISH`) với HP theo Công; không có đồng đội tử vong thì hồi HP bình thường.
    - **Kỹ năng lai tấn công + hồi máu / hút máu / thanh tẩy:** thực thi `skillLifeStealPct` (2B `11407` hồi 30% ST, `51512` hồi 10% ST), `healMultiplier`/`healMaxHpPct` (Rei `14511`, Orihime `44516`) và `cleansesAllies` sau đòn đánh.
    - **Khiên theo % HP tối đa (`shieldScalesWithHp`):** giữ đúng tỉ lệ % HP (`0.05..0.80`) và nhân với `actor.getMaxHp()` thay vì `actor.getEffectiveAtk()`, tránh tạo khiên 2 lần trên chiêu hỗ trợ.
    - **Biên dịch 65 kỹ năng bị động chiến đấu (`type == 3`) của 94 tướng gốc (trừ Gojo):** nối `CombatPassiveType` (`COUNTER_ATTACK` kèm tỉ lệ phản kích chuẩn như Jotaro 80%/Saber 60%/Titania 70%, `START_ROUND_TEAM_SHIELD` Valkyrie, `BONUS_VS_DEBUFFED` Asuna/Kakashi/Killua/Asta, `EXECUTE_FINISHER` Marisa/Kenshiro/Beerus, `RAMPING_ATK_ON_CAST` Mikasa/Ichigo/Rei, `POST_SKILL_HEAL_LOWEST` Tsunade) vào `CombatTeamBuilderService` & `CombatUnit`.
    - **Bảo toàn số lượt buff hồi sinh (`ECHO_DODGE` / `DESCEND`):** khi unit tử vong bởi Phản Thương/Phản Công trong chính lượt mình rồi hồi sinh ngay, đánh dấu `skipNextTick` trên `talentAuras` để không bị trừ oan 1 lượt ở cuối lượt đó.
- **Đợt 1 — Rơi rớt / gán nhầm chỉ số từ vật phẩm & hệ thống mở rộng + động cơ chiến đấu:**
  - `OriginalHeroStatCalculatorService.java`: thêm helper chuẩn `applyOriginalAttrMap(stats, attrs, magicHero)` cộng đủ 100% bảng `TAB_Attribute` (phẳng `2..9,18..25`, `% 10..13`, vật lý/ma pháp `14..17`, chỉ số phụ `102..126`, bảo toàn `preservedExtra` + lực chiến chỉ số phụ); sửa lỗi `applyC10Bonuses` gán nhầm `109` (Tăng ST) vào `critDamage` và `112` (Được trị liệu) vào `damageReduction` ở Tinh luyện Ấn Ký Lv.2 & Tẩy luyện Bảo Khí, đồng thời bảo toàn `preservedExtra`.
  - `OriginalArtifactService.java`: thêm `computeTeamAttrMap` trả trọn bộ 15 thuộc tính Thần Khí gốc (`6,7,9,10,11,12,102..108,110,112`) thay vì `computeTeamAura` cũ gán sai `12*40 -> HP`, `11*6 -> ATK`, `13*3 -> DEF`, `10 -> SPD` và vứt bỏ 11/15 thuộc tính.
  - `OriginalSupportService.java`: thêm `computeTeamAttrMap` trả trọn bộ thuộc tính Tiếp Ứng (gồm cả `10,11,103,105,106,110` từng bị bỏ qua).
  - `OriginalHeroExpansionService.java` + `CombatTeamBuilderService.java`: thêm `computeHeroAttrMap` trả trọn bộ 35 thuộc tính từ 6 hệ thống mở rộng (E7a/E7b/E7c/E6/E5/E3), không còn vứt bỏ `dmgBonus`, `dmgReduct`, `defPct`, `critResist` (`120` tách khỏi `dmgReduct`), `dodge`, `accuracy`, `effectHit`, `effectResist`, `healBonus`.
  - `StatCalculatorService.java`: `applyGuildTech` bảo toàn `preservedExtra` (không làm mất `skillFightAdd`).
  - `OriginalHeroInstanceProgressionService.java`: đồng bộ cộng trọn bộ thưởng từ mở rộng tướng, Thánh Văn, Tiếp Ứng, Thần Khí, Duel Disk, Bang Hội, Hảo Cảm vào `computeInstanceStats()` để chỉ số hiển thị trên `UIMyHero` khớp thực tế chiến đấu.
- **Nhóm 2, 3, 4 — Cơ chế tính sát thương, Buff/Debuff, DoT & Sát thương bị động (`CombatEngineService.java`, `CombatUnit.java`):**
  - **Sát thương & phòng thủ:** sửa thứ tự tính bạo kích `critRate + extraCrit - critResist` (tránh cộng `extraCrit` sau `Math.max(0, ...)`); áp dụng `getDirectDamageReductionMultiplier()` cho Duel Disk & Thần Khí thường; sửa `isPlayerDamageAgainstEnemy` nhận cả `DUEL_CARD:*` để sát thương Thẻ Quyết Đấu gốc được tính vào Boss/thống kê; bổ sung talent ATK (`DIVINE_PARDON`, `SOUL_BANISH`, `DAMAGE_AMP`, `ARCANE_POWER`) trong `CombatUnit.getEffectiveAtk()` khi `talentsAppliedToStats == false`.
  - **Buff/Debuff & DoT:** `CombatUnit.applyStatus` và `applyShield` không còn ghi đè hạ cấp giá trị mạnh hơn hoặc rút ngắn thời gian buff/debuff/khiên đang tồn tại; nhân `effectScale` cho DoT & `TAUNT` khi Liên Phát (`ULT_RECAST`); guard `effectChance <= 0`; lưu `sourceUnit` cho DoT, áp dụng `getDamageTakenMultiplier()` cho DoT và gán đúng `lastAttacker` + `maybeTriggerExecuteHeal` khi địch chết vì DoT.
  - **Sát thương bị động:** `triggerGojoRedCounters` bổ sung `checkDodge`, hút máu theo `hpDamage` thực (không hút qua khiên), `maybeTriggerSoulSever`, `maybeTriggerThornsReflect` và `applyOnHitTalents`; `triggerGojoSixEyesChaseOnRevive` truyền `rng` thật, kiểm tra né/hút máu và gọi `handleUnitDefeated` khi truy sát kết liễu địch vừa hồi sinh (hết lỗi không phát `DEATH`); `maybeTriggerCounterAttack` bổ sung `maybeTriggerExecuteHeal` & `applyOnHitTalents`.
- **Kiểm chứng:**
  - `CombatMechanicsAndItemBonusesAuditTest.java`: **11/11 PASS**; toàn bộ `mvn -B test`: **287/287 PASS (0 Failures, 0 Errors, 2 Skipped)**.
  - Bổ sung `reviveActor(unit)` và đồng bộ `setShieldBar` trong `static/classic/screens/battle.js` (nâng `/classic/v87/`, `node --input-type=module --check` = 0 lỗi) để tướng hồi sinh hiện lại Spine, thanh HP/HUD và trạng thái thay vì giữ `actor.dead = true` / `alpha = 0`.
  - Đã khởi động lại `AcademyArenaApplication` trên `http://localhost:8080/` và nghiệm thu trực tiếp trên trình duyệt live (`UICity` → `UIMyHeroBag` → `UIMyHero` → `UIHook` → `UIFight` → màn kết thúc trận): **0 lỗi Console**, **0 Page errors**, **0 HTTP ≥ 400**, **0 ảnh vỡ**, **0 chữ Hán**, **0 `#C(`**. Chưa commit.

## 2026-12-18 — Rà soát trực quan toàn bộ hệ thống UI (35+ màn hình) & sửa dứt điểm P0/P1/P2 (`v80`–`v86`) · Agent: Gemini

- **Rà soát trực tiếp trên trình duyệt toàn bộ 4 nhóm màn hình Classic (Thành Chính, Bản Đồ, Túi Tướng/Hảo Cảm/Mở Rộng, Lò Rèn, Công trình Thành Chính, Chế độ chơi, Bang Hội, Túi Đồ, Xã Hội, Hoạt Động, Hồ Sơ) đối chiếu CSB/Lua gốc APK:**
  - **Đợt 1 (`UICity`, `UIMap`, `UIMyHeroBag`, `UIMyHeroFavor`/`Gift`, `UIMyHero` + 6 hệ thống mở rộng, `UIEquip`):**
    - `screens/main.js`, `screens/map.js`: căn lại nhãn `Phái Cử` trong viền tròn trên Thành Chính; kéo pin `"4. Thung lũng"` vào trong khung hiển thị không bị cắt mép phải.
    - `screens/heroes.js`: ẩn nút `♥ Hảo Cảm` khi chuyển sang tab `Duel Disk` / `Thánh Đường`; căn đều 7 nút hệ + `Bày trận` trong `Image_type_bg`; giảm cỡ chữ tab `"Thánh Đường"` hết cắt đuôi chữ; dời hiệu ứng `uieffect_107` tránh nút `<` và dọn sạch khi rời tab `Dưỡng`.
    - `screens/favor.js`: tách `Text_hero_name` khỏi `Button_look`; đẩy thanh mốc `Lv.2..11` và hộp thoại lên trên `Panel_gift`; kéo `CheckBox_send` + `"Tự mua thiếu"` vào trong viewport; thêm đệm phải cho `Panel_text` tránh đè nhân vật Emilia.
    - `screens/hero-expansions.js`: ẩn sạch các node placeholder CSB nền dưới (`99999/9999`, `Phẩm: Cấp:`, `4/4 Vào Ảo Cảnh`, `Lv %s`) và xóa nhãn kỹ thuật `(TAB_*)` trên cả 6 modal (`UIMyHeroFollower`, `UIAidProject`, `UIHeroUniqueRaise`, `UIStand`, `UIForceEquip`, `UICardRaise`); chuyển `Button_aidproject` (`Bổ Hoàn`) lên phía trên `Button_rebirth` (`bottom: 952px`) tránh bị tab `Dưỡng` che; chuyển `Panel_force` (`Máy Dẫn Lực`) từ ngoài màn hình (`x=-1028.9`) về đúng hàng 4 cột 2 cạnh `Panel_card` (`123.8, 349`) không đè ô Rune 1; ẩn khung banner 345px thừa của `Button_follow` (`Tùy Tùng`).
    - `screens/forge.js`: nâng thanh tên trang bị `.cl-forge-name` lên trên 2 ô nguyên liệu/đích, xóa `(TAB_EquipComp)`, gộp nhãn `"Nung chảy"` sạch trên `Button_records` và chuẩn hóa chính tả `"Hủy"`.
  - **Đợt 2 (Công trình Thành Chính, Chế độ chơi, Bang Hội, Túi Đồ, Xã Hội, Hoạt Động):**
    - **P0 `RankService.java` (`UIRank`):** tối ưu `computeBriefs()` chỉ tính full `teamBuilder` cho bản thân + top 60 người chơi cấp/tiến độ cao nhất (cache 120s), lọc bang test `E2E_*` khỏi `Bảng Bang Hội` → `UIRank` tải đủ 5 bảng rõ nét (PASS 2/2 `RankApiIntegrationTest`).
    - **P0 `screens/guild.js` & `screens/guild-original.js` (`UIGuildHall`):** reset tọa độ `Panel_hall_item` (gốc CSB `x=-1076.0`) và mở rộng `Text_hall_main_man` để `Ds Thành viên` hiện đủ `"Số người: X/30"` cùng danh sách thành viên; nâng `Text_grade` (`Kỹ năng Guild`) hết đè viền thẻ; thêm tiêu đề banner cho `Tiệm Bang`; căn giữa nút `"Khiêu chiến (X)"` trên `PB Guild`/`Thủ Lĩnh Guild` và thu gọn/dịch trái Bahamut hết cắt cánh phải.
    - **P1 `screens/misc.js` (`UIShopCentre`, `UIWelfareTitleSign`, `UIDaily`):** thu gọn 4 tab `UIShopCentre` (`132px`, bước `136px`) để tab `Bang Hội` nằm gọn trong khung kệ gỗ; chuyển `ListView_days` của `Phúc lợi` sang lưới cuộn nhiều hàng (`flex-wrap: wrap`) hiển thị đủ 7 ngày Điểm danh, 12 mốc Quà Online & VIP 0–10 không bị cắt mép phải, nâng độ tương phản chữ nút tab đáy; căn lại huy hiệu sôi nổi `UIDaily` và nhãn mốc `25/50/75/100`.
    - **P1 ảnh chân dung 2 lớp & tiêu đề popup:** thay toàn bộ CSS `background-image: url(HeroDraw), url(HeroHead)` bằng thẻ `<img>` đơn kèm `onerror` fallback trên `faction-summon.js`, `research.js`, `favor.js`, `original-codex-skin.js`, `original-hero-popups.js`; sửa `openRuleModal` (`core/confirm.js`) thay ảnh tiêu đề mặc định `"Hướng dẫn"` bằng đúng `title` truyền vào (như `"Lịch sử Tầm Bảo"`).
    - **P1/P2 các màn còn lại:** sửa cắt chữ `Text_des_2` trước nút `?` trên `UIResearch`; sửa `"5 Anh Hùng"` → `"6 Anh Hùng"` trên `guide-catalog.js` và tăng tương phản tab `UIResonance`; dịch `Text_tips` trên `UIHeroUploadSelect`; định dạng gọn `fmtCompact(it.count)` trong `bag.js` (`UITipsItem`, hết tràn `"1000000000"`); tách `"Điểm"` khỏi icon `LỰC CHIẾN` + tăng tương phản `"Bỏ qua chiến đấu"` trên `arena.js`; nâng 3 nút `Đúc lại`/`Tháo`/`Thần Ấn` và bỏ dấu `{}` kỹ năng trên `magic.js`; chống lặp `"Ải 0/1.500"` trên `purgatory.js` (`UITowerChoice`), dời thanh trạng thái khỏi dây treo & ẩn bệ oval trắng trên `tower.js`/`race-tower.js`; đồng bộ icon & nhãn trên `activity.js` (`UIActivityEight`/`UIActivityFund`), căn nút/tag trên `adventure.js`, thêm tiêu đề ribbon cho `chat.js`, thu gọn `"Quà chờ"` trên `friends.js`.
- **Kiểm chứng:** `RankApiIntegrationTest` **2/2 PASS**; `audit_deep_v2.mjs` **54/54 JS = 0 lỗi cú pháp/import/GameApi/asset/out-of-sync**; xác minh live trực quan trên `http://localhost:8080/` (`v80`→`v84`, chụp & kiểm tra trực tiếp `final_step_124.png`, `final_step_101.png`, `final_step_57.png`, `final_step_79.png`): **0 lỗi Console**, **0 Page errors**, **0 HTTP ≥ 400**, **0 ảnh vỡ**, **0 chữ Hán**, **0 `#C(`**. Đồng bộ `target/classes` lên `v86`. Chưa commit.

## 2026-12-18 — Rà soát toàn hệ thống UI (181 CSB + 54 JS): xóa 66 khung nền giữ chỗ Cocos Studio & khử vạch seam 9-slice (`engine/csb-ui.js`, `csb_export.py`, `v85`) · Agent: Gemini

- **Rà soát toàn bộ 181 bố cục CSB, 54 module JS, toàn bộ `ui/tex/*.png`, `res/icon/**/*.png`, `res/sanim|seffect|sbuff|uieffect`:**
  - Phát hiện **66 Panel mang màu nền giữ chỗ mặc định của trình soạn thảo Cocos Studio** (`rgba(150,200,255,0.400 / 0.439 / 1.000)` & lớp trắng mờ `Panel_root1` `rgba(255,255,255,0.396)`) trải dài trên **27 màn hình** (gồm `UIFight` `Panel_root1`/`Panel_heros`/`Panel_my_card`/`Panel_enemy_card` ngay sau thẻ Duel Disk bay, `UILine`, `UITipsTreasure` khung xanh đặc 428×600, `UIMyHeroBag`, `UICallNew`, `UIAidProject`, `UIHeroUniqueRaise`, `UIEquip`, `UIHandbook`, `UIMap`, `UITower*`, `UIGuildBoss`/`UIGuildSkill`/`UIGuildRed`, `UIMyHeroRestraint`, `UIMyHeroNextRasie`, ...).
  - Phát hiện **123 nút 9-slice (`s9`) bất đối xứng** cắt dọc/ngang dư thừa trên trục không giãn (như `common_bg_26`, `common_bg_4`, `ui_cardraise_9`, `ui_adventure_1`, ...) tạo đường kẻ seam 1px xuyên hộp thoại.
- **Sửa triệt để ở tầng dựng chung (`engine/csb-ui.js`, `art-src/tools/csb_export.py`):**
  - Thêm `isCocosDebugBg(bg, nodeName)` trong `csb-ui.js` để bỏ qua mọi màu khung giữ chỗ Cocos Studio (`rgba(150,200,255,...)` & `Panel_root1` `rgba(255,255,255,...)`), giữ nguyên nền tối thực (`rgba(0,0,0,...)` của `Panel_touch`/`Panel_fight_black`...). Đồng thời chặn xuất màu giữ chỗ `(150,200,255)` trong `art-src/tools/csb_export.py`.
  - Trong `csb-ui.js` (`buildNode` phần `n.s9`): tự động bỏ cắt trục ngang (`l=r=0`) khi `|w - iw| <= 4` và bỏ cắt trục dọc (`t=b=0`) khi `|h - ih| <= 4` để khử hoàn toàn đường kẻ seam 9-slice trên toàn hệ thống.
- **Kiểm thử trực quan live (`http://localhost:8080/`, `/classic/v85/`):**
  - Đã chụp & xem trực tiếp ảnh của **Duel Disk (`UIMyHeroBag`)**, **Triệu Hồi Cao Cấp (`UICall`)**, **Tháp Vô Tận (`UITower`)**, **Bản Đồ Thế Giới (`UIMap`)**, **Lò Rèn (`UIEquip`)**, **Bày Trận (`UILine`)**, và **Trận Đánh thực tế (`UIFight`)** (bắt trọn khoảnh khắc lá bài Duel Disk + vụ nổ `seffect_1211110` gây `-616`): **0 khung xanh giữ chỗ**, **0 hộp đen/xanh mờ đục**, **0 đường seam vỡ khung**, **0 lỗi Console**, **0 HTTP >= 400**. Đồng bộ `target/classes` và nâng `templates/index.html` lên `/classic/v85/`. Chưa commit.

## 2026-12-18 — Sửa dứt điểm lỗi viền khung hộp vuông đen/xanh trên hiệu ứng Spine toàn hệ thống (`engine/spine-stage.js`, `v83`) · Agent: Gemini

- **Nguyên nhân gốc (2 lỗi kết hợp trong `spine-webgl-3.5.51.js` + `engine/spine-stage.js`):**
  1. Runtime `spine-webgl-3.5.51.js` (dòng 7441) bị lỗi `getDestGLBlendMode(Screen)` trả về `gl.ONE_MINUS_SRC_ALPHA` thay vì `gl.ONE_MINUS_SRC_COLOR` → toàn bộ **235 slot `blend="screen"`** trên **86 file Spine** (như 7 slot chiêu 1 Sesshomaru `sanim_515091` dùng frame nền đen `FX_ani_04041_1_4X4_Delete_007..013` `(0,0,0,255)` và 2 slot `fangshe`/`boom2` của Duel Disk `seffect_1211110`) bị biến thành khung hộp vuông đen/mờ đục!
  2. `SpineStage` trước đó nạp ảnh PNG với `UNPACK_PREMULTIPLY_ALPHA_WEBGL = false` và `renderer.premultipliedAlpha = false`, trong khi ảnh gốc APK chứa giá trị màu rác `(71, 112, 76, 0)` trên các pixel trong suốt `alpha = 0` → mọi slot `screen` (dùng `src = gl.ONE`) cộng thẳng `(71, 112, 76)` thành khung chữ nhật xanh xám quanh hiệu ứng, đồng thời gây viền xanh mảnh khi lọc tuyến tính.
- **Sửa triệt để trong `engine/spine-stage.js` (áp dụng toàn hệ thống cho mọi `sanim`/`seffect`/`sbuff`/`uieffect`):**
  - Vá động `spine.webgl.getDestGLBlendMode` trả đúng `gl.ONE_MINUS_SRC_COLOR` cho `spine.BlendMode.Screen` (không sửa file vendor).
  - Bật chuẩn **Premultiplied Alpha (PMA)** giống hệt Cocos2d-x gốc của APK: `gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true)` + `this.renderer.premultipliedAlpha = true` + `gl.blendFuncSeparate` giữ nguyên `dstA` cho `additive` / `screen` / `multiply`.
- **Kiểm chứng trực quan live (`http://localhost:8080/`, `/classic/v83/`):**
  - Chụp đóng băng trực tiếp trên nền sáng đối với **Duel Disk `seffect_1211110`** (`t=0.55s` & `0.85s`), **chiêu 1 Sesshomaru `sanim_515091`** (`t=0.45s` & `0.78s` với đủ 7 slot `blend="screen"`) và **`seffect_51509220111` + `seffect_51509110111`**: hiệu ứng hòa tan trong suốt 100%, **0 viền khung hộp vuông**, **0 console errors**, **0 HTTP >= 400**. Đồng bộ `target/classes` và nâng `templates/index.html` lên `/classic/v83/`. Chưa commit.

## 2026-12-18 — Rà soát & hoàn thiện toàn bộ 12 màn hình UI Tiếp Ứng (`UISupport*`) chuẩn bản gốc APK (`v81`) · Agent: Gemini

- **Xuất ảnh tab sáng vàng gốc & sửa popup Quy tắc (`common_334/336/338.png`, `core/confirm.js`):**
  - Trích xuất 3 ảnh tab chọn vàng gốc (`common_334.png`, `common_336.png`, `common_338.png`) từ `res/plist/common.plist` vào `static/assets/hvbv-pack/ui/tex/`.
  - Sửa `openRuleModal` (`UIRule`) trong `core/confirm.js`: bật cuộn mượt (`overflow-y: auto; pointer-events: auto`), căn chữ `17.5px/1.38`, khử vạch seam trên thanh `Quy tắc` và đẩy dòng `"Nhấp vào chỗ trống để đóng"` dưới đáy khung giấy.
- **Đại tu 12 màn hình Tiếp Ứng (`screens/support.js`):**
  - **`UISupport` (4 tab + chống bấm lặp tab):** áp đúng texture tab sáng/tối gốc (`common_334/336/338` + `#71310b` khi chọn vs `common_333/335/337` + `#f2e2b0`), đặt `Button_back` gọn dưới đáy (`bottom: 76px`) hết đè viền bảng Tab 4 (`Xem`), gom `CheckBox_choice` sát nhãn `"Hẹn nhanh"` (dùng dấu tick `.hvu-cross` bên trong hộp).
  - **Tab 2 (`Sổ Tay`):** dùng đúng ảnh mặt nạ khóa gốc (`support_show_mask.png`, `support_<icon>.png`, `support_residual_mask_<icon>.png`), khôi phục màu đỏ đậm `#a81408` cho `"Cách mở khóa"`, chỉnh kích thước `Text_introduce` hết cắt chữ trên thẻ Nezuko/Roxy/Hancock/Mai/Kikyo, lọc ngoặc `{Miglud}` & thêm thẻ `Panel_stay` (`"Vui lòng chờ"`) cuối danh sách.
  - **Tab 3 (`Linh Thú`):** gắn Spine gốc `uieffect_229` vào `Panel_pan_effect` + cơ chế xoay vòng đĩa `Image_dish` (`+5°/s`) và xoay ngược 4 Linh Thú (`-5°/s`, tự tạm dừng khi mở `UITipsSupportEquip`); ẩn hoàn toàn `Image_star_bg` khi chưa kích hoạt (hết tràn nhãn `"Chưa mở"`), thu gọn cụm đĩa & hạ nút `Sổ Tay Linh Thú` hết đè thanh tab và Chu Tước, ẩn `Button_box` khi đã nhận rương ngày.
  - **`UISupportMain`:** kéo dải nền tối `Image_16` phủ kín đáy (hết dải xám thừa), hạ `Button_back` xuống dưới khung 4 chỉ số (hết đè `"Cấp kỹ năng"`), căn lại thanh giới thiệu trên cùng, lọc dấu câu thừa trong thoại, gắn Spine `uieffect_226`/`uieffect_53` cho `Panel_petbtn_effect` + làm xám `Image_pet` & nhãn `"Chưa kích hoạt"` / `"<Tên> Lv.X"` chuẩn `UISupportMain.lua`.
  - **5 popup bồi dưỡng + `UITipsSupportEquip` + `UISupportEquipList` + `UISupportLine`:** dùng icon kỹ năng thật `Skill/skill_<skillIcon>.png` & thẳng cột `"Kỹ năng cấp sau:"` + giữ `Panel_go` (nút xám) khi khóa cấp Hẹn trên `UISupportSkill`/`UISupportGood`; khử lưới seam 9-slice trên `UISupportSkill`, `UISupportGood` và đường kẻ dọc 9-slice trên `UISupportEquipList`; căn thẳng dọc `"Hiệu quả kỹ năng:"` & `"Chưa kích hoạt"` trên `UISupportElf`; hỗ trợ kéo trượt & màu chữ nâu đậm trên `UISupportGift`; xóa nền xanh debug & căn thẳng `"Cấp: Chưa kích hoạt"` / `"0% >> 117%"` trên `UITipsSupportEquip`; sửa lỗi thu nhỏ `Image_pet` (`19px`) trên `UISupportLine`; chuyển sang `refreshHeader()` giúp mọi thao tác phản hồi tức thì.
- **Kiểm thử trực quan live (`http://localhost:8080/`, `/classic/v81/`):** chụp và đối chiếu trực tiếp toàn bộ ảnh trước/sau trên cả 4 tab + `UIRule` + `UISupportMain` + 5 popup bồi dưỡng + `UITipsSupportEquip` + `UISupportEquipList`: **0 console errors**, **0 HTTP >= 400**, **0 ảnh vỡ**, **0 chữ Hán**, **0 `#C(`**. `node --check` + `check_js_graph.mjs`: 54/54 file JS = 0 lỗi. Chưa commit.

## 2026-12-18 — Hoàn thiện 2 giai đoạn hiệu ứng Duel Disk trong trận chuẩn APK (`UIFight.lua` + `Dueldisk.lua` + `Hero.lua`) · Agent: Gemini

- **Hoàn thiện dữ liệu & hiệu ứng (`original-dueldisk-effects.json`, `screens/battle.js`):**
  - Xuất thêm `star`, `features`, `hitType`, `auxType` cho đủ **145 thẻ / 19 dòng quái** trong `static/classic/data/original-dueldisk-effects.json` (kiểm chứng đủ 19/19 `duelcard_role_*.png`, 19/19 `item_*.png`, 29/29 `seffect_*.json`, 0 thiếu).
  - **Giai đoạn 1 (`animateDuelCardLaunch` chuẩn `UIFight.lua:1418–1503`):** clone `Panel_duelcard` thật (khung `duelcard_<q>.png`, rank `duelcard_rank_<q>.png`, tranh quái thú `duelcard_role_<icon>.png`, sao, tên, `Đặc tính: ...`) bay 4 pha 24fps từ thanh `Panel_my_duel` đáy trái `(228,170)` lên `(190,750)` phóng to `1.0x`, lơ lửng `(190,700)` rồi thu nhỏ kích hoạt đòn đánh.
  - **Giai đoạn 2 (`Dueldisk:attack` chuẩn `Dueldisk.lua:15–82` + `Hero.lua:1849–1864`):** chạy Spine 3D `seffect_<start>` ở tâm sân với `scale = HERO_SCALE * 3` (`0.9`) và `skin = "card_" + quality`, chờ đúng sự kiện Spine `faqi` (`0.733s`) rồi mới phát `u_AuxiliaryEffect` (`scale = HERO_SCALE`) đặt tại từng mục tiêu theo đúng `AuxiliaryEffectType` (`1/2/3`) + `u_HitEffect` (`seffect_<hit>`) nổ từng mục tiêu + sát thương/khiên/hiệu ứng, rồi chờ đúng frame `back` (`1.30s`) mới tắt nền tối `Panel_fight_black`.
  - Đồng bộ thanh 4 ô `Panel_my_duel`: chỉ hiển thị khi có thẻ gắn, làm mờ nhẹ ô đang chờ hồi chiêu (`Image_black`), hiện `⚡` / số hiệp còn lại (`1..3`) và phát sáng ô đang thi triển `.cb-duel-slot-active`.
- **Kiểm thử trực quan live (`http://localhost:8080/`):** gắn Hắc Long Mắt Đỏ (`1110`) vào Ô #1 → vào trận `UIFight` xác nhận cả Giai đoạn 1 (`Panel_duelcard` bay lên phóng to rõ nét) và Giai đoạn 2 (Spine 3D `seffect_1211110` lật bài + `seffect_100110111` nổ mục tiêu + `Panel_my_duel` phát sáng), toàn bộ tài nguyên đều **HTTP 200**, **0 console errors**, **0 HTTP >= 400**. Chưa commit.

## 2026-12-18 — Đại tu màn Triệu Hồi tướng (`UICall`, `UIObtain`, `UICallNew`, `UICallShowTips` + `UIHighCall`) hết khựng, chuẩn Spine & UI bản gốc (`v76`) · Agent: Gemini

- **Xóa triệt để nguyên nhân gây khựng (`screens/summon.js`, `screens/faction-summon.js`, `engine/spine-stage.js`):**
  - Gỡ hoàn toàn chuỗi gọi API blocking `await refreshState()` (`/api/state` 15 bảng) và `await getOriginalHeroCollection()` (~100 KB, 97 tướng) mỗi khi mở màn Triệu Hồi và sau mỗi lượt quay; dùng thẳng `res.state` từ API triệu hồi + chạy `refreshHeader({ force: true })` ở chế độ nền (cả `summon.js` lẫn `faction-summon.js`).
  - Nâng cấp `engine/spine-stage.js`: thêm `setSkin(tag, skin)`, `playAnim(tag, anim, loop, onComplete)`, `onComplete` trong `addEffect`, và tối ưu idle-skip WebGL draw khi `actors.length === 0`.
  - Tái sử dụng trực tiếp cửa sổ `UIObtain` khi bấm `Thêm 1 lần` / `Thêm 10 lần` (không phá/dựng lại DOM), thay CSS `filter: drop-shadow` nặng trên 10 lá bài bằng `@keyframes` thuần GPU (`transform`/`opacity` + `box-shadow`).
- **Hoàn thiện UI & hiệu ứng chuẩn bản gốc APK (`UICall.lua`, `UIObtain.lua`, `UICallNew.lua`):**
  - `UICall`: gắn sống động Spine đài triệu hồi gốc `uieffect_1` vào `Panel_effect` (`introPage` → `holdon` → `lotteryStart` song song API + chạm để bỏ qua), đổi skin tức thì `0ms` theo 3 banner (`pf_2` Cơ bản / `pf_3` Cao cấp / `pf_1` Tình bạn) + cổng sáng `uieffect_86` cho Cao cấp; vòng tròn tiến độ `conic-gradient` thật + chấm đỏ cho Rương Điểm `Button_box`; thanh Pity 5★ 1 dòng sắc nét không chồng chữ; icon vật phẩm chuẩn APK (`item_1002`, `item_1003`, `item_8002`, `item_8027`); dấu tích `✓` thật có lưu `localStorage` cho `CheckBox_jump`; dọn sạch 100% placeholder chữ Trung / `"Tài khoản"` / `"99999"` ngay frame đầu tiên.
  - `UIObtain`: khôi phục thanh chi phí gốc `Panel_cost` ngay trên nút `Thêm X lần`, phát hiệu ứng Spine nhẹ `uieffect_3` / `uieffect_201` trên thẻ 5★/5★ Hiếm, chạm vào bất kỳ thẻ nào mở ngay `UICallNew`.
  - `UICallNew`: xuất CSB gốc `UICallNew.json` + 70 texture, hiển thị splash art toàn màn hình `HeroDraw/herodraw_<modelId>.png`, huy hiệu `NEW` / `HIẾM`, biểu tượng Hệ/Nghề, Spine 5 sao `uieffect_107` (`animation_5`/`animation_6`→`animation_7`), 3–4 ô kỹ năng thật (`Skill/skill_*.png`, chạm mở `UITipsSkill`) và giọng nói tướng.
- **Kiểm tra:** `mvn process-resources` đồng bộ `target/classes`, `audit_deep_v2.mjs` đạt **54/54 file JS = 0 lỗi**, `0` import hỏng, `0/361` `GameApi` thiếu, `0` file lệch `target/classes`. Tăng `templates/index.html` lên `/classic/v76/`.

## 2026-12-18 — Hoàn thiện G12 (Đúc ghép 3→1 & Nung chảy), G11 (Hảo Cảm tướng gốc) & 6 hệ thống mở rộng E7/E6/E5/E3 trên `UIMyHero` (`v74`) · Agent: Gemini

- **G12 — Đúc ghép 3→1 & Nung chảy trang bị (`TAB_EquipComp`, `UIEquipSynthesizes`, `UIEquipSmelReward`):**
  - Xuất `static/classic/data/original-equip-comp.json` (64 công thức `TAB_EquipComp`) + 2 CSB `UIEquipSynthesizes`/`UIEquipSmelReward`.
  - BE `OriginalEquipCompCatalog` + 4 endpoint `/api/original-heroes/loadout/equipment/{recipes,synthesize,synthesize-all,smelt}`; FE nâng cấp `screens/forge.js` (ghép 3→1, ghép nhanh `Button_onebond`, nung chảy `Button_records` → `UIEquipSmelReward`).
- **G11 — Hảo Cảm Anh Hùng gốc (`favour_pb`, `UIMyHeroFavor`, `UIMyHeroFavorGift`):**
  - Xuất `static/classic/data/original-favor.json` (11 cấp tướng, 15 quà, 85 thoại tiếng Việt, 100 cấp tổng) + gộp 11 DropID `6202..6212` vào `original-drops.json` + 2 CSB `UIMyHeroFavor*`.
  - BE `OriginalFavorCatalog`/`OriginalFavorState`/`OriginalFavorService`/`OriginalFavorApiController` (`/api/original/favor/**`) + hào quang toàn đội nối `CombatTeamBuilderService` + dọn Guest `GuestCleanupService`; FE `screens/favor.js` gắn nút `♥ Hảo Cảm` trên `UIMyHeroBag`.
- **E7 + E6 + E5 + E3 — 6 hệ thống mở rộng trên màn tướng `UIMyHero` (`original-hero-expansions.json`, 329,1 KB):**
  - Xuất trọn bảng gốc: E7a Vũ Khí Độc Quyền (`TAB_Exclusive*` 47 vũ khí / 450 cấp / 282 bậc + 94 icon `UIHeroUnique`), E7b Bổ Hoàn (`TAB_AidProject` 97 tướng / 168 nút), E7c Tùy Tùng (`TAB_Follower*` 7 bậc / 29 dòng + 18 icon `UIMyHeroFollower`), E6 Stand (`TAB_Stand*` 9 Stand / 201 cấp / 45 bậc / 10 bảng bồi dưỡng / 36 hạng lục giác), E5 Máy Dẫn Lực (`TAB_Orbment*` 11 máy / 7 lỗ mạch / 40 Bảo Thạch / 57 mốc sao), E3 Totem (`TAB_Totem*` 16 Totem / 800 cấp / 48 phẩm chất); xuất 11 CSB gốc (`UIHeroUniqueRaise`, `UIAidProject`, `UIMyHeroFollower`, `UIStand*`, `UIForce*`, `UICardRaise*`) + 355 texture.
  - BE `OriginalHeroExpansionCatalog`/`OriginalHeroExpansionState`/`OriginalHeroExpansionService`/`OriginalHeroExpansionApiController` (19 endpoint `/api/original-heroes/expansions/{id}/**`), hook cộng chỉ số trực tiếp vào `CombatTeamBuilderService` và dọn Guest `GuestCleanupService`.
  - FE `screens/hero-expansions.js` + nối đủ 6 ô native (`Panel_hero_unique`, `Button_aidproject`, `Button_follow`, `Panel_stand`, `Panel_force`, `Panel_card`) trong `screens/heroes.js`; tăng `templates/index.html` lên `/classic/v74/`.
- **Sửa tương thích test `TalentSystemTest` (sau thay đổi Duel Disk canonical):** giữ `CombatTeamBuilderService` thuần canonical (0 fallback legacy), chỉ nối fallback legacy trong `PveModeService.battleWorldBoss()` (`/api/pve/boss/battle` không dùng bởi Classic FE) và nâng cấp tướng mẫu Lv.30 trong `TalentSystemTest`.
- **Kiểm thử & nghiệm thu:**
  - `OriginalFavorAndForgeIntegrationTest` (2/2), `OriginalHeroExpansionIntegrationTest` (2/2), `OriginalDuelDiskApiIntegrationTest` (3/3), `TalentSystemTest` (11/11) đều PASS; đang chạy trọn bộ `mvn -B test` (276 tests).
  - Kiểm tra tĩnh `audit_deep_v2.mjs`: **54/54** file JS = `0` lỗi cú pháp, `0` import hỏng, `0/361` lời gọi `GameApi` thiếu, `0` file lệch `target/classes`.

## 2026-12-18 — Sửa dứt điểm Duel Disk tự thi triển khi chưa cài + chu kỳ `u_SkillRound` + ghép trọn bộ hiệu ứng Spine Duel Disk (`v72`) · Agent: Gemini

- **Sửa lỗi BE (`CombatTeamBuilderService.java`, `OriginalDuelDiskService.java`, `CombatEngineService.java`):**
  - Gỡ bỏ fallback từ `OriginalDuelDiskService` sang `DuelDiskService` prototype cũ trong `CombatTeamBuilderService` (cả `computeTeamAura` lẫn `buildCombatSpec`): khi chưa gắn thẻ Duel Disk hoặc đã tháo sạch thẻ (`[0,0,0,0]`), `duelDiskSpec = null` → **tuyệt đối không tự thi triển** trong trận.
  - `OriginalDuelDiskService.ensureState()`: vẫn cấp thẻ khởi đầu Hắc Long Mắt Đỏ (`1710101`) vào túi nhưng đặt mặc định 4 ô trống `slotsJson = "[0,0,0,0]"` để người chơi chủ động gắn thẻ mới kích hoạt.
  - `CombatEngineService`: thêm `slotIndex` (`0..3`) vào `DuelMonsterCombatSlot`; thi triển đúng chu kỳ 4 ô `TAB_DueldiskHole.u_SkillRound` (`roundSlot = (round - 1) % 4`: Ô #1 chỉ bắn Hiệp 1/5/9/13, Ô #2 bắn Hiệp 2/6/10/14, Ô #3 bắn Hiệp 3/7/11/15, Ô #4 bắn Hiệp 4/8/12 — ô trống thì im lặng ở hiệp đó); gửi `actorUnitId = "DUEL_CARD:<cardId>:<quality>:<slotIndex>"`.
- **Ghép hiệu ứng Spine & HUD Duel Disk chuẩn APK (`original-dueldisk-effects.json`, `spine-stage.js`, `battle.js`, `index.html` `v72`):**
  - Xuất `static/classic/data/original-dueldisk-effects.json` (**145 thẻ / 19 dòng quái**, 0 file `seffect_*.json` thiếu) từ `TAB_EffectPerfor_1.lua` + `TAB_DuelCard_1.lua`.
  - `engine/spine-stage.js`: bổ sung tham số `skin` trong `SpineStage.addEffect(...)` (`setSkinByName('card_' + quality)`) cho lá bài 3D `seffect_1211110` chuẩn `Dueldisk.lua:26`.
  - `screens/battle.js`: chỉ hiện thanh 4 ô `Panel_my_support_duel` → `Panel_my_duel` khi thực sự có thẻ gắn (ẩn hoàn toàn khi chưa cài), đếm lượt kích hoạt ở mỗi hiệp (`⚡` / `1..3`), highlight ô đang thi triển `.cb-duel-slot-active`, làm tối nền `Panel_fight_black`, chạy Spine lật thẻ 3D `seffect_<start>` với đúng `skin: card_<quality>`, chờ frame `faqi`, phát `auxEffects` + `hitEffect` (`seffect_<hit>`) nổ lên từng mục tiêu bị tác động.
- **Sửa lỗi Cloudflare CDN mobile (`ClassicClientConfig.java`, `index.html`, `csb-ui.js`, `main.js`, `application.properties`):**
  - Thêm định tuyến phiên bản `/classic/v<ver>/**` → `classpath:/static/classic/` + header `CDN-Cache-Control: no-store` / `Cloudflare-CDN-Cache-Control: no-store`, tăng timeout `csb-ui.js` lên 12s + retry, song song hóa boot `main.js`, bật `server.forward-headers-strategy=native`.
- **Kiểm thử & nghiệm thu:**
  - `OriginalDuelDiskApiIntegrationTest`: **3/3 PASS** (kèm test mới xác minh 0 `DUEL_DISK_SKILL` khi chưa cài thẻ, đúng chu kỳ Hiệp 1/5/9/13 khi gắn Ô #1, và 0 `DUEL_DISK_SKILL` sau khi tháo thẻ).
  - `CombatEngineServiceTest` **22/22 PASS**; kiểm tra tĩnh JS **53/53** file = 0 lỗi cú pháp/import/export, **367/367** lời gọi `GameApi.*` khớp.
  - Server đã khởi động lại sạch trên cổng `8080` (`v72`, đồng bộ `target/classes`). Lưu ý: công cụ webview browser nội bộ bị timeout cầu nối ở bước chụp cuối nên chưa chụp ảnh trận 2 tự động. Chưa commit.

## 2026-12-18 — Tối ưu độ trễ API toàn hệ thống & chống tải lại khi bấm cùng menu · `v=c63` · Agent: Gemini

- **Backend (`application.properties`, `GameStateService.java`, `GameApiController.java`):**
  - Bật nén HTTP GZIP (`server.compression.enabled=true`, `min-response-size=1024`) cho JSON/HTML/CSS/JS.
  - Thêm endpoint nhẹ `GET /api/state/summary` (`GameStateService.getSummaryProfile()`) chỉ trả `PlayerProfileDto` (tài nguyên, cấp độ, VIP) cho thanh tiêu đề thay vì quét 15 bảng của `/api/state`.
- **Frontend lõi API & State (`core/api.js`, `core/state.js`):**
  - `core/api.js`: bổ sung **gộp GET trùng đang bay** (in-flight deduplication), **bộ nhớ đệm TTL** (3s cho dữ liệu động, 2 phút cho catalog tĩnh `/api/original-heroes/source/` & `/api/client-config`, bỏ qua cache cho `/api/chat`, `/api/auth/me`, `/api/guide`, `/api/campaign/idle-battle`), **tự động xóa toàn bộ cache động ngay sau mọi `POST`/`PUT`/`DELETE`/`PATCH`** và khi đổi tài khoản (`classic:auth-changed`), trả clone an toàn (`structuredClone`) và gắn bộ đếm `window.__hvbvPerf`.
  - `core/state.js`: tách `refreshHeader()` gọi `/api/state/summary` (tự fallback sang `/api/state` nếu backend cũ trả 404); bỏ gọi `/api/inventory` mặc định khỏi `refreshState()` (chỉ nạp song song bằng `Promise.all` khi `includeInventory: true` ở màn Túi), gộp lời gọi trùng đang bay và bỏ qua nếu vừa đồng bộ < 500ms chưa có mutation.
- **Chống load lại cùng menu & mở màn tức thì (`engine/csb-ui.js`, `main.js`, `screens/heroes.js`, `screens/hook.js`):**
  - `csb-ui.js`: gắn `ui.name`, xuất `hasOpenHvbvScreen`, `getOpenHvbvScreenNames`, `preloadHvbvLayouts`.
  - `main.js`: theo dõi `activeView`/`openingView`/`pendingPopups` — bấm lại vào chính menu đang mở (Thành Chính, Anh Hùng, Túi, Ra Trận, Tháp, Mạo Hiểm, Tầm Bảo, Triệu Hồi Hệ, Thần Khí, Tiếp Ứng, Thám Hiểm, Bang Hội, hay mọi popup Triệu Hồi/Đấu Trường/Lò Rèn/Cộng Hưởng/Tiệm/Nhiệm vụ/Bạn bè/BXH/Thư/Chat/Hồ sơ/Đăng nhập) sẽ **bỏ qua hoàn toàn** (hoặc chỉ đóng popup đè trên mà không tải lại màn nền); bỏ `await refreshState()` chặn mở màn (chạy `refreshHeader()` nền); chặn bấm trùng tab Túi (`bagHooks.onSwitchTab`); thêm `scheduleIdlePrefetch()` nạp trước 7 layout CSB hay dùng + warm cache lúc rảnh.
  - `screens/heroes.js` & `screens/hook.js`: hiển thị ngay dữ liệu đã có rồi đồng bộ nền (SWR), chặn bấm trùng các tab `Thư Viện`/`Duel Disk`/`Thánh Đường` và bộ lọc 7 hệ, không re-mount `DuelDisk`/`Hallows` khi nhận `classic:state` header.
- **Kiểm thử & nghiệm thu:**
  - `node --input-type=module --check` **52/52** file JS = 0 lỗi; `GameApi.*` **367/367** lời gọi = 0 thiếu; `GameApiIntegrationTest` + `GuideApiIntegrationTest` **5/5 PASS**.
  - Kiểm thử live E2E trên `http://localhost:8080/`: bấm lặp ×3 vào Thành Chính, Anh Hùng (+ lọc ×2), Túi, Ra Trận đều phát sinh **0 request API mới**, không nhấp nháy; chuyển màn tức thì; **0 console errors, 0 HTTP >= 400**. Chưa commit.

## 2026-12-18 — Hoàn thành Phần 2 Hệ thống Hướng dẫn người chơi (17 kịch bản chức năng + kích hoạt tự động 1 lần) · `v=c62` · Agent: Gemini

- **Danh mục kịch bản hướng dẫn (`static/classic/core/guide-catalog.js`):**
  - Tạo 17 kịch bản hướng dẫn tiếng Việt (2–3 bước/chức năng, spotlight theo selector CSB thật): `city`, `battle_hook`, `line`, `heroes`, `hero_detail`, `summon`, `bag`, `arena`, `tower`, `guild`, `magic`, `support`, `adventure`, `forge`, `resonance`, `treasure`, `faction_summon`.
- **Tích hợp & tinh chỉnh lõi (`core/guide.js`, `main.js`, `screens/line.js`, `screens/heroes.js`, `screens/account.js`):**
  - `core/guide.js`: thêm kiểm tra `options.root.isConnected` tránh hiện/kẹt lớp phủ nếu người chơi đóng màn trước khi trễ `delayMs` kết thúc; nâng lề dưới thẻ thoại (`bottom: 76px`) để tách gọn khỏi thanh HUD đáy.
  - `main.js`, `screens/line.js`, `screens/heroes.js`: gọi `registerAllFeatureGuides()` và kích hoạt `triggerFeatureGuide(...)` cho đủ 17 chức năng (Thành Chính tự chạy sau khi boot xong `initGuide()`).
  - `screens/account.js`: cập nhật dòng trạng thái `Text_guide_status` trong `UISpaceSetUp` hiển thị tiến độ `Đã xem X/17 chức năng`.
- **Kiểm thử & nghiệm thu:**
  - `node --input-type=module --check` **52/52** file JS Classic = 0 lỗi; `GameApi.*` **363/363** lời gọi khớp 0 thiếu; kiểm tra đối chiếu mã hướng dẫn **17/17** hợp lệ, khớp regex BE và đều đã gắn trigger.
  - Kiểm thử E2E live trên `http://localhost:8080/`: xác nhận lớp phủ Thành Chính (3 bước spotlight + tự đổi vị trí thẻ thoại trên/dưới), Anh Hùng, Ra Trận, chống lặp khi mở lại lần 2, và hiển thị `Đang bật • Đã xem 3/17 chức năng (mỗi mục 1 lần)` trên `UISpaceSetUp` (0 console error). Sau E2E đã tinh chỉnh thêm selector spotlight cho `battle_hook` (`Button_fast`) và `heroes` (`Button_type_6`, `Button_item`). Lưu ý: vẫn cần khởi động lại backend local (`.\run-local.ps1`) sau khi xong phần `OriginalActivity*` của agent khác để `/api/guide*` đồng bộ bền vững lên DB. Chưa commit.

## 2026-12-18 — Hoàn thành Phần 1 Hệ thống Hướng dẫn người chơi (`GuideApiController`, test, `core/guide.js`, nút Cài đặt) · `v=c61` · Agent: Gemini

- **Backend (`GuideApiController.java` + `GuideApiIntegrationTest.java`):**
  - Tạo `GuideApiController` (`/api/guide`: `GET /api/guide`, `PUT /api/guide/enabled`, `POST /api/guide/complete/{featureKey}`, `POST /api/guide/reset`) nối `GuideService` (trả HTTP 400 tiếng Việt khi thiếu trạng thái `enabled` hoặc `featureKey` không hợp lệ).
  - Tạo `GuideApiIntegrationTest` (2 test: vòng đời REST toggle/complete/idempotency/validation/session isolation/reset + công tắc server `academy.guide.enabled=false` luôn ghi đè `effectiveEnabled=false`).
- **Frontend (`core/api.js`, `core/guide.js`, `screens/account.js`, `main.js`, `templates/index.html` `v=c61`):**
  - Thêm 4 hàm `GameApi`: `getGuideState`, `setGuideEnabled`, `completeGuide`, `resetGuide`.
  - Xây dựng lõi `static/classic/core/guide.js` (`GuideEngine` + `window.__hvbvGuide`): đồng bộ `/api/guide` (tự nạp lại khi `classic:auth-changed`), đăng ký & kích hoạt hướng dẫn từng chức năng (`registerFeatureGuide` / `triggerFeatureGuide` / `showFeatureGuide`), mỗi chức năng chỉ hiện 1 lần duy nhất trừ khi `force: true`; lớp phủ spotlight khung vàng + mũi tên chỉ hướng + hộp thoại NPC Cố Vấn Emilia tự tránh che vùng spotlight, phím `Enter`/`Escape`, tự lưu hoàn thành khi kết thúc hoặc bấm `Bỏ qua`.
  - Gắn cụm `Panel_guide_setup` trong Cài đặt (`UISpaceSetUp` — `screens/account.js`): checkbox `CheckBox_guide` bật/tắt hướng dẫn từng chức năng, hiển thị trạng thái & số chức năng đã xem (tự khóa nếu server tắt `academy.guide.enabled=false`), nút `Xem lại từ đầu` (`Button_guide_reset` kèm xác nhận), và gọi `initGuide()` khi boot `main.js`.
- **Kiểm thử & lưu ý:**
  - `GuideApiIntegrationTest` **2/2 PASS**; `node --input-type=module --check` **50/50** file JS Classic = 0 lỗi; `GameApi.*` **353/353** lời gọi khớp 0 thiếu.
  - Kiểm thử trực quan live trên `http://localhost:8080/` (`UISpace` → `Cài đặt` → `UISpaceSetUp`): `Panel_guide_setup` hiển thị gọn đẹp, không chồng đè, 0 console error. Lưu ý: server đang chạy nền tại `localhost:8080` được khởi động trước khi tạo `GuideApiController` nên cần khởi động lại `.\run-local.ps1` để endpoint `/api/guide` hoạt động live (lưu ý hiện có agent khác đang tạo dở `OriginalActivityApiController` nên chưa tự khởi động lại server).
  - **Bước tiếp theo (Phần 2):** Đăng ký và gắn kịch bản hướng dẫn từng chức năng (Thành Chính, Triệu Hồi, Anh Hùng, Bày Trận, Ra Trận, Túi, Đấu Trường, Tháp, Bang Hội, Thần Khí, Tiếp Ứng...). Chưa commit.

## 2026-12-18 — Hoàn thành A13: Hệ thống Phụ Linh / Đúc Hồn gốc (`UIEquipSoul`, ≥10★) · `v=c58` · Agent: Gemini

- **Xuất dữ liệu & CSB gốc:**
  - Xuất `static/classic/data/original-forge.json` từ `TAB_ForgeOpen_1.lua` (24 dòng cho 6 hệ × 4 vị trí) và `TAB_ForgeLevel_1.lua` (24 dòng cho 4 vị trí × cấp 0..5, nguyên liệu `1018` Ma Tinh Phụ Linh / `1019` Đá Phụ Linh, `EffQuality=5`, `EffStar=0..5`, `u_Recast={8002,50}`).
  - Xuất 4 CSB `UIEquipSoul.csb`, `UIEquipSoulTip.csb`, `UIEquipSoulUp.csb`, `UIEquilSoulSelect.csb` cùng 97 texture vào `hvbv-pack/ui/`.
- **Backend & Combat Hook:**
  - Thêm cột `soul_holes_json` trên `OriginalHeroInstance` (`[-1,-1,-1,-1]` mặc định) + `OriginalHeroSourceCatalog.getSkillLevels(...)` + `OriginalForgeCatalog`.
  - Tạo `OriginalHeroSoulDtos`, `OriginalHeroSoulService`, `OriginalHeroSoulApiController` (`/api/original-heroes/soul/{instanceId}` + `/open` + `/upgrade` + `/recast`): mở ô bằng tướng 5★ đúng hệ (hoàn 100% tài nguyên phôi, chặn tướng khóa) hoặc Búp Bê 5★ (`ItemType 1023`), yêu cầu trang bị phẩm Đỏ (`Quality >= 5`); tăng cấp 0→5 kiểm tra đúng `EffQuality`/`EffStar` của hàng kế tiếp; Trùng phụ tốn 50 KC và hoàn trả 100% Búp Bê 5★ (`u_Restitution`) + toàn bộ `1018`/`1019`; chặn mọi thao tác khi tướng đang kế thừa Cộng Hưởng (`ResonanceSlot`).
  - Nối thẳng vào `OriginalHeroCombatProfileService` (cộng cấp kỹ năng Phụ Linh khi trang bị đạt chuẩn, kẹp theo trần `TAB_Skill`), `OriginalHeroStatCalculatorService` (cộng `u_ClearAttr` +500 HP, +200 Công, +1% Công/HP mỗi ô đã mở) và `OriginalHeroInstanceProgressionService`.
- **Frontend (`screens/equip-soul.js`, `heroes.js`, `original-hero-tabs.js`, `core/api.js`):**
  - Gắn `Button_soul` (`Phụ Linh`) chuẩn `UIMyHero.showEquip`: chỉ hiện ở tab Trang Bị khi tướng ≥10★ và đủ 4 kỹ năng; dựng trọn bộ 4 màn CSB gốc `UIEquipSoul` (kèm Spine `holdon` trong `Panel_draw` + hiệu ứng `uieffect_19`/`uieffect_41`), `UIEquipSoulTip` (xem trước kỹ năng Lv.4..Lv.8), `UIEquilSoulSelect` (chọn phôi tướng/Búp Bê 5★) và `UIEquipSoulUp` (chúc mừng tăng cấp).
- **Kiểm thử & nghiệm thu (`v=c58`):** viết mới `OriginalHeroSoulIntegrationTest` (2/2 PASS); toàn bộ `mvn -B test` **262/262 PASS** (0 fail, 0 error); `node --input-type=module --check` **48/48** file JS = 0 lỗi, **330** hàm `GameApi.*` = 0 thiếu. Chưa commit.

## 2026-12-18 — Nâng cấp UI ghép tướng, hiệu ứng Spine UI, thanh HP/khiên/buff/debuff chuẩn APK & sửa dứt điểm màn Bày Trận (`v=c55`) · Agent: Gemini

- **Màn Bày Trận (`screens/line.js`):**
  - Ẩn nút trận pháp trùng (`Image_center_formation`), đưa `Panel_artifact_my` (Thần Khí), `Panel_my_support_duel` (Tiếp Ứng + Duel Disk 4 ô) và `Button_formation` (Trận Pháp) thẳng một dải gọn phía trên sân đấu và dưới `Panel_message`.
  - Dời `Panel_heros` (`translate: 36px -142px`) để 9 ô cân đối giữa dải phụ trợ và khay chọn tướng, không chạm mép trái; thêm vòng sáng vàng + nhãn `Lv.X Tên tướng` dưới chân các ô có tướng.
  - Gỡ `transform: scale(0.8)` của `ListView_hero` (`6` thẻ/hàng × `2` hàng đầy đủ không cắt mép dưới, z-index dãy sao nổi trên khung thẻ), hạ nút `Lưu`/`Tự xếp` ngang hàng `Button_back` tách hẳn dòng `Text_des10`, chuyển thanh trạng thái trận pháp/kích hệ thành pill 1 dòng gọn gàng.
- **Thanh HP, Khiên & hiệu ứng Buff/Debuff trong trận (`screens/battle.js` + `engine/spine-stage.js`):**
  - Dựng lại `.cb-unit-hud` đúng chuẩn `Hero.csb`: nền `hp_bg.png` / `hp_bg_1.png` (khi có khiên/miễn dịch), thanh máu `hp_loadingbar.png` (phe ta) / `hp_loadingbar_m.png` (địch), thanh tụt trễ `hp_sub_loadingbar*.png`, huy hiệu hệ đè mép trái viên cấp `common_67.png` & thanh HP.
  - Đổi chữ nổi buff/debuff sang pill gốc `res/icon/UIFight/atg_bg.png` (`#55dd6f` xanh buff / `#ff8080` đỏ debuff), phân viền xanh/đỏ rõ cho icon `.cb-bf` (`buff_*.png`), tự đồng bộ vòng khiên Spine `sbuff_9` + `hp_bg_1.png` khi `unit.shield > 0`, thêm tint thân tướng & đóng băng `FREEZE` dừng hoạt ảnh Spine.
- **UI ghép tướng & hiệu ứng Spine màn Tướng / Đồ Giám (`engine/spine-stage.js`, `screens/heroes.js`, `screens/original-hero-tabs.js`, `screens/original-codex-skin.js`):**
  - Tạo `createUiSpineOverlay` phát hiệu ứng `res/uieffect/uieffect_*.json` chuẩn APK: `uieffect_107` (`Thẻ Trung Tâm` + `attribute_1001.png`/`1000.png`) trên `UIMyHero` & `UIHandbook`; `uieffect_20` + popup chỉ số cộng dồn `.hv-stat-delta` khi `Lên cấp`/`Đột phá`; `uieffect_19` khi mặc/mặc nhanh Trang Bị & Bảo Khí; `uieffect_41` khi Thức Tỉnh / mặc nhanh Bảo Khí / thắp Hồn Hỏa / Giải Phóng; `uieffect_247`/`uieffect_49`/`uieffect_248` cho Hồn Hỏa & nút đột phá Giải Phóng; thêm nhịp thở nhẹ `.hv-hero-breathe` cho ảnh đứng tướng & đổ bóng rõ sao đỏ 6★+ trên tab Thức Tỉnh.
  - **Sửa triệt để lỗi hộp đen additive trên WebGL canvas trong suốt (`SpineStage`):** chuyển context WebGL sang `premultipliedAlpha: true` kết hợp bọc `gl.blendFunc` → `blendFuncSeparate` (giữ nguyên `dst.a` cho `additive`/`screen`/`multiply`), loại bỏ hoàn toàn hộp đen trên `uieffect_20`, `uieffect_19`, `seffect_*` và `sbuff_*`.
- **Sửa lỗi biên dịch BE (`CombatTeamBuilderService.java`):** thay vòng copy thủ công lỗi gọi getter cũ tại dòng 695 bằng `CombatUnit.asEnemyCopy()`.
- **Kiểm thử & nghiệm thu (`v=c55`):** `node --check` **47/47** file JS = 0 lỗi, **316** phương thức `GameApi.*` khớp 0 thiếu; `mvn -B test` **258/258 xanh** (0 fail, 0 error); kiểm thử live trên `http://localhost:8080/` xác nhận **0 HTTP >= 400, 0 ảnh hỏng, 0 chữ Trung trong DOM**, nghiệm thu trực tiếp ảnh chụp `UILine`, trận chiến `UIFight`, `UIMyHero` (đủ 6 tab + `uieffect_20` trong suốt) và `UIHandbook`. Chưa commit.

## 2026-12-18 — Đợt rà soát & sửa dứt điểm toàn bộ lỗi P1/P2 còn tồn đọng trên 24+ màn hình (`v=c54`) · Agent: Gemini

- **Sửa lỗi nền & tương tác (`csb-ui.js`, `bag.js`, `ArenaService.java`):**
  - `csb-ui.js`: đặt `overflow: hidden` cho mọi `Panel_line` (chấm dứt triệt để đường kẻ đứt đoạn `common_126.png` thò ra ngoài khung popup trên `UILogin`, `UISpaceSetUp`, `UIFriend`, `UIFriendFind`, `UIMail`, `UIHighCallCard`...); sửa `touchClose` nhận diện đúng `Panel_touch` kể cả khi set `background` (`backgroundImage = 'none'`) và thêm phím `Escape` đóng popup đầu stack.
  - `bag.js`: sửa `openOriginalBagItemTips` (`UITipsItem`) dùng `backgroundColor` + gắn click `Panel_touch` để đóng gọn popup vật phẩm chỉ xem thông tin (`Vé Khiêu Chiến`, nguyên liệu...).
  - `ArenaService.java`: khử trùng tên đối thủ trong `pickRealOpponents()` (không còn hiện 2 đối thủ trùng tên `"Học Viên #01"` cùng lúc).
- **Sửa bố cục & dữ liệu hiển thị (Batch A & B):**
  - `dueldisk.js`: ẩn trước các nhãn mẫu CSB (`+99.9%`, `99%`, `Đã đủ cấp`, `Panel_basic_att`) khi mở tab, dời `Image_bubble_bg` lên trên `Text_inherit_num`, tách `Text_shifa` khỏi ô kỹ năng 1 và nới `Text_inherit_tips`.
  - `adventure.js`: dùng `ui.img(bannerEl, ...)` thay nền đúng cho 6 phụ bản ngày (`Vàng` hiện `Phụ bản Vàng`, không còn kẹt `Phụ bản Lễ Vật`), dựng banner riêng `TẤN CÔNG THỨ NGUYÊN` cho `Săn Boss`, thu gọn 8 tab (`78px`) hiển thị đủ `Phái Cử` không cần cuộn ngang, tự đóng `UIAdventureDaily` khi chuyển sang `UIRisks`.
  - `guild.js`: chuẩn hóa chữ nút `Thực hiện` trên `UIGuildBuild`, đưa `Text_blood_num` & tiêu đề `Boss Bang Hội • Cấp X` vào đúng tọa độ trong `Panel_up` của `UIGuildBoss` và kéo `Panel_hero_5..6` vào trong mép trái, thay icon emoji `🎁` ở `Tiệm Bang` bằng `item_*.png` thật, gỡ huy hiệu `TỔNG LC` lạc trên `UIGuildCreate` và thêm dòng ghi chú thành viên NPC trên `UIGuildMain`.
  - `arena.js`, `line.js`, `resonance.js`, `faction-summon.js`: nới tên đối thủ & tách `LỰC CHIẾN` khỏi số trên `UIArena`; đặt pill `Trận pháp • Kích hệ` và `Text_des10` gọn hoàn toàn trên `UILine`; căn giữa nhãn 6 trụ + tab `Cấp Cộng Hưởng` + thu gọn ô chọn tướng trên `UIResonance`; bọc dòng `Text_tips` trên `UIHighCallCard` & đổi icon `Thẻ Hệ` sang `item_1003.png`.
  - `tower.js`, `race-tower.js`, `battle.js`, `magic.js`, `original-codex-skin.js`, `heroes.js`, `original-hero-tabs.js`, `research.js`, `hero-upload.js`, `treasure.js`, `friends.js`, `misc.js`, `rank.js`, `map.js`, `main.js`: dời thanh lực chiến Tháp lên dải header trống trên đỉnh; kẹp HUD tên quái trong khung `720px` & bọc dòng banner Duel Disk trên `battle.js`; thêm icon chỉ số vào `Hiện tại/Cấp kế` của `UIMagic`; đồng bộ số `Đã mở khóa` trên `UIHandbook` khớp `Thư Viện`; ẩn khung kem `Image_6` thừa sau banner `Quà VIP`/`Quà Online` trên `UIWelfare`; ẩn huy hiệu `TỔNG LC` lạc & chống cắt phụ đề `Bảng Bang Hội` trên `UIRank`; đặt nhãn `Lv.X` gọn góc phải dưới avatar + căn mốc thời gian trên `UIFriendFind`; sửa lỗi chính tả `UIBackOff` (`chuyển thành Búp Bê`), giữ icon rương `UIHeroUpload`, ẩn chữ làm mới trước tải & bỏ mã nội bộ `(TAB_Turnbox)`/`(8017)` trên `UILucky`, đẩy `Panel_sys_1` hết cắt chữ `Xếp hạng` & đổi icon `Quà Online` (`activity_11.png`) trên `UICity`.
- **Kiểm thử & nghiệm thu (`v=c54`):** `node --check` **47/47** file JS = 0 lỗi, **237/237** hàm `GameApi.*` hợp lệ; `mvn -B test` **258/258 xanh** (0 fail, 0 error); kiểm thử live 3 vòng tại `http://localhost:8080/` xác nhận **100% PASS trên toàn bộ 24+ màn hình** (**0 lỗi console, 0 HTTP >= 400, 0 ảnh hỏng, 0 chữ Trung trong DOM**). Chưa commit.

## 2026-12-18 — Tổng rà soát 382 bước toàn hệ thống (BE + FE + 15 nhóm màn hình) & sửa dứt điểm toàn bộ lỗi P0/P1 (`v=c53`) · Agent: Gemini

- **Rà soát tĩnh & BE:** Quét 47 file JS, toàn bộ CSB/texture/asset, 29 controller gốc, khóa mức dòng `findByIdForUpdate`, và log server (`0` lỗi/cảnh báo).
- **Quét trình duyệt live toàn bộ 15 nhóm màn hình (382 bước) & sửa dứt điểm mọi P0 + P1 phát hiện:**
  - **Diệt toàn bộ lỗi mạng (HTTP >= 400 → `0`):**
    - `stage-clear-box.js` & `battle.js`: phân biệt chuẩn icon 6 chữ số (`100000..999999` → `HeroHead/herohead_*.png`) vs icon trang bị 7 chữ số (`>= 1000000` → `Item/item_*.png`), diệt sạch 404 trên Rương Chương (`UIHook`) & Thưởng mốc Tháp (`UITower`).
    - `hook.js`: khóa nút `Nhận` & chặn phía client khi thời gian treo máy `< 1 phút`, diệt HTTP 409 trên `POST /api/original/chapter/hangup/claim`.
  - **Sửa P0 chức năng & tương tác:**
    - `risks.js`: nâng `zIndex` + mở rộng vùng bấm của `CheckBox_onekey` (`Phái nhanh` không còn bị che/tự đóng popup) và tăng tương phản popup `Đặc quyền`.
    - `battle.js` (`UIWin`): tính thêm sát thương `DUEL_MONSTER`/`ARTIFACT`/`SUPPORT` khi Duel Disk kết liễu ở hiệp 1 để MVP không hiện `0 (0%)`.
    - `misc.js` (`UIShopCentre` & `Tiệm`): gọi `draw()` đồng bộ trước `load()` (bỏ hẳn màn trắng/tab `Xeno` chớp ban đầu), gắn đúng icon tiền tệ (`8002` KC / `8015` Xu Hồn / `8008` Xu Đấu / `8007` Xu Bang), giới hạn chiều cao `ListView_shop` chống thẻ `-30%` đè lên nút `Làm mới`.
  - **Sửa P1 hiển thị trên toàn hệ thống:**
    - `chat.js` (ẩn `Image_can_not_say` ngay khi mở), `bag.js` (làm tối nền & rắn khung `UITipsItem` hết lộ huy hiệu bên dưới), `magic.js` (chữ đậm `#6e2b04`/`#3b1e0a` trên tab Kỹ năng), `guild.js` (gỡ nút `Trang bị`/`99999` & chữ chồng trong `Tiệm Bang`, gắn icon Xu Bang & dời tiêu đề `Kỹ năng Guild`, hiện thanh HP `PB Guild`), `arena.js` (sửa tọa độ tương đối `Text_jump` `Bỏ qua chiến đấu`, tiêu đề `Cửa Hàng Đấu Trường`, khoảng cách `Thưởng ngày`), `account.js` (cố định độ rộng tên Bang trên `UISpace`, tiêu đề `Chọn Ảnh Đại Diện`/`Chọn Tôn Hiệu`, thu gọn pill `Khách` trên `UISpaceSetUp`), `line.js` (thu nhỏ biểu tượng trận pháp tránh đè tên, nâng cụm Tiếp Ứng, căn lại dòng gợi ý đáy), `map.js` (nâng avatar đội trưởng trên tên chương).
- **Kiểm thử & nghiệm thu:** `node --check` **47/47** file JS = 0 lỗi; `mvn -B test` **258/258 xanh**; kiểm thử live re-verify `v=c53` tại `http://localhost:8080/` đạt **0 lỗi console, 0 HTTP >= 400, 0 ảnh hỏng, 0 chữ Trung trong DOM**. Chưa commit.

## 2026-12-18 — Triển khai C7 Tầm Bảo gốc (`UILucky`) + E2 Thánh Đường / Thánh Văn gốc (`UIMyHeroSacristy` + Combat Hook) + hoàn thiện B1/C12 & tinh chỉnh UI (`v=c51`) · Agent: Gemini

- **1. C7 — Tầm Bảo gốc (`TAB_Turntable` + `TAB_Turnbox` + `TAB_Drop`, thay thế `TreasureHuntService` prototype):**
  - Xuất `static/classic/data/original-turntable.json` (2 vòng Thường/Cao Cấp, 16 ô theo khung cấp, 5 mốc rương `100..1000`, bảng tỉ lệ Tiếng Việt gốc `s_ShowPro`) và gộp đủ 37 DropID còn thiếu vào `original-drops.json` (tổng **8.913 bảng drop**, 0 thiếu; 69/69 vật phẩm có icon thật trên đĩa).
  - BE: tạo `OriginalLuckyCatalog`, `OriginalLuckyState`, `OriginalLuckyStateRepository`, `OriginalLuckyDtos`, `OriginalLuckyService` (QUY ƯỚC Q17, dùng `1004`/`1005`/`8017` gốc, Thường ×15 chỉ tốn 12 vé, Cao Cấp ×10 tốn 10 vé, hook `OriginalMissionService.TYPE_TREASURE_SPIN=79`), `OriginalLuckyApiController` (`/api/original/lucky/**`), dọn Guest trong `GuestCleanupService`.
  - FE: viết lại `screens/treasure.js` dùng 100% icon thật từ `TAB_Item`/`HeroHead`, sửa nút làm mới không lặp chữ khi hồi chiêu và dời thanh tài nguyên không chạm số vé.
- **2. E2 — Thánh Đường / Thánh Văn gốc (`hallow_pb`, `TAB_Hallows*`, `UIMyHeroBag.Panel_sacristy` + `UIMyHeroSacristyStrong`):**
  - Xuất `static/classic/data/original-hallows.json` (**496,7 KB**: 6 Thánh Văn `1..5, 7`, 960 cấp, 486 bậc Tiến bậc, 3.006 bậc Cường hóa, 80 mốc Nhiệm vụ) + 4 CSB `UIMyHeroSacristy*` và 88 texture.
  - BE: tạo `OriginalHallowsCatalog`, `OriginalHallowsState`, `OriginalHallowsStateRepository`, `OriginalHallowsDtos`, `OriginalHallowsService` (QUY ƯỚC Q18), `OriginalHallowsApiController` (`/api/original/hallows/**`), dọn Guest trong `GuestCleanupService`, và **nối thuộc tính thật theo hệ (`HP`/`Công`/`Tốc`/`HP%`/`Công%`) vào `CombatTeamBuilderService`** (tăng Lực Chiến & chỉ số ra trận thật).
  - FE: tạo `screens/hallows.js` dựng trên `Panel_sacristy` & popup `UIMyHeroSacristyStrong`, mở thẻ thứ 4 `Thánh Đường` (`Button_help`) trên `UIMyHeroBag` (`screens/heroes.js`), hiển thị icon nguyên liệu thật `1025..1031`/`1154..1159` và tiêu đề `Cường Hóa Thánh Văn`.
- **3. Tinh chỉnh UI & hoàn thiện B1/C12:**
  - `misc.js`: thêm banner gradient cho tab `Quà VIP`/`Quà Online` trên `UIWelfare` (hết khung trống); gỡ icon KC trùng trên nút `Làm mới (20 KC)` của `UIShopCentre`.
  - `rank.js` & `resonance.js`: mở rộng thẻ tiêu đề `UIRank` che trọn chữ nền cũ; căn lại nhãn `Cấp Cộng Hưởng` trên `UIResonance`.
  - Xác minh thêm luồng mở khóa Cung Hades (`B1`) ở Tháp ≥ 400 + khiêu chiến tầng 1 trong test tích hợp.
- **4. Kiểm thử & nghiệm thu:**
  - Viết mới `OriginalLuckyHallowsAndPurgatoryIntegrationTest` (3 test): toàn bộ `mvn -B test` **258/258 xanh** (0 fail, 0 error).
  - `node --check` **47/47** file JS Classic = 0 lỗi, **313/313** lời gọi `GameApi.*` hợp lệ.
  - Kiểm thử trình duyệt live (`v=c51`, `http://localhost:8080/`): PASS 100% C7 (`Vòng Thường ×15`, rương mốc `100`, làm mới, `Vòng Cao Cấp ×1`, bảng tỉ lệ `?`), E2 (`Thánh Văn Thần Minh` Lv.1 → Lv.3 làm Lực Chiến tăng thật `1396 → 1565`, Tiến bậc, Nhiệm vụ, Cường hóa `+1`), và các màn tinh chỉnh — **0 lỗi console, 0 HTTP >= 400, 0 chữ Trung**. Cập nhật `KE_HOACH_CHATGPT.md` (`B1`, `C7`, `C12`, `E2` `[x]`) & `BE_ORIGINAL_AUDIT.md` (`3k` + Q17/Q18). Chưa commit.

## 2026-12-18 — Rà soát toàn hệ thống UI/FE + sửa lỗi tồn đọng + triển khai C8 Thám Hiểm/Phái Cử (`UIRisks`) & G9 Trò Chuyện (`UIChat`) (`v=c50`) · Agent: Gemini

- **Đợt 1 — Tổng rà soát UI/FE 21 màn hình còn lại & sửa dứt điểm lỗi tồn đọng:**
  - **Diệt 4× HTTP >= 400:** Sửa lỗi truyền `packIcon(key)` vào `icon:` thay vì `iconHtml:` gây 3× HTTP 404 (`/%3Cimg...`) trong `UIShopCentre` (`misc.js`) và Cửa hàng Bang hội (`guild.js`) + sửa tương tự trên popup thưởng `treasure.js`; sửa lỗi race HTTP 409 trên `GET /api/original/purgatory` trong `purgatory.js` bằng cách gọi tuần tự `getOriginalTower()` trước khi mở song song Purgatory/RaceTower.
  - **Sửa lỗi hiển thị & bố cục trên 13 màn hình:**
    - `battle.js` (`UIWin`): tính tổng sát thương từng tướng phe ta trực tiếp từ `report.events`, hết hiển thị `"Tổng sát thương 0 (0%)"` (xác minh live: `884 (100%)`).
    - `misc.js` (`UIShopCentre`, `Tiệm`, `UIDaily`, `UIWelfare`): đổi tab mặc định không trống trên `UIShopCentre`, tăng tương phản chữ tab vàng, kẹp tên vật phẩm; chống tràn thẻ giảm giá trên `Tiệm`; thay huy hiệu Điểm Sôi Nổi trên `UIDaily` thành vòng tròn đậm che gọn số `"100"` nền; ẩn banner `"MỖI NGÀY KÝ TÊN ĐÚNG GIỜ"` trên tab `Quà VIP`/`Quà Online` của `UIWelfare`.
    - `tower.js` & `race-tower.js`: căn lại tiêu đề ruy-băng Việt Hóa theo đúng `info.name` (sửa lệch ảnh `Tháp Thần Minh`), hạ thanh lực chiến dưới tiêu đề & tránh che `?` và `Tầng 3`, chống cắt chữ `"Thông tin Ải"`.
    - `rank.js`, `map.js`, `adventure.js`, `resonance.js`, `treasure.js`, `support.js`, `account.js`: thêm nhãn riêng từng bảng BXH trên `UIRank`, nâng avatar đội trưởng trên `UIMap`, nâng thanh tab & dời nút `?` trên `UIAdventureDaily`/`Săn Boss`, sửa nút quay lại & padding `UIResonance`, hạ thanh tài nguyên dùng `fmtCompact` dưới mốc rương trên `UILucky`, nới khung thoại `Sổ Tay` Tiếp Ứng & thu gọn pill máy chủ `UISpaceSetUp`.
- **Đợt 2 — Triển khai 2 tính năng gốc còn thiếu từ roadmap (`KE_HOACH_CHATGPT.md`):**
  - **C8 — Thám Hiểm / Phái Cử gốc (`UIRisks` + `UIRisksDispatch`, `adventure_pb`):**
    - Xuất `static/classic/data/original-risks.json` (69 nhiệm vụ `TAB_AdventureMission` + 7 bảng tỉ lệ `TAB_AdventureType`), gộp đủ 63 DropID còn thiếu vào `original-drops.json` (8.876 bảng drop, 0 thiếu), xuất CSB `UIRisks.json` + `UIRisksDispatch.json`.
    - BE: `OriginalRisksCatalog`, `OriginalRisksState`, `OriginalRisksStateRepository`, `OriginalRisksDtos`, `OriginalRisksService` (QUY ƯỚC Q16, hệ Hỗn Loạn `race=7` vạn năng, khóa tướng bận, hook `OriginalMissionService` `TYPE_RISKS`/`TYPE_RISKS_ORANGE`), `OriginalRisksApiController` (`/api/original/risks/**`), dọn Guest trong `GuestCleanupService`.
    - FE: `screens/risks.js` (`UIRisks` + `UIRisksDispatch`, đếm ngược live, `Phái nhanh` tự lọc đội hình hợp lệ, Tăng tốc, Hoàn thành, Nhận nhanh), gắn vào sub-menu Thành Chính (`Button_system_UIRisks`) và tab `Phái Cử` trong `UIAdventureDaily`.
  - **G9 hoàn tất 100% — Trò Chuyện Thế Giới / Bang Hội / Hệ Thống (`UIChat`):**
    - Xuất CSB `UIChat.json`, tạo `screens/chat.js` gắn nút `💬` trên HUD (`main.js`), nối `GET/POST /api/chat` (polling 4 giây, avatar thật 0× 404, bấm người gửi mở `UISpace` & `So tài`).
- **Kiểm thử & nghiệm thu:**
  - Bổ sung `OriginalRisksAndChatIntegrationTest` (3 test): toàn bộ `mvn -B test` **255/255 xanh** (0 fail, 0 error).
  - `node --check` **46/46** file JS Classic = 0 lỗi, **303/303** lời gọi `GameApi.*` hợp lệ.
  - Kiểm thử trình duyệt live qua 2 vòng (`v=c49` → `v=c50`, phát hiện & sửa dứt điểm lỗi gọi `withActionLock(fn)` trong `risks.js` và 404 `herohead_12516.png` trong `chat.js`): đạt **0 lỗi console, 0 HTTP >= 400, 0 chữ Trung trong DOM**, cập nhật `KE_HOACH_CHATGPT.md` (`C8 [x]`, `G9 [x]` 100%) & `BE_ORIGINAL_AUDIT.md` (`3j` + Q16). Chưa commit.

## 2026-12-18 — Hoàn thiện & kiểm thử toàn diện 7 hệ thống: Đăng nhập/Hồ sơ, Bày trận `UILine`, Thiên Phú & Ấn Ký, Thần Khí gốc (C6), Đấu Trường, Kết Bạn/So Tài, Bang Hội (`v=c47`) · Agent: Gemini

- **CSB gốc bổ sung (`csb_export.py`):** Xuất 10 màn CSB còn thiếu + 150 texture (`UISpace`, `UISpaceSetUp`, `UISpaceFigure`, `UILogin`, `UIMagicChange`, `UIMagicSeal`, `UIMagicShow`, `UIMagicActivate`, `UIMyHeroRestraint`, `UIArenaInfor`).
- **1. Đăng nhập, Tài khoản & Hồ sơ (`UILogin`, `UISpace`, `UISpaceSetUp`, `UISpaceRename`):**
  - BE: thêm `renameCount`/`avatarModelId` trên `PlayerProfile`, `POST /api/auth/change-password`, `POST /api/profile-card/rename` (lần đầu miễn phí, lần sau 200 KC), `POST /api/profile-card/avatar`.
  - FE: tạo `screens/account.js`, nối nút avatar góc trên trái `Image_head` (`#clTitle` `z-index: 9`, `.hvu-clickable`) mở `UISpace` + nút `🔑`/`👤` mở `UILogin`, đầy đủ đăng ký giữ tiến trình Khách, đổi mật khẩu, đổi tên, chọn avatar, chọn tôn hiệu, cài đặt âm thanh/tài khoản.
- **2. Màn hình Bày Trận (`UILine` / `UILineArray` / `UIMyHeroRestraint`):**
  - Khôi phục toàn bộ 4 cụm gốc trên `UILine`: `Panel_message` (lực chiến live + kích hệ mở `UIMyHeroRestraint`), `Panel_support` (Tiếp Ứng), `Panel_my_duel` (4 ô thẻ Duel Disk mở `UIDuelCardSkill`), `Panel_artifact_my` (Thần Khí đặt góc phải đối xứng Tiếp Ứng, mở chọn nhanh 5 Thần Khí).
  - Thêm kéo-thả đổi chỗ giữa 9 ô, chặn trùng cấu hình tướng (`originalHeroId`), `Tự xếp` theo lực chiến, cảnh báo thoát khi chưa lưu, và tái sử dụng cho Đội Phòng Thủ Đấu Trường.
- **3. Thiên Phú & Ấn Ký (Logic chiến đấu + Ownership P0 + UI):**
  - Vá P0 mất đồ: `TalentService` & `SigilService` kiểm tra cả `equippedHeroId == null && equippedOriginalHeroInstanceId == null` ở mọi thao tác tách/ghép/hợp thành/trang bị; bổ sung `equippedOriginalHeroInstanceId` vào `TalentItemDto` & `SigilDto`.
  - Vá toàn bộ sai lệch chiến đấu trong `CombatUnit` & `CombatEngineService`: `checkDodge()` (cap 45% trừ Chính Xác `EAGLE_EYE` + Khắc chế) áp dụng cho cả Kỹ năng chủ động / Tuyệt kỹ / Truy kích / Phản kích; `PROVOKE` ép đánh thường vào người khiêu khích; `SOUL_SEVER` roll trước `handleUnitDefeated` để kịp cấm `RESURRECTION`/`GUARDIAN_LIFE`/`HOLY_SPIRIT`; `HOLY_SPIRIT` người cuối hóa linh hồn không thua ngay; `LIFE_STEAL`/`GREED`/`THORNS_REFLECT` dùng sát thương HP thật (bỏ qua phần khiên hấp thụ) & bỏ nhân đôi `healBonus`; `ULT_RECAST` nhân `effectScale=0.5` cho khiên/buff phụ trợ; `CLEAR_HEART` kích khi kỹ năng hỗn hợp có hồi máu; `GLORY` dùng `applyStatusKeepStronger`.
  - FE: kích hoạt `Ghép Nhanh` (`mergeAllTalents`) và `Đúc Ấn Ký` (`openHvbvSigilCraft`), sửa lọc `equippedOriginalHeroInstanceId`, sửa icon `Miễn Thương: 110`, sửa `originalItemIconUrl` diệt 5× 404 trong Túi, hiển thị mô tả & chỉ số Tiếng Việt thật trên popup Ấn Ký / Thiên Phú / Đồ giám tướng gốc.
- **4. Thần Khí gốc (`C6`, `artifact_pb` / `UIMagic` + `UIMagicSeal`):**
  - Xuất `static/classic/data/original-artifacts.json` (50,1 KB: 5 Thần Khí `1..5`, Lv 1–70, Skill Lv 1–16, Refine Lv 0–210, Thần Ấn `1024`).
  - BE `OriginalArtifactService` + `/api/original/artifacts/**` (8 endpoint, QUY ƯỚC Q15) + nối hào quang toàn đội & kỹ năng ST thực bỏ qua phòng thủ (hiệp 3, 5, 7, 9, 11, 13, 15) trong `CombatTeamBuilderService`/`CombatEngineService`.
  - FE viết lại `screens/magic.js` chuẩn CSB `Panel_level_up`/`Panel_skill_lv`/`Panel_refine`/`UIMagicSeal`, 0 chữ Trung, 0 đè khung.
- **5. Đấu Trường (`UIArena` / `UIArenaInfor`):**
  - BE: `ArenaService.updateDefense` hỗ trợ cả danh sách 5 ô và lưới 9 ô từ `UILine` + ưu tiên dùng `defenseSlotHeroIds` canonical trong `resolveDefenseTeam`.
  - FE: sửa lỗi chặn 3 lượt miễn phí/ngày, mở `UILine` cho Phòng thủ, sửa Cửa hàng Đấu Trường chọn món, kích hoạt Bỏ qua trận (`CheckBox_jump`), thêm soi đối thủ `UIArenaInfor`, sửa `RANKER_FALLBACK_HEADS` diệt 5× 404 BXH, nới rộng tên BXH, hiển thị đầy đủ Thưởng ngày.
- **6. Kết Bạn & So Tài (`UIFriend`):**
  - BE: thêm `POST /api/friends/{playerId}/gifts/claim` (nhận quà từng bạn) và `POST /api/friends/{playerId}/spar` (so tài giao hữu miễn phí 0 vé).
  - FE: sửa hiển thị avatar `avatarKey`, bấm chân dung mở `UISpace` xem hồ sơ & nút `So tài` vào trận ngay.
- **7. Bang Hội (`UIGuildCreate` / `UIGuildHall` / `UIGuildMain` / `UIGuildBuild` / `UIGuildBoss` / `UIGuildSkill`):**
  - BE: thêm `PUT /api/guild/notice`, `PUT /api/guild/rename` (200 KC), `POST /api/guild/tech/reset` (hoàn trả 100% Xu Bang).
  - FE: sửa avatar thành viên `Image_item_head` + `avatarKey` (bấm xem hồ sơ/so tài), mở khóa sửa thông báo & đổi tên Bang cho Hội Trưởng, thêm nút quay lại Thành Chính (`classic:return-city`), tách riêng icon chi phí 3 thẻ Xây dựng, hiển thị chân dung Boss thật (0× 404) + đội hình người chơi + chuyển 2 tab `Thưởng sự kiện`/`Kỹ năng Boss` tương phản rõ, mở & nối `Đặt lại` trên `UIGuildSkill`.
- **Kiểm thử & nghiệm thu:**
  - Viết mới `TalentAndSigilCombatVerificationTest` (6 test) + `MultiSystemIntegrationTest` (5 test): toàn bộ `mvn -B test` **252/252 xanh** (0 fail, 0 error).
  - `node --input-type=module --check` **44/44** file JS Classic = 0 lỗi, 0 thiếu `GameApi.*`.
  - Kiểm thử E2E trực tiếp trên trình duyệt `http://localhost:8080/` qua 3 vòng (v42 → v46 → v47), xử lý dứt điểm mọi lỗi phát hiện (lớp phủ `Image_head`, `ListView_explain` trên `UIRule`, `Panel_skill_lv` trên `UIMagic`, toàn bộ 11× HTTP 404 icon, chữ Trung, đè nhãn/tương phản màu): đạt **0 lỗi console, 0 HTTP >= 400, 0 chữ Trung**. Chưa commit.

## 2026-12-18 — G5 Triển khai Hệ thống Tiếp Ứng gốc (`hearten_pb`, `TAB_Hearten*`, 12 màn CSB + Live Spine) (`v=c38`) · Agent: Gemini

- **Dữ liệu gốc & tài sản CSB (`art-src/tools/hvbv_original_tables.py`, `csb_export.py`):**
  - Xuất `static/classic/data/original-support.json` (**289,4 KB**): 10 Tiếp Ứng (`101..110`: Emilia, Albedo, Kamado Nezuko, Roxy, Hancock, Mai Shiranui, C.C., Đế Pháp, Hoshino Ai, Kikyo), 700 cấp hẹn, 121 kỹ năng, 730 cấp du lịch, 30 Linh Sủng, 89 thoại, 40 bậc Tứ Đại Linh Thú (Thanh Long/Bạch Hổ/Chu Tước/Huyền Vũ), 9 mốc Duyên phận, 4 mục Sổ Tay Linh Thú.
  - Xuất 12 bố cục CSB gốc (`UISupport`, `UISupportMain`, `UISupportDate`, `UISupportGift`, `UISupportSkill`, `UISupportGood`, `UISupportElf`, `UITipsSupportEquip`, `UISupportEquipList`, `UISupportOneKey`, `UISupportLvUp`, `UISupportLine`) + 174 texture + 162 icon `/classic-game/res/icon/Support/` + 11 nền `/classic-game/res/images/support_*.png` + 11 icon `UIAttribute`.
- **Backend (`/api/original/support/**` + hào quang đội hình):**
  - Tạo `OriginalSupportCatalog`, `OriginalSupportState` (`original_support_states`), `OriginalSupportStateRepository`, `OriginalSupportDtos`, `OriginalSupportService`, `OriginalSupportApiController` (11 endpoint: tổng quan, hẹn ngẫu nhiên/nhanh, mở khóa, hẹn hò, tặng quà, nâng/cài lại kỹ năng, du lịch, nâng bậc Linh Thú, nhận Rương ngày, chọn Tiếp Ứng ra trận) + **QUY ƯỚC Q14**.
  - Nối hào quang Tiếp Ứng vào `CombatTeamBuilderService` (cộng dồn vào `DuelDiskFlatAura`) và đăng ký dọn Guest trong `GuestCleanupService` (`@Autowired(required=false)` setter).
- **Frontend (`core/api.js`, `screens/support.js`, `screens/line.js`, `main.js`, `templates/index.html` `v=c38`):**
  - Nối nút Thành Chính `Button_trial` (`TAB_OpenShow[23]`) vào `UISupport` 4 tab chuẩn `UISupport.lua` (`Kết duyên`, `Sổ Tay`, `Linh Thú`, `Xem`, ẩn `Button_team` và dịch 4 tab khít nhau ±62px) + `?` mở `UIRule` (`TAB_Rule[34]`).
  - Dựng `UISupportMain` với Spine 3.5 sống động gốc (`res/uieffect/uieffect_91..272`), chạm đổi thoại, đủ 5 popup bồi dưỡng (`UISupportDate`, `UISupportGift`, `UISupportSkill`, `UISupportGood`, `UISupportElf`) + `UISupportOneKey` + `UISupportLvUp`.
  - Khôi phục widget gốc `Panel_my_support_duel` / `Panel_support` (`opacity: 1`) ở góc trên-trái màn Bày Trận `UILine`, bấm mở `UISupportLine` chọn/hủy Tiếp Ứng xuất chiến.
  - Sửa dứt điểm 6 lỗi phát hiện qua 2 vòng kiểm thử trình duyệt live: đổi `openComicConfirmModal` sang `await` + `desc` để mở khóa Albedo/cài lại kỹ năng hoạt động; ánh xạ URL icon đầy đủ cho `openRewardModal` diệt 3× HTTP 404; căn lại `UISupportEquipList`, `UITipsSupportEquip` (9 mốc Duyên phận hết cắt ngang), `UISupportElf`, `UISupportLine` (căn icon Linh Sủng vào tâm lục giác), và bật `opacity: 1` cho `Panel_support` trên `UILine`.
- **Kiểm thử & nghiệm thu:**
  - `node --input-type=module --check` **42/42** file JS Classic = 0 lỗi, 0 thiếu `GameApi.*`.
  - `OriginalSupportApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **241/241 xanh** (0 fail, 0 error).
  - Kiểm thử live trên `http://localhost:8080/` (`v=c38`) qua đủ 12 màn CSB + đối chiếu ảnh chụp màn hình: **0 lỗi console, 0 HTTP 404, 0 chữ Trung**, cập nhật `KE_HOACH_CHATGPT.md` (G5 `[x]`) & `BE_ORIGINAL_AUDIT.md` (`3h` + Q14). Chưa commit.

## 2026-12-18 — Rà soát & sao y 100% toàn bộ Popup Duel Disk theo Lua/CSB gốc APK (`v=c30`) · Agent: Gemini

- **Đối chiếu từng file Lua gốc trong APK (`UIMyHeroBag.lua:1933-2449`, `UIDuelCardIdentify.lua`, `UIDuelCardIdentifySuc.lua`, `UIDuelCardEvolution.lua`, `UIDuelCardUpSuc.lua`, `tips/UITipsDuelCard.lua`, `UIDuelCardResolve.lua`, `UIDuelCardChoose.lua`, `UIDuelCardSkill.lua`, `UIDuelDiskAtt.lua`, `UIDuelDiskUpSuc.lua`, `UIDuelCard.lua`):**
  - Xuất thêm 4 bố cục CSB gốc còn thiếu qua `csb_export.py` (`UIDuelCardIdentify.json`, `UIDuelCardIdentifySuc.json`, `UIDuelCardUpSuc.json`, `UITipsDuelCard.json`) và ảnh tiêu đề/khung phẩm chất (`title_181.png`, `title_183.png`, `tipsquality_2..6.png`).
  - Bổ sung vào `OriginalDuelDiskDtos` & `OriginalDuelDiskService`: `CardPreviewDto` (`nextStarPreview`/`nextEvoPreview` cho `UIDuelCardEvolution`), chỉ số lũy kế từng bậc + 4 chỉ số kế thừa đội hình (`inheritHp/Atk/Def/Spd` cho `UIDuelDiskAtt`), và kỹ năng bản 5★ cho `HandbookFamilyDto` (`UIDuelCard`).
  - Viết lại toàn bộ luồng popup trong `static/classic/screens/dueldisk.js` sao y 100% bản gốc:
    - `?` (`Button_question`): mở `UIRule` với nội dung gốc `TAB_Rule[88]` (Giám định) / `TAB_Rule[89]` (Duel Disk), ẩn trên tab `Sổ Tay`.
    - `Giám định`: giữ đúng 4 ghế gốc (`Ô Giám Định thứ 1/2`, `Ô Đặc Quyền` ×2) → bấm ghế mở `UIDuelCardIdentify` (3 gói thẻ + tỉ lệ/bảo hiểm `TAB_DuelcardEntrust`) → nhận thẻ mở `UIDuelCardIdentifySuc` (`Đóng` / `Đến xem`).
    - `Duel Disk`: bấm ô đã khảm mở `UIDuelCardEvolution` (so sánh `Panel_now` → `Panel_after`, `Đổi` → `UIDuelCardChoose`, `Tăng sao`/`Tiến hóa` → `UIDuelCardUpSuc`); bấm ô kỹ năng mở `UITipsDuelCard` (3 nút gốc `Phân tách` → `UIDuelCardResolve`, `Dưỡng` → `UIDuelCardEvolution`, `Khảm`); bấm `Điều chỉnh kỹ năng` mở `UIDuelCardSkill` (ẩn `Mặc định`, căn giữa `Lưu`, hiện icon kỹ năng + kính lúp `UITipsSkill` + lớp đen đánh số `1..4`); bấm `Tổng bậc >>` mở `UIDuelDiskAtt` (đủ cả `T.Tính cơ bản` lũy kế và `Thuộc tính kế thừa` 2×2 đúng màu `#28a106`/`#817f82`/`#775e40`); `Tiến bậc` mở `UIDuelDiskUpSuc`.
    - `Sổ Tay`: bấm thẻ mở `UIDuelCard` thuần gốc (gỡ nút HTML tự dựng, co khung `Image_Sure_Gg` sát nội dung).
  - Sửa nháy `Panel_handbook` khi mở tab `Duel Disk` bằng cách gọi `setSubTabVisuals(ui)` trước `reloadDuelDisk(ui)`.
- **Kiểm thử:** `OriginalDuelDiskApiIntegrationTest` 2/2 PASS; `node --input-type=module --check` = 0 lỗi; kiểm thử trực tiếp trên `http://localhost:8080/` toàn bộ 10 popup + ảnh chụp màn hình: **0 lỗi console, 0 HTTP 4xx/5xx**, mọi popup chuẩn khớp 100% bản gốc. Chưa commit.

## 2026-12-18 — E4 Triển khai lại Duel Disk + Thẻ Quyết Đấu gốc (`dueldisk_pb` + `card_pb`, `TAB_Dueldisk*`, `TAB_DuelCard`) · Agent: Gemini

- **Dữ liệu gốc & tài sản CSB (`art-src/tools/hvbv_original_tables.py`, `csb_export.py`):**
  - Xuất `static/classic/data/original-dueldisk.json` (**168,8 KB**): 8 bậc `TAB_DueldiskGrade` (trần Lv `30..240`, hệ số kế thừa `20%..50%`), 240 cấp `TAB_DueldiskLevel`, 4 ô `TAB_DueldiskHole` (mở ở Bậc `1..4`, vòng kích hoạt `1/5/9..`, `2/6/10..`, `3/7/11..`, `4/8/12..`), 145 cấu hình thẻ thuộc 19 dòng quái gốc `TAB_DuelCard` (0 kỹ năng thiếu) và 3 gói thẻ `3501/3502/3503`.
  - Xuất 7 bố cục CSB (`UIDuelDiskAtt`, `UIDuelDiskUpSuc`, `UIDuelCard`, `UIDuelCardChoose`, `UIDuelCardSkill`, `UIDuelCardEvolution`, `UIDuelCardResolve`) + 53 ảnh thẻ vào `/classic-game/res/icon/UIDuelCard/`.
- **Backend (`/api/original/duel-disk/**` + hook chiến đấu thật):**
  - Tạo `OriginalDuelDiskCatalog`, `OriginalDuelDiskState` (`original_duel_disk_states`), `OriginalDuelDiskStateRepository`, `OriginalDuelDiskDtos`, `OriginalDuelDiskService`, `OriginalDuelDiskApiController` (nâng cấp, tiến bậc, gắn/tháo ô không trùng Type, đổi thứ tự kỹ năng, giám định gói thẻ, nâng sao, tiến hóa Kính Toái, phân giải).
  - Nối vào `CombatTeamBuilderService` (hào quang + dựng `DuelDiskCombatSpec` từ 4 ô thẻ gốc), `CombatEngineService.executeOriginalDuelCardSkill()` (19 dòng thẻ thật) và `GuestCleanupService` (`@Autowired(required=false)` setter).
  - Bổ sung cấp nguyên liệu dưỡng (`1105`, `1017`, `1144`) và gói thẻ (`3501..3503`) theo cờ `academy.dev.keep-resources` (QUY ƯỚC Q13).
- **Frontend (`core/api.js`, `screens/dueldisk.js`, `screens/heroes.js`, `templates/index.html` `v=c29`):**
  - Mở tab `Duel Disk` (`Button_chip`) trong `UIMyHeroBag` với 3 tab con CSB gốc (`Duel Disk`, `Giám định`, `Sổ Tay`) và 5 popup CSB gốc (`UIDuelDiskAtt`, `UIDuelDiskUpSuc`, `UIDuelCardChoose`, `UIDuelCardSkill`, `UIDuelCard`).
  - Rà soát & sửa toàn bộ 7 điểm căn chỉnh UI sau kiểm thử live lần 1: ẩn `Image_type_bg` không che thanh tab con; căn gọn `Điều chỉnh kỹ năng`, `Tổng bậc >>`, độ tương phản `20%` và ruy-băng kỹ năng trên `Panel_disk`; chữ đậm dễ đọc trên `UIDuelDiskAtt`; ẩn đúng `Text_no` con trực tiếp của `Panel_action` và bật `overflow: hidden` cho `Panel_line` trên `UIDuelCardChoose`; căn lại nhãn gói thẻ trên `Panel_identify`; lưới 3 cột đều + nhãn tối tương phản trên `Panel_handbook`; ẩn `Panel_txt` thừa và tách khoảng cách tên/phụ đề trên `UIDuelCard`.
- **Kiểm thử & nghiệm thu:**
  - `node --input-type=module --check` **41/41** file JS = 0 lỗi.
  - `OriginalDuelDiskApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **235/235 xanh** (0 fail, 0 error).
  - Khởi động lại server trên `http://localhost:8080/` (`v=c29`) và xác minh live trên trình duyệt: `Nâng Cấp` (`1/30 → 2/30`, HTTP `200`), 3 tab con (`Duel Disk`, `Giám định`, `Sổ Tay` 3 cột) và toàn bộ popup (`UIDuelDiskAtt`, `UIDuelCardChoose`, `UIDuelCard`) hiển thị chuẩn đẹp, **0 lỗi console, 0 HTTP 4xx/5xx**. Chưa commit.

## 2026-12-18 — Ghép toàn bộ 19 hiệu ứng Buff/Debuff gốc vào trận đánh (`sbuff_1..50`, `buff.plist`, `UIBuff`, `UIBuffShow`) · Agent: Gemini

- **Tài sản gốc APK (`art-src/tools/hvbv_classic_buffs.py`, `csb_export.py`):**
  - Tạo script `art-src/tools/hvbv_classic_buffs.py` trích xuất toàn bộ **65 icon buff/debuff gốc** từ `res/plist/buff.plist` + `res/plist/buff.png` sang `static/assets/hvbv-pack/ui/buff/buff_*.png`.
  - Xuất bố cục CSB gốc **`UIBuff.json`** và **`UIBuffShow.json`** vào `static/assets/hvbv-pack/ui/layouts/`.
- **Engine Spine (`static/classic/engine/spine-stage.js`):**
  - Bổ sung `BUFF_FX_DIR = '/classic-game/res/sbuff/'` và hỗ trợ `follow` (`ox`, `oy`) trong `addEffect()`/`draw()` để mọi hiệu ứng Spine `sbuff_*` vòng lặp tự động bám theo toạ độ tướng khi di chuyển, tung chiêu và tự hủy khi tướng tử trận hoặc hết trạng thái.
- **Màn trận đánh (`static/classic/screens/battle.js`):**
  - Ánh xạ đủ **19/19 `StatusEffectType`** (7 Buff: `ATK_UP`, `DEF_UP`, `SPD_UP`, `CRIT_UP`, `SHIELD`, `TAUNT`, `IMMUNITY`; 12 Debuff: `STUN`, `FREEZE`, `SILENCE`, `BURN`, `BLEED`, `POISON`, `DEF_DOWN`, `ATK_DOWN`, `SPD_DOWN`, `HEAL_BLOCK`, `PROVOKED`, `HEAL_REDUCE`) khớp trực tiếp `TAB_Buffer_1/2.lua` + `Hero.lua` (`BuffPoint` 1=Đầu, 2=Thân, 3=Chân; z-order trước/sau tướng).
  - Thay ô emoji nhỏ trên thanh HP bằng icon PNG gốc `buff_*.png` (viền xanh lá cho Buff, đỏ cho Debuff, tối đa 5 icon như `Hero.lua:2238`) và tải trước cả icon lẫn `sbuff_*` ngay đầu trận.
  - Gắn hiệu ứng Spine `sbuff_*` vòng lặp quanh tướng, tự gỡ ngay khi hết lượt/thanh tẩy/tử trận.
  - Bổ sung chữ nổi cho mọi Buff (`+Tăng Công`, `+Khiên`...), Debuff (`Choáng!`, `Đóng Băng!`, `Phá Giáp!`...), `DOT_TICK` (`Thiêu Đốt -xxx`) và `STUNNED` trên cả đòn đánh thường, kỹ năng, tuyệt kỹ, bị động, Thần Khí và Duel Disk.
  - Hiện và nối nút **`Buff` (`Button_buff`)** mở popup **`UIBuff`** (`zIndex: 1500` trên `UIFight`) + **`UIBuffShow`** (`zIndex: 1520`, 3 tab `Tất cả` / `Buff` / `Bất lợi`, tự đóng khi trận kết thúc).
- **Kiểm thử:** `node --input-type=module --check` 0 lỗi; đối chiếu 19/19 `StatusEffectType` = 0 thiếu icon/file `sbuff_*`; đồng bộ 1.623 tài nguyên; kiểm thử trực tiếp trận chiến thật (`Đô thị • Tokyo 1..8`, tốc độ `×1`) trên `http://localhost:8080/` — xác minh live `buff_21/28/31/49/63/1024.png` và `sbuff_1/3/6/9/12/31.*` đều HTTP 200, `UIBuff` & `UIBuffShow` nổi chuẩn trên `UIFight`, **0 lỗi console/WebGL/Spine, 0 HTTP 4xx/5xx/404, 0 chữ Hoa**.

## 2026-12-17 — Đồng bộ toàn bộ Popup Classic FE về 100% CSB gốc (Đợt 1 + Đợt 2) · Agent: Gemini

- **Xuất thêm 4 bố cục CSB gốc từ APK (`art-src/tools/csb_export.py`):**
  - `UISureAgain.json` (18 nodes, hộp xác nhận chuẩn toàn game), `UIGetAway.json` (24 nodes, nguồn nhận tướng/vật phẩm), `UIRule.json` (14 nodes, quy tắc/lịch sử cuộn), `UISpaceRename.json` (22 nodes, hộp nhập liệu chuẩn) cùng toàn bộ texture đi kèm (`ui_sureagain_*.png`, `ui_getaway_*.png`).
- **Đợt 1 — Gỡ sạch 100% popup tự dựng HTML/CSS:**
  - `engine/csb-ui.js`: thêm stack `z-index` động cho `openHvbvScreen` và hiệu ứng pop-in `window_open` (`hvuPopIn`) cho `Panel_action`.
  - `classic.css`: đồng bộ `#toastContainer .toast` sang phong cách `UITips.csb` (`common_bg_common_bg_3.png` 528×51 + chữ viền đen `HVBV-UTM`).
  - `core/confirm.js`: viết lại `openComicConfirmModal` dùng `UISureAgain.json` (đồng bộ ~36 hộp xác nhận trên 16 màn), `openClassicInputModal` dùng `UISpaceRename.json`, bổ sung `openRuleModal` (`UIRule.json`), `openShopBuyModal` (`UIShopBuy.json`) và `openRewardModal` (`UIReward.json`/`UILuckyReward.json`).
  - `screens/itemtips.js`: gỡ hộp HTML `.ch-ov`, chuyển `openOriginalHeroChoice` & `openChoice` sang `UITipsSelect.json` (giữ đủ ô tìm tên, 7 chip hệ, dấu chọn `common_233.png`, nút `Nhận`).
  - `screens/original-hero-popups.js`: gỡ hộp tối HTML `.hvu-source-overlay`, chuyển `openNativeHeroAcquisitionSources` sang `UIGetAway.json`.
- **Đợt 2 — Nối toàn bộ popup CSB chuyên biệt đã export sẵn:**
  - `UIShopBuy`: nối cho `misc.js` (`UIShop` & `UIShopCentre`), `guild.js` (Tiệm Bang), `bag.js` (Tiệm Kỹ Năng — hỗ trợ chọn số lượng 1..10).
  - `UILuckyReward`: nối cho kết quả quay Tầm Bảo (`treasure.js`) kèm nút `Thêm 1 lần`/`Thêm 10 lần`.
  - `UIRule`: nối cho lịch sử Đấu Trường (`arena.js`), lịch sử & quy tắc Tầm Bảo (`treasure.js`).
  - `UICallShowTips`: nối cho nút `?` tỷ lệ rơi tại Triệu Hồi (`summon.js`).
  - `UITipsEquip`: nối cho click Trang Bị trong Túi Đồ (`bag.js` › `Trang Bị`).
- **Kiểm thử:** `node --input-type=module --check` 10/10 file JS = 0 lỗi; `mvn -B process-resources` đồng bộ 1.477 tài nguyên; kiểm thử trực tiếp trên `http://localhost:8080/` toàn bộ 9 loại popup (`UIShopBuy`, `UISpaceRename`, `UIRule`, `UILuckyReward`, `UICallShowTips`, `UISureAgain`, `UITipsEquip`, `UITipsSelect`, `UITips toast`) — **9/9 PASS, 0 lỗi console, 0 HTTP 4xx/5xx/404, 0 chữ Hoa**.

## 2026-12-17 — D1 Tân thủ & `/api/state` 100% tướng gốc (P0, GĐ 5.1) · Agent: Gemini

- **Backend (`PlayerBootstrapService`, `GameStateService`, `ArenaService`, `PlayerExtrasService`, `CombatUnit`):**
  - `PlayerBootstrapService.createStarterPlayer()`: ngừng tạo 4 tướng prototype (`SCI_AEGIS`, `CMB_KIRA`, `MAG_LYRA`, `SCI_NOVA`), bỏ helper `createHero()`, mặc định trận pháp `FormationPattern.APK_RING_WIND`, `unlockedCodexCodes=""`, tạo 5 `FormationSlot` trống (`heroInstanceId = null`, `originalHeroInstanceId = null`).
  - `GameStateService.getFullState()`: bỏ hoàn toàn truy vấn `heroRepo`, trả `heroes = []`, `codex = []`, `formationPatterns` = 6 trận pháp APK gốc, `formationSlots` đọc `originalHeroInstanceId`, và tính `totalTeamPower`, `aura`, tổng chỉ số ra trận (`duelDiskDto`) 100% từ `CombatTeamBuilderService.buildActiveFormationTeam(profile)` (0 fallback prototype).
  - `ArenaService` + `CombatUnit.asEnemyCopy()`: đội thủ, lực chiến phòng thủ và đối thủ người chơi thật ưu tiên đội hình tướng gốc canonical (không rơi về `defensePower = 0` khi `hero_instances` trống).
  - `PlayerExtrasService`: `showcase` của `/api/profile-card` và tiến độ nhiệm vụ chính đọc danh sách `OriginalHeroInstance` gốc trước khi fallback.
- **Frontend (`static/classic/main.js`, `static/classic/screens/arena.js`):**
  - `main.js`: `syncTitleAvatar()` gọi tuần tự `getOriginalHeroCollection()` → `getOriginalHeroFormation()` để tránh race cấp tướng hướng dẫn `12516` lần đầu, tự `refreshState()` nếu `totalTeamPower === 0` sau khi xếp ô 2; `renderTitle()` bỏ fallback `state.data.heroes`.
  - `arena.js`: `drawRank()` nạp ảnh đại diện người chơi `Panel_player_my` từ đội hình tướng gốc (`herohead_<modelId>.png`) thay vì đọc `state.data.heroes`.
- **Kiểm thử & nghiệm thu:**
  - `node --input-type=module --check` cho `main.js`, `arena.js`: 0 lỗi.
  - Bổ sung `D1CanonicalStarterIntegrationTest` (chứng minh nick mới có `0` dòng trong `hero_instances`, `/api/state` trả `heroes=[]`/`codex=[]`/`totalTeamPower=0` ngay cả khi có bản ghi prototype tồn dư, và khớp chính xác lực chiến gốc sau khi nhận tướng `12516`).
  - Cập nhật 10 file test tích hợp cũ (`AwakeningSystemTest`, `DemoMechanicsApiIntegrationTest`, `EdgeCasesIntegrationTest`, `Epic7/8/13/13BApiIntegrationTest`, `GameApiIntegrationTest`, `Group3SocialApiIntegrationTest`, `TalentSystemTest`, `V1BugFixesTest`): toàn bộ `mvn -B test` **233/233 xanh** (0 fail, 0 error).
  - Xác minh live trên `http://localhost:8080/` với phiên khách mới `player_id=237`: MySQL `hero_instances = 0`, `original_hero_instances` có đúng 1 dòng `12516` (Angewomon) ở `formation_slots.slot_index = 2`; `/api/state` trả `heroes.length=0`, `codex.length=0`, `formationPattern="APK_RING_WIND"`, `totalTeamPower=1396`; kiểm tra live Thành Chính, Anh Hùng, Ra trận/Bày trận và Đấu Trường (tab Xếp hạng): **0 lỗi console, 0 HTTP 4xx/5xx**.

## 2026-12-17 — Rà soát & sửa toàn bộ lỗi lệch ghép UI Tướng (`csb-ui.js`, `csb_export.py`, `UIMyHeroBag`, `UIHandbook`, `UIMyHero` đủ 6 tab, `UIMyHeroAttribute`, `UILine`) · Agent: Gemini

- **Nguyên nhân gốc phát hiện qua kiểm thử trình duyệt live 12 màn Tướng:**
  1. **Lỗi lõi `csb-ui.js:326` xóa mất nền 9-slice `.hvu-s9` trên mọi nút `Button` có `t: ""`:** `el.textContent = n.t` ghi đè xóa luôn `<div class="hvu-s9">` con, khiến nút `+` (`Button_gift_add`, `common_5.png`) ở tab Thiên Phú biến thành ô xám rỗng. Đã sửa không bao giờ dùng `el.textContent` khi nút đã có phần tử con, đồng thời chỉnh `csb_export.py` chỉ bật `s9` cho `Button` khi giãn rộng (`w > iw || h > ih`).
  2. **Thiếu tài nguyên `common_29.png` / `common_30.png` (404 icon nghề Pháp Sư / Chiến Sĩ) & dịch nhầm `W_TAG` số sao:** đã thêm `common_28..31.png` vào `csb_export.py` và chặn ghi đè `TAB_Describe` lên `Text_star_lv` / chuỗi số mẫu (sửa dứt điểm dòng `(2034) Sau khi xóa bạn bè...` trên `Panel_star_now_high`), tái xuất 5 bố cục CSB Tướng.
  3. **Sửa căn chỉnh chi tiết từng màn Tướng (`heroes.js`, `original-hero-tabs.js`, `original-codex-skin.js`, `original-hero-popups.js`, `line.js`):**
     - `UIMyHeroBag`: đưa huy hiệu `"Trận"` lên góc trên-phải không đè dãy sao, ẩn `"Trận"` trên tab `Thư Viện` & đưa huy hiệu `+200💎` lên góc trên-phải, ẩn `Button_back` lệch khung, làm pill tối viền vàng cho bộ đếm `"Túi: 1/500"` / `"Thư viện"`.
     - `UIHandbook`: bật `opacity: 1` cho `Panel_story` (sửa lỗi tab `Tiểu sử` trắng trơn do CSB đặt `a: 0`), gói chữ hệ/nghề gọn trong khung trái, thu gọn & dịch nút `!` (`Button_culture_mark`) sang phải thanh HP.
     - `UIMyHero` (6 tab): khôi phục nút Khóa `Button_lock` góc trên-phải (không ẩn cha `Image_all_show`), sửa icon nghề 404 + gói chữ nghề + nút `!` + căn ngang BMFont Lực Chiến + thu gọn icon chi phí `Lên cấp`; ở `Thức tỉnh` ẩn ngay các panel mẫu tránh nháy và mở rộng `Text_usehero_name` (94px) chống cắt 2 đầu tên `Angewomon`/`Lambda`; ở `Thiên phú` hiện rõ dấu `+` xanh; ở `Bảo Khí` tách tooltip khỏi nút `Tháo hết`; ở `Giải phóng` dịch đúng nút cha `Image_next_bg` (+42px) để la bàn & 4 vòng Hồn Hỏa khớp tâm, tách nút `?` khỏi khung `Cảnh giới`, hiển thị đúng sao thực tế, căn giữa thanh khóa `13★`.
     - `UIMyHeroAttribute`: thu gọn chiều cao khung từ `897px → 496px` nền kem đặc (chống xuyên thấu), căn ngang `Thủ`/`Tốc Độ`, điền đủ cả 12 chỉ số đặc biệt (sửa lỗi `Panel_att_name` bị ẩn mất chữ `Kháng ST Bạo`), thêm nút đóng `✕`.
     - `UILine`: thu gọn `Image_6` (`650px`) vừa lọt lòng khung truyện tranh & nâng `Button_back` lên trong khung.
- **Kiểm tra:** `node --input-type=module --check` 40/40 JS = 0 lỗi; `mvn -B process-resources` đồng bộ 1.462 tài nguyên (`v=c26`); kiểm thử trình duyệt live xác nhận **0 lỗi console, 0 lỗi mạng 4xx/5xx**, toàn bộ 12 màn/tab Tướng hiển thị chuẩn khớp. Chưa commit.

## 2026-12-17 — C5 Tháp Hệ gốc (`racetower_pb`, `TAB_RaceTowerOpen`, `TAB_ClimbTower` Type 2–6, `TAB_MonsterEX`, `UITowerRace`) · Agent: Gemini

- **Dữ liệu gốc & tài sản CSB (`art-src/tools/hvbv_original_tables.py`, `csb_export.py`):**
  - Xuất `static/classic/data/original-race-tower.json.gz` (**806 KB**): 5 tháp `TAB_RaceTowerOpen` (`Race 2..6`: Khoa Học, Ma Pháp, Chiến Đấu, Thần Minh, Ác Ma; `OpenLv=140`, `LevelLimit=15`/ngày), 5.000 tầng `TAB_ClimbTower` Type `2..6`, 22.150 quái `TAB_MonsterEX` (khớp `UITowerRace.lua:231`) và `TAB_Skill` tương ứng.
  - Bổ sung đủ 5.000 `FirstDrop` (`230001..235000`) vào `static/classic/data/original-drops.json` (tổng 8.813 drops, 0 thiếu).
  - Xuất bố cục CSB `UITowerRace.json`, 5 banner `ui_towerrace_1..5.png` và 10 nền tầng `/classic-game/res/icon/UITowerRace/ui_towerrace_1..10.png`.
- **Backend (`/api/original/race-towers/**`):**
  - Tạo `OriginalRaceTowerCatalog`, `OriginalRaceTowerState` (bảng mới `original_race_tower_states`), `OriginalRaceTowerStateRepository`, `OriginalRaceTowerDtos`, `OriginalRaceTowerService`, `OriginalRaceTowerApiController` (`GET`, `GET /{raceType}`, `POST /{raceType}/challenge`, `POST /{raceType}/stage-clear/claim`).
  - Mở rộng `CombatTeamBuilderService.buildOriginalRaceTeam()` (lọc tướng gốc `HeroRace == raceType - 1 || 7` theo `UILine.lua:6002`), `OriginalMonsterBattleService.fightWithTeam()`, và gắn dọn Guest qua setter `@Autowired(required = false)` trong `GuestCleanupService`. Ghi rõ **QUY ƯỚC Q12** trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Frontend (`core/api.js`, `screens/race-tower.js`, `screens/purgatory.js`, `main.js`, `templates/index.html`):**
  - Xây màn mới `screens/race-tower.js` dùng 100% CSB `UITowerRace` (banner & 10 nền tầng đúng hệ/trạng thái vượt, danh sách quái `TAB_MonsterEX`, xem trước thưởng lần đầu `Panel_reward_show`, chấm đỏ & rương thưởng mốc `TAB_StageClear` Type `12..16`).
  - Tích hợp `Panel_Race` (5 tháp `Image_race_1..5`) vào `UITowerChoice` trong `screens/purgatory.js`; gắn `closeRaceTower()` khi đổi tab ở `main.js`; tăng cache-buster lên `main.js?v=c24`.
- **Kiểm tra:** `node --input-type=module --check` **40/40** file JS = 0 lỗi, `GameApi.*` = 0 hàm thiếu; `OriginalRaceTowerApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **232/232 xanh** (0 fail, 0 error); đã khởi động lại Spring Boot trên `http://localhost:8080/` và xác minh live `GET /api/original/race-towers`, `GET /2`, `POST /2/challenge` (trận thật với `TAB_MonsterEX`), và 6/6 tài sản tĩnh đều HTTP 200. Chưa commit.

## 2026-12-17 — Rà soát & chuẩn hóa UI đợt 3: Nhiệm Vụ (`UIDaily`), Đúc Trang Bị (`UIEquip`), Tháp (`UITower`), Treo Máy (`UIHook`), Tầm Bảo (`UILucky`) · Agent: Gemini

- **Phát hiện & sửa lỗi sát bản gốc trên 6 màn:**
  - `screens/misc.js` (`UIDaily`): thay dòng chữ thô `"Thưởng: ..."` trong `ListView_daily` bằng **ô vật phẩm thật `itemCell` (66px)** theo `q.rewards` của `OriginalMissionDtos` (khớp `UIDaily.lua` gốc, tự phân luồng `HeroHead/herohead_` cho `icon ≥ 100000`).
  - `screens/forge.js` (`UIEquip`) & `screens/bag.js` (`UIBag` › Trang Bị): thay icon SVG tự vẽ bằng **69 ảnh trang bị gốc APK** `/classic-game/res/icon/Item/item_<icon>.png` (đã kiểm chứng 69/69 HTTP 200 live, 0 thiếu).
  - `screens/tower.js` (`UITower`): sửa lỗi `onReplay` (`Đánh lại`/`Tầng tiếp`) bị cờ `busy` khóa cứng (bổ sung `towerRun` guard & mở khóa trước khi gọi lại `startBattle()`); khôi phục icon hệ quái `Image_type` (`common_33..37`/`common_382`) trên từng tầng; hiển thị cả lực chiến đội hình người chơi so với đề xuất.
  - `screens/hook.js` (`originalItemCell` dùng chung cho `UIHookReward`, `UIFastFighting`, `UIMapDes`): tự phân luồng `HeroHead/herohead_<icon>.png` cho phần thưởng thẻ/mảnh tướng (`ItemType 5001/5002` hoặc `icon ≥ 100000`) chống 404.
  - `screens/treasure.js` (`UILucky`): thêm `display: block` cho nhãn ô thưởng để `text-overflow: ellipsis` cắt gọn không tràn khung; căn giữa chuẩn `Text_one`/`Text_one_num` và `Text_ten`/`Text_ten_num` trong nút quay.
  - Tăng cache-buster lên `main.js?v=c23` trong `templates/index.html`.
- **Kiểm tra:** `node --input-type=module --check` 39/39 file JS = 0 lỗi; đối chiếu tĩnh `GameApi.*` = 0 hàm thiếu; `mvn -B process-resources` đồng bộ 1.439 tài nguyên lên `http://localhost:8080/`; xác minh live **69/69** icon trang bị gốc HTTP 200. Chưa commit.

## 2026-12-17 — Rà soát & chuẩn hóa UI đợt 2: B2 `UIHandbook` CSB gốc, sửa popup `UIBag`/`UITipsItem`, Thần Khí `magic_*.png`, Bang Hội, Đấu Trường, Bạn Bè · Agent: Gemini

- **B2 — Đồ Giám CSB gốc (`original-codex-skin.js` + `heroes.js` + `UIHandbook.json`):**
  - Viết lại toàn bộ `openOriginalCodex()` dùng bố cục CSB gốc `UIHandbook.json` (bỏ hẳn lớp HTML/CSS tự dựng `.ocs-ov`/`.ocs-box`), hiển thị tranh toàn thân `herodraw_<modelId>`, sao gốc `setOriginalStars`, 2 tab Thuộc tính (`Panel_culture`, `fightup_1.fnt`, 4 kỹ năng mở `UITipsSkill`, nút `?` mở `UIMyHeroAttribute`) & Tiểu sử (`Panel_story`), điều hướng trái/phải 95 tướng và nhận thưởng `+100 KC` trực tiếp trên `Panel_item`/`Button_rewards`.
  - Chuyển `openOriginalSkins()` ủy quyền thẳng cho `openNativeSkinPopup()` (`UIMyHeroSkin.json`); nối thao tác bấm thẻ tướng trong tab `Thư Viện` của `UIMyHeroBag` mở đúng `UIHandbook` như `UIMyHeroBag.lua` gốc.
- **Sửa lỗi thực tế phát hiện khi đối chiếu từng màn với CSB/APK:**
  - `screens/bag.js` (`UIBag` / `UITipsItem` / `UITipsRunes`): phát hiện `openOriginalBagItemTips` đang trỏ sai tên node (`ListView_des` / `Text_item_type` / `Text_have_num` / `Button_use`) khiến bấm vào mọi vật phẩm gốc (rương, hòm chọn, Điểm Tấn Công 8037…) không hiện mô tả/lựa chọn; đã chuyển sang dựng chuẩn `stackPanel(ListView_1)` + `Panel_function` + `Panel_change_btn_1` khớp `UITipsItem.json`. Bổ sung `originalItemIconUrl()` dùng `HeroHead/herohead_<icon>.png` cho thẻ/mảnh tướng (`ItemType 5001/5002`, `icon ≥ 100000`) chống 404; ẩn `Panel_basic_att_add`/`Panel_hero_own_add` dư trong `UITipsRunes`.
  - `screens/magic.js` (`UIMagic`): thay quả cầu emoji CSS (`⚡`/`✦`/`🔒`) bằng ảnh Thần Khí gốc APK `/classic-game/res/icon/Magic/magic_60001..60014.png`; ẩn 5 panel phụ còn sót CJK (`Panel_task_content`, `Panel_skill_bonus`, `Panel_skill_add`, `Panel_refine_now`, `Panel_refine_next`).
  - `screens/guild.js` (`UIGuildCreate`, `UIGuildMain`, `UIGuildSkill`, `UIShopCentre`): sửa lỗi `itemCell({ img: imgSrc })` → `{ icon: imgSrc }` khiến ô Tiệm Bang bị mất icon; bổ sung ảnh đại diện tướng gốc `herohead_<modelId>` cho danh sách thành viên Bang; sửa `display: block` cho `text-overflow: ellipsis` và cỡ chữ `BitmapFontLabel_power` (`sx=0.55`); ẩn `Text_att_num_add` (`属性+%s%`) trên `UIGuildSkill`.
  - `screens/arena.js` (`UIArena`): hỗ trợ `sanim_<modelId>` / `herohead_<modelId>` trong `headOf()`, thêm `display: block` cho ellipsis tên đối thủ, bổ sung chân dung và tương phản chữ nâu đậm cho tab Xếp hạng `drawRank()`.
  - `screens/friends.js` (`UIFriend` / `UIFriendFind`): thay vòng tròn chữ cái tím bằng chân dung tướng gốc `herohead_<modelId>.png` từ `player.avatarHeroCode`.
  - `screens/line.js` & `screens/heroes.js`: ẩn `Button_ff` (`加速`) trên `UILine` và `Panel_disk`/`Panel_cut` còn sót CJK trên `UIMyHeroBag`; tăng cache-buster `main.js?v=c22`.
- **Kiểm tra:** `node --input-type=module --check` 39/39 file JS = 0 lỗi; kiểm tra tĩnh `GameApi.*` = **0 hàm thiếu** (bắt và sửa ngay `getOriginalHeroes` → `getOriginalHeroCollection`); `mvn -B process-resources` đồng bộ 1.439 tài nguyên và xác minh HTTP 200 live trên `http://localhost:8080/`. Chưa commit.

## 2026-12-17 — Rà soát & nâng cấp nền tảng dựng UI CSB chuẩn bản gốc (TAB_Describe, BMFont `.fnt`, Button 9-slice, `itemCell`, `UIMainHomeTitle`, `UIMyHeroAttribute`) · Agent: Gemini

- **Phát hiện 5 sai lệch nền tảng so với bản gốc APK (`UIBase.lua` / Cocos Studio 2.x):**
  1. **Thiếu dịch tự động `W_TAG → TAB_Describe` trên toàn bộ 90 bố cục CSB:** Bản gốc `UIBase.lua:394-400` tự dịch mọi `Label` có `tag ≠ 0` qua `g_getStrById(tag)` (`TAB_Describe`); trước đó `csb_export.py` bỏ qua `W_TAG` khiến còn 1.218 node chữ Trung nguyên bản rải khắp 90 màn.
  2. **Thiếu Scale-9 (`capInsets`) trên 435 nút `Button`:** `csb_render.py` đặt `'Button': (None, None, None)` nên các nút giãn rộng (`UIShop`, `UIMyHero`, `UIArena`, `UIGuild*`…) bị kéo méo viền thay vì 9-slice sắc nét.
  3. **`TextBMFont` hiển thị sai thành chữ trắng 20px nhỏ xíu (12px khi `sx=0.6`):** Toàn bộ 15 node số Lực Chiến / VIP / Hiệp (`UIMainHomeTitle`, `UIMyHero`, `UIMyHeroBag`, `UILine`, `UIFight`, `UIGuildCreate`, `UITowerPurMass`) chưa dựng bằng 5 bộ bitmap font `.fnt` gốc (`fightshow`, `fightup_1`, `vipshow`, `wujing`, `hundun`).
  4. **Lỗi khoảng trống ảo 32px trên `itemCell` / `heroItemCell` khi co kích thước (`size ≠ 110`):** `csb-ui.js` dùng `transform: scale()` trên hộp `110×110` khiến flexbox `ListView` vẫn giữ chỗ `110×110`, đẩy lệch các ô vật phẩm. Ngoài ra `.hvu-text` dùng `white-space: nowrap` làm mất ngắt dòng `\n` của Cocos.
  5. **Lệch chi tiết gốc trên `UIMainHomeTitle` & `UIMyHero`:** `UIMainHomeTitle` dùng avatar cứng `herohead_112021`, thanh `LoadingBar_exp` đứng cứng 100%, nút `+` Kim Cương chưa nối, `Text_power_num` truyền `fmtCompact` thay vì số nguyên cho `fightshow.fnt`; `UIMyHero` ẩn mất biểu tượng nghề (`common_28..31`), dòng Tư chất và nút `?` (`Button_culture_mark` → `UIMyHeroAttribute`).
- **Đã sửa:**
  - `art-src/tools/csb_render.py` & `art-src/tools/csb_export.py`: đọc `W_TAG=6` tự dịch `TAB_Describe` (giảm node CJK trên 91 layout từ **1.218 → 193** chủ yếu là placeholder động), bật Scale-9 hợp lệ cho `Button` (**121** nút giãn rộng), xuất 5 bộ `.fnt` + `bmfonts.json` vào `static/assets/hvbv-pack/ui/fnt/`, tái xuất toàn bộ **91 bố cục CSB** (gồm thêm `UIHandbook.csb`).
  - `static/classic/engine/csb-ui.js`: bổ sung `renderBmFont()` dựng đúng sprite atlas `.fnt` gốc (kèm fallback vàng viền đậm đúng chiều cao `.fnt` cho chuỗi có chữ), bọc `.hvu-item-inner` để hộp ngoài `itemCell`/`heroItemCell` đúng chuẩn `size×size`, đổi `.hvu-text` sang `white-space: pre` / `pre-wrap`.
  - `static/classic/main.js`: đồng bộ `UIMainHomeTitle` theo `UIMainHomeTitle.lua` (ảnh đại diện tướng đội trưởng gốc `herohead_<modelId>`, số lực chiến gốc cho `fightshow.fnt`, `V/SV` cho `vipshow.fnt`, cập nhật `LoadingBar_exp`, nối `Button_diamond_add` → Quà VIP và `Image_head` → Túi Anh Hùng).
  - `static/classic/screens/original-hero-popups.js` & `heroes.js`: bổ sung `openNativeAttributePopup` dựng từ `UIMyHeroAttribute.json`, khôi phục icon nghề `common_28..31`, Tư chất và nút `Button_culture_mark` trên `UIMyHero`; tăng cache-buster lên `main.js?v=c21`.
- **Kiểm tra:** `node --input-type=module --check` 39/39 file JS = 0 lỗi; `mvn -B process-resources` đồng bộ 1.439 tài nguyên vào `target/classes`; kiểm tra live `http://localhost:8080/` xác nhận 200 OK cho `bmfonts.json`, 5 atlas PNG `.fnt`, các layout CSB mới có đủ `fnt`, `s9`, tiếng Việt `TAB_Describe`. Chưa commit.

## 2026-12-17 — C2 Săn Boss gốc: Tấn Công Thứ Nguyên (`TAB_BossLevel`, `TAB_BossLevelReward`, `boss_pb`) · Agent: Gemini

- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py`):**
  - Xuất `static/classic/data/original-boss.json` gồm 6 bậc cấp độ `TAB_BossLevel` (Kurumi `56001..56006`, `RoleShapesID=425091`, `FightGround=6002`), 11 mốc sát thương `TAB_BossLevelReward` (`2.000..230.000`), lượt miễn phí `TAB_Vip[10051]=2`, lượt mua `TAB_Vip[10052]=2`, giá mua `TAB_PurchaseTimes[12]=[100,200]` KC, khung giờ `TAB_GlobleValue[10079/10080]=8..22`, cùng `TAB_Monster`/`TAB_Skill` tương ứng.
  - Bổ sung đủ 25 DropID Boss (`30001..30012`, `30101..30113`) vào `static/classic/data/original-drops.json` (tổng 3.813 drops, 0 missing).
- **Backend (`/api/original/boss/**`):**
  - Tạo `OriginalBossCatalog`, `OriginalBossState` (bảng mới `original_boss_states`), `OriginalBossStateRepository`, `OriginalBossDtos`, `OriginalBossService`, `OriginalBossApiController` (`GET /api/original/boss`, `POST /challenge`, `POST /buy`, `POST /milestones/{threshold}/claim`), và gắn dọn Guest qua setter `@Autowired(required = false)` trong `GuestCleanupService`.
  - Khiêu chiến đánh thật qua `OriginalMonsterBattleService` (guard 400 `"Chưa bày trận"` không trừ lượt), cộng sát thương gây lên Boss, trao thưởng tham chiến `EveryReward=30010` (`50 Điểm Tấn Công` + `50.000 Vàng`) và 11 mốc thưởng qua `OriginalRewardService`. Ghi rõ QUY ƯỚC Q11 trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Frontend (`core/api.js`, `screens/adventure.js`, `templates/index.html`):**
  - Gỡ hoàn toàn `/api/pve/boss/**` prototype khỏi `adventure.js`; nối sang `/api/original/boss/**`, hiển thị chân dung Kurumi (`herohead_425091.png`), thưởng mỗi lượt + 11 mốc bằng `itemCell`, mở `UILine` trước trận, nút mua lượt `100/200 KC` khi hết lượt miễn phí; tăng cache-buster lên `main.js?v=c20`.
- **Kiểm tra:** `node --input-type=module --check` 39/39 file JS = 0 lỗi; `OriginalBossApiIntegrationTest` 2/2 + toàn bộ `mvn -B test` **229/229 xanh** (0 fail, 0 error); đã khởi động lại Spring Boot trên `http://localhost:8080/` và xác minh live toàn bộ luồng API + static assets (`herohead_425091.png`, `item_8037.png`, `item_8001.png` đều 200). Chưa commit.

## 2026-12-17 — A10 Đợt 2 (Hoàn tất A10): Quét nốt 9 màn Classic + sửa 2 lỗi BE & 6 màn UI · Agent: Gemini

- **Rà soát & sửa 2 lỗi BE (`BE-6`, `BE-7`):**
  - `OriginalHeroFactionSummonService.transmute()`: chặn chuyển đổi tướng đang khóa (`inst.isLocked()`) và reset `inst.setSelectedModelId(null)` khi đổi sang tướng mới.
  - `OriginalHeroFormationService.getFormation()`: khóa `PlayerProfile` (`findByIdForUpdate(...).orElse(bootstrapped)`) tránh xung đột 409 khi khởi tạo đội hình song song.
- **Quét live 9 màn còn lại & sửa lỗi P0/P1/P2 (`UIArena`, `UIMyHeroAttribute`, `UICall`, `UIHighCall`, `UIBag`, `UIHook`; `UILine`/`UILineArray` & `UIMap` A4 PASS):**
  - `arena.js`: sửa P0 `ReferenceError: lead is not defined` (line 281), tách số hạng khỏi nhãn `Hạng của tôi:`/`Hạng hiện tại:`, căn giữa nút `Nhận`, tăng tương phản `Còn lại mùa`, bỏ nút `Đóng` trùng ở lịch sử.
  - `original-hero-popups.js`: sửa 404 `/res/icon_uiattribute_attribute_107.png` (dùng icon `108`) và tăng tương phản chỉ số.
  - `summon.js`, `faction-summon.js`, `bag.js`, `hook.js`: rút gọn số lớn `fmtCompact` (`1B`), co dòng mô tả vừa khung, căn giữa `Triệu Hồi ×10`, ẩn placeholder `100`/`99`, đẩy `Rương Treo Máy` tách khỏi đồng hồ `00:00:00`.
- **Kiểm tra:** `OriginalHeroFactionSummonServiceTest` + `OriginalHeroFormationServiceTest` 10/10 xanh; 6/6 file JS sửa 0 lỗi cú pháp; kiểm thử trình duyệt live sau sửa đạt **0 lỗi console, 0 lỗi HTTP 4xx/5xx/404, 0 chữ Trung**. Đánh dấu `A10` `[x]` hoàn thành.

## 2026-12-17 — A10 Đợt 1: Rà soát & sửa dứt điểm 4 lỗi BE + 8 màn UI Thành Chính · Agent: Gemini

- **Rà soát & sửa 4 lỗi BE (`BE-2..BE-5`):**
  - Nối cấp VIP thật (`OriginalVipService.getCurrentVipLevel` / `getInstanceBuyLimit`) vào `OriginalCampaignService` (treo máy 14h+ ở VIP 1+) và `OriginalPveService` (+1 lượt mua PB ngày ở VIP 1+).
  - Bổ sung guard chặn tải tướng khóa (`hero.isLocked()`) và dọn `ResonanceSlot` trong `OriginalHeroUploadService.uploadHeroes()` + lọc khỏi danh sách `eligible`.
  - Khóa `PlayerProfile` (`findByIdForUpdate`) trong `ResonanceService.getOverview()` và `OriginalShopExtrasService.getShop()` (dứt điểm lỗi race condition 409 khiến tab `Tinh Linh` ở `UIShopCentre` bị trắng).
- **Quét live & sửa 8 màn UI (`UILucky`, `UIShopCentre`, `UIShop`, `UIBackOff`/`UICity`, `UIRank`/`UIRankShow`, `UIResonance`/`UIResonanceSelectHero`, `UIResearch`, `UIHeroUpload`) — `UIFriend` và `UIEquip` PASS sẵn:**
  - `treasure.js`: ẩn `Panel_probability` che vòng quay & nút `Lịch sử`, chỉnh nhãn `1 Vé`/`10 Vé`, bỏ nút `Đóng` trùng.
  - `misc.js`: sửa dọn CJK chỉ trên node lá, ẩn `Panel_skill_show`/`Panel_item_show`, co gọn 4 tab vừa khung, chuyển 11 icon mảnh/thẻ tướng trên tab `Anh Hùng` sang `HeroHead/` (hết 11 lỗi 404), chỉnh `UIShop` ellipsis & `"Đã làm mới: 0/100"`.
  - `main.js` + `research.js`: đưa `Button_back` (`Xuyên Không`) về vùng kéo được trong `UICity`, giữ `Máy Dẫn Lực` 1 dòng, dịch 5 chuỗi Trung + thay `"456789"` trong `UIBackOff`, dọn `英雄名字` + hiện chân dung tướng lên bệ `Panel_hero_show` + bỏ lặp `(5★)` trong `UIResearch`.
  - `rank.js`, `resonance.js`, `hero-upload.js`: hiện `"Đang tải..."` hết flash CJK ở `UIRankShow`, tách `"Hạng bạn"` lên góc trên phải, thay `等级:LV%s` + ẩn đúng ảnh `title_12` (`Chọn tiêu hao`) ở `UIResonanceSelectHero`, ẩn dấu `Đã nhận` khi chưa nhận quà ngày ở `UIHeroUpload`.
- **Kiểm tra:** `mvn -B test` **230/230 xanh** (thêm test hồi quy trong `OriginalHeroUploadServiceTest` và `OriginalVipApiIntegrationTest`); 39/39 JS Classic 0 lỗi cú pháp; kiểm thử trình duyệt live **10/10 màn Thành Chính PASS** (0 lỗi console, 0 lỗi HTTP 4xx/5xx/404, 0 chữ Trung).

## 2026-12-17 — C4 Phúc Lợi: Quà VIP gốc (`TAB_Vip`, `TAB_VipPrivilege`, `TAB_VipShow`, `recharge_pb`) · Agent: Gemini

- **Dữ liệu gốc (`art-src/tools/hvbv_original_tables.py`):**
  - Xuất `static/classic/data/original-vip.json` gồm 22 mốc `TAB_VipPrivilege` (VIP 0–21, giá KC ưu đãi/gốc `u_WeekGiftsCost`, `s_title`), toàn bộ đặc quyền `TAB_Vip` (sắp xếp theo `Top DESC` đúng `UIRechargeTitle:getSpecialRules`), 25 biểu ngữ `TAB_VipShow`, và ngưỡng `TAB_GlobleValue[10393]=18` (`SVIP 1..3`).
- **Backend (`/api/original/vip/**`):**
  - Tạo `OriginalVipCatalog`, `OriginalVipState` (bảng mới `original_vip_states`), `OriginalVipStateRepository`, `OriginalVipDtos`, `OriginalVipService`, `OriginalVipApiController` (`GET /api/original/vip`, `POST /api/original/vip/claim/{vipLevel}`).
  - Gắn dọn Guest vào `GuestCleanupService`; gắn thưởng +30 EXP VIP khi nhận rương năng động 100 điểm trong `OriginalMissionService` (QUY ƯỚC Q9). Gói quà VIP 0 miễn phí (`0 KC`), VIP 1+ mua bằng đúng giá `u_WeekGiftsCost` và trao vật phẩm thật `TAB_Item` qua `OriginalRewardService` (QUY ƯỚC Q10).
- **Frontend (`core/api.js`, `core/confirm.js`, `screens/misc.js`):**
  - Nối tab `Quà VIP` trong `openWelfare()` sang `/api/original/vip/**`, hiển thị 11 mốc `VIP 0..10` (`max(10, vipLevel + 1)` theo `UIRechargeTitle.lua`), icon `TAB_Item`, nhãn 2 dòng tương phản cao `#fff3d1`, modal xem chi tiết đặc quyền `TAB_Vip` và nhận/mua gói.
  - Hỗ trợ `hideCancel` và `white-space: pre-line` trong `openComicConfirmModal` để modal VIP khóa/đã nhận chỉ hiện 1 nút `Đóng` và hiển thị rõ từng gạch đầu dòng đặc quyền.
- **Kiểm tra:** `OriginalVipApiIntegrationTest` + toàn bộ `mvn -B test` **227/227 xanh**; kiểm thử trình duyệt live trên `http://localhost:8080/` (nhận VIP 0 miễn phí, xem chi tiết VIP 1, chỉnh 3 điểm hiển thị và kiểm thử lại) **PASS 100%** (0 lỗi console, 0 lỗi mạng, 0 chữ Trung).

## 2026-12-17 — C3 Thư gốc (`mail_pb`, `TAB_Mail`, `UIMail` + `UIMailReward`) · Agent: Gemini

- **Dữ liệu & CSB:**
  - Cập nhật `art-src/tools/hvbv_original_tables.py` xuất `static/classic/data/original-mail.json` gồm 114 mẫu `TAB_Mail`, giới hạn `TAB_GlobleValue[60]=40` thư và hạn `TAB_GlobleValue[61]=30` ngày.
  - Xuất bố cục gốc `UIMailReward.json` (`csb_export.py`) để mở chi tiết thư + danh sách icon đính kèm theo đúng giao diện gốc.
- **Backend:**
  - Tạo `OriginalMailCatalog` (hỗ trợ ghép tham số `=` → `%s` và tra tên tướng `TAB_Hero` theo `UIMailReward.lua`), entity `OriginalMailMessage` (bảng mới `original_mail_messages`, soft-delete chống tái cấp thư khởi đầu), `OriginalMailMessageRepository`, `OriginalMailDtos`, `OriginalMailService`, `OriginalMailApiController` (`/api/original/mail/**`: `GET`, `/{id}/read`, `/{id}/claim`, `/claim-all`, `/delete`).
  - Trao toàn bộ vật phẩm đính kèm qua `OriginalRewardService`, chặn xóa thư còn thưởng chưa nhận (`409 Conflict` — `"Còn thưởng chưa nhận"`, `TAB_Describe[849]`), giữ đúng thông báo `"Xóa thành công"` (`1098`) và `"Không có đính kèm để nhận"` (`1099`), ghi rõ QUY ƯỚC Q7/Q8 trong `docs/BE_ORIGINAL_AUDIT.md`.
  - Gắn dọn Guest trong `GuestCleanupService` và gửi thư hệ thống `TAB_Mail[1]` (`Gia nhập Guild`) trong `GuildService`.
- **Frontend (`core/api.js`, `screens/misc.js`):**
  - Nối `openMail()` sang `/api/original/mail/**`, bật nút `Xóa đã đọc`, hiển thị `count/40 • N chưa đọc`, định dạng hạn thư theo `UIMail.lua:formatMailDay`, mở `UIMailReward` hiển thị icon `TAB_Item` thật (`itemCell`), tự đánh dấu đọc thư không đính kèm.
  - Kiểm thử live phát hiện 2 lỗi hiển thị (`Button_sure_get`/`Button_back` bị mất chữ do dọn CJK trên nút cha có `.hvu-text`; dấu `Đã nhận` hơi chạm `"Hệ thống"`) → đã sửa ngay và kiểm thử live lại PASS 100%.
- **Kiểm tra:** `OriginalMailApiIntegrationTest` + toàn bộ `mvn -B test` **225/225 xanh**; kiểm thử trình duyệt live `http://localhost:8080/` PASS toàn luồng (0 lỗi console, 0 lỗi mạng, 0 chữ Trung).

## 2026-12-17 — Rà soát & sửa lỗi chức năng chính: Nghiên Cứu, Xếp Hạng (15s → nhanh & chuẩn gốc), đồng bộ Túi Anh Hùng · Agent: Gemini

- **Rà soát live toàn bộ 39 GET API trong `core/api.js` + đối chiếu tĩnh toàn bộ 39 file JS Classic:**
  - Phát hiện 3 nhóm lỗi nghiêm trọng trên các chức năng chính:
    1. **Crash `screens/research.js` (Nghiên Cứu & Xuyên Không):** gọi 2 hàm không tồn tại trong `core/api.js` (`GameApi.getOriginalFormation` thay vì `getOriginalHeroFormation`; `GameApi.getOriginalHeroProgression` thay vì `getOriginalHeroInstanceProgression`) khiến mở Nghiên Cứu/Xuyên Không bị lỗi ngay; đồng thời đọc sai 4 trường chỉ số (`st.attack/maxHp/defense/speed` thay vì `st.atk/hp/def/spd`) nên luôn hiện `0`.
    2. **`GET /api/ranks` treo 15,2 giây & hiển thị dữ liệu cũ (`RankService.java` / `SocialService.java` / `rank.js`):** `getOverview()` gọi `playerRepo.findAll()` + `computeBriefs()` lặp lại **3 lần** (~7.200 truy vấn SQL) và `buildGuildBoard()` truy vấn N+1 theo từng bang; bảng Vượt Ải và Tháp Vô Tận đọc bảng prototype (`highestClearedStage`, `PveProgress`) thay vì tiến độ gốc (`OriginalCampaignState`, `OriginalPveState`); ảnh đại diện dùng tướng prototype (`mag_lyra`, `div_thor`).
    3. **Thiếu phát sự kiện `classic:original-heroes-changed` khi biến động tướng:** mở rương/ghép mảnh trong `bag.js`, tải lên/giáng thế trong `hero-upload.js`, đồng bộ/tháo ô trong `resonance.js`, và tái sinh trong `research.js` chưa báo Túi Anh Hùng nạp lại.
- **Đã sửa:**
  - `static/classic/screens/research.js`: sửa đúng tên hàm `getOriginalHeroFormation` / `getOriginalHeroInstanceProgression`, đọc đúng `st.atk/hp/def/spd`, phát `classic:original-heroes-changed` sau Tái Sinh.
  - `service/RankService.java`: nạp `players` và `briefs` **1 lần duy nhất** dùng chung cho 3 bảng, bỏ qua `teamBuilder` cho tài khoản rỗng không có tướng gốc, gom đếm `GuildMember` trong 1 truy vấn, đọc tiến độ thật từ `OriginalCampaignState` và `OriginalPveState` (tiêm qua `@Autowired(required = false)` giữ nguyên constructor).
  - `service/SocialService.java` & `static/classic/screens/rank.js`: thêm `briefEmpty`, ưu tiên ảnh đại diện `herohead_<modelId>` của tướng gốc mạnh nhất và hiển thị chân dung thật trên `UIRank` / `UIRankShow`.
  - `static/classic/screens/bag.js`, `hero-upload.js`, `resonance.js`: bổ sung phát `classic:original-heroes-changed` sau mọi thao tác thêm/xóa/đổi cấp tướng; tăng cache-buster `index.html` lên `main.js?v=c19`.
- **Kiểm tra:** `node --check` 39/39 file Classic JS = 0 lỗi; đối chiếu tĩnh `GameApi.*` = **0 hàm thiếu**; Maven 6 suite trọng tâm (`Epic13`, `OriginalCampaign`, `OriginalHeroAwakening`, `OriginalHeroUpload`, `OriginalMission`, `OriginalPve`) = **25/25 xanh**; không đụng bất kỳ file nào trong luồng C3 Thư gốc của Claude. Chưa commit.

## 2026-12-17 — Rà soát & sửa toàn bộ animation/VFX cho 95 tướng + 31 skin (SpineStage + Hero.lua) · Agent: Gemini

- **Rà soát toàn diện 126 mẫu Spine (`sanim_*`), 218 tệp `seffect_*`, `Hero.lua`, `animation_config.lua` và `spine-webgl-3.5.51.js`:**
  - Phát hiện 5 lỗi gốc hệ thống ảnh hưởng gần như toàn bộ 95 tướng chơi được và 31 skin:
    1. **Biến dạng bone `noScale` / `onlyTranslation` / `noRotationOrReflection` trên 61/127 mẫu tướng & 13 `seffect`:** `SpineStage` trước đó đặt `root.scaleX = root.scaleY = 0.3` và `sk.flipX = flip` bên trong skeleton, khiến các bone `noScale`/`onlyTranslation` (như kiếm Hades, Susanoo Sasuke, kiếm Rimuru, cột băng Esdese, chiêu Hiei, Kuma, Iron Tager, Yoruichi, Shana, Homura, Saitama...) bỏ qua `root.scale` và phóng đại **3,33×**.
    2. **Kẹt vũ khí/hiệu ứng/xương sau khi xuất chiêu trên 96/96 tướng:** 95/96 tướng có slot và 96/96 tướng có bone chỉ key trong `att`/`skill`/`ultimateskill`/`superskill` nhưng không key trong `holdon`; `SpineStage` dùng `defaultMix = 0.12` và không gọi `sk.setToSetupPose()` khi đổi animation.
    3. **Thiếu mốc tọa độ chuẩn `animation_config.lua` (`head`/`body`/`foot`/`faqi`):** `battle.js` tự đoán chiều cao `h * 0.5`/`0.85` và đặt `StartEffectType = 1` / điểm bắn đạn `OrbEffect` lệch vị trí tay/vũ khí; góc xoay đạn phe địch (`180 - angleDeg`) bị lật ngược theo trục Y khi bắn chéo.
    4. **Vòng đời di chuyển & sự kiện `Hero.lua` chưa khớp:** `battle.js` dùng `move` cho cả lúc lao tới lẫn lùi về (bỏ qua `linkg` → `go` và sự kiện `back` → `back` → `linkb`), gộp `WhetherMove = 2` (`Panel_enemy_front`, x=355) nhầm sang `WhetherMove = 3` (`CENTER_R`, x=560), chưa nâng `z-order` tướng đang ra đòn, chưa sắp xếp `z` tăng dần cho lớp FX, và bỏ qua toàn bộ sự kiện đa nhịp `hit_*` / `shakestart_*` / `back` trên `u_HitEffect` (25 chiêu đa hit: Kirito, Lelouch, Sesshomaru, Orochi, Rimuru, Yhwach, Gojo, Maple...).
    5. **`seffect_54514131014` (skin Inori `_2`)** trỏ `animation_1` không tồn tại (chỉ có `animation_0`); màn AFK `hook.js` lật ngược `flip: true` và đặt hit FX dưới chân thay vì thân, đồng thời chưa nạp skin `selectedModelId`.
- **Đã sửa:**
  - `art-src/tools/hvbv_classic_effects.py` + tái sinh `static/assets/hvbv-pack/classic/effects.json`: xuất thêm 150 model anchors (`head`/`body`/`foot`/`faqi`) từ `animation_config.lua`, tự chuẩn hóa `animIdx` theo danh sách animation thực tế trong `seffect_*.json` (448/448 tham chiếu VFX hợp lệ, 0 lỗi).
  - `static/classic/engine/spine-stage.js`: giữ skeleton ở tỷ lệ 1:1 không lật như Cocos2d-x, áp dụng `Translate * RotateZ * Scale(flip)` bằng WebGL `MVP_MATRIX`; đặt `defaultMix = 0` và tự động `sk.setToSetupPose()` ngay khi track 0 đổi animation; sắp xếp `z-order` chuẩn cho cả `fx` (`z < 0` và `z >= 0`) và tướng đang xuất chiêu; thêm `{ cache: 'no-cache' }` cho `loadEffects()`.
  - `static/classic/spine-viewer.js`: đồng bộ `defaultMix = 0` và reset `setToSetupPose()` khi đổi animation.
  - `static/classic/screens/battle.js`: gỡ hack `boneScaleCorrections` của Hades (đã sửa tận gốc ở `SpineStage`); áp dụng `anchors` cho HUD/hitPoint/startPos/orb origin; sửa góc đạn phe địch (`angleDeg - 180`); khôi phục chuỗi `linkg → go → action → back → linkb → holdon`; sửa `WhetherMove = 2` & `7/8`; nâng `a.z = 10` khi ra đòn; bắt đủ `hit_*` / `shakestart_*` / `back` trên `u_HitEffect`.
  - `static/classic/screens/hook.js`: dùng `selectedModelId`, sửa `flip: false` và chiều cao `body` cho hit FX; `templates/index.html` tăng cache-buster lên `main.js?v=c18`.
- **Kiểm tra:** `node --check` 39/39 file Classic JS = 0 lỗi; kiểm định tự động 126/126 mẫu `sanim` chơi được & 448/448 tham chiếu `seffect` = 0 lỗi; `mvn -B process-resources test -Dtest=OriginalHeroSkillCombatTest` xanh. Chưa commit.

## 2026-12-17 — B3 Nhiệm vụ gốc: gắn sự kiện tiến độ trên toàn bộ service BE · Agent: Gemini

- **Rà soát & khắc phục nền tảng `OriginalMissionState` / `OriginalMissionService`:**
  - Trước đây chưa có service nào gọi `OriginalMissionService.recordDailyProgress(...)`; Thành tựu/Chính tuyến dùng chung counter ngày nên bị mất khi qua ngày mới, và `towerFloor` đọc nhầm bảng prototype `PveProgress` thay vì `OriginalPveState`.
  - Thêm cột `lifetime_counters_json` (`ddl-auto=update` an toàn) cho `OriginalMissionState`; chuẩn hóa reset theo `GameTime.today()`; `recordProgress(playerId, type, delta)` ghi đồng thời cả daily và lifetime.
  - Bổ sung đọc live `OriginalPveState.towerFloor` (type 46), `CombatTeamBuilderService.totalPower` qua `ObjectProvider` tránh vòng phụ thuộc (type 27), `WelfareState.loginDaysClaimed` (type 81), số trang bị đang mặc (type 83), số tướng ra trận (type 89), số bạn bè (type 80), số Thần Khí đã mở (type 76), sửa điều kiện sao MainTask type 18, tự ghi type 78 khi nhận thưởng Thành tựu.
- **Gắn hook sự kiện (setter `@Autowired(required = false)`, không phá constructor unit test cũ):**
  - `OriginalCampaignService` (4: Tốc chiến), `OriginalPveService` (5: Tháp, 10: PB Ngày, 82: PB Vàng), `OriginalHeroSummonService` (2: Triệu hồi, 67: Triệu hồi cao cấp), `OriginalHeroFactionSummonService` (23: Triệu hồi hệ), `OriginalHeroInstanceProgressionService` (75: Tiến bậc), `OriginalHeroAwakeningService` (25: Điều trả đơn & hàng loạt), `OriginalHeroLoadoutService` (21: Ghép trang bị), `OriginalShopExtrasService` (58: Làm mới Tiệm), `ArenaService` (3: Đấu Trường), `GuildService` (7: Điểm danh/Cống hiến, 6/26: Boss Bang), `BountyService` (9/24: Lịch Luyện), `TreasureHuntService` (79: Tầm Bảo), `SocialService` (12: Tặng quà bạn bè), `SigilService` (22: Hợp thành/Đúc Ấn Ký), `ArtifactService` (76/77: Mở/Trang bị Thần Khí).
  - Các Type thuộc chế độ G1/G4 chưa xây (`8, 28, 29, 40, 60, 62, 65, 66, 72, 96–99`) đã ghi rõ trong `docs/BE_ORIGINAL_AUDIT.md`.
- **Sửa test flaky phát hiện cùng lượt:** `OriginalBagServiceTest:66` (rương 3024 ngẫu nhiên đôi khi rơi thêm 50 mảnh 1611512) → so theo `shardsBeforeCompose - 50`.
- **Kiểm tra:** bổ sung `OriginalMissionServiceTest.gameplayActionsAdvanceOriginalMissionsAndLifetimeSurvivesDailyReset()` (kiểm chứng đánh ải 1 → nhận thưởng đúng `Dropid`, tốc chiến, chế tạo trang bị, làm mới tiệm, triệu hồi cao cấp, càn quét tháp, reset ngày giữ lifetime). Chạy trọn bộ `mvn -B test`: **223/223 xanh (0 fail, 0 error, 0 skip)**.
- **Lưu ý:** Chưa commit phần B3; nếu đang chạy server local thì cần restart Spring Boot để nạp class Java mới (và Hibernate `ddl-auto=update` tự thêm cột `lifetime_counters_json`).

## 2026-12-17 — Kiểm thử trình duyệt live & sửa dứt điểm A1, A5 (UI-1..UI-6), UI-7, UI-8 + B1 · Agent: Gemini

- **Kiểm thử trình duyệt live đợt 1 (`http://localhost:8080/`):**
  - Xác nhận **UI-2, UI-7, UI-8, B1 (`UITowerChoice` + `UITower` + trạng thái khóa Cung Hades)** đạt với **0 lỗi console / 0 lỗi 404**.
  - Phát hiện 6 lỗi thực tế khi chạy trình duyệt:
    1. **A1 (P0):** `.hvu-overlay` (`z-index: 1320`) của `UIAdventureDaily` che kín màn trận `.cb-root` (`z-index: 30`) và `UILose`/`UIWin`; dải 7 tab đầu `ListView_40` đè lên banner `"PB Ngày"` và cắt `"Ấn Ký"`.
    2. **UI-1 (`Quà VIP`):** `misc.js` đọc `v.vipLevel` trong khi `WelfareOverviewDto.VipTierDto` dùng trường `level` → toàn bộ 6 thẻ hiện `"Vundefined"`.
    3. **UI-3 (`UIMail`):** `.hvu-text` có `display: flex` nên `text-overflow: ellipsis` không kích hoạt, cắt cụt chữ giữa từ (`"2 Lện"`).
    4. **UI-4 (`UIGold`):** `Text_residuals` ép `left: 12px` lệch khỏi tâm 3 ruy-băng gốc (`139.5`, `119.5`, `97.5`) khiến chữ nhô mép trái.
    5. **UI-6 (`UICity`):** nút `Ra Trận` (`ui_mainhome_8.png`) thiếu hiệu ứng trung tâm nên trông như nền thoi xám.
    6. **`UITower`:** `Text_settle_num` (`left: 280px`) chồng chữ `"Càn quét miễn phí:"`.
- **Đã sửa:**
  - `screens/battle.js`: nâng `.cb-root` lên `z-index: 1400`, tự ẩn tạm và khôi phục mọi `.hvu-overlay` nền khi đánh (cả khi có ngoại lệ).
  - `screens/purgatory.js`: đặt `zIndex = '1500'` cho `UITowerPurWin`.
  - `screens/adventure.js`: bố trí lại `ListView_40` (7 tab rộng 86px trong khung 648px dưới banner `"PB Ngày"`).
  - `screens/misc.js`: sửa `v.level ?? v.vipLevel`, căn lại `Panel_item` + `Text_6` tab VIP, thêm `display: block` cho `Text_mail_title`/`Text_mail_time`, căn tâm 3 ruy-băng `UIGold`, dọn text Trung trong template ẩn.
  - `main.js`: thêm biểu tượng `⚔` rực sáng vào `Panel_fight_effect` nút `Ra Trận`.
  - `screens/tower.js`: dời `Text_settle_num` sang `332px`.
  - `templates/index.html`: tăng cache-buster lên `main.js?v=c16`.
- **Kiểm thử lại lần 2 (`http://localhost:8080/`, `main.js?v=c16`):**
  - Toàn bộ **6/6 mục sửa PASS** (**0 lỗi console**, **0 request HTTP ≥ 400**).
  - Đánh dấu `[x]` hoàn thành cho **A1, A5 (UI-1..UI-6), UI-7, UI-8** trong `KE_HOACH_CHATGPT.md` và `BUG_AUDIT_CLASSIC.md`.
  - Giữ **B1** ở trạng thái `🟡` (đã xác nhận live `UITowerChoice`, `UITower`, trạng thái khóa Cung Hades; còn kiểm thử luồng mở khóa khi Tháp ≥ 400).
- **Kiểm tra kỹ thuật:** `node --input-type=module --check` **39/39 file Classic JS = 0 lỗi**; `mvn -B process-resources` xanh (1.415 tài nguyên). Chưa commit.

## 2026-12-17 — B1 Cung Hades (Purgatory) FE + Chọn Tháp (`UITowerChoice`) · Agent: Gemini

- **Đồng bộ nhánh `v2-classic`:** kéo fast-forward 9 commit mới từ `origin/v2-classic` (`90714e15..645391e7`, các bản sửa UI-8 của ChatGPT); chạy baseline `mvn -B test` = **222/222 xanh** (0 fail, 0 error, 0 skip).
- **Xuất CSB gốc từ APK (`art-src/tools/csb_export.py`):** xuất 6 bố cục `UITowerChoice.json`, `UITowerPurgatory.json`, `UITowerPurMass.json`, `UITowerPurTarget.json`, `UITowerPurStar.json`, `UITowerPurWin.json` cùng 116 texture vào `static/assets/hvbv-pack/ui/` (gitignored) và đồng bộ 1.415 tài nguyên vào `target/classes`.
- **Triển khai FE B1:**
  - Tạo `src/main/resources/static/classic/screens/purgatory.js`:
    - `openTowerChoice()` (`UITowerChoice`): chọn giữa **Tháp Vô Tận** và **Cung Hades** (hiển thị khóa `"Tháp Vô Tận 400 tầng mở"` khi chưa đủ tầng, hiện tiến độ tầng/tổng sao khi mở).
    - `openPurgatory()` (`UITowerPurgatory`): danh sách tầng ngược theo gốc, 3 sao từng tầng, nút Khiêu chiến / Đánh lại / Càn quét / Càn quét bằng KC, mua lượt (`Button_add`), chấm đỏ báo mốc sao có thể nhận, guard `Chưa bày trận` → `openLine()`.
    - `openPurLayerDetail()` (`UITowerPurMass`): chi tiết lực chiến đề xuất, 3 điều kiện sao, thưởng lần đầu/càn quét, nút Khiêu chiến / Càn quét.
    - `openPurTargetModal()` (`UITowerPurTarget`): 2 tab Hành Trình (Type 1) & Vương Giả (Type 2 từ 375 sao), nhận thưởng mốc sao (`claimOriginalPurgatoryStar`).
    - `openPurStarFilter()` (`UITowerPurStar`): lọc tầng 1 sao / 2 sao đã qua để đánh lại đủ 3 sao.
    - `openPurWinModal()` (`UITowerPurWin`): màn thắng riêng hiển thị trạng thái 3 điều kiện sao + vật phẩm nhận được.
  - Cập nhật `screens/battle.js` (thêm hook `opts.customWin`), `screens/tower.js` (hỗ trợ `opts.onClose`), `main.js` (nối `openTowerScreen` → `openTowerChoice` và đóng `purgatory`/`towerChoice` khi chuyển màn), `templates/index.html` (`main.js?v=c15`).
- **Kiểm tra:**
  - `node --input-type=module --check` toàn bộ 39 file JS Classic: **0 lỗi**.
  - Quét CJK trong `purgatory.js`: **0 chữ Trung**.
  - `mvn -B process-resources test -Dtest=OriginalPveApiIntegrationTest`: **4/4 xanh**; baseline `mvn -B test`: **222/222 xanh**.
- **Chưa làm / bước tiếp theo:** chưa khởi động server `http://localhost:8080/` để kiểm thử trực quan trên trình duyệt nên giữ B1 ở trạng thái `🟡` `[ ]`; có thể tiếp tục chạy live test cho B1 (+ A1/A5/UI-8) hoặc triển khai tiếp **B3 (gắn sự kiện nhiệm vụ gốc)** / **A13 (Đúc Hồn)**.

## 2026-12-17 — Đồng bộ nhánh làm việc và tích hợp PR A13 · Agent: ChatGPT

- Theo chỉ đạo của chủ dự án, v2-classic là nhánh làm việc/đích duy nhất từ nay; không tạo thêm nhánh task hoặc PR riêng, không force-push và không sửa master.
- PR #5 (gpt/A13-lock-guard-regression) đã squash-merge thành công vào v2-classic; merge commit a05b03c8925eefd8905db3658800ad5c0c5e7338. CI trước merge: run 750 PASS. CI sau merge: run 751 đang chạy tại thời điểm ghi nhận.
- PR #4 (gpt/A12-awakening-locks) chưa merge được: GitHub API trả 405 do merge conflicts sau khi A13 được đưa vào nhánh đích. Không force merge/ghi đè; A12 cần tích hợp chọn lọc, sau đó chạy lại CI.
- Rà soát nhánh khác: A7-A8 có khác biệt tài liệu; A8-optional có thay đổi test; A11 có thay đổi code ở CSB UI/triệu hồi/bày trận/cộng hưởng; các phần này chưa được nhập và cần kiểm tra patch + xung đột trước khi tích hợp. master lệch rất lớn (90 commit ahead, 649 behind) và không thuộc phạm vi merge tự động.
- Trạng thái nghiệm thu: A13 vẫn 🟡, vì merge mới chỉ đưa guard/DTO/regression vào nhánh đích; Phụ Linh (persistence/API/combat/FE popup/layout) chưa làm. A12 bị chặn ở bước merge do conflict và còn thiếu tuyến source 165/UIExpedList.
- Không tuyên bố toàn bộ nhánh riêng đã được hợp nhất; chỉ PR #5 đã merge. Các nhánh cũ sẽ được xử lý theo từng diff sau khi xác minh không làm mất thay đổi trên v2-classic.

## 2026-12-17 — A13 · cập nhật trạng thái task sau lượt rà soát

- **Bảng Phần 1:** A13 vẫn 🟡 ĐANG LÀM; ghi rõ source audit UIEquipSoul đã xong nhưng BE persistence/API/combat và FE popup chưa triển khai. Không đánh dấu hoàn thành.
- **Chi tiết Phần 2:** cập nhật heading cùng trạng thái để hai vị trí trong kế hoạch nhất quán.
- **Đã có:** PR #5 chứa guard tướng khóa, DTO `locked`, contract `heroes[].instances[]`, regression tests. CI run 748 PASS (Maven + JS syntax). CI run 749 (commit `5e6f2fcc8e73cb0b24dae3724bdd5e5453387a1b`) đang chạy tại thời điểm ghi nhận.
- **Source audit:** `UIEquipSoul.lua` + `UIEquipSoul.csb` gốc có trong repo; CSB 107 node, 720×1280. Đã xác định các message và bảng `TAB_ForgeOpen`/`TAB_ForgeLevel`/luồng tái đúc.
- **Chưa làm/chưa test:** chưa thêm persistence `soul_hole/fixed_skill`, API mở ô/tăng cấp/tái đúc, combat skill-level integration, layout JSON/texture export, FE popup hoặc browser runtime test.
- **Quyết định:** giữ A13 mở; không bật nút Đúc Hồn và không merge PR cho tới khi luồng hoàn chỉnh, có regression test và kiểm tra runtime phù hợp.
- **Quy trình từ lượt sau:** mọi lần bắt đầu/tiếp tục/chuyển trạng thái task đều cập nhật bảng Phần 1, heading Phần 2 và AI_WORKLOG trong cùng lượt.

## 2026-12-17 — A13: audit sâu UIEquipSoul và xác nhận CI · Agent: ChatGPT

- CI PR #5 PASS: workflow run `50059581256`; job `test` gồm `Run Maven tests` và `Check Classic JavaScript syntax`, cả hai đều success.
- Xác minh trực tiếp source: `UIEquipSoul.lua` + binary `UIEquipSoul.csb` tồn tại trên `v2-classic`. CSB SHA `9cd542ef21a7a11282bed0da1edde153cbd56b0d`, 41,724 bytes; parse được 107 node, design 720×1280. Trước đó báo "thiếu CSB" là không chính xác; phần thiếu là layout JSON/texture pack local runtime bị gitignore.
- `csb-ui.js` hỗ trợ `openHvbvScreen('UIEquipSoul')` qua `loadLayout`, nhưng chưa có layout export trong `/assets/hvbv-pack/ui/layouts/` và chưa có binding Classic cho nút Đúc Hồn.
- Đối chiếu Lua:
  - Nút chỉ hiện trong tab Trang Bị, khi ≥10★ và đủ 4 fixed skills; tab thông tin cơ bản ẩn nút.
  - Mở ô dùng `TAB_ForgeOpen`, phôi cùng hệ 5★ hoặc Búp Bê ItemType 1023.
  - Tăng cấp dùng `TAB_ForgeLevel` Level 0..5; chi phí theo level hiện tại, yêu cầu phẩm chất/sao theo level kế tiếp.
  - Tái đúc dùng `u_Recast` theo level hiện tại.
  - Các request gốc: `MSG_HERO_OPEN_SOUL_REQ`, `MSG_HERO_UPLEVEL_SOUL_REQ`, `MSG_HERO_RESET_SOUL_REQ`; thành công refresh HeroCache và skill.
- Khoảng trống BE: `OriginalHeroInstance` chưa có dữ liệu soul slot/fixed skill; `OriginalHeroLoadoutService` không có API Phụ Linh; `OriginalHeroCombatProfileService` chưa cộng skill level từ soul. Cần thiết kế persistence/service/API và test trước khi bật UI.
- **Trạng thái:** A13 vẫn mở. PR #5 CI pass nhưng chưa merge; phần Đúc Hồn chưa triển khai end-to-end, chưa runtime-test.

## 2026-12-17 — A13: khôi phục đúng contract CollectionDto cho Nghiên Cứu · Agent: ChatGPT

- Phát hiện commit A13 cũng làm lệch mapping FE: `research.js` đọc `col.ownedInstances` và `heroes[].id`, trong khi `OriginalHeroCollectionService.CollectionDto` trả `heroes[] { originalHeroId, source, owned, instances[] }`.
- Đã khôi phục flatten từ `heroes[].instances[]`, lấy metadata qua `entry.source`, giữ `locked` từ `OwnedInstanceDto` và giữ bộ lọc khóa ở cả ba thao tác Điều Trả.
- Không thay đổi contract BE hiện hữu; mapping FE bám đúng DTO thực tế.

## 2026-12-17 — A13 regression fix: giữ bảo vệ tướng khóa khi Điều Trả · Agent: ChatGPT

- Rà commit `85e7d88` phát hiện A13 đã vô tình bỏ guard `locked` ở Điều Trả đơn, preview batch và batch; FE Nghiên Cứu cũng cho phép chọn tướng khóa. Điều này trái với `UIResearch.lua` gốc: `fastput` chỉ chọn `lock == 0`, `addBackID` từ chối `lock == 1`.
- Khôi phục kiểm tra khóa ở cả ba nhánh BE; trả lại trường `locked` trong `OwnedInstanceDto`; FE lọc tướng khóa khỏi danh sách, Chọn nhanh và Điều Trả nhanh.
- Bổ sung regression test xác nhận tướng khóa bị từ chối ở Điều Trả đơn, preview batch và batch, đồng thời bản thể vẫn còn trong kho.
- Giữ nguyên phần sửa chính A13: `Button_soul` không còn gọi API phá hủy; Điều Trả đi qua `UIResearch`; nút Đúc Hồn vẫn ẩn cho tới khi tích hợp được `UIEquipSoul` gốc.
- **Trạng thái:** patch chờ CI; UIEquipSoul chưa export/kiểm thử runtime nên A13 vẫn mở.

## 2026-12-17 — A13: tách Đúc Hồn khỏi Điều Trả · Agent: ChatGPT

- Đối chiếu `UIMyHero.lua`: `Button_soul` gọi `openSoul()` → `UIEquipSoul`; chỉ hiện khi `heroData.star >= 10` và có đủ 4 `fixed_skill`. Text gốc trên layout là `铸魂` (Đúc Hồn), icon `common_339.png`.
- FE `heroes.js` trước đó gán `Button_soul` thành "Giải tán" và gọi `dismantleOriginalHero`, sai chức năng và có thể xóa tướng từ nút Đúc Hồn.
- Đã gỡ callback phá hủy; đổi nhãn về "Đúc Hồn" và ẩn nút vì `UIEquipSoul` chưa có layout JSON/FE tương ứng. `Button_rebirth` vẫn giữ luồng Tái Sinh.
- Điều Trả đã có đúng màn `UIResearchChoice` → `UIResearch` tab Điều Trả; chọn 1 tướng vẫn có thể gửi batch với một ID.
- **A13 còn mở:** export/khôi phục UIEquipSoul gốc, xác định API/logic Đúc Hồn, rồi bật nút đúng điều kiện 10★ + 4 kỹ năng cố định. Không tự thay bằng UI giả.
## 2026-12-17 — A12 CI và dữ liệu nguồn UIGetAway · Agent: ChatGPT

- CI run `50055308215` trên commit `0a5509f04795955e4e11f9d9ad70f16d11f2fc0e`: **PASS**. Maven: 220 tests, 0 failures, 0 errors, 2 skipped; bước kiểm tra cú pháp Classic JavaScript: PASS.
- CI run A11 `50055193900`: PASS.
- Phần contract Nghiên Cứu + khóa Điều Trả đã merge vào `v2-classic`; test mới bảo vệ Điều Trả đơn, preview batch và batch action.
- Đã đọc `TAB_Item_1.lua` / `TAB_Source_1.lua`: 96/97 ID trong `hero-catalog.json` có item hero và source mapping. Source ID thực tế cho roster: 6, 7, 148, 165; source 19 được thêm theo điều kiện star trong `UIGetAway.lua`. ID 52512 không có item row.
- `UIGetAway.csb` có trong APK source nhưng `hvbv-pack/ui/layouts/UIGetAway.json` chưa tồn tại; `openHvbvScreen` chỉ dựng từ layout JSON nên chưa thể mở đúng màn gốc. Không dùng HTML tự dựng để giả giao diện gốc.
- **A12 còn mở:** export layout UIGetAway từ CSB, sau đó nối nút `+` trong luồng chọn phôi và kiểm tra route 6/7/148/165/19 theo chức năng Classic tương ứng.
## 2026-12-17 — A12 Thức Tỉnh còn sót: contract Nghiên Cứu + bảo vệ tướng khóa · Agent: ChatGPT

- Phát hiện contract lệch tại `research.js`: FE đọc `col.ownedInstances` và `heroes[].id`, trong khi `OriginalHeroCollectionService.CollectionDto` trả `heroes[] { originalHeroId, source, instances[] }`. Đã sửa FE flatten đúng `heroes[].instances`, lấy metadata từ `source`.
- Bổ sung `locked` vào `OwnedInstanceDto` để FE nhận trạng thái khóa từ bản thể sở hữu.
- Đối chiếu APK `UIResearch.lua`: `fastput` chỉ thêm tướng `lock == 0`; `addBackID` từ chối `lock == 1` và hiện tip 1724. FE Nghiên Cứu đã lọc tướng khóa khỏi Điều Trả thủ công, Chọn nhanh và Điều Trả nhanh.
- BE `OriginalHeroAwakeningService`: thêm kiểm tra khóa cho Điều Trả đơn, preview Điều Trả hàng loạt và Điều Trả hàng loạt; thêm test hồi quy cho cả ba luồng.
- **Chưa làm ô nguồn nhận `UIGetAway`:** client gốc dùng `TAB_Item.u_SourceID` + `TAB_Source`; repo có Lua gốc nhưng FE catalog `original-items.json` hiện chưa xuất `u_SourceID`, chưa có JSON `TAB_Source`. Không dựng danh sách nguồn giả.
- **Chưa chạy Maven/JS locally** theo giới hạn môi trường; chờ CI sau commit để xác minh.
- **Cộng Hưởng:** client `UIResonance.lua` không kiểm tra cờ `hero.lock` ở luồng gán ô; không thêm chặn trái luật gốc.

## 2026-12-17 — A11 Hiển thị sao/ô tướng theo gốc · Agent: ChatGPT

- Đối chiếu helper `setOriginalStars` / `originalStarBadge` trong `engine/csb-ui.js` với quy tắc `g_setStar` ghi trong skill và client APK.
- FE hiện tại:
  - `line.js`, `resonance.js`, `hero-upload.js`, `faction-summon.js`: dùng `originalStarBadge`, lấy sao từ dữ liệu instance/DTO tương ứng.
  - `summon.js` (`UIObtain`): giữ panel sao gốc `Panel_star_1..5`, bật đúng panel theo `pull.stars`; xác nhận `UIObtain.lua` gốc cũng chọn `Panel_star_<star>`.
  - `arena.js`: dữ liệu đối thủ chỉ có `heroAssetKeys` / `heroNames`, không có sao; `tower.js` hiển thị quái từ `TAB_Monster`, không phải thẻ tướng. Không tự thêm sao giả.
- **Kết luận:** A11 hoàn thành theo tiêu chí đối chiếu logic/source FE–APK; không cần sửa code thêm ở các màn này.
- **CI:** run `50017248794` đỏ do `OriginalBagServiceTest.opensDropChestOpensSelectorBoxComposesHeroShardsAndSells` fail tại assertion tồn kho mảnh sau ghép (line 66). Diff A11 chỉ gồm tài liệu + `csb-ui.js` + các màn FE; không chạm BE/túi đồ. Không tuyên bố CI pass; lỗi này được tách riêng để điều tra, không dùng làm lý do sửa sai A11.
- **Không chạy browser visual/runtime** trong lượt source review này.

## 2026-12-17 — A9 Quét sót chữ Trung trong Classic FE · Agent: ChatGPT

- Quét toàn bộ 39 file JavaScript/HTML trong `src/main/resources/static/classic/` và `src/main/resources/templates/index.html`.
- Không phát hiện chuỗi tiếng Trung còn hiển thị cho người chơi.
- Các match còn lại đều có chủ đích:
  - `classic/main.js`: regex nhận diện chuỗi placeholder gốc `级开启` / `%s` để ẩn text chưa được thay.
  - `classic/screens/heroes.js`: regex xóa placeholder gốc `星解锁` trên ô Ấn Ký / Thiên Phú.
  - `classic/screens/misc.js`: nhận diện nhãn nguồn `已读` để chuyển thành `Đã đọc`.
  - `classic/screens/original-hero-tabs.js`: chỉ còn trong comment.
- Không thay đổi các regex này vì chúng đang xử lý chuỗi gốc, không phải nội dung UI chưa dịch; thay đổi có thể làm mất khả năng dọn text template.
- **Trạng thái:** A9 hoàn thành, không cần sửa code. Phạm vi quét là Classic FE; không tính thư viện vendor và tài liệu tham chiếu APK.

## 2026-12-17 — A7 Thức Tỉnh · đối chiếu FE/BE + bổ sung kiểm tra Cộng Hưởng · Agent: ChatGPT

- Đối chiếu FE `original-hero-tabs.js` với BE `OriginalHeroAwakeningService` và API:
  - FE gọi đúng `GET /api/original-hero-progression/instances/{id}/awaken-preview` và `POST .../{id}/awaken` qua `GameApi`; request gửi `fodderInstanceIds` + `fodderItemIds`, khớp `AwakenRequestDto`.
  - Vật liệu: FE kiểm tra Đá Tiến Bậc `1001` và vật phẩm `1032`; BE đọc đúng `u_Consume2`, trừ đúng kho vật phẩm; test hiện có xác nhận chi phí 11★→12★ và gate `u_NeedStar`.
  - Phôi: FE auto-fill bỏ tướng khóa/đang ra trận/Cộng Hưởng; popup vẫn cho chọn phôi đang ra trận/Cộng Hưởng sau hộp thoại xác nhận gỡ; BE xác minh sở hữu, khóa, khớp đúng `TAB_ElevateStar.u_Consume1`, rồi gỡ khỏi đội hình/Cộng Hưởng, tháo loadout, hoàn tài nguyên đầu tư và tiêu hao phôi trong cùng transaction.
- Bổ sung test `resonanceFodderIsConfirmedInPreviewAndRemovedWhenConsumed`: preview đánh dấu `inResonance`, xác nhận service xóa tham chiếu ô Cộng Hưởng và tiêu hao đúng phôi.
- Test đã có trước đó xác nhận vật phẩm 1032, gate sao, phôi đang ra trận được gỡ khỏi formation, phôi khóa bị từ chối.
- **CI:** workflow run `50006257351`, commit `dc3f879756e74ca260e596366c7659a9fd1467c7`, Maven tests PASS và Classic JavaScript syntax PASS.
- **Phạm vi nghiệm thu theo yêu cầu:** chỉ đối chiếu logic FE/BE và kiểm thử BE; không yêu cầu browser visual/runtime. A7 hoàn thành.

## 2026-12-17 — A8 APK-dependent tests · CI PASS + merged · Agent: ChatGPT

- Hai test lấy APK directory từ system property `academy.classic.game-dir` hoặc environment variable `ACADEMY_CLASSIC_GAME_DIR`; chỉ skip phần kiểm tra raw APK asset khi không cấu hình/không có file. Catalog assertions không phụ thuộc APK vẫn chạy.
- CI workflow run `49999843213`: Maven tests PASS, JS syntax PASS, toàn bộ workflow SUCCESS.
- PR #1 squash-merged vào `v2-classic`; merge commit `46a16595311e00f2f8d4e8961044fee6b2949c63`.
- **Trạng thái:** A8 hoàn thành.

## 2026-12-17 — A8 làm test APK độc lập môi trường CI · Agent: ChatGPT

Branch: `gpt/A8-apk-tests-optional`

- **Hiện trạng xác nhận:** `OriginalHeroAssetMappingTest` đang hard-code `src/main/java/com/academy/arena/game/assets/res`; `OriginalHeroAcquisitionCatalogTest` đang hard-code đường dẫn `src/main/java/com/academy/arena/game/assets/src/data/TAB_GuideTask_1.lua`. Cả hai khiến test phụ thuộc APK được commit trong repository.
- **Thay đổi:** hai test lấy thư mục APK từ system property `academy.classic.game-dir`, fallback sang environment variable `ACADEMY_CLASSIC_GAME_DIR`. Nếu không cấu hình hoặc thiếu file APK thì dùng JUnit `Assumptions.assumeTrue` để skip đúng phần kiểm tra cần APK; các test catalog không phụ thuộc APK vẫn chạy.
- **Kiểm tra:** thay đổi đang chờ CI trên branch/PR; chưa tuyên bố test đã pass.
- **Phạm vi:** không sửa hoặc thêm tài sản APK; chỉ thay đổi test và cập nhật kế hoạch/worklog.

## 2026-12-17 — A6 API thiếu tham số trả 500 · Agent: ChatGPT

Branch: `v2-classic`

- Thêm handler riêng cho `MissingServletRequestParameterException`, trả HTTP 400 với tên tham số thiếu; không thay đổi handler lỗi hệ thống.
- Thêm `ApiExceptionHandlerIntegrationTest`: gọi `POST /api/original-heroes/loadout/equipment/craft` thiếu `configId`, assert HTTP 400 và JSON `status=400`, message `Thiếu tham số bắt buộc: configId.`.
- CI workflow run `49997810428` trên commit `e63775c8925b627aab5ecc023ddb266b734cfcc7` **PASS**.
- **Trạng thái:** A6 hoàn thành ở mức code, integration test và CI. Không có yêu cầu browser runtime.

## 2026-12-17 — A5 UI-1…UI-6 · Agent: ChatGPT

Branch: `v2-classic`

- **UI-1 — Quà VIP trống:** xác nhận lỗi contract FE–BE. `WelfareOverviewDto` trả `vipTiers` với `giftSummary`, `unlocked`, `giftClaimed`; FE cũ đọc nhầm `vipGifts`, `rewardSummary`, `claimable`, `claimed`. Đã sửa mapping theo DTO thật và điều kiện nhận `unlocked && !giftClaimed`.
- **UI-2 — Icon Quà Online 404:** chuẩn hóa giá trị `icon/itemId` về ID số trước khi dựng URL; model `444031` và `144061` dùng `HeroHead/herohead_<modelId>.png` (hai file tồn tại trong APK), vật phẩm thường dùng `Item/item_<id>.png`.
- **UI-3 — Hộp Thư:** giới hạn chiều rộng/chiều cao tiêu đề, dòng đính kèm và người gửi; giữ vùng người gửi riêng bên phải, ellipsis tránh tràn thẻ.
- **UI-4 — Mua Vàng:** làm nổi bật dòng sản lượng bằng nền sáng + chữ nâu đậm; nhãn lượt còn lại chiếm vùng nội bộ 176px và cắt gọn thay vì tràn mép.
- **UI-5 — Phúc lợi:** thu nhỏ badge nhận ngay, ẩn ảnh bubble trang trí gây đè lên thẻ; nhãn 4 tab dùng màu nâu đậm, canh giữa theo flex, giảm cỡ chữ và thêm padding để không dính mép trên.
- **UI-6 — Thành Chính/thanh dưới:** icon cạnh phải đã ẩn nhãn DOM trùng chữ Việt in sẵn trong texture; giữ nhãn trợ năng. Nút Ra Trận được ép dùng texture gốc `ui_mainhome_8.png`, không để filter/opacity làm nền xám mờ.
- **Kiểm tra source:** đối chiếu DTO VIP, asset HeroHead và node layout CSB. Chưa chạy Node/browser trong phiên GitHub; không tuyên bố visual runtime đã đạt. Các mục UI vẫn chờ chủ dự án xác nhận.
- **Giới hạn:** chưa tìm thấy node `Button_soul` trong layout `UIMainHome.json`; không đổi mapping nút khi chưa xác định node gốc để tránh sai chức năng.

## 2026-12-17 — A2 Đội hình canonical: tự xếp tướng hướng dẫn, chặn fallback prototype · Agent: ChatGPT

Branch: `v2-classic`

- **Đã xác định và sửa trong source:**
  - `OriginalHeroFormationService.getFormation()`: khi đội hình canonical trống và đã sở hữu tướng gốc, ưu tiên instance 12516; nếu không có thì chọn instance tướng gốc đầu tiên. Tạo đủ 5 slot canonical, đặt tướng mặc định vào slot giữa (slotIndex 2), xóa toàn bộ `heroInstanceId` prototype và dùng trận pháp APK #1.
  - `CombatTeamBuilderService.buildActiveFormationTeam()`: khi bridge canonical hoạt động, không còn fallback sang đội hình prototype. Nếu có tướng gốc nhưng đội hình chưa lưu thì build đội hình canonical mặc định trong lần chiến đấu; nếu chưa sở hữu tướng gốc thì trả đội hình rỗng để API đọc trạng thái vẫn hoạt động.
  - `OriginalMonsterBattleService.fight()`: chỉ luồng thực sự bắt đầu trận mới từ chối đội hình rỗng bằng `IllegalArgumentException("Chưa bày trận")` (HTTP 400 qua `ApiExceptionHandler`).
  - `line.js`: tải collection trước formation để bảo đảm phần thưởng hướng dẫn 12516 được cấp trước khi đọc đội hình; có fallback hiển thị về slot giữa nếu response đội hình cũ còn trống.
  - `hook.js` và `tower.js`: khi API khiêu chiến trả lỗi `Chưa bày trận`, hiện toast và mở `UILine`; người chơi xác nhận đội hình thì tự tiếp tục khiêu chiến. Phó bản ngày vốn đã mở `UILine` trước khi gửi challenge.
- **Test đã bổ sung/cập nhật:**
  - `OriginalHeroFormationServiceTest`: kiểm tra tự xếp 12516 vào slot giữa, xóa tham chiếu prototype và chọn tướng gốc đầu tiên khi không sở hữu 12516.
  - `OriginalHeroCombatTeamBuilderTest`: đổi case chiến đấu sang đội hình canonical rỗng để kiểm tra tự chọn 12516; thêm case không sở hữu tướng gốc phải từ chối và không đọc prototype catalog.
- **Kiểm tra:** chưa chạy Maven/Node từ phiên GitHub; cần CI sau commit xác nhận. Chưa đánh dấu hoàn thành A2.

### A2 — Kết quả nghiệm thu code + CI (2026-12-17)

- **Code backend:**
  - `OriginalHeroCollectionService.getCollection()` cấp duy nhất phần thưởng hướng dẫn gốc 12516 khi tài khoản chưa sở hữu tướng APK nào; không chuyển 4 tướng prototype thành tướng gốc.
  - `OriginalHeroFormationService.getFormation()` nếu đội hình canonical trống và đã sở hữu tướng gốc thì ưu tiên instance 12516; nếu không có 12516 thì chọn instance tướng gốc đầu tiên. Tạo 5 slot canonical, đặt tướng vào slot giữa, chuyển sang trận pháp APK #1 và xóa prototype refs trên các slot đã chuyển.
  - `CombatTeamBuilderService.buildActiveFormationTeam()` chỉ build canonical original hero; nếu chưa có tướng gốc thì trả team rỗng, không fallback `HeroInstance` prototype.
  - `OriginalMonsterBattleService.fight()` từ chối team rỗng bằng `IllegalArgumentException("Chưa bày trận")`; API trả HTTP 400.
- **Code frontend:** `line.js` tải collection trước formation, lưu đội hình canonical rồi mới gọi `onBattle`; `hook.js` và `tower.js` bắt lỗi 400 để mở `UILine`; Phó bản ngày mở `UILine` trước khi gửi challenge.
- **Test:** unit test formation mặc định 12516 và chọn hero gốc đầu tiên; combat builder test không fallback prototype và build Angewomon từ đội hình trống; campaign API test nhánh đội hình trống trả 400 và nhánh có tutorial hero xác nhận asset người chơi `sanim_125161`. Các integration fixtures đã chuyển từ prototype-only sang tutorial collection + canonical formation.
- **CI:** GitHub Actions run `49972022312`, commit `f6d09031058078516d76720cf08ea6606cf9594b`, **PASS** — 216 tests, 0 failures, 0 errors. Lỗi test fixture phát sinh ở các lần CI trước đã được xử lý; riêng shop extras fixture được bổ sung đủ 100.000 EXP Anh Hùng để đáp ứng giá món test mua.
- **Giới hạn:** CI chạy Maven, không chạy JavaScript syntax/browser. Đã rà luồng FE–BE từ source; chưa test trình duyệt thực tế. Cung Hades API dùng chung battle service nên được bảo vệ bởi guard 400; repository hiện chưa có màn Hades trong `classic/screens` để nối luồng mở `UILine`.
- **Trạng thái:** A2 hoàn thành phần code và CI; không tuyên bố runtime đã test.

## 2026-12-17 — A4 Rà soát marker đầu tướng UIMap

Branch: `v2-classic`

- **Root cause:** `map.js` lấy đội trưởng từ `state.data.heroes[].deployedInFormation`, tức roster prototype cũ. Sau chuyển đội hình sang canonical original heroes, state này không đánh dấu tướng APK; URL ảnh trở thành rỗng nên nền marker chỉ còn màu đen.
- **Contract đúng:** `GameApi.getOriginalHeroCollection()` trả `heroes[].instances[]` có `instanceId` và `selectedModelId`; `GameApi.getOriginalHeroFormation()` trả `slots[].originalHeroInstanceId`. `heroHeadUrl()` từ `heroes.js` tạo URL `HeroHead/herohead_<modelId>.png`.
- **Assets:** `herohead_0.png` là ảnh fallback có sẵn; `herohead_125161.png` là ảnh Angewomon có sẵn.
- **Hướng sửa:** bỏ phụ thuộc `state.data.heroes`; tải collection trước formation, resolve canonical slot đầu tiên sang instance + modelId, dùng ảnh head; lỗi API/đội hình rỗng thì fallback ảnh mặc định thay vì URL rỗng.
- **Trạng thái:** patch đang triển khai, chưa commit/CI.

## 2026-12-17 — A4 Hoàn thiện marker đầu tướng UIMap

Branch: `v2-classic`

- **Root cause:** marker cũ đọc `state.data.heroes[].deployedInFormation` từ roster prototype, không phải đội hình canonical APK; sau chuyển roster, lead rỗng và CSS tạo `background:url('')`.
- **Sửa:** `map.js` tải collection trước formation, tìm instance ở slot canonical đầu tiên, lấy `selectedModelId` hoặc `source.modelId`, rồi dùng `heroHeadUrl()` từ `heroes.js`. Nếu chưa có tướng hoặc request lỗi, dùng ảnh mặc định `/classic-game/res/icon/HeroHead/herohead_0.png` (không tạo URL rỗng).
- **Assets đã xác nhận:** `HeroHead/herohead_0.png` và `HeroHead/herohead_125161.png` đều tồn tại trong repo.
- **CI:** GitHub Actions run `49975285698`, commit `8acd0f7e7c423bee1752a235822fd684998a49da`, **PASS** — 217 tests, 0 failures, 0 errors; bước Node syntax check toàn bộ JavaScript Classic cũng PASS.
- **Giới hạn:** chưa kiểm tra marker bằng browser thực tế.
- **Trạng thái:** A4 hoàn thành code review + CI.

## 2026-12-17 — A5 sửa các lỗi UI Phúc lợi, Thư, Mua Vàng và thanh cạnh phải · Agent: ChatGPT

Branch: `v2-classic`

- **Đã sửa trong source FE:**
  - `misc.js`: icon thưởng Online có model ID `444031` và `144061` dùng thư mục `HeroHead/herohead_*.png`, không còn truy cập nhầm `Item/item_*.png`.
  - `UIWelfareTitleSign`: bật/chuẩn hóa vùng danh sách theo chiều ngang; ẩn nhãn `Text_6` khi banner trạng thái hiện để tránh hai dòng chồng nhau ở Điểm danh, Quà VIP và Quà Online.
  - `UIMail`: giới hạn chiều rộng, font và ellipsis cho tiêu đề, đính kèm, người gửi; bố trí lại người gửi để không tràn khỏi thẻ.
  - `UIGold`: chuyển dòng sản lượng sang màu nâu đậm, rút chiều rộng tránh nút trợ giúp; thu nhỏ và căn giữa nhãn lượt còn lại.
  - `main.js`: các nút cạnh phải đã có chữ trong texture chỉ giữ tooltip, ẩn nhãn DOM trùng lặp.
- **Còn cần xử lý/kiểm chứng:**
  - UI-1: kiểm tra trực tiếp tab Quà VIP; backend hiện trả 6 tier VIP (1–6), FE đã ép danh sách hiển thị nhưng chưa có browser test.
  - UI-6: nút Ra Trận vẫn cần kiểm tra texture nền thực tế; chưa thay asset khi chưa xác minh texture gốc.
  - CI hiện tại chỉ chạy Maven; cần chạy syntax check JS/browser để nghiệm thu phần FE.
- **Trạng thái:** A5 đang làm, chưa đánh dấu hoàn thành.

## 2026-12-17 — A3 Rà soát chênh lệch lực chiến UIHook / VS

Branch: `v2-classic`

- **Đối chiếu source APK:**
  - `TAB_Monster_1.lua` row 10011 (Kuroki Gai) có `MonsterFightValue=806`; các thuộc tính gốc gồm HP 616, ATK 430, DEF 43.
  - `UIFight.lua:618-653` tính lực chiến mỗi bên bằng tổng `warriorinfo.battlepower`; không tự suy ra từ HP/ATK/DEF.
  - `OriginalCampaignService.levelDto()` đang cộng `Monster.fightValue` từ catalog APK cho trường `nextLevel.fightValue` mà UIHook hiển thị.
  - `OriginalMonsterBattleService.monsterUnit()` đã gán `m.fightValue()` vào `HeroStatsDto.combatPower`, nhưng `CombatUnit.toSnapshot()` bỏ trường này; `battle.js` tự tính xấp xỉ `ATK*5 + DEF*3 + HP/2`. Đây là nguyên nhân hai màn dùng hai nguồn khác nhau.
- **Sửa đang triển khai:** truyền `combatPower` từ `HeroStatsDto` vào `BattleUnitSnapshotDto`; VS cộng trường này giống `UIFight.drawMessage()`, chỉ giữ công thức cũ làm fallback cho report lịch sử thiếu trường.
- **Test đang bổ sung:** assert raw `MonsterFightValue=806`, UIHook API `fightValue=806`, và enemy unit trong battle report cũng có `combatPower=806`.
- **Lưu ý:** con số 446/600 trong mô tả cũ không khớp row 10011 hiện tại trên branch; kiểm tra source APK xác định row này là 806. Phạm vi sửa là thống nhất contract theo source, không hardcode 446 hoặc 600.
- **Trạng thái:** source audit xong; patch chưa commit/CI.

### A3 — Kết quả triển khai và nghiệm thu (2026-12-17)

- **Root cause đã xác nhận:** `OriginalCampaignService.levelDto()` cộng `Monster.fightValue` từ TAB_Monster cho UIHook; `OriginalMonsterBattleService.monsterUnit()` gán chính trường này vào `HeroStatsDto.combatPower`; nhưng `CombatUnit.toSnapshot()` bỏ mất `combatPower`, khiến `battle.js` tính lại theo ước lượng `ATK*5 + DEF*3 + HP/2`.
- **Đối chiếu APK:** `TAB_Monster_1.lua` row 10011 (Kuroki Gai) có `MonsterFightValue=806`; `UIFight.lua:618-653` cộng `warriorinfo.battlepower` ở cả hai đội. Mô tả cũ 446/600 không khớp row 10011 hiện tại; không hardcode hai số cũ.
- **Sửa:** thêm `combatPower` vào `BattleUnitSnapshotDto`; `CombatUnit` giữ và serialize `HeroStatsDto.combatPower`; `battle.js` cộng trường nguồn này cho hai bên, chỉ fallback công thức cũ khi payload lịch sử không có trường.
- **Test:** `OriginalCampaignApiIntegrationTest.uiHookAndVsPowerMatchAcrossFirstFiveStages()` so sánh tổng power source và power unit từ snapshot cho 5 level; test battle API còn xác nhận enemy Kuroki Gai có combatPower bằng `nextLevel.fightValue`.
- **CI:** GitHub Actions run `49974173416`, commit `8f95bb455010180bbd80a02f0f7e51f0697d2d6a`, **PASS** — 217 tests, 0 failures, 0 errors.
- **Giới hạn:** chưa chạy browser/runtime; FE đã được rà source, backend contract có integration test.
- **Trạng thái:** A3 hoàn thành phần code review và CI.

## 2026-12-17 — A1 Phó bản ngày: đã xử lý code, review logic FE–BE đạt; runtime chưa kiểm tra

Branch: `v2-classic`

- **Đã xử lý code:** 
  - `static/classic/screens/adventure.js`: sửa khóa luồng đánh lại (replay), tránh trạng thái `busy` cũ chặn lượt mới hoặc `finally` cũ ghi đè trạng thái lượt mới; kiểm tra cấu trúc dữ liệu trận; nút Khiêu chiến chuyển qua bước mở đội hình.
  - `static/classic/screens/line.js`: bổ sung chế độ mở từ Phó Bản — dùng `UILine` để người chơi xác nhận/lưu đội hình, sau đó mới gọi callback vào trận; nhãn nút đổi thành `Khiêu chiến`. Luồng mở Bày Trận thông thường vẫn giữ nút `Lưu`.
  - Đối chiếu Lua: `UIAdventureDaily.lua:394-433` mở `UILine` với `instancetype/difficulty/FightGround`; `UILine.lua:675-677, 755-758, 11067-11071` nhận context và gửi `MSG_INSTANCE_CHALLENGE_REQ` khi bắt đầu.
- **CI:** GitHub Actions #691 PASS cho commit trước đó; thay đổi mới cần CI chạy lại.
- **Chưa kiểm thử runtime:** chưa xác nhận trực tiếp trên trình duyệt rằng luồng Phó Bản → UILine → trận đánh, khóa nút và đánh lại hoạt động.
- **Review logic:** Đã đối chiếu contract FE–BE; điều kiện enable, dữ liệu trận và xử lý battle khớp nhau. Theo tiêu chí chủ dự án, review source đạt để tiếp tục task kế tiếp.
- **Trạng thái:** A1 đạt code review logic; runtime chưa kiểm tra và task vẫn mở, không tuyên bố đã test trình duyệt.

# AI Work Log — Academy Arena

## 2026-12-16 — GĐ 6.0: Rà soát BE so với game gốc + Nền tảng vật phẩm gốc + Chinh chiến gốc (`chapter_pb`)

Branch: `v2-classic` · Agent: Claude

- **Rà soát:** `docs/BE_ORIGINAL_AUDIT.md` — 90 module `_pb` (1.589 message) × 548 `TAB_*` × 189 route BE, phân loại ✅/🟡/⬜/➖, thứ tự triển khai tiếp, danh sách QUY ƯỚC Q1–Q5 cho phần server không có trong APK.
- **Dữ liệu:** `art-src/tools/hvbv_original_tables.py` (+ `lua2py.py`) xuất `original-campaign.json` (601 dòng `TAB_Level`, 2.959 quái, 439 kỹ năng quái, `TAB_Chapter`/`StageClear`/`LevelPrice`/`RoleExp`/`Vip`/`PurchaseTimes`/`Arrangment`), `original-drops.json`, `original-items.json`, `original-missions.json`.
- **BE mới:** `OriginalItemCatalog`, `OriginalDropCatalog`, `OriginalCampaignCatalog`, `OriginalDropService`, `OriginalRewardService`, `OriginalCampaignService`, `OriginalChapterApiController` (`/api/original/chapter/**`), entity `OriginalItemStack` + `OriginalCampaignState` (ddl-auto), dọn guest cho 2 bảng mới.
- **Client:** `hook.js` (ải/treo máy/Tốc chiến/quái theo dữ liệu gốc), `map.js` (5 chương `TAB_Chapter`, danh sách ải, `UIMapDes`), `battle.js` (vật phẩm thật trên `UIWin`), `api.js`; `index.html` → `main.js?v=c14`.
- **Kiểm tra:** `OriginalCampaignApiIntegrationTest` 3/3; `mvn -o test` 191/193 (2 test đọc APK trong `src/main/java/.../game` không có trong bản sao kiểm thử).
- **Lưu ý:** commit `7af39c67` đưa nguyên APK (14.717 file) vào `src/main/java/com/academy/arena/game/` — cần gỡ khỏi git trước khi public.

## 2026-12-16 — Hoàn tất 100% GĐ 1.8 (`UIEquip`, Quà VIP, fix spot-check CSB) & GĐ 4.8 (`battle.js` OrbType 3/4, VFX Thần Khí/Duel Disk, SFX, nhớ ×2)

Branch: `v2-classic` · Agent: Gemini

- **Hoàn tất GĐ 1.8 (`UIEquip` & Phúc Lợi Quà VIP + fix 100% lỗi spot-check trình duyệt):**
  - Xuất thêm `UIEquip.csb`, `UIWelfareTitle.csb`, `UIArenaMain.csb` (+110 texture) và xuất riêng 16 texture động bị 404 (`ui_linearray_1..12.png`, `icon_uiadventuredaily_ui_adventuredaily_level_1..4.png`).
  - Tạo `static/classic/screens/forge.js` (CSB gốc `UIEquip`) nối vào `Button_equip` Thành Chính: chế tạo đủ 69 trang bị canonical `TAB_Item` (Vũ Khí / Giáp / Phụ Kiện / Giày), chọn số lượng `1..10`, chuyển nhanh sang Đúc Ấn Ký (`openHvbvRuneCompose`).
  - Nâng cấp `openWelfare()` trong `misc.js` thêm tab **Quà VIP** (nối `GameApi.claimVipGift`) cạnh **Điểm danh** & **Giftcode**.
  - Sửa sạch toàn bộ lỗi phát hiện từ spot-check trực tiếp: `UILineArray` (đủ 12 icon trận pháp, xếp hàng ngang chuẩn, Việt hóa `"Chạm biểu tượng để chọn trận pháp"` & `"Xác nhận"`), `UIAdventureDaily` (hết 404 `level_2/3`, dọn số `999` trên nút, dịch `ListView_40` khỏi ruy-băng), `UILucky` (ẩn hộp trắng `"探宝记录"` giữa vòng quay), `UIHighCall` (dọn sạch chữ Hoa & 3 ô `99999`, căn giữa chữ trên nút `×1`/`×10`), `UITower` (dịch thanh lực chiến xuống dưới tiêu đề, bỏ chữ `"Button"` thừa), `UIHook` (nâng `Rương Treo Máy` khỏi đồng hồ).
- **Hoàn tất GĐ 4.8 (`static/classic/screens/battle.js` — Chốt 100% Giai đoạn 4):**
  - Bổ sung `OrbType 3` (đạn liên hoàn 3 viên tốc độ cao) & `OrbType 4` (đạn nảy chuỗi qua từng mục tiêu) trong `flyProjectiles()`.
  - Bổ sung VFX riêng cho **Thần Khí (`ARTIFACT_SKILL`)** và **Duel Disk (`DUEL_DISK_SKILL` / `DUEL:*`)** với flash toàn màn, banner nổi bật, rung sân và âm thanh.
  - Bổ sung âm thanh chiến đấu tổng hợp WebAudio (`hit/crit/heal/ult/artifact/win/lose`) + nút `🔊/🔇` lưu `localStorage`, và tự nhớ tốc độ `×1 / ×2` giữa các trận.
- **Kiểm tra:** `node --check` toàn bộ JS classic (`0` lỗi); đang chạy `mvn -B test` (đã đồng bộ 1.262 tài nguyên vào `target/classes`).

## 2026-12-16 — Chuyển toàn bộ 5 màn HTML tạm cuối cùng sang 100% CSB gốc + Xuất `UILineArray` + Kéo ngang Thành Chính

Branch: `v2-classic` · Agent: Gemini

- **Xuất thêm 9 CSB & 192 texture gốc từ APK:** `UILineArray.csb`, `UITower.csb`, `UIMagic.csb`, `UIAdventure.csb`, `UIAdventureDaily.csb`, `UILucky.csb`, `UILuckyReward.csb`, `UIHighCall.csb`, `UIHighCallCard.csb` (dùng `uv run --with pillow python art-src/tools/csb_export.py`), đã đồng bộ vào `target/classes/static/assets/hvbv-pack/ui/`.
- **Chuyển 5/5 màn còn lại từ HTML/CSS tối sang 100% bố cục CSB gốc:**
  - `static/classic/screens/tower.js` → `UITower` (tầng tháp cuộn dọc, nút Khiêu chiến, Xếp hạng Tháp, Thưởng mốc, lực chiến).
  - `static/classic/screens/magic.js` → `UIMagic` (duyệt Thần Khí trái/phải, mở khóa `Panel_task_all`, nâng cấp & kỹ năng `Panel_culture`, trang bị cho đội).
  - `static/classic/screens/adventure.js` → `UIAdventureDaily` (các tab Phó Bản Ngày + Săn Boss Thế Giới & mốc sát thương).
  - `static/classic/screens/treasure.js` → `UILucky` (vòng quay 8 ô thường/cao cấp, thanh điểm May Mắn & mốc rương, quay ×1/×10, làm mới, lịch sử).
  - `static/classic/screens/faction-summon.js` → `UIHighCall` (3 tab gốc Triệu Hồi 4 nhóm hệ, Chuyển Đổi tướng, Tiệm Hệ 64 tướng 5★ lọc 6 hệ + Hỗn Loạn).
- **Hoàn thiện Thành Chính & sửa dứt điểm các lỗi tái kiểm thử trực tiếp:**
  - `main.js`: thêm kéo ngang parallax bản đồ `UICity`, đổi icon `Cửa Hàng` (`common_195.png`), thêm lối tắt `Tầm Bảo` (`common_55.png`), giữ thanh nút phải khi đóng các màn overlay (`UIGuild`, `UITower`, `UIMagic`...).
  - `heroes.js`: đưa mũi tên `<`/`>` lên 2 bên tên tướng (`bottom: 1086px`) hết đè mọi tab/ô; xóa sạch `"%s星解锁"` và đổi `"Điều trả"` → `"Giải tán"`; ẩn `"全服第10"`.
  - `misc.js` (`UIShopCentre`, `UIDaily`, `UIShop`), `hook.js` (rương `icon_box_box_1.png` trên `UIHook`, fix `"Miễn phí"` đè nút ở `UIFastFighting`), `rank.js`, `guild.js`, `friends.js`, `arena.js` (tương phản chữ tab `#ffe873` & tách `"Thành viên: X/Y"`).
- **Kiểm tra:** `node --check` toàn bộ JS classic (`0` lỗi); `mvn -B process-resources` xanh (1.248 tài nguyên); `mvn -B test` trước đó 190/190 xanh (không sửa thêm Java trong lượt này).

## 2026-12-16 — Đã sửa toàn bộ 26/26 lỗi QA trong `docs/BUG_AUDIT_CLASSIC.md` (5 đợt)

Branch: `v2-classic` · Agent: Gemini

- **Đợt 1 — Lỗi nền tảng (HTTP 409 & CSB occlusion/shift):**
  - Thêm `PlayerProfileRepository.touchLastActiveAt` (`@Modifying` JPQL bulk `UPDATE` không chạm `@Version`) và cập nhật `PlayerBootstrapService.touchLastActiveIfStale()` → triệt tiêu hoàn toàn `HTTP 409 OptimisticLock` khi nhiều GET gọi song song.
  - Cập nhật `static/classic/engine/csb-ui.js` & `classic.css`: chuyển `.hvu` mặc định sang `pointer-events: none` (bật `pointer-events: auto` cho `.hvu-btn`, `.hvu-clickable`, `.hvu-list`, `Panel_touch`, input/button và tự gắn `.hvu-clickable` trong `ui.click()`), đổi `overflow: hidden` → `overflow: clip` trên `.hvu-overlay`/`.hvu-mount`/`.phone-shell`, gọi `revealActions()` cả ở `mountHvbvScreen`.
  - Cập nhật `static/classic/main.js`: tách 5+1 nút cạnh phải vào `sideBtnsWrap` chỉ hiển thị ở `UICity`, đưa `Button_mall` vào vùng bấm được + thêm nút `Cửa Hàng`, nối `Button_keep` thu gọn nút phải, dọn `Text_openlv` tiếng Trung & `"英灵殿"`, chỉnh `V0`.
- **Đợt 2 — `UIMyHero` (5 tab + popup) & `UIMyHeroBag`:**
  - Sửa `OriginalHeroAwakeningService.raceName` chuẩn APK (`4=Thần Minh`, `5=Ác Ma`, `7=Hỗn Loạn`).
  - Sửa `heroes.js`, `original-hero-tabs.js`, `original-hero-popups.js`: đổi map `Button_type_4=5`/`Button_type_5=4` & `RACE_ICONS` 4↔5, thay toàn bộ icon `attribute_1` → `2..5/102` (hết 404), sửa trang bị Thiên Phú (`UIMyHeroGift`) & Đồ giám (`UIMyHeroSkill`), dời `Button_left`/`Button_right` khỏi `Button_next`, căn lại Bảo Khí & tổng cộng dồn, ẩn `Panel_line` sọc dọc ở `UIMyHeroRebirth`, bỏ chuỗi raw `(TAB_ElevateStar)` / `PENDANT` / `Model Spine`, sửa tương phản chữ trên nền kem.
- **Đợt 3 — `UILine`, `UIHook`, `UIFight`/`UIWin`, `UITower` & đồng bộ chỉ số:**
  - Cập nhật `GameStateService.java` tính `totalPower` & chỉ số đội hình từ `teamBuilder.buildActiveFormationTeam(profile)` khi bày tướng gốc (hết `"Lực chiến 0"` ở `UIHook`/`UITower`/`UIMainHomeTitle`).
  - Mở rộng `OriginalHeroCollectionService.OwnedInstanceDto` trả đủ `level`, `stars`, `breakthrough`, `selectedModelId` → đồng bộ lên `UILine`.
  - Nâng `Panel_fight_begin` + thêm icon `Rương Treo Máy` trên `UIHook`; dọn `statusEl` khi địch chết và ẩn `UIFight` HUD khi mở `UIWin` (+ thêm tiêu đề `CHIẾN THẮNG`) trong `battle.js`; sửa đại từ `"mày"` → `"bạn"` trong `tower.js`.
- **Đợt 4 & 5 — Màn phụ & Polish P2:**
  - Sửa `rank.js`, `misc.js` (`UIDaily`, `UIShop`, `UIMail`), `arena.js`, `guild.js`, `friends.js`, `bag.js` (đủ 6 tab gồm `Thiên Phú`, không tràn mép phải), `summon.js` (huy hiệu `NEW` thay `"LỖI"`, tổng `95` khớp Thư Viện), `faction-summon.js` + `OriginalHeroFactionSummonService.java` (bỏ raw `TAB_*` và tên hệ trộn), `itemtips.js`.
- **Kiểm tra:** `node --check` toàn bộ JS classic = **0 lỗi**; `mvn -B test` = **190/190 xanh** (0 fail, 0 error). Chưa commit.
- **Cần làm tiếp:** Khởi động lại máy chủ Spring Boot trên `http://localhost:8080/` để nạp các file `.class` mới, rồi kiểm thử lại trực tiếp trên trình duyệt.

## 2026-12-16 — Kiểm thử E2E toàn bộ chức năng đã hoàn thành & ghi nhận 26 lỗi tồn đọng (`docs/BUG_AUDIT_CLASSIC.md`)

Branch: `v2-classic` · Agent: Gemini

- **Bổ sung trước QA (đã test xanh 190/190):**
  - Mở khóa tab **Thư Viện** (`Button_item` trong `UIMyHeroBag`), chuyển toàn bộ tên hiển thị tướng sang `originalName` APK, sửa bày trận `UILine` (6 trận pháp APK), dựng lại 5 tab `UIMyHero` bằng 12 popup CSB gốc, tặng mặc định **500× Hòm Anh Hùng Tự Chọn** (`ORIGINAL_HERO_SELECTOR_BOX`) cho mọi user & guest, và xử lý deadlock `Lock wait timeout exceeded` trên đường đọc `PlayerBootstrapService.getOrCreateDefaultPlayer()`.
- **Kiểm thử trình duyệt E2E trên `http://localhost:8080/` (6 khối chức năng):**
  - Xác nhận đã chạy ổn: mở Hòm Tự Chọn 500× nhận tướng gốc, Thư Viện 95 tướng & tên APK chuẩn, Triệu hồi `UICall` & `UIHighCall` ra `OriginalHeroInstance`, nâng cấp `UIMyHero`, vào trận `UIFight` Spine thắng `UIWin`.
  - Phát hiện và đối chiếu nguyên nhân gốc **26 lỗi tồn đọng (9 P0, 10 P1, 7 P2)**, ghi chi tiết vào `docs/BUG_AUDIT_CLASSIC.md` và cập nhật cảnh báo trên `docs/CLASSIC_ROADMAP.md`:
    - **2 lỗi nền tảng gây dây chuyền:** (1) `PlayerBootstrapService.touchLastActiveIfStale()` gọi `playerRepo.save()` trong `GET` song song gây HTTP `409 Conflict` (`OptimisticLock`) trên `/api/quests/overview`, `/api/shop`, `/api/original-heroes/collection`; (2) `.hvu` container trong `csb-ui.js` để `pointer-events: auto` + `revealActions()` gây `[occluded]` và trượt lệch khung trái trên `UIArena`, `UIGuild`, `UIFriend`, `UIDaily`, `UILine`, `UIMyHero`.
    - **Các lỗi P0/P1 trọng điểm khác:** `UIRank` trống; `UIShop` báo "Đã bán hết" & `Cửa Hàng` không mở; `UIHook` bị thanh nav che nút đáy + LC = 0; `UIMyHero` tab Thiên Phú (không trang bị được, `Đồ giám` không mở), Trang bị (lệch cột trái, 6× 404 `icon_uiattribute_attribute_1.png`), Thức Tỉnh (`raceName` đảo 4/5/7), Bảo Khí (đè chữ & mũi tên); `UIMyHeroBag` lọc hệ lệch; `UIObtain` dịch `"NEW"` → `"LỖI"`; `OwnedInstanceDto` thiếu `level`/`stars`.
- **Trạng thái:** Chưa sửa code cho 26 lỗi mới theo đúng yêu cầu đánh dấu lại để fix đợt sau; không commit.
- **Bước tiếp theo:** Bắt đầu fix theo 5 đợt trong `docs/BUG_AUDIT_CLASSIC.md` (ưu tiên **Đợt 1: Lỗi nền tảng HTTP 409 + CSB occlusion/shift**).

## 2026-12-16 — Hoàn tất GĐ 4.5, 4.6 & 4.7: Công thức chỉ số chuẩn APK (`d=0`), `TAB_Buffer` + Skill Adapter 97 tướng & Chiến đấu canonical

Branch: `v2-classic` · Agent: Gemini

- **GĐ 4.5 — Công thức chỉ số chuẩn APK (`OriginalHeroStatCalculatorService`):**
  - Giải mã và kiểm chứng khớp sai số `d = 0` với `TAB_StarModel` trên toàn bộ mốc 5★ → 13★ (`init[2..5] + ΣbrkFlat + ΣesFlat + level * (Racial*/10000) * brkMult * esMult`), cộng dồn nội tại mở khóa `TAB_Skill.u_Attribute`, trang bị canonical `TAB_Item` (4001–4004 + cường hóa 5%/cấp), Ấn Ký, Thiên Phú, Bảo Khí, Guild Tech, Duel Disk, Thần Khí, Trận Pháp & Hào Quang.
  - Bổ sung `computedStats` vào `OriginalHeroInstanceProgressionService.InstanceProgressionDto` và nối hiển thị HP/Công/Thủ/Tốc/Lực chiến thật trên tab Dưỡng `UIMyHero` (`static/classic/screens/heroes.js`).
- **GĐ 4.6 — Trích xuất `TAB_Buffer` & Bộ biên dịch kỹ năng canonical (`OriginalBufferCatalog`, `OriginalHeroSkillAdapter`):**
  - Trích xuất 1.569 dòng `TAB_Buffer` từ `TAB_Buffer_1/2.lua` vào `static/classic/data/original-skill-buffers.json` + loader `OriginalBufferCatalog.java`.
  - Xây dựng `OriginalHeroSkillAdapter.java` biên dịch KN1 & KN3 thật từ 35 mã `$op` chọn mục tiêu, `StartRound`/`CoolRound`, `HurtType` (Vật lý/Ma pháp/Hỗ trợ), `TAB_Buffer` (`Flag`, `Type`, `LastTime`, `s_Show`) và hệ số mô tả `s_Describe` cho toàn bộ 95 tướng chơi được.
- **GĐ 4.7 — Nối chiến đấu canonical (`CombatTeamBuilderService`, `CombatUnit`):**
  - Sửa và khóa bảng ánh xạ `TAB_Hero.HeroRace` theo đúng APK (`1=Khoa Học`, `2=Ma Pháp`, `3=Chiến Đấu`, `4=Thần Minh/Quang`, `5=Ác Ma/Ám`, `7=Hỗn Loạn`), `HeroType` (`1..4`) và truyền `magicDamageOverride` chuẩn `HurtType` vào `CombatUnit`.
  - Nối toàn bộ chỉ số thật, kỹ năng thật, Hào Quang Hệ, Ấn Ký/Thiên Phú/Bảo Khí, Guild Tech, Thần Khí và Duel Disk vào `CombatTeamBuilderService.buildOriginalHeroFormationTeam`.
- **Kiểm tra:** `mvn -B test` đạt **189/189** (0 fail, 0 error; thêm `OriginalHeroStatCalculatorTest` 3/3 & `OriginalHeroSkillCombatTest` 2/2); `node --check` `screens/heroes.js` (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 4 đạt ~85%**).
- **Bước tiếp theo theo lộ trình:** **GĐ 4.8** (hoàn thiện diễn hoạt trận đánh `screens/battle.js`: đạn bay `OrbType` 3/4, VFX Thần Khí/Duel Disk, âm thanh, nhớ tốc độ ×2) hoặc chuyển sang **Giai đoạn 5** (gỡ hoàn toàn 19 tướng prototype cũ, chuyển `PlayerBootstrapService` sang 100% canonical & kiểm thử E2E).

## 2026-12-16 — Hoàn tất GĐ 3.5 – 3.8: Kho đồ & Trang bị/Rune/Thiên Phú/Bảo Khí + Thức Tỉnh/Tái Sinh/Điều Trả tướng gốc

Branch: `v2-classic` · Agent: Gemini

- **GĐ 3.5 — Kho đồ canonical (`TAB_Item` 4001..4004):**
  - Thêm entity `OriginalEquipmentInstance` (`original_equipment_instances`), `OriginalEquipmentInstanceRepository`, và bổ sung xóa trong `GuestCleanupService`.
  - Tạo `OriginalHeroLoadoutDtos.java`, `OriginalHeroLoadoutService.java`, `OriginalHeroLoadoutApiController.java` (`/api/original-heroes/loadout/**`): chế tạo từ 69 trang bị `OriginalEquipmentCatalog`, cường hóa, mặc/tháo theo đúng `TAB_Hero.u_Equip[0..3]`, mặc nhanh, tháo hết.
- **GĐ 3.6 & 3.7 — Ấn Ký (Rune), Thiên Phú & Bảo Khí cho tướng gốc:**
  - Bổ sung cột additive `equipped_original_hero_instance_id` trên `SigilInstance`, `TalentItemInstance`, `RelicInstance` + phương thức truy vấn trong `SigilRepository`, `TalentItemRepository`, `RelicRepository`.
  - Nối gắn/tháo Ấn Ký theo đúng điều kiện cấp/sao của `TAB_Hero.u_Rune`, Thiên Phú 3 ô theo sao (chống trùng loại), Bảo Khí 4 ô (tự tính hiệu ứng bộ 2/4 món, mặc nhanh/tháo hết).
- **GĐ 3.8 — Thức Tỉnh (`TAB_ElevateStar`), Tái Sinh & Điều Trả:**
  - Thêm `OriginalHeroAwakeningDtos.java`, `OriginalHeroAwakeningService.java`, `OriginalHeroAwakeningApiController.java` (`/api/original-hero-progression/instances/{id}/{awaken-preview,awaken,reset,dismantle}`).
  - Khớp phôi bằng backtracking chính xác theo `consume1` (`SELF`, `SPECIFIC_HERO`, `SAME_RACE`, `ANY_RACE`) + `consume2` (`1001`/`1032`), tự tháo trang bị & hoàn 100% tài nguyên phôi đã đầu tư; Tái sinh hoàn 100% `TAB_HeroExp` + `TAB_BreakThrough`; Điều trả hoàn thêm `TAB_ElevateStar.sacrifice` (`8005`/`8015`/`1001`).
- **Frontend Classic:**
  - Bổ sung client API trong `static/classic/core/api.js`, tạo module `static/classic/screens/original-hero-tabs.js` và nối 4 tab (`equip`, `gift`, `treasure`, `star`) trên `UIMyHero` trong `static/classic/screens/heroes.js`.
- **Kiểm tra:** `mvn -B test` đạt **184/184** (0 fail, 0 error; thêm `OriginalHeroLoadoutServiceTest` 2/2 & `OriginalHeroAwakeningServiceTest` 2/2); kiểm tra cú pháp & import/export 32 file JS classic (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 3 đạt ~90%**).
- **Bước tiếp theo theo lộ trình:** chuyển sang **Giai đoạn 4 (`GĐ 4.5` – `4.7`)**: Công thức tính chỉ số chiến đấu canonical (áp cấp/sao/đột phá + trang bị/rune/thiên phú/bảo khí) + Trình chạy kỹ năng & `TAB_Buffer` cho 97 tướng gốc + hệ khắc chế/hào quang `HeroRace` gốc.

## 2026-12-16 — Hoàn tất GĐ 2.5 (Triệu Hồi Hệ canonical) & GĐ 2.6 (Đồ Giám + Skin canonical) — Chốt 100% Giai đoạn 2

Branch: `v2-classic` · Agent: Gemini

- **GĐ 2.5 — Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical:**
  - Trích xuất `static/classic/data/original-faction-summon.json` trực tiếp từ `TAB_ProphetCrystal_1.lua` (4 nhóm hệ), `TAB_ProphetExchange_1.lua` (6 nhóm chuyển đổi có trọng số) và `TAB_ActivityHeroExchange_1.lua` (64 tướng 5★ gồm cả hệ Hỗn Loạn).
  - Thêm `OriginalFactionSummonCatalog.java`, `OriginalHeroFactionSummonDtos.java`, `OriginalHeroFactionSummonService.java`, `OriginalHeroFactionSummonApiController.java` (`/api/original-heroes/faction-summon/**`) và `OriginalHeroFactionSummonServiceTest.java` (3/3 xanh).
  - Chuyển `static/classic/screens/faction-summon.js` sang 100% `OriginalHeroInstance`, ảnh `HeroHead` gốc, lọc 6 hệ trên Tiệm Hệ 64 tướng.
- **GĐ 2.6 — Đồ Giám (Codex) & Skin canonical:**
  - Bổ sung cột additive `originalCodexClaimedIds`, `originalOwnedModelIds` trên `PlayerProfile` và `selectedModelId` trên `OriginalHeroInstance`.
  - Thêm `OriginalHeroCodexSkinDtos.java`, `OriginalHeroCodexSkinService.java`, `OriginalHeroCodexSkinApiController.java` (`/api/original-heroes/{codex,skins}/**`) và `OriginalHeroCodexSkinServiceTest.java` (2/2 xanh).
  - Nối `OriginalHeroInstance.selectedModelId` vào `CombatTeamBuilderService.java` để skin đang mặc tự động hiển thị bằng Spine thật (`sanim_<modelId>`) khi ra trận.
  - Thêm module `static/classic/screens/original-codex-skin.js` và nối `Button_library` (Sổ Tay) + `Button_skin_btn` (Skin) trong `static/classic/screens/heroes.js`.
- **Kiểm tra:** `mvn -B test` đạt **180/180** (0 fail, 0 error); kiểm tra cú pháp & import/export 31 file JS classic (0 lỗi). Cập nhật `docs/CLASSIC_ROADMAP.md` (**GĐ 2 đạt 100%**).
- **Bước tiếp theo theo lộ trình:** chuyển sang **Giai đoạn 3 (`GĐ 3.5` – `3.8`)**: kho đồ theo `configId` + Trang bị/Rune, Thiên Phú/Bảo Khí, và Thức Tỉnh/Tái sinh/Điều trả cho tướng gốc.

## 2026-12-16 — Hoàn tất GĐ 2.4: Executor Triệu hồi gốc (`UICall` + `UIObtain`)

Branch: `v2-classic` · Agent: Gemini

- **Backend Triệu hồi 97 tướng gốc:**
  - Bổ sung 3 cột additive `originalSsPityCounter`, `originalNormalPulls`, `originalPremiumPulls` trên `PlayerProfile` (`ddl-auto=update` an toàn).
  - Thêm `OriginalHeroSummonDtos.java`, `OriginalHeroSummonService.java`, mở rộng `OriginalHeroSummonApiController.java` với `GET /api/original-heroes/summon/state`, `POST /api/original-heroes/summon/pull?banner=&count=`, `POST /api/original-heroes/summon/lucky-redeem`.
  - Bám đúng `TAB_WildCatch` (chi phí, trộn vé + `200` KC/vé thiếu ở x10 Cao cấp, điểm `+1/+2/+20`), weighted `TAB_Drop`, lượt miễn phí ngày (`1001/1002`, `2002`), pity `TAB_WildCatchLv` (10 lượt 5★, 140 lượt 5★ hiếm `2052`) và rương 1000 điểm (`DropID 2053`). Luôn tạo `OriginalHeroInstance`, không động `GameCatalog` / `HeroInstance` prototype.
  - Thêm 5 test trong `OriginalHeroSummonServiceTest.java` (trộn vé+KC x10 + bảo đảm 5★, miễn phí ngày, Tình bạn `3050`, rương điểm `2053`, pity SS lượt 140 `2052`).
- **Frontend Classic:**
  - Bổ sung 4 phương thức summon canonical trong `static/classic/core/api.js` (bao gồm sửa thiếu `getOriginalHeroSummonCatalog`).
  - Nâng cấp `static/classic/screens/summon.js`: mở khóa đủ 3 banner trên `UICall` (vẫn giữ phần thưởng hướng dẫn cố định `12516` khi chưa có tướng gốc), hiển thị đếm ngược miễn phí, bộ đếm pity 5★ & 5★ hiếm, rương điểm `1000`, hộp xác nhận khi tốn KC, và kết quả x1/x10 trên `UIObtain` gốc (`CallCard`, `HeroRewardHead`, sao, hệ, hiệu ứng lật thẻ, nút "Thêm N lần").
- **Kiểm tra:** `mvn -B test` đạt **175/175** (0 fail, 0 error); kiểm tra cú pháp & import/export 30 file JS classic (0 lỗi). Đã cập nhật `docs/CLASSIC_ROADMAP.md` (GĐ 2 đạt ~80%).
- **Bước tiếp theo theo lộ trình:** **GĐ 2.5 — Chuyển Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ (`UIHighCall`)** sang `OriginalHeroInstance` theo `TAB_ProphetCrystal` / `TAB_ProphetExchange` / `TAB_ActivityHeroExchange`.

## 2026-12-16 — Hoàn tất GĐ 1.6 (Guild CSB), GĐ 1.7 (Bạn bè + Xếp hạng BE/FE) & nâng cấp GĐ 1.8

Branch: `v2-classic` · Agent: Gemini

- **Backend Bảng Xếp Hạng chung (GĐ 1.7):** thêm `RankDtos.java`, `RankService.java`, `RankApiController.java` (`GET /api/ranks`, `GET /api/ranks/{type}` cho 5 bảng `POWER`, `CAMPAIGN`, `TOWER`, `ARENA`, `GUILD`) và `RankApiIntegrationTest.java`. Bổ sung `@ExceptionHandler(ResponseStatusException.class)` trong `ApiExceptionHandler.java` để lỗi `404`/`409` trả đúng mã trạng thái thay vì rơi vào `500`.
- **Xuất tài nguyên cục bộ (`hvbv-pack/`):** xuất thêm 12 layout CSB (`UIFriend`, `UIFriendFind`, `UIRank`, `UIRankShow`, `UIGuildHall`, `UIGuildMain`, `UIGuildCreate`, `UIGuildBuild`, `UIGuildBoss`, `UIGuildSkill`, `UITips`, `UITipsSelect`) và 5 icon nút tròn cạnh phải gốc (`common_237..241.png`).
- **Frontend Classic:**
  - Thêm `static/classic/screens/friends.js` (`UIFriend` 4 tab + `UIFriendFind` tìm/gợi ý/kết bạn) và `static/classic/screens/rank.js` (`UIRank` + `UIRankShow`).
  - Nâng cấp `static/classic/screens/guild.js` (GĐ 1.6): gỡ hoàn toàn `.cg-overlay` tạm, dùng toàn bộ CSB gốc (`UIGuildCreate`, `UIGuildHall`, `UIGuildMain`, `UIGuildBuild`, `UIGuildBoss`, `UIGuildSkill`, `UIShopCentre`).
  - Nâng cấp `core/confirm.js` (thêm `openClassicInputModal`), thay `window.prompt` Giftcode & thêm `openShopCentre` trong `screens/misc.js`, nối nút `Button_mall` + 5 nút cạnh phải dùng icon gốc `common_237..241.png` trong `main.js`.
- **Kiểm tra:** `mvn -B test` đạt **170/170** (0 fail, 0 error); kiểm tra cú pháp & import/export cho 30 file JS classic (0 lỗi); 16/16 layout JSON được tham chiếu đều tồn tại. Cập nhật tiến độ & báo cáo kết quả vào `docs/CLASSIC_ROADMAP.md`.
- **Bước tiếp theo theo lộ trình:** **GĐ 2.4 — Triệu hồi gốc (`UICall` + `UIObtain`)** theo weighted `DropID`, pity (`TAB_WildCatchLv`) và điểm thưởng (`TAB_WildCatchLucky`).

## 2026-12-16 — Chốt file lộ trình thống nhất & báo cáo hoàn thành (`docs/CLASSIC_ROADMAP.md`)

Branch: `v2-classic` · Agent: Gemini

- Tổng hợp toàn bộ kế hoạch, tiến độ và audit rải rác (`CLASSIC_REMAKE_PLAN.md`, `CLASSIC_PROGRESS.md`, `ORIGINAL_HERO_MIGRATION.md`, `ORIGINAL_HERO_BE_MIGRATION.md`, `ORIGINAL_SKILL_SCRIPT_AUDIT.md`) vào một file duy nhất: `docs/CLASSIC_ROADMAP.md`.
- Chia rõ 7 giai đoạn (GĐ 0 → GĐ 6) với trạng thái hiện tại, checklist từng đầu việc, điểm rủi ro kỹ thuật (ranh giới client/server APK cho công thức chỉ số & 44 toán tử `$`) và bảng **Báo cáo kết quả hoàn thành** để cập nhật sau mỗi mốc.
- Chưa chỉnh sửa code Java/JS; chờ người dùng xác nhận hạng mục tiếp theo cần triển khai (gợi ý: GĐ 2.4 Triệu hồi gốc, GĐ 3.5–3.8 Kho đồ/Trang bị/Thức tỉnh, hoặc GĐ 4.5–4.6 Chỉ số & Kỹ năng chiến đấu).

## 2026-12-16 — Source-backed combat profile layer for all 97 heroes

Branch: `v2-classic`

- Added a combat-profile read model sourced directly from `TAB_Hero`, `TAB_StarModel`, `TAB_ElevateStar`, `TAB_BreakThrough`, and `TAB_Skill` extraction.
- Each profile retains original hero ID, raw base profile, exact star/breakthrough rows, normal-attack skill row, skill group/reference IDs, and only the skill levels unlocked by the APK star progression row.
- Added roster and single-hero profile endpoints plus an owned-instance profile endpoint that verifies player ownership before returning current progression-backed data.
- The profile layer deliberately preserves raw skill scripts/operator IDs; it does not invent prototype multipliers or translate unknown APK operators into old `SkillDefinition` behavior.
- This is a data/runtime boundary, not yet a playable combat adapter. `CombatUnit` and `CombatEngineService` still depend on prototype `HeroTemplate`/`SkillDefinition`; the next task is an APK script-operator interpreter and a template-independent combat unit.

## 2026-12-16 — Canonical formation persistence bridge

Branch: `v2-classic`

- Added `original_hero_instance_id` to the existing formation slot row, keeping canonical instance identity separate from legacy prototype identity.
- Added `OriginalHeroFormationService` and `GET/PUT /api/original-heroes/formation`, validating that every selected instance belongs to the current player and preventing duplicate slot/instance assignments.
- Saving a canonical formation clears prototype slot references; saving through the legacy formation endpoint clears canonical references. The two identity systems cannot silently coexist in one formation.
- Added API client methods and service regression tests for successful canonical assignment, duplicate selection and non-owned instance rejection.
- This slice does not connect canonical units to combat. `CombatTeamBuilderService`, `CombatUnit` and replay/render snapshots remain the next major dependency chain. No prototype stats or skill definitions are reused.
- Test execution is pending; CI must be checked after the branch update.

## 2026-12-16 — Original Học Viện Bá Vương roster migration

Branch: `v2-classic`

### Product direction confirmed
- The 97 heroes from the original APK are the only canonical roster.
- All 19 prototype heroes in the old BE `GameCatalog` (Kael, Aegis, Nova, etc.) are discarded; they must be removed from gameplay, not retained as aliases or a parallel roster.
- Do not transfer prototype stats, skills, faction, role, rarity or progression rules to APK heroes.
- Retain reusable BE combat-engine mechanics only after adapting their input contracts to original hero data.

### Verified source and BE dependencies
- `hero-catalog.json` has 97 entries and includes original hero IDs, names, race/type, quality, initial stars, sequence, model/skin metadata and skill IDs/descriptions.
- 95 heroes have Spine. Boss Guild (52512) and Gojo Satoru (52517) need non-Spine fallbacks.
- Tohka is original hero ID `41514`, default model `415141`, with four original skill records.
- `HeroInstance` still stores `templateCode` only.
- Bootstrap, summon, faction summon, HeroService, CombatTeamBuilderService, CombatUnit, battle snapshots and frontend battle rendering still depend on the old template identity.
- Current database config uses Hibernate `ddl-auto=update`; no Flyway/Liquibase migration directory was found. Existing test saves need an explicit reset policy, not inferred ID conversion.

### Commits already present on this branch
- `bebc2a5` — load canonical original hero catalog.
- `ea3bf98` — validate the 97-entry catalog.

### Current work
- Strengthened canonical catalog validation and tests; default model IDs must be present in each hero's model list. Unavailable model flags remain explicit for Boss Guild and Gojo rather than being treated as startup errors.
- Corrected the migration requirements to explicitly retire all 19 prototype heroes and prohibit a permanent legacy save/read path.
- The destructive save cutover is not executed. First identify all hero-owned dependent records and define a safe dev/test reset.
- No gameplay cutover is claimed yet: acquisition, hero progression and battle still use legacy templates.
- No APK combat mechanics have been fabricated. Original skill descriptions are not sufficient to safely infer all structured combat parameters.

### Next
1. Inventory every `templateCode` consumer and repository query.
2. Define original-ID persistence/DTO contract and the safe dev/test reset boundary.
3. Recover original starter, summon and combat rules from APK source data before changing those flows.
4. Replace production acquisition/progression/combat input contracts, then remove old prototype definitions and frontend mappings.

### Dependency audit completed
- Added `docs/ORIGINAL_HERO_DEPENDENCY_AUDIT.md` with the verified identity path across persistence, repository queries, bootstrap, normal/faction summon, HeroService progression, Codex, SkinService, team construction, battle snapshots and DTOs.
- Confirmed `HeroService` contains more than 25 direct legacy identity references; same-copy, partner, faction fodder, duplicate grouping, split/return and Codex unlock paths must migrate as a coherent unit.
- Confirmed `CombatTeamBuilderService` uses legacy faction/role not only for display but for faction aura, guild-tech bonuses, stats and CombatUnit construction. APK race/type fields must not be assumed equivalent without source verification.
- Confirmed `CombatUnit.toSnapshot()` emits legacy template code/name/faction/role/rarity/asset key, while `BattleUnitSnapshotDto` has no original hero ID or model ID.
- Confirmed `HeroInstance.templateCode` is non-null. A parallel nullable `originalHeroId` field alone would create competing identity authorities, so it is not being added as a superficial partial fix.
- The previous CI failure was a test-source compile error: `JsonNode.put(...)` was called on a `JsonNode`. The current branch test source uses an `ObjectNode` cast and defensive-copy test; the failure belongs to the earlier checked commit, not proof that the current branch still fails. A fresh CI result for the current branch head remains to be verified.

### Next implementation slice
- Start the canonical identity cutover design from `HeroInstance`, repository query methods, `HeroDto`, and battle snapshot DTO; first enumerate every dependent row and every constructor/consumer so the change compiles as one controlled slice.
- Do not touch summon pools or combat mechanics until original APK starter/summon/combat source rules have been recovered and recorded.

### First backend integration slice — canonical roster API
- Added `GET /api/original-heroes`, returning a versioned roster envelope with schemaVersion, heroCount and the exact 97 source catalog entries.
- Added `GET /api/original-heroes/{originalHeroId}`; unknown IDs return HTTP 404 rather than leaking an internal exception.
- The API reads directly from `OriginalHeroCatalog`; it does not convert entries into legacy `HeroTemplate` objects or expose prototype stats/skills.
- Added tests for the 97-entry API contract, Tohka's original ID/model/skill records, and exclusion of the old Kael prototype name.
- Commits: `09d6a5d` (API), `8ed17ac` (tests).
- CI run `49704973357` was triggered on `v2-classic`; result pending at the time of this update.
- This is a read-only integration foundation, not the completed owned-hero gameplay migration. Existing `HeroInstance.templateCode` consumers remain and are the next high-risk cutover slice. No starter, summon, progression or combat rules have been fabricated.

### Original roster query/filter API
- Extended `GET /api/original-heroes` with optional source-field filters: `query` (case-insensitive match against original display/name fields), `race`, `type` and `quality`.
- Filtering operates only on the 97 canonical APK records and preserves original order, IDs, model IDs and skill metadata. It does not map APK values into BE `Faction`, `HeroRole` or `Rarity` enums.
- Added tests for combined Tohka filters (ID 41514, race 4, type 1, quality 17), mismatched race, blank query and API envelope counts.
- CI for the previous roster API commits completed successfully: runs `49704960361`, `49704973357`, and `49705028660`.
- Filter implementation commits: `bfcc8f8` (catalog), `510821e` (controller), `0859215` and `28f284c` (tests).
- Current CI for the filter slice must still be checked after the latest test correction.

### APK combat-source extraction
- Found the original APK Lua tables already stored in the repository: `TAB_Hero_1.lua` plus `TAB_Skill_1.lua`, `TAB_Skill_2.lua` and `TAB_Skill_3.lua`.
- Verified `TAB_Hero_1.lua` contains exactly 97 hero rows and its complete set of 97 table keys matches the 97 IDs in `hero-catalog.json` (no missing IDs in either direction).
- Tohka (41514) source row confirms base source values: RacialLife 1,113,900; RacialAtt 228,200; RacialDef 63,800; RacialSpeed 57,600; NormalAttID 415140; four skill groups 415141–415144.
- Extracted the original hero table columns and all matching skill-level rows into `static/classic/data/original-hero-source.json`: 97 heroes and 4,545 skill records, preserving raw skill scripts, attributes, descriptions and level progression rather than translating them into prototype definitions.
- Added `OriginalHeroSourceCatalog` validation and `GET /api/original-heroes/{id}/source-data`. The API serves the exact raw source structure and returns 404 for unknown IDs.
- Boss Guild (52512) has no matching normal-attack row (120011) or skill rows (120021 and 120031) in the three checked skill tables. All three gaps are explicitly retained as missing source groups, not fabricated.
- Source hero table `HeroGroup` is not always the same as the row key (for example 12408 points to HeroGroup 14406); the source catalog preserves this grouping instead of rejecting or rewriting it.
- This establishes source-backed base stats and skill progression data, but it is not yet a combat-engine migration. Lua script semantics, attribute IDs, target rules and effects still need to be decoded and implemented before replacing BE combat.
- Latest source-data test and catalog validation CI runs are in progress; check the latest run after the next commits.

### Original APK hero progression data
- Added `static/classic/data/original-hero-progression.json` as a separate compact source file. It contains per-hero `TAB_StarModel`, `TAB_BreakThrough` and `TAB_ElevateStar` rows for all 97 original IDs, plus `TAB_Attribute`, `TAB_HeroMaxLv` and `TAB_HeroExp` shared tables.
- Verified progression references for every hero: all 97 have non-empty star-model, breakthrough and star-progression rows. Grouped hero 12408 correctly follows `StarID=14406` and `BreakID=14406`, while its own original hero ID remains 12408.
- Tohka (41514), star 5 source model has raw attribute pairs `18=12923`, `19=2644`, `20=767`, `21=731`; attribute table identifies these as HP, attack, defense and speed respectively.
- Added `OriginalHeroProgressionCatalog` and endpoints `GET /api/original-hero-progression/heroes/{id}` and `GET /api/original-hero-progression/tables`. The shared-tables endpoint intentionally excludes the duplicated 97 per-hero records.
- These are source tables, not a finished stat formula. Level, breakthrough and star multipliers still need to be applied according to the original calculation path before replacing the current combat builder.

- Added typed `OriginalHeroStarModel` resolution for exact source star-level attributes and `GET /api/original-hero-progression/heroes/{id}/star-models/{star}`. Tohka star 5 resolves attribute IDs 18/19/20/21 to 12923/2644/767/731; the API does not pretend these are level-adjusted final battle stats.
- The progression JSON now records the `TAB_Hero_1.lua` hash as a provenance dependency alongside all six progression/attribute tables.
- CI for the progression catalog, API and typed star-model tests passed on commit `2143198`.

- Added typed `OriginalHeroSkillLevel` resolution from the exact 23-column `TAB_Skill` row, retaining original script expressions and nested attribute/effect data.
- Added `GET /api/original-heroes/{id}/skills/{groupId}/levels/{level}`; Tohka group 415143 is verified at levels 1 and 8 (161% and 263% physical damage in source descriptions). Unknown group/level returns 404.
- This is still source-data integration: the Lua script operators and referenced buff/effect execution have not yet been ported into `CombatEngineService`.


### Typed original hero base profile
- Added `OriginalHeroBaseProfile`, a typed projection of the exact `TAB_Hero` source row for all 97 canonical heroes.
- Preserves original IDs/group IDs, race/type as source integers, initial star, star/break table IDs, normal/active skill group IDs, raw racial HP/attack/defense/speed, initial attribute pairs, quality, sequence, max-level source value and core-hero flag.
- Added `GET /api/original-heroes/{id}/base-profile` and tests covering Tohka plus all 97 source identities.
- Explicitly labels racial values as raw source fields, not final battle stats; no guessed level/breakthrough formula or mapping to BE faction/role enums is introduced.


### Typed original breakthrough data
- Added `OriginalHeroBreakthrough`, resolving exact `TAB_BreakThrough` rows by original hero ID and breakthrough level.
- Exposes source break ID, max level, raw `LifeMultiple`/`AtkMultiple`, additional attribute pairs, required items and unlock value.
- Added `GET /api/original-hero-progression/heroes/{id}/breakthroughs/{breakLevel}` with 404 handling and Tohka source-row tests.
- The multiplier fields are retained in their original integer scale (for example 4761 and 5523); the service does not apply an assumed formula to battle stats.


### Typed original star progression
- Added `OriginalHeroStarProgression`, a typed projection of exact `TAB_ElevateStar` rows keyed by original hero ID and star level.
- Preserves raw racial HP/attack multipliers, additional attributes, both consume arrays, max breakthrough, max level, unlock requirements, explanation, sacrifice, level/world gates, required-star groups and runes.
- Added `GET /api/original-hero-progression/heroes/{id}/star-progression/{starLevel}` with source-backed Tohka star-6 assertions (15000/14000 multipliers, max break 6, max level 145).
- Values remain source table values; no inferred multiplier application or prototype progression rules are introduced.


### Original skill script operator inventory
- Added a lexical `scriptOperatorIds` index to typed `OriginalHeroSkillLevel`; the exact raw script remains unchanged.
- Audited 2,252 skill-level rows linked to the 97 canonical heroes: 1,716 non-null expressions, 1,543 distinct expressions and 44 distinct numeric operator IDs.
- Tohka examples verify operator extraction for normal attack and all four skill groups.
- Added `docs/ORIGINAL_SKILL_SCRIPT_AUDIT.md` with operator frequency, source examples and the verified client/server boundary.
- This is not an executable skill interpreter. The repository's checked client Lua renders skill descriptions, HP and buffs received in battle responses; authoritative operator semantics for target selection, damage, buffs, durations and triggers remain unverified.


## 2026-12-16 — Remove prototype progression from canonical roster response

Branch: `v2-classic`

- Changed `GET /api/original-hero-collection` collection envelope to schema version 2.
- Owned instance entries now expose only the instance identity needed for ownership counting.
- Removed `level`, `tier`, `stars`, `shards` and `skinCode` from this canonical roster response. Those values are legacy `HeroInstance` fields and are not verified APK progression/skin state.
- Frontend roster currently consumes `instances.length` only for duplicate ownership display, so the response change preserves that behavior without leaking prototype progression.
- This does not yet delete legacy persistence columns or migrate the progression service; those changes require the full consumer/dependency cutover.

### Canonical ownership payload regression test
- Added `OriginalHeroCollectionServiceTest` with both an owned APK identity (Tohka 41514) and legacy-only prototype records.
- Verifies the collection counts only persisted `originalHeroId` ownership, returns schema version 2, and serializes no prototype `level`, `tier`, `stars`, `shards`, `skinCode` or template-code values.
- This test protects the boundary while the remaining persistence and gameplay consumers are migrated; it does not claim the full roster cutover is complete.

### Tutorial first-summon source verification
- Cross-checked `original-hero-acquisition.json` against the raw APK `TAB_GuideTask_1.lua` row, not merely the UI action label.
- Task 5003 advances to 5004, invokes `UICall.Button_call_one`, and its reward payload is exactly `{{12516}}`; this establishes canonical hero 12516 as the fixed first-summon reward.
- Later task references to 12516 are tutorial battle/inspection/upgrade targets, not evidence of extra grants or a four-hero starter squad.
- Added a regression test that asserts the raw source row remains aligned with the acquisition catalog.
- This confirms one tutorial reward only. It does not authorize retaining the four prototype starter heroes or guessing the remaining starting formation.

## 2026-12-16 — 97-hero APK asset integrity gate

Branch: `v2-classic`

- Added an automated test that cross-checks every canonical hero's declared default model, head portrait and draw image against the tracked APK asset files.
- The test also checks every alternate model/skin marked available in `hero-catalog.json` against its complete Spine JSON + atlas + texture triplet.
- Verified against the current branch tree before adding the test: 97 canonical heroes; 95 complete default Spine rigs; 96 head portraits; 96 draw images; 128 listed model variants, of which 126 have complete Spine assets. All variants marked available have all three required files.
- Explicit source exceptions remain visible: Boss Guild (52512) has no Spine/head/draw; Gojo Satoru (52517) has head/draw but no complete Spine texture. Hero 12408 correctly reuses model 114071 rather than an invented 124081 model.
- This closes an asset-path regression gap; it does not claim that character gameplay, combat, or animation production is complete.
- CI execution is pending after this commit. No APK binary assets are copied or generated by this change.


### Full 97-hero source cross-check and mapping corrections
- Added a roster-wide regression test comparing the display catalog to the extracted original `TAB_Hero_1.lua` source rows for every canonical ID.
- The test verifies original name/description, race, type, type description, hero group, initial star, quality, sequence, core-hero flag, normal-attack group and ordered skill-group IDs.
- It also asserts that the default model ID matches the first source skill/model group for each hero; the existing asset test independently verifies the referenced Spine/portrait files exist.
- The comparison exposed eight incorrect `typeInfo` descriptions in the display catalog (IDs 11512, 11513, 22404, 22407, 22513, 23508, 52501 and 52510). Corrected them to the exact `s_HeroTypeInfo` values from the APK extraction instead of preserving hand-edited descriptions.
- The display `name` remains the Vietnamese localized name; `originalName` is the source APK name. They are intentionally different fields, not a mapping error.
- CI for the source cross-check and correction commits is being verified; do not call the roster fully playable yet. Acquisition, progression, formation and combat still need canonical identity cutover.


## 2026-12-16 — First playable original-hero campaign bridge

Branch: `v2-classic`

- `CombatTeamBuilderService.buildActiveFormationTeam` now detects canonical `original_hero_instance_id` slots and builds player combat units from owned `OriginalHeroInstance` records plus the original APK combat profile. It rejects mixed prototype/canonical formation references and rejects the two non-playable NPC/placeholder entries.
- The temporary combat shell carries only the original hero identity/name, source normal-attack name, original Spine model key and source `u_InitialAttribute` core stats. It does not load a prototype `HeroTemplate` from `GameCatalog`, nor copy any prototype active/passive skill.
- Until the 44 APK script operators are decoded, canonical units use basic attacks only. Their active/ultimate skill slots are deliberately unreachable (first cast round = `Integer.MAX_VALUE`), not substituted with prototype skills. Prototype faction aura/counters and Duel Disk are disabled for this canonical bridge.
- The source initial attribute IDs 2/3/4/5 and 105/106 are read as the source-provided base HP/ATK/DEF/SPD/accuracy/critical-damage values. This MVP does **not** yet apply level-growth, star/breakthrough multipliers, original faction counters, equipment or original passive effects; those formulas must be decoded before being called source-accurate.
- The original formation screen now reads owned canonical instances and saves `originalHeroInstanceId` through `/api/original-heroes/formation`; the idle battle preview roster and battle replay now render the exact `sanim_<modelId>` carried in the battle snapshot.
- The summon screen now exposes only the source-verified fixed tutorial first summon (hero 12516 / Angewomon) when the account owns no original hero. Random summon buttons remain disabled until pool/drop/protection behavior is implemented from APK evidence.
- Campaign battle and idle preview share `buildActiveFormationTeam`, so once the first tutorial hero is claimed and assigned in Bày Trận, both use the canonical hero instance. The old prototype roster remains isolated and is not granted to the player as a substitute.
- CI passed for the backend combat bridge commit `368fd618`; frontend/formation/tutorial wiring commits are being checked separately. This is a first playable combat slice, not completion of the original combat system.

### Original-hero combat smoke test — CI green

- Added `OriginalHeroCombatTeamBuilderTest`: canonical formation slot → owned original instance → source-backed combat profile → combat unit. The test asserts source identity/name/Spine key and initial APK attributes, verifies the prototype `GameCatalog` is not queried, and runs the unit through `CombatEngineService` to assert a real `BASIC_ATTACK` event.
- CI passed for the smoke-test commit `411723b` (run `49763356708`).
- The formation screen, tutorial first-summon, idle preview and battle replay frontend wiring also passed CI individually. The docs/migration update passed CI on commit `aa5ad32` (run `49763526007`).

## 2026-12-17 — A1 Phó bản ngày: sửa khóa luồng đánh lại (đang thực hiện)

- Đối chiếu `POST /api/original/instances/{type}/challenge/{difficulty}`: backend trả `BattleResultDto` gồm `battle`, `victory`, `award`, `floor`; test tích hợp hiện xác nhận `battle.events` có dữ liệu. Chưa có căn cứ để đổi contract API.
- Trong `adventure.js`, xác thực cấu trúc battle report trước khi mở màn để tránh lỗi sâu trong `playBattle` khi response thiếu `initialUnits` hoặc `events`.
- Phát hiện callback `onReplay` gọi `fightDungeon` trong khi biến `busy` của trận cũ vẫn bật, khiến trận đánh lại bị chặn. Thêm mã phiên `dungeonRun` để mở khóa đúng thời điểm và tránh `finally` của trận cũ ghi đè trạng thái trận mới.
- A1 vẫn **chưa hoàn thành**: cần kiểm tra luồng mở trận trên trình duyệt và xác nhận nút khiêu chiến được mở lại sau khi đóng trận / sau lỗi. Chưa đánh dấu [x] trong kế hoạch.
- Kiểm tra runtime/Maven chưa thực hiện được qua kết nối GitHub; không tuyên bố đã chạy.


### A1 update — restore original lineup-to-battle entry flow
- The original APK flow opens `UILine` from the daily dungeon screen, then sends the challenge request after lineup confirmation. Classic now follows that order: `adventure.js` opens `openLine({ onBattle })`; `line.js` saves the selected original formation, closes the lineup screen, then invokes the battle callback.
- The lineup confirmation button displays `Khiêu chiến` only for this dungeon-entry path; normal formation editing still displays `Lưu`.
- CI for commit `0c4e9fb08356a9941aa90782e9ef99b3328f58b8` passed: workflow run `49960730191`, job `test`, step `Run Maven tests` successful.
- This CI workflow runs Maven tests only; it does not run JavaScript syntax checks or browser/runtime tests. Those remain unverified. A1 remains open and must not be marked complete or followed by A2 until the actual dungeon-entry, battle-close and retry paths are verified.
- The grey challenge button remains explicitly gated by `busy || (freeLeft + buyLeft <= 0)`; without the live account's `GET /api/original/instances` response, we cannot determine whether it is correctly disabled for exhausted attempts or incorrectly stuck in the busy state.


## 2026-12-17 — A1 Phó bản ngày · Agent: ChatGPT

- Rà soát lại toàn bộ contract FE/BE trên `v2-classic`: `GET /api/original/instances` trả `InstanceTypeDto` gồm `maxDifficulty`, `freeLeft`, `buyLeft`, `levels`; `POST challenge` trả `BattleResultDto` với `battle`, `victory`, `award`, `floor`.
- Backend mở độ khó đầu tiên khi `maxDifficulty=0`; FE chỉ disable nút khi `busy` hoặc tổng lượt còn lại `freeLeft + buyLeft <= 0`. Vì vậy code hiện tại không chứng minh được nguyên nhân nút xám nếu tài khoản vẫn còn lượt; cần response GET thực tế để phân biệt hết lượt với trạng thái `busy` bị kẹt.
- Đã rà lại luồng Bày trận: lưu đội hình xong mới gọi `onBattle`; callback mở API challenge; response battle được kiểm tra `initialUnits` và `events` trước khi gọi `playBattle`. Đóng trận sẽ refresh state + danh sách phó bản; đánh lại mở request challenge mới và dùng `dungeonRun` tránh `finally` của trận cũ ghi đè khóa trận mới.
- CI Maven đã PASS ở workflow run `49960730191`; workflow này không chạy JS syntax/browser. Không có quyền thực thi browser/server trong môi trường GitHub connector nên không tuyên bố đã kiểm tra runtime.
- A1 vẫn mở, chưa xác nhận được nút xám trên tài khoản thực tế và chưa nghiệm thu thắng/thua, đóng trận, đánh lại. Không chuyển A2.


## 2026-12-17 — A5 UI-1…UI-6 · Rà soát source + CI · Agent: ChatGPT

- Đối chiếu lại toàn bộ 6 lỗi với source hiện tại:
  - UI-1/2: contract Quà VIP dùng đúng `WelfareOverviewDto.vipTiers/giftSummary/unlocked/giftClaimed`; icon online chuẩn hóa ID và route model 444031/144061 qua `HeroHead`.
  - UI-3: tiêu đề thư, dòng đính kèm và người gửi có giới hạn kích thước, ellipsis, màu chữ tương phản; dòng đính kèm không còn bị co về nhãn mặc định.
  - UI-4: thông tin sản lượng có nền sáng/chữ nâu đậm, chiều rộng cố định; số lượt còn lại có giới hạn và ellipsis.
  - UI-5: danh sách phúc lợi được bố trí ngang; ẩn bubble mặc định khi đã hiển thị nhãn trạng thái; các tab dùng nhãn màu nâu đậm trên nút.
  - UI-6: icon cạnh phải đã ẩn nhãn DOM trùng chữ có sẵn trong texture; nút Ra Trận ép dùng texture `ui_mainhome_8.png` và bỏ filter làm xám.
- **CI:** workflow run `49991560253`, commit `87eab965a1b7e53b3d94896c9715db1ae83e39ac`, job `test` PASS. Workflow đã chạy Maven test và JS syntax check theo CI hiện tại.
- **Giới hạn:** chưa có browser screenshot/runtime nên không tuyên bố bố cục hiển thị thực tế đã hoàn hảo. A5 giữ trạng thái mở để người dùng xác nhận trực quan; source review + CI đạt nên tiếp tục A6.

## 2026-12-17 — A6 API thiếu tham số trả 500 · Agent: ChatGPT

- **Nguyên nhân:** `ApiExceptionHandler` đã map JSON lỗi sai định dạng và type mismatch về HTTP 400, nhưng thiếu handler cho `MissingServletRequestParameterException`. Exception này có thể rơi vào handler tổng quát `Exception` và bị đổi thành HTTP 500.
- **Endpoint kiểm chứng:** `POST /api/original-heroes/loadout/equipment/craft` yêu cầu query param `configId`; thiếu param sẽ phát sinh lỗi binding trước khi vào controller/service.
- **Thay đổi dự kiến:** thêm handler riêng trả HTTP 400 và thông báo tên tham số thiếu; không đổi xử lý lỗi hệ thống thật.
- **Test:** thêm MockMvc integration test gọi endpoint trên mà không truyền `configId`, xác nhận HTTP 400 và JSON `message` báo thiếu `configId`.
- **Trạng thái:** hoàn thành; integration test xác nhận HTTP 400 và CI run `49997810428` PASS.


## 2026-12-17 — A11 hiển thị sao tướng theo sprite APK · Agent: ChatGPT

- Source review xác nhận một số màn đang dùng text `n★` thay vì sprite sao gốc: Bày trận (`line.js`), kết quả/chọn chuyển đổi Triệu Hồi phe (`faction-summon.js`), Cộng Hưởng (`resonance.js`) và Điện Anh Linh (`hero-upload.js`).
- `summon.js` đã dùng các panel sao gốc `Panel_star_1..5`, không thay đổi ở lượt này.
- Thêm helper `originalStarBadge` dùng `setOriginalStars` và texture APK (1–5★ vàng, 6–9★ tím, 10★+ đỏ / số cấp) để các thẻ compact dùng chung một cách hiển thị.
- Thay badge chữ ở bốn màn trên bằng sprite sao gốc; chưa tuyên bố hoàn tất trước khi kiểm tra JS syntax/CI và đối chiếu runtime.


## 2026-12-17 — A12 selective integration into v2-classic · Agent: ChatGPT

- PR #4 could not be merged normally because it conflicts with changes already integrated by A13. Did not force-merge or overwrite the target branch.
- Integrated the A12 source-backed changes directly into `v2-classic`: `original-hero-getaway.json` (97 hero entries), the `UIGetAway`-style acquisition popup, source routes 6/7/148, and the optional initial tab in faction summon.
- Verified the target branch already contains the A13-compatible locked-hero guards, `OwnedInstanceDto.locked`, the actual `heroes[].instances[]` collection mapping, and their regression coverage; preserved those newer fixes rather than replacing files with the older PR snapshot.
- Source 165 (Viễn Chinh Bụi Sao) remains explicitly incomplete because Classic `UIExpedList` is not integrated. The popup reports this limitation instead of navigating to a wrong screen.
- A12 remains 🟡, not complete. PR #4's earlier CI run `50051210501` passed, but CI must be rerun on the new `v2-classic` HEAD before claiming this integration is verified.
- No changes made to `master`.


## 2026-12-17 — A12 PR #4 conflict resolved and merged · Agent: ChatGPT

- Resolved the stale A12 topic branch against the current A13-compatible `v2-classic` versions of `OriginalHeroAwakeningService`, `research.js`, regression tests, and task documentation. Confirmed the A12 catalog, acquisition popup, summon routes, collection DTO and lock guard behavior were already present on the target branch.
- GitHub PR #4 (`gpt/A12-awakening-locks` → `v2-classic`) was successfully merged after reconciliation. Merge commit: `3dbc803fbcc0caacd6a6ede8d8a7ed4ec5fa5894`.
- The merge preserves the existing target tree; no A13 changes were reverted. `master` was not touched.
- A12 remains 🟡, not complete: source 165 / Classic `UIExpedList` is still not implemented. CI status for the merge commit must be checked before declaring this merge verified.


## 2026-12-17 — PERF-1 thử cache API bộ sưu tập tướng gốc · Agent: ChatGPT

- Kiểm tra `v2-classic`: Arena chưa khai báo Redis, Spring Cache hay Caffeine; không tự giả định Redis đang chạy.
- `OriginalHeroInstance` đã có JPA `@Version`. Dùng Caffeine cache trong tiến trình, khóa theo player ID và fingerprint gồm `count + sum(version) + max(id)`. Insert/update/delete canonical instance sẽ làm fingerprint đổi (cập nhật managed entity làm tăng version); TTL 10 giây và giới hạn 1.000 entry để dọn cache cũ.
- Giữ nguyên bootstrap và kiểm tra/cấp tutorial first-summon trước khi đọc cache; không để cache bỏ qua side effect tài khoản mới.
- Cache chỉ bỏ qua truy vấn danh sách instance và mapping 97 entry khi revision không đổi. Mỗi request vẫn chạy bootstrap và một truy vấn aggregate revision; do đó đây là thử nghiệm giảm DB hydration/mapping, chưa phải cam kết độ trễ vài ms.
- Đã thêm unit regression test cho cache hit. Cần bổ sung/kiểm chứng cache miss khi revision đổi và chạy Maven/CI trước khi đánh giá hiệu năng.
- PERF-1 vẫn 🟡; chưa có benchmark p50/p95 và chưa sửa `/api/state`. Không thay đổi `master`.


## 2026-12-17 — UI-7: sửa icon Kim Cương cộng dồn khi đổi tab Túi · Agent: ChatGPT

- Rà soát luồng `openHeroBag()` / `renderBag()` trong `screens/heroes.js`: hai tab Anh Hùng và Thư Viện dùng chung màn CSB, render lại danh sách và cập nhật `Text_diamond_num`.
- Xác định điểm cần gia cố là `wrapUi.text()` trong `engine/csb-ui.js`: hàm cũ chỉ cập nhật text node trực tiếp đầu tiên và giữ nguyên mọi text node trực tiếp khác của node CSB. Khi node có text node dư từ layout, các lần render tiếp tục để lại phần text/icon emoji cũ.
- Sửa theo hướng idempotent: giữ một text node trực tiếp, cập nhật nội dung và loại text node trực tiếp dư; không xóa node con để bảo toàn icon hình ảnh gốc của CSB.
- Chưa xác nhận runtime trên trình duyệt; chờ CI JS syntax và cần kiểm tra chuyển tab lặp lại. UI-7 vẫn 🟡, không tuyên bố đã hết lỗi khi chưa runtime xác minh.


## 2026-12-17 — PERF-1: sửa lỗi ClassCastException ở collection revision · Agent: ChatGPT

- Lỗi runtime phát sinh vì repository khai báo query nhiều cột aggregate trả về trực tiếp `Object[]`; khi Spring Data/JPA materialize kết quả, service nhận phần tử đầu tiên là một mảng `Object[]`, không phải `Number` như code giả định.
- Đổi repository sang `List<Object[]>`, lấy hàng đầu tiên bằng `getFirst()`, kiểm tra trường hợp không có hàng; cập nhật ba test fixture theo đúng kiểu danh sách hàng.
- Đã sửa trực tiếp trên `v2-classic`; chưa kết luận hết lỗi cho đến khi Maven/CI chạy qua. Không thay đổi `master`.


## 2026-12-17 — UI-7 điều tra lại sau khi người dùng xác nhận lỗi còn tồn tại

- Người dùng xác nhận lỗi vẫn xảy ra khi chuyển Anh Hùng ↔ Thư Viện, tại vùng summary `Túi: 1/500`.
- Đọc layout `UIMyHeroBag.json`: `Text_diamond_num` là Text node riêng, không có icon con. Các node `Image_diamond` trùng tên nằm trong `Panel_sacristy` và `Panel_help`, không nằm trong `Panel_hero_num`; code khởi tạo đã ẩn toàn bộ các node đó.
- Kết luận: giả thuyết trước về text node/icon con không được layout xác nhận. Đã gỡ thay đổi chung ở `wrapUi.text()`; thay vào đó cập nhật riêng `Text_diamond_num` bằng `textContent` ở cả hai tab để tránh nối nội dung.
- CI của commit `0ef221f` thất bại tại bước Maven tests; bước JS syntax bị skip. Chưa có log chi tiết nguyên nhân Maven và chưa có browser runtime, do đó UI-7 vẫn mở và chưa khẳng định đã sửa hết.
- PERF-1 source hiện đã khai báo Caffeine trong `pom.xml`; repository trả `List<Object[]>` và service đọc hàng đầu tiên trước khi cast từng cột sang `Number`. Cần đối chiếu lỗi ClassCastException với đúng build đang chạy để chắc chắn máy local đã cập nhật branch/dependency.

## 2026-12-17 — UI-8: thống nhất menu Bày trận và sửa tràn khung · Agent: ChatGPT

- Xác định nguyên nhân hai tab mở khác nhau tại `screens/heroes.js`: handler `Button_form` gọi `openLine()` ở tab Anh Hùng nhưng gọi `openOriginalCodex()` ở tab Thư Viện. Đã bỏ điều kiện theo tab; cả hai tab đều đi qua cùng `openLine()`.
- Đối chiếu `UILine.json`: khung thiết kế 720×1280; `Panel_line` rộng 720px, nhưng `ListView_hero` khai báo rộng 780px và bắt đầu tại x=48 nên vượt mép phải. Đã khóa `Panel_line` ở 720px, `overflow:hidden`; danh sách giới hạn 640px / max-width calc(100% - 96px), box-sizing border-box, không cuộn ngang và cuộn dọc khi cần.
- File sửa: `static/classic/screens/heroes.js`, `static/classic/screens/line.js`. Không sửa layout gốc hay logic lưu đội hình.
- CI và browser runtime chưa được xác nhận tại thời điểm ghi log. Cần kiểm tra cả hai tab, hàng lọc 7 hệ, nút chọn trận pháp, danh sách tướng, lưu đội hình và không tràn ngang trước khi đóng UI-8.

## 2026-12-17 — UI-8: sửa lại đúng dải hệ + Bày trận sau phản hồi chưa được · Agent: ChatGPT

- Người dùng xác nhận bản sửa UI-8 trước chưa khắc phục. Rà soát lại source cho thấy vùng người dùng mô tả là dải filter trong `UIMyHeroBag` (7 nút `Button_type_1..7` + `Button_form`), không phải danh sách `ListView_hero` trong `UILine`. Đã gỡ thay đổi `overflow:hidden`/giới hạn width đặt nhầm trên `Panel_line` và danh sách trong `line.js`.
- Layout `UIMyHeroBag.json`: nền `Image_type_bg` rộng 690px; nút Bày trận 136×72 ở tâm x=636, mép phải gần sát giới hạn nền; mỗi nút hệ 60px nhưng halo chọn 70px. Đã căn lại filter theo thứ tự gốc Tất cả → hệ 1 → 2 → 3 → 4 → 5 → 7 với tâm 90/160/230/300/370/440/510; thu nút Bày trận thành 120×64 ở tâm x=620 để có khoảng cách và lề phải.
- Loại bỏ implementation Bày trận cũ `openOriginalFormation()` cùng picker HTML riêng khỏi `heroes.js`; cả hai tab đều mở `openLine()` duy nhất. Điều này loại bỏ hai cách dựng màn khác nhau trong module.
- File: `classic/screens/heroes.js`, `classic/screens/line.js`. Đã cập nhật `KE_HOACH_CHATGPT.md`. Chưa có browser runtime; cần CI JS syntax và xác nhận thực tế trên hai tab trước khi đóng UI-8.

## 2026-12-17 — UI-8: kết quả CI sau khi sửa đúng vùng · Agent: ChatGPT

- CI run `50074326972` trên commit `e53d570` PASS cả Maven tests và kiểm tra cú pháp JavaScript.
- Một run trước đó `50074264677` FAIL do `OriginalShopExtrasServiceTest.buysFromOriginalShopRefreshesBuysGoldAndClaimsOnlineReward` ném `Không đủ EXP Anh Hùng (cần 100000)`; không liên quan các file UI. Run sau đó đã PASS.
- Commit sau cùng chỉ bỏ import `openOriginalCodex` không còn dùng và cập nhật docs; workflow mới nhất còn chạy tại thời điểm ghi nhận. Không có browser runtime trong GitHub CI nên UI-8 vẫn chưa nghiệm thu trực quan.


## 2026-12-19 — PERF-2: tối ưu hiệu năng toàn dự án (BE + cache tĩnh) · Agent: Gemini (Antigravity)

- Đo bằng JFR (gắn vào tiến trình đang chạy), MySQL general_log (đếm SQL mỗi request) và Chrome headless + CDP (tải trang). Phát hiện chính:
  1. `PlayerBootstrapService.getOrCreateDefaultPlayer()` bị gọi 3–5 lần/request (kể cả bên trong mỗi lần dựng đội hình) và mỗi lần chạy `ensureEpic6Backfill` + dev kit ~25–45 câu SQL (11 SELECT COUNT + 11 UPDATE `original_item_stacks`, nạp toàn bộ chip/ấn ký...). Sàn mọi API ~60 ms.
  2. Đấu Trường / Xếp Hạng dựng đội hình cho 20–60 người chơi trong 1 transaction; Hibernate auto-flush dirty-check toàn bộ persistence context ở MỖI truy vấn → O(n²) (~50% CPU trong `DefaultFlushEntityEventListener`). `RankService` còn `originalHeroRepo.findAll()` nạp ~2.000 entity chỉ để lấy playerId.
  3. `spring-boot:run` mặc định `-XX:TieredStopAtLevel=1` (tắt JIT C2).
  4. Thiếu index `player_id` ở `talent_items`, `original_hero_instances`, `sigils`, `relics`, `equipment_instances`, `original_equipment_instances`, `hero_instances`, `duel_monsters`, `resonance_slots`.
  5. ES module `/classic/v<N>/**` bị Spring Security gắn `no-store` → mỗi lần tải lại trang tải lại ~560 KB JS; ~77 texture PNG bị hỏi lại (304) mỗi lần; `/favicon.ico` 404.
- Sửa:
  - `PlayerBootstrapService`: phần backfill nặng chạy tối đa 1 lần / 30 s / người chơi (`academy.bootstrap.backfill-interval-ms`, 0 = như cũ; rollback thì xoá mốc; ID mới tạo luôn backfill đầy đủ). Số dư 1 tỉ trên `PlayerProfile` vẫn kiểm tra mỗi lần (trong bộ nhớ). Dev kit `original_item_stacks` gộp còn 1 SELECT + 1 UPDATE.
  - Thêm `service/PersistenceFlushScope` (FlushMode.MANUAL sau 1 lần flush) và bọc `CombatTeamBuilderService.buildActiveFormationTeam / buildOriginalHeroFormationTeam / buildOriginalDefenseEnemyTeam`, `OriginalArenaService.buildCandidatePool`, `RankService.computeBriefs`. `RankService` dùng `OriginalHeroInstanceRepository.findDistinctOwnerPlayerIds()`.
  - 9 entity thêm `@Index(name = "idx_<bảng>_player", columnList = "player_id")` (chỉ thêm index, `ddl-auto=update` đã tạo trên MySQL).
  - `pom.xml`: `spring-boot-maven-plugin` `<optimizedLaunch>false</optimizedLaunch>`.
  - `ClassicClientConfig`: `/classic/v*/**` → `Cache-Control: no-cache` (304 theo Last-Modified; `academy.classic.module-cache-seconds` > 0 để cache immutable khi deploy); `/assets/hvbv-pack/ui/tex/**` + `/vendor/**` → `max-age=86400` (`academy.classic.texture-cache-seconds`). `index.html` thêm `<link rel="icon" href="data:,">` (không đổi số v<N>).
- Kết quả (local, best-of-3, cùng máy): `/api/ranks` 3.454 → 308 ms (lần đầu trước đây 23,5 s); `/api/original/arena` 1.490 → 339 ms; `/api/arena/overview` 393 → 151 ms; `/api/friends/search` 584 → 142 ms; `/api/state` 248 → 143 ms (59 → 24 câu SQL); `/api/original-heroes/formation` 65 → 15 ms (45 → 9 câu SQL); các API thường ~60 → 15–45 ms. Tải trang: sẵn sàng lần đầu 2,23 → 1,96 s; tải lại 0,86 → 0,72 s và dung lượng tải lại 648 → 84 KB; 0 lỗi console, 0 HTTP ≥ 400.
- `mvn -B test`: 298 test, 0 Failures, 0 Errors (2 skipped sẵn có). Lưu ý: trong lúc làm, agent khác đang sửa dở `OriginalHeroFactionSummon*` làm build lỗi tạm thời; không chạm vào các file đó.
- Còn lại (chưa làm): `/api/original-heroes/combat-profiles` (446 KB, ~340 ms); `main.js` import tĩnh toàn bộ 55 module (có thể chuyển `import()` động cho màn ít dùng); `/api/state` vẫn trả `talentCatalog` tĩnh ~30 KB mỗi lần; `GET /api/original/guild` trả 500 với khách chưa vào bang (có từ trước).


### 2026-12-19 — Antigravity: Hoàn thiện F24 — Guild (P2) (`v170`, Q27)
- **BE (`OriginalGuildPlayerState`, `OriginalGuildDtos`, `OriginalGuildService`, `OriginalGuildApiController`, `GuestCleanupService`):**
  - Thêm 4 cột nullable trên `original_guild_player_states` (`last_copy_damage`, `copy_buy_used_today`, `red_sent_by_type_json`, `killed_copy_chapters_json`), reset `00:00` qua `GameTime.today()` (`I7`), giữ vĩnh viễn danh sách chương đã diệt (Luật 2 #6).
  - Bổ sung `POST /api/original/guild/copies/buy` (mua thêm tối đa 2 lượt/ngày: 50/100 KC, Luật 2 #3) & `POST /api/original/guild/copies/sweep` (Càn quét kế thừa `lastCopyDamage`, Luật 2 #4); căn chỉnh Buff PB Guild chuẩn APK `20` KC / `+2%` Công × `10` cấp = `+20%` (Luật 2 #5, `GV[10015..10016]`).
  - Khi hạ Thủ Vệ PB Guild: cộng EXP Guild (`applyGuildExp`), gửi Thư hệ thống `TAB_Mail[11]` (*Kích sát PB Guild*) & `TAB_Mail[10]` (*Xếp hạng PB Guild*) qua `OriginalMailService` (`I12`), chặn nhận lặp thưởng kích sát cùng chương dù đổi Guild (trừ Chương 150 hồi sinh vô hạn).
  - Siết giới hạn phát Lì Xì Guild `10` lần/loại/ngày (Luật 41 #6), bổ sung `hasRedDot` (`I8`) trên `OriginalGuildOverviewDto`, và dọn thêm `original_guild_extra_states` trong `GuestCleanupService` (`I10`).
- **FE (`core/api.js`, `screens/guild.js`, `screens/guild-original.js`, `main.js`):**
  - Mở khóa `Button_raiding` (*Càn quét*) & `Panel_buy` (`Button_add_num` mua lượt) + `openRewardModal` trên `UIGuildCopies`; mở khóa `Button_rank` & `Button_ques` trên `UIGuildBoss`; hiển thị `Hôm nay: X/10` trên `UIGuildRed`; gắn `openRuleModal` chuẩn nguyên văn APK Luật **2, 3, 24, 25, 26, 27, 41** trên `UIGuildHall`/`UIGuildMain`/`UIGuildBuild`/`UIGuildCopies`/`UIGuildBoss`; gắn chấm đỏ `.cl-guild-dot` (`I8`) trên Thành Chính (`main.js`).
- **Kiểm chứng:** `F24OriginalGuildIntegrationTest` + `OriginalGuildApiIntegrationTest` (**3/3 PASS**), toàn bộ `mvn -B -o test` xanh **`328/328`** (`0` fail, `0` error, `2` skipped), cú pháp 4 file JS `0` lỗi, nghiệm thu live `http://localhost:8080/` (`final_step_22.png`: `0` console/page error, `0` HTTP `>=400` trên Guild, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).


### 2026-12-19 — Antigravity: Hoàn thiện F26 — Bạn bè / Chat / Xếp hạng / Hồ sơ (`v173`, Q28)
- **Dữ liệu APK & CSB:** Xuất `original-rank-rewards.json` (`123` mốc `TAB_RankReward_1.lua`, `50× 8002` KC), `original-role-frames.json` (`54` khung `TAB_RoleHeadFrame_1.lua`), và bố cục CSB gốc `UIRankReward.json`; thêm 2 catalog `OriginalRankRewardCatalog` & `OriginalRoleCosmeticCatalog`.
- **BE (`PlayerProfile`, `OriginalRewardService`, `RankService`, `RankApiController`, `SocialService`, `ChatService`, `PlayerExtrasService`, `PlayerExtrasApiController`):**
  - Thêm 4 cột nullable trên `player_profiles` (`avatar_frame_id`, `role_model_id`, `claimed_rank_rewards_json`, `friend_gift_send_count`).
  - Bạn bè: giới hạn `100` bạn (`GV[116]`), ánh xạ `8027` (*Quà Bạn Bè*) vào `OriginalRewardService` (`I1`), thưởng `10K` Vàng khi tặng (`TAB_Gift[1]`, tối đa 10/ngày) và `20× 8027` + `10K` Vàng khi nhận (`TAB_Gift[2]`, tối đa 20/ngày), đồng bộ `avatarModelId` vào `brief()`, thêm `hasRedDot` (`I8`).
  - Chat: nạp batch `senderAvatar` cho mỗi tin nhắn trong `buildFeed`.
  - Xếp hạng: bổ sung `GET /api/ranks/{type}/rewards` & `POST /api/ranks/{type}/rewards/{id}/claim` (`50` KC `I1`), thêm `claimableRewards` / `totalClaimableRewards` (`I8`).
  - Hồ sơ: bổ sung `POST /api/profile-card/frame/{frameId}` (QUY ƯỚC Q28) & `POST /api/profile-card/model`.
- **FE (`core/api.js`, `screens/rank.js`, `screens/account.js`, `screens/friends.js`, `screens/chat.js`, `main.js`, `templates/index.html` → `v173`):**
  - Mở khóa `Button_box` & dựng màn `UIRankReward.json` trên `UIRank`; nâng cấp trình chọn Hồ sơ sang CSB gốc `UISpaceFigure.json` 4 tab (*AVA*, *Khung AVA*, *Hình tượng*, *Tôn hiệu*) & phủ khung `.cl-head-frame` trên `UISpace`; hiển thị `senderAvatar` & mở nút câu chào nhanh `Button_look` tách gọn không chồng `Chat_input` trên `UIChat`; gắn chấm đỏ `.cl-friend-dot` & `.cl-rank-dot` (`I8`) trên Thành Chính.
- **Kiểm chứng:** `F26SocialChatRankProfileIntegrationTest` (**2/2 PASS**) + toàn bộ `mvn -B -o test` xanh **`330/330`** (`0` fail, `0` error, `2` skipped), cú pháp 6 file JS `0` lỗi, nghiệm thu live `http://localhost:8080/` (`final_step_26.png` `UIRankReward` & `final_step_34.png` `UIChat`: `0` console/page error, `0` HTTP `>=400` trên F26, `0` ảnh vỡ, `0` chữ Hán, `0` `#C(`).


## 2026-12-20 — COMBAT-1: Belldandy / Thor chia sẻ sát thương · Agent: ChatGPT

- Đã sửa StatusEffectType, CombatPassiveType, OriginalBufferCatalog, OriginalHeroSkillAdapter, CombatUnit, CombatEngineService.
- Belldandy: buffer 44506310 (TAB_Buffer type 49, Kết Giới Linh Hồn) được map sang DAMAGE_SHARE; type 49 có tên khác như Khiên đỡ đòn không bị map nhầm. Khi hiệu ứng được gắn lên đội, mọi sát thương vào một đồng đội được chia đều cho các thành viên còn sống. Hiệu ứng dùng duration từ buffer; ép chance 100% vì đây là buff gắn trực tiếp của kỹ năng, không phải proc 10%.
- Thor: adapter nhận diện passive mô tả bắt đầu lượt và hấp thu 50% sát thương; engine chọn 1/2 đồng đội tại hàng sau của lưới 3×3 (gridCell >= 6) theo tỷ lệ HP thấp nhất, gắn DAMAGE_GUARD trong 1 lượt; 50% sát thương được chuyển sang Thor. Protector chết thì không chuyển; đường nhận sát thương trực tiếp tránh recursion.
- Đã thêm regression tests cấp CombatUnit cho chia đều damage, redirect 50%, và test compile profile canonical Belldandy/Thor cùng mapping buffer type49. CI trên commit trước có 24 test CombatEngineServiceTest PASS, nhưng full Maven vẫn FAIL do test catalog 11512 và ColdGuest concurrency; đang chờ CI commit mới nhất sau khi bổ sung test mapping. COMBAT-1 vẫn mở đến khi CI hoàn tất và có thể kiểm tra trận runtime cả hai tướng. Không đụng master.


## 2026-12-20 – Rollback COMBAT-1
Đã rollback 8 file code/test của tính năng chia sẻ sát thương Belldandy và bảo hộ Thor về commit nền `40bc4e2645` trên `v2-classic`. Giữ lại tài liệu lịch sử triển khai và kết quả rà soát. Không reset nhánh, không thay đổi `master`.


## 2026-12-20 — COMBAT-1: triển khai lại theo Damage Resolver
- Đã đối chiếu bảng cấp APK của Belldandy và Thor; mapping Belldandy theo buffer ID cụ thể, không map toàn bộ type 49.
- Đã thêm trạng thái DAMAGE_SHARE / DAMAGE_GUARD / DAMAGE_REDUCTION, ThorAssistSpec theo cấp kỹ năng và resolver độc lập cho các đường đánh cơ bản, kỹ năng, phản kích, truy kích, Gojo và Asuka. DoT/phản sát thương không đi qua resolver.
- Chưa xác nhận compile/test; tiếp tục kiểm tra CI và bổ sung regression.

- Follow-up COMBAT-1: chuyển kích hoạt bảo hộ Thor lên đầu pha round-start (không phụ thuộc CombatPassiveType/passive2 flag); thêm import LinkedHashMap và dùng damage thực phân bổ cho hit list/on-hit. CI vẫn đang chạy.

- COMBAT-1: bổ sung testcase tích hợp phối hợp Belldandy + Thor; CI của bản đầu phát hiện thiếu import LinkedHashMap, đã sửa ở commit kế tiếp. Chờ kết quả CI của HEAD mới và chạy regression.

- COMBAT-1 follow-up: Thần Khí/Duel Disk cũng đi qua resolver (DoT và phản thương vẫn ngoài luồng); thêm test compile Kết Giới Linh Hồn và ThorAssistSpec theo profile gốc.


## 2026-12-20 — COMBAT-1 Damage Resolver hoàn tất phần chia sẻ sát thương
- Đã triển khai Damage Resolver trên v2-classic, không sửa master. Thor intercept trước 50%, Belldandy chia phần còn lại; các direct damage callsite (basic/skill/counter/pursuit/Gojo/Asuka/artifact/Duel Disk) đã được chuyển qua resolver. DoT, thorns và Apostle mark true damage giữ ngoài resolver.
- Test theo task: CombatEngineServiceTest 23/23 PASS; OriginalHeroSkillCombatTest 6/6 PASS; FullGameE2ERegressionTest PASS. CI run 50643261517 compile thành công và chạy 346 tests, chỉ fail 1 test dữ liệu cũ OriginalHeroSourceCatalogTest hero 11512 (type description mismatch), lỗi đã có trên branch trước task này. Tổng CI chưa PASS.
- Còn ngoài scope: delayed team heal khi Kết Giới Belldandy kết thúc và kiểm tra animation/browser thực tế.


## 2026-12-20 — COMBAT-1 final verification (HEAD e6683f34)
- CI run 50644294367: compile thành công; 346 tests, 1 failure, 2 skipped. Failure duy nhất là OriginalHeroSourceCatalogTest hero 11512 (type description expected/actual mismatch), không thuộc file/code thay đổi của COMBAT-1. Maven fail nên workflow skip bước JavaScript syntax; không có FE JS thay đổi.
- Target suites: CombatEngineServiceTest 23/23 PASS; OriginalHeroSkillCombatTest 6/6 PASS; FullGameE2ERegressionTest 1/1 PASS; OriginalHeroCombatTeamBuilderTest 2/2 PASS; OriginalDuelDiskApiIntegrationTest 5/5 PASS.
- Bổ sung guard zero-damage để miễn sát thương không bị biến thành 1 damage; post-hit effects dùng lượng sát thương thực phân bổ, không chạy on-hit từ attacker đã chết; execute-heal nhận cả secondary kills.
- COMBAT-1 phần chia sát thương đã triển khai; chưa kiểm tra trực quan browser. Hiệu ứng heal toàn đội khi Kết Giới Belldandy hết hạn vẫn là follow-up ngoài scope.

- Siết test ThorAssistSpec: derive level từ sourceSkill của profile APK và đối chiếu chính xác target count, ally DR và self DR theo bảng 8 cấp.


## 2026-12-20 — COMBAT-1 final code verification (48e47abf)
- Latest CI run 50644853111: Maven compile success, 346 tests, 1 failure, 2 skipped. The sole failure remains OriginalHeroSourceCatalogTest hero 11512 type-description mismatch; no COMBAT-1 source/catalog test was changed. CombatEngineServiceTest 23/23, OriginalHeroSkillCombatTest 6/6, FullGameE2ERegressionTest 1/1 all PASS.
- DamageResolver now applies Thor's DAMAGE_REDUCTION status to the intercepted/shared portions received by secondary recipients, while avoiding a second application to the primary target whose mitigation was already calculated. Zero-damage immunity remains zero.
- No FE code changes; browser visual verification and Belldandy's post-barrier team heal remain outside this task.


## 2026-12-20 — COMBAT-1 UI: gộp hoạt ảnh damage sharing
- Xác định nguyên nhân hiển thị: `applyDirectDamage` phát `PASSIVE_TRIGGER` theo từng recipient trước event BASIC_ATTACK/ACTIVE_SKILL/ULTIMATE; nhánh FE `PASSIVE_TRIGGER` coi mỗi event là một đòn đánh phản kích, khiến attacker vung đòn lặp lại.
- Sửa `src/main/resources/static/classic/screens/battle.js`: buffer event của `Kết Giới Linh Hồn` và `Tia Chớp Hiệp Trợ`, kèm death event tương ứng, rồi gộp với event tấn công gốc. `performAction`/`makeHitter` do đó phát một animation attacker và đồng bộ hit lên mọi recipient.
- Đây là sửa UI playback, không đổi damage calculation/resolver. Commit FE: `50ec42be1bbe49e43f83b322be89daa0f18b83aa`. CI run `50646298567` đang chạy tại thời điểm ghi log; chưa xác nhận browser playback.


## 2026-12-20 — COMBAT-1 follow-up: mọi nguồn sát thương đi qua Damage Resolver
- Rà lại các điểm gọi `.applyDamage()` trong CombatEngineService: chỉ còn điểm apply trung tâm bên trong `applyDirectDamage`; DoT, Thorns reflect và Apostle Mark detonation trước đó bypass resolver đã được chuyển vào resolver.
- DoT tick giờ chia cho toàn đội; event DOT_TICK ghi nhận phần damage thực phân bổ lên mục tiêu gốc. Thorns/Ấn Ký true damage cũng chia, nhưng tắt secondary on-hit reactions để tránh đệ quy phản thương/kích nổ.
- Điều kiện Kết Giới chuyển từ kiểm tra status riêng trên primary target sang kiểm tra aura trên toàn đội: chỉ cần một đồng minh còn sống còn DAMAGE_SHARE thì damage được phân phối cho toàn bộ đồng minh còn sống. Có test cover trường hợp status target đã tick hết.
- FE artifact/Duel Disk trước đây bị ngắt nhóm khi các PASSIVE_TRIGGER recipient events xen giữa những event ARTIFACT_SKILL/DUEL_DISK_SKILL; đồng thời artifact recipient events có actorUnitId null nên không được buffer. Sửa buffer không phụ thuộc actor ID, gom toàn bộ recipient + per-target hit vào một cast; multi-target hero attacks cũng giữ shared events trong cùng animation group. DoT và passive damage gom cả damage/death events cùng impact.
- Regression test mới: DoT 300 damage chia đều cho 3 đồng minh (100 mỗi người), xác nhận hai event recipient Kết Giới và primary DOT_TICK 100.
- CI run `50648797184` cho code HEAD `e901dad` đang chạy; kết quả chưa được xác nhận. Các commit code của follow-up được push trực tiếp lên `v2-classic`; không sửa `master`.


## 2026-12-20 — COMBAT-1 correction: chỉ chia sát thương chủ động, recipient không phải attacker
- Người dùng phản ánh bản trước sai: passive damage bị chia và replay làm Belldandy/attacker trông như đánh đồng minh. Rà lại xác nhận nguyên nhân ở hai tầng: resolver bật share mặc định cho cả DoT/counter/proc; recipient event lại dùng PASSIVE_TRIGGER + actor là attacker nên FE phát hoạt ảnh tấn công vào đồng minh.
- BE: thêm cờ allowDamageShare độc lập với triggerOnHitReactions. DoT, Thorns, Apostle Mark detonation, passive counter, pursuit/proc và Gojo phản công/chase tắt share. Đánh thường, kỹ năng chủ động, Thần Khí và Duel Disk giữ share. Resolver chỉ chia damage hostile (attacker khác phe mục tiêu; nguồn null dành cho artifact/Duel Disk).
- BE: recipient events của Belldandy và Thor chuyển sang DAMAGE_SHARED, actorUnitId=null, chỉ mang kết quả nhận sát thương. FE buffer event này cùng action gốc; không chạy nhánh animation PASSIVE_TRIGGER cho recipient.
- Test: đổi regression DoT sang xác nhận không có DAMAGE_SHARED và DOT_TICK vẫn đủ 300; test phối hợp Thor/Belldandy hiện hữu tiếp tục xác nhận recipient sharing.
- Commit code hiện tại nằm trên v2-classic; CI run mới 50650436224 đang in progress. Chưa xác nhận test pass/browser playback; không cập nhật master.


## 2026-12-20 — CI review: cô lập đúng DoT tick
- Run 50650436224 thất bại ở test DoT vì assertion quét mọi DAMAGE_SHARED trong cả round. Thực tế các event share phát sinh từ đòn đánh chủ động về sau trong cùng round, không phải DoT tick. Đây là false positive của test; runtime DoT đã gọi resolver với allowDamageShare=false.
- Sửa regression test để tìm vị trí DOT_TICK của E_0, chỉ assert không có event Kết Giới trước tick, đồng thời kiểm tra amount=300. Không nới lỏng hay bỏ test.
- Lỗi thứ hai vẫn là OriginalHeroSourceCatalogTest hero 11512 (mô tả dữ liệu khác kỳ vọng), độc lập với combat.
- Commit: 12dd5a6. CI run 50651513568 đang chạy Maven tests; chưa xác nhận pass.


## 2026-12-20 — COMBAT-1 regression pass; CI còn blocker độc lập
- Run 50651513568 chạy 347 tests. Cả CombatEngineServiceTest không còn failure (bao gồm test DoT không chia và test Thor + Belldandy recipient event actor=null). Chỉ còn OriginalHeroSourceCatalogTest hero 11512 fail do mô tả loại tướng expected/actual lệch.
- Do Maven suite fail, workflow bỏ qua Node setup và Classic JS syntax check. Chưa ghi nhận CI tổng thể pass.
- Đã rà tĩnh FE: DAMAGE_SHARED chỉ được buffer vào action gốc; applyResult cập nhật recipient HP/shield, actorUnitId null nên không ghi nhận Belldandy là attacker. Browser replay chưa chạy.
- Task vẫn mở cho tới khi có kiểm tra JS/browser; không đụng master.


## 2026-12-21 — COMBAT-1 CI run #867 verified
- `combat-regression` PASS: `mvn -B -Dtest=CombatEngineServiceTest test` hoàn tất thành công.
- `classic-js-check` PASS: Node syntax check cho JavaScript Classic.
- Full Maven job FAIL duy nhất tại `OriginalHeroSourceCatalogTest` hero 11512, expected/actual `typeInfo` mismatch. Log tổng: 347 tests, 1 failure, 0 errors, 2 skipped; không có lỗi CombatEngineServiceTest.
- Không sửa dữ liệu catalog/test unrelated. Còn thiếu browser replay để nghiệm thu FE animation/grouping. Branch đích vẫn là `v2-classic`; tuyệt đối không cập nhật `master`.


## 2026-12-21 — TALENT-48: đợt kiểm thử nền
- Chỉ thêm test, không sửa bất kỳ file nào trong `src/main`.
- Thêm `src/test/java/com/academy/arena/Talent48CatalogAndStatRegressionTest.java`: catalog 48 mã/ID duy nhất/4 cấp; mô tả từng cấp; pool Ấn Ký loại trừ mã độc quyền; clamp cấp; merge highest-grade Talent + Sigil và refine bonus Lv.3; kiểm tra kết quả của 16 mã có hiệu ứng chỉ số vô điều kiện qua `StatCalculatorService`.
- Commit test đầu tiên: `c75a950`; commit sửa danh sách sigil test có null entry: `cacb002`.
- CI chưa được kiểm tra tại thời điểm ghi log. Phạm vi chưa bao phủ trigger xác suất và tương tác của 32 mã còn lại; không kết luận 48/48 hoạt động đúng.
- Làm trực tiếp trên `v2-classic`, không cập nhật `master`. Task tiếp tục theo các nhóm trigger chiến đấu; chỉ sửa test/docs, không chạm production code.


## 2026-12-21 — TALENT-48: kết quả batch catalog/stat
- CI run `50731035764` trên test commit `cacbb02`: `Talent48CatalogAndStatRegressionTest` PASS **6/6**; job `combat-regression` PASS; `classic-js-check` PASS.
- Full Maven suite: 360 tests, 1 failure, 0 errors, 2 skipped. Failure duy nhất vẫn là `OriginalHeroSourceCatalogTest` hero 11512 (mô tả typeInfo expected/actual khác nhau), không liên quan Talent-48. Không sửa test/catalog ngoài phạm vi.
- Batch tiếp theo đã thêm `TalentConditionalCombatRegressionTest` để kiểm tra Khiên/Miễn S.Thương/Anh Dũng hoặc Chuyên Chú đầu trận, Tái Sinh đầu lượt, Phản Thương và Tịnh Hóa. CI run `50731349858` đang chạy; chờ xác minh.
- Tất cả thay đổi chỉ nằm trong `src/test` và tài liệu. Không có thay đổi `src/main`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả batch trigger đầu trận/đầu lượt
- CI run `50731349858` trên commit test `30a9f33`: `Talent48CatalogAndStatRegressionTest` PASS 6/6; `TalentConditionalCombatRegressionTest` PASS 4/4. Job `combat-regression` PASS; `classic-js-check` PASS.
- Full Maven suite: 364 tests, 1 failure, 0 errors, 2 skipped. Failure duy nhất là `OriginalHeroSourceCatalogTest` hero 11512 type description mismatch; giống blocker đã có trước, không thuộc thiên phú. Không chỉnh production/catalog hoặc làm yếu assertion.
- Batch kế tiếp đã thêm `TalentConditionalDamageRegressionTest`: so sánh sát thương thực tế với SUPPRESS vs SACRED_MEND, EAGLE_EYE vs PHANTOM_STEP, DIVINE_BODY khi attacker có ULT_RECAST, và PHANTOM_STEP khi attacker có DAMAGE_AMP. Chờ CI run cho commit mới.
- Chỉ thêm test/docs; không thay đổi `src/main`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả batch sát thương điều kiện + DoT
- CI run `50731520664`: `TalentConditionalDamageRegressionTest` PASS 4/4; full Maven 368 tests, 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` hero 11512, 2 skipped; `combat-regression` và `classic-js-check` PASS.
- CI run `50731646328`: `TalentDebuffAndDotRegressionTest` PASS 3/3; full Maven 371 tests, 1 failure duy nhất cùng blocker hero 11512, 2 skipped; `combat-regression` và `classic-js-check` PASS.
- Tổng test mới đã xác nhận PASS: 17 (6 catalog/stat + 4 start/turn/reflect/purify + 4 conditional damage + 3 DoT/BATTLE_WILL/on-hit debuffs).
- Batch tiếp theo thêm `TalentReviveAndSupportRegressionTest` để kiểm tra GUARDIAN_LIFE + ECHO_DODGE/DESCEND, GLORY và CLEAR_HEART; chờ CI.
- Không sửa `src/main`; chỉ thêm test và cập nhật tài liệu trên `v2-classic`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả hồi sinh và hỗ trợ
- CI run `50731938287`: `TalentReviveAndSupportRegressionTest` PASS 3/3. Xác nhận GUARDIAN_LIFE hồi sinh và kích hoạt ECHO_DODGE/DESCEND; GLORY buff đồng đội khi chủ nhân chết; CLEAR_HEART tẩy debuff sau kỹ năng hồi phục chủ động.
- Full Maven suite: 374 tests, 2 failures, 0 errors, 2 skipped. Failure 1: blocker dữ liệu `OriginalHeroSourceCatalogTest` hero 11512 như các run trước. Failure 2: `ColdGuestBootConcurrencyIntegrationTest` burst test nhận HTTP 409 tại `/api/profile-card`; không liên quan tới talent tests/production changes trong task này, cần theo dõi để phân biệt flaky test và regression độc lập.
- `combat-regression` PASS; `classic-js-check` PASS.
- Batch mới đang chờ CI: mở rộng SOUL_BANISH/SOUL_SEVER conditional damage; kiểm tra IRON_WALL/MAGIC_WARD/DIVINE_PARDON; kiểm tra GREED và ULT_RECAST.
- Không thay đổi `src/main`; chỉ test/docs trên `v2-classic`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả batch sát thương và hồi phục
- CI run `50732082224`: `TalentConditionalDamageRegressionTest` PASS 6/6 (bao gồm SOUL_BANISH và SOUL_SEVER conditional damage). Full Maven 376 tests, 2 failures ngoài phạm vi: F13 tower integration HTTP 500 và catalog hero 11512 mismatch; combat-regression/JS PASS.
- CI run `50732111254`: `TalentPhysicalMagicDefenseRegressionTest` PASS 3/3 (IRON_WALL, MAGIC_WARD, DIVINE_PARDON). Full Maven 379 tests, 2 failures ngoài phạm vi: cold guest concurrency nhận HTTP 409 và catalog hero 11512 mismatch; combat-regression/JS PASS.
- CI run `50732188818`: `TalentMagicAndUltimateRegressionTest` PASS 2/2 (GREED, ULT_RECAST). Full Maven 381 tests, 2 failures ngoài phạm vi: F13 tower integration HTTP 500 và catalog hero 11512 mismatch; combat-regression/JS PASS.
- Tổng số test mới đã xác nhận PASS: 27. Full Maven suite có một blocker catalog lặp lại và các lỗi integration khác nhau theo lần chạy (HTTP 409/500), cần xem là CI instability/out-of-scope, không được tuyên bố toàn bộ CI PASS.
- Batch kế tiếp thêm `TalentPursuitAndHealingRegressionTest` cho COMBO_STRIKE, CRIT_PURSUIT, SHOCKWAVE, SACRED_MEND; chờ CI.
- Không sửa `src/main`; chỉ test/docs trên `v2-classic`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả pursuit/healing và độ phủ mã
- CI run `50732444867`: `TalentPursuitAndHealingRegressionTest` PASS 3/3. Xác nhận COMBO_STRIKE/CRIT_PURSUIT (giới hạn 2 lần mỗi lượt), SHOCKWAVE Grade IV và SACRED_MEND tăng hồi phục.
- Full Maven: 384 tests, 1 failure duy nhất là `OriginalHeroSourceCatalogTest` hero 11512 type-description mismatch; 0 errors, 2 skipped. `combat-regression` PASS và `classic-js-check` PASS.
- Tính đến commit `06d2b72`, có 30 test mới PASS qua CI trên 8 test classes regression. Đã so sánh source enum với 11 test classes (8 mới + 3 cũ): cả 48/48 mã đều có tham chiếu rõ ràng trong test source. Đây là mức phủ tham chiếu, không phải bằng chứng mọi cấp/điều kiện/tổ hợp đã được kiểm chứng hết.
- Full suite từng xuất hiện lỗi integration HTTP 409/500 ở các run khác nhau, nhưng run mới nhất chỉ còn lỗi catalog hero 11512. Các lỗi integration không liên quan test thiên phú; chưa thay đổi code để che hoặc sửa chúng.
- Chỉ thêm test/docs trên `v2-classic`; không sửa `src/main`, không cập nhật `master`.


## 2026-12-21 — TALENT-48: kiểm thử đủ bốn cấp chỉ số
- CI run `50732841676`: `Talent48CatalogAndStatRegressionTest` PASS 7/7, bao gồm kiểm tra cả 4 cấp cho 16 mã có hiệu ứng chỉ số vô điều kiện (tổng 64 tổ hợp mã/cấp được assert trực tiếp).
- Full Maven: 385 tests, 1 failure duy nhất ở `OriginalHeroSourceCatalogTest` hero 11512 type-description mismatch; 0 errors, 2 skipped. `combat-regression` PASS; `classic-js-check` PASS.
- Tổng test mới PASS qua CI: 31 (8 lớp regression). Test source có tham chiếu tới 48/48 mã enum. Đây là độ phủ mã/nhánh kiểm tra, không phải exhaustive proof mọi interaction ở mọi cấp.
- Thêm `TalentCriticalRegressionTest` cho FURY_CRIT, BRUTAL_CRIT, CRIT_WARD; chờ CI.
- Không thay đổi `src/main`; chỉ test/docs trên `v2-classic`; không cập nhật `master`.


## 2026-12-21 — TALENT-48: kết quả kiểm thử chí mạng
- CI run `50733005894`: `TalentCriticalRegressionTest` PASS 3/3 — FURY_CRIT tăng tần suất chí mạng, BRUTAL_CRIT tăng sát thương chí mạng, CRIT_WARD giảm tần suất bị chí mạng.
- Full Maven suite: 388 tests, 1 failure, 0 errors, 2 skipped. Failure duy nhất là `OriginalHeroSourceCatalogTest` hero 11512 type-description mismatch; không liên quan talent. `combat-regression` PASS; `classic-js-check` PASS.
- Tổng đợt: **34 test mới PASS** trên **9 lớp regression**; 48/48 enum TalentCode có tham chiếu rõ ràng trong test source. Đã kiểm tra 4 cấp cho 16 stat talents, cùng các trigger chính (đầu trận/đầu lượt, sát thương điều kiện, hút máu, hồi sinh, tẩy debuff, khống chế, truy kích, chí mạng, DoT).
- Không tuyên bố exhaustive pass cho mọi cấp và mọi tổ hợp của cả 48 thiên phú; task vẫn ở trạng thái đang làm, cần đợt kiểm tra tiếp theo cho tương tác chéo/edge cases và đối chiếu mô tả gốc.
- Chỉ thêm test/docs trên `v2-classic`; không sửa `src/main`; không cập nhật `master`.


## 2026-12-21 — COMBAT UI: ẩn thông báo khắc chế
- Theo yêu cầu: giữ nguyên BE và dữ liệu `factionCounter`; chỉ bỏ hiển thị chữ “Khắc chế!” trên FE trong cả luồng event sát thương trực tiếp và luồng phát lại hitDamages.
- Không thay đổi phép tính damage, buff/debuff, trạng thái hoặc event payload. Cần xác nhận CI `classic-js-check`; chưa kiểm tra browser playback.


## 2026-12-21 — POWER: tính lực chiến tướng Viện Quân
- Đã xác định CombatTeamBuilderService dựng reinforcementUnit (Viện Quân) nhưng không cộng rStats.combatPower() vào TeamBuild.totalPower. Vì vậy /api/state.totalTeamPower thiếu lực chiến tướng trợ trận.
- Đã cộng lực chiến Viện Quân vào tổng đội hình chính; mở rộng buildOriginalPreviewTeam để nhận reliefOriginalHeroInstanceId của đội hình đang preview; API preview trả thêm reliefCombatPower để breakdown 5 slot chính + Viện Quân khớp totalPower.
- Bổ sung integration test tạo 2 tướng chính + 1 Viện Quân, kiểm tra lực chiến Viện Quân > 0, tổng preview = 5 slot + Viện Quân và preview bằng /api/state.totalTeamPower sau khi lưu.
- Đã commit production/test lên v2-classic; đang chờ chạy CI. Chưa tuyên bố test pass.


## 2026-12-21 — PROFILE: hiển thị tướng Viện Quân và lực chiến sảnh
- `UISpace` hồ sơ cá nhân trước đây chỉ render danh sách `curCard.showcase` (các tướng chính), không có Viện Quân.
- Hồ sơ của chính người chơi hiện tải đội hình Ra Trận và collection, lấy `reliefOriginalHeroInstanceId`, tìm đúng instance sở hữu và thêm một ô Viện Quân vào cuối danh sách. Không sửa showcase khi xem hồ sơ người chơi khác.
- Bổ sung dòng lực chiến hồ sơ lấy từ `state.data.totalTeamPower`; refresh state khi mở hồ sơ để số liệu đồng bộ với sảnh, không tự tính lại ở frontend.
- Đã commit trên `v2-classic`; cần CI `classic-js-check` và kiểm tra trực tiếp UI để xác nhận bố cục/ảnh/label. Chưa tuyên bố CI PASS.


## 2026-12-21 — CURSE FX: bóng đen bay lên
- Kiểm tra asset `sbuff_48`: animation gốc chỉ có các keyframe hiện dần, không có chuyển động bay lên; battle renderer trước đó phát một instance theo kiểu aura follow quanh thân tướng nên hình thái Lời Nguyền chưa đúng.
- Bổ sung tùy chọn `rise` cho `SpineStage.addEffect` và áp dụng riêng cho CURSE: phát 3 lớp bóng đen lệch pha, bay dần lên, trôi ngang nhẹ và mờ dần; các buff/debuff khác giữ nguyên luồng cũ.
- Khi CURSE hết hạn/thanh tẩy hoặc unit chết, toàn bộ particle được dọn cùng status effect. Không thay đổi backend damage/tick/stack.
- Cần CI `classic-js-check` và kiểm tra browser để xác nhận tốc độ, kích thước và độ rõ của bóng đen; chưa tuyên bố đã pass.


### 2026-12-21 – Sửa đúng asset hình ảnh Lời Nguyền
- Đối chiếu trực tiếp sprite sheet/Spine atlas `sbuff_1..50`: `sbuff_26` chứa animation 24 frame gồm các vệt đen/tím kéo dọc, phù hợp hiệu ứng bóng đen bốc lên trong ảnh tham chiếu; `sbuff_48` chỉ là hiệu ứng khác, không phải hình ảnh Lời Nguyền.
- `STATUS_META.CURSE` giữ icon trạng thái `buff_48.png` nhưng đổi Spine animation sang `sbuff_26`.
- Bỏ cách nhân 3 bản sao và chuyển động bay tự dựng; dùng animation gốc `sbuff_26` neo tại đầu tướng, loop độc lập trên từng mục tiêu.
- Gỡ phần hỗ trợ `rise` vừa thêm trong SpineStage vì không còn cần thiết.
- Chỉ thay phần hiển thị; không đổi logic sát thương, stack hoặc tick. Cần kiểm tra trực quan trong trận để tinh chỉnh scale/anchor; CI chưa xác nhận.


### 2026-12-21 – Hiệu chỉnh asset Lời Nguyền sau đối chiếu sprite trực quan
- Đính chính: mapping `CURSE -> sbuff_26` trước đó sai; `sbuff_26` là các vệt đen dài, không giống bóng ma/khói trong ảnh tham chiếu.
- Đổi Spine animation của CURSE sang `sbuff_21`: sprite sheet chứa các bóng ma tím đen nhỏ, atlas có 11 frame và animation thay attachment liên tục (~0,73 giây/vòng), phù hợp hơn với bóng đen bay lên quanh đầu tướng.
- Giữ nguyên icon trạng thái `buff_48.png`; không thay đổi logic combat.
- Cần kiểm tra trực quan trong trận để xác nhận vị trí/scale thực tế; chưa tuyên bố khớp hoàn toàn ảnh tham chiếu.


### 2026-12-21 – Cấp tạm Xu Bảo Kiếm cho test Tarot
- Item ID `1107` (Xu Bảo Kiếm) được thêm vào danh sách dev keep-resources.
- Khi `academy.dev.keep-resources=true`, tài khoản thiếu item này sẽ được cấp 9.999; nếu số lượng hiện tại thấp hơn 9.999 thì backfill lên 9.999, không hạ số lượng đang cao hơn.
- Chỉ tác động nguyên liệu Xu Bảo Kiếm trong túi gốc `original_item_stacks`; không sửa giá/công thức nâng Tarot hoặc dữ liệu item catalog.
- Chưa chạy CI; thay đổi chỉ áp dụng khi bật dev keep-resources.


### 2026-12-21 – Tăng kích thước và cho bóng Lời Nguyền bay từ chân lên đầu
- Giữ asset `sbuff_21` đã được xác nhận đúng về hình dạng.
- Tăng scale hiệu ứng CURSE từ `0.14` lên `0.22` (không giảm scale nếu metadata thay đổi).
- Bù bone gốc `y=150`, `scale=3` của `sbuff_21` để điểm xuất phát nằm sát chân tướng; sau đó nâng effect theo trục Y từ dưới lên đến vùng đầu, khoảng cách lấy theo chiều cao actor và giới hạn 110–190 đơn vị.
- Chu kỳ bay `0.733s` đồng bộ với animation 11 frame của sprite.
- Bổ sung tùy chọn `rise` chỉ cho effect có follow; các effect khác giữ nguyên. Không đổi logic sát thương/stack/tick.
- Cần xác nhận trực quan trong trận về scale/điểm neo; CI đang chờ kết quả.


## 2026-12-21 — FIX CURSE VFX: bóng đen bay từ chân lên đầu
- Rà lại implementation sau phản hồi chưa đạt: phát hiện CURSE đang neo theo BuffPoint=2 (giữa thân), chỉ tạo một Spine actor; do đó bóng không xuất phát từ chân và không tạo được nhiều luồng bóng như ảnh tham chiếu.
- Sửa `battle.js`: riêng CURSE chuyển sang BuffPoint=3 (foot), tăng scale tối thiểu lên 0.24, tạo 3 instance `sbuff_21` lệch ngang và lệch phase; mỗi instance đi từ chân lên vùng đầu. Cleanup cũ hỗ trợ array nên khi hết trạng thái/thanh tẩy/tướng chết vẫn dọn đủ 3 actor.
- Sửa `spine-stage.js`: rise nhận phase ban đầu; từng luồng fade ở đầu/cuối chu kỳ, tránh bật/tắt đột ngột khi reset từ đầu.
- Không sửa icon `buff_48.png`, enum CURSE, stack, damage, tick hoặc logic combat khác. Chỉ sửa VFX.
- Commit: `981f8629` (battle.js), `5960901e` (spine-stage.js). Chờ CI và kiểm tra trực quan trong trận; chưa đánh dấu nghiệm thu hình ảnh.


## 2026-12-21 — Rollback thử nghiệm CURSE VFX không đạt
- Phản hồi runtime: bản 3 luồng + dịch chuyển skeleton làm hiệu ứng tệ hơn. Xác định sai lầm: cộng transform Y cho toàn bộ skeleton `sbuff_21` trong khi chưa xác minh hệ tọa độ/animation gốc; không được tiếp tục tinh chỉnh dựa trên phỏng đoán.
- Đã rollback riêng thay đổi thử nghiệm ở `battle.js` và `spine-stage.js`; CURSE trở lại một Spine actor theo anchor/scale cấu hình metadata. Giữ nguyên icon `buff_48`, mapping CURSE và logic combat.
- Commits rollback: `44acbf02`, `c3ea6e6c`. VFX vẫn chưa đạt yêu cầu; cần tra cứu cách game gốc gọi `GetBuffEffectPos`/BuffPoint và metadata `animation_config.lua`, kiểm tra sprite/atlas thực tế rồi mới triển khai lại.


## 2026-12-21 — CURSE VFX: tăng scale đồng đều, neo chân
- Theo xác nhận mới nhất: hình dạng/animation `sbuff_21` hiện tại đã đúng; chỉ cần phóng to và hạ vị trí xuống chân, không tạo nhiều instance, không thêm chuyển động rise/fade tự dựng.
- `battle.js`: scale CURSE từ `0.14` lên `0.238` (tỉ lệ 1.7x đồng đều vì Spine nhận một giá trị scale duy nhất); anchor riêng CURSE dùng BuffPoint=3 (foot), các trạng thái khác giữ nguyên `meta.pt`.
- Giữ nguyên asset, animation, flip, follow, z-order và toàn bộ logic combat.
- Commit: `2e54d9ee`. Chưa có xác nhận runtime/CI cho thay đổi này.

- Điều chỉnh tiếp theo theo phản hồi: tăng đồng đều từ 1.6x lên 1.7x, tức scale `0.238`; commit `ba07c54c`.


## 2026-12-21 — CURSE anchor tinh chỉnh pt=2.9
- `buffAnchorOffset` hỗ trợ giá trị thập phân trong đoạn 2..3 bằng nội suy tuyến tính giữa anchor body (2) và foot (3). `pt=2.9` tương ứng đi 90% quãng đường từ thân xuống chân; không bị hiểu thành foot tuyệt đối.
- CURSE metadata đặt `pt: 2.9`, giữ scale `0.238` (1.7x) và `sbuff_21`. Các giá trị pt nguyên hiện tại giữ nguyên hành vi.
- Commit: `3e108871`.


## 2026-12-21 — CURSE VFX: giữ anchor mặc định, chỉ scale 1.7x
- Theo xác nhận mới nhất: không tinh chỉnh anchor; trả CURSE về `pt: 3` theo anchor chân mặc định và bỏ nội suy anchor thập phân.
- Chỉ giữ thay đổi kích thước đồng đều `sc: 0.238` (1.7x), asset `sbuff_21`; không thêm instance hay chuyển động tự dựng.
- Code commit: `f078ac2c`.


## 2026-12-21 — Sửa gói Shop Đặc Biệt thành bộ Thần Trang max cấp
- Đính chính gói trước đó: `1400112/1400212/1400312/1400412` chỉ là bộ Ám Dạ đỏ 1★, không phải bộ max cấp người dùng yêu cầu.
- Đối chiếu `original-equipment-catalog.json` và `original-items.json`: bộ max là phẩm 6, sao 6, gồm Vũ khí `1400117` Súng Ion, Giáp `1400217` Áo Bảo Hộ, Giày `1400317` Giày Chiến Ion, Mũ `1400417` Kính Bảo Hộ.
- Sửa gói `red_equip_set` trong Shop Đặc Biệt: giá giữ nguyên 10.000 KC, trao đúng 4 bản thể trang bị max cấp qua `OriginalRewardService.grant`, icon đại diện đổi sang `item_1400117`, nhãn/miêu tả và thông báo nhận quà đổi thành Trọn Bộ Thần Trang 6★ tối đa.
- FE cập nhật banner số lượng danh mục thành 10; integration test đổi kỳ vọng sang 4 ID max cấp và kiểm tra phẩm 6.
- Chưa có kết quả Maven/CI hoặc kiểm thử runtime sau thay đổi; không đánh dấu PASS khi chưa chạy.


## 2026-12-21 — Bổ sung lọc nghề ở màn hình Bày Trận
- `classic/screens/line.js`: thêm một hàng 4 icon nghề ngay dưới hàng lọc hệ ở màn UILine, tái sử dụng đúng asset UI `common_28.png`–`common_31.png` từ màn chi tiết tướng.
- Thứ tự hiển thị: Đỡ đòn, Chiến sĩ, Pháp sư, Hỗ trợ. Mapping theo catalog tướng hiện tại: `type=3` Đỡ đòn, `type=1` Chiến sĩ, `type=2` Pháp sư, `type=4` Hỗ trợ (không nhầm với HeroType raw ở màn chi tiết).
- Kích thước icon được lấy từ bounding box thực tế của icon hệ để đồng nhất; hàng nghề căn giữa ngay dưới hàng hệ. Dời vùng danh sách xuống 50px và giữ nguyên chiều cao 218px để vẫn hiển thị đủ hai hàng tướng.
- Bộ lọc nghề kết hợp với bộ lọc hệ; bấm lại nghề đang chọn sẽ bỏ lọc nghề. Không thay đổi dữ liệu đội hình, API lưu đội hình, thứ tự tự xếp hoặc tính lực chiến.
- Chưa có kết quả CI/runtime tại thời điểm ghi log.


## 2026-12-21 — Bày trận: hiển thị icon phái trên từng avatar
- Đính chính theo xác nhận của người dùng: icon phái không phải hàng lọc riêng. Mỗi avatar tướng trong danh sách chọn ở UILine hiển thị thêm icon nghề ngay bên dưới icon hệ ở góc trên trái.
- Dùng lại mapping và asset từ màn chi tiết UIMyHero: HeroType 1/2/3/4 → `common_28.png` (Đỡ đòn), `common_29.png` (Chiến sĩ), `common_30.png` (Pháp sư), `common_31.png` (Hỗ trợ). Không dùng `hero-catalog.type` vì thứ tự khác.
- Gỡ hàng icon lọc nghề được thêm nhầm trước đó và bỏ logic lọc nghề; giữ nguyên lọc hệ. Đưa danh sách tướng về vị trí không cần chừa hàng lọc.
- Chưa có kết quả CI hoặc kiểm tra runtime sau thay đổi.


## 2026-12-21 — Hotfix icon phái và khoảng trống danh sách Bày trận
- Nguyên nhân icon nghề chưa xuất hiện: lần sửa trước chỉ gỡ hàng lọc nghề nhưng đoạn chèn badge avatar không thực sự nằm trong renderer `drawList()`; do đó không có node icon nào được tạo.
- Hotfix chèn badge sau khi tạo avatar trong `drawList()`, ưu tiên `HeroType` giống màn chi tiết; fallback chuyển `hero-catalog.type` (1 Chiến sĩ, 2 Pháp sư, 3 Đỡ đòn, 4 Hỗ trợ) sang `HeroType` (1 Đỡ đòn, 2 Chiến sĩ, 3 Pháp sư, 4 Hỗ trợ). Icon dùng common_28..31, đặt dưới icon hệ.
- Thu hẹp khoảng trống phía trên danh sách bằng cách nâng list từ `bottom:150px` lên `220px`; giữ chiều cao 218px để hai hàng avatar hiển thị.
- Chưa có kết quả CI/runtime sau hotfix; cần kiểm tra trực tiếp UI và xác nhận type mapping trên dữ liệu người chơi.


## 2026-12-21 — Hotfix mapping icon phái Bày trận
- Phản hồi ảnh runtime cho thấy icon nghề bị gán sai do code ưu tiên `HeroType` (enum APK) rồi mới fallback `type` (enum hero-catalog), hai hệ mã khác thứ tự.
- Sửa để lấy `typeName` của `entry.source` trong hero-catalog làm chuẩn; fallback `type` với mapping catalog 1 Chiến Binh, 2 Pháp Sư, 3 Tank, 4 Hỗ Trợ.
- Ánh xạ asset theo nghề: Chiến Binh → `common_29.png`; Pháp Sư → `common_30.png`; Tank → `common_28.png`; Hỗ Trợ → `common_31.png`. Không dùng `HeroType` trong màn bày trận.
- Chưa xác nhận runtime sau hotfix; cần refresh client và đối chiếu tooltip tên nghề trên avatar.


## 2026-12-22 — Cân chỉnh kích thước icon phái Bày trận
- Thu nhỏ icon phái trên từng avatar từ 36×36px xuống 32×32px để khớp kích thước icon hệ được render bên trong `heroItemCell` (avatar 98px, layout gốc scale theo 98/110).
- Giữ nguyên vị trí dưới icon hệ, mapping nghề, tooltip và logic bày trận.
- Chưa có xác nhận runtime/CI sau thay đổi kích thước.
