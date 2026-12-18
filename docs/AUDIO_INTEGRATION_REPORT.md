# Báo Cáo Tiến Độ Ghép Hệ Thống Âm Thanh — Học Viện Bá Vương (v2-classic)

> **Cập nhật lần cuối:** 2026-12-18  
> **Trạng thái hiện tại:** ✅ **HOÀN THÀNH 100% — PASS TOÀN BỘ 3/3 LƯỢT KIỂM THỬ** (`0` console error, `0` HTTP `>= 400`, `0` lỗi tải/decode audio, `0` ký tự tiếng Trung)

---

## 1. Tổng Quan Kho Âm Thanh APK Gốc Đã Khai Thác

Nguồn gốc: `C:\Users\ADMIN\Downloads\game\assets\res\music\` → đồng bộ 100% sang `src/main/resources/static/classic-game/res/music/` (`484` file `.ogg`, tổng dung lượng `~38.0 MB`).

| Hạng mục | Thư mục đích | Số file | Chi tiết ánh xạ từ Lua gốc |
|---|---|---:|---|
| **Âm thanh nền (BGM)** | `/classic-game/res/music/bgm/` | **4** | `login.ogg`, `pick.ogg` (Thành Chính), `afk.ogg` (Treo máy / Ra Trận), `fight.ogg` (Chiến Đấu) |
| **Hiệu ứng UI & Thoại** | `/classic-game/res/music/ui/` | **258** | `16` UI SFX cốt lõi (`click`, `win`, `lose`, `ui_getgoodsmall`, `characterlvup`, `ui_herolevelup`, `callcharacter`, `callfirst`, `callsecond`, `highcallcharacter`, `highfirst`, `ui_invasion`, `ui_tiger_*`), **`84` giọng tướng (`ui_<Voice>.ogg`)**, **`86` giọng Tiếp Ứng (`ui_support_*.ogg`)**, `36` thoại FirstFight, `19` thoại MainStory, `17` thoại/SFX Support |
| **Âm thanh kỹ năng chiến đấu** | `/classic-game/res/music/effect/` | **192** | `192` file `StartSound_<id>.ogg` ánh xạ qua `TAB_EffectPerfor_1.lua` (`224` bản ghi `PerforID`, phủ `94` đầu mục tướng/skin) |
| **Âm thanh hướng dẫn** | `/classic-game/res/music/guide/` | **30** | `1.ogg` .. `30.ogg` |
| **Tổng cộng** | `/classic-game/res/music/` | **484** | Sinh manifest [original-audio-map.json](../src/main/resources/static/classic/data/original-audio-map.json) kiểm chứng `484/484` header `OggS` hợp lệ, `0` lỗi tham chiếu |

---

## 2. Kiến Trúc & Danh Sách File Đã Ghép 4 Trụ Cột Âm Thanh

| # | Trụ cột | File nguồn đã ghép | Trạng thái |
|---|---|---|---|
| 1 | **Audio Engine & Cài Đặt (`UISpaceSetUp`)** | `engine/audio.js`, `UISpaceSetUp.json`, `art-src/tools/hvbv_audio_map.mjs` | ✅ Đã ghép & đã chỉnh sửa sau Lượt 1 |
| 2 | **Âm thanh nền (BGM)** | `main.js` (`pick`), `hook.js` (`afk`), `battle.js` (`fight` push/pop theo stack) | ✅ Đã ghép |
| 3 | **Hiệu ứng (UI + Combat SFX)** | `engine/csb-ui.js` (global `click` & `ui_getgoodsmall`), `summon.js`, `faction-summon.js`, `treasure.js`, `heroes.js`, `original-hero-popups.js`, `original-hero-tabs.js`, `research.js`, `battle.js` (`win`/`lose`/`ui_invasion` + impact SFX) | ✅ Đã ghép |
| 4 | **Âm thanh tướng & Tiếp Ứng (Voice)** | `heroes.js` (`UIMyHero` mở + chạm `Image_draw`), `summon.js` (`UIObtain`), `faction-summon.js`, `research.js` (Thức Tỉnh), `support.js` (`TAB_HeartenVoice` 6 SceneType) | ✅ Đã ghép |
| 5 | **Âm thanh thi triển kỹ năng (Skill Cast)** | `battle.js` (`StartSound_<id>.ogg` theo `TAB_EffectPerfor.pid` + Hero Voice khi tung Tuyệt Kỹ/KN chủ động + Impact/Crit/Heal/Buff/Debuff/Shield/Death/Artifact/DuelDisk SFX) | ✅ Đã ghép |

---

## 3. Nhật Ký Kiểm Thử 3 Lượt (3-Round Verification)

### Lượt 1 — Kiểm tra toàn diện tài nguyên, mapping & kích hoạt trực tiếp trên trình duyệt
- **Kết quả kiểm tra tĩnh:** `13/13` file JS pass cú pháp ESM; `484/484` file `.ogg` hợp lệ header `OggS`; `0` broken references trong `original-audio-map.json`; `mvn process-resources` thành công.
- **Kết quả kiểm tra trực tiếp (`http://localhost:8080`):**
  - Console errors: **0** | Audio `.ogg` HTTP 4xx/5xx/404: **0** | Ký tự tiếng Trung: **0**
  - Đã xác nhận phát thực tế qua HTTP 200/206: `pick.ogg`, `afk.ogg`, `fight.ogg`, `click.ogg`, `ui_getgoodsmall.ogg`, `callcharacter.ogg`, `highcallcharacter.ogg`, `win.ogg`, `lose.ogg`, `ui_12516.ogg`, `ui_31517.ogg`, `ui_support_1.ogg`, `StartSound_31517310.ogg`, `StartSound_41301110.ogg`.
- **Các lỗi phát hiện ở Lượt 1 & cách khắc phục:**
  1. **[P1 Visual — `battle.js`]:** Nút loa `.cb-mute` (`right:18px; bottom:1080px`) đè lên chữ `"Thoát"` của `Button_fight_close` trong trận đánh → **Đã sửa:** chuyển `.cb-mute` sang góc trên-trái (`left:18px; bottom:1098px`), đối xứng sạch với `"Thoát"`.
  2. **[P2 Visual — `main.js`]:** Ô thứ 5 trong sub-menu Thành Chính dùng `ui_spacesetup_1.png` (là nền kem, không phải icon tròn) gây ra ô vuông trắng trống → **Đã sửa:** gỡ ô thừa này khỏi `ListView_sys_1` (giữ nguyên 4 icon gốc `Hạng / Thư / Bạn / Ngày`), giữ nút loa nhanh `Button_audio_quick` (`🔊`) sắc nét trên góc phải thanh tiêu đề.
  3. **[P2 Visual — `engine/audio.js`]:** Khung thanh trượt âm lượng & 3 nút nghe thử trong `UISpaceSetUp` bị tràn xuống quá mép dưới khung kem và nhãn `"Âm lượng hiệu ứng / giọng nói"` xuống 2 dòng → **Đã sửa:** nâng khung lên `bottom: 410px; width: 572px`, ẩn `Panel_line` thừa, mở rộng nhãn `196px` với `white-space: nowrap` để 1 dòng sắc nét và nằm gọn hoàn toàn trong khung kem.
  4. **[P2 Side-effect — `faction-summon.js` + `main.js`]:** Đóng `UIHighCall` bằng `Button_back` chưa khôi phục thanh hoạt động `UICityActivity` → **Đã sửa:** phát sự kiện `classic:city-visible` khi bấm `Button_back` đóng `UIHighCall` để bật lại `setCityMode(true)`.
  5. **[P2 Combat Audio & Telemetry — `engine/audio.js` + `battle.js`]:** Bổ sung phát `ui_invasion.ogg` khi vào mọi trận đánh trong `playBattle()`, bật thoại tướng chủ động cho cả `ULTIMATE` & `ACTIVE_SKILL` (cooldown 2.4s chống chồng thoại), và gắn DOM telemetry `data-audio-*` trên `<html>` giúp xác minh 100% các kênh audio (kể cả khi buffer đã cache WebAudio).

### Lượt 2 — Kiểm tra chuyên sâu chiến đấu, chuyển màn, cài đặt bật/tắt & tình huống biên
- **Kết quả kiểm tra trực tiếp (`http://localhost:8080`, `?v=c40`):**
  - Console errors: **0** | HTTP `>= 400`: **0** | `data-audio-errors`: **0** | Ký tự tiếng Trung: **0**
  - **Toàn bộ 5 bản sửa Lượt 1 đều PASS:**
    - `UICity`: sub-menu 4 icon gốc sạch đẹp, hết ô vuông trống (`step_841_shot_1_r2_city.png`).
    - `UISpaceSetUp`: 3 nhãn thanh trượt 1 dòng sắc nét, khung nút nghe thử nằm gọn 100% trong thẻ kem, bật/tắt cả 3 công tắc đổi đồng bộ `data-audio-muted` & `🔊/🔇` (`step_843_shot_1_r2_audio_settings.png`).
    - `UIHighCall`: đóng về Thành Chính khôi phục đầy đủ thanh `UICityActivity`.
    - `UIFight`: nút loa `.cb-mute` nằm gọn góc trên-trái, không đè `"Thoát"` (`step_854_shot_1_r2_battle.png`).
    - Toàn bộ 7 kênh telemetry kích hoạt đầy đủ: `{"bgm":13,"ui_sfx":35,"hero_voice":5,"skill_cast":3,"skill_voice":4,"support_voice":2,"combat_sfx":20}` (phát thực tế `StartSound_32404110`, `StartSound_31406310`, `ui_31406`, `ui_22404`, `ui_12516`, `ui_support_1/2`, `ui_invasion`, `win`, `lose`).
- **2 điểm biên nhỏ phát hiện ở Lượt 2 & cách khắc phục:**
  1. **[P2 Async BGM Race — `engine/audio.js`]:** `playBgm()` ghi telemetry trước khi `startBgmTrack()` cập nhật `currentBgmKey` và tạo mới `new Audio(url)` mỗi lần chuyển cảnh, khiến `data-audio-bgm` trễ 1 nhịp khi đổi màn nhanh và sinh `net::ERR_ABORTED` khi hủy luồng tải cũ → **Đã sửa:** tái sử dụng `bgmPool` (giữ sẵn từng đối tượng `<audio>` cho `pick/afk/fight/login` đúng chuẩn `AudioUtils.soundsid` của APK), bổ sung bộ đếm `bgmSeq` và đồng bộ `currentBgmKey` ngay lập tức khi manifest đã nạp.
  2. **[P2 UI Side-effect — `screens/support.js`]:** Bấm `Button_back` đóng `UISupport` chưa khôi phục thanh `UICityActivity` → **Đã sửa:** phát sự kiện `classic:city-visible` khi bấm `Button_back` thoát `UISupport`.

### Lượt 3 — Kiểm thử hồi quy toàn bộ hệ thống (Final Pass — `?v=c41`)
- **Kết quả tổng thể:** ✅ **PASS 5/5 hạng mục — 100% ĐẠT**
  - Console errors / uncaught errors: **0**
  - HTTP `>= 400` errors: **0**
  - `data-audio-errors`: **0**
  - `.ogg` `ERR_ABORTED` khi chuyển màn nhanh: **0** (`oggAbortedBeforeCount: 0`, `oggAbortedAfterCount: 0`)
  - Ký tự tiếng Trung (`[\u4e00-\u9fff]`): **0**

| # | Hạng mục kiểm thử Lượt 3 | Kết quả | Chi tiết xác minh |
|---|---|---|---|
| 1 | Thành Chính (`UICity`) + Autoplay Unlock | ✅ PASS | `data-audio-manifest="484"`, `data-audio-unlocked="1"`, `data-audio-bgm="pick"`, `data-audio-desired-bgm="pick"`, `data-audio-errors="0"`. |
| 2 | Cài Đặt Âm Thanh (`UISpaceSetUp`) + 3 nút nghe thử + Mute/Unmute | ✅ PASS | 3 nút thử (`ui_getgoodsmall`, `ui_12516`, `StartSound_31517310`, `ui_31517`) chạy sạch; bật/tắt cả 3 công tắc đồng bộ `data-audio-muted="1"/"0"` & `🔇/🔊`; không tràn khung, không xuống dòng nhãn. |
| 3 | Tiếp Ứng (`UISupport` → `UISupportMain`) + khôi phục `UICityActivity` | ✅ PASS | `support_voice = 2` (`ui_support_1`, `ui_support_2`); bấm `Button_back` thoát `UISupport` khôi phục đầy đủ `Quà VIP / Phúc Lợi / Quà Online / Giftcode`. |
| 4 | Giọng Tướng (`UIMyHero`) + Triệu Hồi (`UICall`) | ✅ PASS | Mở chi tiết `Angewomon` & chạm `Image_draw` tăng `hero_voice` (`ui_12516`); mở `Triệu Hồi` phát `ui_sfx:callcharacter`. |
| 5 | Chiến Đấu & đồng bộ BGM tức thì (`pick ↔ afk ↔ fight`) | ✅ PASS | Vào `Tokyo 5` đổi ngay `fight`/`fight` + `ui_invasion`; chiến đấu `×1` phát `StartSound_42402110`, `ui_12516`, `ui_42402`, `combat_sfx` (`10`), `ui_sfx:win`; đóng `UIWin` khôi phục ngay `afk`/`afk`; về Thành Chính khôi phục ngay `pick`/`pick`; đổi nhanh 400ms giữa `Ra Trận ↔ Thành Chính` giữ khớp 100% `data-audio-bgm === data-audio-desired-bgm`. |

- **Telemetry cuối phiên (`<html>` tại Step 905):**
  ```json
  {
    "manifest": 484,
    "unlocked": true,
    "muted": false,
    "bgm": "pick",
    "desiredBgm": "pick",
    "errors": 0,
    "counts": {
      "bgm": 10,
      "ui_sfx": 33,
      "hero_voice": 6,
      "skill_cast": 2,
      "skill_voice": 3,
      "support_voice": 2,
      "combat_sfx": 10
    }
  }
  ```

- **Kiểm chứng giải mã PCM WebAudio thực tế (`?v=c43`, sau khi nâng cấp BGM sang WebAudio `fetch + decodeAudioData + GainNode`):**
  - Đã xử lý triệt để vấn đề header `Content-Type: audio/ogg;charset=UTF-8` + `X-Content-Type-Options: nosniff` (do `server.servlet.encoding.force=true`) và race condition `AudioContext.resume()` ở cú click đầu tiên.
  - Kết quả đo thực tế trên trình duyệt: `ctxState="running"`, `ctxTime: 1.05s → 6.98s`, `bgmPlaying=true`, `bgmMode="webaudio"`, `bgmDur=183.0s` (`pick.ogg`), `sfxPlayed=5`, `lastDecodeDur=5.13s`, `lastPlayErr=""`, **6/6 `.ogg` HTTP 200**, **0 lỗi / 0 `ERR_ABORTED`**.

---

## 4. Danh Sách Tệp Đã Tạo / Cập Nhật

- **Tài nguyên & Công cụ ánh xạ:**
  - `src/main/resources/static/classic-game/res/music/{bgm,ui,effect,guide}/*.ogg` (`484` file gốc APK)
  - `art-src/tools/hvbv_audio_map.mjs`
  - `src/main/resources/static/classic/data/original-audio-map.json`
  - `src/main/resources/static/assets/hvbv-pack/ui/layouts/UISpaceSetUp.json`
- **Engine & Màn hình Classic UI:**
  - `src/main/resources/static/classic/engine/audio.js`
  - `src/main/resources/static/classic/engine/csb-ui.js`
  - `src/main/resources/static/classic/main.js`
  - `src/main/resources/static/classic/screens/battle.js`
  - `src/main/resources/static/classic/screens/hook.js`
  - `src/main/resources/static/classic/screens/heroes.js`
  - `src/main/resources/static/classic/screens/original-hero-popups.js`
  - `src/main/resources/static/classic/screens/original-hero-tabs.js`
  - `src/main/resources/static/classic/screens/summon.js`
  - `src/main/resources/static/classic/screens/faction-summon.js`
  - `src/main/resources/static/classic/screens/research.js`
  - `src/main/resources/static/classic/screens/support.js`
  - `src/main/resources/static/classic/screens/treasure.js`
  - `src/main/resources/templates/index.html` (`?v=c41`)
