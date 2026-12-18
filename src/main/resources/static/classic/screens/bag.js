// Module app/hvbv-bag-ui.js — Túi Đồ (UIBag), popup Vật phẩm (UITipsItem), popup Ấn Ký (UITipsRunes)
// và Tiệm Kỹ Năng (UIShopCentre › trang Kỹ năng) theo bản gốc HVBV (gói UI cục bộ).
// Ô Trang bị / Bảo Khí / Mảnh / Vật phẩm thường: chuyển lệnh bấm sang ô cũ (dựng ẩn bên dưới) để giữ nguyên hành vi.

import { GameApi } from '../core/api.js';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon, renderTalentIcon } from '../engine/icons.js';
import { growKeepTop, hasHvbvUi, itemCell, mountHvbvScreen, mountItem, openHvbvScreen, stackPanel, uiTex } from '../engine/csb-ui.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openShopBuyModal } from '../core/confirm.js';
import { openHvbvRuneCompose, openHvbvRuneList, openHvbvRuneRecast, sigilQuality } from './sigil.js';
import { talentQuality } from './talent.js';
import { cardCell, openBulkResolveDuelCardsPopup, openDuelCardTipsPopup } from './dueldisk.js';

export { hasHvbvUi };

const ROMAN = ['', 'I', 'II', 'III', 'IV'];
const RELIC_QUALITY = { COMMON: 1, RARE: 2, EPIC: 3, LEGENDARY: 5, PERFECT: 6 };
const QUALITY_TEXT = ['#ffffff', '#4ade80', '#38bdf8', '#c084fc', '#fb923c', '#f87171', '#facc15'];
// Khớp G_ItemAll:icon trong APK: chỉ thẻ tướng / mảnh tướng (ItemType 5001/5002) dùng HeroHead/herohead_<icon>.png; các vật phẩm khác (kể cả icon 1402101..1710100) dùng Item/item_<icon>.png
function originalItemIconUrl(it) {
    const iconId = Number(it?.icon || it?.itemId || 0);
    const type = Number(it?.itemType || 0);
    if (type === 5001 || type === 5002) {
        return `/classic-game/res/icon/HeroHead/herohead_${iconId}.png`;
    }
    return `/classic-game/res/icon/Item/item_${iconId}.png`;
}
// Tab túi gốc chuẩn UIBag.csb (7 tab đủ: Đạo Cụ, Trang Bị, Mảnh, Ấn Ký, Thiên Phú, Bảo Khí, Duel Disk/Thẻ)
const BAG_TABS = [
    { btn: 'Button_type_2', tab: 'items', label: 'Đạo Cụ' },
    { btn: 'Button_type_1', tab: 'equipment', label: 'Trang Bị' },
    { btn: 'Button_type_3', tab: 'shards', label: 'Mảnh' },
    { btn: 'Button_type_4', tab: 'sigils', label: 'Ấn Ký' },
    { btn: 'Button_type_7', tab: 'talents', label: 'Thiên Phú' },
    { btn: 'Button_type_5', tab: 'relics', label: 'Bảo Khí' },
    { btn: 'Button_type_6', tab: 'dueldisk', label: 'Duel Disk' },
];

let bagHooks = null;
/** Vẽ lại Túi Đồ (nếu đang mở) sau khi một thao tác trong popup làm đổi dữ liệu. */
function rerenderBag() {
    const m = document.getElementById('inventoryModal');
    if (bagHooks && typeof bagHooks.rerender === 'function' && m && m.style.display !== 'none') bagHooks.rerender();
}

function srcOf(html) {
    const m = /src="([^"]+)"/.exec(html || '');
    return m ? m[1] : null;
}

function chipCell(code, grade, count) {
    return itemCell({ iconHtml: renderTalentIcon(code, grade, 100), quality: talentQuality(grade), count });
}

function talentGroups() {
    const m = new Map();
    (state.data?.talentItems || []).filter(t => !t.equippedHeroId && !t.equippedOriginalHeroInstanceId).forEach(t => {
        const k = `${t.talentCode}|${t.grade}`;
        if (!m.has(k)) m.set(k, { key: k, sample: t, items: [] });
        m.get(k).items.push(t);
    });
    return [...m.values()].sort((a, b) => (b.sample.grade - a.sample.grade) || a.sample.name.localeCompare(b.sample.name, 'vi'));
}

// ------------------------------------------------------------------ Túi Đồ (UIBag)
/**
 * Dựng Túi Đồ gốc phủ lên khung Túi Đồ (giữa thanh trên / thanh dưới). Nội dung cũ vẫn được dựng ẩn bên dưới
 * để chuyển lệnh bấm (giữ nguyên hành vi Trang bị / Bảo Khí / Mảnh / Vật phẩm).
 * @param {{onSwitchTab:(tab:string)=>void, openQuickMerge:Function, openSkillShop:Function, openCraftSigil:Function}} hooks
 */
export async function renderHvbvBag(hooks) {
    const sheet = document.querySelector('#inventoryModal .hv-bag-sheet');
    if (!sheet) return;
    bagHooks = hooks;
    const ui = await mountHvbvScreen('UIBag', sheet, { y0: 128, y1: 1140 });
    const tab = state.inventoryTab || 'items';

    ['Image_18add', 'Button_tre_get', 'Image_arrows_1', 'Image_arrows_2'].forEach(n => ui.hide(n));
    const tabW = 92;
    BAG_TABS.forEach(t => {
        const b = ui.el(t.btn);
        if (!b) return;
        b.classList.remove('hvu-hide');
        b.style.width = `${tabW}px`;
        b.style.flex = `0 0 ${tabW}px`;
        const txt = b.querySelector('[data-n="Text_name"]');
        if (txt) {
            txt.textContent = t.label;
            txt.style.color = t.tab === tab ? '#ffe873' : '#ffffff';
            txt.style.fontSize = t.label.length >= 9 ? '15.5px' : '17px';
            txt.style.left = '0px';
            txt.style.width = `${tabW}px`;
            txt.style.justifyContent = 'center';
        }
        b.style.backgroundImage = `url('${uiTex(t.tab === tab ? 'common_39.png' : 'common_40.png')}')`;
        ui.click(b, () => { if (state.inventoryTab !== t.tab) hooks.onSwitchTab(t.tab); });
    });
    const tabBar = ui.el('ListView_wide');
    tabBar.style.left = '26px';
    tabBar.style.width = '668px';
    tabBar.style.flexWrap = 'nowrap';
    tabBar.style.gap = '4px';
    tabBar.style.overflowX = 'hidden';
    tabBar.style.overflowY = 'hidden';
    BAG_TABS.forEach(t => { const b = ui.el(t.btn); if (b) tabBar.appendChild(b); });

    // lưới ô (ListView_equip, 5 cột) — ô 116×116 như Panel_item gốc
    const grid = ui.el('ListView_equip');
    const keepScroll = grid.scrollTop;
    grid.innerHTML = '';
    grid.style.gap = '12px 12px';
    grid.style.padding = '8px 6px';
    const addCell = (cell, onTap, title) => {
        const wrap = document.createElement('div');
        wrap.className = 'hvu';
        wrap.style.cssText = 'position:relative;width:110px;height:110px;cursor:pointer';
        if (title) wrap.title = title;
        cell.style.left = '0px'; cell.style.top = '0px';
        wrap.appendChild(cell);
        wrap.onclick = (ev) => { ev.stopPropagation(); onTap(); };
        grid.appendChild(wrap);
        return wrap;
    };

    let originalBag = { items: [], shards: [], equipments: [] };
    try { originalBag = await GameApi.getOriginalBag(); } catch { /* fallback mượt nếu server chưa restart */ }

    let count = 0;
    if (tab === 'items') {
        // B4: Đạo Cụ hiển thị 100% vật phẩm gốc từ /api/original/bag (tách hẳn đồ prototype /api/inventory)
        (originalBag.items || []).forEach(it => {
            const q = Math.max(1, Math.min(6, Number(it.quality || 2)));
            const iconUrl = originalItemIconUrl(it);
            addCell(itemCell({ icon: iconUrl, quality: q, count: fmtCompact(it.count) }),
                () => openOriginalBagItemTips(it, rerenderBag), `${it.name} ×${it.count}`);
            count += 1;
        });
    } else if (tab === 'talents') {
        talentGroups().forEach(g => {
            addCell(chipCell(g.sample.talentCode, g.sample.grade, g.items.length), () => openHvbvTalentTips(g.key),
                `${g.sample.name} ${ROMAN[g.sample.grade]} ×${g.items.length}`);
            count += 1;
        });
    } else if (tab === 'equipment') {
        // B4: Trang Bị hiển thị 100% trang bị gốc (/api/original/bag.equipments), tách hẳn trang bị prototype
        const ITEM_TYPE_SLOT = { 4001: 'WEAPON', 4002: 'ACCESSORY', 4003: 'ARMOR', 4004: 'BOOTS' };
        const Q_GRADE = (q) => q >= 6 ? 'GOLD' : q >= 5 ? 'RED' : q >= 4 ? 'PURPLE' : q >= 3 ? 'BLUE' : 'GREEN';
        (originalBag.equipments || []).forEach(eq => {
            const slotType = ITEM_TYPE_SLOT[eq.itemType] || 'WEAPON';
            const q = Math.max(1, Math.min(6, Number(eq.quality || 2)));
            const eqIconId = Number(eq.icon || eq.configId || 0);
            const iconUrl = eqIconId ? `/classic-game/res/icon/Item/item_${eqIconId}.png` : '';
            addCell(itemCell({
                icon: iconUrl || undefined,
                iconHtml: iconUrl ? undefined : renderEquipIcon(slotType, 'VALOR', Q_GRADE(q), 100),
                quality: q,
                lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : ''
            }),
                () => openHvbvEquipTips({
                    name: `${eq.name}${eq.enhanceLevel > 0 ? ` +${eq.enhanceLevel}` : ''}`,
                    typeLabel: eq.slotName || (slotType === 'WEAPON' ? 'Vũ Khí' : slotType === 'ARMOR' ? 'Giáp' : slotType === 'BOOTS' ? 'Giày' : 'Phụ Kiện'),
                    quality: q,
                    score: eq.score || eq.combatPower || (q * 250 + (eq.enhanceLevel || 0) * 80),
                    icon: iconUrl,
                    iconHtml: iconUrl ? '' : renderEquipIcon(slotType, 'VALOR', Q_GRADE(q), 100),
                    lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
                    attrs: eq.stats || eq.attributes || [],
                    desc: eq.describe || 'Trang bị cho Anh Hùng tại màn Anh Hùng › Trang bị để tăng mạnh chỉ số chiến đấu.',
                }), eq.name);
            count += 1;
        });
    } else if (tab === 'relics') {
        const RELIC_SET_APK = { CRIMSON_FLAME: 102, VOID_AEGIS: 101, STORM_TEMPEST: 110, CELESTIAL_GRACE: 108 };
        const RELIC_SLOT_APK = { CHALICE: 1, TOME: 2, CROWN: 3, PENDANT: 4 };
        (state.data?.relics || []).filter(r => !r.equippedHeroId && !r.equippedOriginalHeroInstanceId)
            .sort((a, b) => (RELIC_QUALITY[b.grade] || 0) - (RELIC_QUALITY[a.grade] || 0) || (b.stars - a.stars))
            .forEach(r => {
                const apkIconId = (RELIC_SET_APK[r.setType] || 101) * 1000 + 110 + (RELIC_SLOT_APK[r.slotType] || 1);
                const iconUrl = `/classic-game/res/icon/Item/item_${apkIconId}.png`;
                addCell(itemCell({ icon: iconUrl, quality: RELIC_QUALITY[r.grade] || 0, lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '', count: '★'.repeat(r.stars || 1) }),
                    () => openHvbvEquipTips({
                        name: `${r.slotName || 'Bảo Khí'} • ${r.setName || ''}${r.enhanceLevel > 0 ? ` +${r.enhanceLevel}` : ''}`,
                        typeLabel: `Bảo Khí (${r.gradeName || ''})`,
                        quality: RELIC_QUALITY[r.grade] || 2,
                        score: r.powerScore || 0,
                        icon: iconUrl,
                        lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
                        attrs: r.statSummary ? [{ name: 'Thuộc tính', val: r.statSummary }] : [],
                        desc: 'Trang bị cho Anh Hùng tại màn Anh Hùng › Bảo Khí để kích hoạt bộ 2/4 món và Tẩy luyện thuộc tính phụ.',
                    }), `${r.slotName || ''} [${r.gradeName || ''}]`);
                count += 1;
            });
    } else if (tab === 'sigils') {
        const RUNE_ICON_ID = { GREEN: 1401102, BLUE: 1401103, PURPLE: 1401104, RED: 1401105, GOLD: 1401106 };
        (state.data?.sigils || []).filter(sg => !sg.equippedHeroId && !sg.equippedOriginalHeroInstanceId)
            .sort((a, b) => (b.gradeTier - a.gradeTier) || (a.id - b.id))
            .forEach(sg => {
                const iconUrl = `/classic-game/res/icon/Item/item_${RUNE_ICON_ID[sg.grade] || 1401102}.png`;
                addCell(itemCell({ icon: iconUrl, quality: sigilQuality(sg.grade) }),
                    () => openHvbvRuneTips(sg.id), `${sg.typeName} (${sg.gradeName})`);
                count += 1;
            });
    } else if (tab === 'dueldisk') {
        // Tab riêng Thẻ Quyết Đấu Duel Disk (chuẩn UIBag.lua page 5: bấm mở UITipsDuelCard -> Dưỡng / Phân tách / Khảm)
        let duelData = null;
        try { duelData = await GameApi.getOriginalDuelDisk(); } catch { duelData = null; }
        const duelCards = duelData?.ownedCards || [];
        duelCards.forEach(c => {
            const cell = cardCell(c, 110, { showCount: true });
            if (c.equippedHole > 0) {
                const tag = document.createElement('div');
                tag.className = 'hvu hvu-text';
                tag.style.cssText = 'left:4px;top:4px;padding:1px 6px;border-radius:5px;background:rgba(21,128,61,.92);color:#fff;font-size:12px;font-weight:800;z-index:6;text-shadow:0 1px 2px #000';
                tag.textContent = `Ô ${c.equippedHole}`;
                cell.appendChild(tag);
            }
            const canUp = (c.canStarUp && (c.starCost || []).every(cost => {
                const avail = cost.itemId === c.itemId ? Math.max(0, Number(cost.owned || 0) - 1) : Number(cost.owned || 0);
                return avail >= Number(cost.required || 0);
            })) || (c.canEvolve && (c.evoCost || []).every(cost => {
                const avail = cost.itemId === c.itemId ? Math.max(0, Number(cost.owned || 0) - 1) : Number(cost.owned || 0);
                return avail >= Number(cost.required || 0);
            }));
            if (canUp) {
                const upDot = document.createElement('div');
                upDot.className = 'hvu hvu-text';
                upDot.style.cssText = 'right:4px;top:4px;width:22px;height:22px;border-radius:50%;justify-content:center;align-items:center;background:#16a34a;border:2px solid #fff;color:#ffe873;font-size:13px;font-weight:900;z-index:7';
                upDot.textContent = '▲';
                cell.appendChild(upDot);
            }
            addCell(cell, () => openDuelCardTipsPopup(c, {
                holeIndex: c.equippedHole || 0,
                onChanged: rerenderBag,
                onGoDuelDisk: () => hooks.openDuelDisk?.(),
            }), `${c.name} (${c.star}★${c.evoLevel > 0 ? ` +${c.evoLevel}` : ''}) ×${c.ownedCount}`);
            count += 1;
        });
    } else if (tab === 'shards') {
        // B4: Mảnh hiển thị 100% mảnh tướng gốc từ /api/original/bag.shards (tách hẳn mảnh 19 tướng prototype)
        (originalBag.shards || []).forEach(s => {
            const req = Math.max(1, Number(s.shardRequired || 50));
            const cell = ui.clone('Panel_shards');
            const iconUrl = originalItemIconUrl(s);
            const ic = itemCell({ icon: iconUrl, quality: s.count >= req ? 5 : Math.max(2, s.quality || 3) });
            mountItem(cell.el('Panel_heroitem'), ic);
            cell.bar('LoadingBar_num', Math.min(100, (s.count / req) * 100));
            cell.text('Text_heroshards_num', `${s.count}/${req}`);
            cell.root.style.cursor = 'pointer';
            cell.root.onclick = (ev) => {
                ev.stopPropagation();
                openOriginalShardCompose(s, rerenderBag);
            };
            cell.root.title = `${s.name}: ${s.count}/${req}`;
            grid.appendChild(cell.root);
            count += 1;
        });
    }
    if (!count) {
        const empty = document.createElement('div');
        empty.className = 'hvu hvu-text';
        empty.style.cssText = 'position:relative;width:620px;height:140px;justify-content:center;align-items:center;font-size:26px;color:#8a88a8';
        empty.textContent = 'Túi trống';
        grid.appendChild(empty);
    }
    grid.scrollTop = keepScroll;

    // nút dưới theo tab (vị trí Button_open / Button_piece gốc)
    ui.hide('Button_sell');
    const left = ui.el('Button_open');
    const right = ui.el('Button_piece');
    const setBtn = (b, label, fn) => {
        if (!label) { ui.hide(b); return; }
        ui.show(b);
        const t = b.querySelector('[data-n^="Text_"]');
        if (t) {
            t.textContent = label;
            t.style.left = '8px';
            t.style.width = '184px';
            t.style.justifyContent = 'center';
        }
        ui.click(b, fn);
    };
    if (tab === 'talents') {
        setBtn(left, 'Ghép Nhanh', () => hooks.openQuickMerge());
        setBtn(right, 'Tiệm Kỹ Năng', () => hooks.openSkillShop());
    } else if (tab === 'sigils') {
        setBtn(left, 'Đúc Ấn Ký', () => hooks.openCraftSigil());
        setBtn(right, 'Hợp Thành', () => openHvbvRuneCompose());
    } else if (tab === 'dueldisk') {
        setBtn(left, 'Phân tách nhanh', () => openBulkResolveDuelCardsPopup(rerenderBag));
        setBtn(right, 'Nâng cấp Disk', () => hooks.openDuelDisk?.());
    } else {
        setBtn(left, null);
        setBtn(right, null);
    }
    return ui;
}

export function removeHvbvBag() {
    const sheet = document.querySelector('#inventoryModal .hv-bag-sheet');
    if (sheet && sheet.__hvbvUi) sheet.__hvbvUi.remove();
}

// ------------------------------------------------------------------ popup Chi tiết Trang bị gốc (UITipsEquip.json)
async function openHvbvEquipTips(eq) {
    const ui = await openHvbvScreen('UITipsEquip');
    const q = Math.max(1, Math.min(6, Number(eq.quality || 2)));
    mountItem(ui.el('Panel_item'), itemCell({
        icon: eq.icon || '',
        iconHtml: eq.icon ? '' : (eq.iconHtml || ''),
        quality: q,
        lv: eq.lv || '',
    }));
    const nm = ui.text('Text_equip_name', eq.name || 'Trang bị');
    if (nm) {
        nm.style.width = '210px';
        nm.style.fontSize = '21px';
        nm.style.whiteSpace = 'nowrap';
        nm.style.overflow = 'hidden';
        nm.style.textOverflow = 'ellipsis';
        nm.style.color = QUALITY_TEXT[q] || '#fff';
    }
    ui.text('Text_equip_type', 'Loại:');
    const tp = ui.text('Text_type_show', eq.typeLabel || 'Trang bị');
    if (tp) { tp.style.left = '204px'; tp.style.width = '208px'; tp.style.whiteSpace = 'nowrap'; tp.style.overflow = 'hidden'; tp.style.textOverflow = 'ellipsis'; }
    ui.text('Text_equip_score', 'Điểm:');
    const sc = ui.text('Text_score', eq.score ? fmtCompact(eq.score) : '—');
    if (sc) { sc.style.width = '90px'; sc.style.bottom = '584px'; sc.style.left = '344px'; }

    // Ẩn toàn bộ template phụ ngoài khung của UITipsEquip
    ['Panel_basic', 'Panel_suits', 'Text_account', 'Panel_put_btn', 'Panel_basic_att',
        'Panel_suits_att', 'Panel_change_btn', 'Panel_soul', 'Panel_reson'].forEach(n => ui.hide(n));

    const list = ui.el('ListView_2');
    if (list) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px 12px';

        if (Array.isArray(eq.attrs) && eq.attrs.length) {
            const box = document.createElement('div');
            box.className = 'hvu';
            box.style.cssText = 'position:relative;width:388px;padding:10px 12px;border-radius:8px;background:rgba(120,86,42,.12);';
            box.innerHTML = `<div style="font:700 19px HVBV-UTM,sans-serif;color:#5e4324;margin-bottom:6px;text-shadow:none">Thuộc tính cơ bản</div>`
                + eq.attrs.map(a => `<div style="display:flex;justify-content:space-between;font:700 18px/1.4 HVBV-UTM,sans-serif;color:#2b2b34;text-shadow:none"><span>${a.name || a.label || ''}</span><span style="color:#1b7a1e">${a.val || a.value || ''}</span></div>`).join('');
            list.appendChild(box);
        }

        const descEl = document.createElement('div');
        descEl.className = 'hvu';
        descEl.style.cssText = 'position:relative;width:388px;padding:10px 12px;border-radius:8px;background:rgba(120,86,42,.09);'
            + "font:700 18px/1.4 'HVBV-UTM',sans-serif;color:#52463a;white-space:pre-wrap;text-shadow:none;";
        descEl.textContent = eq.desc || 'Trang bị cho Anh Hùng tại màn Anh Hùng › Trang bị.';
        list.appendChild(descEl);
    }
    return ui;
}

// ------------------------------------------------------------------ popup Vật phẩm gốc (GĐ 6.0d item_pb — dựng chuẩn stackPanel UITipsItem)
async function openOriginalBagItemTips(it, onChanged) {
    const ui = await openHvbvScreen('UITipsItem', { touchClose: true });
    const pt = ui.el('Panel_touch');
    if (pt) pt.style.backgroundColor = 'rgba(8, 6, 18, 0.78)';
    ui.click('Panel_touch', () => ui.close());
    const bgCard = ui.el('Image_Sure_Gg') || ui.el('Image_bg');
    if (bgCard) bgCard.style.backgroundColor = '#f4ead2';
    const q = Math.max(1, Math.min(6, Number(it.quality || 2)));
    const iconUrl = originalItemIconUrl(it);
    mountItem(ui.el('Panel_item_show'), itemCell({ icon: iconUrl, quality: q, count: fmtCompact(it.count) }));
    const nm = ui.text('Text_item_name', it.name);
    if (nm) nm.style.color = QUALITY_TEXT[q] || '#fff';
    ui.hide('Panel_shards_type');
    ui.text('Text_num_title', 'Đang có:');
    ui.text('Text_num', fmtCompact(it.count));

    const items = [];
    const fn = ui.clone('Panel_function');
    if (fn) {
        const fd = fn.text('Text_basic_des', 'Loại:');
        const fv = fn.text('Text_basic_des_0', it.typeDesc || `Vật phẩm #${it.itemId}`);
        if (fd) fd.style.fontSize = '20px';
        if (fv) { fv.style.left = '82px'; fv.style.fontSize = '20px'; }
        fn.hide('Panel_item_type');
        items.push(fn.root);
    }
    if (it.describe) items.push(accountBlock(ui, it.describe));
    if (it.sellPrice > 0) items.push(accountBlock(ui, `Giá bán: ${fmtCompact(it.sellPrice)} Vàng / cái`, '#8a4b00'));

    let chosenIdx = it.selectorBox && (it.giftChoices || []).length ? 0 : null;
    if (it.selectorBox && (it.giftChoices || []).length) {
        const wrap = document.createElement('div');
        wrap.className = 'hvu';
        wrap.style.cssText = 'position:relative;width:440px;display:flex;flex-wrap:wrap;gap:6px;padding:6px 4px;pointer-events:auto';
        const refresh = () => {
            wrap.querySelectorAll('[data-choice]').forEach(el => {
                const active = Number(el.dataset.choice) === chosenIdx;
                el.style.borderColor = active ? '#f59e0b' : 'rgba(130,86,32,.45)';
                el.style.background = active ? 'rgba(245,158,11,.28)' : 'rgba(60,36,12,.14)';
                el.style.color = active ? '#7c2d12' : '#4a280a';
            });
        };
        it.giftChoices.forEach(c => {
            const chip = document.createElement('button');
            chip.type = 'button';
            chip.dataset.choice = String(c.index);
            chip.className = 'hvu-clickable';
            chip.style.cssText = 'padding:5px 10px;border-radius:8px;border:2px solid rgba(130,86,32,.45);font:700 15px HVBV-UTM,sans-serif;cursor:pointer';
            chip.textContent = `${c.name} ×${c.count}`;
            chip.onclick = (ev) => { ev.stopPropagation(); chosenIdx = c.index; refresh(); };
            wrap.appendChild(chip);
        });
        refresh();
        const rows = Math.max(1, Math.ceil(it.giftChoices.length / 2));
        wrap.style.height = `${Math.min(200, rows * 40 + 16)}px`;
        wrap.style.overflowY = 'auto';
        items.push(wrap);
    }

    const canUse = Boolean(it.usable);
    const canSell = Number(it.sellPrice || 0) > 0;
    if (canUse || canSell) {
        const btns = ui.clone('Panel_change_btn_1');
        if (btns) {
            btns.show('Button_use', canUse);
            btns.show('Button_sell', canSell);
            btns.text('Text_use', it.selectorBox ? 'Chọn nhận' : 'Mở rương');
            btns.text('Text_sell', 'Bán ×1');
            if (canUse) {
                btns.click('Button_use', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.useOriginalBagItem(it.itemId, 1, chosenIdx);
                        const got = (res.award || []).map(a => `${a.name} ×${a.count}`).join(', ');
                        showToast(got ? `${res.message} Nhận: ${got}` : res.message);
                        ui.close();
                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        await refreshState();
                        if (onChanged) onChanged();
                    } catch (err) { showToast(err.message || 'Không sử dụng được vật phẩm', true); }
                }));
            }
            if (canSell) {
                btns.click('Button_sell', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.sellOriginalBagItem(it.itemId, 1);
                        showToast(res.message);
                        ui.close();
                        await refreshState();
                        if (onChanged) onChanged();
                    } catch (err) { showToast(err.message || 'Không bán được vật phẩm', true); }
                }));
            }
            items.push(btns.root);
        }
    }

    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_1'), items, padBottom: 18 });
}

async function openOriginalShardCompose(s, onChanged) {
    const req = Math.max(1, Number(s.shardRequired || 50));
    const maxTimes = Math.floor(Number(s.count || 0) / req);
    if (maxTimes <= 0) {
        showToast(`${s.name}: cần đủ ${req} mảnh để ghép anh hùng (đang có ${s.count}/${req}).`, true);
        return;
    }
    const ok = await openComicConfirmModal({
        ribbonPrefix: 'Ghép Mảnh Gốc',
        ribbonAccent: s.name,
        title: `Ghép ${s.name}?`,
        desc: `Tiêu hao ${req} mảnh (đang có ${s.count}/${req}) để triệu hồi 1 anh hùng gốc mới.`,
        confirmLabel: 'Ghép ×1',
        confirmTone: 'gold'
    });
    if (!ok) return;
    withActionLock(async () => {
        try {
            const res = await GameApi.composeOriginalHeroShards(s.itemId, 1);
            const got = (res.award || []).map(a => a.name).join(', ');
            showToast(got ? `Ghép thành công: ${got}!` : res.message);
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            await refreshState();
            if (onChanged) onChanged();
        } catch (err) { showToast(err.message || 'Không ghép được mảnh anh hùng', true); }
    });
}

// ------------------------------------------------------------------ popup Vật phẩm Thiên Phú (UITipsItem)
function accountBlock(ui, text, color) {
    const b = ui.clone('Panel_account_des');
    const t = b.el('Text_account');
    t.textContent = text;
    Object.assign(t.style, { bottom: 'auto', top: '4px', height: 'auto', whiteSpace: 'normal', alignItems: 'flex-start', lineHeight: '1.3' });
    if (color) t.style.color = color;
    const lines = Math.max(1, Math.ceil(text.length / 34));
    b.root.style.height = `${lines * 27 + 10}px`;
    return b.root;
}

export async function openHvbvTalentTips(groupKey) {
    const g = talentGroups().find(x => x.key === groupKey);
    if (!g) return null;
    const t = g.sample;
    const ui = await openHvbvScreen('UITipsItem');
    const q = talentQuality(t.grade);
    mountItem(ui.el('Panel_item_show'), chipCell(t.talentCode, t.grade));
    const nm = ui.text('Text_item_name', `${t.name} ${ROMAN[t.grade]}`);
    if (nm) nm.style.color = QUALITY_TEXT[q];
    ui.hide('Panel_shards_type');
    ui.text('Text_num_title', 'Số lượng:');
    ui.text('Text_num', String(g.items.length));

    const fn = ui.clone('Panel_function');
    const fd = fn.text('Text_basic_des', 'Tác dụng:');
    const fv = fn.text('Text_basic_des_0', `Thiên Phú cấp ${ROMAN[t.grade]} — lĩnh hội cho tướng`);
    if (fd) fd.style.fontSize = '20px';
    if (fv) { fv.style.left = '104px'; fv.style.fontSize = '20px'; }
    fn.hide('Panel_item_type');
    const items = [fn.root, accountBlock(ui, t.description || '')];
    if (t.grade < (t.maxGrade || 4) && t.nextGradeDescription) {
        items.push(accountBlock(ui, `Cấp ${ROMAN[t.grade + 1]}: ${t.nextGradeDescription}`, '#a15c00'));
    }
    const btns = ui.clone('Panel_change_btn_1');
    btns.text('Text_sell', 'Tách');
    btns.text('Text_use', 'Ghép');
    const canMerge = g.items.length >= 3 && t.grade < (t.maxGrade || 4);
    btns.enable('Button_use', canMerge);
    btns.click('Button_sell', async () => {
        const per = decomposePreview(t);
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Tách', ribbonAccent: 'Thiên Phú', sectionTitle: 'Phân giải thành Mảnh Ấn Ký',
            avatarHtml: `<div style="width:56px;height:56px">${renderTalentIcon(t.talentCode, t.grade, 56)}</div>`,
            title: `Tách 1 [${t.name} ${ROMAN[t.grade]}]?`,
            desc: `Nhận +${fmtCompact(per)} Mảnh Ấn Ký.`,
            confirmLabel: 'Tách', confirmTone: 'red'
        });
        if (!ok) return;
        withActionLock(async () => {
            try {
                const res = await GameApi.decomposeTalentItems(t.id, 1);
                showToast(res.message);
                ui.close();
                await refreshState();
                rerenderBag();
            } catch (e) { showToast(e.message, true); }
        });
    });
    btns.click('Button_use', () => {
        if (!canMerge) { showToast(t.grade >= (t.maxGrade || 4) ? 'Đã đạt cấp tối đa.' : `Cần 3 [${t.name} ${ROMAN[t.grade]}] để ghép lên cấp ${ROMAN[t.grade + 1]}.`, true); return; }
        withActionLock(async () => {
            try {
                const res = await GameApi.mergeTalentItem(g.items[0].id);
                showToast(res.message);
                ui.close();
                await refreshState();
                rerenderBag();
            } catch (e) { showToast(e.message, true); }
        });
    });
    items.push(btns.root);
    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_1'), items, padBottom: 18 });
    return ui;
}

// Mảnh Ấn Ký khi tách: theo chip gốc (talentCatalog.decomposeShards) × 3^(cấp-1)
function decomposePreview(t) {
    const entry = (state.data?.talentCatalog || []).find(c => c.code === t.talentCode);
    return (entry?.decomposeShards || 2000) * Math.pow(3, Math.max(1, t.grade) - 1);
}

// ------------------------------------------------------------------ popup Ấn Ký (UITipsRunes)
const SIGIL_SHARDS = { GREEN: 300, BLUE: 1500, PURPLE: 7500, RED: 50000, GOLD: 50000 };
const ATTR_ICON = { 'HP': 2, 'Công': 3, 'Thủ': 4, 'Tốc Độ': 5, 'Bạo kích': 102, 'ST Bạo': 106, 'Miễn Thương': 110, 'CX Hiệu ứng': 108, 'Kháng H.Ứng': 109 };

/**
 * @param {number} sigilId
 * @param {{hero?:object, slotIndex?:number}} ctx  có hero → Ấn Ký đang mặc (Thay / Gỡ / Đúc lại)
 */
export async function openHvbvRuneTips(sigilId, ctx = {}) {
    const sg = (state.data?.sigils || []).find(s => s.id === sigilId);
    if (!sg) return null;
    const ui = await openHvbvScreen('UITipsRunes');
    const q = sigilQuality(sg.grade);
    ui.img('Image_show_pes', uiTex(`icon_tipsquality_tipsquality_${Math.min(6, q + 1)}.png`));
    mountItem(ui.el('Panel_item'), itemCell({ iconHtml: renderSigilIcon(sg.sigilType, sg.grade, 100), quality: q }));
    const nm = ui.text('Text_runes_name', `${sg.typeName} (${sg.gradeName})`);
    if (nm) nm.style.color = QUALITY_TEXT[q];
    ui.text('Text_runes_type', 'Loại:');
    ui.text('Text_type_show', 'Ấn Ký');
    ['Image_6', 'Text_runes_score', 'Text_score', 'Panel_basic_att_add', 'Panel_hero_own_add'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    const items = [];
    // thuộc tính cơ bản
    const basic = ui.clone('Panel_basic');
    basic.text('Text_basic_des', 'Thuộc tính cơ bản');
    const bl = basic.el('ListView_basic');
    bl.innerHTML = '';
    bl.style.flexDirection = 'column';
    bl.style.flexWrap = 'nowrap';
    (sg.statLines || []).forEach(st => {
        const a = ui.clone('Panel_basic_att');
        const id = ATTR_ICON[st.label];
        if (id) a.img('Image_att_type', uiTex(`icon_uiattribute_attribute_${id}.png`));
        const an = a.text('Text_basic_name', `${st.label}:`);
        const av = a.text('Text_basic_num', st.value);
        if (an) an.style.color = '#6b4f2c';
        if (av) { av.style.color = '#c2410c'; av.style.fontSize = '22px'; }
        bl.appendChild(a.root);
    });
    growKeepTop(basic.root, 40 * Math.max(0, (sg.statLines || []).length - 1), bl);
    items.push(basic.root);
    // kỹ năng Ấn Ký
    const skills = [];
    if (sg.skill1Code) skills.push({ code: sg.skill1Code, name: sg.skill1Name, grade: sg.skill1Grade, desc: sg.skill1Desc });
    if (sg.skill2Code) skills.push({ code: sg.skill2Code, name: sg.skill2Name, grade: sg.skill2Grade, desc: sg.skill2Desc });
    if (skills.length) {
        const sp = ui.clone('Panel_runes_skill');
        sp.text('Text_runes_des', 'Kỹ năng Ấn Ký');
        sp.hide('Text_reson_1');
        sp.hide('Button_runes_show');
        const sl = sp.el('ListView_runes_skill');
        sl.innerHTML = '';
        sl.style.flexDirection = 'column';
        sl.style.flexWrap = 'nowrap';
        skills.forEach(sk => {
            const r = ui.clone('Panel_skill_att');
            r.img('Image_skill_bg', uiTex(`quality_bg_${talentQuality(sk.grade)}.png`));
            const ic = srcOf(renderTalentIcon(sk.code, sk.grade, 72, 'skill'));
            if (ic) r.img('Image_skill', ic);
            const n = r.text('Text_runeskill_name', `${sk.name} ${ROMAN[sk.grade] || ''}`);
            if (n) n.style.color = QUALITY_TEXT[talentQuality(sk.grade)];
            const d = r.text('Text_runeskill_des', sk.desc || '');
            if (d) Object.assign(d.style, { whiteSpace: 'normal', alignItems: 'flex-start' });
            sl.appendChild(r.root);
        });
        growKeepTop(sp.root, 110 * (skills.length - 1), sl);
        items.push(sp.root);
    }
    // nút
    const equipped = Boolean(ctx.hero && sg.equippedHeroId);
    const bp = ui.clone(equipped ? 'Panel_unloads_btn' : 'Panel_puton_btn');
    bp.hide('Button_hardening');
    bp.show('Button_compose');
    bp.text('Text_recast', 'Đúc Lại');
    bp.text('Text_compose', 'Hợp Thành');
    bp.click('Button_recast', () => { ui.close(); openHvbvRuneRecast(sg.id); });
    if (equipped) {
        bp.text('Text_change', 'Thay');
        bp.text('Text_unloads', 'Gỡ');
        bp.hide('Button_compose');
        bp.click('Button_change', () => { ui.close(); openHvbvRuneList(ctx.hero, ctx.slotIndex, {}); });
        bp.click('Button_unloads', () => withActionLock(async () => {
            try {
                await GameApi.unequipOriginalRune(ctx.hero.id, ctx.slotIndex);
                ui.close();
                showToast(`Đã gỡ [${sg.typeName}] trả về Túi Đồ!`);
                await refreshState();
                rerenderBag();
            } catch (e) { showToast(e.message, true); }
        }));
    } else {
        bp.hide('Button_puton');
        bp.text('Text_resolve', 'Phân Giải');
        bp.enable('Button_compose', Boolean(sg.nextGradeName));
        bp.click('Button_compose', () => {
            if (!sg.nextGradeName) { showToast('Ấn Ký đã đạt phẩm tối đa.', true); return; }
            ui.close();
            openHvbvRuneCompose(sg.id);
        });
        bp.click('Button_resolve', async () => {
            const gain = SIGIL_SHARDS[sg.grade] || 0;
            const sk = skills.map(s => `${s.name} ${ROMAN[s.grade] || ''}`).join(' + ');
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Phân giải', ribbonAccent: 'Ấn Ký', sectionTitle: 'Phân giải Ấn Ký thành Mảnh Ấn Ký',
                avatarHtml: renderSigilIcon(sg.sigilType, sg.grade, 46),
                title: `${sg.typeName} (${sg.gradeName})`,
                desc: `Nhận +${fmtCompact(gain)} Mảnh Ấn Ký.`,
                sub: sk ? `Kỹ năng sẽ mất: ${sk}` : '',
                note: 'Không thể hoàn tác.',
                confirmLabel: 'Phân Giải', confirmTone: 'red'
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.decomposeSigil(sg.id);
                    showToast(res.message);
                    ui.close();
                    await refreshState();
                rerenderBag();
                } catch (e) { showToast(e.message, true); }
            });
        });
    }
    items.push(bp.root);
    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_show'), items, padBottom: 22 });
    return ui;
}

// ------------------------------------------------------------------ Tiệm Kỹ Năng (UIShopCentre › Kỹ năng)
/** Bán vật phẩm Thiên Phú Cấp I: trang "Mảnh Ấn Ký" (giá chip gốc, không tốn Vàng) và trang "Tinh Hoa" (Tinh Hoa + Vàng). */
export async function openHvbvSkillShop(onClose) {
    const ui = await openHvbvScreen('UIShopCentre', { touchClose: false, onClose });
    let mode = 'SIGIL_SHARD';
    ['Button_type_1', 'Button_type_2', 'Button_type_3', 'Button_type_5'].forEach(n => ui.hide(n));
    const tabBtn = ui.el('Button_type_4');
    tabBtn.style.left = '0px';
    const tabTxt = tabBtn.querySelector('[data-n="Text_name"]');
    if (tabTxt) { tabTxt.textContent = 'Kỹ Năng'; tabTxt.style.color = '#ffe873'; }
    ['Panel_skin', 'Panel_item_show', 'Panel_hero_show', 'Panel_skin_show', 'ListView_shop', 'Button_refresh_free', 'Button_refresh',
        'Text_refresh', 'Text_refresh_times', 'Text_refresh_free', 'Text_refresh_free_time'].forEach(n => ui.hide(n));
    ['Image_btn_3', 'Image_btn_4', 'Image_btn_5'].forEach(n => ui.hide(n));
    ui.show('Panel_integral');
    ui.show('Panel_skill_show');
    ui.click('Button_back', () => ui.close());
    const coin2 = ui.el('Image_cost_coin_2_bg');
    coin2.style.left = `${110 - 75}px`;

    const shardSrc = srcOf(renderItemIcon('SIGIL_SHARD', 60));
    const essSrc = srcOf(renderItemIcon('TALENT_ESSENCE', 60));
    const goldSrc = srcOf(renderItemIcon('GOLD_POUCH', 60));

    const draw = () => {
        const p = state.data?.profile || {};
        const byShard = mode === 'SIGIL_SHARD';
        [['Image_btn_1', 'Mảnh Ấn Ký', 'SIGIL_SHARD'], ['Image_btn_2', 'Tinh Hoa', 'ESSENCE']].forEach(([n, label, m]) => {
            const b = ui.el(n);
            b.style.backgroundImage = `url('${uiTex(m === mode ? 'ui_shopcentre_4.png' : 'ui_shopcentre_5.png')}')`;
            b.style.cursor = 'pointer';
            b.style.width = '120px';
            b.style.left = n === 'Image_btn_1' ? '0px' : '128px';
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) { t.textContent = label; t.style.color = m === mode ? '#3b2200' : '#ffffff'; t.style.fontSize = '18px'; t.style.left = '0px'; t.style.width = '120px'; t.style.justifyContent = 'center'; }
            b.onclick = (ev) => { ev.stopPropagation(); mode = m; draw(); };
        });
        // số dư ở thanh dưới
        if (byShard) {
            if (shardSrc) ui.img('Image_cost_coin_1', shardSrc);
            ui.text('Text_cost_coin_1', fmtCompact(p.sigilShards || 0));
            ui.hide(coin2);
        } else {
            if (essSrc) ui.img('Image_cost_coin_1', essSrc);
            ui.text('Text_cost_coin_1', fmtCompact(p.talentEssence || 0));
            ui.show(coin2);
            if (goldSrc) ui.img('Image_cost_coin_2', goldSrc);
            ui.text('Text_cost_coin_2', fmtCompact(p.gold || 0));
        }
        const list = ui.el('ListView_shop_integral');
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        // Bản gốc: một số chip (Chấn Động, Thánh Linh, Xua Hồn, Chiến Ý, Kiên Cường) không bán ở Tiệm Kỹ Năng
        const catalog = (state.data?.talentCatalog || []).filter(t => t.soldInShop !== false);
        for (let i = 0; i < catalog.length; i += 3) {
            const row = ui.clone('Panel_layers');
            [1, 2, 3].forEach((n, j) => {
                const t = catalog[i + j];
                const cell = row.el(`Panel_shop_item_${n}`);
                if (!t) { row.hide(cell); return; }
                const c = { el: (x) => cell.querySelector(`[data-n="${x}"]`) };
                ['Image_soldout', 'Image_grasp', 'Image_exclusive', 'Image_off', 'Text_purchase'].forEach(x => { const e = c.el(x); if (e) e.classList.add('hvu-hide'); });
                if (t.exclusive && c.el('Image_exclusive')) c.el('Image_exclusive').classList.remove('hvu-hide');
                mountItem(c.el('Panel_item'), chipCell(t.code, 1));
                const name = c.el('Text_item_name');
                if (name) { name.textContent = t.name; name.style.fontSize = '20px'; name.style.color = '#ffffff'; name.style.justifyContent = 'center'; }
                const price = byShard ? (t.learnShardCost || 0) : (t.learnEssenceCost || 0);
                const ic = c.el('Image_item_icon');
                if (ic) ic.style.backgroundImage = `url('${byShard ? shardSrc : essSrc}')`;
                const cost = c.el('Text_cost_num');
                if (cost) {
                    cost.textContent = byShard ? fmtCompact(price) : `${price} + ${fmtCompact(t.learnGoldCost || 0)}🪙`;
                    cost.style.fontSize = '20px';
                    const have = byShard ? (p.sigilShards || 0) >= price : ((p.talentEssence || 0) >= price && (p.gold || 0) >= (t.learnGoldCost || 0));
                    cost.style.color = have ? '#ffffff' : '#ff6b6b';
                }
                cell.style.cursor = 'pointer';
                cell.onclick = async (ev) => {
                    ev.stopPropagation();
                    const qty = await openShopBuyModal({
                        itemCellOpts: {
                            iconHtml: renderTalentIcon(t.code, 1, 100),
                            quality: talentQuality(1),
                        },
                        name: `${t.name} I`,
                        currencyIcon: byShard ? shardSrc : essSrc,
                        currencyName: byShard ? 'Mảnh Ấn Ký' : 'Tinh Hoa',
                        unitPrice: price,
                        balance: byShard ? (p.sigilShards || 0) : (p.talentEssence || 0),
                        maxQty: 10,
                        confirmLabel: 'Mua',
                    });
                    if (!qty) return;
                    withActionLock(async () => {
                        try {
                            await GameApi.craftTalentItems(t.code, qty, mode);
                            showToast(`Đã mua [${t.name} I ×${qty}] — xem trong Túi › Đạo Cụ.`);
                            await refreshState();
                            rerenderBag();
                            draw();
                        } catch (e) { showToast(e.message, true); }
                    });
                };
            });
            list.appendChild(row.root);
        }
    };
    draw();
    return ui;
}

