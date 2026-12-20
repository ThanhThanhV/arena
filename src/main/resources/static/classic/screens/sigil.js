// Module app/hvbv-sigil-ui.js — Giao diện Ấn Ký theo bản gốc HVBV (dùng gói UI cục bộ).
// Danh sách Ấn Ký (UIMyHeroRune), Chọn Ấn Ký (UIEquipRuneSelect), Hợp Thành (UIEquip › Panel_runes), Đúc Lại (UIRuneRecast).
// Cơ chế giữ nguyên game mình (Hợp Thành 3→1 chắc chắn thành công).

import { GameApi } from '../core/api.js';
import { showRewardPopup } from '../core/confirm.js';
import { renderItemIcon, renderSigilIcon, renderTalentIcon } from '../engine/icons.js';
import { hasHvbvUi, itemCell, mountItem, openHvbvScreen, qualityFrame, uiTex, wrapUi } from '../engine/csb-ui.js';
import { escapeHtml, findHero, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';

export { hasHvbvUi };

const ROMAN = ['', 'I', 'II', 'III', 'IV'];
const SIGIL_QUALITY = { GREEN: 1, BLUE: 2, PURPLE: 3, RED: 5, GOLD: 6 };
const RUNE_ICON_ID = { GREEN: 1401102, BLUE: 1401103, PURPLE: 1401104, RED: 1401105, GOLD: 1401106 };
const TALENT_QUALITY = [0, 1, 3, 4, 5];
// nhãn chỉ số Ấn Ký → icon thuộc tính gốc (TAB_Attribute.Icon)
const ATTR_ICON = { 'HP': 2, 'Công': 3, 'Thủ': 4, 'Tốc Độ': 5, 'Bạo kích': 102, 'ST Bạo': 106, 'Miễn Thương': 110, 'CX Hiệu ứng': 108, 'Kháng H.Ứng': 109 };

export function runeIconUrl(sg) {
    const itemId = Number(sg?.originalItemId || RUNE_ICON_ID[sg?.grade] || 1401102);
    return `/classic-game/res/icon/Item/item_${itemId}.png`;
}

function fmtStatVal(v) {
    const s = String(v ?? '').trim();
    if (!s) return '';
    return (s.startsWith('+') || s.startsWith('-')) ? s : `+${s}`;
}

const SIGIL_CRAFT_TYPES = [
    { type: 'LIFE', name: 'Ấn Sinh Mệnh', desc: 'HP% + HP cố định' },
    { type: 'ATTACK', name: 'Ấn Công Kích', desc: 'Công% + Công cố định' },
    { type: 'SPEED', name: 'Ấn Tốc Độ', desc: 'Tốc Độ + HP%' },
    { type: 'CRIT', name: 'Ấn Bạo Kích', desc: 'Bạo kích + ST Bạo' },
    { type: 'GUARD', name: 'Ấn Thủ Hộ', desc: 'Thủ% + Miễn Thương' },
    { type: 'CONTROL', name: 'Ấn Khống Chế', desc: 'CX Hiệu ứng + Kháng H.Ứng' },
];

export async function openHvbvSigilCraft(onDone) {
    const ui = await openHvbvScreen('UIRule', { touchClose: true });
    ui.hide('Panel_title');
    ui.hide('Panel_explain');
    const list = ui.el('ListView_explain');
    if (!list) return ui;
    let grade = 'PURPLE';
    const grades = [
        { code: 'GREEN', label: 'Lục (3K Vàng • 30 TH)', color: '#16a34a' },
        { code: 'BLUE', label: 'Lam (8K Vàng • 80 TH)', color: '#2563eb' },
        { code: 'PURPLE', label: 'Tím (20K Vàng • 200 TH)', color: '#7c3aed' },
    ];

    const render = () => {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px 16px';
        list.style.overflowY = 'auto';

        const hdr = document.createElement('div');
        hdr.style.cssText = 'text-align:center;padding:8px 12px;border-radius:10px;background:linear-gradient(90deg,#e9d3a8,#f5e6c8,#e9d3a8);color:#5a2804;font:900 22px HVBV-UTM,sans-serif;flex:0 0 auto';
        hdr.textContent = 'Đúc Ấn Ký';
        list.appendChild(hdr);

        const gradeBar = document.createElement('div');
        gradeBar.style.cssText = 'display:flex;gap:8px;justify-content:center;flex-wrap:wrap;pointer-events:auto';
        grades.forEach(g => {
            const b = document.createElement('button');
            b.type = 'button';
            const act = grade === g.code;
            b.style.cssText = `padding:8px 12px;border-radius:8px;border:2px solid ${act ? '#ffe873' : '#bfa88a'};`
                + `background:${act ? g.color : '#efe3ce'};color:${act ? '#fff' : '#4a3117'};font:700 15px system-ui;cursor:pointer`;
            b.textContent = g.label;
            b.onclick = () => { grade = g.code; render(); };
            gradeBar.appendChild(b);
        });
        list.appendChild(gradeBar);

        SIGIL_CRAFT_TYPES.forEach(t => {
            const row = document.createElement('div');
            row.style.cssText = 'display:flex;align-items:center;gap:12px;padding:10px 14px;border-radius:10px;'
                + 'background:#f7efe0;border:2px solid #cfb898;pointer-events:auto';
            const slot = document.createElement('div');
            slot.style.cssText = 'position:relative;width:78px;height:78px;flex:0 0 78px';
            mountItem(slot, itemCell({ icon: runeIconUrl({ grade }), quality: sigilQuality(grade), size: 78 }));
            const info = document.createElement('div');
            info.style.cssText = 'flex:1;min-width:0';
            info.innerHTML = `<div style="font:800 19px system-ui;color:#5a2804">${t.name}</div>`
                + `<div style="font:600 15px system-ui;color:#6b553f;margin-top:2px">${t.desc} + 1–2 Kỹ năng Thiên Phú ngẫu nhiên</div>`;
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.style.cssText = 'padding:8px 16px;border-radius:8px;border:none;background:#d97706;color:#fff;font:700 16px system-ui;cursor:pointer';
            btn.textContent = 'Đúc';
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.craftSigil(t.type, grade);
                    await refreshState({ force: true });
                    showToast(res?.message || `Đúc thành công ${t.name}!`);
                    if (typeof onDone === 'function') await onDone();
                    await showRewardPopup(res, { title: 'ĐÚC ẤN KÝ THÀNH CÔNG', subtitle: t.name });
                } catch (e) {
                    showToast(e.message || 'Không thể đúc Ấn Ký.', true);
                }
            });
            row.append(slot, info, btn);
            list.appendChild(row);
        });
    };
    render();
    return ui;
}

export function sigilQuality(grade) {
    return SIGIL_QUALITY[grade] ?? 0;
}

function attrIcon(label) {
    const id = ATTR_ICON[label];
    return id ? uiTex(`icon_uiattribute_attribute_${id}.png`) : null;
}

function srcOf(html) {
    const m = /src="([^"]+)"/.exec(html || '');
    return m ? m[1] : null;
}

function sigilCell(sg, extra = {}) {
    return itemCell({
        icon: runeIconUrl(sg),
        quality: sigilQuality(sg.grade),
        lv: sg?.refineLevel > 0 ? `+${sg.refineLevel}` : '',
        ...extra,
    });
}

function sigilSkills(src) {
    const out = [];
    if (src.skill1Code) out.push({ code: src.skill1Code, name: src.skill1Name, grade: src.skill1Grade, desc: src.skill1Desc });
    if (src.skill2Code) out.push({ code: src.skill2Code, name: src.skill2Name, grade: src.skill2Grade, desc: src.skill2Desc });
    return out;
}

// ------------------------------------------------------------------ ô Ấn Ký trên màn tướng
/** HTML ô Ấn Ký kiểu gốc (khung phẩm + icon). Giữ class/data-* cũ để hero-modal gắn sự kiện như trước. */
export function hvbvSigilSlotHtml(sl, unequippedCount) {
    const frame = (q) => `background:url('${qualityFrame(q)}') center/100% 100% no-repeat;border:0;box-shadow:none;`;
    if (!sl.unlocked) {
        return `
            <button type="button" class="hv-rune-tile locked modal-sigil-slot hvb-rune" data-sigilslot="${sl.slotIndex}" data-locked="1" data-reqstars="${sl.requiredStars}"
                style="${frame(0)}position:relative" title="${escapeHtml(sl.slotLabel)} — Mở khóa ở ${sl.requiredStars}★">
                <span style="position:absolute;inset:0;background:url('${uiTex('common_38.png')}') center/100% 100%;display:grid;place-items:center">
                    <i style="width:38%;height:38%;background:url('${uiTex('common_194.png')}') center/contain no-repeat"></i></span>
                <span style="position:absolute;left:0;right:0;bottom:-15px;font:11px 'HVBV-UTM',sans-serif;color:#fff;text-shadow:0 1px 2px #000;white-space:nowrap">${sl.requiredStars}★</span>
            </button>`;
    }
    if (sl.equipped && sl.sigil) {
        const sg = sl.sigil;
        return `
            <button type="button" class="hv-rune-tile equipped modal-sigil-slot hvb-rune" data-sigilslot="${sl.slotIndex}" data-sigilid="${sg.id}"
                style="${frame(sigilQuality(sg.grade))}position:relative" title="${escapeHtml(sg.typeName)} (${escapeHtml(sg.gradeName)}) • ${escapeHtml(sg.statSummary)}">
                <span style="position:absolute;inset:6%;display:grid;place-items:center">${renderSigilIcon(sg.sigilType, sg.grade, 40)}</span>
            </button>`;
    }
    return `
        <button type="button" class="hv-rune-tile empty modal-sigil-slot hvb-rune" data-sigilslot="${sl.slotIndex}"
            style="${frame(0)}position:relative" title="${escapeHtml(sl.slotLabel)} — Chạm để mặc Ấn Ký">
            <span style="position:absolute;inset:10%;background:url('${uiTex('common_5.png')}') center/100% 100% no-repeat"></span>
            ${unequippedCount > 0 ? '<span class="notif-dot"></span>' : ''}
        </button>`;
}

// ------------------------------------------------------------------ Danh sách Ấn Ký (UIMyHeroRune)
function fillRuneRow(row, sg) {
    mountItem(row.el('Panel_rune_item'), sigilCell(sg));
    // thuộc tính: ListView_att (2 cột) — nhân bản panel_att
    const attList = row.el('ListView_att');
    const tpl = row.el('panel_att');
    attList.innerHTML = '';
    (sg.statLines || []).forEach(st => {
        const a = tpl.cloneNode(true);
        a.classList.remove('hvu-hide');
        a.style.left = ''; a.style.bottom = '';
        const ic = a.querySelector('[data-n="Image_attribute"]');
        const url = attrIcon(st.label);
        if (ic && url) ic.style.backgroundImage = `url('${url}')`;
        const tx = a.querySelector('[data-n="Text_attribute"]');
        if (tx) tx.textContent = `${st.label}: ${st.value}`;
        attList.appendChild(a);
    });
    tpl.classList.add('hvu-hide');
    // kỹ năng: ListView_rune_skill — "【Tên II】"
    const skList = row.el('ListView_rune_skill');
    skList.innerHTML = '';
    sigilSkills(sg).forEach(sk => {
        const t = document.createElement('div');
        t.className = 'hvu hvu-text';
        t.style.cssText = 'position:relative;height:30px;font-size:22px;color:#ffe08a;text-shadow:-1px 0 #4a2a00,1px 0 #4a2a00,0 -1px #4a2a00,0 1px #4a2a00;align-items:center;margin-right:10px';
        t.textContent = `【${sk.name} ${ROMAN[sk.grade] || ''}】`;
        t.title = sk.desc || '';
        skList.appendChild(t);
    });
    skList.style.flexWrap = 'nowrap';
}

/** Ô Ấn Ký trên tướng: chọn Ấn Ký trong túi để mặc (ô đang mặc hiện ở đầu với nút Tháo). */
export async function openHvbvRuneList(hero, slotIndex, opts = {}) {
    const ui = await openHvbvScreen('UIMyHeroRune');
    ui.text('Text_describe', 'Mặc Ấn Ký giúp tướng nhận được kỹ năng bị động mà Ấn Ký mang theo');
    ui.text('Text_more', 'Lấy Thêm');
    ui.click('Button_more', () => { ui.close(); if (typeof opts.onGetMore === 'function') opts.onGetMore(); });

    const draw = () => {
        const h = findHero(hero.id) || hero;
        const slot = (h.sigils || []).find(s => s.slotIndex === slotIndex);
        const list = ui.el('ListView_rune');
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        if (slot && slot.equipped && slot.sigil) {
            const top = ui.clone('Panel_top_rune');
            fillRuneRow(top, slot.sigil);
            top.text('Text_choose', 'Tháo');
            top.root.querySelector('[data-n="Image_71"]').style.filter = 'hue-rotate(-20deg) saturate(1.4)';
            top.click('Button_choose', () => withActionLock(async () => {
                try {
                    await GameApi.unequipOriginalRune(h.id, slotIndex);
                    showToast(`Đã tháo [${slot.sigil.typeName}] trả về Túi Đồ!`);
                    await refreshState();
                    draw();
                } catch (e) { showToast(e.message, true); }
            }));
            top.click(top.el('Panel_rune_item'), () => { if (typeof opts.onOpenDetail === 'function') { opts.onOpenDetail(slot.sigil.id); } });
            list.appendChild(top.root);
        }
        const bag = (state.data?.sigils || []).filter(sg => !sg.equippedHeroId && !sg.equippedOriginalHeroInstanceId)
            .sort((a, b) => (b.gradeTier - a.gradeTier) || (a.id - b.id));
        bag.forEach(sg => {
            const row = ui.clone('Panel_rune');
            fillRuneRow(row, sg);
            row.text('Text_choose', 'Chọn');
            row.click('Button_choose', () => withActionLock(async () => {
                try {
                    await GameApi.equipOriginalRune(h.id, slotIndex, sg.id);
                    ui.close();
                    showToast(`Đã mặc [${sg.typeName} - ${sg.gradeName}] cho ${h.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            }));
            list.appendChild(row.root);
        });
        if (!bag.length && !(slot && slot.equipped)) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:616px;height:120px;justify-content:center;align-items:center;font-size:26px;color:#7a6a55';
            empty.textContent = 'Túi chưa có Ấn Ký — bấm "Lấy Thêm"';
            list.appendChild(empty);
        }
    };
    draw();
    return ui;
}

// ------------------------------------------------------------------ Chọn Ấn Ký (UIEquipRuneSelect) — chọn tối đa 3 cùng loại cùng phẩm
export async function openHvbvRuneSelect(preselectedIds, onConfirm) {
    const ui = await openHvbvScreen('UIEquipRuneSelect');
    const MAX = 3;
    ui.text('Text_get', 'Xác Nhận');
    ui.text('Text_no_list_des', 'Tạm thời không có Ấn Ký có thể hợp thành');
    const all = (state.data?.sigils || []).filter(sg => !sg.equippedHeroId && !sg.equippedOriginalHeroInstanceId && sg.grade !== 'GOLD')
        .sort((a, b) => (a.gradeTier - b.gradeTier) || String(a.sigilType).localeCompare(String(b.sigilType)) || (a.id - b.id));
    const selected = new Set((preselectedIds || []).filter(id => all.some(s => s.id === id)));
    ui.show('Image_no_list', all.length === 0);

    const draw = () => {
        ui.text('Text_47', `(Đã chọn: ${selected.size}/${MAX})`);
        const list = ui.el('ListView_goods');
        list.innerHTML = '';
        all.forEach(sg => {
            const cell = ui.clone('Panel_item_rune');
            mountItem(cell.el('Panel_item'), sigilCell(sg));
            const on = selected.has(sg.id);
            cell.show('CheckBox_rune', on);
            cell.el('Panel_item').style.zIndex = '1';
            cell.el('Image_select_rune_bg').style.zIndex = '2';
            cell.root.title = `${sg.typeName} (${sg.gradeName}) • ${sg.statSummary}`;
            cell.click(cell.root, () => {
                if (selected.has(sg.id)) { selected.delete(sg.id); draw(); return; }
                const first = all.find(s => selected.has(s.id));
                if (first && (first.sigilType !== sg.sigilType || first.grade !== sg.grade)) {
                    showToast('Chỉ chọn được Ấn Ký cùng loại, cùng phẩm chất!', true);
                    return;
                }
                if (selected.size >= MAX) { showToast(`Tối đa ${MAX} Ấn Ký!`, true); return; }
                selected.add(sg.id);
                draw();
            });
            list.appendChild(cell.root);
        });
    };
    ui.click('Button_get', () => {
        const ids = all.filter(s => selected.has(s.id)).map(s => s.id);
        ui.close();
        if (typeof onConfirm === 'function') onConfirm(ids);
    });
    draw();
    return ui;
}

// ------------------------------------------------------------------ Hợp Thành Ấn Ký (UIEquip › Panel_runes)
// Dùng 3 ô đối xứng của ngũ giác gốc: trái (2), trên (3), phải (4). Ô 1, 5 ẩn vì game mình hợp 3→1.
const COMPOSE_SLOTS = [3, 2, 4];

export async function openHvbvRuneCompose(initialSigilId = null, onDone = null) {
    if (!Array.isArray(state.data?.sigils)) {
        await refreshState({ force: true }).catch(() => {});
    }
    const screen = await openHvbvScreen('UIEquip', { touchClose: false });
    ['Panel_equip', 'Panel_treasure', 'Panel_two', 'Panel_three', 'Image_equip_bg_1'].forEach(n => screen.hide(n));
    screen.show('Panel_runes');
    screen.click('Button_back', () => screen.close());
    // UIEquip có phần tử trùng tên ở tab Trang bị (Button_compose, Text_compose...) → chỉ tìm trong Panel_runes
    const ui = Object.assign(wrapUi(screen.el('Panel_runes')), { close: screen.close });
    ['Panel_rune_1', 'Panel_rune_5', 'Image_3_4', 'Image_3_0', 'Text_auto', 'Button_rune_add', 'Button_rune_minus',
        'Image_rune_compos_bg', 'Text_rune_compos_num', 'Panel_melting_effect_cut', 'Button_melting', 'Button_go_rune',
        'Button_skill_show'].forEach(n => ui.hide(n));
    ui.text('Text_tips_show', 'Ấn Ký cùng loại cấp thấp có thể hợp thành Ấn Ký cấp cao');
    ui.text('Text_compose', 'Thêm Nhanh');
    ui.text('Text_oneclick', 'Hợp Thành');
    ui.text('Text_success_des', 'Tiêu hao');
    ui.click('Button_account', () => showToast('Đặt 3 Ấn Ký cùng loại, cùng phẩm chất → nhận 1 Ấn Ký phẩm cao hơn (giữ kỹ năng 1, có thể mở thêm kỹ năng 2). Tỉ lệ thành công 100%.'));

    let selIds = [];
    const bag = () => (state.data?.sigils || []).filter(sg => !sg.equippedHeroId && !sg.equippedOriginalHeroInstanceId);
    const autoFill = (targetId) => {
        const t = bag().find(s => Number(s.id) === Number(targetId));
        if (!t) return [];
        const same = bag().filter(s => Number(s.id) !== Number(t.id) && s.sigilType === t.sigilType && s.grade === t.grade).slice(0, 2);
        return [t.id, ...same.map(s => s.id)];
    };
    if (initialSigilId != null) selIds = autoFill(initialSigilId);

    const draw = () => {
        const p = state.data?.profile || { gold: 0 };
        const sigs = selIds.map(id => bag().find(s => Number(s.id) === Number(id))).filter(Boolean);
        selIds = sigs.map(s => s.id);
        COMPOSE_SLOTS.forEach((slotNo, i) => {
            const panel = ui.el(`Panel_rune_${slotNo}`);
            const holder = panel.querySelector('[data-n="Panel_rune_item"]');
            const add = panel.querySelector('[data-n="Button_add"]');
            const sg = sigs[i];
            holder.innerHTML = '';
            if (sg) {
                holder.appendChild(sigilCell(sg, { size: 96 }));
                add.classList.add('hvu-hide');
            } else {
                add.classList.remove('hvu-hide');
            }
            panel.style.cursor = 'pointer';
            panel.onclick = (ev) => { ev.stopPropagation(); openHvbvRuneSelect(selIds, (ids) => { selIds = ids; draw(); }); };
        });
        const high = ui.el('Panel_rune_high');
        high.innerHTML = '';
        const ready = sigs.length === 3 && sigs[0].nextGradeName;
        ui.show('Text_need_num', !ready);
        ui.show('Panel_success', Boolean(ready));
        if (!sigs.length) ui.text('Text_need_num', 'Cần 3 Ấn Ký giống nhau');
        else if (!sigs[0].nextGradeName) ui.text('Text_need_num', 'Ấn Ký đã đạt phẩm tối đa');
        else ui.text('Text_need_num', `Cần 3 Ấn Ký giống nhau (${sigs.length}/3)`);
        if (ready) {
            const t = sigs[0];
            const nextGrade = { GREEN: 'BLUE', BLUE: 'PURPLE', PURPLE: 'RED', RED: 'GOLD' }[t.grade];
            mountItem(high, itemCell({ icon: runeIconUrl({ grade: nextGrade }), quality: sigilQuality(nextGrade), size: 96 }));
            ui.text('Text_success', 'Tỉ lệ thành công 100%');
            const cost = ui.text('Text_success_cost_num', fmtCompact(t.synthesizeGoldCost));
            if (cost) cost.style.color = p.gold >= t.synthesizeGoldCost ? '' : '#ff3b3b';
            const ic = ui.el('Image_success_cost_num');
            const goldSrc = srcOf(renderItemIcon('GOLD_POUCH', 40));
            if (ic && goldSrc) ic.style.backgroundImage = `url('${goldSrc}')`;
        }
        ui.enable('Button_oneclick', Boolean(ready));
    };

    ui.click('Button_compose', () => {
        // Thêm nhanh: nhóm cùng loại + cùng phẩm đủ 3 cái, ưu tiên phẩm thấp
        const groups = new Map();
        bag().filter(s => s.nextGradeName).forEach(s => {
            const k = `${s.sigilType}|${s.grade}`;
            if (!groups.has(k)) groups.set(k, []);
            groups.get(k).push(s);
        });
        const ok = [...groups.values()].filter(g => g.length >= 3).sort((a, b) => a[0].gradeTier - b[0].gradeTier)[0];
        if (!ok) { showToast('Không có đủ 3 Ấn Ký cùng loại, cùng phẩm chất để hợp thành.', true); return; }
        selIds = ok.slice(0, 3).map(s => s.id);
        draw();
    });
    ui.click('Button_oneclick', () => {
        if (selIds.length < 3) { showToast('Cần 3 Ấn Ký cùng loại, cùng phẩm chất!', true); return; }
        withActionLock(async () => {
            try {
                const res = await GameApi.synthesizeSigil(selIds[0]);
                showToast(res.message);
                await refreshState({ force: true });
                selIds = res.sigil ? autoFill(res.sigil.id) : [];
                draw();
                if (typeof onDone === 'function') await onDone();
                await showRewardPopup(res, { title: 'HỢP THÀNH ẤN KÝ', subtitle: res.message || '' });
            } catch (e) { showToast(e.message, true); }
        });
    });
    draw();
    return screen;
}

// ------------------------------------------------------------------ Đúc Lại Ấn Ký (UIRuneRecast)
export async function openHvbvRuneRecast(sigilId, opts = {}) {
    const targetId = Number(sigilId);
    const findInState = () => (state.data?.sigils || []).find(s => Number(s.id) === targetId) || null;
    if (!findInState()) {
        await refreshState({ force: true }).catch(() => {});
    }
    let currentSigil = findInState() || opts.sigil || null;
    if (!currentSigil) {
        showToast('Không tìm thấy Ấn Ký để Đúc Lại.', true);
        return null;
    }

    const syncSigilIntoState = (updated) => {
        if (!updated) return;
        currentSigil = updated;
        if (state.data) {
            if (!Array.isArray(state.data.sigils)) state.data.sigils = [];
            const idx = state.data.sigils.findIndex(s => Number(s.id) === Number(updated.id));
            if (idx >= 0) state.data.sigils[idx] = updated;
            else state.data.sigils.push(updated);
        }
    };

    const ui = await openHvbvScreen('UIRuneRecast');
    let lucky = false;
    let lockBase = false;
    let lockSkill1 = false;
    let lockSkill2 = false;
    const LOCK_GEM_COST = 1000;

    ui.text('Text_before_word', 'Trước khi đúc');
    ui.text('Text_after_word', 'Sau khi đúc');
    ui.all('Text_title_base').forEach(e => { e.textContent = 'Thuộc tính cơ bản'; });
    ui.text('Text_title_skill', 'Kỹ năng Ấn Ký');
    ui.text('Text_title_skill_after', 'Kỹ năng Ấn Ký');
    ui.text('Text_save', 'Lưu');
    ui.text('Text_recast_start', 'Đúc Lại');
    ui.text('Text_luck_des', 'Đúc Lại May Mắn');
    ui.hide('Text_rare_go');
    ui.hide('Text_rare_up_go');
    ['Button_up', 'Button_recast', 'Panel_recast_cost_2'].forEach(n => ui.hide(n));
    ui.click('Button_tips', () => showToast('Đúc Lại đổi ngẫu nhiên loại, thuộc tính và kỹ năng. Có thể Khóa thuộc tính cơ bản hoặc kỹ năng mong muốn (1.000 KC/dòng khóa). Bấm Lưu để áp dụng.'));
    ui.click('Button_luck_des', () => showToast('Đúc Lại May Mắn: tốn ×2 Vàng & Mảnh Ấn Ký, tăng tỉ lệ kỹ năng cấp cao và +2 bảo hiểm mỗi lần.'));

    // Cache & ẩn 4 template ngoài khung (x=1010) để không rò text placeholder và không bị hỏng khi vẽ lại nhiều lần
    const tplBase = ui.el('Panel_base');
    const tplSkill = ui.el('Panel_skill');
    const tplRandBase = ui.el('Panel_random_base');
    const tplRandSkill = ui.el('Panel_random_skill');
    [tplBase, tplSkill, tplRandBase, tplRandSkill].forEach(el => {
        if (el) el.classList.add('hvu-hide');
    });
    const cloneTpl = (tpl) => {
        if (!tpl) return null;
        const c = tpl.cloneNode(true);
        c.classList.remove('hvu-hide');
        c.style.left = '';
        c.style.bottom = '';
        c.dataset.clone = '1';
        return wrapUi(c);
    };

    const recastBtn = ui.el('Button_recast_start');
    const saveBtn = ui.el('Button_save');
    const recastLeft = recastBtn ? recastBtn.style.left : '293.5px';
    const upLeft = ui.el('Button_up')?.style.left || '117px';
    if (saveBtn) {
        saveBtn.style.zIndex = '10';
        saveBtn.style.pointerEvents = 'auto';
    }
    if (recastBtn) {
        recastBtn.style.zIndex = '10';
        recastBtn.style.pointerEvents = 'auto';
    }

    // Thanh trạng thái Khóa thuộc tính (1.000 KC/dòng) nằm phía trên khu vực chi phí
    const lockSummaryBar = document.createElement('div');
    lockSummaryBar.className = 'hvu';
    lockSummaryBar.style.cssText = 'position:absolute;left:56px;right:56px;bottom:238px;height:32px;'
        + 'display:flex;align-items:center;justify-content:center;gap:8px;border-radius:9px;'
        + 'background:rgba(15,23,42,.86);border:1.5px solid rgba(251,191,36,.55);color:#fde68a;'
        + 'font:700 16px HVBV-UTM,sans-serif;z-index:12;pointer-events:none';
    ui.root.appendChild(lockSummaryBar);

    const makeLockBtn = (isLocked, onToggle, compact = false) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'hvu hv-click';
        b.style.cssText = `position:relative;padding:${compact ? '2px 7px' : '3px 9px'};border-radius:7px;`
            + `border:1.5px solid ${isLocked ? '#fbbf24' : '#94a3b8'};`
            + `background:${isLocked ? 'linear-gradient(180deg,#b45309,#78350f)' : 'rgba(30,41,59,.88)'};`
            + `color:${isLocked ? '#fef3c7' : '#e2e8f0'};font:700 ${compact ? '13px' : '14px'} HVBV-UTM,sans-serif;`
            + 'cursor:pointer;pointer-events:auto;white-space:nowrap;flex-shrink:0';
        b.textContent = isLocked ? '🔒 Đã khóa' : '🔓 Khóa (1K KC)';
        b.title = isLocked ? 'Bấm để bỏ khóa dòng này' : 'Khóa dòng này khi Đúc Lại (1.000 Kim Cương)';
        b.onclick = (ev) => {
            ev.stopPropagation();
            onToggle();
        };
        return b;
    };

    const tryToggleLock = (which, sg) => {
        const hasSkill2 = Boolean(sg?.skill2Code);
        const nextBase = which === 'base' ? !lockBase : lockBase;
        const nextS1 = which === 's1' ? !lockSkill1 : lockSkill1;
        const nextS2 = which === 's2' ? !lockSkill2 : (hasSkill2 ? lockSkill2 : false);
        if (nextBase && nextS1 && (!hasSkill2 || nextS2)) {
            showToast('Không thể khóa toàn bộ thuộc tính & kỹ năng — cần để ít nhất 1 dòng thay đổi!', true);
            return;
        }
        lockBase = nextBase;
        lockSkill1 = nextS1;
        lockSkill2 = nextS2;
        draw();
    };

    const fillBase = (listName, lines, allowLock = false, sg = null) => {
        const l = ui.el(listName);
        if (!l) return;
        l.innerHTML = '';
        l.style.flexDirection = 'column';
        l.style.flexWrap = 'nowrap';
        if (allowLock) {
            const lockWrap = document.createElement('div');
            lockWrap.style.cssText = 'display:flex;align-items:center;justify-content:space-between;padding:2px 6px 4px;gap:6px;width:100%;box-sizing:border-box';
            const lbl = document.createElement('span');
            lbl.style.cssText = `font:700 14px HVBV-UTM,sans-serif;color:${lockBase ? '#b45309' : '#6b4f2c'}`;
            lbl.textContent = lockBase ? 'Giữ nguyên thuộc tính' : 'Có thể khóa (1.000 KC)';
            lockWrap.append(lbl, makeLockBtn(lockBase, () => tryToggleLock('base', sg), true));
            l.appendChild(lockWrap);
        }
        (lines || []).forEach(st => {
            const row = cloneTpl(tplBase);
            if (!row) return;
            const url = attrIcon(st.label);
            if (url) row.img('Image_base_type', url);
            row.text('Text_base_type', `${st.label}: ${fmtStatVal(st.value)}`);
            if (allowLock && lockBase) {
                row.root.style.outline = '1.5px solid #f59e0b';
                row.root.style.borderRadius = '6px';
            }
            l.appendChild(row.root);
        });
    };
    const fillSkills = (listName, skills, allowLock = false, sg = null) => {
        const l = ui.el(listName);
        if (!l) return;
        l.innerHTML = '';
        l.style.flexDirection = 'column';
        l.style.flexWrap = 'nowrap';
        skills.forEach((sk, idx) => {
            const row = cloneTpl(tplSkill);
            if (!row) return;
            const isLocked = allowLock && (idx === 0 ? lockSkill1 : lockSkill2);
            row.img('Image_skill_icon_bg', qualityFrame(TALENT_QUALITY[sk.grade] || 0));
            const ic = srcOf(renderTalentIcon(sk.code, sk.grade, 68, 'skill'));
            if (ic) row.img('Image_skill_icon', ic);
            const nm = row.text('Text_skill_name', `${isLocked ? '🔒 ' : ''}${sk.name} ${ROMAN[sk.grade] || ''}`);
            if (nm) nm.style.color = ['#fff', '#4ade80', '#c084fc', '#fb923c', '#f87171'][sk.grade] || '#fff';
            const dl = row.el('ListView_text');
            const d = row.el('Text_skill_att_des');
            if (d && dl) {
                d.textContent = sk.desc || '';
                d.style.position = 'relative'; d.style.left = '0'; d.style.bottom = 'auto';
                d.style.height = 'auto'; d.style.width = '192px'; d.style.fontSize = '18px'; d.style.whiteSpace = 'normal';
                d.style.color = '#6b4f2c';
            }
            if (allowLock) {
                const lockBtn = makeLockBtn(isLocked, () => tryToggleLock(idx === 0 ? 's1' : 's2', sg), true);
                lockBtn.style.position = 'absolute';
                lockBtn.style.right = '6px';
                lockBtn.style.top = '6px';
                lockBtn.style.zIndex = '8';
                row.root.appendChild(lockBtn);
                if (isLocked) {
                    row.root.style.outline = '2px solid #f59e0b';
                    row.root.style.borderRadius = '8px';
                }
            }
            l.appendChild(row.root);
        });
    };

    const draw = () => {
        const sg = currentSigil || findInState();
        if (!sg) { ui.close(); return; }
        if (!sg.skill2Code) lockSkill2 = false;
        const p = state.data?.profile || { gold: 0, sigilShards: 0, gems: 0 };
        mountItem(ui.el('Panel_rune_item'), sigilCell(sg));
        ui.text('Text_rune_name', `${sg.typeName} (${sg.gradeName})${sg.refineLevel > 0 ? ` +${sg.refineLevel}` : ''}`);
        fillBase('ListView_rune_base_before', sg.statLines, true, sg);
        fillSkills('ListView_rune_skill_before', sigilSkills(sg), true, sg);

        const pend = sg.pendingReforge;
        if (pend) {
            fillBase('ListView_rune_base_after', pend.statLines, false);
            fillSkills('ListView_rune_skill_after', sigilSkills(pend), false);
        } else {
            const bl = ui.el('ListView_rune_base_after');
            if (bl) {
                bl.innerHTML = '';
                bl.style.flexDirection = 'column';
                bl.style.flexWrap = 'nowrap';
                if (lockBase) {
                    fillBase('ListView_rune_base_after', sg.statLines, false);
                } else {
                    (sg.statLines || []).forEach(() => {
                        const r = cloneTpl(tplRandBase);
                        if (!r) return;
                        r.text('Text_random_base_des', 'Thuộc tính ngẫu nhiên');
                        bl.appendChild(r.root);
                    });
                }
            }
            const sl = ui.el('ListView_rune_skill_after');
            if (sl) {
                sl.innerHTML = '';
                sl.style.flexDirection = 'column';
                sl.style.flexWrap = 'nowrap';
                sigilSkills(sg).forEach((sk, idx) => {
                    const isLocked = idx === 0 ? lockSkill1 : lockSkill2;
                    const r = cloneTpl(tplRandSkill);
                    if (!r) return;
                    r.text('Text_random_skill_des', isLocked ? `🔒 Giữ: ${sk.name} ${ROMAN[sk.grade] || ''}` : 'Kỹ năng ngẫu nhiên');
                    sl.appendChild(r.root);
                });
            }
        }

        // chi phí: Mảnh Ấn Ký + Vàng (×2 khi May Mắn) + 1.000 KC/dòng khóa
        const mult = lucky ? 2 : 1;
        const shardNeed = (sg.reforgeShardCost || 0) * mult;
        const goldNeed = (sg.reforgeGoldCost || 0) * mult;
        const lockCount = (lockBase ? 1 : 0) + (lockSkill1 ? 1 : 0) + (lockSkill2 ? 1 : 0);
        const lockGemNeed = lockCount * LOCK_GEM_COST;
        const gemsOwned = Number(p.gems || 0);
        const shardSrc = srcOf(renderItemIcon('SIGIL_SHARD', 60));
        const goldSrc = srcOf(renderItemIcon('GOLD_POUCH', 60));
        if (shardSrc) ui.img('Image_coin_icon_1', shardSrc);
        if (goldSrc) ui.img('Image_coin_icon_2', goldSrc);
        const t1 = ui.text('Text_coin_num_1', `${fmtCompact(p.sigilShards || 0)}/${fmtCompact(shardNeed)}`);
        const t2 = ui.text('Text_coin_num_2', `${fmtCompact(p.gold || 0)}/${fmtCompact(goldNeed)}`);
        if (t1) t1.style.color = (p.sigilShards || 0) >= shardNeed ? '' : '#ff3b3b';
        if (t2) t2.style.color = (p.gold || 0) >= goldNeed ? '' : '#ff3b3b';

        if (lockCount > 0) {
            const enoughGems = gemsOwned >= lockGemNeed;
            lockSummaryBar.style.display = 'flex';
            lockSummaryBar.style.borderColor = enoughGems ? '#fbbf24' : '#ef4444';
            lockSummaryBar.style.color = enoughGems ? '#fde68a' : '#fca5a5';
            lockSummaryBar.textContent = `🔒 Đang khóa ${lockCount} dòng · Phí khóa: ${lockGemNeed.toLocaleString('vi-VN')} KC (hiện có ${gemsOwned.toLocaleString('vi-VN')} KC)`;
        } else {
            lockSummaryBar.style.display = 'flex';
            lockSummaryBar.style.borderColor = 'rgba(148,163,184,.4)';
            lockSummaryBar.style.color = '#cbd5e1';
            lockSummaryBar.textContent = '🔓 Bấm nút Khóa ở cột "Trước khi đúc" để giữ thuộc tính/kỹ năng (1.000 KC/dòng)';
        }

        // bảo hiểm kỹ năng hiếm
        const pity = sg.reforgePity || 0;
        const pityMax = sg.reforgePityMax || 25;
        ui.bar('LoadingBar_luck', (100 * pity) / pityMax);
        ui.text('Text_luck_num', `${pity}/${pityMax}`);
        ui.show('Panel_rare', !lucky);
        ui.show('Panel_rare_up', lucky);
        ui.text('Text_rare_des', `Đúc lại thêm ${Math.max(0, pityMax - pity)} lần chắc chắn ra kỹ năng hiếm`);
        ui.text('Text_rare_up_des', `Kỹ năng mạnh & hiếm tăng — đúc thêm ${Math.max(0, pityMax - pity)} lần chắc chắn ra kỹ năng hiếm`);
        ui.check('CheckBox_luck', lucky);

        // nút: có kết quả chờ → Lưu + Đúc Lại (sang trái); chưa có → Đúc Lại ở giữa
        ui.show('Button_save', Boolean(pend));
        if (recastBtn) recastBtn.style.left = pend ? upLeft : recastLeft;
    };

    ui.click('CheckBox_luck', () => { lucky = !lucky; draw(); });
    ui.click(recastBtn, () => withActionLock(async () => {
        try {
            const lockCount = (lockBase ? 1 : 0) + (lockSkill1 ? 1 : 0) + (lockSkill2 ? 1 : 0);
            const res = await GameApi.reforgeSigil(targetId, lucky, { lockBase, lockSkill1, lockSkill2 });
            if (res?.sigil) {
                syncSigilIntoState(res.sigil);
                if (state.data?.profile) {
                    const mult = lucky ? 2 : 1;
                    state.data.profile.gold = Math.max(0, Number(state.data.profile.gold || 0) - Number(res.sigil.reforgeGoldCost || 0) * mult);
                    state.data.profile.sigilShards = Math.max(0, Number(state.data.profile.sigilShards || 0) - Number(res.sigil.reforgeShardCost || 0) * mult);
                    if (lockCount > 0) {
                        state.data.profile.gems = Math.max(0, Number(state.data.profile.gems || 0) - lockCount * LOCK_GEM_COST);
                    }
                }
                draw();
            }
            if (res && res.message) showToast(res.message);
            await refreshState({ force: true }).catch(() => {});
            const latest = findInState();
            if (latest) currentSigil = latest;
            draw();
            if (typeof opts.onChanged === 'function') await opts.onChanged();
        } catch (e) { showToast(e.message || 'Không thể Đúc Lại Ấn Ký.', true); }
    }));
    ui.click('Button_save', () => withActionLock(async () => {
        try {
            const res = await GameApi.saveSigilReforge(targetId);
            if (res?.sigil) {
                syncSigilIntoState(res.sigil);
                draw();
            }
            showToast(res?.message || 'Đã lưu kết quả Đúc Lại!');
            await refreshState({ force: true }).catch(() => {});
            const latest = findInState();
            if (latest) currentSigil = latest;
            draw();
            if (typeof opts.onChanged === 'function') await opts.onChanged();
        } catch (e) { showToast(e.message || 'Không thể lưu kết quả Đúc Lại.', true); }
    }));
    draw();
    return ui;
}
