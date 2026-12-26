// Classic — Bảo Khí theo bản gốc: UITipsTreasure (chi tiết), UITreasureWash (tẩy luyện), UIEquip/Panel_treasure (ghép),
// UITreasureMixChoose (chọn vật liệu), UITreasureChange + UITreasureChoose (đổi), UITreasureSell (bán).

import { inheritedNotice } from './inherit-lock.js';
import { GameApi } from '../core/api.js';
import { openRuleModal, showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';

const ICON = '/classic-game/res/icon/';
const attrIcon = (n) => uiTex(`icon_uiattribute_attribute_${n}.png`);
/** Màu theo TAB_TreasureRandomAtt.u_AttColor (UIEquip.lua:drawAttrItem). */
const TIER_COLOR = ['#1a62d8', '#BE69FF', '#F69D1E'];
/** TAB_Color theo phẩm Bảo Khí 1 Thường / 2 Ưu Tú / 3 Hoàn Mỹ. */
const GRADE_COLOR = { 1: '#2f7fd6', 2: '#a03fd8', 3: '#d9581c' };
const POSITIONS = ['Chủ Thủ', 'Phụ Thủ', 'Lễ Trang', 'Trang Sức'];

/** TAB_Rule 74, 75, 77 (TAB_Describe 2743..2750, 2760..2762). */
export const TREASURE_RULES = [
    {
        heading: 'Tẩy luyện Bảo Khí',
        lines: [
            '1. Bảo Khí phẩm Ưu Tú và Hoàn Mỹ có thể tẩy luyện, sau khi tẩy luyện có thể thay đổi loại hình và trị số thuộc tính ngẫu nhiên.',
            '2. Thuộc tính tẩy luyện chỉ tăng chứ không giảm, sau khi 1 Bảo Khí đạt lượt tẩy luyện nhất định, trị số thuộc tính này sẽ đạt giới hạn.',
            '3. Khi tẩy luyện Bảo Khí có thể khóa thuộc tính. Sau khi khóa, tiến hành tẩy luyện tiếp sẽ chỉ thay đổi trị số thuộc tính, không thay đổi loại hình thuộc tính.',
        ],
    },
    {
        heading: 'Ghép Bảo Khí',
        lines: [
            '1. Bảo Khí có cùng loại, phẩm, cấp sao, vị trí có thể ghép thành Bảo Khí 1 sao cao.',
            '2. Sau khi ghép, thuộc tính cố định của Bảo Khí tăng thành thuộc tính sao cao, thuộc tính ngẫu nhiên khi ghép có thể tự chủ chọn thuộc tính cần lưu lại.',
            '3. Sau khi ghép Bảo Khí, có thể kế thừa lượt tẩy luyện ban đầu.',
            '4. Khi bán Bảo Khí, vật liệu tẩy luyện sẽ được hoàn trả 100% dựa trên lượt tẩy luyện.',
            '5. Ghép Bảo Khí tạm thời mở ghép đến Bảo Khí 4 sao.',
        ],
    },
    {
        heading: 'Chọn thuộc tính ngẫu nhiên',
        lines: [
            '1. Thuộc tính ngẫu nhiên có thể chọn số lượng và phẩm Bảo Khí, Ưu Tú 1 dòng, Hoàn Mỹ 2 dòng.',
            '2. Thuộc tính ngẫu nhiên có thể chọn là thuộc tính ngẫu nhiên hiện có để ghép vật liệu.',
            '3. Cùng 1 thuộc tính chỉ được chọn 1, giá trị cố định và tỉ lệ thuộc tính được xem là thuộc tính khác loại.',
        ],
    },
];
const showRules = () => openRuleModal({ title: 'Quy tắc Bảo Khí', sections: TREASURE_RULES });

const cellOf = (icon, quality, star, extra = {}) => itemCell({
    icon: `${ICON}Item/item_${icon}.png`, quality: Math.max(1, Number(quality || 1)), count: '★'.repeat(Math.max(1, star || 1)), ...extra,
});
const cellOfDetail = (d) => cellOf(d.relic.originalIconId, d.quality, d.relic.stars);

const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
const q = (root, name) => root?.querySelector(`[data-n="${name}"]`);

/** Nhân bản một hàng mẫu CSB để xếp vào ListView. */
function rowFrom(tpl) {
    const c = tpl.cloneNode(true);
    c.classList.remove('hvu-hide');
    c.dataset.clone = '1';
    css(c, { position: 'relative', left: '0', bottom: 'auto', flex: '0 0 auto' });
    return c;
}

function tapOn(el, fn) {
    if (!el) return;
    el.classList.add('hvu-clickable');
    el.style.pointerEvents = 'auto';
    el.onclick = (ev) => { ev.stopPropagation(); if (!el.classList.contains('hvu-disabled')) fn(ev); };
}

/** Ô nguyên liệu "có / cần", đỏ khi thiếu. */
function fillCost(ui, box, iconName, numName, cost) {
    const host = ui.el(box);
    ui.show(host, Boolean(cost));
    if (!host || !cost) return;
    ui.img(q(host, iconName), `${ICON}Item/item_${cost.icon}.png`);
    css(q(host, iconName), { backgroundSize: 'contain', backgroundRepeat: 'no-repeat', backgroundPosition: 'center' });
    host.title = cost.name;
    const num = q(host, numName);
    if (num) {
        num.textContent = `${fmtCompact(cost.owned)}/${fmtCompact(cost.need)}`;
        num.style.color = cost.owned < cost.need ? '#FF221D' : '#00ff05';
    }
}

function setChecked(box, on) {
    const cr = box?.querySelector('.hvu-cross');
    if (cr) cr.style.display = on ? '' : 'none';
}

async function act(fn, fallback) {
    await withActionLock(async () => {
        try { await fn(); } catch (err) { showToast(err.message || fallback, true); }
    });
}

// =====================================================================
// UITipsTreasure — chi tiết Bảo Khí
// =====================================================================
/**
 * @param {number|null} instanceId tướng đang mặc (null = mở từ túi)
 * @param {{id:number}} relic
 * @param {Function|null} onSwap mở danh sách để thay món khác
 * @param {Function|null} onDone gọi sau mỗi thay đổi
 */
/** inherited: instanceId đang kế thừa Bảo Khí này, chỉ xem. */
export async function openNativeTreasureTips(instanceId, relic, _bonuses, onSwap, onDone, inherited = false) {
    let d = await GameApi.getOriginalRelic(relic.id, inherited ? instanceId : null);
    const ui = await openHvbvScreen('UITipsTreasure');
    const list = ui.el('ListView_2');
    const tpl = {};
    ['Panel_basic', 'Panel_random', 'Panel_suits', 'Panel_describe', 'Panel_skill_1', 'Panel_two_button', 'Panel_four_button',
        'Panel_five_button', 'Panel_basic_att', 'Panel_suits_att_1', 'Panel_suits_att_2', 'Panel_reson'].forEach(n => {
        tpl[n] = ui.el(n);
        ui.hide(n);
    });
    ui.show('Button_question');
    ui.click('Button_question', showRules);
    if (d.equipped === false) instanceId = null;

    const reload = async () => {
        d = await GameApi.getOriginalRelic(relic.id);
        draw();
        await refreshState({ force: true });
        if (onDone) await onDone();
    };
    const closeAndRefresh = async () => {
        ui.close();
        await refreshState({ force: true });
        if (onDone) await onDone();
    };

    const head = (panel, name, text, extraName, extra) => {
        const row = rowFrom(tpl[panel]);
        const t = q(row, name);
        if (t) t.textContent = text;
        const e = extraName && q(row, extraName);
        if (e) e.textContent = extra;
        row.querySelectorAll('.hvu-list, .hvu-btn').forEach(x => x.remove());
        // chỉ giữ dải tiêu đề, nội dung xếp thành các hàng riêng phía dưới
        const top = parseFloat(tpl[panel].style.height) - 27;
        css(row, { height: '27px' });
        [t, e].forEach(x => { if (x) x.style.bottom = `${parseFloat(x.style.bottom) - top}px`; });
        list.appendChild(row);
        return row;
    };
    const attRow = (p, color) => {
        const row = rowFrom(tpl.Panel_basic_att);
        css(row, { width: '400px', height: '34px' });
        const ic = q(row, 'Image_att_type');
        ui.img(ic, attrIcon(p.icon));
        css(ic, { transform: 'scale(.7)', bottom: '-6px' });
        const nm = q(row, 'Text_basic_name');
        const v = q(row, 'Text_basic_num');
        nm.textContent = p.label;
        v.textContent = p.valueText + (p.maxed && color ? ' (max)' : '');
        [nm, v].forEach(x => { x.style.bottom = '6px'; x.style.color = color || '#7b5f48'; });
        css(nm, { justifyContent: 'flex-start' });
        css(v, { justifyContent: 'flex-start' });
        list.appendChild(row);
    };
    const textRow = (text, color, tail) => {
        const row = document.createElement('div');
        row.className = 'hvu';
        row.style.cssText = `position:relative;left:0;bottom:auto;flex:0 0 auto;width:396px;padding:3px 6px 5px;box-sizing:border-box;font:700 18px/1.35 HVBV-UTM,sans-serif;color:${color};white-space:normal`;
        row.textContent = text;
        if (tail) {
            const s = document.createElement('span');
            s.textContent = ` ${tail}`;
            s.style.color = '#1A954A';
            row.appendChild(s);
        }
        list.appendChild(row);
    };

    function draw() {
        mountItem(ui.el('Panel_item'), cellOfDetail(d));
        const nm = ui.text('Text_equip_name', `[${d.relic.gradeName}] ${d.relic.originalName}`);
        css(nm, { width: '262px', fontSize: '20px', whiteSpace: 'normal', lineHeight: '1.15', justifyContent: 'flex-start', textAlign: 'left', color: GRADE_COLOR[d.gradeTier] });
        ui.text('Text_equip_type', 'Loại:');
        ui.text('Text_type_show', d.relic.originalSlotName);
        ui.text('Text_suit_name', d.relic.originalSetName);

        list.innerHTML = '';
        head('Panel_basic', 'Text_basic_des', 'Thuộc tính cơ bản');
        attRow(d.base);
        if (d.props.length) {
            head('Panel_random', 'Text_random', 'Thuộc tính ngẫu nhiên');
            d.props.forEach(p => attRow(p, TIER_COLOR[p.tier]));
        }
        const have = d.equipped ? d.suitCount : 0;
        head('Panel_suits', 'Text_suits_des', 'Hiệu quả bộ', 'Text_suits_have', `(${have}/4)`);
        d.suitLines.forEach(l => textRow(`${l.pieces} món: ${l.text}`, l.active ? '#8a3b00' : '#8d8478', l.active ? '(Đã kích hoạt)' : ''));
        if (d.relic.washCount) textRow(`Bảo Khí này đã tẩy luyện ${d.relic.washCount} lần`, '#6b5a43');

        // Nút theo UITipsTreasure.lua:264-302 — Bán/Tháo, Tẩy, Mặc/Thay, Ghép, Đổi
        const old = list.parentElement.querySelector(':scope > [data-clone-bar]');
        if (old) old.remove();
        if (inherited) {
            const note = inheritedNotice(ui);
            note.dataset.cloneBar = '1';
            css(note, { position: 'absolute', left: '13px', bottom: '24px' });
            list.parentElement.appendChild(note);
            css(list, { height: '300px', bottom: '140px' });
            return;
        }
        const panel = d.canExchange ? 'Panel_five_button' : 'Panel_four_button';
        const bar = tpl[panel].cloneNode(true);
        bar.dataset.clone = '1';
        bar.dataset.cloneBar = '1';
        bar.classList.remove('hvu-hide');
        css(bar, { left: '13px', bottom: '4px', transform: '' });
        list.parentElement.appendChild(bar);
        css(list, { height: '300px', bottom: '140px' });
        const btn = (name, label, visible, fn, enabled = true) => {
            const b = q(bar, name);
            if (!b) return;
            b.classList.toggle('hvu-hide', !visible);
            const t = b.querySelector('.hvu-text');
            if (t) t.textContent = label;
            css(b, { filter: enabled ? '' : 'grayscale(1)' });
            tapOn(b, fn);
        };
        btn('Button_sell', 'Bán', !d.equipped, () => openTreasureSell(d, closeAndRefresh));
        btn('Button_off', 'Tháo', d.equipped && instanceId != null, () => act(async () => {
            await GameApi.unequipOriginalRelic(instanceId, relic.id);
            showToast(`Đã tháo ${d.relic.originalName}`);
            await closeAndRefresh();
        }, 'Không tháo được Bảo Khí'));
        btn('Button_wash', 'Tẩy luyện', true, () => {
            if (!d.canWash) { showToast('Không thể tẩy luyện', true); return; }
            openTreasureWash(relic.id, reload);
        }, d.canWash);
        btn('Button_dress', 'Mặc', false, () => {});
        btn('Button_change', 'Thay', d.equipped && Boolean(onSwap), () => { ui.close(); onSwap(); });
        btn('Button_add', 'Ghép', true, () => {
            if (!d.synthesisCost.length) { showToast('Ghép Bảo Khí tạm thời mở ghép đến Bảo Khí 4 sao.', true); return; }
            openTreasureMix(relic.id, reload);
        }, d.synthesisCost.length > 0);
        btn('Button_turn', 'Đổi', d.canExchange, () => openTreasureChange(relic.id, reload));
        if (d.canExchange && !(d.equipped && onSwap)) { // không có nút Thay/Mặc: canh hai nút còn lại thẳng hàng trên
            css(q(bar, 'Button_add'), { left: '62px' });
            css(q(bar, 'Button_turn'), { left: '217px' });
        }
    }
    draw();
    return ui;
}

// =====================================================================
// UITreasureWash — tẩy luyện
// =====================================================================
export async function openTreasureWash(relicId, onDone) {
    let d = await GameApi.getOriginalRelic(relicId);
    const ui = await openHvbvScreen('UITreasureWash');
    ui.img('Image_title', uiTex('icon_uititle_title_148.png'));
    ui.hide('Panel_skill');
    ui.hide('Panel_random_skill');
    ui.click('Button_wash_tips', showRules);
    const locked = new Set();
    const washBtn = ui.el('Button_wash');
    const washLeft = washBtn.style.left;

    const propRow = (tplName, p, valueName, line) => {
        const row = rowFrom(ui.el(tplName));
        ui.img(q(row, 'Image_attribute'), attrIcon(p.icon));
        const label = q(row, 'Text_data_head');
        label.textContent = p.label;
        css(label, { justifyContent: 'flex-start', width: '110px' });
        [1, 2, 3].forEach(i => {
            const bar = q(row, `LoadingBar_data_${i}`);
            bar.classList.toggle('hvu-hide', i !== p.tier + 1);
            bar.querySelector('.hvu-bar').style.width = `${p.ratio * 95 + 5}%`;
        });
        q(row, valueName).textContent = p.valueText;
        q(row, 'Text_max').classList.toggle('hvu-hide', !p.maxed);
        const box = q(row, 'CheckBox_lock');
        if (box) {
            css(q(box, 'Text_lock'), { fontSize: '17px', whiteSpace: 'nowrap' });
            setChecked(box, locked.has(line));
            tapOn(box, () => {
                if (locked.has(line)) locked.delete(line); else locked.add(line);
                setChecked(box, locked.has(line));
                drawLock();
            });
        }
        return row;
    };
    const drawLock = () => {
        const gem = d.lockCosts[locked.size] || 0;
        const e = ui.text('Text_lock_cost', gem ? `Khóa: ${gem} Kim Cương` : '');
        css(e, { justifyContent: 'flex-end', whiteSpace: 'nowrap', color: d.gems < gem ? '#FF221D' : '#1A954A' });
    };
    const draw = () => {
        mountItem(ui.el('Panel_tre'), cellOfDetail(d));
        css(ui.text('Text_tre_name', `[${d.relic.gradeName}] ${d.relic.originalName}`), { color: GRADE_COLOR[d.gradeTier], whiteSpace: 'nowrap' });
        const base = ui.el('Panel_base_attr');
        ui.img(q(base, 'Image_attribute'), attrIcon(d.base.icon));
        q(base, 'Text_data_head').textContent = d.base.label;
        q(base, 'Text_data').textContent = `${d.base.valueText} (không đổi)`;
        const now = ui.el('ListView_now_data');
        now.innerHTML = '';
        d.props.forEach((p, i) => now.appendChild(propRow('Panel_skill', p, 'Text_data', i)));
        const after = ui.el('ListView_9');
        after.innerHTML = '';
        d.pendingProps.forEach(p => after.appendChild(propRow('Panel_random_skill', p, 'Text_random_data', -1)));
        const pending = d.pendingProps.length > 0;
        ui.show('ListView_9', pending);
        ui.show('Text_nothing_1', !pending);
        ui.show('Panel_non_arrt', d.props.length > 1);
        ui.show('Button_save', pending);
        washBtn.style.left = pending ? washLeft : `${360 - parseFloat(washBtn.style.width) / 2}px`;
        fillCost(ui, 'Image_use_1', 'Image_item_1', 'Text_num_1', d.washCost[0]);
        fillCost(ui, 'Image_use_2', 'Image_item_2', 'Text_num_2', d.washCost[1]);
        css(ui.text('Text_tips_1', `Bảo Khí này đã tẩy luyện ${d.relic.washCount} lần`), { whiteSpace: 'nowrap' });
        drawLock();
    };
    const reload = async () => {
        d = await GameApi.getOriginalRelic(relicId);
        draw();
        if (onDone) await onDone();
    };
    ui.click('Button_wash', () => act(async () => {
        await GameApi.washOriginalRelic(relicId, [...locked]);
        await reload();
    }, 'Không tẩy luyện được Bảo Khí'));
    ui.click('Button_save', () => act(async () => {
        await GameApi.replaceOriginalRelic(relicId);
        await reload();
        showToast('Đã lưu thuộc tính tẩy luyện');
    }, 'Không lưu được thuộc tính'));
    draw();
    return ui;
}

// =====================================================================
// UIEquip / Panel_treasure — ghép 3 thành 1, chọn thuộc tính giữ lại
// =====================================================================
export async function openTreasureMix(relicId, onDone) {
    const d = await GameApi.getOriginalRelic(relicId);
    const ui = await openHvbvScreen('UIEquip', { touchClose: false });
    ['Panel_three', 'Panel_two', 'Panel_equip', 'Panel_runes', 'Panel_item_epic', 'Panel_shards_num', 'Image_equip_bg']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.show('Image_equip_bg_1');
    ui.show('Panel_treasure');
    ui.hide('Button_tre_list');
    ui.hide('Panel_tre_data');
    ui.click('Button_back', () => ui.close());
    ui.click('Button_tips_1', showRules);
    ui.click('Button_tips_2', showRules);

    const need = d.props.length;
    const next = { ...d.relic, stars: d.relic.stars + 1 };
    let mats = [];
    let keep = new Map(); // id dòng TAB_TreasureRandomAtt → "idBảoKhí:dòng"

    const pick = () => openTreasureMixChoose(d.fodders, mats, (chosen) => { mats = chosen; keep = new Map(); draw(); });
    const slot = (i, cell) => {
        const p = ui.el(`Panel_tre_${i}`);
        const add = q(p, 'Button_add');
        const holder = q(p, 'Panel_tre_item');
        add.classList.toggle('hvu-hide', Boolean(cell));
        holder.innerHTML = '';
        if (cell) mountItem(holder, cell);
        tapOn(p, () => { if (i > 1) pick(); });
        tapOn(add, () => { if (i > 1) pick(); });
    };
    function draw() {
        slot(1, cellOfDetail(d));
        [0, 1].forEach(i => slot(i + 2, mats[i] ? cellOf(mats[i].icon, mats[i].quality, mats[i].star) : null));
        const after = ui.show('Panel_after_item');
        mountItem(after, cellOf(next.originalIconId, d.quality, next.stars));
        fillCost(ui, 'Image_tre_use_1', 'Image_item_1', 'Text_num_1', d.synthesisCost[0]);
        fillCost(ui, 'Image_tre_use_2', 'Image_item_2', 'Text_num_2', d.synthesisCost[1]);

        const lines = [{ id: d.relic.id, props: d.props }, ...mats].flatMap(m => m.props.map((p, i) => ({ p, key: `${m.id}:${i}` })));
        ui.show('Image_no_data', !lines.length);
        const list = ui.show('ListView_tre_data', lines.length > 0);
        list.innerHTML = '';
        css(list, { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start' });
        lines.forEach(({ p, key }) => {
            const row = rowFrom(ui.el('Panel_tre_data'));
            ui.img(q(row, 'Image_attribute'), attrIcon(p.icon));
            const nm = q(row, 'Text_data_head');
            nm.textContent = p.label;
            css(nm, { fontSize: '20px', justifyContent: 'flex-start' });
            css(q(row, 'Text_random_data'), { fontSize: '20px', color: TIER_COLOR[p.tier] }).textContent = p.valueText;
            const box = q(row, 'CheckBox_sure');
            setChecked(box, keep.get(p.id) === key);
            tapOn(row, () => {
                if (keep.get(p.id) === key) keep.delete(p.id);
                else if (keep.has(p.id)) { showToast('Cùng 1 thuộc tính chỉ được chọn 1', true); return; }
                else if (keep.size >= need) { showToast(`Bảo Khí hiện tại tối đa chỉ được chọn ${need} thuộc tính ngẫu nhiên`, true); return; }
                else keep.set(p.id, key);
                draw();
            });
            list.appendChild(row);
        });
    }
    ui.click('Button_add_once', () => {
        if (d.fodders.length < 2) { showToast('Chưa có Bảo Khí có thể thêm nhanh', true); return; }
        mats = d.fodders.slice(0, 2);
        keep = new Map();
        draw();
    });
    ui.click('Button_make_new', () => {
        if (!mats.length) { showToast('Hãy đặt vật liệu ghép vào trước', true); return; }
        if (mats.length < 2) { showToast('Số lượng Bảo Khí cần để ghép không đủ', true); return; }
        if (keep.size < need) { showToast(keep.size ? `Hiện có thể chọn ${need} thuộc tính ngẫu nhiên để ghép Bảo Khí` : 'Hãy chọn thuộc tính ngẫu nhiên trước', true); return; }
        act(async () => {
            const res = await GameApi.synthesizeOriginalRelic(relicId, mats.map(m => m.id), [...keep.values()]);
            ui.close();
            if (onDone) await onDone();
            rewardRelic(res.relic, d.quality, 'GHÉP BẢO KHÍ');
        }, 'Không ghép được Bảo Khí');
    });
    draw();
    return ui;
}

const rewardRelic = (r, quality, title) => showRewardPopup(null, {
    title, items: [{ itemId: r.originalConfigId, name: r.originalName, quality, icon: `${ICON}Item/item_${r.originalIconId}.png`, count: 1 }],
});

/** UITreasureMixChoose — chọn tối đa 2 vật liệu. */
async function openTreasureMixChoose(fodders, current, onPick) {
    const ui = await openHvbvScreen('UITreasureMixChoose');
    ui.img('Image_title', uiTex('icon_uititle_title_152.png'));
    ['Panel_star_level', 'Image_19', 'ListView_star_level', 'Panel_content'].forEach(n => ui.hide(n));
    ui.show('Image_no_list', !fodders.length);
    ui.text('Text_no_list_des', 'Chưa có Bảo Khí có thể ghép');
    const chosen = new Set(current.map(m => m.id));
    const list = ui.el('ListView_commodity');
    css(list, { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', gap: '10px' });
    const count = () => ui.text('Text_tips', `(Đã chọn: ${chosen.size}/2)`);
    fodders.forEach(f => {
        const row = rowFrom(ui.el('Panel_content'));
        mountItem(q(row, 'Panel_item'), cellOf(f.icon, f.quality, f.star));
        row.title = `${f.name} • đã tẩy ${f.washCount} lần${f.props.length ? ` • ${f.props.map(p => p.text).join(' • ')}` : ''}`;
        const box = q(row, 'CheckBox_1');
        setChecked(box, chosen.has(f.id));
        tapOn(row, () => {
            if (chosen.has(f.id)) chosen.delete(f.id);
            else if (chosen.size < 2) chosen.add(f.id);
            setChecked(box, chosen.has(f.id));
            count();
        });
        list.appendChild(row);
    });
    count();
    ui.click('Button_sure', () => { ui.close(); onPick(fodders.filter(f => chosen.has(f.id))); });
}

// =====================================================================
// UITreasureChange + UITreasureChoose — đổi sang món Hoàn Mỹ khác cùng sao
// =====================================================================
export async function openTreasureChange(relicId, onDone) {
    const [d, targets] = await Promise.all([GameApi.getOriginalRelic(relicId), GameApi.getOriginalRelicExchangeTargets(relicId)]);
    const ui = await openHvbvScreen('UITreasureChange');
    ui.img('Image_title', uiTex('icon_uititle_title_159.png'));
    mountItem(ui.el('Panel_item'), cellOfDetail(d));
    ['Image_use', 'Image_use_0', 'Image_use_1', 'Text_tips'].forEach(n => ui.hide(n));
    let target = null;
    const choose = () => openTreasureChoose(d, targets.filter(t => !t.current), (t) => {
        target = t;
        ui.hide('Button_add');
        ui.show('Text_tips');
        mountItem(ui.el('Panel_item_1'), cellOf(t.icon, t.quality, t.star));
        fillCost(ui, 'Image_use', 'Image_item', 'Text_num', { itemId: 8002, name: 'Kim Cương', icon: 8002, need: t.gemCost, owned: d.gems });
    });
    ui.click('Button_add', choose);
    ui.click('Text_tips', choose);
    ui.click('Panel_item_1', choose);
    ui.click('Button_change', () => ui.close());
    ui.click('Button_save', () => {
        if (!target) { showToast('Hãy chọn mục tiêu chuyển hóa', true); return; }
        act(async () => {
            const res = await GameApi.exchangeOriginalRelic(relicId, target.configId);
            ui.close();
            if (onDone) await onDone();
            rewardRelic(res.relic, d.quality, 'ĐỔI BẢO KHÍ');
        }, 'Không đổi được Bảo Khí');
    });
    return ui;
}

async function openTreasureChoose(d, targets, onPick) {
    const ui = await openHvbvScreen('UITreasureChoose');
    ui.img('Image_title', uiTex('icon_uititle_title_150.png'));
    ['Panel_star_level', 'Panel_rune', 'Panel_skill'].forEach(n => ui.hide(n));
    const tabs = ui.el('ListView_star_level');
    css(tabs, { display: 'flex', flexDirection: 'row' });
    const list = ui.el('ListView_commodity');
    // Bảo Khí đang mặc chỉ đổi được trong cùng ô
    const positions = [1, 2, 3, 4].filter(p => !d.equipped || POSITIONS[p - 1] === d.relic.originalSlotName);
    let pos = positions[0];
    const attr = (host, label, value) => {
        const a = rowFrom(ui.el('Panel_skill'));
        css(q(a, 'Text_data_head'), { color: '#4a280a', justifyContent: 'flex-start' }).textContent = label;
        css(q(a, 'Text_data'), { color: '#8a3b00', justifyContent: 'flex-start' }).textContent = value;
        host.innerHTML = '';
        host.appendChild(a);
    };
    const draw = () => {
        tabs.innerHTML = '';
        positions.forEach(p => {
            const t = rowFrom(ui.el('Panel_star_level'));
            const b = q(t, 'Button_week');
            css(b, { filter: p === pos ? 'brightness(1.25) saturate(1.3)' : 'brightness(.8)' });
            q(t, 'Text_week').textContent = POSITIONS[p - 1];
            tapOn(b, () => { pos = p; draw(); });
            tabs.appendChild(t);
        });
        list.innerHTML = '';
        targets.filter(t => t.position === pos).sort((a, b) => b.setType - a.setType).forEach(t => {
            const row = rowFrom(ui.el('Panel_rune'));
            mountItem(q(row, 'Panel_treasure_item'), cellOf(t.icon, t.quality, t.star));
            const nameBox = q(row, 'Text_name');
            nameBox.parentElement.classList.remove('hvu-hide');
            q(row, 'Text_qualityS').textContent = '';
            css(nameBox, { left: '6px', justifyContent: 'flex-start', whiteSpace: 'nowrap', color: GRADE_COLOR[3] }).textContent = `[Hoàn Mỹ] ${t.name}`;
            nameBox.classList.remove('hvu-hide');
            q(row, 'Text_project').classList.add('hvu-hide');
            const [value, ...rest] = t.baseStatText.split(' ');
            attr(q(row, 'ListView_base'), rest.join(' '), value);
            attr(q(row, 'ListView_random'), '???', '');
            row.title = t.suitText;
            tapOn(q(row, 'Button_choose'), () => { ui.close(); onPick(t); });
            list.appendChild(row);
        });
        list.scrollTop = 0;
    };
    draw();
}

// =====================================================================
// UITreasureSell — bán, hoàn trả 100% nguyên liệu tẩy luyện
// =====================================================================
async function openTreasureSell(d, onDone) {
    const ui = await openHvbvScreen('UITreasureSell');
    ui.img('Image_title', `${ICON}UITitle/title_134.png`);
    css(ui.text('Text_title', `#C(#2B2B34)Bán Bảo Khí #C(#1A954A)[${d.relic.gradeName}] ${d.relic.originalName}#C(#2B2B34), có thể nhận tài nguyên sau (đã bao gồm hoàn trả 100% tài nguyên tẩy luyện), xác nhận bán?`),
        { display: 'block', whiteSpace: 'normal', fontSize: '19px', lineHeight: '1.22', paddingTop: '16px' });
    ui.hide('Panel_item');
    const list = ui.el('ListView_reward');
    css(list, { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '12px', alignContent: 'flex-start' });
    list.innerHTML = '';
    d.sellReward.forEach(r => {
        const c = itemCell({ icon: `${ICON}Item/item_${r.icon}.png`, quality: r.quality, count: fmtCompact(r.need), size: 96 });
        css(c, { position: 'relative', flex: '0 0 auto' });
        c.title = `${r.name} ×${r.need}`;
        list.appendChild(c);
    });
    ui.click('Button_back', () => ui.close());
    ui.click('Button_sure', () => act(async () => {
        const res = await GameApi.sellOriginalRelic(d.relic.id);
        ui.close();
        if (onDone) await onDone();
        showRewardPopup(null, {
            title: 'BÁN BẢO KHÍ',
            items: res.rewards.map(r => ({ itemId: r.itemId, name: r.name, quality: r.quality, icon: `${ICON}Item/item_${r.icon}.png`, count: r.need })),
        });
    }, 'Không bán được Bảo Khí'));
}
