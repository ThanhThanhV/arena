# Thêm tướng mới từ một tấm ảnh

Tài liệu giao cho AI làm tướng (Gemini). Đọc hết trước khi viết dòng code nào.
Phiếu của từng tướng: chép `mau-yeu-cau.md`. Ví dụ đã điền: `zoro.md`.

## 0. Luật

1. **Chỉ được vẽ mới hình tướng.** Mọi hiệu ứng kỹ năng (chém, nổ, đạn, hào quang, cảnh nền) lấy từ `res/seffect` có sẵn. Không vẽ, không tô lại màu, không nhét vệt chém vào rig. Đây là ngoại lệ duy nhất của quy tắc 1, 4, 5 trong `CLAUDE.md`; các quy tắc khác giữ nguyên. Riêng Zoro có bộ hiệu ứng vẽ riêng, làm theo `zoro-hieu-ung.md`.
2. **Chọn hiệu ứng bằng mắt.** Mở `hieu-ung/trang-XX.webp`, nhìn hình rồi mới ghi mã. Không đoán theo tên. Hiệu ứng có hình nhân vật khác bên trong (ví dụ `43503010111#5` có Saber) thì không dùng.
3. **Không chép tướng khác rồi đổi tên.** Được mượn cách viết script của tướng tương tự, nhưng mục tiêu, số liệu, điều kiện phải đúng mô tả của chủ dự án.
4. **Nguồn thật là bảng `TAB_*_<heroId>.lua`.** Không sửa tay `effects.json`, `hero-catalog.json`, `original-*.json`: chúng được sinh ra và sẽ bị ghi đè. `run-local.ps1` sinh lại `effects.json` mỗi lần chạy game.
5. **Không sửa số trong test cho qua, không đặt cờ "có hình" khi chưa có file.**
6. **Không làm hỏng tướng cũ.** Script sinh JSON ghi đè cả file, kể cả những dòng đã chỉnh tay. Làm đúng chặng 4d.
7. **Không rõ hoặc không làm được thì dừng và hỏi.** Không tự thay bằng thứ gần giống rồi báo xong.

Mẫu đúng để noi theo: **Naruto 51518** (`TAB_*_51518.lua`, `NarutoHeroTest.java`, mục 3cw trong `docs/BE_ORIGINAL_AUDIT.md`).

## 1. Quy trình: 5 chặng, dừng ở chặng 1 và 2 để chờ duyệt

### Chặng 1. Phiếu thiết kế (chưa code) → DỪNG chờ duyệt

Từ ảnh và phiếu yêu cầu, trả về đúng 3 bảng:

**A. Nhận dạng từ ảnh:** tóc, mắt, trang phục, vũ khí (mấy món, cầm ở đâu), màu chủ đạo, chi tiết không được mất.

**B. Kỹ năng:** mỗi câu trong mô tả thành một dòng.

| Câu mô tả | Mã mục tiêu | Script / hiệu ứng số | Tướng đang có cơ chế này | Cần code Java? |
|---|---|---|---|---|

Câu nào chưa có cơ chế trong game thì ghi rõ "CHƯA CÓ", không lờ đi.

**C. Hiệu ứng:** mỗi ô đưa 2–3 mã để chủ dự án chọn.

| Chiêu | Vị trí | Mã `id#animIdx` | Trang ảnh | Vì sao hợp |
|---|---|---|---|---|

### Chặng 2. Hình tướng → DỪNG chờ duyệt

Vẽ 2 kiểu từ cùng một ảnh:

**Tranh minh họa** (giữ phong cách ảnh gốc). `<id>` = heroId + `1`, ví dụ 115151.

| File trong `res/icon/` | Cỡ | Nền | Nội dung |
|---|---|---|---|
| `HeroDraw/herodraw_<id>.png` | 1080×1920 | có nền | toàn thân, tranh triệu hồi |
| `HeroSee/herosee_<id>.png` | 1080×1920 | trong suốt | toàn thân, không hiệu ứng xung quanh |
| `HeroMvp/heromvp_<id>.png` | 810×760 | trong suốt | nửa thân |
| `BigMove/bigmove_<id>.png` | 1080×250 | trong suốt | dải cắt cảnh, thấy rõ mắt |
| `HeroRewardHead/herorewardhead_<id>.png` | 188×272 | có nền | chân dung dọc |
| `HeroHead/herohead_<id>.png` | 100×100 | có nền | mặt |
| `Skill/skill_<heroId><1..4>1.png` | 96×96 | có nền | 4 icon, không chép của tướng khác |

Bản tách nền phải sạch: không còn mảng trắng hay mảng nền kẹt giữa tay, vũ khí, tà áo.

**Chibi để làm rig**: đầu to khoảng 1/3 chiều cao, quay mặt sang **phải**, viền đậm như tướng gốc. Vẽ thành **tấm mảnh rời** trên nền trong suốt, không mảnh nào chạm nhau:

- đầu (kèm tóc, đồ cắn ở miệng), thân, tay trước + vũ khí, tay sau + vũ khí, chân trước, chân sau, tà áo / áo choàng, bóng đổ;
- khớp vai, háng, cổ vẽ dư ra một đoạn tròn để khi xoay không hở;
- không có mảnh nào là hiệu ứng.

### Chặng 3. Rig Spine 3.5

File: `res/sanim/sanim_<id>.json`, `.atlas`, `.png`. Phiên bản ghi `3.5.35`.

- Gốc (0,0) ở giữa hai bàn chân, mặt quay phải, cao khoảng 455 đơn vị. Phe địch do game tự lật.
- Đủ động tác: `holdon` (thở, lặp), `move` (chạy, lặp), `go`, `linkg`, `back`, `linkb`, `att`, `skill`, `ultimateskill`, `behit`, `death`, `win`, `stop`, `shihua`, `black`.
- Mốc sự kiện là lúc trúng đòn và là lúc hiệu ứng nổ. **Thiếu thì sát thương hiện sai nhịp:**
  - một nhịp: `faqi_1` ở `att`, `faqi_11` ở `skill`, `faqi_21` ở `ultimateskill`;
  - nhiều nhịp: `chufa_<nhóm>_<tổng>_<còn lại>`, đếm lùi, ví dụ 3 nhát ở `skill`: `chufa_11_3_3`, `chufa_11_3_2`, `chufa_11_3_1`;
  - động tác nào cũng kết thúc bằng `back`.
- `skill` và `ultimateskill` phải khác `att` rõ rệt: có lấy đà, dồn trọng tâm, vung, thu về. Không chỉ xoay tay.
- Ghi điểm đầu, thân, chân và điểm phát chiêu vào `src/animation_config_<heroId>.lua` (mẫu: `animation_config_51518.lua`).

### Chặng 4. Dữ liệu và code

**4a. Bảng.** Tạo `src/data/TAB_<Tên>_<heroId>.lua`, chép bố cục từ bộ `_51518`, tên cột ở dòng `TAB_X[-1]` của file `_1.lua`. Bắt buộc: Hero, Skill, Effect, EffectPerfor, Trigger, Buffer, Item, Biography, HeroFavorGift, BreakThrough, ElevateStar, StarModel, RoleHead, RoleModel.
Đặt ở **cả hai nơi**: `C:\Users\ADMIN\Downloads\game\assets` (server đọc) và `src/main/java/com/academy/arena/game/assets` (bản sao trong repo). Ảnh và rig cũng vậy. Bảng là UTF-8, xuống dòng `\n`.

**4b. Diễn hoạt.** Ba dòng `TAB_EffectPerfor`: `<heroId>010` đánh thường, `<heroId>110` kỹ năng 1, `<heroId>310` chiêu cuối. Cột `PerforID` của `TAB_Effect` phải trỏ tới chúng.

| Cột | Ý nghĩa |
|---|---|
| `ActionType` | 1 = `att`, 2 = `skill`, 3 = `ultimateskill` |
| `WhetherMove` | 0 đứng yên · 1 áp sát mục tiêu · 2, 4 ra giữa sân · 3 giữa đội địch · 5 giữa đội mình · 6 đầu hàng ngang của mục tiêu · 7 trước cột dọc trúng xa nhất · 8 trước đó một cột |
| `u_StartEffect` | hiệu ứng thi triển `{{id, lớp, animIdx}}`, lớp thường là 5 |
| `u_HitEffect` | hiệu ứng trúng đòn `{id, lớp, animIdx}`, hiện trên từng mục tiêu |
| `OrbType`, `OrbEffect` | đạn bay |
| `u_SceneEffectId` | cảnh nền phủ sân |
| `Dark`, `BigMove` | chiêu cuối: 1, 1 (tối nền, chạy dải cắt cảnh) |
| `StartEffectCorrect` | cỡ, 100 = nguyên bản |

Cách ghi mã: `31517110111#1` trong bảng tra thành `{31517110111,5,1}`. Mã `#animation` ghi số thứ tự là 0, thường là dạng lặp, hợp làm đạn bay. Các đuôi chữ khác (`#holdon`, `#skill`…) không gắn được, bỏ qua.

**4c. Kỹ năng.** `s_Script` = `$<mã mục tiêu>#<hiệu ứng>&<trigger>?<buffer>`. Mã mục tiêu hay dùng:

| Mã | Mục tiêu | Mã | Mục tiêu |
|---|---|---|---|
| `$2` | 1 địch phía trước | `$20` `$21` `$22` | 1 / 2 / 3 địch công cao nhất |
| `$3` | 1 địch hàng sau | `$24` `$25` `$26` | 1 / 2 / 3 địch HP thấp nhất |
| `$4` | xuyên một hàng ngang | `$30` | 3 địch nhanh nhất |
| `$5` / `$6` | cả hàng trước / cả hàng sau | `$32` | bản thân |
| `$7` | **1** địch ở hàng trước hoặc giữa | `$37` | toàn đội mình |
| `$10` | **mọi** địch hàng trước và giữa | `$39` `$40` | 2 / 3 đồng đội công cao nhất |
| `$15` … `$18` | 1 … 4 địch ngẫu nhiên | `$42` `$43` `$44` | 1 / 2 / 3 đồng đội HP thấp nhất |
| `$19` | toàn bộ địch | `$51` | đồng đội, trừ bản thân |

Danh sách đủ: `SkillScriptRunner.java`. Sát thương 181% vật lý là `TAB_Effect` Type 0, `u_ParamVal1` = `{1,1,19,18100}`. Loại khác thì tìm tướng đang có cơ chế đó rồi xem dòng của họ.
Đủ 8 cấp mỗi kỹ năng. Chữ mô tả và script của **từng cấp** phải khớp nhau.
Nội tại có điều kiện riêng thì thêm vào `HeroPassiveKit` / `CombatEngineService`, như Naruto.

**4d. Sinh lại JSON** từ bảng, theo đúng thứ tự:

1. Chép cả thư mục `static/classic/data` và file `effects.json` ra `target/truoc-tuong-moi/` trước khi chạy script đầu tiên.
2. Chạy script, rồi so **từng giá trị** của file mới với bản chép. Không chỉ nhìn `git diff --stat`, vì repo có nhiều thay đổi chưa commit.
3. Ngoài dòng của tướng mới và các số đếm tổng, mọi khác biệt đều là lỗi: lấy lại giá trị cũ. Không sửa test cho khớp.

Các chỗ đã chỉnh tay, script sẽ xóa mất nếu ghi đè:

| File | Chỗ chỉnh tay | Script ghi đè |
|---|---|---|
| `original-hero-expansions.json` | vũ khí 49 của Naruto (Q80): bậc 1 dùng `15151811`, kỹ năng `10000001`, `10000051`, `15151811`; ngoặc `[ ]` trong mô tả Hoàn Thiện | `hvbv_e6_e7_export.py` |
| `original-favor.json` | thoại của `51518`, `11515`: script chỉ đọc bảng `_1.lua` | `hvbv_g11_g12_export.py` |
| `original-items.json` | xuống dòng ở mô tả `1024`, `1037`, `11515` | `hvbv_original_tables.py` |
| `original-faction-summon.json` | dòng `51518` (Q81) và `11515` ở Tiệm hệ | xuất lại là mất |

Với ba file đầu, chỉ thêm dòng của tướng mới vào file đang có, không thay cả file.

**Đội máy:** thêm hero ID mới vào `ADDED_LATER` trong `OriginalArenaOpponentFactory.java`. Đội máy chọn tướng theo vị trí trong danh sách, quên bước này là đội hình của mọi đội máy bị xê dịch.

```
python -I art-src/tools/hvbv_classic_data.py <assets> src/main/resources/static/assets/hvbv-pack
python art-src/tools/hvbv_combat_script_export.py <assets>/src/data src/main/resources/static/classic/data
python art-src/tools/hvbv_original_tables.py <assets>/src/data src/main/resources/static/classic/data
python -I art-src/tools/hvbv_classic_effects.py <assets> src/main/resources/static/assets/hvbv-pack
```

Phần thăng tiến, tiểu sử, thân mật, buff: `hvbv_e6_e7_export.py`, `hvbv_g11_g12_export.py`, `hvbv_effect_show.mjs`. Âm thanh: `hvbv_audio_map.mjs`; tướng không có giọng thì để trống, không phát giọng tướng khác.

**4e. Test** `<Tên>HeroTest.java` theo mẫu `NarutoHeroTest`: mỗi câu trong mô tả kỹ năng ít nhất một test, gồm số mục tiêu trúng, % sát thương, nội tại kích hoạt đúng lúc.

### Chặng 5. Nghiệm thu

```
python art-src/tools/check_new_hero.py <heroId>
```

Phải ra **0 lỗi**. Còn lỗi thì chưa xong. Sau đó:

1. `mvn -B test` chạy **đủ bộ sau lần sửa cuối cùng**, 0 Failures, 0 Errors. Chạy lẻ vài test không tính.
2. Tắt rồi mở lại game bằng `run-local.ps1`, vào một trận. Chụp đủ: đứng yên, đánh thường, kỹ năng 1, chiêu cuối, trúng đòn, gục; đủ cả khi ở phe ta và phe địch.
3. So ảnh chụp chiêu với ảnh trong bảng tra.
4. Báo cáo: dán nguyên kết quả `check_new_hero.py` và `mvn`, kèm ảnh chụp, kèm danh sách việc **chưa** làm được.

## 2. Bảng tra hiệu ứng

- `hieu-ung.html`: mở bằng trình duyệt, lọc theo màu, cỡ, vị trí; bấm vào ô để chép mã.
- `hieu-ung/trang-01…22.webp`: ảnh cho AI xem, mỗi ô 3 khung hình đầu, giữa, cuối.
- `hieu-ung.json`: cùng dữ liệu để tìm bằng chữ. `giay` thời lượng, `mau` màu chính, `co` cỡ, `dung` chiêu gốc đang dùng, `trang` số trang ảnh.

Gồm 658 động tác của 363 hiệu ứng, dựng ngày 2026-12-26. Hiệu ứng rộng hơn 2600 đơn vị bị cắt mép trong ảnh.
