# Skill 05 — Dựng / sửa màn hình classic bằng layout gốc

## Nguyên tắc
- Mỗi màn gốc `UIxxx` có layout JSON (xuất từ `.csb` gốc): `src/main/resources/static/assets/hvbv-pack/ui/layouts/UIxxx.json`.
  - Node: `n` = tên, `c` = loại, `x/y/w/h/ax/ay`, `img` = ảnh, `t` = chữ (thường tiếng Trung — phải thay), `ch` = con.
- **Không thấy file layout** (thư mục bị ignore / chưa xuất) → dừng, nhờ chủ dự án:
  - xuất layout: `uv run --with pillow python art-src/tools/csb_export.py <assets gốc> src/main/resources/static/assets/hvbv-pack UIxxx.csb`;
  - hoặc dán cây node cho bạn.

  **Không đoán tên node.**
- Logic hiển thị bám file `G/app/<thư mục>/UIxxx.lua`: node nào ẩn/hiện, chữ gì, khi nào xám, câu thông báo nào.

## API của `engine/csb-ui.js`
```js
const ui = await openHvbvScreen('UIxxx');   // mở màn dạng overlay; ui.close() để đóng
ui.el('Text_title')                          // phần tử theo tên node
ui.all('Panel_item')                         // mọi node trùng tên
ui.text('Text_title', 'Thám Hiểm')
ui.show('Panel_a', true/false); ui.hide('Panel_b')
ui.click('Button_go', () => withActionLock(async () => { ... }))   // gán onclick (ghi đè handler cũ)
const tpl = ui.el('Panel_cell'); const row = tpl.cloneNode(true);   // nhân bản ô mẫu cho ListView
uiTex('common_33.png')                       // URL ảnh UI gốc
qualityFrame(q)                              // khung chất lượng quality_bg_q
itemCell({ icon, quality, lv, count })       // ô vật phẩm
heroItemCell(await loadLayout('ItemHero'), { icon, quality, raceTex, level, stars, locked, selected, deployed })
setOriginalStars(panelStarEl, panelStarHighEl, stars)   // sao theo g_setStar gốc
mountItem(panelEl, cell)
```
- Ảnh icon gốc: `/classic-game/res/icon/Item/item_<Icon>.png`, `/classic-game/res/icon/HeroHead/herohead_<Icon>.png`, `/classic-game/res/icon/Skill/skill_<Icon>.png`.
- Tiện ích: `core/state.js` (`showToast`, `withActionLock`, `refreshState`, `state`, `fmtCompact`), `core/confirm.js` (`openComicConfirmModal`).
- Đánh trận: `import { playBattle } from './battle.js'` → `await playBattle({ ...res.battle, originalAward: res.award }, { host: document.getElementById('classicRoot'), title, onClose })` (mẫu `screens/tower.js` → `startBattle`).

## Các bước
1. Tạo `static/classic/screens/<module>.js` theo mẫu `screens/tower.js`. Đầu file comment: màn gốc nào, API nào.
2. Thêm hàm gọi API vào `core/api.js` (theo mẫu `getOriginalTower` / `challengeOriginalTower`, dùng `requestJson`).
3. Nối lối vào **đúng chỗ của bản gốc**:
   - Thành Chính: bảng nút trong `main.js` (dòng `Button_research: () => ...`).
   - Mạo Hiểm: `screens/adventure.js`.
   - Ra Trận: `screens/hook.js`.
   - Màn tướng: `screens/heroes.js` / `original-hero-tabs.js`.
4. Mọi chữ tiếng Trung trong layout phải thay bằng tiếng Việt. Ưu tiên câu trong `TAB_Describe` hoặc `TAB_*` gốc.
5. Không đổi file `engine/csb-ui.js` trừ khi thật cần. Nếu đổi thì chỉ **thêm** hàm export mới, không sửa hành vi cũ.
6. Đổi file có tham số `?v=` trong `templates/index.html` thì tăng version.

## Tự kiểm (không chạy được trình duyệt)
- Kiểm cú pháp bằng mắt (ngoặc, import / export đủ tên).
- Mọi tên node bạn dùng phải tồn tại trong layout JSON.
- Trong PR ghi checklist cho chủ dự án thử: mở màn từ đâu, bấm gì, kỳ vọng thấy gì. Nhắc chạy `node --input-type=module --check < file.js` cho từng file JS đã sửa.
