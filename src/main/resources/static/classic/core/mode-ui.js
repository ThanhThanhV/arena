// Phần giao diện dùng chung của các chế độ Mạo Hiểm (Hỗn Loạn, Giới Hạn, Xeno, Thánh Điện, Mê Cung…).
import { GameApi } from './api.js';
import { showRewardPopup } from './confirm.js';
import { fmtCompact, showToast, withActionLock } from './state.js';
import { heroItemCell, itemCell, loadLayout, uiTex } from '../engine/csb-ui.js';

export const ICON = '/classic-game/res/icon/';
/** Tướng (id 5 số) và mảnh tướng (16xxxxx) có icon là mã hình nên dùng ảnh đầu tướng, còn lại là icon vật phẩm. */
export const itemIcon = (icon, id = icon) => (icon >= 112021 && icon <= 999999 && (id < 100000 || Math.floor(id / 100000) === 16)
    ? `${ICON}HeroHead/herohead_${icon}.png` : `${ICON}Item/item_${icon}.png`);
export const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
export const gray = (el, on) => css(el, { filter: on ? 'grayscale(1)' : '' });
export const nowrap = (el, o = {}) => css(el, { whiteSpace: 'nowrap', ...o });
/** Đếm ngược "N ngày hh:mm:ss". */
export const clock = (ms) => {
    const s = Math.max(0, Math.floor(ms / 1000));
    const p = v => String(v).padStart(2, '0');
    const d = Math.floor(s / 86400);
    return `${d ? `${d} ngày ` : ''}${p(Math.floor(s / 3600) % 24)}:${p(Math.floor(s / 60) % 60)}:${p(s % 60)}`;
};
export const num = (v) => Number(v || 0).toLocaleString('vi-VN');
/** Icon hệ theo HeroRace 1..7. */
export const RACE_TEX = [null, 'common_33.png', 'common_34.png', 'common_35.png', 'common_36.png', 'common_37.png', 'common_32.png', 'common_382.png'];

/** Ô vật phẩm xếp trong hàng ngang; it theo ItemDto của server. */
export function itemOf(it, size = 110) {
    const c = itemCell({ icon: itemIcon(it.icon, it.itemId), quality: it.quality, count: it.count > 1 ? fmtCompact(it.count) : '', size });
    c.title = `${it.name} ×${num(it.count)}`;
    return css(c, { position: 'relative', flex: '0 0 auto' });
}

export function rowOf(list, items, size, gap = 8) {
    css(list, { display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', gap: `${gap}px`, alignItems: 'center', overflowX: 'auto', overflowY: 'hidden' });
    list?.replaceChildren(...items.map(it => itemOf(it, size)));
    return list;
}

export const showAward = (list, title, subtitle = '') => showRewardPopup(null, {
    title, subtitle, items: (list || []).map(a => ({ itemId: a.itemId, name: a.name, quality: a.quality, icon: itemIcon(a.icon, a.itemId), count: a.count })),
});

/** Chạy một thao tác có khóa chống bấm hai lần; trả về true nếu thành công. */
export async function act(fn, fallback) {
    let ok = false;
    await withActionLock(async () => {
        try { await fn(); ok = true; } catch (e) { showToast(e.message || fallback, true); }
    });
    return ok;
}

/** Hai (hoặc nhiều) nút thẻ common_142 / common_143 kiểu bản gốc. tabs: [[nút, chữ, bật]] */
export function paintTabs(ui, tabs) {
    tabs.forEach(([b, t, on]) => {
        const el = typeof b === 'string' ? ui.el(b) : b;
        ui.img(el, uiTex(`common_${on ? 143 : 142}.png`));
        css(el, { backgroundSize: '100% 100%' });
        css(typeof t === 'string' ? el.querySelector(`[data-n="${t}"]`) : t, { whiteSpace: 'nowrap', color: on ? '#71310b' : '#f2e2b0' });
    });
}

export function addDot(el, on, right = -4, top = -4) {
    el?.querySelector(':scope > .md-dot')?.remove();
    if (!el || !on) return;
    const d = document.createElement('i');
    d.className = 'md-dot';
    d.style.cssText = `position:absolute;right:${right}px;top:${top}px;width:18px;height:18px;border-radius:50%;background:#e11d48;border:2px solid #fff;box-sizing:border-box;pointer-events:none;z-index:6`;
    el.appendChild(d);
}

/** Xếp các dòng dọc trong ListView gốc. */
export const column = (list, rows) => {
    css(list, { display: 'flex', flexDirection: 'column', flexWrap: 'nowrap', overflowY: 'auto', overflowX: 'hidden' })?.replaceChildren(...rows);
    return list;
};

/** Bản sao của mẫu dòng, đặt nối tiếp trong ListView. */
export function rowClone(ui, name) {
    const row = ui.clone(name);
    css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
    return row;
}

/** Chữ một dòng căn giữa trong khung rộng w tính từ mép trái của phần tử cha. */
export const midText = (ui, el, text, w, more = {}) => css(ui.text(el, text), { whiteSpace: 'nowrap', left: '0', width: `${w}px`, justifyContent: 'center', transform: 'none', ...more });

export const childOf = (el, n) => el.querySelector(`[data-n="${n}"]`);

const BODY_DIR = '/classic-game/res/sbody/';

/** Nhân vật đứng chờ trên lớp hiệu ứng: ưu tiên bộ sbody nhẹ, không có thì bộ chiến đấu. Trả về hiệu ứng đã đặt, null nếu màn đã đóng. */
export async function standOn(fx, modelId, x, y, scale, alive) {
    if (!fx) return null;
    const data = await fx.stage.loadData(`sbody_${modelId}`, BODY_DIR).catch(() => fx.stage.loadData(`sanim_${modelId}`)).catch(() => null);
    return data && alive() && fx.stage.running ? fx.stage.addEffect(data, 'holdon', x, y, { scale, loop: true, hold: true, z: 4 }) : null;
}

/** Hình tướng đứng đầu đội PvE, dùng làm nhân vật đi trên bản đồ. */
export async function leaderModel() {
    const [c, f] = await Promise.all([GameApi.getOriginalHeroCollection().catch(() => null), GameApi.getOriginalHeroFormation(1).catch(() => null)]);
    const id = Number(f?.slots?.find(s => s.originalHeroInstanceId)?.originalHeroInstanceId);
    for (const h of c?.heroes || []) for (const i of h.instances || []) if (Number(i.instanceId ?? i.id) === id) return i.selectedModelId || h.source.modelId;
    return null;
}

const heroQuality = (h) => (h.stars >= 10 ? 6 : h.stars >= 6 ? 5 : Math.max(2, Math.min(6, Math.ceil((h.quality || (h.stars || 1) * 2) / 2))));

/** Hàm dựng thẻ tướng gốc từ {modelId, quality, race, level, stars, name}; gọi một lần mỗi màn. */
export async function heroCells() {
    const layout = await loadLayout('ItemHero').catch(() => null);
    return (h, size = 110) => {
        const c = heroItemCell(layout, {
            icon: `${ICON}HeroHead/herohead_${h.modelId}.png`, quality: heroQuality(h), raceTex: RACE_TEX[h.race], level: h.level, stars: h.stars,
            relief: h.slot === 5, selected: h.selected, size,
        });
        if (h.name) c.title = `${h.name} • Lv.${h.level} • ${h.stars}★`;
        return css(c, { position: 'relative', flex: '0 0 auto' });
    };
}
