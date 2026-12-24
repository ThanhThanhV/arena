// Classic — "Cách nhận" vật phẩm: popup UIGetAway gốc (TAB_Item.u_SourceID → TAB_Source), nút mở từ UITipsItem,
// từ thông báo thiếu vật phẩm và từ mọi ô vật phẩm chưa có thao tác riêng.
// Khác bản gốc (Q49): nguồn game này chưa làm vẫn hiện với nhãn "Chưa mở"; nguồn chưa đủ cấp hiện cấp mở.

import { itemCell, mountItem, openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { crossServerSoon, fmtCompact, setToastAction, showToast, state } from '../core/state.js';

const ICON = '/classic-game/res/icon/';
const MAX_CLOSED_ROWS = 4;

/** TAB_Source → đích điều hướng của game này ([tên đích, tham số]). Nguồn không có ở đây là chưa mở. */
const TARGET_BY_ID = {
    1: ['hook'], 2: ['tower'], 3: ['guild'], 4: ['guild'], 5: ['guild'], 6: ['summon'], 7: ['faction', 'call'], 8: ['arena'],
    10: ['forge'], 11: ['risks'], 13: ['maze'], 14: ['xeno'], 246: ['chess'], 245: ['duelKing'], 360: ['reborn'], 358: ['ocean'], 165: ['exped'], 100: ['eventGift'], 257: ['hunter'], 361: ['antman'], 380: ['shop', 'ocean'], 391: ['shop', 'sao'], 342: ['shop', 'duel'], 61: ['shop', 'xeno'], 15: ['hook'], 18: ['gold'], 19: ['research'], 20: ['shop', 'spirit'], 21: ['shop', 'spirit'],
    23: ['treasure'], 22: ['trial'], 31: ['chaos'], 32: ['adventure', 'BOSS'], 35: ['friends'], 38: ['tasks'], 51: ['temple'], 58: ['shop', 'contrib'], 59: ['skillShop'],
    60: ['shop', 'rank'], 81: ['purgatory'], 124: ['war'], 127: ['treasureFete'], 132: ['relicShop'], 148: ['faction', 'exchange'],
    192: ['heroes'], 194: ['heroes'], 263: ['guild'],
    295: ['tower'], 296: ['tower'], 297: ['tower'], 298: ['tower'], 299: ['tower'], 339: ['shop', 'sever'],
    9101: ['ain'], 9102: ['specialShop'], 9103: ['treasure'], 9104: ['heroes'], 9105: ['guild'], 9106: ['champion'],
};

/** Nguồn liên server (Võ Đạo, Giải Guild, Bleach, Bậc Chí Tôn, Vương Giả Ma Thuật…): sắp ra mắt. */
const CROSS_SERVER = new Set([68, 96, 115, 121, 154, 163, 340, 343, 374, 375]);

let navigator = null;
let catalogPromise = null;
let names = null; // tên vật phẩm (chữ thường) dài trước → id

/** Các cách gọi khác của cùng một vật phẩm trong thông báo của server. */
const ALIASES = {
    'exp tướng': 8005, 'xu linh hồn': 8015, 'xu bang hội': 8007, 'xu đấu trường': 8009,
    'thẻ anh hùng': 8020, 'quà bạn bè': 8027, 'lệnh xuyên không': 1009, 'huyễn hồn thần': 1054,
};

function loadCatalog() {
    catalogPromise ||= fetch('/classic/data/original-item-sources.json').then((r) => {
        if (!r.ok) throw new Error(`Không tải được dữ liệu nguồn nhận (${r.status})`);
        return r.json();
    }).then((d) => {
        names = Object.entries({ ...d.names, ...ALIASES })
            .filter(([n, id]) => n.length > 2 && d.items[id])
            .sort((a, b) => b[0].length - a[0].length);
        return d;
    }).catch((e) => { catalogPromise = null; throw e; });
    return catalogPromise;
}

function targetOf(id, src) {
    if (src.ui === 'shop') return ['shop', src.tab];
    if (src.ui === 'UIAdventureDaily') return ['adventure', src.arg];
    return TARGET_BY_ID[id] || null;
}

/** Nguồn của một vật phẩm: đi được → chưa đủ cấp → chưa mở. */
function sourcesOf(cat, itemId) {
    const lv = Number(state.data?.profile?.playerLevel || 1);
    const list = (cat.items[itemId] || []).map((id, i) => {
        const s = cat.sources[id];
        const target = targetOf(id, s);
        return { ...s, id, i, target, step: !target ? 2 : lv < s.lv ? 1 : 0 };
    });
    list.sort((a, b) => a.step - b.step || b.hot - a.hot || a.i - b.i);
    const open = list.filter(s => s.step < 2);
    // Có nguồn dùng được thì bớt các sự kiện chưa làm cho đỡ rối
    return open.length ? open : list.slice(0, MAX_CLOSED_ROWS);
}

export function setGetAwayNavigator(fn) { navigator = fn; }
/** Đóng các màn đang mở rồi tới màn đích, như nút "Đi tới" của Cách nhận. */
export const goToSource = (target, arg) => navigator?.(target, arg);

export async function openGetAway(itemId) {
    const id = Number(itemId);
    let cat;
    let meta = null;
    try {
        [cat, meta] = await Promise.all([loadCatalog(), GameApi.getOriginalBagItemDetail(id).catch(() => null)]);
    } catch (e) { showToast(e.message, true); return; }
    const rows = sourcesOf(cat, id);
    if (!rows.length) { showToast('Vật phẩm này chưa có nguồn nhận'); return; }

    const ui = await openHvbvScreen('UIGetAway', { touchClose: true });
    ui.text('Text_title', 'Cách nhận');
    const nm = ui.text('Text_goods_name', meta?.name || `Vật phẩm #${id}`);
    if (nm) Object.assign(nm.style, { width: '344px', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' });
    const have = ui.text('Text_have_num', `Có: ${fmtCompact(meta?.count || 0)}`);
    if (have) Object.assign(have.style, { left: '122px', width: '140px', justifyContent: 'center' });
    const icon = Number(meta?.icon || id);
    mountItem(ui.el('Panel_item'), itemCell({
        icon: icon >= 100000 && icon <= 999999 ? `${ICON}HeroHead/herohead_${icon}.png` : `${ICON}Item/item_${icon}.png`,
        quality: Math.max(1, Math.min(6, Number(meta?.quality || 3))),
    }));
    ui.hide('Text_goods_des');
    const des = document.createElement('div');
    des.className = 'hvu';
    des.style.cssText = 'position:relative;width:338px;padding:4px 2px;color:#2a406b;white-space:pre-wrap;text-shadow:none;'
        + "font:700 18px/1.35 'HVBV-UTM',system-ui,sans-serif";
    des.textContent = (meta?.describe || '').replace(/\\n/g, '\n');
    ui.el('ListView_des')?.replaceChildren(des);

    ui.hide('Panel_away_item');
    const list = ui.el('ListView_get_away');
    Object.assign(list.style, { flexDirection: 'column', flexWrap: 'nowrap', gap: '6px', padding: '4px 0' });
    list.replaceChildren(...rows.map((s) => {
        const row = ui.clone('Panel_away_item');
        Object.assign(row.root.style, { position: 'relative', left: '0px', bottom: '0px', flex: '0 0 auto' });
        row.img('Image_func_icon', `${ICON}UIOpenSystem/open_system_icon_${s.icon}.png`);
        const wide = { width: '226px', textShadow: 'none', overflow: 'hidden', textOverflow: 'ellipsis' };
        Object.assign(row.text('Text_name', s.name).style, wide, { whiteSpace: 'nowrap' });
        Object.assign(row.text('Text_des', s.desc).style, wide, { whiteSpace: 'pre-wrap', fontSize: '16px', lineHeight: '1.2' });
        row.show('Image_2', s.hot === 1 && s.step === 0);
        const cross = CROSS_SERVER.has(Number(s.id));
        const go = row.text('Text_go', ['Đi tới', `Lv.${s.lv} mở`, cross ? 'Sắp ra mắt' : 'Chưa mở'][s.step]);
        Object.assign(go.style, { left: '4px', bottom: '0px', width: '98px', height: '62px', justifyContent: 'center', alignItems: 'center', whiteSpace: 'nowrap', fontSize: cross ? '16px' : s.step ? '18px' : '22px' });
        if (s.step) {
            row.el('Button_go').style.filter = 'grayscale(1)';
            row.click('Button_go', () => cross ? crossServerSoon(s.name) : showToast(s.step === 1 ? `${s.name}: mở ở cấp ${s.lv}.` : `${s.name} chưa có trong game này.`));
        } else {
            row.click('Button_go', () => { ui.close(); navigator?.(...s.target); });
        }
        return row.root;
    }));
    ui.click('Image_1', () => ui.close());
    ui.click('Panel_touch', () => ui.close());
}

/** Nút "Cách nhận" (Button_shards_soure) trên UITipsItem; ẩn khi TAB_Item không ghi nguồn. */
export async function attachSourceButton(ui, itemId) {
    ui.hide('Panel_shards_type');
    const cat = await loadCatalog().catch(() => null);
    if (!cat?.items[itemId] || !sourcesOf(cat, itemId).length) return;
    ui.show('Panel_shards_type');
    const label = ui.text('Text_shards_type', 'Cách nhận');
    ui.show(label);
    Object.assign(label.style, { left: '126px', bottom: '14px', width: '100px', justifyContent: 'flex-end', fontSize: '18px' });
    const open = () => { ui.close(); openGetAway(itemId); };
    ui.click(label, open);
    ui.click('Button_shards_soure', open);
}

/** Tên vật phẩm nằm trong thông báo thiếu → id. */
function missingItem(text) {
    const m = /^(.+?)\s+không đủ\s*(?:\(|\.|$)/i.exec(text) || /(?:không đủ|chưa đủ|thiếu)\s+(.+)/i.exec(text);
    if (!m || !names) return 0;
    const phrase = m[1].toLowerCase().replace(/\(cần.*$/, '');
    let best = null;
    for (const [n, id] of names) {
        const at = phrase.indexOf(n);
        if (at >= 0 && (!best || at < best.at)) best = { at, id };
    }
    return best && best.at < 14 ? Number(best.id) : 0;
}

/** Chạm vào ô / biểu tượng vật phẩm chưa có thao tác riêng thì xem chi tiết (kèm nút "Cách nhận"). */
function itemUnder(ev) {
    const target = ev.target;
    if (!(target instanceof Element) || !target.closest('.hvu-overlay') || target.closest('.cb-root,button,input')) return 0;
    if (getComputedStyle(target).cursor === 'pointer') return 0;
    // Ảnh CSB thường tắt pointer-events nên phải so khung chữ nhật thay vì elementsFromPoint
    const overlay = target.closest('.hvu-overlay');
    for (const el of overlay.querySelectorAll('[style*="/icon/Item/item_"],img[src*="/icon/Item/item_"]')) {
        const r = el.getBoundingClientRect();
        if (!r.width || ev.clientX < r.left || ev.clientX > r.right || ev.clientY < r.top || ev.clientY > r.bottom) continue;
        return Number(/\/item_(\d+)\.png/.exec(el.style.backgroundImage || el.getAttribute('src') || '')?.[1] || 0);
    }
    return 0;
}

export function initGetAway(openDetail) {
    loadCatalog().catch(() => {});
    setToastAction((text) => {
        const id = missingItem(text);
        return id ? { label: 'Cách nhận', run: () => openGetAway(id) } : null;
    });
    document.addEventListener('click', (ev) => {
        const id = itemUnder(ev);
        if (id > 1000) openDetail({ itemId: id });
    });
}
