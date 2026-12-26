// Classic — Mạo Hiểm (UIAdventure.lua): danh sách chế độ theo TAB_Adventure, bấm vào chế độ nào thì mở màn của chế độ đó.
import { GameApi } from '../core/api.js';
import { showToast, state } from '../core/state.js';
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { openChaos } from './chaos.js';
import { openChess } from './chess.js';
import { openTreasureFete, openWar } from './grail.js';
import { openMaze } from './maze.js';
import { openReverse } from './reverse.js';
import { openTemple } from './temple.js';
import { openTrial } from './trial.js';
import { openXeno } from './xeno.js';

const ICON = '/classic-game/res/icon/';
const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };

/** TAB_Adventure; items: [id, phẩm]. badge nhận dữ liệu tổng quan của chế độ, trả về true khi có việc làm được. */
const MODES = [
    { id: 1, name: 'Phó Bản Ngày', lv: 15, des: 'Có thể nhận các loại vật phẩm thiết thực', items: [[8001, 3], [8005, 3]],
        load: () => GameApi.getOriginalInstances(), badge: d => d.some(x => Number(x.freeLeft) > 0), open: hub => hub.daily() },
    { id: 2, name: 'Khiêu Chiến Giới Hạn', lv: 25, des: 'Có thể nhận lượng lớn EXP anh hùng', items: [[1003, 4], [8028, 4]],
        load: () => GameApi.getTrial(), badge: d => d.first?.claimable || d.active || d.clearedToday === 0, open: () => openTrial() },
    { id: 3, name: 'Xâm Lược Xeno', lv: 30, des: 'Thám hiểm nhiều ngày', items: [[8010, 3], [1001, 4]],
        load: () => GameApi.getConquer(), badge: d => d.floor % 100 < 3 || !d.boxOpen, open: () => openXeno() },
    { id: 4, name: 'Thánh Điện Dũng Sĩ', lv: 35, des: 'Đoạt Thánh Điện, giành được tôn hiệu mạnh', items: [[2008, 4], [2009, 3]],
        load: () => GameApi.getTemple(), badge: d => !d.holding && d.waitSeconds === 0 && d.seats.some(s => !s.holder && d.arenaRank <= s.needArena), open: () => openTemple() },
    { id: 5, name: 'Mê Cung Ảo Cảnh', lv: 40, des: 'Vượt nhiều tầng Mê Cung', items: [[1003, 4], [8028, 4]],
        load: () => GameApi.getMaze(), badge: d => !d.started || d.goalReady || (d.canSweep && d.sweepLeft > 0), open: () => openMaze() },
    { id: 6, name: 'Tấn Công Thứ Nguyên', lv: 60, des: 'Săn Boss tích lũy sát thương', items: [[1600056, 4], [8028, 4]],
        load: () => GameApi.getOriginalBoss(), badge: d => Number(d.attemptsLeft) > 0 || (d.milestones || []).some(m => m.claimable), open: () => openReverse() },
    { id: 7, name: 'Mê Cung Bàn Cờ', lv: 70, des: '5:00 mỗi sáng T2 cài lại', items: [[1114, 4], [1120, 4]],
        load: () => GameApi.getChess(), badge: d => d.running && !d.finished && (d.dice > 0 || d.cell === 17), open: () => openChess() },
    { id: 8, name: 'Thế Giới Hỗn Loạn', lv: 78, des: 'Lần lượt mở từ T2 đến T6, cuối tuần mở toàn bộ', items: [[1030, 4], [1025, 3]],
        load: () => GameApi.getChaos(), badge: d => d.count > 0, open: () => openChaos() },
    { id: 9, name: 'Trận Chiến Chén Thánh', lv: 110, des: 'Có thể nhận Bảo Khí', items: [[101111, 4], [1058, 4]],
        load: () => GameApi.getGrailWar(), badge: d => d.count > 0, open: () => openWar() },
];

let hubUi = null;

export function closeAdventureHub() { hubUi?.close(); }

/** Có chế độ nào còn việc làm được, dùng cho chấm đỏ ở nút Mạo Hiểm. */
export async function adventureHasWork() {
    const lv = Number(state.data?.profile?.playerLevel || 1);
    const hits = await Promise.all(MODES.filter(m => m.load && lv >= m.lv)
        .map(m => m.load().then(d => (d.open === undefined || d.open) && m.badge(d)).catch(() => false)));
    return hits.some(Boolean);
}

/** @param {{daily: (key?: string|number) => void}} hub */
export async function openAdventureHub(hub) {
    closeAdventureHub();
    const ui = await openHvbvScreen('UIAdventure', { onClose: () => { if (hubUi === ui) hubUi = null; } });
    hubUi = ui;
    ['Panel_Tran', 'Panel_war', 'Panel_close', 'Panel_item'].forEach(n => ui.hide(n));
    // UIAdventure gốc đóng bằng thanh tab chính, vốn bị màn này che
    const back = document.createElement('div');
    back.className = 'hvu hvu-btn';
    back.style.cssText = `left:26px;bottom:64px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:5`;
    ui.root.appendChild(back);
    ui.click(back, () => ui.close());

    const list = css(ui.el('ListView_Tran'), { overflowY: 'auto', overflowX: 'hidden', display: 'flex', flexDirection: 'column' });
    const rows = [];
    for (let i = 0; i < 8; i += 2) {
        const row = ui.clone('Panel_Tran');
        css(row.root, { position: 'relative', flex: '0 0 auto', height: '184px' });
        row.hide('Panel_temple');
        drawMode(ui, row.el('Panel_Tran_1'), MODES[i], hub);
        drawMode(ui, row.el('Panel_Tran_2'), MODES[i + 1], hub);
        rows.push(row.root);
    }
    const war = ui.clone('Panel_war');
    css(war.root, { position: 'relative', flex: '0 0 auto' });
    drawMode(ui, war.root, MODES[8], hub);
    const fete = war.el('Button_treasure');
    ui.click(fete, () => openTreasureFete());
    rows.push(war.root);
    list.replaceChildren(...rows);
    return ui;
}

function drawMode(ui, el, mode, hub) {
    const q = (n) => el.querySelector(`[data-n="${n}"]`);
    el.dataset.mode = mode.id;
    ui.img(q('Image_Tran'), `${ICON}UIAdventure/ui_adventure_${mode.id}.png`);
    if (mode.id !== 9) css(ui.img(q('Image_Tran_black'), `${ICON}UIAdventure/ui_adventure_${mode.id}.png`), { opacity: '1', filter: 'brightness(.35)' });
    css(ui.text(q('Text_describe'), mode.des), { whiteSpace: 'nowrap', fontSize: mode.des.length > 34 ? '14px' : '17px' });
    css(q('ListView_item'), { display: 'flex', flexDirection: 'row', gap: '10px', overflow: 'visible' })
        .replaceChildren(...mode.items.map(([id, quality]) => css(itemCell({ icon: `${ICON}Item/item_${id}.png`, quality, count: '', size: 110 }), { position: 'relative', flex: '0 0 auto' })));
    const ready = Boolean(mode.open);
    const setOpen = (on, text) => {
        ['Image_Tran_black', 'Image_lock', 'Text_openlv'].forEach(n => ui.show(q(n), !on));
        css(ui.text(q('Text_openlv'), text), { whiteSpace: 'nowrap' });
    };
    const lv = Number(state.data?.profile?.playerLevel || 1);
    const lockText = ready ? `Lv ${mode.lv} mở` : 'Chưa mở';
    setOpen(ready && lv >= mode.lv, lockText);
    ui.click(el, () => { if (ready && !el.dataset.locked) mode.open(hub); else showToast(lockText, true); });
    if (!ready || (lv < mode.lv && mode.id !== 9)) { el.dataset.locked = '1'; return; }
    mode.load().then((d) => {
        const open = d.open === undefined || d.open;
        if (open) { setOpen(true, ''); delete el.dataset.locked; } else { setOpen(false, d.openText || lockText); el.dataset.locked = '1'; }
        if (open && mode.badge(d)) {
            const dot = document.createElement('i');
            dot.style.cssText = 'position:absolute;right:14px;top:12px;width:20px;height:20px;border-radius:50%;background:#e11d48;border:2px solid #fff;box-sizing:border-box;pointer-events:none;z-index:6';
            el.appendChild(dot);
        }
    }).catch(() => {});
}
