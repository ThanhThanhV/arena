// Classic — Các tab phát triển canonical cho tướng gốc trên đúng bố cục CSB gốc của UIMyHero:
//  - Trang bị + Ấn Ký: Panel_equip_1..4, Panel_equip_sp_1..2, Button_equip_up, popup UIMyHeroEquip & UIMyHeroRune
//  - Thiên Phú: Panel_gift_1..3, Button_previewing, Button_skillshop, popup UIMyHeroGift (chỉ trang bị / tháo)
//  - Thức Tỉnh: Panel_star_up (Panel_star_now/next, Panel_expends / Panel_usehero_1..3, Panel_star_money, Button_star_lv_up) + chọn phôi HVBV
//  - Bảo Khí: Panel_treasure_1..4, Panel_tre_info, Button_tre_list, Button_tre_get, popup UIMyHeroEquip

import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, qualityFrame, setOriginalStars, uiTex, wrapUi } from '../engine/csb-ui.js';
import { playHeroVoice, playLevelUpSfx } from '../engine/audio.js';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon, renderTalentIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { openHvbvSigilCraft, sigilQuality } from './sigil.js';
import { confirmAndRefineOriginalRune, openHvbvRuneTips } from './bag.js';
import { talentQuality, talentSkillIconUrl } from './talent.js';
import {
    openNativeFodderPicker,
    openNativeSkillTips,
    openNativeStarUpResult,
    openNativeTalentCodex,
    openNativeTalentSkillUp,
    openNativeTreasureAdd,
    openNativeTreasureList,
    openNativeTreasureTips,
} from './original-hero-popups.js';
import { TREASURE_RULES } from './relic-popups.js';
import { openOriginalEquipSoul } from './equip-soul.js';
import { inheritedNotice, markInherited } from './inherit-lock.js';
import { openNextStarRaisePopup, openNextStarShapePopup, openNextStarUpPopup, syncHeroShapeBadge } from './liberation-next.js';

const ICON = '/classic-game/res/icon/';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const ITEM_TYPE_TO_SLOT = { 4001: 'WEAPON', 4002: 'ACCESSORY', 4003: 'ARMOR', 4004: 'BOOTS' };
const RELIC_SLOTS = ['CROWN', 'PENDANT', 'TOME', 'CHALICE'];
const RELIC_QUALITY = { COMMON: 2, RARE: 2, EPIC: 3, LEGENDARY: 4, PERFECT: 4 }; // TAB_Item.Quality: Thường 2, Ưu Tú 3, Hoàn Mỹ 4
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

// Bảng Hiệu Ứng Bộ Trang Bị gốc TAB_EquipSuite_1.lua (2 món +HP%, 3 món +Công%, 4 món +HP%)
const EQUIP_SUITE_TABLE = [
    { q: 3, s: 3, tiers: [[2, 10, 200], [3, 11, 300], [4, 10, 100]] },
    { q: 4, s: 1, tiers: [[2, 10, 400], [3, 11, 500], [4, 10, 200]] },
    { q: 4, s: 2, tiers: [[2, 10, 500], [3, 11, 700], [4, 10, 400]] },
    { q: 4, s: 3, tiers: [[2, 10, 700], [3, 11, 900], [4, 10, 400]] },
    { q: 4, s: 4, tiers: [[2, 10, 800], [3, 11, 1100], [4, 10, 500]] },
    { q: 5, s: 1, tiers: [[2, 10, 1000], [3, 11, 1300], [4, 10, 500]] },
    { q: 5, s: 2, tiers: [[2, 10, 1100], [3, 11, 1500], [4, 10, 600]] },
    { q: 5, s: 3, tiers: [[2, 10, 1200], [3, 11, 1700], [4, 10, 700]] },
    { q: 5, s: 4, tiers: [[2, 10, 1400], [3, 11, 1900], [4, 10, 700]] },
    { q: 5, s: 5, tiers: [[2, 10, 1500], [3, 11, 2000], [4, 10, 800]] },
    { q: 6, s: 6, tiers: [[2, 10, 1600], [3, 11, 2100], [4, 10, 800]] },
];
const EQUIP_QUAL_NAME = { 0: 'Thường', 1: 'Lục', 2: 'Lam', 3: 'Tím', 4: 'Cam', 5: 'Đỏ', 6: 'Vàng' };
const EQUIP_QUAL_COLOR = { 0: '#e5e7eb', 1: '#4ade80', 2: '#60a5fa', 3: '#c084fc', 4: '#fb923c', 5: '#f87171', 6: '#fde047' };
const EQUIP_QUAL_COLOR_DARK = { 0: '#4b5563', 1: '#15803d', 2: '#1d4ed8', 3: '#7e22ce', 4: '#c2410c', 5: '#b91c1c', 6: '#a16207' };

function equipFrameQuality(q) {
    // TAB_Item.Quality 0..6 -> qualityFrame 1..6 (0=Trắng, 1=Lục, 2=Lam, 3=Tím, 4=Cam, 5=Đỏ, 6=Vàng)
    return Math.max(1, Math.min(6, Number(q || 0) + 1));
}

function equipScoreOf(eq) {
    let sc = 0;
    for (const a of (eq?.attributes || [])) {
        const id = Number(a.attributeId);
        const v = Number(a.value || 0);
        if (id === 2 || id === 6 || id === 18) sc += Math.round(v * 0.25);
        else if (id === 3 || id === 7 || id === 19) sc += Math.round(v * 2.5);
        else if (id === 4 || id === 8 || id === 20) sc += Math.round(v * 3.0);
        else if (id === 5 || id === 9 || id === 21) sc += Math.round(v * 6.0);
        else sc += Math.round(v * 1.5);
    }
    return Math.max(10, sc);
}

export function origEquipCell(eq) {
    const slotType = ITEM_TYPE_TO_SLOT[eq.itemType] || 'WEAPON';
    const grade = qualityToGrade(Number(eq.quality || 0) + 1);
    const iconId = Number(eq.icon || eq.configId || 0);
    return itemCell({
        icon: iconId ? `${ICON}Item/item_${iconId}.png` : undefined,
        iconHtml: iconId ? undefined : renderEquipIcon(slotType, 'VALOR', grade, 100),
        quality: equipFrameQuality(eq.quality),
        stars: Math.max(1, Math.min(6, Number(eq.star || 1))),
        lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
    });
}

export function relicCell(r) {
    const iconUrl = r?.originalIconId ? `${ICON}Item/item_${r.originalIconId}.png` : '';
    return itemCell({
        icon: iconUrl || undefined,
        iconHtml: iconUrl ? undefined : renderRelicIcon(r.slotType, r.setType, r.grade, 100),
        quality: RELIC_QUALITY[r.grade] || 1,
        lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
        count: '★'.repeat(Math.max(1, r.stars || 1)),
    });
}

export function runeCell(sg) {
    const iconUrl = sg?.originalItemId ? `${ICON}Item/item_${sg.originalItemId}.png` : '';
    return itemCell({
        icon: iconUrl || undefined,
        iconHtml: iconUrl ? undefined : renderSigilIcon(sg.sigilType, sg.grade, 100),
        quality: sigilQuality(sg.grade),
        lv: sg?.refineLevel > 0 ? `+${sg.refineLevel}` : '',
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
    setOriginalStars(ui.el(normal), ui.el(high), n);
}

/** UIMyHero.heroLock (MSG_HERO_LOCK): khóa thì nút sáng, mở khóa thì xám; tướng khóa không làm phôi được. */
export async function bindOriginalHeroLock(ui, instanceId) {
    const btn = ui?.el?.('Button_lock');
    if (!btn) return;
    const owned = Number.isSafeInteger(instanceId) && instanceId > 0;
    btn.classList.toggle('hvu-hide', !owned);
    if (!owned) return;
    // setBright: common_187 đang khóa / common_260 đang mở
    const paint = (locked) => { ui.img(btn, uiTex(locked ? 'common_187.png' : 'common_260.png')); btn.dataset.locked = locked ? '1' : '0'; };
    try { paint((await GameApi.getOriginalHeroLock(instanceId)).locked); } catch { paint(false); }
    ui.click('Button_lock', () => withActionLock(async () => {
        try {
            const res = await GameApi.setOriginalHeroLock(instanceId, btn.dataset.locked !== '1');
            paint(res.locked);
            showToast(res.locked ? 'Đã khóa Anh Hùng' : 'Đã mở khóa Anh Hùng');
        } catch (e) { showToast(e.message || 'Không đổi được trạng thái khóa', true); }
    }));
}

export function clearOriginalCanonicalTab(ui) {
    if (!ui?.root) return;
    ui.root.querySelectorAll('.oht-box').forEach(el => el.remove());
}

function centerOf(ui, el, fallbackX = 360, fallbackY = 640) {
    if (!ui?.root || !el) return [fallbackX, fallbackY];
    const rr = ui.root.getBoundingClientRect();
    const er = el.getBoundingClientRect();
    if (!rr.width || !rr.height || !er.width || !er.height) return [fallbackX, fallbackY];
    const x = ((er.left + er.width / 2 - rr.left) / rr.width) * 720;
    const y = ((rr.bottom - (er.top + er.height / 2)) / rr.height) * 1280;
    return [x, y];
}

/**
 * Render 4 tab phát triển canonical trực tiếp lên giao diện CSB gốc của UIMyHero.
 */
export async function renderOriginalCanonicalTab({ ui, tab, instanceId, hero, progression, fxOverlay = null, onHeroChanged, onHeroDeleted }) {
    clearOriginalCanonicalTab(ui);
    try {
        if (tab === 'equip') {
            await renderNativeEquipTab(ui, instanceId, hero, progression, onHeroChanged, fxOverlay);
        } else if (tab === 'gift') {
            await renderNativeGiftTab(ui, instanceId, hero, onHeroChanged);
        } else if (tab === 'treasure') {
            await renderNativeTreasureTab(ui, instanceId, hero, onHeroChanged, fxOverlay);
        } else if (tab === 'star') {
            await renderNativeStarTab(ui, instanceId, hero, progression, onHeroChanged, onHeroDeleted, fxOverlay);
        } else if (tab === 'next') {
            await renderNativeLiberationTab(ui, instanceId, hero, onHeroChanged, fxOverlay);
        }
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu tab tướng gốc', true);
    }
}

// =====================================================================
// Chạm vào một ô: dùng chung cho màn tướng và màn Cài kế thừa. Ô đang kế thừa chỉ xem được, không thao tác.
// =====================================================================
export function openEquipSlot(instanceId, data, slot, done) {
    if (slot.equipped) return openOriginalEquipTipsPopup(slot.inherited ? null : instanceId, slot, data.equipSuiteBonuses || [], done, slot.inherited);
    return slot.inherited ? null : openOriginalEquipPopup(instanceId, slot, done);
}

export function openRuneSlot(instanceId, data, slot, done) {
    const pick = () => openOriginalRunePopup(instanceId, slot, data.availableRunes || [], done);
    if (!slot.equipped) return slot.inherited ? null : pick();
    return openHvbvRuneTips(slot.equipped.id, {
        hero: { id: instanceId }, slotIndex: slot.slotIndex, equipped: true, sigil: slot.equipped,
        inherited: slot.inherited, onChange: pick, onChanged: done,
    });
}

export function openTalentSlot(instanceId, data, slot, done) {
    if (slot.inherited) {
        if (!slot.talentCode) return null;
        return openNativeSkillTips({ name: slot.talentName, description: slot.description, skillType: 'PASSIVE',
            iconUrl: talentSkillIconUrl(slot.talentCode, slot.grade) }, slot.grade, null);
    }
    return slot.equippedItemId != null ? openNativeTalentSkillUp(instanceId, slot, done) : openOriginalTalentPopup(instanceId, slot, data, done);
}

export function openRelicSlot(instanceId, data, slotType, done) {
    const relic = (data.equippedRelics || []).find(x => x.slotType === slotType) || null;
    const inherited = (data.inheritedRelicSlots || []).includes(slotType);
    if (inherited) return relic ? openNativeTreasureTips(instanceId, relic, [], null, done, true) : null;
    const pick = () => openNativeTreasureList(instanceId, slotType, relic, (data.availableRelics || []).filter(x => x.slotType === slotType), done);
    return relic ? openNativeTreasureTips(instanceId, relic, data.activeRelicSetBonuses || [], pick, done) : pick();
}

// =====================================================================
// TAB 2: TRANG BỊ + ẤN KÝ (Panel_use_2 gốc)
// =====================================================================
async function renderNativeEquipTab(ui, instanceId, hero, progression, onHeroChanged, fxOverlay = null) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    // A13 (UIMyHero.showEquip): chỉ hiện Button_soul (Phụ Linh) ở tab Trang Bị khi tướng ≥10★ và có đủ 4 kỹ năng cố định
    const curStars = Number(progression?.currentStars ?? hero?.stars ?? hero?.initialStar ?? 1);
    const skillCount = (hero?.skills || []).length;
    const showSoulBtn = curStars >= 10 && skillCount >= 4;
    ui.show('Button_soul', showSoulBtn);
    if (showSoulBtn) {
        const soulBtn = ui.el('Button_soul');
        if (soulBtn) {
            soulBtn.title = 'Phụ Linh / Đúc Hồn (≥10★) — cường hóa cấp kỹ năng qua trang bị Đỏ';
            soulBtn.style.pointerEvents = 'auto';
        }
        ui.click('Button_soul', () => openOriginalEquipSoul(instanceId, hero, async () => {
            data = await GameApi.getOriginalHeroLoadout(instanceId);
            apply();
            await refreshState();
            if (onHeroChanged) await onHeroChanged();
        }));
    }

    const apply = () => {
        // 4 ô trang bị gốc: Panel_equip_1..4
        (data.equipmentSlots || []).slice(0, 4).forEach((slot, i) => {
            const p = ui.el(`Panel_equip_${i + 1}`);
            if (!p) return;
            const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
            ['Panel_equ_star', 'Image_equ_icon'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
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
                    add.style.opacity = slot.inherited ? '0' : '1';
                    add.style.filter = !slot.inherited && (slot.available || []).length > 0 ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
                }
            }
            markInherited(p, slot.inherited, Boolean(eq));
            const openSlot = (ev) => {
                ev.stopPropagation();
                const onAfterChange = async () => {
                    data = await GameApi.getOriginalHeroLoadout(instanceId);
                    apply();
                    const [cx, cy] = centerOf(ui, p, 120, 620);
                    fxOverlay?.play(19, cx, cy, { anim: 'animation', scale: 0.9, z: 9 });
                    await refreshState();
                    if (onHeroChanged) await onHeroChanged();
                };
                // Chuẩn UIMyHero.lua + UITipsEquip.lua: ô đang mặc mở UITipsEquip (xem chỉ số + bộ 2/3/4 món + Thay/Tháo), ô trống mở UIMyHeroEquip
                openEquipSlot(instanceId, data, slot, onAfterChange);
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
            ['Image_sp_icon', 'Text_sp_lv'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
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
                const c = runeCell(sl.equipped);
                c.style.left = '0px'; c.style.top = '0px';
                cellHost.appendChild(c);
                if (btn) btn.style.opacity = '0';
            } else if (btn) {
                btn.style.opacity = sl.unlocked && !sl.inherited ? '1' : '0';
            }
            markInherited(p, sl.inherited && sl.unlocked, Boolean(sl.equipped));
            const reloadRuneLoadout = async () => {
                data = await GameApi.getOriginalHeroLoadout(instanceId);
                apply();
                await refreshState({ force: true });
                if (onHeroChanged) await onHeroChanged();
            };
            const openRune = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) {
                    showToast(`Ấn Ký ô ${i + 1} mở ở Lv.${sl.requiredHeroLevel} & ${sl.requiredHeroStars}★`, true);
                    return;
                }
                openRuneSlot(instanceId, data, sl, reloadRuneLoadout);
            };
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.onclick = openRune;
            if (btn) { btn.classList.add('hv-click', 'hvu-clickable'); btn.style.pointerEvents = 'auto'; btn.onclick = openRune; }
        });

        ui.show('Button_equip_up', data.inheritParentId == null);
        ui.click('Button_equip_up', () => withActionLock(async () => {
            try {
                data = await GameApi.quickEquipOriginalEquipment(instanceId);
                apply();
                (data.equipmentSlots || []).slice(0, 4).forEach((sl, idx) => {
                    if (!sl.equipped) return;
                    const slotEl = ui.el(`Panel_equip_${idx + 1}`);
                    const [cx, cy] = centerOf(ui, slotEl, 120, 620);
                    fxOverlay?.play(19, cx, cy, { anim: 'animation', scale: 0.9, z: 9 });
                });
                await refreshState();
                if (onHeroChanged) await onHeroChanged();
                showToast('Đã mặc nhanh trang bị tốt nhất!');
            } catch (err) { showToast(err.message || 'Không có trang bị phù hợp trong túi', true); }
        }));
    };

    apply();
}

/** Popup UITipsEquip CSB gốc (UITipsEquip.lua:46-530): hiển thị chỉ số cơ bản, hiệu ứng bộ 2/3/4 món TAB_EquipSuite & nút Thay / Tháo. */
/** instanceId = null: chỉ xem (đồ của người chơi khác), không có nút Thay / Tháo. */
export async function openOriginalEquipTipsPopup(instanceId, slotState, activeSuites, onDone, inherited = false) {
    const eq = slotState?.equipped;
    if (!eq) {
        return openOriginalEquipPopup(instanceId, slotState, onDone);
    }
    const ui = await openHvbvScreen('UITipsEquip');
    ['Panel_basic', 'Panel_suits', 'Text_account', 'Panel_put_btn', 'Panel_basic_att',
        'Panel_suits_att', 'Panel_change_btn', 'Panel_soul', 'Panel_reson']
        .forEach(n => ui.hide(n));

    const q = Number(eq.quality || 0);
    const s = Number(eq.star || 1);
    const pes = ui.el('Image_show_pes');
    if (pes) pes.style.backgroundImage = `url('${uiTex(`icon_tipsquality_tipsquality_${Math.min(6, Math.max(1, q + 1))}.png`)}')`;

    mountItem(ui.el('Panel_item'), origEquipCell(eq));
    const nm = ui.el('Text_equip_name');
    if (nm) {
        nm.textContent = eq.name;
        nm.style.color = EQUIP_QUAL_COLOR[q] || '#fff';
        nm.style.width = '250px';
    }
    const tp = ui.el('Text_type_show');
    if (tp) {
        tp.textContent = slotState.slotLabel || 'Trang bị';
        tp.style.width = '180px';
    }
    const sc = ui.el('Text_score');
    if (sc) sc.textContent = fmt(equipScoreOf(eq));

    const list = ui.el('ListView_2');
    const basicTpl = ui.el('Panel_basic');
    const basicAttTpl = ui.el('Panel_basic_att');
    const suitTpl = ui.el('Panel_suits');
    const suitAttTpl = ui.el('Panel_suits_att');
    const chgBtnTpl = ui.el('Panel_change_btn');

    let totalH = 0;
    if (list) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';

        // 1. Thuộc tính cơ bản
        if (basicTpl && basicAttTpl) {
            const bRow = basicTpl.cloneNode(true);
            bRow.classList.remove('hvu-hide');
            bRow.style.position = 'relative'; bRow.style.left = ''; bRow.style.bottom = '';
            const bDes = bRow.querySelector('[data-n="Text_basic_des"]');
            if (bDes) { bDes.textContent = 'Thuộc tính cơ bản'; bDes.style.width = '240px'; bDes.style.color = '#7c4300'; bDes.style.textShadow = 'none'; }
            const bList = bRow.querySelector('[data-n="ListView_basic"]');
            const attrs = formatEqAttrs(eq);
            const rows = Math.max(1, Math.ceil(attrs.length / 2));
            const bH = 34 + rows * 44;
            bRow.style.height = `${bH}px`;
            if (bList) {
                bList.innerHTML = '';
                bList.style.height = `${rows * 44}px`;
                bList.style.bottom = '0px';
                bList.style.flexDirection = 'row';
                bList.style.flexWrap = 'wrap';
                attrs.forEach(([txt, ic]) => {
                    const a = basicAttTpl.cloneNode(true);
                    a.classList.remove('hvu-hide');
                    a.style.position = 'relative'; a.style.left = ''; a.style.bottom = '';
                    const im = a.querySelector('[data-n="Image_att_type"]');
                    if (im) im.style.backgroundImage = `url('${uiTex(ic)}')`;
                    const parts = txt.split(':');
                    const an = a.querySelector('[data-n="Text_basic_name"]');
                    const av = a.querySelector('[data-n="Text_basic_num"]');
                    if (an) { an.textContent = `${parts[0]}:`; an.style.width = '82px'; an.style.color = '#4a280a'; an.style.textShadow = 'none'; }
                    if (av) { av.textContent = (parts[1] || '').trim(); av.style.left = '136px'; av.style.width = '76px'; av.style.color = '#15803d'; av.style.textShadow = 'none'; }
                    bList.appendChild(a);
                });
            }
            list.appendChild(bRow);
            totalH += bH + 6;
        }

        // 2. Hiệu ứng Bộ Trang Bị TAB_EquipSuite (Phẩm >= 4 hoặc Tím 3★ trở lên)
        const suiteCfg = q >= 6
            ? EQUIP_SUITE_TABLE[EQUIP_SUITE_TABLE.length - 1]
            : EQUIP_SUITE_TABLE.find(t => t.q === q && t.s === s);
        if (suiteCfg && suitTpl && suitAttTpl) {
            const sRow = suitTpl.cloneNode(true);
            sRow.classList.remove('hvu-hide');
            sRow.style.position = 'relative'; sRow.style.left = ''; sRow.style.bottom = '';
            const sDes = sRow.querySelector('[data-n="Text_suits_des"]');
            if (sDes) { sDes.textContent = 'Thuộc tính bộ trang bị'; sDes.style.width = '260px'; sDes.style.color = '#7c4300'; sDes.style.textShadow = 'none'; }
            const sList = sRow.querySelector('[data-n="ListView_suits"]');
            if (sList) {
                sList.innerHTML = '';
                sList.style.flexDirection = 'column';
                sList.style.flexWrap = 'nowrap';
                for (let idx = 0; idx < 3; idx++) {
                    const pieceCount = idx + 2;
                    const active = (activeSuites || []).find(a => Number(a.pieceCount) === pieceCount) || null;
                    const [_, defAttrId, defVal] = suiteCfg.tiers[idx];
                    const showQ = active ? active.quality : q;
                    const showS = active ? active.star : s;
                    const showAttr = active ? active.attrId : defAttrId;
                    const showVal = active ? active.valueBps : defVal;
                    const color = active ? '#00a022' : '#796f5a';

                    const it = suitAttTpl.cloneNode(true);
                    it.classList.remove('hvu-hide');
                    it.style.position = 'relative'; it.style.left = ''; it.style.bottom = '';
                    const im = it.querySelector('[data-n="Image_att_type_suit"]');
                    if (im) im.style.backgroundImage = `url('${uiTex(showAttr === 11 ? 'icon_uiattribute_attribute_3.png' : 'icon_uiattribute_attribute_2.png')}')`;
                    const sn = it.querySelector('[data-n="Text_suits_name"]');
                    if (sn) { sn.textContent = showAttr === 11 ? 'Công' : 'HP'; sn.style.color = color; sn.style.textShadow = 'none'; sn.style.fontWeight = '700'; }
                    const sv = it.querySelector('[data-n="Text_suits_num"]');
                    if (sv) { sv.textContent = `+${(showVal / 100).toFixed(showVal % 100 === 0 ? 0 : 1)}%`; sv.style.left = '112px'; sv.style.color = color; sv.style.textShadow = 'none'; sv.style.fontWeight = '800'; }
                    const sa = it.querySelector('[data-n="Text_suits_activate"]');
                    if (sa) {
                        sa.textContent = `${EQUIP_QUAL_NAME[showQ] || 'Bộ'} ${showS}★ (${pieceCount} món)`;
                        sa.style.left = '190px';
                        sa.style.width = '206px';
                        sa.style.justifyContent = 'flex-end';
                        sa.style.fontSize = '15px';
                        sa.style.color = color;
                        sa.style.textShadow = 'none';
                        sa.style.fontWeight = active ? '800' : '600';
                    }
                    sList.appendChild(it);
                }
            }
            list.appendChild(sRow);
            totalH += 172;
        }

        // 3. Nút Thay & Tháo gốc (Panel_change_btn)
        if (chgBtnTpl && instanceId != null) {
            const btnRow = chgBtnTpl.cloneNode(true);
            btnRow.classList.remove('hvu-hide');
            btnRow.style.position = 'relative'; btnRow.style.left = ''; btnRow.style.bottom = '';
            const bChg = btnRow.querySelector('[data-n="Button_change"]');
            const bOff = btnRow.querySelector('[data-n="Button_unloads"]');
            const tChg = bChg?.querySelector('.hvu-text'); if (tChg) tChg.textContent = 'Thay';
            const tOff = bOff?.querySelector('.hvu-text'); if (tOff) tOff.textContent = 'Tháo';
            if (bChg) {
                bChg.classList.add('hvu-clickable'); bChg.style.pointerEvents = 'auto';
                bChg.onclick = (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    openOriginalEquipPopup(instanceId, slotState, onDone);
                };
            }
            if (bOff) {
                bOff.classList.add('hvu-clickable'); bOff.style.pointerEvents = 'auto';
                bOff.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            await GameApi.unequipOriginalEquipment(instanceId, slotState.slotIndex);
                            showToast(`Đã tháo ${eq.name}`);
                            ui.close();
                            if (onDone) await onDone();
                        } catch (e) { showToast(e.message || 'Không tháo được trang bị', true); }
                    });
                };
            }
            list.appendChild(btnRow);
            totalH += 84;
        }

        if (inherited) {
            list.appendChild(inheritedNotice(ui));
            totalH += 86;
        }

        list.style.height = `${totalH}px`;
        list.style.bottom = `${437.1 - totalH}px`;
        const bg = ui.el('Image_Sure_Gg');
        const bgH = Math.max(280, 178 + totalH);
        if (bg) {
            bg.style.height = `${bgH}px`;
            bg.style.bottom = `${589.1 - bgH}px`;
        }
    }
}

/** Popup UIMyHeroEquip gốc cho 1 ô trang bị canonical (chuẩn UIMyHeroEquip.lua: chỉ chọn mặc/thay đồ đang có trong túi). */
async function openOriginalEquipPopup(instanceId, slotState, onDone) {
    const ui = await openHvbvScreen('UIMyHeroEquip');
    const tpl = ui.el('Panel_equip');
    const attrTpl = ui.el('Panel_attr');
    const titleImg = ui.el('Image_title');
    if (titleImg) {
        titleImg.style.backgroundImage = `url('${uiTex(slotState.equipped ? 'icon_uititle_title_15.png' : 'icon_uititle_title_19.png')}')`;
    }
    const run = (fn) => withActionLock(async () => {
        try {
            await fn();
            ui.close();
            if (onDone) await onDone();
        } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
    });

    const fillRow = (row, it, worn) => {
        const r = (n) => row.querySelector(`[data-n="${n}"]`);
        mountItem(r('Panel_equip_item'), origEquipCell(it));
        const name = r('Text_equip_name');
        if (name) {
            name.textContent = it.name;
            name.style.color = EQUIP_QUAL_COLOR_DARK[Number(it.quality || 0)] || '#7c4300';
            name.style.textShadow = 'none';
            name.style.fontWeight = '800';
        }
        const lvEl = r('Text_equip_lv');
        if (lvEl) {
            lvEl.textContent = `${EQUIP_QUAL_NAME[Number(it.quality || 0)] || ''} ${it.star || 1}★`;
            lvEl.style.color = '#6b4226';
            lvEl.style.textShadow = 'none';
        }
        const sc = r('Text_score');
        if (sc) {
            sc.textContent = `Điểm: ${fmt(equipScoreOf(it))}`;
            sc.style.color = '#5c3310';
            sc.style.textShadow = 'none';
        }
        const al = r('ListView_attrs');
        if (al && attrTpl) {
            al.innerHTML = '';
            al.style.flexDirection = 'row';
            al.style.flexWrap = 'wrap';
            formatEqAttrs(it).forEach(([text, ic]) => {
                const a = attrTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.position = 'relative'; a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_attribute"]');
                if (img) img.style.backgroundImage = `url('${uiTex(ic)}')`;
                const t = a.querySelector('[data-n="Text_attribute"]');
                if (t) { t.textContent = text; t.style.color = '#4a280a'; t.style.textShadow = 'none'; }
                al.appendChild(a);
            });
        }
        const on = r('Button_puton');
        const off = r('Button_putoff');
        const tOn = r('Text_puton'); if (tOn) tOn.textContent = slotState.equipped ? 'Thay' : 'Mặc';
        const tOff = r('Text_putoff'); if (tOff) tOff.textContent = 'Tháo';
        if (on) on.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        if (on) {
            on.onclick = (ev) => {
                ev.stopPropagation();
                run(async () => {
                    await GameApi.equipOriginalEquipment(instanceId, slotState.slotIndex, it.id);
                    showToast(`Đã mặc ${it.name}!`);
                });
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
    };

    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (slotState.equipped && tpl) {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '0px'; row.style.bottom = '0px';
            fillRow(row, slotState.equipped, true);
            nowBox.appendChild(row);
        }
    }

    const list = ui.el('ListView_equip');
    const cands = slotState.available || [];
    if (list && tpl) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        if (slotState.equipped) list.style.height = '520px';
        cands.forEach(it => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative'; row.style.left = ''; row.style.bottom = '';
            row.style.marginBottom = '8px';
            fillRow(row, it, false);
            list.appendChild(row);
        });
        ui.show('Image_no_list', !cands.length);
    }
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');
    ui.text('Text_no_list_des', 'Túi chưa có trang bị loại này (nhận qua vượt ải / ghép tại Đúc Trang Bị)');
    ui.hide('Text_title');
}

const RUNE_ATTR_ICON = { 'HP': 2, 'Công': 3, 'Thủ': 4, 'Tốc Độ': 5, 'Bạo kích': 102, 'ST Bạo': 106, 'Miễn Thương': 110, 'CX Hiệu ứng': 108, 'Kháng H.Ứng': 109 };

/** Popup UIMyHeroRune gốc — chọn / tháo Ấn Ký; chạm vào icon Ấn Ký mở UITipsRunes chồng lên trên (nhấp ra ngoài quay lại danh sách Ấn Ký). */
async function openOriginalRunePopup(instanceId, slotState, availableRunes, onDone) {
    const ui = await openHvbvScreen('UIMyHeroRune');
    ui.text('Text_describe', 'Mặc Ấn Ký giúp tướng nhận kỹ năng bị động • Chạm vào Ấn Ký để xem chi tiết / Đúc Lại');
    ui.text('Text_more', 'Lấy Thêm');
    ui.show('Button_more');
    let curSlotState = slotState;
    let curAvailable = availableRunes || [];
    const list = ui.el('ListView_rune');

    const refreshRuneList = async () => {
        try {
            const latest = await GameApi.getOriginalHeroLoadout(instanceId);
            const matchedSlot = (latest?.runeSlots || []).find(s => Number(s.slotIndex) === Number(slotState.slotIndex));
            if (matchedSlot) curSlotState = matchedSlot;
            curAvailable = latest?.availableRunes || [];
            renderRuneList();
        } catch (_) { /* ignore */ }
    };

    ui.click('Button_more', () => {
        openHvbvSigilCraft(async () => {
            await refreshRuneList();
            if (onDone) await onDone();
        });
    });

    const fillRune = (row, sg, isWorn) => {
        const iconSlot = row.el('Panel_rune_item');
        mountItem(iconSlot, runeCell(sg));
        if (iconSlot) {
            iconSlot.classList.add('hvu-clickable');
            iconSlot.style.cursor = 'pointer';
            iconSlot.style.pointerEvents = 'auto';
            iconSlot.title = `${sg.typeName} (${sg.gradeName}) — Chạm để xem chi tiết / Đúc Lại`;
            iconSlot.onclick = (ev) => {
                ev.stopPropagation();
                // KHÔNG đóng UIMyHeroRune — mở UITipsRunes chồng lên trên để nhấp ra ngoài quay lại ngay danh sách Ấn Ký!
                openHvbvRuneTips(sg.id, {
                    hero: isWorn ? { id: instanceId } : undefined,
                    slotIndex: curSlotState.slotIndex,
                    equipped: isWorn,
                    sigil: sg,
                    fromRuneList: true,
                    onChanged: async () => {
                        await refreshRuneList();
                        if (onDone) await onDone();
                    },
                });
            };
        }
        const attList = row.el('ListView_att');
        const attTpl = row.el('panel_att');
        if (attList && attTpl) {
            attList.innerHTML = '';
            const statItems = Array.isArray(sg.statLines) && sg.statLines.length
                ? sg.statLines.map(sl => {
                    const v = String(sl.value ?? '').trim();
                    const disp = (v.startsWith('+') || v.startsWith('-')) ? v : `+${v}`;
                    return { label: sl.label, text: `${sl.label}: ${disp}` };
                })
                : [{ label: '', text: `${sg.typeName} (${sg.gradeName})` }];
            if (sg.refineLevel > 0) {
                statItems.push({ label: '', text: `Tinh luyện +${sg.refineLevel}` });
            }
            statItems.forEach(item => {
                const a = attTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.left = ''; a.style.bottom = '';
                const ic = a.querySelector('[data-n="Image_attribute"]');
                const icId = RUNE_ATTR_ICON[item.label];
                if (ic && icId) ic.style.backgroundImage = `url('${uiTex(`icon_uiattribute_attribute_${icId}.png`)}')`;
                const tx = a.querySelector('[data-n="Text_attribute"]');
                if (tx) tx.textContent = item.text;
                attList.appendChild(a);
            });
            attTpl.classList.add('hvu-hide');
        }
        const skList = row.el('ListView_rune_skill');
        if (skList) {
            skList.innerHTML = '';
            skList.style.flexWrap = 'nowrap';
            const skills = [];
            if (sg.skill1Code) skills.push({ label: `${sg.skill1Name || sg.skill1Code} ${ROMAN[sg.skill1Grade] || ''}`, desc: sg.skill1Desc || '' });
            if (sg.skill2Code) skills.push({ label: `${sg.skill2Name || sg.skill2Code} ${ROMAN[sg.skill2Grade] || ''}`, desc: sg.skill2Desc || '' });
            skills.forEach(sk => {
                const t = document.createElement('div');
                t.className = 'hvu hvu-text';
                t.style.cssText = 'position:relative;height:30px;font-size:19px;color:#ffe08a;text-shadow:0 0 3px #000;margin-right:8px;cursor:pointer;pointer-events:auto';
                t.textContent = `【${sk.label.trim()}】`;
                t.title = sk.desc;
                t.onclick = (ev) => { ev.stopPropagation(); if (sk.desc) showToast(`${sk.label}: ${sk.desc}`); };
                skList.appendChild(t);
            });
            if (sg.canRefine) {
                const refBtn = document.createElement('button');
                refBtn.type = 'button';
                refBtn.className = 'hvu hv-click';
                refBtn.style.cssText = 'position:relative;height:28px;padding:0 10px;border-radius:8px;border:1px solid #ffd56b;background:linear-gradient(180deg,#d97706,#92400e);color:#fff7d6;font:700 15px HVBV-UTM,sans-serif;cursor:pointer;pointer-events:auto;margin-left:4px';
                refBtn.textContent = `Tinh luyện +${(sg.refineLevel || 0) + 1}`;
                refBtn.title = sg.refineSummary || 'Tinh Luyện Ấn Ký Đỏ/Vàng (TAB_RuneRefine)';
                refBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        await confirmAndRefineOriginalRune(sg.id, sg, async () => {
                            await refreshRuneList();
                            if (onDone) await onDone();
                        });
                    });
                };
                skList.appendChild(refBtn);
            }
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
                            await GameApi.unequipOriginalRune(instanceId, curSlotState.slotIndex);
                            showToast('Đã tháo Ấn Ký');
                            await refreshRuneList();
                            if (onDone) await onDone();
                        } else {
                            await GameApi.equipOriginalRune(instanceId, curSlotState.slotIndex, sg.id);
                            showToast(`Đã gắn Ấn Ký ${sg.typeName}`);
                            ui.close();
                            if (onDone) await onDone();
                        }
                    } catch (err) { showToast(err.message || 'Thao tác Ấn Ký thất bại', true); }
                });
            };
        }
    };

    const renderRuneList = () => {
        if (!list) return;
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        if (curSlotState?.equipped) {
            const top = ui.clone('Panel_top_rune');
            if (top) {
                top.root.style.marginBottom = '8px';
                fillRune(top, curSlotState.equipped, true);
                list.appendChild(top.root);
            }
        }
        curAvailable.forEach(sg => {
            const c = ui.clone('Panel_rune');
            if (!c) return;
            c.root.style.marginBottom = '8px';
            fillRune(c, sg, false);
            list.appendChild(c.root);
        });
        if (!curAvailable.length && !curSlotState?.equipped) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:100%;height:120px;justify-content:center;font-size:22px;color:#c9bfa4';
            empty.textContent = 'Chưa có Ấn Ký rảnh trong túi — bấm "Lấy Thêm"';
            list.appendChild(empty);
        }
    };

    renderRuneList();
    ['Panel_top_rune', 'Panel_rune', 'Panel_rune_skill'].forEach(n => ui.hide(n));
}

// =====================================================================
// TAB 3: THIÊN PHÚ (Panel_use_3 gốc — UIMyHero.lua:drawGift + TAB_Rule[40])
// =====================================================================
const TALENT_RULE_40_SECTIONS = [
    {
        heading: 'Thiên Phú Anh Hùng (TAB_Rule 40)',
        lines: [
            '1. Mỗi ô Thiên Phú dùng Chip Kỹ Năng tương ứng để anh hùng lĩnh hội kỹ năng; có thể dùng Mảnh Ấn Ký / Tinh Hoa để đổi Chip Kỹ Năng trong Tiệm Kỹ Năng.',
            '2. Dùng Chip Kỹ Năng bậc I tương ứng + Mảnh Ấn Ký (hoặc Đá Tinh Luyện ở bậc IV) để thăng cấp kỹ năng đã lĩnh hội.',
            '3. Có thể dùng tính năng Quên Kỹ Năng (tốn 50 Kim Cương) để giải phóng ô và lĩnh hội lại kỹ năng khác.',
            '4. Sau khi Quên Kỹ Năng sẽ hoàn trả toàn bộ vật liệu dưỡng (Mảnh Ấn Ký theo bảng TAB_LearnSkill).',
            '5. Nếu kỹ năng lĩnh hội và kỹ năng Ấn Ký đều cùng loại thì chỉ có hiệu lực kỹ năng cấp cao hơn.',
            '6. Anh hùng đạt 13★ mở khóa Kế Hoạch Hoàn Thiện Nhân Loại, nhận thêm thuộc tính và kỹ năng mới.',
        ],
    },
];

async function renderNativeGiftTab(ui, instanceId, _hero, onHeroChanged) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    // UIMyHero.lua:88 & 319-320: Button_gift_mark -> UIRule {40}
    ui.show('Button_gift_mark');
    ui.click('Button_gift_mark', () => openRuleModal({
        title: 'Quy Tắc Thiên Phú',
        sections: TALENT_RULE_40_SECTIONS,
    }));

    const apply = () => {
        const slots = data.talentSlots || [];
        for (let i = 0; i < 3; i++) {
            const p = ui.el(`Panel_gift_${i + 1}`);
            if (!p) continue;
            const sl = slots[i];
            if (!sl) {
                p.classList.add('hvu-hide');
                continue;
            }
            p.classList.remove('hvu-hide');
            const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
            const mask = q('Image_gift_mask'); if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
            const nameBg = q('Image_gift_name_bg'); if (nameBg) nameBg.classList.toggle('hvu-hide', !!sl.unlocked);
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
                p.title = sl.talentName || sl.talentCode;
                if (add) add.style.opacity = '0';
            } else {
                if (icon) icon.classList.add('hvu-hide');
                setBg(bg, qualityFrame(0));
                if (lv) lv.classList.add('hvu-hide');
                if (name) name.textContent = `${sl.requiredStars} sao mở khóa`; // TAB_Describe[23]
                p.title = '';
                if (add) {
                    add.style.opacity = sl.unlocked && !sl.inherited ? '1' : '0';
                }
            }
            markInherited(p, sl.inherited && sl.unlocked, equipped);
            // Chấm đỏ báo đủ nguyên liệu thăng cấp Thiên Phú theo TAB_LearnSkill
            let dot = p.querySelector('.hv-gift-dot');
            const showDot = Boolean(equipped && sl.canLearnUpgrade);
            if (showDot) {
                if (!dot) {
                    dot = document.createElement('span');
                    dot.className = 'hv-gift-dot';
                    dot.style.cssText = 'position:absolute;top:2px;right:2px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
                    p.appendChild(dot);
                }
            } else if (dot) {
                dot.remove();
            }
            // Giữ toàn bộ diện tích Panel_gift_i làm 1 hit-target thống nhất (tránh no_own_hit_point)
            p.querySelectorAll('*').forEach(ch => { ch.style.pointerEvents = 'none'; });
            const tap = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) { showToast(`Thiên Phú ô ${i + 1} mở ở ${sl.requiredStars}★`, true); return; }
                const reload = async () => {
                    data = await GameApi.getOriginalHeroLoadout(instanceId);
                    apply();
                    await refreshState({ force: true });
                    if (onHeroChanged) await onHeroChanged();
                };
                openTalentSlot(instanceId, data, sl, reload);
            };
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.style.cursor = 'pointer';
            p.style.zIndex = '12';
            p.onclick = tap;
        }

        ui.show('Button_previewing');
        ui.show('Button_skillshop');
        ui.click('Button_previewing', () => openNativeTalentCodex());
        ui.click('Button_skillshop', async () => {
            const { openHvbvSkillShop } = await import('./bag.js');
            openHvbvSkillShop(async () => {
                await refreshState({ force: true });
                data = await GameApi.getOriginalHeroLoadout(instanceId);
                apply();
            });
        });
    };

    apply();
}

/** Popup UIMyHeroGift gốc — gom nhóm chip rảnh theo loại+bậc, hiển thị tiêu hao chuẩn CSB và trang bị vào ô. */
async function openOriginalTalentPopup(instanceId, slotState, loadoutData, onDone) {
    const ui = await openHvbvScreen('UIMyHeroGift');
    const availableTalents = Array.isArray(loadoutData) ? loadoutData : (loadoutData?.availableTalents || []);
    const allSlots = Array.isArray(loadoutData) ? [] : (loadoutData?.talentSlots || []);
    const usedElsewhere = new Set(
        allSlots
            .filter(s => s.equippedItemId != null && s.slotIndex !== slotState.slotIndex && s.talentCode)
            .map(s => s.talentCode)
    );

    const list = ui.el('ListView_1');
    const skillTpl = ui.el('Panel_skill');
    const costList = ui.el('ListView_item');
    const shardTpl = ui.el('Panel_shards');
    if (skillTpl) skillTpl.classList.add('hvu-hide');
    if (shardTpl) shardTpl.classList.add('hvu-hide');
    ui.hide('Image_type_skill');
    const costLbl = ui.text('Text_cost', 'Tiêu hao:');
    if (costLbl) {
        costLbl.style.whiteSpace = 'nowrap';
        costLbl.style.justifyContent = 'flex-start';
        costLbl.style.fontSize = '19px';
        costLbl.style.left = '54px';
        costLbl.style.color = '#5e3b17';
        costLbl.style.textShadow = 'none';
    }
    if (costList) {
        costList.style.left = '142px';
    }

    // Gom nhóm theo (talentCode, grade) để không liệt kê hàng trăm ô trùng lặp
    const groupMap = new Map();
    availableTalents.forEach(t => {
        const key = `${t.talentCode}|${t.grade}`;
        if (!groupMap.has(key)) {
            groupMap.set(key, {
                key,
                sample: t,
                items: [],
                used: usedElsewhere.has(t.talentCode),
            });
        }
        groupMap.get(key).items.push(t);
    });
    const groups = [...groupMap.values()].sort((a, b) =>
        (Number(a.used) - Number(b.used))
        || (b.sample.grade - a.sample.grade)
        || (a.sample.talentName || '').localeCompare(b.sample.talentName || '', 'vi')
    );

    let selectedKey = (groups.find(g => !g.used) || groups[0])?.key || null;

    const refreshSelection = () => {
        const pickedGroup = groups.find(g => g.key === selectedKey) || null;
        const picked = pickedGroup?.sample || null;
        const icBg = ui.el('Image_skill_bg');
        const icImg = ui.el('Image_skill');

        if (costList) {
            costList.innerHTML = '';
            costList.style.flexDirection = 'row';
            costList.style.alignItems = 'center';
        }

        if (picked) {
            setBg(icBg, qualityFrame(talentQuality(picked.grade)));
            setBg(icImg, talentSkillIconUrl(picked.talentCode, picked.grade));
            ui.text('Text_skill_name_select', `${picked.talentName} ${ROMAN[picked.grade] || ''}`);
            const warn = pickedGroup.used ? '\n(Tướng đã trang bị Thiên Phú loại này ở ô khác)' : '';
            ui.text('Text_describe', `${picked.description || `Thiên Phú ${picked.talentName} bậc ${ROMAN[picked.grade] || picked.grade}`}${warn}`);
            ui.text('Text_learn', pickedGroup.used ? 'Đã có' : 'Lĩnh Hội');
            ui.enable('Button_learn', !pickedGroup.used);

            if (costList && shardTpl) {
                const sh = shardTpl.cloneNode(true);
                sh.classList.remove('hvu-hide');
                sh.style.position = 'relative';
                sh.style.left = '';
                sh.style.bottom = '';
                const holder = sh.querySelector('[data-n="Panel_item"]');
                mountItem(holder, itemCell({
                    iconHtml: renderTalentIcon(picked.talentCode, picked.grade, 100),
                    quality: talentQuality(picked.grade),
                    count: `${pickedGroup.items.length}/1`,
                }));
                const nm = sh.querySelector('[data-n="Text_item_name"]');
                if (nm) {
                    nm.textContent = `${picked.talentName} ${ROMAN[picked.grade] || ''}`;
                    nm.style.color = '#4a280a';
                    nm.style.textShadow = 'none';
                    nm.style.fontSize = '15px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                }
                costList.appendChild(sh);
            }
        } else {
            setBg(icBg, qualityFrame(0));
            setBg(icImg, '');
            ui.text('Text_skill_name_select', 'Chưa có chip Thiên Phú');
            ui.text('Text_describe', 'Chưa có chip Thiên Phú rảnh trong túi. Mở Tiệm kỹ năng để mua chip Thiên Phú bậc I.');
            ui.text('Text_learn', 'Lĩnh Hội');
            ui.enable('Button_learn', false);
        }

        const descEl = ui.el('Text_describe');
        if (descEl) {
            descEl.style.color = '#4a280a';
            descEl.style.textShadow = 'none';
            descEl.style.whiteSpace = 'pre-wrap';
            descEl.style.lineHeight = '1.28';
        }
        const nameEl = ui.el('Text_skill_name_select');
        if (nameEl) { nameEl.style.color = '#7c2d12'; nameEl.style.textShadow = 'none'; }
    };

    if (list && skillTpl) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '6px 4px';
        list.style.padding = '6px 4px';

        if (!groups.length) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:100%;height:140px;justify-content:center;align-items:center;font-size:20px;color:#7a5b3a;text-shadow:none;text-align:center';
            empty.textContent = 'Chưa có chip Thiên Phú rảnh trong túi.\nBấm "Tiệm kỹ năng" để mua chip mới!';
            list.appendChild(empty);
        }

        groups.forEach(g => {
            const t = g.sample;
            const c = skillTpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.classList.add('hv-click', 'hvu-clickable');
            c.style.position = 'relative';
            c.style.left = '';
            c.style.bottom = '';
            c.style.flex = '0 0 144px';
            c.style.cursor = 'pointer';
            c.style.pointerEvents = 'auto';
            c.dataset.talRow = g.key;

            const q = (n) => c.querySelector(`[data-n="${n}"]`);
            setBg(q('Image_bg'), qualityFrame(talentQuality(t.grade)));
            const ic = q('Image_skill');
            setBg(ic, talentSkillIconUrl(t.talentCode, t.grade));
            if (ic) ic.style.filter = g.used ? 'grayscale(0.75) brightness(0.8)' : '';
            const sp = q('Image_special_lv');
            if (sp) {
                if (g.used) { sp.classList.remove('hvu-hide'); setBg(sp, uiTex('common_184.png')); }
                else sp.classList.add('hvu-hide');
            }
            const tp = q('Image_type_skill');
            if (tp) tp.classList.add('hvu-hide');

            // Nhãn số lượng ×N và bậc trên góc icon
            const badge = document.createElement('div');
            badge.style.cssText = 'position:absolute;right:18px;top:16px;padding:1px 6px;border-radius:6px;background:rgba(15,12,24,.86);border:1px solid #fbbf24;color:#fef08a;font:800 14px/1.2 HVBV-UTM,sans-serif;pointer-events:none;z-index:6';
            badge.textContent = `×${g.items.length}`;
            c.appendChild(badge);

            const lvBadge = document.createElement('div');
            lvBadge.style.cssText = 'position:absolute;left:20px;top:14px;font:800 18px/1 HVBV-UTM,sans-serif;color:#fff;text-shadow:-1.5px 0 #000,1.5px 0 #000,0 -1.5px #000,0 1.5px #000;pointer-events:none;z-index:6';
            lvBadge.textContent = ROMAN[t.grade] || String(t.grade);
            c.appendChild(lvBadge);

            const nm = q('Text_item_name');
            if (nm) {
                nm.textContent = `${t.talentName} ${ROMAN[t.grade] || ''}`;
                nm.style.width = '136px';
                nm.style.left = '4px';
                nm.style.justifyContent = 'center';
                nm.style.color = '#3f220a';
                nm.style.textShadow = 'none';
                nm.style.fontWeight = '700';
                nm.style.fontSize = '15px';
                nm.style.whiteSpace = 'nowrap';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
            }

            if (g.key === selectedKey) c.style.filter = 'drop-shadow(0 0 6px #fde047) drop-shadow(0 0 3px #f59e0b)';
            c.onclick = (ev) => {
                ev.stopPropagation();
                selectedKey = g.key;
                list.querySelectorAll('[data-tal-row]').forEach(x => {
                    x.style.filter = x.dataset.talRow === selectedKey
                        ? 'drop-shadow(0 0 6px #fde047) drop-shadow(0 0 3px #f59e0b)'
                        : '';
                });
                refreshSelection();
            };
            list.appendChild(c);
        });
    }

    ui.click('Button_learn', () => {
        const pickedGroup = groups.find(g => g.key === selectedKey);
        if (!pickedGroup) { showToast('Chưa có chip Thiên Phú rảnh trong túi.', true); return; }
        if (pickedGroup.used) { showToast(`Tướng đã trang bị [${pickedGroup.sample.talentName}] ở ô khác!`, true); return; }
        withActionLock(async () => {
            try {
                await GameApi.equipOriginalTalent(instanceId, slotState.slotIndex, pickedGroup.items[0].id);
                showToast(`Đã lĩnh hội [${pickedGroup.sample.talentName} ${ROMAN[pickedGroup.sample.grade] || ''}]!`);
                ui.close();
                if (onDone) await onDone();
            } catch (err) { showToast(err.message || 'Không trang bị được Thiên Phú', true); }
        });
    });

    refreshSelection();
}

// =====================================================================
// TAB 4: THỨC TỈNH (Panel_use_4 gốc + Chọn tiêu hao HVBV)
// =====================================================================
async function renderNativeStarTab(ui, instanceId, hero, progression, onHeroChanged, _onHeroDeleted, fxOverlay = null) {
    // Ẩn ngay các panel mẫu CSB trong lúc chờ awaken-preview để không bao giờ nháy chữ/thẻ mẫu
    ['Panel_expends', 'Panel_expends_high', 'Panel_star_now_high', 'Panel_star_next_high',
        'Panel_star_skill', 'Panel_skill_all_add', 'Text_star_go', 'Button_goto_star', 'Image_level_over']
        .forEach(n => ui.hide(n));
    ui.text('Text_star_power', fmt(progression?.computedStats?.combatPower || 0));
    ui.text('Text_skill_att', '');

    // Bám UIMyHero.showStar / drawStar / drawStarHeroNum / starUpRequest của Học Viện Bá Vương.
    let preview = await GameApi.getOriginalAwakenPreview(instanceId);
    // pickedByReq[i] = Set id đã đặt vào ô tiêu hao i (id tướng, hoặc 'item:<itemId>:<n>' cho Búp Bê)
    let pickedByReq = [];

    // UIMyHeroUp.initDatas: đúng sao; 0 = bản thể (đúng configid), 1..5 cùng hệ, -1 bất kỳ, còn lại = configid chỉ định.
    const matchesReq = (req, cand) => {
        if (cand.stars !== req.requiredStars) return false;
        if (req.matchKind === 'SELF') return Number(cand.originalHeroId) === Number(preview.originalHeroId);
        if (req.matchKind === 'SPECIFIC_HERO') return Number(cand.originalHeroId) === Number(req.targetValue);
        if (req.matchKind === 'SAME_RACE') return Number(cand.race) === Number(req.targetValue);
        return true; // ANY_RACE
    };
    // Búp Bê (TAB_Item ItemType 1023): đúng Star, cùng HeroRace (ô hệ) hoặc ô bất kỳ; không thay Bản Thể / tướng chỉ định.
    const dollEntries = (req) => {
        if (req.matchKind !== 'SAME_RACE' && req.matchKind !== 'ANY_RACE') return [];
        const out = [];
        (preview.itemCandidates || []).forEach(it => {
            if (it.stars !== req.requiredStars) return;
            if (req.matchKind === 'SAME_RACE' && Number(it.race) !== 0 && Number(it.race) !== Number(req.targetValue)) return;
            for (let i = 1; i <= Number(it.count || 0) && i <= 50; i++) {
                out.push({ instanceId: `item:${it.itemId}:${i}`, isItem: true, name: it.name, stars: it.stars, level: 0,
                    icon: `${ICON}Item/item_${it.icon || it.itemId}.png`, quality: Math.min(6, it.stars) });
            }
        });
        return out;
    };
    const allPickedIds = () => {
        const ids = [];
        pickedByReq.forEach(s => s.forEach(id => ids.push(id)));
        return ids;
    };

    // drawStar: ô trống tự đặt tướng chưa khóa, không ra trận/cộng hưởng, đúng sao:
    // ô bản thể / ô tướng chỉ định, và ô cùng hệ 3★.
    const autoFill = () => {
        pickedByReq = (preview.requirements || []).map(() => new Set());
        const used = new Set();
        (preview.requirements || []).forEach((req, i) => {
            const auto = req.matchKind === 'SELF' || req.matchKind === 'SPECIFIC_HERO'
                || (req.matchKind === 'SAME_RACE' && req.requiredStars === 3);
            if (!auto) return;
            for (const c of preview.candidates || []) {
                if (pickedByReq[i].size >= req.count) break;
                if (c.locked || c.deployed || c.inResonance || used.has(c.instanceId)) continue;
                if (!matchesReq(req, c)) continue;
                pickedByReq[i].add(c.instanceId);
                used.add(c.instanceId);
            }
        });
    };
    autoFill();

    const apply = () => {
        const p = state.data?.profile || {};
        ui.text('Text_star_power', fmt(progression?.computedStats?.combatPower || 0));
        ['Text_star_go', 'Button_goto_star', 'Panel_star_skill', 'Panel_skill_all_add'].forEach(n => ui.hide(n));

        if (!preview.canAwakenFurther) {
            // 13★ trở lên: gốc ẩn tab Thức Tỉnh, chuyển sang Giải Phóng (Button_next)
            ['Button_star_lv_up', 'Button_star_lv_cost', 'Panel_star_money'].forEach(n => ui.hide(n));
            ui.show('Image_level_over');
            ui.text('Text_level_over', preview.currentStars >= 13 ? 'Đã Thức Tỉnh tối đa — tiếp tục ở Giải Phóng' : 'Đã Thức Tỉnh tối đa');
            starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', preview.currentStars);
            ['Panel_star_next', 'Panel_star_next_high', 'Image_arrow', 'Panel_expends', 'Panel_expends_high'].forEach(n => ui.hide(n));
            return;
        }

        const reqs = preview.requirements || [];
        const soulCost = Number(preview.soulEssenceCost || 0);
        // drawStar: #u_Consume2 == 2 và #u_Consume1 == 3 → bố cục 4 ô (Panel_expends_high)
        const useHighExpends = soulCost > 0 && reqs.length === 3;
        const extraSlot = soulCost > 0 ? (useHighExpends ? 4 : 3) : 0;
        ui.show('Image_arrow');
        ui.show('Panel_expends', !useHighExpends);
        ui.show('Panel_expends_high', useHighExpends);
        ui.hide('Image_level_over');
        starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', preview.currentStars);
        starPanels(ui, 'Panel_star_next', 'Panel_star_next_high', preview.nextStars);
        ['Panel_star_now', 'Panel_star_next'].forEach(n => {
            const pEl = ui.el(n);
            if (pEl) pEl.style.filter = 'drop-shadow(0 1px 3px rgba(0,0,0,.95))';
        });

        // Cấp tối đa: TAB_ElevateStar[sao hiện tại].MaxLevel → [sao kế].MaxLevel
        ui.text('Text_level_des', 'Cấp tối đa:');
        ui.text('Text_level_now', String(preview.currentMaxLevel));
        ui.text('Text_level_next', String(preview.nextMaxLevel));

        // getSkillUp: 0 hoặc 4 kỹ năng đổi → "Tất cả kỹ năng"; còn lại hiện 1 kỹ năng now → next
        const ups = preview.skillUps || [];
        const skills = [...(hero.skills || []), ...(hero.extraSkills || [])];
        const showAllSkillAdd = ups.length === 4;
        const showSingleSkill = ups.length > 0 && ups.length !== 4;
        ui.show('Panel_skill_all_add', showAllSkillAdd);
        ui.show('Panel_star_skill', showSingleSkill);
        if (showAllSkillAdd) {
            const desEl = ui.text('Text_skill_des', 'Tất cả kỹ năng:');
            if (desEl) { desEl.style.left = '8px'; desEl.style.width = '130px'; desEl.style.fontSize = '18px'; desEl.style.whiteSpace = 'nowrap'; }
            const lvNowEl = ui.text('Text_skilllv_now', String(ups[0].now));
            if (lvNowEl) { lvNowEl.style.left = '144px'; lvNowEl.style.width = '30px'; lvNowEl.style.justifyContent = 'center'; }
            const lvNextEl = ui.text('Text_skilllv_next', String(ups[0].next));
            if (lvNextEl) { lvNextEl.style.left = '216px'; lvNextEl.style.width = '34px'; lvNextEl.style.justifyContent = 'center'; }
        } else if (showSingleSkill) {
            const up = ups[0];
            const sk = skills.find(s => Number(s.groupId) === Number(up.skillGroupId)) || skills[up.skillIndex - 1];
            const iconUrl = sk?.icon ? `${ICON}Skill/skill_${sk.icon}.png` : '';
            [['Image_skill_bg_now', up.now], ['Image_skill_bg_next', up.next]].forEach(([n, lv]) => {
                const bg = ui.el(n);
                if (!bg) return;
                setBg(bg.querySelector('[data-n="Image_star_skill_icon"]'), iconUrl);
                const t = bg.querySelector('[data-n="Text_star_skill_lv"]');
                if (t) t.textContent = String(lv);
                if (sk?.quality != null) setBg(bg, qualityFrame(sk.quality));
                bg.classList.add('hv-click');
                bg.onclick = (ev) => {
                    ev.stopPropagation();
                    if (sk) {
                        const row = (sk.levels || []).find(r => Number(r.values?.[4]) === Number(lv)) || (sk.levels || [])[0];
                        openNativeSkillTips({
                            name: row?.values?.[18] || sk.name || 'Kỹ năng',
                            level: lv,
                            icon: sk.icon,
                            quality: sk.quality,
                            description: row?.values?.[14] || sk.description || '',
                            active: Number(sk.type || row?.values?.[6] || 1) !== 2,
                        });
                    } else {
                        showToast(`Kỹ năng Lv.${lv}`);
                    }
                };
            });
        }

        // Xếp chồng động chuẩn UIMyHero.lua:2008-2041: chống đè nhau giữa Text_skill_att / Panel_star_skill / Panel_expends(_high) / Text_star_res / nút đáy
        const rawExplain = String(preview.explanation || '').trim();
        const explainText = (rawExplain && rawExplain !== '0') ? rawExplain : '';
        const attEl = ui.text('Text_skill_att', explainText);
        let cursorTop = showAllSkillAdd ? 654 : 684; // tọa độ Y (tính từ bottom=0) ngay dưới dòng Cấp tối đa / Tất cả kỹ năng
        if (attEl) {
            ui.show(attEl, Boolean(explainText));
            if (explainText) {
                attEl.classList.add('hvu-wrap');
                attEl.style.left = '14px';
                attEl.style.width = '252px';
                attEl.style.height = 'auto';
                attEl.style.fontSize = '15px';
                attEl.style.lineHeight = '1.25';
                attEl.style.whiteSpace = 'pre-line';
                const lineCount = explainText.split('\n').reduce((sum, s) => sum + Math.max(1, Math.ceil(s.length / 28)), 0);
                const attH = Math.max(24, lineCount * 20);
                attEl.style.bottom = `${cursorTop - attH}px`;
                cursorTop -= (attH + 8);
            }
        }
        const skillPanelEl = ui.el('Panel_star_skill');
        if (skillPanelEl && showSingleSkill) {
            const skH = 80;
            skillPanelEl.style.bottom = `${cursorTop - skH}px`;
            cursorTop -= (skH + 8);
        }
        const expEl = ui.el(useHighExpends ? 'Panel_expends_high' : 'Panel_expends');
        const expH = useHighExpends ? 228 : 132;
        if (expEl) {
            // Neo trên nút đáy (Panel_star_money bottom=304..342 hoặc Button_star_lv bottom=204..296)
            const minExpBottom = preview.hasItemCost ? 352 : 310;
            const targetExpBottom = Math.max(minExpBottom, cursorTop - expH);
            expEl.style.bottom = `${targetExpBottom}px`;
            expEl.style.zIndex = '6';
            cursorTop = targetExpBottom - 6;
        }
        const resEl = ui.text('Text_star_res', '(Hoàn trả 100% Vàng, Exp, Đá Tiến Bậc của phôi)');
        if (resEl) {
            resEl.classList.add('hvu-wrap');
            resEl.style.left = '14px';
            resEl.style.width = '252px';
            resEl.style.height = 'auto';
            resEl.style.fontSize = '13px';
            resEl.style.lineHeight = '1.22';
            const resBottom = Math.max(preview.hasItemCost ? 344 : 298, cursorTop - 34);
            resEl.style.bottom = `${resBottom}px`;
            // Giãn nền Image_star_left (top cố định ~814) bọc trọn cụm bên trái
            const leftBg = ui.el('Image_star_left');
            if (leftBg) {
                const bgBottom = Math.min(364, resBottom - 10);
                leftBg.style.bottom = `${bgBottom}px`;
                leftBg.style.height = `${Math.max(450, 814 - bgBottom)}px`;
            }
        }
        ['Text_expends_des', 'Text_expends_des2'].forEach(n => {
            const el = ui.text(n, 'Tiêu hao');
            if (el) { el.style.left = '12px'; el.style.width = '90px'; el.style.justifyContent = 'flex-start'; }
        });

        const ensureReddot = (host, on) => {
            if (!host) return;
            let dot = host.querySelector('.hv-aw-dot');
            if (!on) { if (dot) dot.remove(); return; }
            if (!dot) {
                dot = document.createElement('div');
                dot.className = 'hv-aw-dot';
                dot.style.cssText = 'position:absolute;top:2px;right:2px;width:16px;height:16px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 1px 4px rgba(0,0,0,.6);z-index:12;pointer-events:none';
                host.appendChild(dot);
            }
        };

        const hostExpendsName = useHighExpends ? 'Panel_expends_high' : 'Panel_expends';
        const maxSlots = useHighExpends ? 4 : 3;
        for (let k = 1; k <= maxSlots; k++) {
            const box = [...ui.all(`Panel_usehero_${k}`)].find(e => e.closest(`[data-n="${hostExpendsName}"]`));
            if (!box) continue;
            const q = (n) => box.querySelector(`[data-n="${n}"]`);
            const req = reqs[k - 1];
            if (k === extraSlot && !req) {
                // "高级消耗": ô vật phẩm u_Consume2[2] ở ô cuối, bấm xem nguồn nhận & báo đỏ khi thiếu
                box.classList.remove('hvu-hide');
                ['Image_expends_special_lv', 'Panel_expends_star', 'Panel_expends_star_high', 'Text_usehero_name'].forEach(n => q(n)?.classList.add('hvu-hide'));
                ensureReddot(box, false);
                setBg(q('Image_expends_bg'), qualityFrame(5));
                const ic = q('Image_expends_icon');
                setBg(ic, `${ICON}Item/item_${preview.soulEssenceItemId || 1032}.png`);
                const own = Number(preview.soulEssenceOwned || 0);
                if (ic) ic.style.filter = own < soulCost ? 'grayscale(1)' : '';
                const num = q('Text_expends_num');
                if (num) {
                    num.textContent = `${own}/${soulCost}`;
                    num.style.color = own >= soulCost ? '#00ff05' : '#ff6b6b';
                }
                box.classList.add('hv-click');
                box.title = 'Đá Tẩy Luyện / Tinh Hồn Thức Tỉnh (1032) — nhận qua sự kiện, Tháp & Cửa Hàng';
                box.onclick = (ev) => {
                    ev.stopPropagation();
                    showToast(`Tinh Hồn Thức Tỉnh (#${preview.soulEssenceItemId || 1032}): đang có ${fmt(own)}/${fmt(soulCost)}`);
                };
                continue;
            }
            box.classList.toggle('hvu-hide', !req);
            if (!req) { ensureReddot(box, false); continue; }
            const picked = pickedByReq[k - 1] || new Set();
            // Icon: ô trống = đầu tướng yêu cầu (bản thể/chỉ định) hoặc herohead_0, xám; đã đặt = đầu phôi đầu tiên.
            let iconUrl = (req.matchKind === 'SELF' || req.matchKind === 'SPECIFIC_HERO')
                ? headUrl(req.targetModelId || (req.matchKind === 'SELF' ? hero.modelId : ''))
                : `${ICON}HeroHead/herohead_0.png`;
            const first = [...picked][0];
            if (first != null) {
                if (typeof first === 'string') {
                    const itemId = Number(String(first).split(':')[1]);
                    const it = (preview.itemCandidates || []).find(x => Number(x.itemId) === itemId);
                    iconUrl = `${ICON}Item/item_${it?.icon || itemId}.png`;
                } else {
                    const c = (preview.candidates || []).find(x => x.instanceId === first);
                    if (c?.modelId) iconUrl = headUrl(c.modelId);
                }
            }
            const iconEl = q('Image_expends_icon');
            setBg(iconEl, iconUrl);
            if (iconEl) iconEl.style.filter = picked.size === 0 ? 'grayscale(1)' : '';
            setBg(q('Image_expends_bg'), qualityFrame(req.quality || 0));
            const sp = q('Image_expends_special_lv');
            if (sp) {
                const raceKey = req.matchKind === 'SAME_RACE' ? req.targetValue
                    : req.matchKind === 'ANY_RACE' ? 6 : (req.matchKind === 'SELF' ? hero.race : null);
                const tex = raceKey === 6 ? 'common_32.png' : RACE_ICONS[raceKey];
                sp.classList.toggle('hvu-hide', !tex);
                if (tex) setBg(sp, uiTex(tex));
            }
            const num = q('Text_expends_num');
            if (num) {
                num.textContent = `${picked.size}/${req.count}`;
                num.style.color = picked.size >= req.count ? '#00ff05' : '#ff6b6b';
            }
            const nm = q('Text_usehero_name');
            if (nm) {
                // Gỡ hvu-hide phòng trường hợp ô vừa được dùng cho Bleach (1032) trước đó!
                nm.classList.remove('hvu-hide');
                const labelName = (req.matchKind === 'SELF') ? (preview.heroName || '')
                    : (req.matchKind === 'SPECIFIC_HERO') ? String(req.label || '').replace(/\s*\(\d+★\)$/, '') : '';
                nm.textContent = labelName;
                nm.style.display = labelName ? 'block' : 'none';
                nm.style.left = '1px';
                nm.style.width = '94px';
                nm.style.textAlign = 'center';
                nm.style.fontSize = '15px';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
                nm.style.whiteSpace = 'nowrap';
            }
            setOriginalStars(q('Panel_expends_star'), q('Panel_expends_star_high'), req.requiredStars);
            const usedOtherForDot = new Set();
            pickedByReq.forEach((s, idx) => { if (idx !== k - 1) s.forEach(id => usedOtherForDot.add(id)); });
            const availFree = (preview.candidates || []).filter(c => !c.locked && !c.deployed && !c.inResonance && matchesReq(req, c) && !usedOtherForDot.has(c.instanceId)).length
                + dollEntries(req).filter(c => !usedOtherForDot.has(c.instanceId)).length;
            ensureReddot(box, picked.size < req.count && availFree >= (req.count - picked.size));
            box.classList.add('hv-click');
            box.onclick = (ev) => {
                ev.stopPropagation();
                // UIMyHeroUp.heroIsInHaveTabs: bỏ tướng đã đặt ở ô khác và chính tướng đang thức tỉnh
                const usedOther = new Set();
                pickedByReq.forEach((s, idx) => { if (idx !== k - 1) s.forEach(id => usedOther.add(id)); });
                const heroes = (preview.candidates || [])
                    .filter(c => matchesReq(req, c) && !usedOther.has(c.instanceId))
                    .sort((a, b) => (Number(a.locked) - Number(b.locked)) || (a.level - b.level)
                        || (a.originalHeroId - b.originalHeroId) || (a.instanceId - b.instanceId));
                const dolls = dollEntries(req).filter(c => !usedOther.has(c.instanceId));
                openNativeFodderPicker(req, [...dolls, ...heroes], picked, () => apply(), {
                    allCandidates: preview.candidates || [],
                    sourceHeroId: req.matchKind === 'SPECIFIC_HERO' ? req.targetValue : preview.originalHeroId,
                });
            };
        }

        // Panel_star_money: u_Consume2[1] (Đá Tiến Bậc, icon item_1001)
        const stoneCost = Number(preview.breakthroughStoneCost || 0);
        ui.show('Panel_star_money', !!preview.hasItemCost);
        if (preview.hasItemCost) {
            const ic = ui.el('Image_star_itemexp');
            if (ic) { ic.innerHTML = ''; setBg(ic, `${ICON}Item/item_1001.png`); }
            const ownStone = Number(preview.breakthroughStoneOwned ?? p.breakthroughStones ?? 0);
            ui.text('Text_star_itemexp_num', `${fmtCompact(ownStone)}/${fmtCompact(stoneCost)}`);
            const numEl = ui.el('Text_star_itemexp_num');
            if (numEl) numEl.style.color = ownStone >= stoneCost ? '#00ff05' : '#ff6b6b';
        }
        // Có vật phẩm tiêu hao → Button_star_lv_cost ("Thức Tỉnh"), không có → Button_star_lv_up
        const btnName = preview.hasItemCost ? 'Button_star_lv_cost' : 'Button_star_lv_up';
        ui.show('Button_star_lv_cost', !!preview.hasItemCost);
        ui.show('Button_star_lv_up', !preview.hasItemCost);
        ui.text('Text_star_lv_cost', 'Thức Tỉnh');
        ui.text('Text_star_lv_up', 'Thức Tỉnh');
        // u_NeedStar (10★–12★): starlvlimit = -2 → nút xám, bấm hiện TAB_Describe 2831/2832/2833
        const gate = preview.starGate || { met: true };
        const btnEl = ui.el(btnName);
        if (btnEl) btnEl.style.filter = gate.met ? '' : 'grayscale(1)';
        const ownStoneCheck = Number(preview.breakthroughStoneOwned ?? p.breakthroughStones ?? 0);
        const readyNow = Boolean(gate.met)
            && ownStoneCheck >= stoneCost
            && Number(preview.soulEssenceOwned || 0) >= soulCost
            && reqs.every((r, i) => (pickedByReq[i]?.size || 0) >= r.count);
        ensureReddot(btnEl, readyNow);

        ui.click(btnName, () => withActionLock(async () => {
            if (!gate.met) { showToast(gate.text, true); return; }
            // starUpRequest: kiểm tra vật phẩm (u_Consume2) trước, rồi đủ phôi từng ô (TAB_Describe 271)
            const ownStone = Number(preview.breakthroughStoneOwned ?? 0);
            if (stoneCost > 0 && ownStone < stoneCost) { showToast('Không đủ Đá Tiến Bậc', true); return; }
            if (soulCost > 0 && Number(preview.soulEssenceOwned || 0) < soulCost) {
                showToast(`Không đủ vật phẩm Thức Tỉnh (${preview.soulEssenceOwned || 0}/${soulCost})`, true);
                return;
            }
            const short = reqs.some((r, i) => (pickedByReq[i]?.size || 0) < r.count);
            if (short) { showToast('Vui lòng chọn phí Thức Tỉnh', true); return; }
            const allIds = allPickedIds();
            const pickedIds = allIds.filter(id => typeof id !== 'string');
            const pickedItemIds = allIds.filter(id => typeof id === 'string').map(id => Number(String(id).split(':')[1]));
            try {
                const beforeStars = preview.currentStars;
                const beforeProg = progression;
                const beforeSkillUps = preview.skillUps || [];
                const res = await GameApi.awakenOriginalHero(instanceId, pickedIds, pickedItemIds);
                fxOverlay?.play(41, 360, 740, { anim: 'animation_1', scale: 1.0, z: 10 });
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                const afterProg = await GameApi.getOriginalHeroInstanceProgression(instanceId);
                progression = afterProg;
                preview = await GameApi.getOriginalAwakenPreview(instanceId);
                autoFill();
                if (onHeroChanged) await onHeroChanged();
                apply();
                openNativeStarUpResult(hero, beforeStars, res.newStars, beforeProg, afterProg, beforeSkillUps);
            } catch (err) { showToast(err.message || 'Thức tỉnh thất bại', true); }
        }));
    };

    apply();
}

// =====================================================================
// TAB 5: BẢO KHÍ (Panel_treasure gốc + UIMyHeroTreasureList / UITipsTreasure / UIMyHeroTreasureAdd)
// =====================================================================
async function renderNativeTreasureTab(ui, instanceId, _hero, onHeroChanged, fxOverlay = null) {
    let data = await GameApi.getOriginalHeroLoadout(instanceId);

    const apply = () => {
        ['Image_suit_light', 'Image_suit_bg', 'Panel_suit_effect', 'Image_tre_suit', 'Button_tre_shop']
            .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

        const mine = data.equippedRelics || [];
        const free = data.availableRelics || [];

        const reload = async (slotEl = null) => {
            data = await GameApi.getOriginalHeroLoadout(instanceId);
            apply();
            if (slotEl) {
                const [cx, cy] = centerOf(ui, slotEl, 180, 620);
                fxOverlay?.play(19, cx, cy, { anim: 'animation', scale: 0.85, z: 9 });
            }
            await refreshState();
            if (onHeroChanged) await onHeroChanged();
        };

        RELIC_SLOTS.forEach((slot, i) => {
            const p = ui.el(`Panel_treasure_${i + 1}`);
            if (!p) return;
            const q = (n) => p.querySelector(`[data-n="${n}"]`);
            const inherited = (data.inheritedRelicSlots || []).includes(slot);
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
            markInherited(p, inherited, Boolean(r));
            p.classList.add('hv-click');
            p.style.filter = !r && !inherited && free.some(x => x.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
            p.title = r ? `${r.originalName || `${r.setName} • ${r.slotName}`} [${r.gradeName}] ${r.stars}★${r.subStatText ? ` (${r.subStatText})` : ''}` : inherited ? 'Đang kế thừa' : 'Chạm để mặc Bảo Khí';
            p.onclick = (ev) => {
                ev.stopPropagation();
                openRelicSlot(instanceId, data, slot, () => reload(p));
            };
        });

        ui.show('Button_tre_preview');
        ui.text('Text_tre_preview', 'Tổng cộng dồn');
        ui.click('Button_tre_preview', () => openNativeTreasureAdd(mine, data.activeRelicSetBonuses || []));
        ui.show('Button_rule');
        ui.click('Button_rule', () => openRuleModal({ title: 'Quy tắc Bảo Khí', sections: TREASURE_RULES }));

        const setBtnText = (btn, t) => { const b = ui.el(btn); const e = b && b.querySelector('.hvu-text'); if (e) e.textContent = t; };
        const allInherited = (data.inheritedRelicSlots || []).length === RELIC_SLOTS.length;
        ui.show('Button_tre_list', !allInherited);
        ui.show('Button_tre_get', !allInherited);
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
                fxOverlay?.play(41, 180, 620, { anim: 'animation_1', scale: 0.72, z: 9 });
                await refreshState();
                if (onHeroChanged) await onHeroChanged();
                showToast('Đã mặc nhanh Bảo Khí!');
            } catch (err) { showToast(err.message || 'Không mặc nhanh được Bảo Khí', true); }
        }));
    };

    apply();
}

// =====================================================================
// TAB 6: GIẢI PHÓNG 13★ → 23★ CHUẨN APK (E1 & F12 — Panel_next / UIMyHeroNextRasie / UIMyHeroNextUp / UIMyHeroNextSelect)
// =====================================================================
const FIRE_SHORT_LABELS = ['Nhật Vựng', 'Nguyệt Ảnh', 'Tinh Hải', 'Thần Diệm'];
const LIBERATION_RULE_105_SECTIONS = [
    {
        heading: 'Giải Phóng Linh Hồn (TAB_Rule 105)',
        lines: [
            '1. Anh hùng đạt 13 sao mở tính năng Giải Phóng Linh Hồn (mốc Cộng Hưởng gốc: Lv.360 mở cảnh giới Linh Nguyệt 18★, Lv.390 mở cảnh giới Linh Nhật 23★).',
            '2. Thông qua mở khóa 4 Hồn Hỏa, anh hùng tăng mạnh tăng trưởng HP và Công; vào cảnh giới Linh Nguyệt (18★) mở khóa 2 tư thế Vạn Giải và Quy Nhận / Thể Hoàn Hảo để chọn một dùng trong trận; vào cảnh giới Linh Nhật (23★) tiếp tục cường hóa tư thế đã chọn.',
            '3. Anh hùng đã mở Giải Phóng Linh Hồn có thể tiến hành giải ước cao cấp và chuyển đổi khế ước; vật liệu hoàn trả tính theo tiến độ Giải Phóng hiện tại.',
        ],
    },
];

async function renderNativeLiberationTab(ui, instanceId, hero, onHeroChanged, fxOverlay = null) {
    let data = await GameApi.getOriginalHeroNextStar(instanceId);

    const apply = () => {
        fxOverlay?.clearPrefix('tab:lib:');
        ui.show('Panel_next_info', true);
        ui.show('Panel_next_btn', true);
        ui.text('Text_next_zhanli_num', fmt(data.stats?.combatPower || 0));

        // Hiển thị biểu tượng sao gốc UIMyHero.drawNextStar: 13–17★ (star_3 "3") → 18–22★ (common_395) → 23★ (common_398)
        const oldStar = ui.el('Panel_star_old');
        const newStar = ui.el('Panel_star_new');
        const oldLv = oldStar?.querySelector('[data-n="Text_star_lv"]');
        const newLv = newStar?.querySelector('[data-n="Text_star_lv"]');
        const tierTex = (st) => (st >= 23 ? 'common_398.png' : st >= 18 ? 'common_395.png' : 'star_3.png');
        const cur = Number(data.currentStars || 1);
        const nxt = data.maxed ? cur : (cur < 18 ? 18 : 23);
        const oldImg = oldStar?.querySelector('[data-n="Image_star"]');
        const newImg = newStar?.querySelector('[data-n="Image_star"]');
        if (oldImg) setBg(oldImg, uiTex(cur < 10 ? (cur >= 6 ? 'star_2.png' : 'star_1.png') : tierTex(cur)));
        if (newImg) setBg(newImg, uiTex(tierTex(nxt)));
        if (oldLv) {
            oldLv.textContent = cur >= 18 ? '' : (cur >= 13 ? '3' : String(cur));
            oldLv.classList.toggle('hvu-hide', cur >= 18);
        }
        if (newLv) {
            newLv.textContent = nxt === 13 ? '3' : '';
            newLv.classList.toggle('hvu-hide', nxt !== 13);
        }
        if (oldStar) oldStar.title = `Hiện tại: ${data.currentStars}★ (${data.realmName})`;
        if (newStar) newStar.title = `Cảnh giới kế tiếp: ${data.nextRealmName} (Trần cấp ${data.maxLevel})`;

        // Căn chuẩn la bàn Giải Phóng + nền tối trái + 4 tâm vòng Hồn Hỏa
        const nextInfo = ui.el('Panel_next_info');
        if (nextInfo && !nextInfo.dataset.compassShifted) {
            nextInfo.dataset.compassShifted = '1';
            const nextLeft = nextInfo.querySelector('[data-n="Image_next_left"]');
            if (nextLeft) {
                nextLeft.style.left = '0px';
                nextLeft.style.width = '348px';
            }
            const nextBg = nextInfo.querySelector('[data-n="Image_next_bg"]');
            if (nextBg) {
                nextBg.style.left = '8px';
                nextBg.style.bottom = '452px';
                nextBg.style.transform = 'scale(0.85)';
                nextBg.style.transformOrigin = 'left center';
            }
            const nextRule = nextInfo.querySelector('[data-n="Button_rule"]');
            if (nextRule) {
                nextRule.style.left = '16px';
                nextRule.style.bottom = '416px';
                nextRule.style.width = '46px';
                nextRule.style.height = '46px';
            }
        }

        const nextRuleBtn = nextInfo?.querySelector('[data-n="Button_rule"]');
        if (nextRuleBtn) {
            nextRuleBtn.classList.add('hv-click', 'hvu-clickable');
            nextRuleBtn.style.pointerEvents = 'auto';
            nextRuleBtn.style.cursor = 'pointer';
            nextRuleBtn.style.zIndex = '20';
            nextRuleBtn.onclick = (ev) => {
                ev.stopPropagation();
                openRuleModal({
                    title: 'Quy Tắc Giải Phóng Linh Hồn',
                    sections: LIBERATION_RULE_105_SECTIONS,
                });
            };
        }

        const FIRE_CENTERS = [
            [111.5, 278.5],
            [286.0, 278.5],
            [111.5, 108.0],
            [286.0, 108.0],
        ];
        const steps = data.steps || [];
        for (let i = 1; i <= 4; i++) {
            const step = steps[i - 1] || { stepIndex: i, name: FIRE_SHORT_LABELS[i - 1], unlocked: false, current: false };
            const lit = Boolean(step.unlocked);
            const label = FIRE_SHORT_LABELS[i - 1];
            const txt = ui.el(`Text_fire_${i}`);
            if (txt) {
                txt.textContent = lit ? `✦ ${label}` : label;
                txt.style.color = lit ? '#ffe66d' : '#f1f5f9';
                txt.style.fontSize = '16px';
                txt.style.left = '0px';
                txt.style.width = '115px';
                txt.style.justifyContent = 'center';
                txt.style.textAlign = 'center';
            }
            const eff = ui.el(`Panel_fire_effect_${i}`);
            const line = ui.el(`Image_next_line_${i}`);
            const [cx, cy] = FIRE_CENTERS[i - 1];
            if (eff) {
                eff.innerHTML = '';
                eff.style.left = `${cx - 40}px`;
                eff.style.bottom = `${cy - 40}px`;
                eff.style.width = '80px';
                eff.style.height = '80px';
                eff.classList.add('hv-click', 'hvu-clickable');
                eff.style.pointerEvents = 'auto';
                eff.style.display = 'flex';
                eff.style.alignItems = 'center';
                eff.style.justifyContent = 'center';
                const orb = document.createElement('div');
                orb.style.cssText = lit
                    ? 'width:74px;height:74px;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;background:radial-gradient(circle,#fff6b7 0%,#ff9f1c 48%,rgba(220,38,38,.85) 88%,transparent 100%);box-shadow:0 0 18px #ffb703,inset 0 0 10px #fff;color:#2b0e02;font:900 13px/1.1 HVBV-UTM,sans-serif;text-shadow:0 1px 0 rgba(255,255,255,.7);cursor:pointer'
                    : `width:72px;height:72px;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;background:radial-gradient(circle,rgba(78,100,138,.78) 0%,rgba(24,33,52,.92) 86%);border:2px solid ${step.current ? '#fbbf24' : '#94a3b8'};box-shadow:${step.current ? '0 0 14px rgba(251,191,36,.7)' : 'inset 0 0 8px rgba(0,0,0,.6)'};color:#e2e8f0;font:800 13px/1.15 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;cursor:pointer`;
                orb.innerHTML = lit
                    ? `<span style="font-size:20px">🔥</span><span>${step.toStar || ''}★</span>`
                    : (step.current
                        ? `<span style="font-size:18px">✦</span><span>Mở</span>`
                        : (data.eligible
                            ? `<span style="font-size:16px">🔒</span><span>B${i}</span>`
                            : `<span style="font-size:16px">🔒</span><span>13★</span>`));
                eff.appendChild(orb);
            }
            const onTapFire = (ev) => {
                ev.stopPropagation();
                if (!data.eligible) {
                    showToast('Tướng cần đạt tối thiểu 13★ (qua tab Thức Tỉnh) mới mở Giải Phóng 13★ → 23★.', true);
                    return;
                }
                if (lit) {
                    showToast(`${step.name} (${step.toStar}★): Đã mở khóa — ${step.explain || 'Tăng trưởng +10%'}`);
                    return;
                }
                openNextStarRaisePopup({
                    instanceId,
                    status: data,
                    step,
                    onAdvanced: async (res) => {
                        data = res.status || await GameApi.getOriginalHeroNextStar(instanceId);
                        const [fxX, fxY] = centerOf(ui, eff, 180, 640);
                        fxOverlay?.play(41, fxX, fxY, { anim: 'animation_1', scale: 0.72, z: 10 });
                        apply();
                        if (onHeroChanged) await onHeroChanged();
                    },
                });
            };
            if (eff) { eff.onclick = onTapFire; eff.title = `${step.name || label} — ${step.explain || ''}`; }
            if (line) {
                line.classList.add('hv-click', 'hvu-clickable');
                line.style.pointerEvents = 'auto';
                line.onclick = onTapFire;
            }
        }

        // Bảng tóm tắt Giải Phóng 13★ → 23★ (góc dưới Panel_next_info)
        let summary = ui.root.querySelector('.oht-lib-summary');
        const infoHost = ui.el('Panel_next_info');
        if (!summary && infoHost) {
            summary = document.createElement('div');
            summary.className = 'hvu oht-box oht-lib-summary';
            summary.style.cssText = 'left:20px;bottom:308px;width:324px;padding:7px 10px;border-radius:8px;background:rgba(15,10,28,.85);border:1px solid rgba(251,191,36,.52);color:#f8fafc;font:700 14px/1.35 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;white-space:normal';
            infoHost.appendChild(summary);
        }
        syncHeroShapeBadge(ui, {
            instanceId,
            status: data,
            onChanged: async (updated) => {
                data = updated;
                apply();
                if (onHeroChanged) await onHeroChanged();
            },
        });
        if (summary) {
            const activeShape = (data.availableShapes || []).find(s => s.selected) || (data.availableShapes || [])[0] || null;
            summary.innerHTML =
                `<div style="color:#ffd336">Cảnh giới: ${escapeHtml(data.realmName)} (${data.currentStars}/${data.maxStars}★ • Hồn Hỏa ${data.litCount}/4)</div>`
                + `<div>Trần cấp: <span style="color:#4ade80">Lv.${data.maxLevel}</span> • Giai đoạn ${data.stage}/2</div>`
                + `<div style="opacity:.88;font-size:13px">Cộng Hưởng tham chiếu: Lv.${data.resonanceLevel}/${data.requiredResonanceLevel}</div>`
                + (activeShape
                    ? `<button type="button" class="oht-shape-btn" style="margin-top:6px;width:100%;padding:5px 10px;border-radius:8px;border:1px solid #fde047;background:linear-gradient(180deg,#b45309,#78350f);color:#fff6d6;font:800 13.5px HVBV-UTM,sans-serif;cursor:pointer;pointer-events:auto">✦ Hình thái: ${escapeHtml(activeShape.name)} (Đổi)</button>`
                    : '');
            const shapeBtn = summary.querySelector('.oht-shape-btn');
            if (shapeBtn) {
                shapeBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    openNextStarShapePopup({
                        instanceId,
                        status: data,
                        onChanged: async (updated) => {
                            data = updated;
                            apply();
                            if (onHeroChanged) await onHeroChanged();
                        },
                    });
                };
            }
        }

        // Khu nút dưới Panel_next_btn: đủ 4/4 Hồn Hỏa (17★ hoặc 22★) hiện nút Giải Phóng đột phá 18★/23★ + mở UIMyHeroNextUp
        const btnGet = ui.el('Button_next_get');
        const imgUnlock = ui.el('Image_next_unlock');
        if (data.readyToLiberate) {
            if (btnGet) {
                btnGet.classList.remove('hvu-hide');
                const t = btnGet.querySelector('[data-n="Text_next_get"]');
                if (t) { t.textContent = 'Giải Phóng'; t.style.fontSize = '28px'; t.style.width = '220px'; }
                ui.click('Button_next_get', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.breakthroughOriginalNextStar(instanceId);
                        data = res.status || await GameApi.getOriginalHeroNextStar(instanceId);
                        playLevelUpSfx(true);
                        playHeroVoice(hero);
                        fxOverlay?.play(41, 360, 680, { anim: 'animation_1', scale: 1.05, z: 10 });
                        apply();
                        await refreshState();
                        if (onHeroChanged) await onHeroChanged();
                        await openNextStarUpPopup({
                            heroName: data.heroName,
                            modelId: data.modelId,
                            beforeStats: res.beforeStats,
                            afterStats: res.afterStats,
                            newlyUnlockedRunes: res.newlyUnlockedRunes,
                            availableShapes: data.availableShapes || [],
                        });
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
                const nextBtnHost = ui.el('Panel_next_btn');
                if (nextBtnHost) nextBtnHost.style.left = '0px';
                imgUnlock.style.left = '126px';
                imgUnlock.style.bottom = '14px';
                imgUnlock.style.width = '468px';
                imgUnlock.style.height = '44px';
                imgUnlock.style.backgroundImage = 'none';
                imgUnlock.style.background = 'rgba(14,10,28,.86)';
                imgUnlock.style.border = '1px solid rgba(255,214,120,.58)';
                imgUnlock.style.borderRadius = '14px';
                const t = imgUnlock.querySelector('[data-n="Text_next_unlock"]');
                if (t) {
                    t.textContent = data.message || `Thắp sáng đủ 4 Hồn Hỏa để đột phá ${data.nextRealmName}`;
                    t.style.left = '12px';
                    t.style.bottom = '4px';
                    t.style.width = '444px';
                    t.style.height = '36px';
                    t.style.justifyContent = 'center';
                    t.style.fontSize = '16px';
                    t.style.color = '#ffe873';
                }
            }
        }

        // Hiệu ứng Spine Hồn Hỏa gốc UIMyHero.lua:4393-4435
        if (fxOverlay) {
            requestAnimationFrame(() => {
                for (let i = 1; i <= 4; i++) {
                    const step = steps[i - 1] || {};
                    const effEl = ui.el(`Panel_fire_effect_${i}`);
                    if (!effEl) continue;
                    const [cx, cy] = centerOf(ui, effEl);
                    if (step.unlocked) {
                        fxOverlay.play(247, cx, cy, { anim: data.stage >= 2 ? 'animation_1' : 'animation_2', loop: true, scale: 0.72, z: 6, tag: `tab:lib:fire:${i}` });
                    } else if (step.current) {
                        fxOverlay.play(49, cx, cy, { anim: 'animation', loop: true, scale: 0.62, z: 6, tag: `tab:lib:next:${i}` });
                    }
                }
                if (data.readyToLiberate && btnGet) {
                    const [bx, by] = centerOf(ui, btnGet, 360, 96);
                    fxOverlay.play(248, bx, by, { anim: 'animation', loop: true, scale: 0.85, z: 7, tag: 'tab:lib:btn' });
                }
            });
        }
    };

    apply();
}
