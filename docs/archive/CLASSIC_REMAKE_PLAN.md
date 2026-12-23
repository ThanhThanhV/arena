# Classic — tái hiện client gốc Học Viện Bá Vương trên web

> Mục tiêu: dựng lại client gốc (giao diện, hoạt ảnh, luồng chơi) chạy trên **backend Spring hiện tại**.
> Sau khi hoàn chỉnh sẽ thay toàn bộ tướng / kỹ năng / ảnh bằng nội dung riêng của dự án.
>
> **Chỉ dùng cục bộ.** Ảnh, Spine, `.csb`, Lua, dữ liệu `TAB_*` thuộc nhà phát hành (nhiều tướng còn là IP anime bên thứ ba).
> Không commit, không phát hành. Repo chỉ chứa code của mình + công cụ chuyển đổi.

## Kiến trúc

| Lớp | Cách làm |
|---|---|
| Tài nguyên gốc | Không copy vào repo. Spring map `/classic-game/**` → thư mục `assets` của APK đã giải nén (`academy.classic.game-dir`, env `ACADEMY_CLASSIC_GAME_DIR`; `run-local.ps1` đã đặt). Trống = tắt. |
| Dữ liệu sinh ra | `static/assets/hvbv-pack/classic/*.json` (gitignore) — sinh bằng `art-src/tools/hvbv_classic_data.py` từ `TAB_*.lua`. |
| Hoạt ảnh | Spine **3.5.35** (đúng bản của game gốc). Runtime `spine-webgl` 3.5.51 đặt ở `hvbv-pack/vendor/` (gitignore; giấy phép Spine Runtimes yêu cầu có license Spine Editor khi dùng thật). Texture gốc **không** nhân sẵn alpha. |
| Giao diện | 829 file `.csb` → dùng bộ đọc FlatBuffers đã có (`csb_render.py` / `csb_export.py` → `hvbv-ui.js`). Giai đoạn 1 chuyển bộ đọc sang JS để đọc `.csb` trực tiếp. |
| Logic màn hình | Đọc Lua gốc (`assets/src/app/**`, 888 file) → viết lại bằng JS, gọi REST API của backend. |
| Backend | Giữ Spring Boot + MySQL. Thiếu gì thì đối chiếu 90 file `*_pb.lua` (giao thức gốc) để bổ sung API / bảng. |
| Trận đánh | Server tính, client phát lại (bản gốc `battle_pb` và backend hiện tại cùng mô hình) → ánh xạ `BattleEventDto` sang động tác Spine (`att`, `skill`, `ultimateskill`, `behit`, `death`, `move`…). |

Nhánh **`v2-classic`**: đã gỡ toàn bộ giao diện cũ (`static/js`, `static/css`, `static/tools`, `static/assets`, `templates/index.html`).
Trang gốc `/` là client classic; backend giữ nguyên.

```
templates/index.html          khung máy 720×1280 (Thymeleaf)
static/classic/
  main.js, classic.css        Thành Chính (UICity) + thanh chức năng (UIMainHome) + thông tin (UIMainHomeTitle)
  core/api.js                 client REST của backend
  core/state.js, confirm.js   trạng thái, toast, khóa thao tác, hộp xác nhận tạm
  engine/csb-ui.js            dựng bố cục .csb gốc (JSON từ csb_export.py)
  engine/icon-pack.js, icons  icon gốc từ gói cục bộ
  screens/bag.js, talent.js, sigil.js   Túi Đồ, Thiên Phú, Ấn Ký (đã tái hiện)
  spine.html, spine-viewer.js trình xem Spine tướng gốc
```
Tên nút / cấp mở lấy từ `TAB_OpenShow` (`hvbv-pack/classic/openshow.json`).

## Lộ trình

1. **Nền** — ✅ xem Spine tướng gốc (`/classic/spine.html`, 95 tướng). ✅ Thành Chính + thanh chức năng + Túi Đồ gốc chạy trên backend. ⬜ bộ đọc `.csb` bằng JS, font, particle `.plist`, khung màn hình 720×1280, chuyển cảnh.
2. **Dữ liệu gốc vào backend** — catalog 97 tướng gốc (`TAB_Hero`, `TAB_Skill`, `TAB_Buffer`…), sao / đột phá, trang bị, quái & ải. Giữ khả năng thay bằng catalog riêng (dữ liệu-hóa, không hard-code).
3. **Vòng chơi chính** — Đăng nhập, Sảnh, Anh Hùng (66 màn `myHero`), Túi, Đội hình, Trận đánh Spine, Ải, Triệu hồi, Tiệm.
4. **Tính năng đã có backend** — Bang, Đấu Trường, Tầm Bảo, Nhiệm vụ, Phúc lợi, Bạn bè, Chat…
5. **Tính năng gốc chưa có backend** — Đảo, Chí Tôn, Viễn Chinh, Võ Đạo, Tarot, Bàn Cờ… (theo protobuf + `TAB_*`).
6. **Thay nội dung riêng** — thay tướng (Spine riêng), kỹ năng, ảnh, tên → mới có thể phát hành.

## Số liệu bản gốc (đã kiểm)

- `assets/src`: 2.519 file Lua đọc được (888 UI trong 59 nhóm, 90 `*_pb.lua`, bảng `data/TAB_*.lua`).
- `assets/res`: ~1,2 GB; 829 `.csb`, 158 Spine (`res/sanim/sanim_<heroId*10+1>[_skin]`), 284 `.plist`.
- Mỗi tướng Spine: atlas 1024²–2048² + JSON, 7–15 động tác.
