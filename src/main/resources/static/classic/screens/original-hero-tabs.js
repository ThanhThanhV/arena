// Classic — Các tab phát triển canonical cho tướng gốc trên đúng bố cục CSB gốc của UIMyHero:
//  - Trang bị + Ấn Ký: Panel_equip_1..4, Panel_equip_sp_1..2, Button_equip_up, popup UIMyHeroEquip & UIMyHeroRune
//  - Thiên Phú: Panel_gift_1..3, Button_previewing, Button_skillshop, popup UIMyHeroGift (chỉ trang bị / tháo)
//  - Thức Tỉnh: Panel_star_up (Panel_star_now/next, Panel_expends / Panel_usehero_1..3, Panel_star_money, Button_star_lv_up) + chọn phôi HVBV
//  - Bảo Khí: Panel_treasure_1..4, Panel_tre_info, Button_tre_list, Button_tre_get, popup UIMyHeroEquip

import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, qualityFrame, uiTex, wrapUi } from '../engine/csb-ui.js';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon, renderTalentIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { sigilQuality } from './sigil.js';
import { talentQuality, talentSkillIconUrl } from './talent.js';
import {
    openNativeFodderPicker,
    openNativeStarUpResult,
    openNativeTalentCodex,
    openNativeTalentSkillUp,
    openNativeTreasureAdd,
    openNativeTreasureList,
    openNativeTreasureTips,
} from './original-hero-popups.js';

const ICON = '/classic-game/res/icon/';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const ITEM_TYPE_TO_SLOT = { 4001: 'WEAPON', 4002: 'ACCESSORY', 4003: 'ARMOR', 4004: 'BOOTS' };
const RELIC_SLOTS = ['CROWN', 'PENDANT', 'TOME', 'CHALICE'];
const RELIC_QUALITY = { COMMON: 1, RARE: 2, EPIC: 3, LEGENDARY: 5, PERFECT: 6 };
const ROMAN = ['', 'I', 'II', 'III', 'IV'];
const ATTR_LABEL = {
    2: 'HP', 3: 'Công', 4: 'Thủ', 5: 'Tốc', 6: 'HP', 7: 'Công', 8: 'Thủ', 9: 'Tốc',
    10: 'HP%', 11: 'Công%', 12: 'Thủ%', 13: 'Tốc%', 18: 'HP', 19: 'Công', 20: 'Thủ', 21: 'Tốc',
    102: 'Bạo kích', 103: 'Kháng bạo', 104: 'Né', 105: 'Chính xác', 106: 'ST Bạo', 107: 'Khống chế', 108: 'Kháng khống',
};

function qualityToGrade(q) {
    if (q >= 6) return 'GOLD';
    if (q >= 5) return 'RED';
    if (q >= 4) return 'PURPLE';
    if (q >= 3) return 'BLUE';
    return 'GREEN';
}

function origEquipCell(eq) {
    const slotType = ITEM_TYPE_TO_SLOT[eq.itemType] || 'WEAPON';
    const grade = qualityToGrade(eq.quality || 2);
    const q = Math.max(1, Math.min(6, Number(eq.quality || 2)));
    return itemCell({
        iconHtml: renderEquipIcon(slotType, 'VALOR', grade, 100),
        quality: q,
        lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
    });
}

function relicCell(r) {
    return itemCell({
        iconHtml: renderRelicIcon(r.slotType, r.setType, r.grade, 100),
        quality: RELIC_QUALITY[r.grade] || 1,
        lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
        count: '★'.repeat(Math.max(1, r.stars || 1)),
    });
}

function formatEqAttrs(eq) {
    const scale = 1 + Math.max(0, Number(eq.enhanceLevel || 0)) * 0.05;
    return (eq.attributes || []).map(a => {
        const id = Number(a.attributeId);
        const label = ATTR_LABEL[id] || `Thuộc tính #${id}`;
        const raw = Number(a.value || 0) * scale;
        const pct = (id >= 10 && id <= 17) || id >= 102;
        const txt = pct ? `${label}: +${(raw / 100).toFixed(1)}%` : `${label}: +${fmt(Math.round(raw))}`;
        const iconId = (id === 2 || id === 6 || id === 10 || id === 18) ? 2
            : (id === 3 || id === 7 || id === 11 || id === 19) ? 3
                : (id === 4 || id === 8 || id === 12 || id === 20) ? 4
                    : (id === 5 || id === 9 || id === 13 || id === 21) ? 5 : 102;
        return [txt, `icon_uiattribute_attribute_${iconId}.png`];
    });
}

function setStars(panel, n, prefix = 'Image_star_') {
    if (!panel) return;
    for (let i = 1; i <= 5; i++) {
        const s = panel.querySelector(`[data-n="${prefix}${i}"]`);
        if (s) s.classList.toggle('hvu-hide', i > Math.min(5, n));
    }
}

function starPanels(ui, normal, high, n) {
    const p = ui.el(normal);
    const ph = ui.el(high);
    const over = n > 5;
    if (p) { p.classList.toggle('hvu-hide', over); setStars(p, n); }
    if (ph) {
        ph.classList.toggle('hvu-hide', !over);
        const t = ph.querySelector('[data-n="Text_star_lv"]');
        if (t) t.textContent = String(n - 5);
    }
}

export function clearOriginalCanonicalTab(ui) {
    if (!ui?.root) return;
    ui.root.querySelectorAll('.oht-box').forEach(el => el.remove());
}

/**
 * Render 4 tab phát triển canonical trực tiếp lên giao diện CSB gốc của UIMyHero.
 */
export async function renderOriginalCanonicalTab({ ui, tab, instanceId, hero, progression, onHeroChanged, onHeroDeleted }) {
    clearOriginalCanonicalTab(ui);
    try {
        if (tab === 'equip') {
            await renderNativeEquipTab(ui, instanceId, hero, onHeroChanged);
        } else if (tab === 'gift') {
            await renderNativeGiftTab(ui, instanceId, hero, onHeroChanged);
        } else if (tab === 'treasure') {
            await renderNativeTreasureTab(ui, instanceId, hero, onHeroChanged);
        } else if (tab === 'star') {
            await renderNativeStarTab(ui, instanceId, hero, progression, onHeroChanged, onHeroDeleted);
        } else if (tab === 'next') {
            await renderNativeLiberationTab(ui, instanceId, hero, onHeroChanged);
        }
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu tab tướng gốc', true);
    }
}

// =====================================================================
// TAB 2: TRANG BỊ + ẤN KÝ (Panel_use_2 gốc)
// =====================================================================
async function renderNativeEquipTab(ui, instanceId, hero, onHeroChanged) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    const apply = () => {
        // 4 ô trang bị gốc: Panel_equip_1..4
        (data.equipmentSlots || []).slice(0, 4).forEach((slot, i) => {
            const p = ui.el(`Panel_equip_${i + 1}`);
            if (!p) return;
            const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
            ['Image_reson', 'Image_unlock', 'Panel_equ_star', 'Image_equ_icon'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
            const eq = slot.equipped;
            const holder = q('Panel_item');
            const add = q('Button_equ_add');
            if (eq) {
                mountItem(holder, origEquipCell(eq));
                if (holder) holder.style.transform = 'scale(.87)';
                if (add) add.style.opacity = '0';
            } else {
                if (holder) holder.innerHTML = '';
                if (add) {
                    add.style.opacity = '1';
                    add.style.filter = (slot.available || []).length > 0 ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
                }
            }
            const openSlot = (ev) => {
                ev.stopPropagation();
                openOriginalEquipPopup(instanceId, hero.id, slot, async () => {
                    data = await GameApi.getOriginalHeroLoadout(instanceId);
                    apply();
                    await refreshState();
                    if (onHeroChanged) await onHeroChanged();
                });
            };
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.onclick = openSlot;
            if (add) { add.classList.add('hv-click', 'hvu-clickable'); add.style.pointerEvents = 'auto'; add.onclick = openSlot; }
        });

        // 2 ô Ấn Ký gốc: Panel_equip_sp_1..2
        (data.runeSlots || []).slice(0, 2).forEach((sl, i) => {
            const p = ui.el(`Panel_equip_sp_${i + 1}`);
            if (!p) return;
            const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
            ['Image_reson', 'Image_unlock', 'Image_sp_icon', 'Text_sp_lv'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
            const mask = q('Image_sp_mask');
            if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
            const open = q('Text_sp_open');
            if (open) {
                open.textContent = sl.unlocked ? '' : (sl.requiredHeroStars > 5 ? `${sl.requiredHeroStars}★ mở` : `Lv.${sl.requiredHeroLevel}`);
                open.classList.toggle('hvu-hide', !!sl.unlocked);
            }
            const btn = q('Button_sp_add');
            let cellHost = p.querySelector('.hv-sp-cell');
            if (!cellHost) {
                cellHost = document.createElement('div');
                cellHost.className = 'hvu hv-sp-cell';
                cellHost.style.cssText = 'left:-7px;bottom:-7px;width:110px;height:110px;transform:scale(.87);pointer-events:none';
                p.insertBefore(cellHost, btn);
            }
            cellHost.innerHTML = '';
            if (sl.equipped) {
                const c = itemCell({ iconHtml: renderSigilIcon(sl.equipped.sigilType, sl.equipped.grade, 100), quality: sigilQuality(sl.equipped.grade) });
                c.style.left = '0px'; c.style.top = '0px';
                cellHost.appendChild(c);
                if (btn) btn.style.opacity = '0';
            } else if (btn) {
                btn.style.opacity = sl.unlocked ? '1' : '0';
            }
            const openRune = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) {
                    showToast(`Ấn Ký ô ${i + 1} mở ở Lv.${sl.requiredHeroLevel} & ${sl.requiredHeroStars}★`, true);
                    return;
                }
                openOriginalRunePopup(instanceId, sl, data.availableRunes || [], async () => {
                    data = await GameApi.getOriginalHeroLoadout(instanceId);
                    apply();
                    await refreshState();
                    if (onHeroChanged) await onHeroChanged();
                });
            };
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.onclick = openRune;
            if (btn) { btn.classList.add('hv-click', 'hvu-clickable'); btn.style.pointerEvents = 'auto'; btn.onclick = openRune; }
        });

        ui.show('Button_equip_up');
        ui.text('Text_equip_up', 'Mặc nhanh');
        ui.click('Button_equip_up', () => withActionLock(async () => {
            try {
                data = await GameApi.quickEquipOriginalEquipment(instanceId);
                apply();
                await refreshState();
                if (onHeroChanged) await onHeroChanged();
                showToast('Đã mặc nhanh trang bị tốt nhất!');
            } catch (err) { showToast(err.message || 'Không có trang bị phù hợp trong túi', true); }
        }));
    };

    apply();
}

/** Popup UIMyHeroEquip gốc cho 1 ô trang bị canonical (Mặc / Tháo / Cường hóa + Chế tạo TAB_Item). */
async function openOriginalEquipPopup(instanceId, originalHeroId, slotState, onDone) {
    const ui = await openHvbvScreen('UIMyHeroEquip');
    const tpl = ui.el('Panel_equip');
    const attrTpl = ui.el('Panel_attr');
    const run = (fn, keepOpen = false) => withActionLock(async () => {
        try {
            await fn();
            if (!keepOpen) ui.close();
            if (onDone) await onDone();
        } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
    });

    const fillRow = (row, it, worn, isCraft = false) => {
        const r = (n) => row.querySelector(`[data-n="${n}"]`);
        mountItem(r('Panel_equip_item'), origEquipCell(it));
        const name = r('Text_equip_name');
        if (name) {
            name.textContent = `${it.name}${it.enhanceLevel ? ' +' + it.enhanceLevel : ''}`;
            name.style.color = it.quality >= 5 ? '#9f1d1d' : it.quality >= 4 ? '#6b21a8' : '#7c4300';
            name.style.textShadow = 'none';
        }
        const sc = r('Text_score');
        if (sc) {
            sc.textContent = isCraft ? `Đúc: ${fmtCompact(Math.max(1000, Number(it.sellPrice || 250) * 4))} Vàng` : `Phẩm ${it.quality || 1} • ${it.star || 1}★`;
            sc.style.color = '#5c3310';
            sc.style.textShadow = 'none';
        }
        const al = r('ListView_attrs');
        if (al && attrTpl) {
            al.innerHTML = '';
            formatEqAttrs(it).forEach(([text, ic]) => {
                const a = attrTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_attribute"]');
                if (img) img.style.backgroundImage = `url('${uiTex(ic)}')`;
                const t = a.querySelector('[data-n="Text_attribute"]');
                if (t) { t.textContent = text; t.style.color = '#4a280a'; t.style.textShadow = 'none'; }
                al.appendChild(a);
            });
        }
        const on = r('Button_puton');
        const off = r('Button_putoff');
        const tOn = r('Text_puton'); if (tOn) tOn.textContent = isCraft ? 'Chế tạo' : 'Mặc';
        const tOff = r('Text_putoff'); if (tOff) tOff.textContent = 'Tháo';
        if (on) on.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        if (on) {
            on.onclick = (ev) => {
                ev.stopPropagation();
                if (isCraft) {
                    run(async () => {
                        const crafted = await GameApi.craftOriginalEquipment(it.configId);
                        await GameApi.equipOriginalEquipment(instanceId, slotState.slotIndex, crafted.id);
                        showToast(`Đã chế tạo & mặc ${crafted.name}!`);
                    });
                } else {
                    run(async () => {
                        await GameApi.equipOriginalEquipment(instanceId, slotState.slotIndex, it.id);
                        showToast(`Đã mặc ${it.name}!`);
                    });
                }
            };
        }
        if (off) {
            off.onclick = (ev) => {
                ev.stopPropagation();
                run(async () => {
                    await GameApi.unequipOriginalEquipment(instanceId, slotState.slotIndex);
                    showToast(`Đã tháo ${it.name}`);
                });
            };
        }
        // Trang bị đang mặc: thêm nút Cường hóa giống hệt nguyên bản
        if (worn && off && Number(it.enhanceLevel || 0) < 20) {
            off.style.transform = 'scale(.82)';
            off.style.bottom = '62px';
            const b = off.cloneNode(true);
            b.removeAttribute('data-n');
            b.style.backgroundImage = `url('${uiTex('common_16.png')}')`;
            b.style.bottom = '4px';
            const t = b.querySelector('.hvu-text'); if (t) t.textContent = 'Cường hoá';
            b.onclick = (ev) => {
                ev.stopPropagation();
                run(async () => {
                    const up = await GameApi.enhanceOriginalEquipment(it.id);
                    showToast(`Cường hóa ${up.name} lên +${up.enhanceLevel}!`);
                }, false);
            };
            off.parentElement.appendChild(b);
        }
    };

    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (slotState.equipped && tpl) {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '0px'; row.style.bottom = '0px';
            fillRow(row, slotState.equipped, true, false);
            nowBox.appendChild(row);
        }
    }

    const list = ui.el('ListView_equip');
    const cands = slotState.available || [];
    if (list && tpl) {
        list.innerHTML = '';
        if (slotState.equipped) list.style.height = '520px';
        cands.forEach(it => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.marginBottom = '8px';
            fillRow(row, it, false, false);
            list.appendChild(row);
        });
        // Luôn nạp thêm mẫu chế tạo TAB_Item (đúc & mặc luôn) nếu túi chưa có hoặc người chơi cần đồ mới
        try {
            const cat = await GameApi.getOriginalEquipmentCatalogForSlot(originalHeroId, slotState.slotIndex + 1);
            const craftItems = (cat.items || []).slice(0, 8);
            craftItems.forEach(it => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.marginBottom = '8px';
                fillRow(row, it, false, true);
                list.appendChild(row);
            });
            ui.show('Image_no_list', !cands.length && !craftItems.length);
        } catch {
            ui.show('Image_no_list', !cands.length);
        }
    }
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');
    ui.text('Text_no_list_des', 'Túi chưa có trang bị loại này');
    ui.hide('Text_title');
}

/** Popup UIMyHeroRune gốc — chỉ cho chọn / tháo Ấn Ký (không đúc lại / tẩy hợp ở màn này). */
async function openOriginalRunePopup(instanceId, slotState, availableRunes, onDone) {
    const ui = await openHvbvScreen('UIMyHeroRune');
    ui.text('Text_describe', 'Chọn Ấn Ký để trang bị hoặc tháo cho tướng gốc');
    ui.hide('Button_more');
    const topBox = ui.el('Panel_top_rune');
    const tpl = ui.el('Panel_rune');
    const list = ui.el('ListView_rune');

    const fillRune = (rowRoot, sg, isWorn) => {
        const row = wrapUi(rowRoot);
        mountItem(row.el('Panel_rune_item'), itemCell({ iconHtml: renderSigilIcon(sg.sigilType, sg.grade, 100), quality: sigilQuality(sg.grade) }));
        const attList = row.el('ListView_att');
        const attTpl = row.el('panel_att');
        if (attList && attTpl) {
            attList.innerHTML = '';
            const a = attTpl.cloneNode(true);
            a.classList.remove('hvu-hide');
            a.style.left = ''; a.style.bottom = '';
            const tx = a.querySelector('[data-n="Text_attribute"]');
            if (tx) tx.textContent = `${sg.typeName} (${sg.gradeName})`;
            attList.appendChild(a);
            attTpl.classList.add('hvu-hide');
        }
        const skList = row.el('ListView_rune_skill');
        if (skList) {
            skList.innerHTML = '';
            [sg.skill1Code ? `${sg.skill1Code} ${ROMAN[sg.skill1Grade] || ''}` : null,
                sg.skill2Code ? `${sg.skill2Code} ${ROMAN[sg.skill2Grade] || ''}` : null]
                .filter(Boolean).forEach(lbl => {
                    const t = document.createElement('div');
                    t.className = 'hvu hvu-text';
                    t.style.cssText = 'position:relative;height:30px;font-size:20px;color:#ffe08a;text-shadow:0 0 3px #000;margin-right:8px';
                    t.textContent = `【${lbl}】`;
                    skList.appendChild(t);
                });
        }
        const btn = row.el('Button_choose');
        const txt = row.el('Text_choose');
        if (txt) txt.textContent = isWorn ? 'Tháo' : 'Trang bị';
        if (btn) {
            btn.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        if (isWorn) {
                            await GameApi.unequipOriginalRune(instanceId, slotState.slotIndex);
                            showToast('Đã tháo Ấn Ký');
                        } else {
                            await GameApi.equipOriginalRune(instanceId, slotState.slotIndex, sg.id);
                            showToast(`Đã gắn Ấn Ký ${sg.typeName}`);
                        }
                        ui.close();
                        if (onDone) await onDone();
                    } catch (err) { showToast(err.message || 'Thao tác Ấn Ký thất bại', true); }
                });
            };
        }
    };

    if (topBox) {
        if (slotState.equipped) {
            topBox.classList.remove('hvu-hide');
            fillRune(topBox, slotState.equipped, true);
        } else {
            topBox.classList.add('hvu-hide');
        }
    }
    if (list && tpl) {
        list.innerHTML = '';
        availableRunes.forEach(sg => {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.style.marginBottom = '8px';
            fillRune(c, sg, false);
            list.appendChild(c);
        });
        if (!availableRunes.length && !slotState.equipped) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:100%;height:120px;justify-content:center;font-size:22px;color:#c9bfa4';
            empty.textContent = 'Chưa có Ấn Ký rảnh trong túi';
            list.appendChild(empty);
        }
        tpl.classList.add('hvu-hide');
    }
}

// =====================================================================
// TAB 3: THIÊN PHÚ (Panel_use_3 gốc)
// =====================================================================
async function renderNativeGiftTab(ui, instanceId, _hero, onHeroChanged) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    const apply = () => {
        (data.talentSlots || []).slice(0, 3).forEach((sl, i) => {
            const p = ui.el(`Panel_gift_${i + 1}`);
            if (!p) return;
            const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
            ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
            const mask = q('Image_gift_mask'); if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
            const icon = q('Image_gift_icon');
            const bg = q('Image_gift_bg');
            const lv = q('Text_gift_lv');
            const name = q('Text_gift_name_des');
            const add = q('Button_gift_add');
            const equipped = sl.equippedItemId != null;
            if (equipped) {
                setBg(icon, talentSkillIconUrl(sl.talentCode, sl.grade));
                if (icon) icon.classList.remove('hvu-hide');
                setBg(bg, qualityFrame(talentQuality(sl.grade)));
                if (lv) { lv.textContent = String(sl.grade); lv.classList.remove('hvu-hide'); }
                if (name) name.textContent = sl.talentName || sl.talentCode;
                if (add) add.style.opacity = '0';
            } else {
                if (icon) icon.classList.add('hvu-hide');
                setBg(bg, qualityFrame(0));
                if (lv) lv.classList.add('hvu-hide');
                if (name) name.textContent = sl.unlocked ? 'Lĩnh hội' : `${sl.requiredStars}★ mở`;
                if (add) add.style.opacity = sl.unlocked ? '1' : '0';
            }
            const tap = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) { showToast(`Thiên Phú ô ${i + 1} mở ở ${sl.requiredStars}★`, true); return; }
                const reload = async () => {
                    data = await GameApi.getOriginalHeroLoadout(instanceId);
                    apply();
                    await refreshState();
                    if (onHeroChanged) await onHeroChanged();
                };
                if (equipped) openNativeTalentSkillUp(instanceId, sl, reload);
                else openOriginalTalentPopup(instanceId, sl, data.availableTalents || [], reload);
            };
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.onclick = tap;
            if (add) { add.classList.add('hv-click', 'hvu-clickable'); add.style.pointerEvents = 'auto'; add.onclick = tap; }
        });

        ui.show('Button_previewing');
        ui.show('Button_skillshop');
        ui.text('Text_previewing', 'Đồ giám');
        ui.text('Text_skillshop', 'Tiệm kỹ năng');
        ui.click('Button_previewing', () => openNativeTalentCodex());
        ui.click('Button_skillshop', async () => {
            const { openHvbvSkillShop } = await import('./bag.js');
            openHvbvSkillShop(async () => {
                await refreshState();
                data = await GameApi.getOriginalHeroLoadout(instanceId);
                apply();
            });
        });
    };

    apply();
}

/** Popup UIMyHeroGift gốc — chỉ cho trang bị hoặc tháo Thiên Phú (không ghép/đổi ở màn này). */
async function openOriginalTalentPopup(instanceId, slotState, availableTalents, onDone) {
    const ui = await openHvbvScreen('UIMyHeroGift');
    const list = ui.el('ListView_1');
    const tpl = ui.el('Panel_shards');
    ui.hide('Panel_skill');
    ui.hide('ListView_item');
    ui.hide('Text_cost');

    let selectedId = (!slotState.equippedItemId && availableTalents.length) ? availableTalents[0].id : null;
    const isEquipped = slotState.equippedItemId != null;

    const refreshBtn = () => {
        const picked = availableTalents.find(t => t.id === selectedId);
        const icBg = ui.el('Image_skill_bg');
        const icImg = ui.el('Image_skill');
        if (picked) {
            setBg(icBg, qualityFrame(talentQuality(picked.grade)));
            setBg(icImg, talentSkillIconUrl(picked.talentCode, picked.grade));
            ui.text('Text_skill_name_select', `${picked.talentName} ${ROMAN[picked.grade] || ''}`);
            ui.text('Text_describe', `Trang bị Thiên Phú ${picked.talentName} (Bậc ${picked.grade}) vào Ô ${slotState.slotIndex + 1}`);
            ui.text('Text_learn', 'Trang bị');
            ui.enable('Button_learn', true);
        } else if (isEquipped) {
            setBg(icBg, qualityFrame(talentQuality(slotState.grade)));
            setBg(icImg, talentSkillIconUrl(slotState.talentCode, slotState.grade));
            ui.text('Text_skill_name_select', `${slotState.talentName} ${ROMAN[slotState.grade] || ''}`);
            ui.text('Text_describe', 'Đang trang bị ở ô này — bấm Tháo để đưa về túi, hoặc chọn chip khác bên trên để thay');
            ui.text('Text_learn', 'Tháo');
            ui.enable('Button_learn', true);
        } else {
            setBg(icBg, qualityFrame(0));
            setBg(icImg, '');
            ui.text('Text_skill_name_select', 'Chọn Thiên Phú');
            ui.text('Text_describe', availableTalents.length ? 'Chọn một chip Thiên Phú bên trên rồi bấm Trang bị' : 'Chưa có chip Thiên Phú rảnh trong túi (mở Tiệm kỹ năng để mua)');
            ui.text('Text_learn', 'Trang bị');
            ui.enable('Button_learn', false);
        }
        const descEl = ui.el('Text_describe');
        if (descEl) { descEl.style.color = '#4a280a'; descEl.style.textShadow = 'none'; }
        const nameEl = ui.el('Text_skill_name_select');
        if (nameEl) { nameEl.style.color = '#7c2d12'; nameEl.style.textShadow = 'none'; }
    };

    if (list && tpl) {
        list.innerHTML = '';
        list.style.gap = '10px';
        list.style.padding = '8px';
        availableTalents.forEach(t => {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.classList.add('hv-click', 'hvu-clickable');
            c.style.cursor = 'pointer';
            c.style.pointerEvents = 'auto';
            const holder = c.querySelector('[data-n="Panel_item"]');
            mountItem(holder, itemCell({ iconHtml: renderTalentIcon(t.talentCode, t.grade, 100), quality: talentQuality(t.grade) }));
            const nm = c.querySelector('[data-n="Text_item_name"]');
            if (nm) { nm.textContent = `${t.talentName} ${ROMAN[t.grade] || ''}`; nm.style.color = '#4a280a'; nm.style.textShadow = 'none'; nm.style.fontSize = '16px'; }
            if (t.id === selectedId) c.style.outline = '3px solid #ffe873';
            c.onclick = (ev) => {
                ev.stopPropagation();
                selectedId = t.id;
                list.querySelectorAll('[data-tal-row]').forEach(x => { x.style.outline = ''; });
                c.style.outline = '3px solid #ffe873';
                refreshBtn();
            };
            c.dataset.talRow = '1';
            list.appendChild(c);
        });
        tpl.classList.add('hvu-hide');
    }

    ui.click('Button_learn', () => withActionLock(async () => {
        try {
            if (selectedId != null) {
                await GameApi.equipOriginalTalent(instanceId, slotState.slotIndex, selectedId);
                showToast('Đã trang bị Thiên Phú!');
            } else if (isEquipped) {
                await GameApi.unequipOriginalTalent(instanceId, slotState.slotIndex);
                showToast('Đã tháo Thiên Phú!');
            }
            ui.close();
            if (onDone) await onDone();
        } catch (err) { showToast(err.message || 'Không cập nhật được Thiên Phú', true); }
    }));

    refreshBtn();
}

// =====================================================================
// TAB 4: THỨC TỈNH (Panel_use_4 gốc + Chọn tiêu hao HVBV)
// =====================================================================
async function renderNativeStarTab(ui, instanceId, hero, progression, onHeroChanged, _onHeroDeleted) {
    let preview = await GameApi.getOriginalAwakenPreview(instanceId);
    // pickedByReq[reqIdx] = Set of instanceId
    let pickedByReq = [];

    const resetPicks = () => {
        pickedByReq = (preview.requirements || []).map(() => new Set());
    };
    resetPicks();

    const matchesReq = (req, cand) => {
        if (cand.stars !== req.requiredStars) return false;
        if (req.matchKind === 'SELF') return Number(cand.originalHeroId) === Number(preview.originalHeroId);
        if (req.matchKind === 'SPECIFIC_HERO') return Number(cand.originalHeroId) === Number(req.targetValue) || Number(cand.heroGroupId) === Number(req.targetValue);
        if (req.matchKind === 'SAME_RACE') return Number(cand.race) === Number(req.targetValue);
        return true; // ANY_RACE
    };

    const allPickedIds = () => {
        const ids = [];
        pickedByReq.forEach(s => s.forEach(id => ids.push(id)));
        return ids;
    };

    const apply = () => {
        const p = state.data?.profile || {};
        ui.text('Text_star_power', fmt(progression?.computedStats?.combatPower || 0));
        ['Text_star_go', 'Panel_star_skill', 'Button_star_lv_cost', 'Button_goto_star'].forEach(n => ui.hide(n));

        if (!preview.canAwakenFurther) {
            ui.hide('Button_star_lv_up');
            ui.hide('Panel_star_money');
            ui.show('Image_level_over');
            ui.text('Text_level_over', 'Đã Thức Tỉnh tối đa');
            starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', preview.currentStars);
            ['Panel_star_next', 'Panel_star_next_high', 'Image_arrow', 'Panel_expends', 'Panel_expends_high'].forEach(n => ui.hide(n));
            return;
        }

        const reqs = preview.requirements || [];
        const useHighExpends = reqs.length > 3;
        ui.show('Image_arrow');
        ui.show('Panel_expends', !useHighExpends);
        ui.show('Panel_expends_high', useHighExpends);
        ui.show('Button_star_lv_up');
        ui.show('Panel_star_money');
        ui.hide('Image_level_over');
        starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', preview.currentStars);
        starPanels(ui, 'Panel_star_next', 'Panel_star_next_high', preview.nextStars);

        ui.text('Text_level_des', 'Cấp tối đa:');
        ui.text('Text_level_now', String(progression?.starModel?.maxLevel || progression?.maxLevel || 100));
        ui.text('Text_level_next', String(preview.nextMaxLevel));
        ui.text('Text_skill_des', 'Bậc tối đa:');
        ui.text('Text_skilllv_now', String(progression?.currentBreakthrough ?? 0));
        ui.text('Text_skilllv_next', String(preview.nextMaxBreakthrough));
        ui.text('Text_skill_att', `Mở khóa chỉ số & bậc đột phá ${preview.nextStars}★`);
        ui.text('Text_star_res', 'Phôi bị tiêu hao được hoàn trả 100% Vàng, EXP, Đá Tiến Bậc; trang bị tự tháo về túi.');
        ui.text('Text_expends_des', 'Tiêu hao');

        const hostExpendsName = useHighExpends ? 'Panel_expends_high' : 'Panel_expends';
        const maxSlots = useHighExpends ? 4 : 3;
        for (let k = 1; k <= maxSlots; k++) {
            const box = [...ui.all(`Panel_usehero_${k}`)].find(e => e.closest(`[data-n="${hostExpendsName}"]`));
            if (!box) continue;
            const req = reqs[k - 1];
            box.classList.toggle('hvu-hide', !req);
            if (!req) continue;
            const picked = pickedByReq[k - 1] || new Set();
            const q = (n) => box.querySelector(`[data-n="${n}"]`);
            const iconUrl = req.matchKind === 'SELF'
                ? headUrl(hero.modelId)
                : req.matchKind === 'SAME_RACE'
                    ? uiTex(RACE_ICONS[req.targetValue] || 'common_33.png')
                    : uiTex('common_32.png');
            setBg(q('Image_expends_icon'), iconUrl);
            setBg(q('Image_expends_bg'), qualityFrame(req.requiredStars >= 6 ? 5 : 4));
            const sp = q('Image_expends_special_lv'); if (sp) sp.classList.add('hvu-hide');
            const num = q('Text_expends_num');
            if (num) {
                num.textContent = `${picked.size}/${req.count}`;
                num.style.color = picked.size >= req.count ? '#7dff6a' : '#ff6a5a';
            }
            const nm = q('Text_usehero_name');
            if (nm) {
                const shortLbl = req.matchKind === 'SELF' ? `Bản thể ${req.requiredStars}★`
                    : req.matchKind === 'SAME_RACE' ? `Cùng hệ ${req.requiredStars}★`
                        : req.matchKind === 'ANY_RACE' ? `Bất kỳ ${req.requiredStars}★`
                            : (req.label || '').slice(0, 12);
                nm.textContent = shortLbl;
                nm.style.fontSize = '15px';
                nm.style.width = '82px';
                nm.style.left = '8px';
                nm.style.justifyContent = 'center';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
            }
            const st = q('Panel_expends_star');
            if (st) { st.classList.toggle('hvu-hide', req.requiredStars > 5); setStars(st, req.requiredStars); }
            const sh = q('Panel_expends_star_high');
            if (sh) {
                sh.classList.toggle('hvu-hide', req.requiredStars <= 5);
                const slv = sh.querySelector('[data-n="Text_star_lv"]');
                if (slv) slv.textContent = String(req.requiredStars - 5);
            }
            box.classList.add('hv-click');
            box.onclick = (ev) => {
                ev.stopPropagation();
                const usedOther = new Set();
                pickedByReq.forEach((s, idx) => { if (idx !== k - 1) s.forEach(id => usedOther.add(id)); });
                const eligible = (preview.candidates || []).filter(c => matchesReq(req, c) && !usedOther.has(c.instanceId));
                openNativeFodderPicker(req, eligible, picked, () => apply());
            };
        }

        const needStone = Number(preview.breakthroughStoneCost || 0) > 0;
        ui.show('Panel_star_money', needStone);
        if (needStone) {
            const ic = ui.el('Image_star_itemexp');
            if (ic) { ic.style.backgroundImage = ''; ic.innerHTML = packIcon('cur:STONES', 60) || ''; }
            ui.text('Text_star_itemexp_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(preview.breakthroughStoneCost)}`);
        }
        ui.text('Text_star_lv_up', 'Thức tỉnh');

        ui.click('Button_star_lv_up', () => withActionLock(async () => {
            const needTotal = reqs.reduce((s, r) => s + r.count, 0);
            const pickedIds = allPickedIds();
            if (pickedIds.length < needTotal) {
                showToast(`Hãy chạm vào các ô Tiêu hao bên trên để chọn đủ ${pickedIds.length}/${needTotal} phôi!`, true);
                return;
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Thức Tỉnh', ribbonAccent: preview.heroName,
                title: `${preview.heroName}: ${preview.currentStars}★ ➜ ${preview.nextStars}★`,
                desc: `Cấp tối đa → ${preview.nextMaxLevel} • Bậc tối đa → ${preview.nextMaxBreakthrough}. Phôi sẽ hoàn trả 100% tài nguyên đã đầu tư.`,
                confirmLabel: 'Thức tỉnh', confirmTone: 'yellow',
            });
            if (!ok) return;
            try {
                const beforeStars = preview.currentStars;
                const beforeProg = progression;
                const res = await GameApi.awakenOriginalHero(instanceId, pickedIds);
                showToast(res.message);
                await refreshState();
                const afterProg = await GameApi.getOriginalHeroInstanceProgression(instanceId);
                progression = afterProg;
                preview = await GameApi.getOriginalAwakenPreview(instanceId);
                resetPicks();
                if (onHeroChanged) await onHeroChanged();
                apply();
                openNativeStarUpResult(hero, beforeStars, res.newStars, beforeProg, afterProg);
            } catch (err) { showToast(err.message || 'Thức tỉnh thất bại', true); }
        }));
    };

    apply();
}

// =====================================================================
// TAB 5: BẢO KHÍ (Panel_treasure gốc + UIMyHeroTreasureList / UITipsTreasure / UIMyHeroTreasureAdd)
// =====================================================================
async function renderNativeTreasureTab(ui, instanceId, _hero, onHeroChanged) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    const apply = () => {
        ['Image_suit_light', 'Image_suit_bg', 'Panel_suit_effect', 'Image_tre_suit', 'Button_tre_shop']
            .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

        const mine = data.equippedRelics || [];
        const free = data.availableRelics || [];

        const reload = async () => {
            data = await GameApi.getOriginalHeroLoadout(instanceId);
            apply();
            await refreshState();
            if (onHeroChanged) await onHeroChanged();
        };

        RELIC_SLOTS.forEach((slot, i) => {
            const p = ui.el(`Panel_treasure_${i + 1}`);
            if (!p) return;
            const q = (n) => p.querySelector(`[data-n="${n}"]`);
            ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
            const r = mine.find(x => x.slotType === slot);
            // Sáng tia năng lượng vòng tròn Image_suitlight_1..4 khi đã trang bị đúng ô Bảo Khí
            ui.show(`Image_suitlight_${i + 1}`, Boolean(r));
            const holder = q('Panel_item');
            if (r) {
                mountItem(holder, relicCell(r));
                if (holder) holder.style.transform = 'scale(.76)';
            } else if (holder) {
                holder.innerHTML = '';
            }
            p.classList.add('hv-click');
            p.style.filter = !r && free.some(x => x.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
            p.title = r ? `${r.setName} • ${r.slotName} [${r.gradeName}] ${r.stars}★` : 'Chạm để mặc Bảo Khí';
            p.onclick = (ev) => {
                ev.stopPropagation();
                const slotCandidates = free.filter(x => x.slotType === slot);
                if (r) {
                    openNativeTreasureTips(instanceId, r, data.activeRelicSetBonuses || [],
                        () => openNativeTreasureList(instanceId, slot, r, slotCandidates, reload), reload);
                } else {
                    openNativeTreasureList(instanceId, slot, null, slotCandidates, reload);
                }
            };
        });

        ui.show('Button_tre_preview');
        ui.text('Text_tre_preview', 'Tổng cộng dồn');
        ui.click('Button_tre_preview', () => openNativeTreasureAdd(mine, data.activeRelicSetBonuses || []));
        ui.show('Button_rule');
        ui.click('Button_rule', () => showToast('Mặc đủ 2 hoặc 4 Bảo Khí cùng bộ để kích hoạt hiệu ứng bộ!'));

        let info = ui.root.querySelector('.hv-relic-set');
        const host = ui.el('Panel_tre_info');
        if (!info && host) {
            info = document.createElement('div');
            info.className = 'hvu hv-relic-set';
            info.style.cssText = 'left:28px;bottom:296px;width:300px;height:auto;padding:6px 10px;border-radius:8px;background:rgba(15,10,24,.72);color:#fff;font:600 17px HVBV-UTM,sans-serif;line-height:1.35;text-shadow:0 1px 3px #000;white-space:normal';
            host.appendChild(info);
        }
        if (info) {
            const bonuses = data.activeRelicSetBonuses || [];
            info.innerHTML = bonuses.length
                ? bonuses.map(b => `<div style="color:#ffe873">✦ ${escapeHtml(b)}</div>`).join('')
                : '<div style="opacity:.8">Mặc đủ 2/4 Bảo Khí cùng bộ để kích hoạt hiệu ứng bộ</div>';
        }

        const setBtnText = (btn, t) => { const b = ui.el(btn); const e = b && b.querySelector('.hvu-text'); if (e) e.textContent = t; };
        ui.show('Button_tre_list');
        ui.show('Button_tre_get');
        setBtnText('Button_tre_list', 'Tháo hết');
        setBtnText('Button_tre_get', 'Mặc nhanh');
        ui.click('Button_tre_list', () => withActionLock(async () => {
            try {
                data = await GameApi.unequipAllOriginalRelics(instanceId);
                apply();
                await refreshState();
                if (onHeroChanged) await onHeroChanged();
                showToast('Đã tháo toàn bộ Bảo Khí');
            } catch (err) { showToast(err.message || 'Không tháo được Bảo Khí', true); }
        }));
        ui.click('Button_tre_get', () => withActionLock(async () => {
            try {
                data = await GameApi.quickEquipOriginalRelics(instanceId);
                apply();
                await refreshState();
                if (onHeroChanged) await onHeroChanged();
                showToast('Đã mặc nhanh Bảo Khí!');
            } catch (err) { showToast(err.message || 'Không mặc nhanh được Bảo Khí', true); }
        }));
    };

    apply();
}

// =====================================================================
// TAB 6: GIẢI PHÓNG 13★+ (Panel_next / Panel_next_btn gốc — TAB_HeroLiberation)
// =====================================================================
const FIRE_SHORT_LABELS = ['Nhật Vựng', 'Nguyệt Ảnh', 'Tinh Hải', 'Thần Diệm'];

async function renderNativeLiberationTab(ui, instanceId, hero, onHeroChanged) {
    let data = await GameApi.getOriginalHeroLiberation(instanceId);

    const apply = () => {
        ui.show('Panel_next_info', true);
        ui.show('Panel_next_btn', true);
        ui.text('Text_next_zhanli_num', fmt(data.combatPower));

        // Hiển thị cảnh giới sao hiện tại → cảnh giới kế tiếp
        const oldStar = ui.el('Panel_star_old');
        const newStar = ui.el('Panel_star_new');
        const oldLv = oldStar?.querySelector('[data-n="Text_star_lv"]');
        const newLv = newStar?.querySelector('[data-n="Text_star_lv"]');
        if (oldLv) oldLv.textContent = String(data.currentStars);
        if (newLv) newLv.textContent = String(data.maxed ? 15 : Math.max(14, data.currentStars + 1));
        if (oldStar) oldStar.title = `Cảnh giới hiện tại: ${data.currentStars}★ (${data.realmName})`;
        if (newStar) newStar.title = `Cảnh giới kế tiếp: ${data.nextRealmName} (Trần cấp ${data.maxLevel})`;

        // Nút quy tắc
        ui.click('Button_rule', () => showToast(
            'Giải Phóng (13★+): Thắp sáng đủ 4 Hồn Hỏa để đột phá 13★ Phàm Đỉnh → 14★ Linh Nguyệt → 15★ Thánh Nhật (trần cấp 340).'
        ));

        // 4 Hồn Hỏa trên Panel_next_info
        const fires = data.fires || [];
        for (let i = 1; i <= 4; i++) {
            const node = fires[i - 1] || {};
            const lit = Boolean(node.unlocked);
            const label = FIRE_SHORT_LABELS[i - 1];
            const txt = ui.el(`Text_fire_${i}`);
            if (txt) {
                txt.textContent = lit ? `✦ ${label}` : label;
                txt.style.color = lit ? '#ffe66d' : '#d6dce8';
                txt.style.fontSize = '16px';
                txt.style.width = '112px';
            }
            const eff = ui.el(`Panel_fire_effect_${i}`);
            const line = ui.el(`Image_next_line_${i}`);
            if (eff) {
                eff.innerHTML = '';
                eff.classList.add('hv-click', 'hvu-clickable');
                eff.style.pointerEvents = 'auto';
                eff.style.display = 'flex';
                eff.style.alignItems = 'center';
                eff.style.justifyContent = 'center';
                const orb = document.createElement('div');
                orb.style.cssText = lit
                    ? 'width:68px;height:68px;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;background:radial-gradient(circle,#fff6b7 0%,#ff9f1c 45%,rgba(220,38,38,.78) 85%,transparent 100%);box-shadow:0 0 18px #ffb703,inset 0 0 10px #fff;color:#2b0e02;font:900 13px/1.1 HVBV-UTM,sans-serif;text-shadow:0 1px 0 rgba(255,255,255,.7);cursor:pointer'
                    : `width:64px;height:64px;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;background:radial-gradient(circle,rgba(90,115,155,.72) 0%,rgba(24,33,52,.88) 85%);border:2px solid ${data.eligible ? '#fbbf24' : '#64748b'};box-shadow:${data.eligible ? '0 0 12px rgba(251,191,36,.45)' : 'none'};color:#e2e8f0;font:800 12px/1.15 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;cursor:pointer`;
                orb.innerHTML = lit
                    ? `<span style="font-size:20px">🔥</span><span>ĐÃ MỞ</span>`
                    : (data.eligible
                        ? `<span style="font-size:17px">✦</span><span>Thắp</span>`
                        : `<span style="font-size:16px">🔒</span><span>13★</span>`);
                eff.appendChild(orb);
            }
            const onTapFire = (ev) => {
                ev.stopPropagation();
                if (!data.eligible) {
                    showToast('Tướng cần đạt tối thiểu 13★ (qua tab Thức Tỉnh) mới mở Giải Phóng.', true);
                    return;
                }
                if (lit) {
                    showToast(`${node.name || label}: Đã thắp sáng (${node.explain || 'Tăng trưởng +10%'}).`);
                    return;
                }
                withActionLock(async () => {
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Giải Phóng',
                        ribbonAccent: node.name || label,
                        title: `Thắp sáng ${node.name || label}?`,
                        desc: `${node.explain || 'Tăng trưởng thuộc tính +10%'}\nTiêu hao: ${fmt(node.stoneCost)} Đá Tiến Bậc (có ${fmt(data.playerStones)}) • ${fmt(node.soulCost)} Xu Linh Hồn (có ${fmt(data.playerSoulCoins)})`,
                        confirmLabel: 'Thắp Hồn Hỏa',
                        confirmTone: 'gold'
                    });
                    if (!ok) return;
                    try {
                        data = await GameApi.lightOriginalLiberationFire(instanceId, i);
                        apply();
                        await refreshState();
                        if (onHeroChanged) await onHeroChanged();
                        showToast(data.message || `Đã thắp sáng ${label}!`);
                    } catch (err) {
                        showToast(err.message || 'Không thể thắp Hồn Hỏa', true);
                    }
                });
            };
            if (eff) { eff.onclick = onTapFire; eff.title = `${node.name || label} — ${node.explain || ''}`; }
            if (line) {
                line.classList.add('hv-click', 'hvu-clickable');
                line.style.pointerEvents = 'auto';
                line.onclick = onTapFire;
            }
        }

        // Bảng tóm tắt thưởng cộng dồn Giải Phóng (góc dưới Panel_next_info)
        let summary = ui.root.querySelector('.oht-lib-summary');
        const infoHost = ui.el('Panel_next_info');
        if (!summary && infoHost) {
            summary = document.createElement('div');
            summary.className = 'hvu oht-box oht-lib-summary';
            summary.style.cssText = 'left:24px;bottom:344px;width:304px;padding:7px 10px;border-radius:8px;background:rgba(15,10,28,.78);border:1px solid rgba(251,191,36,.45);color:#f8fafc;font:700 15px/1.35 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;white-space:normal';
            infoHost.appendChild(summary);
        }
        if (summary) {
            summary.innerHTML =
                `<div style="color:#ffd336">Cảnh giới: ${escapeHtml(data.realmName)} (${data.currentStars}★ • Hồn Hỏa ${data.litCount}/4)</div>`
                + `<div>Tăng trưởng cộng dồn: <span style="color:#4ade80">+${data.totalHpGrowthBonusPct}% HP</span> • <span style="color:#f87171">+${data.totalAtkGrowthBonusPct}% Công</span></div>`
                + `<div style="opacity:.85;font-size:13px">Đá Tiến Bậc: ${fmtCompact(data.playerStones)} • Xu Linh Hồn: ${fmtCompact(data.playerSoulCoins)}</div>`;
        }

        // Khu nút dưới Panel_next_btn: đủ 4 Hồn Hỏa hiện nút Giải Phóng, ngược lại hiện thanh nhắc tiếng Việt
        const btnGet = ui.el('Button_next_get');
        const imgUnlock = ui.el('Image_next_unlock');
        if (data.canBreakthrough) {
            if (btnGet) {
                btnGet.classList.remove('hvu-hide');
                const t = btnGet.querySelector('[data-n="Text_next_get"]');
                if (t) { t.textContent = 'Giải Phóng'; t.style.fontSize = '28px'; t.style.width = '220px'; }
                ui.click('Button_next_get', () => withActionLock(async () => {
                    try {
                        data = await GameApi.breakthroughOriginalLiberation(instanceId);
                        apply();
                        await refreshState();
                        if (onHeroChanged) await onHeroChanged();
                        showToast(data.message || 'Giải Phóng đột phá thành công!');
                    } catch (err) {
                        showToast(err.message || 'Không thể đột phá Giải Phóng', true);
                    }
                }));
            }
            if (imgUnlock) imgUnlock.classList.add('hvu-hide');
        } else {
            if (btnGet) btnGet.classList.add('hvu-hide');
            if (imgUnlock) {
                imgUnlock.classList.remove('hvu-hide');
                const t = imgUnlock.querySelector('[data-n="Text_next_unlock"]');
                if (t) {
                    t.textContent = data.message || `Thắp sáng đủ 4 Hồn Hỏa để đột phá cảnh giới ${data.nextRealmName}`;
                    t.style.fontSize = '18px';
                    t.style.width = '480px';
                }
            }
        }
    };

    apply();
}
