// Module app/hvbv-bag-ui.js — Túi Đồ (UIBag), popup Vật phẩm (UITipsItem), popup Ấn Ký (UITipsRunes)
// và Tiệm Kỹ Năng (UIShopCentre › trang Kỹ năng) theo bản gốc HVBV (gói UI cục bộ).
// Ô Trang bị / Bảo Khí / Mảnh / Vật phẩm thường: chuyển lệnh bấm sang ô cũ (dựng ẩn bên dưới) để giữ nguyên hành vi.

import { inheritedNotice } from './inherit-lock.js';
import { GameApi } from '../core/api.js';
import { renderEquipIcon, renderItemIcon, renderRelicIcon, renderSigilIcon, renderTalentIcon } from '../engine/icons.js';
import { growKeepTop, hasHvbvUi, itemCell, loadLayout, mountHvbvScreen, mountItem, openHvbvScreen, shardItemCell, stackPanel, uiTex } from '../engine/csb-ui.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openShopBuyModal, openTipsSelectModal, showRewardPopup } from '../core/confirm.js';
import { attachSourceButton } from './get-away.js';
import { openHvbvRuneCompose, openHvbvRuneList, openHvbvRuneRecast, runeIconUrl, sigilQuality } from './sigil.js';
import { talentQuality } from './talent.js';
import { cardCell, openBulkResolveDuelCardsPopup, openDuelCardTipsPopup } from './dueldisk.js';
import { openNativeTreasureTips } from './original-hero-popups.js';

export { hasHvbvUi };

const ROMAN = ['', 'I', 'II', 'III', 'IV'];
const RELIC_QUALITY = { COMMON: 2, RARE: 2, EPIC: 3, LEGENDARY: 4, PERFECT: 4 }; // TAB_Item.Quality: Thường 2, Ưu Tú 3, Hoàn Mỹ 4
const QUALITY_TEXT = ['#ffffff', '#4ade80', '#38bdf8', '#c084fc', '#fb923c', '#f87171', '#facc15'];
// Khớp G_ItemAll:icon trong APK: chỉ thẻ tướng / mảnh tướng (ItemType 5001/5002) dùng HeroHead/herohead_<icon>.png; các vật phẩm khác (kể cả icon 1402101..1710100) dùng Item/item_<icon>.png
function originalItemIconUrl(it) {
    const iconId = Number(it?.icon || it?.itemId || 0);
    const type = Number(it?.itemType || 0);
    if (type === 5001 || type === 5002 || type === 6001) {   // 6001 mảnh tướng: ItemShards.lua dùng HeroHead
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
let bagRenderSeq = 0;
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
// Layout ô mảnh gốc ItemShards (nạp 1 lần)
let shardLayout = null;

export async function renderHvbvBag(hooks) {
    if (!shardLayout) shardLayout = await loadLayout('ItemShards').catch(() => null);
    const sheet = document.querySelector('#inventoryModal .hv-bag-sheet');
    if (!sheet) return;
    bagHooks = hooks;
    const mySeq = ++bagRenderSeq;
    const ui = await mountHvbvScreen('UIBag', sheet, { y0: 128, y1: 1140 });
    if (mySeq !== bagRenderSeq) return ui;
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

    let originalBag = { items: [], shards: [], equipments: [], composableShardCount: 0, openableChestCount: 0 };
    try { originalBag = await GameApi.getOriginalBag(); } catch { /* fallback mượt nếu server chưa restart */ }
    if (mySeq !== bagRenderSeq) return ui;
    grid.innerHTML = '';

    // Chấm đỏ trên tab Mảnh & Đạo Cụ chuẩn UIBag.lua:119 (I8)
    const setTabDot = (btnName, show) => {
        const b = ui.el(btnName);
        if (!b) return;
        let dot = b.querySelector('.cl-bag-tab-dot');
        if (!dot) {
            dot = document.createElement('span');
            dot.className = 'cl-bag-tab-dot';
            dot.style.cssText = 'position:absolute;right:2px;top:2px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 5px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            b.appendChild(dot);
        }
        dot.style.display = show ? 'block' : 'none';
    };
    const composableShards = (originalBag.shards || []).filter(s => Number(s.count || 0) >= Math.max(1, Number(s.shardRequired || 50)));
    const openableChests = (originalBag.items || []).filter(i => Number(i.itemType || 0) === 3001 && Number(i.dropId || 0) > 0 && Number(i.count || 0) > 0);
    setTabDot('Button_type_3', composableShards.length > 0);
    setTabDot('Button_type_2', openableChests.length > 0);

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
                    equipmentId: eq.id,
                    sellPrice: eq.sellPrice || 0,
                    name: `${eq.name}${eq.enhanceLevel > 0 ? ` +${eq.enhanceLevel}` : ''}`,
                    typeLabel: eq.slotName || (slotType === 'WEAPON' ? 'Vũ Khí' : slotType === 'ARMOR' ? 'Giáp' : slotType === 'BOOTS' ? 'Giày' : 'Phụ Kiện'),
                    quality: q,
                    score: eq.score || eq.combatPower || (q * 250 + (eq.enhanceLevel || 0) * 80),
                    icon: iconUrl,
                    iconHtml: iconUrl ? '' : renderEquipIcon(slotType, 'VALOR', Q_GRADE(q), 100),
                    lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
                    attrs: eq.stats || eq.attributes || [],
                    desc: eq.describe || 'Trang bị cho Anh Hùng tại màn Anh Hùng › Trang bị để tăng mạnh chỉ số chiến đấu.',
                    onChanged: rerenderBag,
                }), eq.name);
            count += 1;
        });
    } else if (tab === 'relics') {
        const RELIC_SET_APK = { CRIMSON_FLAME: 102, VOID_AEGIS: 101, STORM_TEMPEST: 110, CELESTIAL_GRACE: 108 };
        const RELIC_SLOT_APK = { CHALICE: 1, TOME: 2, CROWN: 3, PENDANT: 4 };
        (state.data?.relics || []).filter(r => !r.equippedHeroId && !r.equippedOriginalHeroInstanceId)
            .sort((a, b) => (RELIC_QUALITY[b.grade] || 0) - (RELIC_QUALITY[a.grade] || 0) || (b.stars - a.stars))
            .forEach(r => {
                const apkIconId = r.originalIconId || ((RELIC_SET_APK[r.setType] || 101) * 1000 + 110 + (RELIC_SLOT_APK[r.slotType] || 1));
                const iconUrl = `/classic-game/res/icon/Item/item_${apkIconId}.png`;
                const dispName = r.originalName || `${r.slotName || 'Bảo Khí'} • ${r.setName || ''}`;
                addCell(itemCell({ icon: iconUrl, quality: RELIC_QUALITY[r.grade] || 0, lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '', count: '★'.repeat(r.stars || 1) }),
                    () => openNativeTreasureTips(null, r, [], null, async () => {
                        await refreshState({ force: true });
                        rerenderBag();
                    }), `${dispName} [${r.gradeName || ''}]`);
                count += 1;
            });
    } else if (tab === 'sigils') {
        (state.data?.sigils || []).filter(sg => !sg.equippedHeroId && !sg.equippedOriginalHeroInstanceId)
            .sort((a, b) => (b.gradeTier - a.gradeTier) || (a.id - b.id))
            .forEach(sg => {
                const iconUrl = runeIconUrl(sg);
                addCell(itemCell({
                    icon: iconUrl,
                    quality: sigilQuality(sg.grade),
                    lv: sg.refineLevel > 0 ? `+${sg.refineLevel}` : '',
                }),
                    () => openHvbvRuneTips(sg.id, { sigil: sg, onChanged: rerenderBag }),
                    `${sg.typeName} (${sg.gradeName})${sg.refineLevel > 0 ? ` +${sg.refineLevel}` : ''}`);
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
            // Ô mảnh chuẩn ItemShards.lua: đầu tướng + góc mảnh + icon hệ + sao (layout ItemShards)
            const ic = shardLayout
                ? shardItemCell(shardLayout, { icon: s.icon, itemId: s.itemId, itemType: s.itemType, quality: s.quality, race: s.race, stars: s.star })
                : itemCell({ icon: originalItemIconUrl(s), quality: s.count >= req ? 5 : Math.max(2, s.quality || 3) });
            mountItem(cell.el('Panel_heroitem'), ic);
            cell.bar('LoadingBar_num', Math.min(100, (s.count / req) * 100));
            cell.text('Text_heroshards_num', `${s.count}/${req}`);
            cell.root.style.cursor = 'pointer';
            if (Number(s.count || 0) >= req) {
                const dot = document.createElement('span');
                dot.style.cssText = 'position:absolute;right:4px;top:4px;width:15px;height:15px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);pointer-events:none;z-index:9';
                cell.root.appendChild(dot);
            }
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
    if (tab === 'items') {
        setBtn(left, openableChests.length ? `Mở Nhanh (${openableChests.length})` : 'Mở Nhanh', async () => {
            if (!openableChests.length) { showToast('Không có rương ngẫu nhiên nào để mở nhanh.', true); return; }
            const preview = openableChests.slice(0, 5).map(c => `${c.name} ×${c.count}`).join(', ');
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Mở Nhanh', ribbonAccent: 'Rương Túi',
                title: `Mở nhanh ${openableChests.length} loại rương?`,
                desc: `Sẽ mở toàn bộ rương ngẫu nhiên trong túi (${preview}${openableChests.length > 5 ? '…' : ''}).`,
                confirmLabel: 'Mở Ngay', confirmTone: 'gold',
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.openAllOriginalBagChests();
                    const got = (res.award || []).slice(0, 6).map(a => `${a.name} ×${a.count}`).join(', ');
                    showToast(got ? `${res.message} Nhận: ${got}` : res.message);
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    window.dispatchEvent(new Event('hvbv:refresh-bag-dot'));
                    await refreshState();
                    rerenderBag();
                    await showRewardPopup(res, { title: 'MỞ NHANH RƯƠNG', subtitle: res.message || '' });
                } catch (err) { showToast(err.message || 'Không mở nhanh được rương.', true); }
            });
        });
        if (left) left.style.filter = openableChests.length ? '' : 'grayscale(1) opacity(.65)';
        setBtn(right, null);
    } else if (tab === 'shards') {
        setBtn(left, null);
        setBtn(right, composableShards.length ? `Ghép Nhanh (${composableShards.length})` : 'Ghép Nhanh', async () => {
            if (!composableShards.length) { showToast('Chưa có mảnh anh hùng nào đủ số lượng để ghép nhanh.', true); return; }
            const preview = composableShards.slice(0, 5).map(s => `${s.name} (${s.count}/${s.shardRequired})`).join(', ');
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Ghép Nhanh', ribbonAccent: 'Mảnh Tướng',
                title: `Ghép nhanh ${composableShards.length} loại mảnh đủ điều kiện?`,
                desc: `${preview}${composableShards.length > 5 ? '…' : ''}. Tướng mới sẽ tự động vào Túi Anh Hùng (tối đa 20 tướng/lượt).`,
                confirmLabel: 'Ghép Ngay', confirmTone: 'gold',
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.composeAllOriginalHeroShards();
                    const got = (res.award || []).slice(0, 5).map(a => a.name).join(', ');
                    showToast(got ? `${res.message} (${got})` : res.message);
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    window.dispatchEvent(new Event('hvbv:refresh-bag-dot'));
                    await refreshState();
                    rerenderBag();
                    await showRewardPopup(res, { title: 'GHÉP MẢNH THÀNH CÔNG', subtitle: res.message || '' });
                } catch (err) { showToast(err.message || 'Không ghép nhanh được mảnh.', true); }
            });
        });
        if (right) right.style.filter = composableShards.length ? '' : 'grayscale(1) opacity(.65)';
    } else if (tab === 'equipment') {
        const sellableLow = (originalBag.equipments || []).filter(e => Number(e.quality || 0) <= 2 && Number(e.sellPrice || 0) > 0);
        setBtn(left, sellableLow.length ? `Bán Nhanh (${sellableLow.length})` : 'Bán Nhanh', async () => {
            if (!sellableLow.length) { showToast('Không có trang bị Trắng/Lục chưa mặc để bán nhanh.', true); return; }
            const estGold = sellableLow.reduce((acc, e) => acc + Number(e.sellPrice || 0), 0);
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Bán Nhanh', ribbonAccent: 'Trang Bị',
                title: `Bán ${sellableLow.length} trang bị phẩm chất ≤ Lục?`,
                desc: `Chỉ bán trang bị chưa mặc phẩm chất Trắng/Lục, ước tính nhận +${fmtCompact(estGold)} Vàng.`,
                confirmLabel: 'Bán Ngay', confirmTone: 'red',
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.sellOriginalBagEquipmentsBulk(2);
                    showToast(res.message);
                    await refreshState();
                    rerenderBag();
                    await showRewardPopup(res, {
                        title: 'BÁN NHANH TRANG BỊ',
                        subtitle: res.message || '',
                        fallbackItems: estGold > 0 ? [{ itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: estGold }] : [],
                    });
                } catch (err) { showToast(err.message || 'Không bán nhanh được trang bị.', true); }
            });
        });
        if (left) left.style.filter = sellableLow.length ? '' : 'grayscale(1) opacity(.65)';
        setBtn(right, null);
    } else if (tab === 'talents') {
        if (left) left.style.filter = '';
        if (right) right.style.filter = '';
        setBtn(left, 'Ghép Nhanh', () => hooks.openQuickMerge());
        setBtn(right, 'Tiệm Kỹ Năng', () => hooks.openSkillShop());
    } else if (tab === 'sigils') {
        if (left) left.style.filter = '';
        if (right) right.style.filter = '';
        setBtn(left, 'Đúc Ấn Ký', () => hooks.openCraftSigil());
        setBtn(right, 'Hợp Thành', () => openHvbvRuneCompose(null, rerenderBag));
    } else if (tab === 'dueldisk') {
        if (left) left.style.filter = '';
        if (right) right.style.filter = '';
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

        if (eq.equipmentId && Number(eq.sellPrice || 0) > 0) {
            const sellWrap = document.createElement('div');
            sellWrap.className = 'hvu';
            sellWrap.style.cssText = 'position:relative;width:388px;display:flex;align-items:center;justify-content:space-between;padding:8px 12px;border-radius:8px;background:rgba(120,86,42,.14);pointer-events:auto';
            sellWrap.innerHTML = `<span style="font:700 17px HVBV-UTM,sans-serif;color:#8a4b00;text-shadow:none">Giá bán: ${fmtCompact(eq.sellPrice)} Vàng</span>`;
            const sellBtn = document.createElement('button');
            sellBtn.type = 'button';
            sellBtn.className = 'hvu-clickable';
            sellBtn.style.cssText = 'padding:6px 18px;border-radius:8px;border:2px solid #991b1b;background:linear-gradient(#ef4444,#b91c1c);color:#fff;font:700 17px HVBV-UTM,sans-serif;cursor:pointer';
            sellBtn.textContent = 'Bán';
            sellBtn.onclick = async (ev) => {
                ev.stopPropagation();
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Bán Trang Bị', ribbonAccent: eq.name,
                    title: `Bán ${eq.name}?`,
                    desc: `Nhận +${fmtCompact(eq.sellPrice)} Vàng từ trang bị chưa mặc này.`,
                    confirmLabel: 'Bán', confirmTone: 'red',
                });
                if (!ok) return;
                withActionLock(async () => {
                    try {
                        const res = await GameApi.sellOriginalBagEquipment(eq.equipmentId);
                        showToast(res.message);
                        ui.close();
                        await refreshState();
                        if (eq.onChanged) eq.onChanged();
                        await showRewardPopup(res, {
                            title: 'BÁN TRANG BỊ',
                            subtitle: res.message || '',
                            fallbackItems: eq.sellPrice > 0 ? [{ itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: eq.sellPrice }] : [],
                        });
                    } catch (err) { showToast(err.message || 'Không bán được trang bị.', true); }
                });
            };
            sellWrap.appendChild(sellBtn);
            list.appendChild(sellWrap);
        }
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
    attachSourceButton(ui, it.itemId);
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

    const canUse = Boolean(it.usable);
    const canSell = Number(it.sellPrice || 0) > 0;
    const isSelectorBox = Boolean(it.selectorBox && (it.giftChoices || []).length);
    const maxQty = Math.max(1, Math.min(canUse ? 100 : 9999, Number(it.count || 1)));
    let qty = 1;
    let qtyLabelEl = null;
    let useTextEl = null;
    let sellTextEl = null;
    const syncQtyLabels = () => {
        if (qtyLabelEl) qtyLabelEl.textContent = `${qty} / ${maxQty}`;
        if (useTextEl) useTextEl.textContent = isSelectorBox ? 'Chọn nhận' : `Mở ×${qty}`;
        if (sellTextEl) sellTextEl.textContent = `Bán ×${qty}`;
    };
    if (!isSelectorBox && (canUse || canSell) && maxQty > 1) {
        const qtyRow = document.createElement('div');
        qtyRow.className = 'hvu';
        qtyRow.style.cssText = 'position:relative;width:440px;height:44px;display:flex;align-items:center;justify-content:center;gap:8px;pointer-events:auto';
        const mkBtn = (label, onClick) => {
            const b = document.createElement('button');
            b.type = 'button';
            b.className = 'hvu-clickable';
            b.style.cssText = 'min-width:46px;height:34px;padding:0 10px;border-radius:8px;border:2px solid #8c5a20;background:linear-gradient(#fff3d0,#e8c678);color:#4a280a;font:800 17px HVBV-UTM,sans-serif;cursor:pointer';
            b.textContent = label;
            b.onclick = (ev) => { ev.stopPropagation(); onClick(); syncQtyLabels(); };
            return b;
        };
        qtyLabelEl = document.createElement('span');
        qtyLabelEl.style.cssText = 'min-width:110px;text-align:center;font:800 18px HVBV-UTM,sans-serif;color:#4a280a;background:rgba(120,86,42,.15);border-radius:8px;padding:4px 10px;text-shadow:none';
        qtyRow.append(
            mkBtn('-10', () => { qty = Math.max(1, qty - 10); }),
            mkBtn('-', () => { qty = Math.max(1, qty - 1); }),
            qtyLabelEl,
            mkBtn('+', () => { qty = Math.min(maxQty, qty + 1); }),
            mkBtn('Tối đa', () => { qty = maxQty; }),
        );
        items.push(qtyRow);
    }
    if (canUse || canSell) {
        const btns = ui.clone('Panel_change_btn_1');
        if (btns) {
            btns.show('Button_use', canUse);
            btns.show('Button_sell', canSell);
            useTextEl = btns.text('Text_use', isSelectorBox ? 'Chọn nhận' : 'Mở rương');
            sellTextEl = btns.text('Text_sell', 'Bán ×1');
            syncQtyLabels();
            if (canUse) {
                btns.click('Button_use', async () => {
                    if (isSelectorBox) {
                        ui.close();
                        await openTipsSelectModal({
                            choices: it.giftChoices.map((c) => ({
                                choiceId: c.index,
                                itemId: c.itemId,
                                name: c.name,
                                iconUrl: `/classic-game/res/icon/Item/item_${c.icon || c.itemId}.png`,
                                quality: c.quality || q,
                                packCount: c.count,
                            })),
                            maxQty: Math.max(1, Math.min(100, Number(it.count || 1))),
                            allowQty: Number(it.count || 1) > 1,
                            confirmLabel: 'Nhận',
                            onConfirm: async ({ choice, quantity }) => {
                                let ok = false;
                                await withActionLock(async () => {
                                    try {
                                        const res = await GameApi.useOriginalBagItem(it.itemId, quantity, choice.choiceId);
                                        const got = (res.award || []).map((a) => `${a.name} ×${a.count}`).join(', ');
                                        showToast(got ? `${res.message} Nhận: ${got}` : res.message);
                                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                                        if (onChanged) await onChanged();
                                        ok = true;
                                        await showRewardPopup(res, {
                                            title: 'MỞ HỘP QUÀ',
                                            subtitle: it.name || '',
                                            fallbackItems: [{ itemId: choice.itemId, name: choice.name, icon: choice.iconUrl, quality: choice.quality || q, count: (choice.packCount || 1) * quantity }],
                                        });
                                    } catch (e) {
                                        showToast(e.message || 'Không thể mở hộp quà', true);
                                    }
                                });
                                return ok;
                            },
                        });
                        return;
                    }
                    await withActionLock(async () => {
                        try {
                            const res = await GameApi.useOriginalBagItem(it.itemId, qty, null);
                            const got = (res.award || []).map(a => `${a.name} ×${a.count}`).join(', ');
                            showToast(got ? `${res.message} Nhận: ${got}` : res.message);
                            ui.close();
                            document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        window.dispatchEvent(new Event('hvbv:refresh-bag-dot'));
                        await refreshState();
                        if (onChanged) onChanged();
                            await showRewardPopup(res, { title: 'MỞ VẬT PHẨM', subtitle: it.name || '' });
                        } catch (err) { showToast(err.message || 'Không sử dụng được vật phẩm', true); }
                    });
                });
            }
            if (canSell) {
                btns.click('Button_sell', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.sellOriginalBagItem(it.itemId, qty);
                        showToast(res.message);
                        ui.close();
                        window.dispatchEvent(new Event('hvbv:refresh-bag-dot'));
                        await refreshState();
                        if (onChanged) onChanged();
                        await showRewardPopup(res, {
                            title: 'BÁN VẬT PHẨM',
                            subtitle: res.message || '',
                            fallbackItems: (it.sellPrice || 0) > 0 ? [{ itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: Number(it.sellPrice) * qty }] : [],
                        });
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
    const maxTimes = Math.min(20, Math.floor(Number(s.count || 0) / req));
    if (maxTimes <= 0) {
        showToast(`${s.name}: cần đủ ${req} mảnh để ghép anh hùng (đang có ${s.count}/${req}).`, true);
        return;
    }
    const times = maxTimes;
    const ok = await openComicConfirmModal({
        ribbonPrefix: 'Ghép Mảnh Gốc',
        ribbonAccent: s.name,
        title: `Ghép ${s.name} (×${times})?`,
        desc: `Tiêu hao ${req * times} mảnh (đang có ${s.count}/${req}) để triệu hồi ${times} anh hùng gốc mới vào Túi Anh Hùng.`,
        confirmLabel: `Ghép ×${times}`,
        confirmTone: 'gold'
    });
    if (!ok) return;
    withActionLock(async () => {
        try {
            const res = await GameApi.composeOriginalHeroShards(s.itemId, times);
            const got = (res.award || []).map(a => a.name).join(', ');
            showToast(got ? `Ghép thành công: ${got}!` : res.message);
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            window.dispatchEvent(new Event('hvbv:refresh-bag-dot'));
            await refreshState();
            if (onChanged) onChanged();
            await showRewardPopup(res, { title: 'GHÉP MẢNH ANH HÙNG', subtitle: res.message || '' });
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
    ui.text('Text_shards_type', '');
    ui.text('Text_num_title', 'Số lượng:');
    ui.text('Text_num', String(g.items.length));

    const fn = ui.clone('Panel_function');
    const fd = fn.text('Text_basic_des', 'Loại:');
    const fv = fn.text('Text_basic_des_0', `Thiên Phú bậc ${ROMAN[t.grade]} — lĩnh hội cho tướng`);
    if (fd) { fd.style.fontSize = '18px'; fd.style.left = '10px'; }
    if (fv) { fv.style.left = '72px'; fv.style.width = '312px'; fv.style.fontSize = '18px'; fv.style.justifyContent = 'flex-start'; }
    fn.hide('Panel_item_type');
    const items = [fn.root, accountBlock(ui, t.description || '')];
    if (t.grade < (t.maxGrade || 4) && t.nextGradeDescription) {
        items.push(accountBlock(ui, `Bậc ${ROMAN[t.grade + 1]}: ${t.nextGradeDescription}`, '#a15c00'));
    }
    if (t.grade < (t.maxGrade || 4)) {
        const mergeCost = Number(t.mergeGoldCost || 0);
        items.push(accountBlock(ui, `Ghép lên bậc ${ROMAN[t.grade + 1]}: cần 3 chip cùng bậc${mergeCost > 0 ? ` + ${fmtCompact(mergeCost)} Vàng` : ''}`, '#5e4324'));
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
                await refreshState({ force: true });
                rerenderBag();
                await showRewardPopup(res, {
                    title: 'TÁCH THIÊN PHÚ',
                    subtitle: `${t.name} ${ROMAN[t.grade]}`,
                    fallbackItems: [{ itemId: 8028, name: 'Mảnh Ấn Ký', icon: 8028, quality: 4, count: per }],
                });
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
                await refreshState({ force: true });
                rerenderBag();
                await showRewardPopup(res, {
                    title: 'GHÉP THIÊN PHÚ',
                    subtitle: res.message || '',
                    fallbackItems: [{ name: `${t.name} ${ROMAN[t.grade + 1] || ''}`, iconHtml: renderTalentIcon(t.talentCode, t.grade + 1, 100), quality: talentQuality(t.grade + 1), count: 1, desc: t.description || '' }],
                });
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
 * Popup thông báo rõ nguyên liệu Tinh Luyện Ấn Ký (TAB_RuneRefine) + hiệu quả cộng thêm rồi mới xác nhận tinh luyện.
 */
export async function confirmAndRefineOriginalRune(sigilId, sg = null, onSuccess = null) {
    let preview;
    try {
        preview = await GameApi.getOriginalRuneRefinePreview(sigilId);
    } catch (e) {
        showToast(e.message || 'Không tải được thông tin Tinh Luyện Ấn Ký.', true);
        return false;
    }
    if (!preview || !preview.canRefine) {
        showToast(preview?.nextBonusDesc || 'Ấn Ký không thể Tinh Luyện thêm.', true);
        return false;
    }

    const fmtNum = (n) => Number(n || 0).toLocaleString('vi-VN');
    const costLines = (preview.costs || []).map((c) => {
        const enough = Number(c.owned || 0) >= Number(c.required || 0);
        return `• ${c.name}: có ${fmtNum(c.owned)} / cần ${fmtNum(c.required)} ${enough ? '✓' : '(Thiếu)'}`;
    });
    const descLines = [
        preview.nextBonusDesc || `Tinh luyện lên +${preview.nextRefineLevel}`,
        '',
        'Nguyên liệu cần thiết (TAB_RuneRefine):',
        ...(costLines.length ? costLines : ['• Đá Tinh Luyện Ấn Ký (1057)']),
    ];

    let subText = '';
    if (preview.hasAllItems) {
        subText = 'Đủ nguyên liệu trong túi — xác nhận sẽ tiêu hao nguyên liệu trên.';
    } else if (Number(preview.playerGems || 0) >= Number(preview.fallbackGemCost || 0)) {
        subText = `Chưa đủ nguyên liệu — có thể bù bằng ${fmtNum(preview.fallbackGemCost)} Kim Cương (hiện có ${fmtNum(preview.playerGems)} KC).`;
    } else {
        subText = `Không đủ nguyên liệu và không đủ ${fmtNum(preview.fallbackGemCost)} Kim Cương (hiện có ${fmtNum(preview.playerGems)} KC).`;
    }

    const iconUrl = runeIconUrl(sg || { grade: preview.gradeName === 'Vàng' ? 'GOLD' : 'RED' });
    const ok = await openComicConfirmModal({
        ribbonPrefix: 'Tinh Luyện',
        ribbonAccent: `+${preview.nextRefineLevel}/${preview.maxRefineLevel}`,
        avatarHtml: `<img src="${iconUrl}" alt="" style="width:62px;height:62px;object-fit:contain">`,
        title: `${preview.sigilName} (${preview.gradeName}) +${preview.currentRefineLevel} → +${preview.nextRefineLevel}`,
        desc: descLines.join('\n'),
        sub: subText,
        confirmLabel: preview.hasAllItems ? 'Xác nhận Tinh Luyện' : `Dùng ${fmtNum(preview.fallbackGemCost)} KC`,
        cancelLabel: 'Hủy',
    });
    if (!ok) return false;

    try {
        const res = await GameApi.refineOriginalRune(sigilId);
        showToast(res?.message || `Tinh Luyện Ấn Ký lên +${preview.nextRefineLevel} thành công!`);
        await refreshState({ force: true });
        if (typeof onSuccess === 'function') await onSuccess(res);
        return true;
    } catch (e) {
        showToast(e.message || 'Không tinh luyện được Ấn Ký.', true);
        return false;
    }
}

/**
 * @param {number} sigilId
 * @param {{hero?:object, slotIndex?:number, equipped?:boolean, sigil?:object, fromRuneList?:boolean, onChange?:Function, onChanged?:Function}} ctx
 */
export async function openHvbvRuneTips(sigilId, ctx = {}) {
    const targetId = Number(sigilId);
    // Ấn Ký kế thừa có thể đã đổi loại theo nghề nên dùng bản server tính, không lấy bản trong túi
    const source = (state.data?.sigils || []).find(s => Number(s.id) === targetId) || null;
    let sg = ctx.inherited ? ctx.sigil : source;
    if (!sg) {
        await refreshState({ force: true }).catch(() => {});
        sg = (state.data?.sigils || []).find(s => Number(s.id) === targetId) || ctx.sigil || null;
    }
    if (!sg) {
        showToast('Không tìm thấy thông tin Ấn Ký.', true);
        return null;
    }
    const notifyChanged = async () => {
        if (typeof ctx.onChanged === 'function') await ctx.onChanged();
        else rerenderBag();
    };
    const ui = await openHvbvScreen('UITipsRunes');
    const q = sigilQuality(sg.grade);
    const refLv = Number(sg.refineLevel || 0);
    ui.img('Image_show_pes', uiTex(`icon_tipsquality_tipsquality_${Math.min(6, q + 1)}.png`));
    mountItem(ui.el('Panel_item'), itemCell({
        icon: runeIconUrl(sg),
        quality: q,
        lv: refLv > 0 ? `+${refLv}` : '',
    }));
    const nm = ui.text('Text_runes_name', `${sg.typeName} (${sg.gradeName})${refLv > 0 ? ` +${refLv}` : ''}`);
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
    const statLines = [...(sg.statLines || [])];
    if (refLv > 0) {
        statLines.push({ label: 'Tinh luyện', value: `+${refLv}` });
    }
    if (sg.pendingReforge) {
        statLines.push({ label: 'Đúc lại', value: 'Chưa lưu' });
    }
    statLines.forEach(st => {
        const a = ui.clone('Panel_basic_att');
        const id = ATTR_ICON[st.label];
        if (id) a.img('Image_att_type', uiTex(`icon_uiattribute_attribute_${id}.png`));
        const an = a.text('Text_basic_name', `${st.label}:`);
        const val = String(st.value ?? '');
        const av = a.text('Text_basic_num', val);
        if (an) an.style.color = '#6b4f2c';
        if (av) { av.style.color = st.label === 'Đúc lại' ? '#15803d' : '#c2410c'; av.style.fontSize = '22px'; }
        bl.appendChild(a.root);
    });
    growKeepTop(basic.root, 40 * Math.max(0, statLines.length - 1), bl);
    items.push(basic.root);
    // kỹ năng Ấn Ký
    const skills = [];
    if (sg.skill1Code) skills.push({ code: sg.skill1Code, name: sg.skill1Name, grade: sg.skill1Grade, desc: sg.skill1Desc });
    if (sg.skill2Code) skills.push({ code: sg.skill2Code, name: sg.skill2Name, grade: sg.skill2Grade, desc: sg.skill2Desc });
    if (skills.length) {
        const sp = ui.clone('Panel_runes_skill');
        sp.text('Text_runes_des', 'Kỹ năng Ấn Ký');
        // UITipsRunes: báo kỹ năng đã đổi loại theo nghề
        sp.show('Text_reson_1', Boolean(ctx.inherited && source
            && (source.skill1Code !== sg.skill1Code || source.skill2Code !== sg.skill2Code)));
        const converted = sp.el('Text_reson_1');
        if (converted) Object.assign(converted.style, { left: '150px', width: '240px', justifyContent: 'flex-end', whiteSpace: 'nowrap' });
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
    // nút thao tác (nhận diện chuẩn cả tướng gốc equippedOriginalHeroInstanceId)
    const equipped = Boolean(ctx.hero && (sg.equippedHeroId || sg.equippedOriginalHeroInstanceId || ctx.equipped));
    const canRefine = Boolean(sg.canRefine ?? ((sg.grade === 'RED' || sg.grade === 'GOLD') && refLv < 3));
    const bp = ui.clone(equipped ? 'Panel_unloads_btn' : 'Panel_puton_btn');
    bp.text('Text_recast', sg.pendingReforge ? 'Đúc Lại*' : 'Đúc Lại');
    bp.text('Text_compose', 'Hợp Thành');
    bp.text('Text_hardening', 'Tinh Luyện');
    bp.click('Button_recast', () => {
        ui.close();
        openHvbvRuneRecast(sg.id, { sigil: sg, onChanged: notifyChanged });
    });
    const runRefine = () => withActionLock(async () => {
        await confirmAndRefineOriginalRune(sg.id, sg, async () => {
            ui.close();
            await notifyChanged();
        });
    });
    bp.click('Button_hardening', runRefine);

    if (equipped) {
        bp.text('Text_change', 'Thay');
        bp.text('Text_unloads', 'Gỡ');
        if (canRefine) {
            bp.show('Button_hardening');
            bp.hide('Button_compose');
        } else if (sg.nextGradeName) {
            bp.hide('Button_hardening');
            bp.show('Button_compose');
            bp.enable('Button_compose', true);
            bp.click('Button_compose', () => {
                ui.close();
                openHvbvRuneCompose(sg.id, notifyChanged);
            });
        } else {
            bp.hide('Button_hardening');
            bp.hide('Button_compose');
        }
        bp.click('Button_change', () => {
            ui.close();
            if (ctx.fromRuneList) return; // Đã có danh sách UIMyHeroRune mở sẵn bên dưới
            if (typeof ctx.onChange === 'function') ctx.onChange();
            else openHvbvRuneList(ctx.hero, ctx.slotIndex, {});
        });
        bp.click('Button_unloads', () => withActionLock(async () => {
            try {
                await GameApi.unequipOriginalRune(ctx.hero.id, ctx.slotIndex);
                ui.close();
                showToast(`Đã gỡ [${sg.typeName}] trả về Túi Đồ!`);
                await refreshState({ force: true });
                await notifyChanged();
            } catch (e) { showToast(e.message || 'Không gỡ được Ấn Ký.', true); }
        }));
    } else {
        bp.hide('Button_puton');
        bp.text('Text_resolve', 'Phân Giải');
        if (canRefine && !sg.nextGradeName) {
            // Ấn Ký Vàng < +3: thay nút Hợp Thành (disabled) bằng Tinh Luyện
            bp.hide('Button_compose');
            bp.show('Button_hardening');
        } else if (canRefine && sg.nextGradeName) {
            // Ấn Ký Đỏ < +3: giữ Hợp Thành (trên trái) & đặt Tinh Luyện ở góc dưới phải (vị trí Button_puton)
            bp.show('Button_compose');
            bp.enable('Button_compose', true);
            const putonBtn = bp.el('Button_puton');
            const hardBtn = bp.el('Button_hardening');
            if (hardBtn && putonBtn) {
                hardBtn.style.left = putonBtn.style.left;
                hardBtn.style.bottom = putonBtn.style.bottom;
            }
            bp.show('Button_hardening');
        } else {
            bp.hide('Button_hardening');
            bp.show('Button_compose');
            bp.enable('Button_compose', Boolean(sg.nextGradeName));
        }
        bp.click('Button_compose', () => {
            if (!sg.nextGradeName) { showToast('Ấn Ký đã đạt phẩm tối đa.', true); return; }
            ui.close();
            openHvbvRuneCompose(sg.id, notifyChanged);
        });
        bp.click('Button_resolve', async () => {
            const gain = SIGIL_SHARDS[sg.grade] || 0;
            const sk = skills.map(s => `${s.name} ${ROMAN[s.grade] || ''}`).join(' + ');
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Phân giải', ribbonAccent: 'Ấn Ký', sectionTitle: 'Phân giải Ấn Ký thành Mảnh Ấn Ký',
                avatarHtml: renderSigilIcon(sg.sigilType, sg.grade, 46),
                title: `${sg.typeName} (${sg.gradeName})${refLv > 0 ? ` +${refLv}` : ''}`,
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
                    await refreshState({ force: true });
                    await notifyChanged();
                    await showRewardPopup(res, {
                        title: 'PHÂN GIẢI ẤN KÝ',
                        subtitle: `${sg.typeName} (${sg.gradeName})`,
                        fallbackItems: [{ itemId: 8028, name: 'Mảnh Ấn Ký', icon: 8028, quality: 4, count: gain }],
                    });
                } catch (e) { showToast(e.message, true); }
            });
        });
    }
    items.push(ctx.inherited ? inheritedNotice(ui) : bp.root);
    // Ẩn toàn bộ template ngoài khung để không rò text placeholder ("Xem Thiên Phú", "99%", "Đang kế thừa...")
    ['Panel_basic', 'Panel_runes_skill', 'Panel_basic_att', 'Panel_skill_att',
        'Panel_puton_btn', 'Panel_unloads_btn', 'Panel_unloads_btn_1', 'Panel_unloads_btn_2',
        'Panel_reson'].forEach(n => ui.hide(n));
    stackPanel({ panel: ui.el('Panel_tips_show'), bg: ui.el('Image_Sure_Gg'), list: ui.el('ListView_show'), items, padBottom: 22 });
    return ui;
}

// ------------------------------------------------------------------ Tiệm Kỹ Năng (UIShopCentre › Kỹ năng)
/** Bán vật phẩm Thiên Phú Cấp I: trang "Mảnh Ấn Ký" (giá chip gốc, không tốn Vàng) và trang "Tinh Hoa" (Tinh Hoa + Vàng). */
export async function openHvbvSkillShop(onClose) {
    if (!state.data?.talentCatalog?.length) {
        await refreshState().catch(() => {});
    }
    const ui = await openHvbvScreen('UIShopCentre', { touchClose: false, onClose });
    let mode = 'SIGIL_SHARD';
    ['Button_type_1', 'Button_type_2', 'Button_type_3', 'Button_type_5'].forEach(n => ui.hide(n));
    const tabBtn = ui.el('Button_type_4');
    if (tabBtn) {
        tabBtn.style.left = '0px';
        const tabTxt = tabBtn.querySelector('[data-n="Text_name"]');
        if (tabTxt) { tabTxt.textContent = 'Kỹ Năng'; tabTxt.style.color = '#ffe873'; }
    }
    ['Panel_skin', 'Panel_item_show', 'Panel_hero_show', 'Panel_skin_show', 'Panel_prop_show',
        'ListView_shop', 'Button_refresh_free', 'Button_refresh', 'Panel_layers',
        'Text_refresh', 'Text_refresh_times', 'Text_refresh_free', 'Text_refresh_free_time',
        'Text_refresh_time', 'Text_time', 'Text_des10'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ['Image_btn_3', 'Image_btn_4', 'Image_btn_5', 'Image_btn_6'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|%s/.test(el.textContent || '')) el.textContent = '';
    });
    ui.show('Panel_integral');
    ui.show('Panel_skill_show');
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    const coin2 = ui.el('Image_cost_coin_2_bg');
    if (coin2) coin2.style.left = `${110 - 75}px`;

    const shardSrc = srcOf(renderItemIcon('SIGIL_SHARD', 60));
    const essSrc = srcOf(renderItemIcon('TALENT_ESSENCE', 60));
    const goldSrc = srcOf(renderItemIcon('GOLD_POUCH', 60));

    const draw = () => {
        const p = state.data?.profile || {};
        const byShard = mode === 'SIGIL_SHARD';
        [['Image_btn_1', 'Mảnh Ấn Ký', 'SIGIL_SHARD'], ['Image_btn_2', 'Tinh Hoa', 'ESSENCE']].forEach(([n, label, m]) => {
            const b = ui.el(n);
            if (!b) return;
            b.classList.remove('hvu-hide');
            b.classList.add('hvu-clickable');
            b.style.backgroundImage = `url('${uiTex(m === mode ? 'ui_shopcentre_4.png' : 'ui_shopcentre_5.png')}')`;
            b.style.cursor = 'pointer';
            b.style.pointerEvents = 'auto';
            b.style.width = '136px';
            b.style.left = n === 'Image_btn_1' ? '0px' : '146px';
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) {
                t.textContent = label;
                t.style.color = m === mode ? '#3b2200' : '#ffffff';
                t.style.textShadow = m === mode ? '0 1px 0 rgba(255,255,255,.5)' : '0 1px 2px #000';
                t.style.fontSize = '18px';
                t.style.left = '0px';
                t.style.width = '136px';
                t.style.justifyContent = 'center';
            }
            b.onclick = (ev) => { ev.stopPropagation(); mode = m; draw(); };
        });
        // số dư ở thanh dưới
        if (byShard) {
            if (shardSrc) ui.img('Image_cost_coin_1', shardSrc);
            ui.text('Text_cost_coin_1', fmtCompact(p.sigilShards || 0));
            if (coin2) ui.hide(coin2);
        } else {
            if (essSrc) ui.img('Image_cost_coin_1', essSrc);
            ui.text('Text_cost_coin_1', fmtCompact(p.talentEssence || 0));
            if (coin2) ui.show(coin2);
            if (goldSrc) ui.img('Image_cost_coin_2', goldSrc);
            ui.text('Text_cost_coin_2', fmtCompact(p.gold || 0));
        }
        const list = ui.el('ListView_shop_integral');
        if (!list) return;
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
                let name = c.el('Text_item_name');
                const nameHost = cell.querySelector('[data-n="Panel_5"], [data-n="Panel_6"], [data-n="Panel_7"]') || c.el('Image_infor');
                if (!name && nameHost) {
                    name = document.createElement('div');
                    name.className = 'hvu hvu-text';
                    name.dataset.n = 'Text_item_name';
                    nameHost.appendChild(name);
                }
                if (name) {
                    name.textContent = t.name;
                    name.style.display = 'flex';
                    name.style.position = 'absolute';
                    name.style.left = '0px';
                    name.style.top = '0px';
                    name.style.bottom = 'auto';
                    name.style.width = '140px';
                    name.style.height = '30px';
                    name.style.alignItems = 'center';
                    name.style.justifyContent = 'center';
                    name.style.whiteSpace = 'nowrap';
                    name.style.overflow = 'hidden';
                    name.style.textOverflow = 'ellipsis';
                    name.style.textAlign = 'center';
                    name.style.fontSize = '17px';
                    name.style.fontWeight = '800';
                    name.style.color = '#4a2508';
                    name.style.textShadow = 'none';
                }
                const price = byShard ? (t.learnShardCost || 0) : (t.learnEssenceCost || 0);
                const goldUnit = byShard ? 0 : (t.learnGoldCost || 0);
                const ic = c.el('Image_item_icon');
                if (ic) {
                    ic.style.backgroundImage = `url('${byShard ? shardSrc : essSrc}')`;
                    ic.style.backgroundSize = 'contain';
                }
                const cost = c.el('Text_cost_num');
                if (cost) {
                    cost.textContent = byShard ? fmtCompact(price) : `${fmtCompact(price)} (+${fmtCompact(goldUnit)}V)`;
                    cost.style.fontSize = byShard ? '19px' : '15px';
                    cost.style.whiteSpace = 'nowrap';
                    const have = byShard ? (p.sigilShards || 0) >= price : ((p.talentEssence || 0) >= price && (p.gold || 0) >= goldUnit);
                    cost.style.color = have ? '#ffffff' : '#ff6b6b';
                }
                cell.style.cursor = 'pointer';
                cell.classList.add('hvu-clickable');
                cell.onclick = async (ev) => {
                    ev.stopPropagation();
                    const curP = state.data?.profile || {};
                    const bal = byShard ? (curP.sigilShards || 0) : (curP.talentEssence || 0);
                    const maxByGold = goldUnit > 0 ? Math.floor((curP.gold || 0) / goldUnit) : 10;
                    const maxByMain = price > 0 ? Math.floor(bal / price) : 10;
                    const maxCanBuy = Math.max(1, Math.min(10, maxByMain, maxByGold));
                    const qty = await openShopBuyModal({
                        itemCellOpts: {
                            iconHtml: renderTalentIcon(t.code, 1, 100),
                            quality: talentQuality(1),
                        },
                        name: `${t.name} I`,
                        currencyIcon: byShard ? shardSrc : essSrc,
                        currencyName: byShard ? 'Mảnh Ấn Ký' : `Tinh Hoa (+${fmtCompact(goldUnit)} Vàng/cái)`,
                        unitPrice: price,
                        balance: bal,
                        stockText: byShard
                            ? `Mảnh Ấn Ký: ${fmtCompact(bal)}`
                            : `Tinh Hoa: ${fmtCompact(bal)} • Vàng: ${fmtCompact(curP.gold || 0)}`,
                        maxQty: maxCanBuy,
                        confirmLabel: 'Mua',
                    });
                    if (!qty) return;
                    if (!byShard && (curP.gold || 0) < goldUnit * qty) {
                        showToast(`Không đủ Vàng (cần ${fmtCompact(goldUnit * qty)} Vàng).`, true);
                        return;
                    }
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.craftTalentItems(t.code, qty, mode);
                            showToast(`Đã mua [${t.name} I ×${qty}] — xem trong Túi › Thiên Phú.`);
                            await refreshState({ force: true });
                            rerenderBag();
                            draw();
                            await showRewardPopup(res, {
                                title: 'MUA KỸ NĂNG THIÊN PHÚ',
                                fallbackItems: [{ name: `${t.name} I`, iconHtml: renderTalentIcon(t.code, 1, 100), quality: talentQuality(1), count: qty, desc: t.description || '' }],
                            });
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

