// Classic — popup vật phẩm trong Túi (UITipsItem gốc): tên, số lượng, tác dụng, mô tả, nút Dùng.
// Vật phẩm cần chọn (tướng / bộ trang bị / loại Ấn Ký / bộ Bảo Khí / tướng 5★) dùng hộp chọn CSB gốc UITipsSelect.
// Mảnh tướng: ghép tướng khi đủ 50 mảnh.

import { itemCell, mountItem, openHvbvScreen, stackPanel, uiTex } from '../engine/csb-ui.js';
import { renderItemIcon } from '../engine/icons.js';
import { GameApi } from '../core/api.js';
import { showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { heroHeadUrl } from './heroes.js';

const EQUIP_SETS = [['VALOR', 'Bộ Chiến Thần'], ['GUARDIAN', 'Bộ Thiết Vệ'], ['TEMPEST', 'Bộ Cuồng Phong'], ['ARCANE', 'Bộ Huyền Bí']];
const SIGIL_TYPES = [['LIFE', 'Ấn Sinh Mệnh'], ['ATTACK', 'Ấn Công Kích'], ['SPEED', 'Ấn Tốc Độ'], ['CRIT', 'Ấn Bạo Kích'], ['GUARD', 'Ấn Thủ Hộ'], ['CONTROL', 'Ấn Khống Chế']];
const RELIC_SETS = [['CRIMSON_FLAME', 'Liệt Diễm Bá Vương'], ['VOID_AEGIS', 'Bất Diệt Thánh Thuẫn'], ['STORM_TEMPEST', 'Cuồng Phong Cực Tốc'], ['CELESTIAL_GRACE', 'Thiên Giới Thánh Quang']];

const ORIGINAL_RACES = [
    [0, 'Tất cả'], [1, 'Khoa Học'], [2, 'Ma Pháp'], [3, 'Chiến Đấu'], [4, 'Thần Minh'], [5, 'Ác Ma'], [7, 'Hỗn Loạn'],
];

function styleSelectSureBtn(ui, label = 'Nhận') {
    const btn = ui.el('Button_Sure');
    const txt = btn?.querySelector('[data-n="Text_sure"]');
    if (txt) {
        txt.textContent = label;
        txt.style.left = '8px';
        txt.style.bottom = '0px';
        txt.style.width = '146px';
        txt.style.height = '68px';
        txt.style.justifyContent = 'center';
        txt.style.alignItems = 'center';
        txt.style.whiteSpace = 'nowrap';
        txt.style.fontSize = '25px';
    }
    return btn;
}

function buildSelectCard(opt, isSelected, onPick) {
    const card = document.createElement('div');
    card.className = 'hvu hvu-clickable';
    card.style.cssText = 'position:relative;width:124px;height:146px;display:flex;flex-direction:column;align-items:center;'
        + `padding:4px 2px;border-radius:10px;border:2px solid ${isSelected ? '#e89012' : 'transparent'};`
        + `background:${isSelected ? 'rgba(255,214,102,.32)' : 'transparent'};`;
    const slot = document.createElement('div');
    slot.style.cssText = 'position:relative;width:104px;height:104px;';
    mountItem(slot, itemCell({
        icon: opt.img || '',
        quality: opt.quality ?? 4,
        stars: opt.stars || 0,
        count: opt.badge || '',
    }));
    if (isSelected) {
        const tick = document.createElement('div');
        tick.style.cssText = `position:absolute;right:2px;top:2px;width:30px;height:30px;background:url('${uiTex('common_233.png')}') center/contain no-repeat;pointer-events:none;`;
        slot.appendChild(tick);
    }
    const nameEl = document.createElement('div');
    nameEl.style.cssText = 'width:120px;margin-top:4px;text-align:center;color:#3d2410;'
        + "font:700 17px/1.15 'HVBV-UTM',sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:none;";
    nameEl.textContent = opt.label || '';
    card.append(slot, nameEl);
    card.onclick = (ev) => { ev.stopPropagation(); onPick(); };
    return card;
}

/** Hộp chọn Anh Hùng gốc trên bố cục CSB UITipsSelect gốc (có lọc hệ & tìm tên). */
async function openOriginalHeroChoice(title, heroes) {
    const ui = await openHvbvScreen('UITipsSelect', { touchClose: false });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v) => { if (settled) return; settled = true; ui.close(); resolve(v); };

        ui.hide('Panel_more');
        ui.hide('Panel_item');
        ui.show('Panel_one');

        const des = ui.el('Text_reward_des');
        if (des) {
            des.textContent = `${title} (${heroes.length} Anh Hùng gốc)`;
            des.style.left = '66px';
            des.style.width = '588px';
            des.style.justifyContent = 'center';
            des.style.textAlign = 'center';
            des.style.whiteSpace = 'nowrap';
            des.style.overflow = 'hidden';
            des.style.textOverflow = 'ellipsis';
            des.style.color = '#4a2c10';
            des.style.textShadow = 'none';
        }

        const list = ui.el('ListView_reward_goods');
        let raceFilter = 0;
        let query = '';
        let selectedId = null;

        // Thanh lọc hệ + tìm tên gọn gàng ngay phía trên danh sách trong Panel_one
        const panelOne = ui.el('Panel_one');
        const filterBar = document.createElement('div');
        filterBar.className = 'hvu';
        filterBar.style.cssText = 'left:72px;bottom:760px;width:576px;height:66px;display:flex;flex-direction:column;gap:4px;pointer-events:auto;';
        const search = document.createElement('input');
        search.type = 'search';
        search.placeholder = 'Tìm tên Anh Hùng (Tohka, Gilgamesh, Mikasa...)';
        search.style.cssText = 'width:100%;height:30px;box-sizing:border-box;padding:0 12px;border:2px solid #9d6f36;border-radius:8px;'
            + "background:#fffdf6;color:#3d220a;font:700 16px 'HVBV-UTM',system-ui,sans-serif;outline:none;";
        const chipRow = document.createElement('div');
        chipRow.style.cssText = 'display:flex;gap:4px;flex-wrap:nowrap;overflow-x:auto;scrollbar-width:none;';
        filterBar.append(search, chipRow);
        if (panelOne) panelOne.appendChild(filterBar);

        if (list) {
            list.style.left = '72px';
            list.style.bottom = '496px';
            list.style.width = '576px';
            list.style.height = '258px';
            list.style.gap = '6px 12px';
            list.style.padding = '6px 8px';
            list.style.justifyContent = 'flex-start';
        }

        const sureBtn = styleSelectSureBtn(ui, 'Nhận');

        const drawChips = () => {
            chipRow.innerHTML = '';
            ORIGINAL_RACES.forEach(([r, lbl]) => {
                const b = document.createElement('button');
                b.type = 'button';
                const on = raceFilter === r;
                b.textContent = lbl;
                b.style.cssText = `flex:none;padding:3px 10px;border-radius:999px;border:1.5px solid ${on ? '#7a440d' : '#a87d45'};`
                    + `background:${on ? '#c87e22' : '#fff7e2'};color:${on ? '#fff' : '#4a2c10'};`
                    + "font:700 14px 'HVBV-UTM',system-ui,sans-serif;cursor:pointer;";
                b.onclick = () => { raceFilter = r; drawChips(); draw(); };
                chipRow.appendChild(b);
            });
        };

        const draw = () => {
            if (!list) return;
            list.innerHTML = '';
            const q = query.trim().toLowerCase();
            const filtered = heroes.filter(h => {
                if (raceFilter !== 0 && Number(h.race) !== raceFilter) return false;
                if (q && !h.displayName.toLowerCase().includes(q) && !(h.name || '').toLowerCase().includes(q)) return false;
                return true;
            });
            filtered.forEach((h) => {
                const sid = String(h.id);
                const card = buildSelectCard({
                    img: `/classic-game/res/icon/HeroHead/herohead_${h.modelId}.png`,
                    label: h.displayName,
                    quality: Math.min(6, Math.max(3, Number(h.quality || h.initialStar || 5))),
                    stars: Math.min(5, h.initialStar || 5),
                }, selectedId === sid, () => {
                    selectedId = sid;
                    draw();
                });
                list.appendChild(card);
            });
            if (!filtered.length) {
                const empty = document.createElement('div');
                empty.style.cssText = 'width:100%;text-align:center;padding:40px 0;color:#7a5a36;font:700 20px HVBV-UTM,sans-serif;';
                empty.textContent = 'Không tìm thấy Anh Hùng phù hợp';
                list.appendChild(empty);
            }
            if (sureBtn) sureBtn.classList.toggle('hvu-disabled', !selectedId);
        };

        search.oninput = () => { query = search.value; draw(); };
        ui.click(sureBtn, () => {
            if (!selectedId) { showToast('Hãy chọn 1 Anh Hùng trước khi nhận.', true); return; }
            done(selectedId);
        });
        ui.click('Panel_touch', () => done(null));
        ui.click('Image_11', () => done(null));
        drawChips();
        draw();
    });
}

/** Hộp chọn vật phẩm / bộ trang bị trên bố cục CSB UITipsSelect gốc. */
async function openChoice(title, options) {
    const ui = await openHvbvScreen('UITipsSelect', { touchClose: false });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v) => { if (settled) return; settled = true; ui.close(); resolve(v); };

        ui.hide('Panel_more');
        ui.hide('Panel_item');
        ui.show('Panel_one');

        const des = ui.el('Text_reward_des');
        if (des) {
            des.textContent = `${title} — Chọn 1 phần thưởng`;
            des.style.left = '66px';
            des.style.width = '588px';
            des.style.justifyContent = 'center';
            des.style.textAlign = 'center';
            des.style.color = '#4a2c10';
            des.style.textShadow = 'none';
        }

        const list = ui.el('ListView_reward_goods');
        if (list) {
            list.style.gap = '8px 14px';
            list.style.padding = '10px 8px';
            list.style.justifyContent = 'center';
        }

        let selectedValue = options.length === 1 ? options[0].value : null;
        const sureBtn = styleSelectSureBtn(ui, 'Nhận');

        const draw = () => {
            if (!list) return;
            list.innerHTML = '';
            options.forEach((o) => {
                const card = buildSelectCard({
                    img: o.img || '',
                    label: o.label,
                    quality: 4,
                    badge: o.sub || '',
                }, selectedValue === o.value, () => {
                    selectedValue = o.value;
                    draw();
                });
                list.appendChild(card);
            });
            if (sureBtn) sureBtn.classList.toggle('hvu-disabled', selectedValue == null);
        };

        ui.click(sureBtn, () => {
            if (selectedValue == null) { showToast('Hãy chọn 1 mục trước khi nhận.', true); return; }
            done(selectedValue);
        });
        ui.click('Panel_touch', () => done(null));
        ui.click('Image_11', () => done(null));
        draw();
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
            value: h.templateCode, label: h.originalName || h.name || h.templateCode, sub: h.factionName,
            img: heroHeadUrl({ modelId: h.modelId, role: h.role }),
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
 * Bảng thông tin chỉ để xem (UITipsItem): ô hình, tên, dòng phụ và các khối [tiêu đề, nội dung]; khối trống bị bỏ qua.
 */
export async function openInfoTips({ cell, name, sub = '', blocks = [] }) {
    const ui = await openHvbvScreen('UITipsItem');
    mountItem(ui.el('Panel_item_show'), cell);
    ui.text('Text_item_name', name || '');
    ui.hide('Panel_shards_type');
    ui.hide('Text_num');
    const subEl = ui.text('Text_num_title', sub);
    if (subEl) Object.assign(subEl.style, { width: '260px', whiteSpace: 'nowrap' });
    const items = blocks.filter(([, text]) => text).map(([title, text]) => {
        const el = document.createElement('div');
        el.style.cssText = 'position:relative;flex:0 0 auto;width:400px;box-sizing:border-box;padding:6px 4px 10px;'
            + "font:600 18px/1.4 'HVBV-UTM',sans-serif;color:#5c3a16;white-space:pre-line";
        const head = document.createElement('div');
        head.style.cssText = 'color:#b04200;font-weight:800';
        head.textContent = title || '';
        el.append(head, document.createTextNode(text));
        ui.el('Panel_tips_show').appendChild(el); // đo chiều cao thật để stackPanel co giãn khung
        el.style.height = `${el.offsetHeight}px`;
        return el;
    }).filter(Boolean);
    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_1'), items, padBottom: 18 });
    return ui;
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
                await showRewardPopup(r, { title: 'MỞ VẬT PHẨM', subtitle: it.name || '' });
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
            await showRewardPopup(r, { title: 'GHÉP MẢNH ANH HÙNG', subtitle: s.name || '' });
        } catch (e) {
            showToast(e.message || 'Không ghép được', true);
        }
    });
}
