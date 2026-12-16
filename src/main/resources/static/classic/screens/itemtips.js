// Classic — popup vật phẩm trong Túi (UITipsItem gốc): tên, số lượng, tác dụng, mô tả, nút Dùng.
// Vật phẩm cần chọn (tướng / bộ trang bị / loại Ấn Ký / bộ Bảo Khí / tướng 5★) hỏi qua hộp chọn trước khi mở.
// Mảnh tướng: ghép tướng khi đủ 50 mảnh.

import { itemCell, mountItem, openHvbvScreen, stackPanel } from '../engine/csb-ui.js';
import { renderItemIcon } from '../engine/icons.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { originalName } from '../core/hero-map.js';
import { heroHeadUrl } from './heroes.js';

const EQUIP_SETS = [['VALOR', 'Bộ Chiến Thần'], ['GUARDIAN', 'Bộ Thiết Vệ'], ['TEMPEST', 'Bộ Cuồng Phong'], ['ARCANE', 'Bộ Huyền Bí']];
const SIGIL_TYPES = [['LIFE', 'Ấn Sinh Mệnh'], ['ATTACK', 'Ấn Công Kích'], ['SPEED', 'Ấn Tốc Độ'], ['CRIT', 'Ấn Bạo Kích'], ['GUARD', 'Ấn Thủ Hộ'], ['CONTROL', 'Ấn Khống Chế']];
const RELIC_SETS = [['CRIMSON_FLAME', 'Liệt Diễm Bá Vương'], ['VOID_AEGIS', 'Bất Diệt Thánh Thuẫn'], ['STORM_TEMPEST', 'Cuồng Phong Cực Tốc'], ['CELESTIAL_GRACE', 'Thiên Giới Thánh Quang']];

// ------------------------------------------------------------------ hộp chọn đơn giản (cùng kiểu hộp xác nhận)
const CSS = `
.ch-ov{position:fixed;inset:0;z-index:2100;background:rgba(0,0,0,.62);display:grid;place-items:center}
.ch-box{width:min(520px,94vw);max-height:86vh;display:flex;flex-direction:column;background:linear-gradient(#fff8e6,#f3dfb4);border:3px solid #8a5a24;border-radius:14px;overflow:hidden;color:#4a2c10;font-family:'HVBV-UTM',system-ui,sans-serif}
.ch-head{background:linear-gradient(#c8852e,#9b5d1c);color:#fff;font-weight:800;padding:10px 14px;text-align:center;font-size:18px}
.ch-bar{padding:8px 10px 0;display:flex;flex-direction:column;gap:6px}
.ch-search{width:100%;box-sizing:border-box;padding:7px 10px;border:2px solid #b98a4a;border-radius:9px;background:#fffdf5;font-size:14px;color:#3d220a}
.ch-chips{display:flex;flex-wrap:wrap;gap:5px}
.ch-chip{border:1.5px solid #9d7137;border-radius:999px;padding:4px 9px;background:#fff8e6;color:#5a3714;font-size:12px;font-weight:800;cursor:pointer}
.ch-chip.on{background:#c8852e;color:#fff;border-color:#7a440d}
.ch-list{overflow:auto;padding:10px;display:grid;grid-template-columns:repeat(auto-fill,minmax(106px,1fr));gap:8px}
.ch-opt{border:2px solid #b98a4a;border-radius:10px;background:#fffdf5;padding:7px 5px;cursor:pointer;text-align:center;font-weight:700;font-size:13px}
.ch-opt:hover{background:#ffe9b0}
.ch-opt img{width:64px;height:64px;object-fit:cover;border-radius:8px;display:block;margin:0 auto 4px}
.ch-opt small{display:block;font-weight:600;color:#7a5a36;font-size:10.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.ch-foot{padding:8px;text-align:center}.ch-foot button{padding:8px 22px;border-radius:9px;border:2px solid #6b3f12;background:#e9dcc3;font-weight:800;cursor:pointer}`;

const ORIGINAL_RACES = [
    [0, 'Tất cả'], [1, 'Khoa Học'], [2, 'Ma Pháp'], [3, 'Chiến Đấu'], [4, 'Thần Minh'], [5, 'Ác Ma'], [7, 'Hỗn Loạn'],
];

function openOriginalHeroChoice(title, heroes) {
    if (!document.getElementById('ch-css')) {
        const st = document.createElement('style');
        st.id = 'ch-css';
        st.textContent = CSS;
        document.head.appendChild(st);
    }
    return new Promise(resolve => {
        const ov = document.createElement('div');
        ov.className = 'ch-ov';
        ov.innerHTML = `<div class="ch-box">
            <div class="ch-head">${escapeHtml(title)} (${heroes.length} Anh Hùng gốc)</div>
            <div class="ch-bar">
                <input class="ch-search" type="search" placeholder="Tìm tên tướng (VD: Tohka, Gilgamesh, Mikasa, Saitama, Rimuru…)">
                <div class="ch-chips">${ORIGINAL_RACES.map(([r, lbl]) => `<button type="button" class="ch-chip ${r === 0 ? 'on' : ''}" data-race="${r}">${lbl}</button>`).join('')}</div>
            </div>
            <div class="ch-list"></div>
            <div class="ch-foot"><button type="button" data-cancel>Huỷ</button></div>
        </div>`;
        const list = ov.querySelector('.ch-list');
        const search = ov.querySelector('.ch-search');
        let raceFilter = 0;
        let query = '';
        const draw = () => {
            list.innerHTML = '';
            const q = query.trim().toLowerCase();
            const filtered = heroes.filter(h => {
                if (raceFilter !== 0 && Number(h.race) !== raceFilter) return false;
                if (q && !h.displayName.toLowerCase().includes(q) && !(h.name || '').toLowerCase().includes(q)) return false;
                return true;
            });
            filtered.forEach(h => {
                const b = document.createElement('div');
                b.className = 'ch-opt';
                b.innerHTML = `<img src="/classic-game/res/icon/HeroHead/herohead_${escapeHtml(h.modelId)}.png" alt="">${escapeHtml(h.displayName)}<small>${'★'.repeat(Math.min(5, h.initialStar || 5))} • ${escapeHtml(h.raceName || '')}</small>`;
                b.onclick = () => { ov.remove(); resolve(String(h.id)); };
                list.appendChild(b);
            });
            if (!filtered.length) {
                list.innerHTML = '<div style="grid-column:1/-1;text-align:center;padding:24px;color:#7a5a36">Không tìm thấy anh hùng phù hợp</div>';
            }
        };
        search.oninput = () => { query = search.value; draw(); };
        ov.querySelectorAll('.ch-chip').forEach(btn => {
            btn.onclick = () => {
                raceFilter = Number(btn.dataset.race);
                ov.querySelectorAll('.ch-chip').forEach(x => x.classList.toggle('on', x === btn));
                draw();
            };
        });
        const done = () => { ov.remove(); resolve(null); };
        ov.querySelector('[data-cancel]').onclick = done;
        ov.onclick = (e) => { if (e.target === ov) done(); };
        document.body.appendChild(ov);
        draw();
    });
}

function openChoice(title, options) {
    if (!document.getElementById('ch-css')) {
        const st = document.createElement('style');
        st.id = 'ch-css';
        st.textContent = CSS;
        document.head.appendChild(st);
    }
    return new Promise(resolve => {
        const ov = document.createElement('div');
        ov.className = 'ch-ov';
        ov.innerHTML = `<div class="ch-box"><div class="ch-head">${escapeHtml(title)}</div><div class="ch-list"></div>`
            + '<div class="ch-foot"><button type="button">Huỷ</button></div></div>';
        const list = ov.querySelector('.ch-list');
        options.forEach(o => {
            const b = document.createElement('div');
            b.className = 'ch-opt';
            b.innerHTML = `${o.img ? `<img src="${o.img}" alt="">` : ''}${escapeHtml(o.label)}${o.sub ? `<small>${escapeHtml(o.sub)}</small>` : ''}`;
            b.onclick = () => { ov.remove(); resolve(o.value); };
            list.appendChild(b);
        });
        const done = () => { ov.remove(); resolve(null); };
        ov.querySelector('.ch-foot button').onclick = done;
        ov.onclick = (e) => { if (e.target === ov) done(); };
        document.body.appendChild(ov);
    });
}

/** Hỏi lựa chọn cần thiết cho vật phẩm; trả {heroId, choiceCode} hoặc null nếu huỷ. */
async function askSelection(it) {
    const kind = it.selectionKind || 'NONE';
    if (kind === 'NONE') return {};
    if (kind === 'ORIGINAL_HERO') {
        const col = await GameApi.getOriginalHeroCollection();
        const playable = (col?.heroes || [])
            .map(e => e.source)
            .filter(h => h && h.playable === true)
            .map(h => ({ ...h, displayName: h.originalName || h.name || `#${h.id}` }))
            .sort((a, b) => (Number(b.initialStar || 0) - Number(a.initialStar || 0)) || (Number(b.quality || 0) - Number(a.quality || 0)) || a.displayName.localeCompare(b.displayName, 'vi'));
        const id = await openOriginalHeroChoice(it.name, playable);
        return id == null ? null : { choiceCode: id };
    }
    if (kind === 'OWNED_HERO') {
        const heroes = state.data?.heroes || [];
        const id = await openChoice(it.name, heroes.map(h => ({ value: h.id, label: h.name, sub: `Lv.${h.level} • ${h.stars}★ • ${h.shards || 0} mảnh`, img: heroHeadUrl(h) })));
        return id == null ? null : { heroId: id };
    }
    if (kind === 'HERO_5STAR_TEMPLATE') {
        const list = state.inventoryData?.fiveStarHeroes || [];
        const code = await openChoice(it.name, list.map(h => ({
            value: h.templateCode, label: originalName(h.templateCode, h.role, h.name), sub: h.factionName,
            img: heroHeadUrl({ templateCode: h.templateCode, role: h.role }),
        })));
        return code == null ? null : { choiceCode: code };
    }
    const lists = { EQUIP_SET: EQUIP_SETS, SIGIL_TYPE: SIGIL_TYPES, RELIC_SET: RELIC_SETS };
    const opts = lists[kind];
    if (!opts) return {};
    const code = await openChoice(it.name, opts.map(([value, label]) => ({ value, label })));
    return code == null ? null : { choiceCode: code };
}

function block(ui, name, title, text) {
    const fn = ui.clone(name);
    if (!fn) return null;
    fn.text('Text_basic_des', title);
    const v = fn.text('Text_basic_des_0', text);
    if (v) {
        v.style.left = '108px';
        v.style.fontSize = '19px';
        v.style.lineHeight = '1.35';
        v.style.whiteSpace = 'normal';
        v.style.width = '296px';
        v.style.paddingTop = '6px';
        v.style.paddingBottom = '10px';
    }
    fn.root.style.height = '96px';
    fn.hide('Panel_item_type');
    return fn.root;
}

/**
 * Popup vật phẩm túi.
 * @param {object} it InventoryItemDto
 * @param {Function} after gọi sau khi dùng (vẽ lại túi)
 */
export async function openItemTips(it, after) {
    const ui = await openHvbvScreen('UITipsItem');
    mountItem(ui.el('Panel_item_show'), itemCell({ iconHtml: renderItemIcon(it.code, 100), quality: 4 }));
    ui.text('Text_item_name', it.name);
    ui.hide('Panel_shards_type');
    ui.text('Text_num_title', 'Số lượng:');
    ui.text('Text_num', fmtCompact(it.quantity));
    const items = [block(ui, 'Panel_function', 'Tác dụng:', it.description || '')].filter(Boolean);
    const btns = ui.clone('Panel_change_btn_1');
    if (btns) {
        btns.hide('Button_sell');
        btns.text('Text_use', 'Dùng');
        btns.click('Button_use', () => withActionLock(async () => {
            const sel = await askSelection(it);
            if (sel === null) return;
            try {
                const r = await GameApi.openInventoryItem(it.code, sel.heroId ?? null, sel.choiceCode ?? null);
                showToast(r?.message || `Đã dùng ${it.name}`);
                ui.close();
                if (it.selectionKind === 'ORIGINAL_HERO') {
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                }
                await refreshState();
                if (typeof after === 'function') after();
            } catch (e) {
                showToast(e.message || 'Không dùng được', true);
            }
        }));
        items.push(btns.root);
    }
    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_1'), items, padBottom: 18 });
    return ui;
}

/** Mảnh tướng: ghép tướng khi đủ 50, chưa đủ thì báo. */
export async function useHeroShards(s, after) {
    if ((s.shards || 0) < 50) { showToast(`${s.name}: ${s.shards}/50 mảnh — cần 50 mảnh để ghép tướng.`); return; }
    await withActionLock(async () => {
        try {
            const r = await GameApi.fuseHeroShards(s.templateCode);
            showToast(r?.message || `Đã ghép ${s.name}`);
            await refreshState();
            if (typeof after === 'function') after();
        } catch (e) {
            showToast(e.message || 'Không ghép được', true);
        }
    });
}
