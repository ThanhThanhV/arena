// Classic — UILevelUp: lên cấp nhân vật, thưởng và chức năng sắp mở.
import { ICON, css, rowOf } from '../core/mode-ui.js';
import { state } from '../core/state.js';
import { playUiSfx } from '../engine/audio.js';
import { openHvbvScreen } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';

const DIAMOND = 8002;
const nowrap = (el, o = {}) => css(el, { whiteSpace: 'nowrap', ...o });

let growth = null;
const loadGrowth = () => (growth ||= fetch('/classic/data/original-growth.json').then(r => r.json()).catch((e) => { growth = null; throw e; }));
/** TAB_RoleExp.HeroLvDrop: cứ 10 cấp thì mỗi lần lên cấp thêm 10 Kim Cương. */
const levelGems = (from, to) => { let n = 0; for (let lv = from + 1; lv <= to; lv++) n += Math.ceil(lv / 10) * 10; return n; };

// ------------------------------------------------------------------ lên cấp

let seen = null;

/** Theo dõi cấp nhân vật sau mỗi lần nạp trạng thái; tăng thì mở UILevelUp. */
export function initLevelUp() {
    document.addEventListener('classic:state', () => {
        const p = state.data?.profile;
        if (!p?.id) return;
        const now = Number(p.playerLevel || 1);
        const old = seen?.id === p.id ? seen.level : now;
        seen = { id: p.id, level: now };
        if (now > old) setTimeout(() => openLevelUp(old, now).catch(() => {}), 350);
    });
}

export async function openLevelUp(from, to) {
    const data = await loadGrowth();
    let fx = null;
    const ui = await openHvbvScreen('UILevelUp', { onClose: () => fx?.dispose() });
    playUiSfx('characterlvup');
    ['Panel_item', 'Panel_guide_close'].forEach(n => ui.hide(n));
    nowrap(ui.el('Text_lvup'));
    nowrap(ui.text('Text_lvup_now', String(from)), { justifyContent: 'flex-end' });
    nowrap(ui.text('Text_lvup_next', String(to)));
    ['Text_des_1', 'Text_des_2'].forEach(n => nowrap(ui.el(n), { justifyContent: 'center' }));
    rowOf(ui.el('ListView_att'), [{ itemId: DIAMOND, icon: DIAMOND, name: 'Kim Cương', quality: 5, count: levelGems(from, to) }], 110).style.justifyContent = 'center';
    const next = data.opens.filter(o => o[0] > to).slice(0, 2);
    ui.show('Panel_newfun_stay', !next.length);
    [1, 2].forEach((n) => {
        const o = next[n - 1];
        const row = ui.el(`Panel_newfun_name_${n}`);
        ui.show(row, Boolean(o));
        if (!o) return;
        const q = x => row.querySelector(`[data-n="${x}"]`);
        nowrap(ui.text(q('Text_fun_name'), o[1]));
        nowrap(ui.text(q('Text_fun_des'), o[2]));
        nowrap(ui.text(q('Text_fun_open_lv'), `Lv ${o[0]} mở`), { justifyContent: 'flex-end' });
        ui.img(q('Image_fun_icon'), `${ICON}UIOpenSystem/open_system_icon_${o[3]}.png`);
    });
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [700, 320] });
    fx?.play(9, 360, 877, { anim: 'animation', hold: true });
    return ui;
}
