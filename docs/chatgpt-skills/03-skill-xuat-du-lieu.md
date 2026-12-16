# Skill 03 — Xuất bảng `TAB_*` gốc sang JSON cho BE

## Công cụ có sẵn (trong repo)
- `art-src/tools/lua2py.py`: `load_tab(datadir, 'TAB_X') -> (header, {id: [giá trị theo cột]})`. Tự gộp `TAB_X_1.lua`, `TAB_X_2.lua`…
- `art-src/tools/hvbv_original_tables.py`: script xuất JSON chính.
  - Hàm `rows(datadir, name)` trả `{id: {cột: giá trị}}`.
  - `pairs(v)` chuẩn hoá `{{a,b},{c,d}}`.
  - Đã xuất: `original-items.json`, `original-drops.json`, `original-campaign.json`, `original-missions.json`, `original-pve.json`.
- Dữ liệu tướng: `original-hero-*.json` (Gemini, script riêng).

## Thêm bảng cho module mới
1. Trong `main()` của `hvbv_original_tables.py`, thêm khối:
   ```python
   # ---------------- risks (adventure_pb)
   _, missions = rows(datadir, 'TAB_AdventureMission')
   _, types = rows(datadir, 'TAB_AdventureType')
   risks = {
       'schemaVersion': 1,
       'sourceFiles': src('TAB_AdventureMission', 'TAB_AdventureType'),
       'missions': [{'id': k, 'type': d['Type'], 'reward': d['Reward'], ...} for k, d in sorted(missions.items())],
       'types': [...],
   }
   for m in risks['missions']:
       want.add(m['reward'])          # DropID → để original-drops.json có nhóm rơi này
   ```
   - Chỉ chép **cột cần dùng**, giữ nguyên giá trị (không đổi đơn vị, không làm tròn).
   - Có `schemaVersion` và `sourceFiles`.
2. **Mọi DropID** module dùng phải `want.add(...)` **trước** đoạn dựng `drop_out`. Thiếu bước này thì `original-drops.json` không có nhóm rơi → BE trao thưởng rỗng.
3. Thêm `('original-<module>.json', risks)` vào vòng ghi file cuối `main()`.
4. **Bạn không chạy được script.** Commit thay đổi script, rồi ghi trong PR lệnh cho chủ dự án chạy:
   ```
   python art-src/tools/hvbv_original_tables.py src/main/java/com/academy/arena/game/assets/src/data src/main/resources/static/classic/data
   ```
   Chủ dự án chạy xong sẽ commit file JSON vào branch của bạn. Code BE đọc JSON phải viết đúng theo cấu trúc bạn đã định nghĩa trong script.
5. Nếu bảng nhỏ (< ~50 dòng), bạn có thể tự viết JSON bằng tay **chép nguyên giá trị** từ file `TAB_*.lua`, ghi rõ nguồn trong `sourceFiles`. Bảng lớn thì luôn dùng script.
6. Viết 1 test assert vài con số lấy thẳng từ bảng (vd `assertEquals(200001, pve.floor(1).firstDrop())`).

## Lưu ý
- Chuỗi trong bảng có `\n` thật hoặc `n` bị mất dấu `\` (vd `"...ngẫu nhiênnn2."`). Khi hiển thị, thay `nn` / `\n` cẩn thận, đừng sửa dữ liệu gốc.
- Bảng không có trong `src/data` thì **không tồn tại**. Đừng tự tạo dữ liệu thay thế; ghi QUY ƯỚC.
- File JSON gốc là tài sản bản quyền: dùng local, không đưa lên remote public.
