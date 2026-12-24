// Classic — Đảo Di Tích (UIIsland.lua, TAB_Island): cửa vào các chế độ cấp cao.
import { ICON, addDot, childOf, column, css, itemOf, rowClone } from '../core/mode-ui.js';
import { GameApi } from '../core/api.js';
import { showToast, state } from '../core/state.js';
import { openHvbvScreen } from '../engine/csb-ui.js';
import { openDuelKing } from './duelking.js';
import { openAincradPopup } from './magic.js';
import { openOcean } from './ocean.js';
import { openReborn } from './reborn.js';

/** Xếp theo TAB_Island.Order; items: [id, phẩm]. */
const PLACES = [
    { pic: 4, name: 'Ain Grande', lv: 90, des: 'Mở vào mỗi thứ 3, 5, 7', items: [[1193, 5], [1192, 4], [1198, 3]], open: () => openAincradPopup() },
    { pic: 1, name: 'Vương Quốc Quyết Đấu', lv: 120, des: 'Mở cả ngày, 5h ngày thứ 2 cài lại', items: [[1118, 4], [3502, 3], [3503, 4], [8002, 5]],
        load: () => GameApi.getDuelKing(), badge: d => d.running && d.floors.some(f => !f.cleared), open: () => openDuelKing() },
    { pic: 2, name: 'Edo Tensei', lv: 150, des: 'Mở cả ngày, cài lại 18h mỗi ngày', items: [[1174, 4], [8001, 3]],
        load: () => GameApi.getReborn(), badge: d => d.left > 0 && d.bosses.some(b => b.hp > 0 && b.cooldownIn === 0), open: () => openReborn() },
    { pic: 3, name: 'Suton Oshan', lv: 160, des: 'Mở cả ngày, 0h ngày 1 mỗi tháng cài lại', items: [[3286, 5], [3285, 4], [1179, 4], [8048, 4]],
        load: () => GameApi.getOcean(), badge: d => d.unlimited || d.tries > 0, open: () => openOcean() },
];

let mainUi = null;

export function closeIsland() { mainUi?.close(); }

export async function openIsland() {
    closeIsland();
    const ui = await openHvbvScreen('UIIsland', { onClose: () => { if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ['Panel_island', 'Panel_item'].forEach(n => ui.hide(n));
    // hoạt cảnh gốc kéo bảng từ trái vào giữa; dựng thẳng ở vị trí cuối
    css(ui.el('Panel_aciton'), { left: '0', transform: 'none' });
    ui.click('Button_back', () => ui.close());
    const lv = Number(state.data?.profile?.playerLevel || 1);
    column(ui.el('ListView_island'), PLACES.map((m) => {
        const row = rowClone(ui, 'Panel_island');
        row.img('Image_island', `${ICON}UIIsland/ui_island_${m.pic}.png`);
        css(row.text('Text_des', m.des), { whiteSpace: 'nowrap' });
        row.hide('Text_reset');
        css(childOf(row.root, 'ListView_item'), { display: 'flex', flexDirection: 'row', gap: '10px', overflow: 'visible' })
            .replaceChildren(...m.items.map(([id, quality]) => itemOf({ icon: id, quality, count: 1, name: '' })));
        const open = Boolean(m.open) && lv >= m.lv;
        const why = m.open ? `Lv ${m.lv} mở` : 'Chưa mở';
        css(row.text('Text_openlv', why), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
        row.show('Text_openlv', !open);
        row.show('Image_noopen', !open);
        row.click(row.root, () => { if (open) m.open(); else showToast(why, true); });
        if (open && m.load) m.load().then(d => addDot(row.root, m.badge(d), 14, 12)).catch(() => {});
        return row.root;
    }));
    return ui;
}
