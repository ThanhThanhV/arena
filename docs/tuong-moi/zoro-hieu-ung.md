# Zoro (11515): động tác và hiệu ứng riêng

Chủ dự án quyết định 2026-12-27: Zoro dùng hiệu ứng vẽ riêng. Ngoại lệ này chỉ cho Zoro. Bộ này **đã cài vào game**, xem `zoro-hieu-ung-nhap.gif`.

## Kịch bản chủ dự án chốt

| Chiêu | Diễn ra |
|---|---|
| Quỷ Trảm (`skill`, 1,6s) | lấy đà; xoay hai vòng 0,35–0,95s; phóng 3 cơn lốc lúc 0,46 / 0,60 / 0,74s, mỗi cơn đi một hàng ngang; địch hàng trước và giữa trúng 3 nhịp từ 1,05s |
| Tam Thiên Thế Giới (`ultimateskill`, 2,6s) | bật lên không 0,28–0,55s; gồng tới 1,1s; quét hai kiếm từ trái sang phải 1,17s; ba lớp sóng phủ toàn đội địch, trúng từ 1,40s, nổ 1,66s; rơi xuống khụy gối 1,75s |

Số liệu: Quỷ Trảm `$10`, 90–156%. Tam Thiên Thế Giới `$19`, 105 / 126 / 150%, cấp 4–8 thêm 6 điểm %, 40% tỉ lệ kèm {Mất HP} 2 lượt.

## File

| Việc | File |
|---|---|
| Vệt chém gốc do Gemini ren (A, B, C) | `art-src/zoro-fx/goc/` |
| Dựng các mảnh từ vệt chém gốc | `art-src/tools/zoro_fx_pieces.py` |
| Chuyển động hiệu ứng, đóng gói `seffect_11515110111` | `art-src/tools/zoro_fx_build.py` |
| Dáng chân, tay, thân của rig | `art-src/tools/zoro_rig_legs.py` (đọc rig cũ `art-src/zoro-rig-cu/`) |

`seffect_11515110111`: `#0` trúng đòn đánh thường, `#1` / `#2` Quỷ Trảm thi triển / trúng, `#3` / `#4` Tam Thiên Thế Giới thi triển / trúng.

## Sửa và dựng lại

```
uv run --with pillow --with numpy python art-src/tools/zoro_fx_pieces.py art-src/zoro-fx/goc art-src/zoro-fx
uv run --with pillow python art-src/tools/zoro_fx_build.py art-src/zoro-fx C:\Users\ADMIN\Downloads\game\assets src/main/java/com/academy/arena/game/assets
uv run --with pillow python art-src/tools/zoro_rig_legs.py art-src/zoro-rig-cu C:\Users\ADMIN\Downloads\game\assets src/main/java/com/academy/arena/game/assets
```

- Thay vệt chém: vẽ mới vào `goc/`, cùng khuôn `khuon/chem_cong.png`, nền đen, 3 tông mảng rõ, rồi chạy lại 2 lệnh đầu.
- Hiệu ứng và rig phải khớp mốc giờ ở bảng trên; sửa giờ một bên thì sửa cả bên kia.
- Rig phải có mốc `faqi` ở giây 0: `battle.js` bật hiệu ứng thi triển ở mốc đầu tiên; sát thương do mốc `qishou` và `hit` trong hiệu ứng quyết định.
- **Không ghi đè `sanim_115151` bằng rig cũ**, không dựng lại bằng script của Gemini.
