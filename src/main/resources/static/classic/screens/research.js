// Classic — Nghiên Cứu (UIResearchChoice + UIResearch: Thức Tỉnh & Điều Trả)
// & Cổng Xuyên Không (UIBackOff: Giải Ước Anh Hùng 7-9★, Đổi Khế Ước 10★+, Giải Ước Cao Cấp 10★+ → 9★) chuẩn CSB gốc APK.
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { playHeroVoice, playLevelUpSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openItemDetailModal, openRewardModal, openRuleModal, openShopBuyModal } from '../core/confirm.js';
import { openShopCentre } from './misc.js';
import { openNativeStarUpResult } from './original-hero-popups.js';

const ICON_BASE = '/classic-game/res/icon/';
const IMG_BASE = '/classic-game/res/images/';
const HEAD = `${ICON_BASE}HeroHead/herohead_`;
const DRAW = `${ICON_BASE}HeroDraw/herodraw_`;
const ITEM_IC = `${ICON_BASE}Item/item_`;
const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    7: 'common_382.png',
};
const RACE_NAMES = {
    1: 'Khoa Học',
    2: 'Ma Pháp',
    3: 'Chiến Đấu',
    4: 'Thần Minh',
    5: 'Ác Ma',
    7: 'Hỗn Loạn',
};

let cachedItemHeroLayout = null;
async function getItemHeroLayout() {
    if (!cachedItemHeroLayout) cachedItemHeroLayout = await loadLayout('ItemHero');
    return cachedItemHeroLayout;
}

function scrubPlaceholderText(root) {
    root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|%s|456789|JO太郎|Text Label/.test(el.textContent || '')) {
            el.textContent = '';
        }
    });
}

function mountCleanPortrait(host, modelId, { width = '100%', height = '100%', bottom = '0px' } = {}) {
    if (!host) return;
    host.innerHTML = '';
    if (!modelId) return;
    const img = document.createElement('img');
    img.src = `${DRAW}${modelId}.png`;
    img.alt = '';
    img.style.cssText = `position:absolute;left:50%;bottom:${bottom};transform:translateX(-50%);width:${width};height:${height};`
        + 'object-fit:contain;object-position:center bottom;pointer-events:none;filter:drop-shadow(0 8px 16px rgba(0,0,0,.6))';
    img.onerror = () => { img.onerror = null; img.src = `${HEAD}${modelId}.png`; };
    host.appendChild(img);
}

async function fetchOwnedWithCatalog() {
    const [col, form] = await Promise.all([
        GameApi.getOriginalHeroCollection(),
        GameApi.getOriginalHeroFormation().catch(() => ({ slots: [] })),
    ]);
    const deployed = new Set((form?.slots || []).map(s => Number(s.originalHeroInstanceId)).filter(Boolean));
    const entries = col?.heroes || [];
    const owned = entries.flatMap(entry => {
        const originalHeroId = Number(entry.originalHeroId);
        const meta = entry.source || {};
        return (entry.instances || []).map(inst => ({
            ...inst,
            instanceId: Number(inst.instanceId ?? inst.id),
            originalHeroId,
            stars: Number(inst.stars || meta.initialStar || 5),
            level: Number(inst.level || 1),
            locked: !!inst.locked,
            breakthrough: Number(inst.breakthroughLevel ?? inst.breakthrough ?? 0),
            name: meta.originalName || meta.name || `Anh Hùng #${originalHeroId}`,
            race: Number(meta.race || 1),
            quality: Number(meta.quality || (Number(inst.stars || 5) >= 6 ? 5 : 4)),
            modelId: inst.selectedModelId || meta.modelId || String(originalHeroId),
            deployed: deployed.has(Number(inst.instanceId ?? inst.id)),
        }));
    });
    owned.sort((a, b) => (b.stars - a.stars) || (b.level - a.level) || (a.originalHeroId - b.originalHeroId));
    return { owned, deployed };
}

function makeHeroCell(itemHeroLayout, h, { size = 104, selected = false, locked = false, deployed = false, onClick } = {}) {
    const cell = heroItemCell(itemHeroLayout, {
        size,
        quality: h.stars >= 10 ? 6 : (h.stars >= 6 ? 5 : (h.stars >= 5 ? 4 : 3)),
        icon: `${HEAD}${h.modelId}.png`,
        raceTex: RACE_ICONS[h.race] || 'common_33.png',
        level: h.level,
        stars: h.stars,
        selected,
        locked,
        deployed,
    });
    cell.classList.add('hvu-clickable');
    cell.style.position = 'relative';
    cell.style.left = '';
    cell.style.bottom = '';
    cell.title = `${h.name} (${RACE_NAMES[h.race] || ''}) • ${h.stars}★ Lv.${h.level}`;
    if (onClick) cell.onclick = (ev) => { ev.stopPropagation(); onClick(h); };
    return cell;
}

/** Popup chọn tướng chuẩn CSB gốc UIBackOffChoice.csb (dùng cho Giải Ước, Đổi Khế Ước, Giải Ước Cao Cấp & Chọn phôi Thức Tỉnh). */
async function openBackOffChoiceModal({
    heroes = [],
    dolls = [],
    maxSelect = 1,
    initialHeroIds = [],
    initialDollCounts = {},
    sameHeroIdOnly = false,
    descText = 'Chọn Anh Hùng tương ứng',
    onConfirm,
}) {
    const itemHeroLayout = await getItemHeroLayout();
    const ui = await openHvbvScreen('UIBackOffChoice', { touchClose: true });
    ui.overlay.style.zIndex = '1420';
    scrubPlaceholderText(ui.root);
    ui.hide('Panel_shards');
    const linePanel = ui.root.querySelector('[data-n="Panel_line"]');
    if (linePanel) linePanel.classList.add('hvu-hide');

    ui.text('Text_des', descText);
    ui.text('Text_choose', 'Chọn');

    const pickedHeroes = new Set(initialHeroIds.map(Number));
    const pickedDolls = new Map(Object.entries(initialDollCounts).map(([k, v]) => [Number(k), Number(v)]));

    const totalPicked = () => {
        let sum = pickedHeroes.size;
        for (const v of pickedDolls.values()) sum += v;
        return sum;
    };

    const list = ui.el('ListView_hero');
    const render = () => {
        ui.text('Text_select_num', `Đã chọn: ${totalPicked()}/${maxSelect}`);
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px';
        list.style.alignContent = 'flex-start';

        if (!heroes.length && !dolls.length) {
            const em = document.createElement('div');
            em.style.cssText = 'width:100%;padding:56px 16px;text-align:center;color:#5c3310;font:700 20px HVBV-UTM,sans-serif';
            em.textContent = 'Không có Anh Hùng phù hợp trong kho.';
            list.appendChild(em);
            return;
        }

        // Búp Bê phôi (nếu có trong chế độ chọn phôi Thức Tỉnh)
        dolls.forEach((d) => {
            const used = pickedDolls.get(d.itemId) || 0;
            const slot = ui.clone('Panel_shards');
            if (!slot) return;
            const wrap = slot.root;
            wrap.style.position = 'relative';
            wrap.style.left = '';
            wrap.style.bottom = '';
            slot.hide('Image_addbg');
            slot.hide('Image_lock');
            slot.text('Text_heroname', `${d.name} (${used}/${d.count})`);
            const tn = slot.el('Text_heroname');
            if (tn) { tn.style.width = '104px'; tn.style.fontSize = '13px'; tn.style.color = '#fff'; tn.style.textShadow = '0 1px 3px #000'; tn.style.overflow = 'hidden'; tn.style.textOverflow = 'ellipsis'; }
            const box = slot.el('Panel_heroitem');
            const ic = itemCell({
                size: 94,
                quality: d.star >= 6 ? 5 : 4,
                icon: `${ITEM_IC}${d.icon}.png`,
                count: used > 0 ? `${used}/${d.count}` : `x${d.count}`,
            });
            if (used > 0) ic.style.outline = '3px solid #22c55e';
            if (box) mountItem(box, ic);
            wrap.classList.add('hvu-clickable');
            wrap.onclick = (ev) => {
                ev.stopPropagation();
                if (used < d.count && totalPicked() < maxSelect) {
                    pickedDolls.set(d.itemId, used + 1);
                } else if (used > 0) {
                    pickedDolls.delete(d.itemId);
                } else {
                    showToast(`Chỉ được chọn tối đa ${maxSelect} mục.`, true);
                }
                render();
            };
            list.appendChild(wrap);
        });

        heroes.forEach((h) => {
            const isSel = pickedHeroes.has(h.instanceId);
            const slot = ui.clone('Panel_shards');
            if (!slot) return;
            const wrap = slot.root;
            wrap.style.position = 'relative';
            wrap.style.left = '';
            wrap.style.bottom = '';
            slot.hide('Image_addbg');
            slot.hide('Image_lock');
            const tn = slot.el('Text_heroname');
            if (tn) {
                tn.textContent = h.name;
                tn.style.width = '102px';
                tn.style.left = '-3px';
                tn.style.fontSize = '14px';
                tn.style.color = '#fff';
                tn.style.textShadow = '-1px 0 #000,1px 0 #000,0 -1px #000,0 1px #000';
                tn.style.overflow = 'hidden';
                tn.style.textOverflow = 'ellipsis';
                tn.style.justifyContent = 'center';
            }
            const box = slot.el('Panel_heroitem');
            const cell = makeHeroCell(itemHeroLayout, h, {
                size: 96,
                selected: isSel,
                locked: h.locked,
                deployed: h.deployed,
                onClick: () => {
                    if (h.locked) { showToast('Anh Hùng này đang bị khóa.', true); return; }
                    if (maxSelect === 1) {
                        if (isSel) pickedHeroes.clear();
                        else { pickedHeroes.clear(); pickedHeroes.add(h.instanceId); }
                        render();
                        return;
                    }
                    if (isSel) {
                        pickedHeroes.delete(h.instanceId);
                        render();
                        return;
                    }
                    if (totalPicked() >= maxSelect) {
                        showToast(`Đã chọn đủ ${maxSelect}/${maxSelect}.`, true);
                        return;
                    }
                    if (sameHeroIdOnly && pickedHeroes.size > 0) {
                        const firstId = [...pickedHeroes][0];
                        const firstHero = heroes.find(x => x.instanceId === firstId);
                        if (firstHero && firstHero.originalHeroId !== h.originalHeroId) {
                            showToast('Đổi Khế Ước yêu cầu tất cả bản thể 5★ phải là CÙNG 1 Anh Hùng!', true);
                            return;
                        }
                    }
                    pickedHeroes.add(h.instanceId);
                    render();
                },
            });
            if (box) mountItem(box, cell);
            list.appendChild(wrap);
        });
    };

    ui.click('Button_choose', () => {
        const resHeroes = heroes.filter(h => pickedHeroes.has(h.instanceId));
        const resDollIds = [];
        for (const [id, cnt] of pickedDolls.entries()) {
            for (let i = 0; i < cnt; i++) resDollIds.push(id);
        }
        ui.close();
        if (onConfirm) onConfirm(resHeroes, resDollIds);
    });
    render();
    return ui;
}

/** Popup xác nhận hoàn trả chuẩn CSB gốc UITipsResolve.csb (UIBackOff.lua Tab 1 & Tab 3). */
async function openTipsResolveModal({ desc, items = [], confirmLabel = 'Xác nhận', onConfirm }) {
    const ui = await openHvbvScreen('UITipsResolve', { touchClose: true });
    ui.overlay.style.zIndex = '1440';
    scrubPlaceholderText(ui.root);
    ui.hide('Panel_item_show');
    ui.hide('ListView_3');
    const linePanel = ui.root.querySelector('[data-n="Panel_line"]');
    if (linePanel) linePanel.classList.add('hvu-hide');

    ui.text('Text_tips', desc);
    ui.text('Text_sure', confirmLabel);
    ui.text('Text_close', 'Hủy');

    const list = ui.el('ListView_1');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'nowrap';
        list.style.alignItems = 'center';
        list.style.justifyContent = items.length <= 5 ? 'center' : 'flex-start';
        list.style.gap = '10px';
        list.style.padding = '8px 12px';
        list.style.overflowX = 'auto';
        items.forEach((it) => {
            const box = document.createElement('div');
            box.style.cssText = 'position:relative;width:104px;height:130px;flex:0 0 104px;display:flex;flex-direction:column;align-items:center;gap:4px';
            const cell = it.heroCell || itemCell({
                size: 98,
                quality: it.quality ?? 4,
                icon: it.icon,
                count: it.countText ?? fmtCompact(it.count),
            });
            cell.style.position = 'relative';
            cell.style.left = '';
            cell.style.top = '';
            const lbl = document.createElement('div');
            lbl.style.cssText = 'width:104px;text-align:center;font:700 13px HVBV-UTM,sans-serif;color:#5c3310;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            lbl.textContent = it.name || '';
            box.append(cell, lbl);
            list.appendChild(box);
        });
    }

    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', async () => {
        ui.close();
        if (onConfirm) await onConfirm();
    });
    return ui;
}

/** Popup xem trước phần thưởng Điều Trả chuẩn CSB gốc UIResearchReward.csb. */
async function openResearchRewardModal(refund, count) {
    const ui = await openHvbvScreen('UIResearchReward', { touchClose: true });
    ui.overlay.style.zIndex = '1430';
    scrubPlaceholderText(ui.root);
    ui.hide('Panel_item');
    const linePanel = ui.root.querySelector('[data-n="Panel_line"]');
    if (linePanel) linePanel.classList.add('hvu-hide');
    const titleEl = ui.text('Text_5', `Dự kiến nhận được khi Điều Trả ${count} Anh Hùng`);
    if (titleEl) {
        titleEl.classList.add('hvu-wrap');
        titleEl.style.left = '80px';
        titleEl.style.width = '560px';
        titleEl.style.height = 'auto';
        titleEl.style.justifyContent = 'center';
        titleEl.style.textAlign = 'center';
    }

    const list = ui.el('ListView_1') || ui.el('ListView_reward');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.justifyContent = 'center';
        list.style.alignItems = 'center';
        list.style.gap = '14px';
        const rows = [
            { itemId: 8015, name: 'Tình Báo AH', icon: `${ITEM_IC}8015.png`, count: refund.soulCoinsRefunded || 0, q: 4 },
            { itemId: 1001, name: 'Đá Tiến Bậc', icon: `${ITEM_IC}1001.png`, count: refund.breakthroughStonesRefunded || 0, q: 4 },
            { itemId: 8005, name: 'EXP Anh Hùng', icon: `${ITEM_IC}8005.png`, count: refund.heroExpRefunded || 0, q: 3 },
            { itemId: 8001, name: 'Vàng', icon: `${ITEM_IC}8001.png`, count: refund.goldRefunded || 0, q: 3 },
        ].filter(r => r.count > 0);
        rows.forEach(r => {
            const box = document.createElement('div');
            box.className = 'hvu-clickable';
            box.style.cssText = 'position:relative;width:110px;display:flex;flex-direction:column;align-items:center;gap:4px;cursor:pointer;pointer-events:auto';
            box.title = 'Nhấp xem chi tiết';
            const c = itemCell({ size: 96, quality: r.q, icon: r.icon, count: fmtCompact(r.count) });
            c.style.position = 'relative'; c.style.left = ''; c.style.top = ''; c.style.pointerEvents = 'none';
            const t = document.createElement('div');
            t.style.cssText = 'font:700 14px HVBV-UTM,sans-serif;color:#5c3310;text-align:center;pointer-events:none';
            t.textContent = r.name;
            box.onclick = (ev) => {
                ev.stopPropagation();
                openItemDetailModal({ itemId: r.itemId, name: r.name, icon: r.icon, quality: r.q, count: fmtCompact(r.count) });
            };
            box.append(c, t);
            list.appendChild(box);
        });
    }
    // Chuẩn UIResearchReward.json + UIResearchReward.lua:10: nút là Button_Sure (S viết hoa) và ghi đè Text_sure = "Xác nhận" (xóa chữ rác Luật Guild Chiến)
    const okBtn = ui.el('Button_Sure') || ui.el('Button_sure') || ui.el('Button_ok') || ui.el('Button_close');
    const okTxt = ui.el('Text_sure');
    if (okTxt) {
        okTxt.textContent = 'Xác nhận';
        okTxt.style.left = '0px';
        okTxt.style.width = '100%';
        okTxt.style.justifyContent = 'center';
        okTxt.style.whiteSpace = 'nowrap';
        okTxt.style.fontSize = '24px';
    }
    if (okBtn) ui.click(okBtn, () => ui.close());
    return ui;
}

/** Popup xác nhận Điều Trả chuẩn CSB gốc UIResearchSure.csb (hiển thị nguyên liệu dự kiến nhận giống UIResearchSure.lua:27-110). */
async function openResearchSureModal(heroes, refund, onConfirm, { isAuto = false, hasHighStar = false } = {}) {
    const ui = await openHvbvScreen('UIResearchSure', { touchClose: true });
    ui.overlay.style.zIndex = '1430';
    scrubPlaceholderText(ui.root);
    ui.hide('Panel_item');
    const linePanel = ui.root.querySelector('[data-n="Panel_line"]');
    if (linePanel) linePanel.classList.add('hvu-hide');

    const descText = isAuto
        ? `Điều trả nhanh ${heroes.length} Anh Hùng (1★–2★, 4★–5★ & 3★ dư > 20 mỗi hệ). Nhận các nguyên liệu sau:`
        : hasHighStar
            ? `Cảnh báo: có Anh Hùng 5★–6★ trong ${heroes.length} tướng đã chọn! Xác nhận Điều Trả để nhận:`
            : `Xác nhận Điều Trả ${heroes.length} Anh Hùng đã chọn? Bạn sẽ nhận được các nguyên liệu sau:`;
    const numEl = ui.text('Text_select_num', descText);
    if (numEl) {
        numEl.classList.add('hvu-wrap');
        numEl.style.left = '66px';
        numEl.style.width = '588px';
        numEl.style.height = 'auto';
        numEl.style.justifyContent = 'center';
        numEl.style.textAlign = 'center';
        numEl.style.fontSize = '17px';
        numEl.style.lineHeight = '1.28';
        if (hasHighStar) numEl.style.color = '#dc2626';
    }
    ui.text('Text_choose', 'Điều trả');
    ui.text('Text_onekey', 'Hủy');

    const list = ui.el('ListView_hero');
    const noList = ui.el('Image_no_list');
    const matRows = [
        { name: 'Tình Báo AH', icon: `${ITEM_IC}8015.png`, count: refund?.soulCoinsRefunded || 0, q: 4 },
        { name: 'Đá Tiến Bậc', icon: `${ITEM_IC}1001.png`, count: refund?.breakthroughStonesRefunded || 0, q: 4 },
        { name: 'EXP Anh Hùng', icon: `${ITEM_IC}8005.png`, count: refund?.heroExpRefunded || 0, q: 3 },
        { name: 'Vàng', icon: `${ITEM_IC}8001.png`, count: refund?.goldRefunded || 0, q: 3 },
    ].filter(r => r.count > 0);
    if (noList) ui.show(noList, heroes.length === 0);
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.justifyContent = 'center';
        list.style.alignContent = 'center';
        list.style.gap = '18px';
        list.style.padding = '12px';
        if (!heroes.length) {
            const em = document.createElement('div');
            em.style.cssText = 'width:100%;text-align:center;color:#7a6242;font:700 20px HVBV-UTM,sans-serif';
            em.textContent = 'Không có Anh Hùng 1★–2★, 4★–5★ hoặc 3★ dư (>20 con/hệ) để Điều Trả nhanh.';
            list.appendChild(em);
        } else {
            matRows.forEach(r => {
                const box = document.createElement('div');
                box.style.cssText = 'position:relative;width:116px;display:flex;flex-direction:column;align-items:center;gap:6px';
                const c = itemCell({ size: 102, quality: r.q, icon: r.icon, count: fmtCompact(r.count) });
                c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
                const t = document.createElement('div');
                t.style.cssText = 'font:700 15px HVBV-UTM,sans-serif;color:#5c3310;text-align:center';
                t.textContent = r.name;
                box.append(c, t);
                list.appendChild(box);
            });
        }
    }
    ui.click('Button_one_key', () => ui.close());
    ui.click('Button_choose', async () => {
        if (!heroes.length) { showToast('Không có Anh Hùng phù hợp để Điều Trả nhanh.', true); ui.close(); return; }
        ui.close();
        if (onConfirm) await onConfirm(heroes.map(h => h.instanceId));
    });
    return ui;
}

// =========================================================================
// 1. HUB NGHIÊN CỨU (UIResearchChoice.csb — 5 lối vào đúng chuẩn UIResearchChoice.lua)
// =========================================================================
export async function openResearchChoice() {
    const ui = await openHvbvScreen('UIResearchChoice', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    const entries = [
        ['Button_awake', 'Thức Tỉnh Anh Hùng', () => { ui.close(); openResearch(1); }],
        ['Button_sendback', 'Điều Trả Anh Hùng', () => { ui.close(); openResearch(2); }],
        ['Button_return', 'Giải Ước Anh Hùng (7★–9★)', () => { ui.close(); openBackOff(1); }],
        ['Button_conver', 'Đổi Khế Ước (10★+)', () => { ui.close(); openBackOff(2); }],
        ['Button_time_return', 'Giải Ước Cao Cấp (10★+ → 9★)', () => { ui.close(); openBackOff(3); }],
    ];
    entries.forEach(([btnName, title, fn]) => {
        const b = ui.el(btnName);
        if (!b) return;
        b.title = title;
        b.setAttribute('aria-label', title);
        ui.click(b, fn);
    });
    return ui;
}

// =========================================================================
// 2. NGHIÊN CỨU: THỨC TỈNH & ĐIỀU TRẢ (UIResearch.csb — chuẩn UIResearch.lua)
// =========================================================================
export async function openResearch(initialTab = 1) {
    const itemHeroLayout = await getItemHeroLayout();
    const ui = await openHvbvScreen('UIResearch', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ['Panel_hero_item', 'Panel_hero_back', 'Panel_heroitem'].forEach(n => ui.hide(n));
    scrubPlaceholderText(ui.root);

    ui.text('Text_awake', 'Thức Tỉnh');
    ui.text('Text_sendback', 'Điều Trả');
    ui.text('Text_compose', 'Thức Tỉnh');
    ui.text('Text_des_2', 'Anh Hùng có thể Thức Tỉnh');
    ui.text('Text_put', 'Đặt vào nhanh');
    ui.text('Text_send', 'Điều Trả');
    ui.text('Text_fastput', 'Điều trả nhanh');
    ui.text('Text_shop', 'Tiệm Điều Trả');
    ui.text('Text_jump', 'Bỏ qua');

    let tab = initialTab === 2 ? 2 : 1;
    let raceBtnIdx = 6; // 6 = Tất cả (common_32), 1..5 = Hệ, 7 = Hỗn Loạn
    const researchRaceMap = { 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 0, 7: 7 };
    let owned = [];
    let selectedAwakenId = null;
    let awakenPreview = null;
    let slotSelections = []; // [{ heroIds: [], dollIds: [] }] theo từng requirement
    const selectedSendIds = new Set();

    let skipAnim = false;
    try { skipAnim = localStorage.getItem('classic_research_skip') === '1'; } catch { /* bỏ qua */ }
    ui.check('CheckBox_jump', skipAnim);
    ui.click('CheckBox_jump', () => {
        skipAnim = !skipAnim;
        ui.check('CheckBox_jump', skipAnim);
        try { localStorage.setItem('classic_research_skip', skipAnim ? '1' : '0'); } catch { /* bỏ qua */ }
    });

    function syncRaceButtons() {
        for (let i = 1; i <= 7; i++) {
            const b = ui.el(`Button_type_${i}`);
            if (!b) continue;
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', i !== raceBtnIdx);
        }
    }

    function matchesReq(req, cand) {
        if (Number(cand.stars) !== Number(req.requiredStars)) return false;
        if (req.matchKind === 'SELF') return Number(cand.originalHeroId) === Number(awakenPreview?.originalHeroId);
        if (req.matchKind === 'SPECIFIC_HERO') return Number(cand.originalHeroId) === Number(req.targetValue);
        if (req.matchKind === 'SAME_RACE') return Number(cand.race) === Number(req.targetValue);
        if (req.matchKind === 'ANY_RACE') return true;
        return false;
    }

    function dollMatchesReq(req, doll) {
        if (Number(doll.star) !== Number(req.requiredStars)) return false;
        if (req.matchKind === 'SAME_RACE') return Number(doll.race) === Number(req.targetValue);
        if (req.matchKind === 'ANY_RACE') return true;
        return false;
    }

    /** Tự điền phôi hợp lệ (ưu tiên phôi không khóa, không ra trận, cấp thấp trước, rồi Búp Bê). */
    function autoFillAwakenSlots(preview) {
        const reqs = preview?.requirements || [];
        const usedHeroIds = new Set();
        const usedDollCounts = new Map();
        const cands = [...(preview?.candidates || [])].sort((a, b) =>
            (Number(a.deployed) - Number(b.deployed)) || (Number(a.locked) - Number(b.locked)) || (a.level - b.level)
        );
        const dolls = preview?.itemCandidates || [];
        slotSelections = reqs.map(req => {
            const heroIds = [];
            const dollIds = [];
            for (const c of cands) {
                if (heroIds.length + dollIds.length >= req.count) break;
                if (c.locked || c.deployed || usedHeroIds.has(c.instanceId)) continue;
                if (matchesReq(req, c)) {
                    heroIds.push(c.instanceId);
                    usedHeroIds.add(c.instanceId);
                }
            }
            for (const d of dolls) {
                if (heroIds.length + dollIds.length >= req.count) break;
                if (!dollMatchesReq(req, d)) continue;
                let left = d.count - (usedDollCounts.get(d.itemId) || 0);
                while (left > 0 && heroIds.length + dollIds.length < req.count) {
                    dollIds.push(d.itemId);
                    usedDollCounts.set(d.itemId, (usedDollCounts.get(d.itemId) || 0) + 1);
                    left--;
                }
            }
            return { heroIds, dollIds };
        });
    }

    async function reload() {
        const data = await fetchOwnedWithCatalog();
        owned = data.owned;
        const existing = new Set(owned.map(h => h.instanceId));
        [...selectedSendIds].forEach(id => { if (!existing.has(id)) selectedSendIds.delete(id); });
        if (!selectedAwakenId || !existing.has(selectedAwakenId)) {
            selectedAwakenId = owned[0]?.instanceId ?? null;
        }
        await renderCurrentTab();
    }

    function renderMaterialSlots(cur) {
        const reqs = awakenPreview?.requirements || [];
        const mainPanel = ui.el('Panel_hero_main');
        if (mainPanel) {
            const box = mainPanel.querySelector('[data-n="Panel_hero"]');
            if (box) {
                box.innerHTML = '';
                mountItem(box, makeHeroCell(itemHeroLayout, cur, { size: 100 }));
            }
            const mn = mainPanel.querySelector('[data-n="Text_heroname"]');
            if (mn) {
                mn.textContent = cur.name;
                mn.style.width = '112px';
                mn.style.left = '-1px';
                mn.style.fontSize = '15px';
                mn.style.justifyContent = 'center';
                mn.style.overflow = 'hidden';
                mn.style.textOverflow = 'ellipsis';
            }
        }

        [1, 2, 3].forEach((slotIdx, i) => {
            const mp = ui.el(`Panel_hero_material_${slotIdx}`);
            if (!mp) return;
            const req = reqs[i];
            mp.classList.toggle('hvu-hide', !req);
            if (!req) return;
            const sel = slotSelections[i] || { heroIds: [], dollIds: [] };
            const have = sel.heroIds.length + sel.dollIds.length;
            const enough = have >= req.count;

            const box = mp.querySelector('[data-n="Panel_hero"]');
            if (box) {
                box.innerHTML = '';
                const sampleIcon = req.modelId
                    ? `${HEAD}${req.modelId}.png`
                    : (req.matchKind === 'SAME_RACE' ? uiTex(RACE_ICONS[req.targetValue] || 'common_33.png') : uiTex('common_32.png'));
                const cell = itemCell({
                    size: 96,
                    quality: req.requiredStars >= 6 ? 5 : 4,
                    icon: sampleIcon,
                    count: `${have}/${req.count}`,
                });
                cell.style.outline = enough ? '2px solid #22c55e' : '2px solid #f59e0b';
                const numEl = cell.querySelector('.hvu-item-num');
                if (numEl) numEl.style.color = enough ? '#86efac' : '#fde047';
                mountItem(box, cell);
            }
            const mn = mp.querySelector('[data-n="Text_heroname"]');
            if (mn) {
                const rawLbl = String(req.label || '').replace(/^Phôi cùng hệ\s+/i, '').replace(/\s*\(\d+★\)/, '');
                mn.textContent = `${rawLbl} ${req.requiredStars}★`;
                mn.style.width = '116px';
                mn.style.left = '-9px';
                mn.style.fontSize = '13px';
                mn.style.justifyContent = 'center';
                mn.style.overflow = 'hidden';
                mn.style.textOverflow = 'ellipsis';
            }
            mp.classList.add('hvu-clickable');
            mp.onclick = (ev) => {
                ev.stopPropagation();
                if (!awakenPreview) return;
                // Loại trừ phôi đã được chọn ở các ô khác
                const otherHeroIds = new Set();
                const otherDollCounts = new Map();
                slotSelections.forEach((s, idx) => {
                    if (idx === i) return;
                    s.heroIds.forEach(id => otherHeroIds.add(id));
                    s.dollIds.forEach(id => otherDollCounts.set(id, (otherDollCounts.get(id) || 0) + 1));
                });
                const eligHeroes = (awakenPreview.candidates || [])
                    .filter(c => !otherHeroIds.has(c.instanceId) && matchesReq(req, c))
                    .map(c => ({ ...c, instanceId: Number(c.instanceId), modelId: c.modelId || String(c.originalHeroId) }));
                const eligDolls = (awakenPreview.itemCandidates || [])
                    .filter(d => dollMatchesReq(req, d))
                    .map(d => ({ ...d, count: Math.max(0, d.count - (otherDollCounts.get(d.itemId) || 0)) }))
                    .filter(d => d.count > 0);
                const initDollMap = {};
                sel.dollIds.forEach(id => { initDollMap[id] = (initDollMap[id] || 0) + 1; });

                openBackOffChoiceModal({
                    heroes: eligHeroes,
                    dolls: eligDolls,
                    maxSelect: req.count,
                    initialHeroIds: sel.heroIds,
                    initialDollCounts: initDollMap,
                    descText: `Chọn ${req.count} phôi: ${req.label}`,
                    onConfirm: (pickedH, pickedD) => {
                        slotSelections[i] = { heroIds: pickedH.map(x => x.instanceId), dollIds: pickedD };
                        renderMaterialSlots(cur);
                    },
                });
            };
        });

        const composeBtn = ui.el('Button_compose');
        if (composeBtn) {
            const allMet = awakenPreview?.canAwakenFurther
                && reqs.every((r, idx) => ((slotSelections[idx]?.heroIds.length || 0) + (slotSelections[idx]?.dollIds.length || 0)) >= r.count);
            composeBtn.classList.toggle('hvu-disabled', !allMet);
        }
    }

    async function renderAwakenTab() {
        const list = ui.el('ListView_hero_star');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '10px';
        list.style.padding = '8px';
        list.style.alignContent = 'flex-start';

        const raceFilter = researchRaceMap[raceBtnIdx] ?? 0;
        const filtered = owned.filter(h => !raceFilter || h.race === raceFilter);
        if (!filtered.some(h => h.instanceId === selectedAwakenId)) {
            selectedAwakenId = filtered[0]?.instanceId ?? null;
        }
        filtered.forEach(h => {
            list.appendChild(makeHeroCell(itemHeroLayout, h, {
                size: 106,
                selected: h.instanceId === selectedAwakenId,
                locked: h.locked,
                deployed: h.deployed,
                onClick: async () => {
                    selectedAwakenId = h.instanceId;
                    await renderAwakenTab();
                },
            }));
        });

        const cur = filtered.find(h => h.instanceId === selectedAwakenId);
        if (!cur) {
            const titleName = ui.root.querySelector('[data-n="Image_title"] [data-n="Text_heroname"]');
            if (titleName) titleName.textContent = 'Chưa có Anh Hùng';
            [1, 2, 3].forEach(i => ui.hide(`Panel_hero_material_${i}`));
            return;
        }

        const titleName = ui.root.querySelector('[data-n="Image_title"] [data-n="Text_heroname"]');
        if (titleName) titleName.textContent = cur.name;
        const campEl = ui.root.querySelector('[data-n="Image_title"] [data-n="Image_camp"]');
        if (campEl) ui.img(campEl, uiTex(RACE_ICONS[cur.race] || 'common_33.png'));
        setOriginalStars(ui.el('Panel_main_star'), ui.el('Panel_main_star_high'), cur.stars);

        const heroShow = ui.el('Panel_hero_show');
        if (heroShow) mountCleanPortrait(heroShow, cur.modelId, { width: '250px', height: '220px', bottom: '28px' });
        ui.text('Text_hero_lv', `Cấp: ${cur.level}`);

        try {
            const [prev, prog] = await Promise.all([
                GameApi.getOriginalAwakenPreview(cur.instanceId),
                GameApi.getOriginalHeroInstanceProgression(cur.instanceId).catch(() => null),
            ]);
            awakenPreview = prev;
            const st = prog?.computedStats;
            if (st) {
                ui.text('Text_cul_attacknumber', fmtCompact(st.atk ?? st.attack ?? 0));
                ui.text('Text_lifenumber', fmtCompact(st.hp ?? st.maxHp ?? 0));
                ui.text('Text_defensenumber', fmtCompact(st.def ?? st.defense ?? 0));
                ui.text('Text_speednumber', fmtCompact(st.spd ?? st.speed ?? 0));
            }
            autoFillAwakenSlots(awakenPreview);
            renderMaterialSlots(cur);

            const reqs = awakenPreview?.requirements || [];
            const gateNote = awakenPreview?.starGate && !awakenPreview.starGate.met ? ` • ${awakenPreview.starGate.text}` : '';
            const reqText = awakenPreview?.canAwakenFurther
                ? `Lên ${awakenPreview.nextStars}★: ${reqs.map(r => `${r.count}× ${r.label}`).join(' + ')}${gateNote}`
                : 'Đã đạt mốc Thức Tỉnh tối đa (13★)';
            const des2 = ui.el('Text_des_2');
            if (des2) {
                des2.textContent = reqText;
                des2.style.width = '504px';
                des2.style.maxWidth = '504px';
                des2.style.fontSize = '15px';
                des2.style.lineHeight = '1.22';
                des2.style.whiteSpace = 'normal';
                des2.style.overflow = 'visible';
                des2.style.textOverflow = 'clip';
            }
        } catch (e) {
            awakenPreview = null;
            [1, 2, 3].forEach(i => ui.hide(`Panel_hero_material_${i}`));
            ui.text('Text_des_2', e.message || 'Không tải được thông tin Thức Tỉnh');
        }
    }

    function renderSendBackTab() {
        const list = ui.el('ListView_back_hero');
        if (!list) return;
        const raceFilter = researchRaceMap[raceBtnIdx] ?? 0;
        // Chuẩn UIResearch.lua:436,462-464: chỉ hiện tướng ≤6★, sắp tướng 1–3★ rảnh lên trước, tướng khóa/ra trận xuống cuối
        const candidates = owned
            .filter(h => h.stars <= 6 && (!raceFilter || h.race === raceFilter))
            .sort((a, b) => (Number(a.locked) - Number(b.locked))
                || (Number(a.deployed) - Number(b.deployed))
                || (a.stars - b.stars)
                || (a.level - b.level)
                || (a.race - b.race)
                || (a.instanceId - b.instanceId));
        ui.text('Text_send_hero', `Anh hùng có thể điều trả: ${candidates.filter(h => !h.locked && !h.deployed).length}`);
        ui.text('Text_hero_num_now', `Đã đặt vào: ${selectedSendIds.size}/15`);

        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '10px';
        list.style.padding = '8px';
        list.style.alignContent = 'flex-start';

        if (!candidates.length) {
            const em = document.createElement('div');
            em.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#ffe9a6;font:700 20px HVBV-UTM,sans-serif';
            em.textContent = 'Không có Anh Hùng ≤6★ nào để Điều Trả (tướng ≥7★ dùng Giải Ước).';
            list.appendChild(em);
            return;
        }
        candidates.forEach(h => {
            list.appendChild(makeHeroCell(itemHeroLayout, h, {
                size: 106,
                selected: selectedSendIds.has(h.instanceId),
                locked: h.locked,
                deployed: h.deployed,
                onClick: () => {
                    if (h.locked) { showToast('Anh Hùng đã khóa, hãy mở khóa trước khi Điều Trả.', true); return; }
                    if (h.deployed) { showToast('Không thể Điều Trả Anh Hùng đang ra trận.', true); return; }
                    if (selectedSendIds.has(h.instanceId)) selectedSendIds.delete(h.instanceId);
                    else if (selectedSendIds.size < 15) selectedSendIds.add(h.instanceId);
                    else showToast('Mỗi lần Điều Trả tối đa 15 Anh Hùng.', true);
                    renderSendBackTab();
                },
            }));
        });
    }

    async function renderCurrentTab() {
        syncRaceButtons();
        const bgEl = ui.el('Image_research_bg');
        if (bgEl) ui.img(bgEl, `${IMG_BASE}UIResearch/research_bg_${tab}.png`);
        ui.show('Panel_compose', tab === 1);
        ui.show('Panel_sendback', tab === 2);
        const b1 = ui.el('Button_awake');
        const b2 = ui.el('Button_sendback');
        if (b1) b1.style.filter = tab === 1 ? 'brightness(1.28) drop-shadow(0 0 6px rgba(255,216,102,.55))' : 'brightness(.72)';
        if (b2) b2.style.filter = tab === 2 ? 'brightness(1.28) drop-shadow(0 0 6px rgba(255,216,102,.55))' : 'brightness(.72)';
        const t1 = ui.el('Text_awake');
        const t2 = ui.el('Text_sendback');
        if (t1) { t1.style.color = tab === 1 ? '#ffe873' : '#d6d3d1'; t1.style.textShadow = '-1.5px 0 #1c0d04,1.5px 0 #1c0d04,0 -1.5px #1c0d04,0 1.5px #1c0d04'; }
        if (t2) { t2.style.color = tab === 2 ? '#ffe873' : '#d6d3d1'; t2.style.textShadow = '-1.5px 0 #1c0d04,1.5px 0 #1c0d04,0 -1.5px #1c0d04,0 1.5px #1c0d04'; }

        if (tab === 1) await renderAwakenTab();
        else renderSendBackTab();
    }

    ui.click('Button_awake', () => { tab = 1; renderCurrentTab(); });
    ui.click('Button_sendback', () => { tab = 2; renderCurrentTab(); });
    // Chuẩn UIResearch.lua:365-367: mở thẳng Tiệm Điều Trả (Shop 3 — tab 'hero')
    ui.click('Button_shop', () => { ui.close(); openShopCentre('hero'); });
    ui.click('Button_look', () => {
        if (!awakenPreview) return;
        openRuleModal({
            title: `Thông tin Thức Tỉnh ${awakenPreview.heroName}`,
            sections: [
                {
                    heading: `Mốc hiện tại: ${awakenPreview.currentStars}★ → ${awakenPreview.nextStars}★`,
                    lines: [
                        awakenPreview.explanation || `Giới hạn cấp nâng từ Lv.${awakenPreview.currentMaxLevel} lên Lv.${awakenPreview.nextMaxLevel}. Đột phá tối đa: Bậc ${awakenPreview.nextMaxBreakLevel}.`,
                    ],
                },
            ],
        });
    });
    // Luật 23 — Nghiên Cứu / Thức Tỉnh (TAB_Rule[23] -> TAB_Describe[1252, 1530])
    ui.click('Button_tips', () => openRuleModal({
        title: 'Nghiên Cứu',
        sections: [
            {
                heading: 'Quy tắc (Luật 23)',
                lines: [
                    '1. Phòng Nghiên Cứu có thể ghép anh hùng sao thấp thành anh hùng sao cao cùng tên, anh hùng 4 sao ghép thành 5 sao, anh hùng 5 sao có thể ghép thành 6 sao và tiếp tục thức tỉnh lên tới 13 sao.',
                    '2. Anh hùng ghép thành công xong sẽ kế thừa cấp anh hùng chính và cấp tiến bậc.',
                    '3. Ghép thành công xong, anh hùng làm vật liệu sẽ hoàn trả tất cả vật liệu dưỡng tốn (Bao gồm vật liệu tăng cấp, vật liệu tiến bậc), và tự động tháo gỡ trang bị và Chip.',
                ],
            },
        ],
    }));
    // Luật 22 — Phòng Nghiên Cứu điều trả (TAB_Rule[22] -> TAB_Describe[1252, 1529])
    ui.click('Button_question', () => openRuleModal({
        title: 'Phòng Nghiên Cứu điều trả',
        sections: [
            {
                heading: 'Quy tắc (Luật 22)',
                lines: [
                    '1. Điều trả anh hùng nhận được Đá Tiến Bậc nhất định và vật liệu dưỡng anh hùng khác (cùng Tình Báo Anh Hùng 8015).',
                    '2. Điều trả anh hùng xong, hoàn trả toàn bộ vật liệu dưỡng tiêu hao (Bao gồm vật liệu tăng cấp, vật liệu tiến bậc), và tự động tháo gỡ trang bị và Chip, kỹ năng Thiên Phú đã học hoàn trả về túi.',
                    '3. Mảnh Anh Hùng có thể phân tách ở Túi, đổi lượng ít tài nguyên.',
                    '4. Anh hùng 4 sao trở lên không thể đặt vào nhanh, cần nhấp đặt vào từng cái.',
                    '5. Anh hùng 7 sao trở lên không thể điều trả. Nếu cần, vui lòng đến tính năng chuyển đổi Xuyên Không để quay lại.',
                ],
            },
        ],
    }));

    for (let i = 1; i <= 7; i++) {
        const b = ui.el(`Button_type_${i}`);
        if (b) ui.click(b, () => { raceBtnIdx = i; renderCurrentTab(); });
    }

    ui.click('Button_compose', () => {
        if (!selectedAwakenId || !awakenPreview?.canAwakenFurther) {
            showToast('Anh Hùng này chưa thể Thức Tỉnh thêm.', true);
            return;
        }
        const fodderIds = slotSelections.flatMap(s => s.heroIds);
        const dollIds = slotSelections.flatMap(s => s.dollIds);
        const totalNeeded = (awakenPreview.requirements || []).reduce((sum, r) => sum + r.count, 0);
        if (fodderIds.length + dollIds.length !== totalNeeded) {
            showToast(`Chưa đủ phôi để Thức Tỉnh (cần ${totalNeeded}, đang có ${fodderIds.length + dollIds.length}). Bấm vào từng ô phôi để chọn.`, true);
            return;
        }
        withActionLock(async () => {
            try {
                const beforeStars = awakenPreview.currentStars;
                const beforeSkillUps = awakenPreview.skillUps || [];
                const beforeProg = await GameApi.getOriginalHeroInstanceProgression(selectedAwakenId).catch(() => null);
                const res = await GameApi.awakenOriginalHero(selectedAwakenId, fodderIds, dollIds);
                const afterProg = await GameApi.getOriginalHeroInstanceProgression(selectedAwakenId).catch(() => null);
                const awHero = owned.find(x => x.instanceId === selectedAwakenId);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                await refreshState();
                await reload();
                if (awHero && beforeProg && afterProg) {
                    openNativeStarUpResult(awHero, beforeStars, res.newStars, beforeProg, afterProg, beforeSkillUps);
                } else {
                    playLevelUpSfx(true);
                    showToast(res.message || `Thức Tỉnh lên ${res.newStars}★ thành công!`);
                }
            } catch (e) {
                showToast(e.message || 'Không thể Thức Tỉnh Anh Hùng.', true);
            }
        });
    });

    // Gốc UIResearch.lua:370-404 chỉ thêm tướng ≤3★. QUY ƯỚC (yêu cầu chủ dự án 2026-12-21): mở rộng tới 5★ (BE cho điều trả ≤6★).
    ui.click('Button_put', () => {
        const raceFilter = researchRaceMap[raceBtnIdx] ?? 0;
        const maxKeepable = Math.max(0, owned.length - 1);
        const eligible = owned
            .filter(h => !h.locked && !h.deployed && h.stars <= 5 && (!raceFilter || h.race === raceFilter) && !selectedSendIds.has(h.instanceId))
            .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.instanceId - b.instanceId));
        let added = 0;
        for (const h of eligible) {
            if (selectedSendIds.size >= 15 || selectedSendIds.size >= maxKeepable) break;
            selectedSendIds.add(h.instanceId);
            added++;
        }
        if (added === 0 && !selectedSendIds.size) {
            showToast('Không có Anh Hùng ≤5★ (chưa khóa, không ra trận) để đặt vào nhanh.');
        }
        renderSendBackTab();
    });

    ui.click('Button_lookfor', async () => {
        const ids = [...selectedSendIds];
        if (!ids.length) { showToast('Hãy chọn ít nhất 1 Anh Hùng cần Điều Trả trước.'); return; }
        try {
            const p = await GameApi.previewBatchDismantleOriginalHeroes(ids);
            await openResearchRewardModal(p.refund || {}, ids.length);
        } catch (e) {
            showToast(e.message || 'Không xem trước được phần thưởng.', true);
        }
    });

    async function executeBatchSend(ids) {
        if (!ids.length) { showToast('Hãy chọn ít nhất 1 Anh Hùng để Điều Trả.', true); return; }
        withActionLock(async () => {
            try {
                const res = await GameApi.batchDismantleOriginalHeroes(ids);
                selectedSendIds.clear();
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                await refreshState();
                await reload();
                const r = res.refund || {};
                const rewardItems = [
                    r.soulCoinsRefunded > 0 && { name: 'Tình Báo AH', icon: `${ITEM_IC}8015.png`, count: r.soulCoinsRefunded, quality: 4 },
                    r.goldRefunded > 0 && { name: 'Vàng', icon: `${ITEM_IC}8001.png`, count: r.goldRefunded, quality: 3 },
                    r.heroExpRefunded > 0 && { name: 'EXP Anh Hùng', icon: `${ITEM_IC}8005.png`, count: r.heroExpRefunded, quality: 3 },
                    r.breakthroughStonesRefunded > 0 && { name: 'Đá Tiến Bậc', icon: `${ITEM_IC}1001.png`, count: r.breakthroughStonesRefunded, quality: 4 },
                ].filter(Boolean);
                if (rewardItems.length) await openRewardModal({ title: `Điều Trả ${ids.length} Anh Hùng`, items: rewardItems });
                else showToast(res.message || `Đã điều trả ${ids.length} Anh Hùng!`);
            } catch (e) {
                showToast(e.message || 'Không thể Điều Trả.', true);
            }
        });
    }

    // Chuẩn UIResearch.lua:1243 & UIResearchSure.lua:120-141: mở UIResearchSure hiển thị nguyên liệu dự kiến nhận + cảnh báo 5★–6★
    ui.click('Button_send', async () => {
        const ids = [...selectedSendIds];
        if (!ids.length) { showToast('Hãy chọn ít nhất 1 Anh Hùng để Điều Trả.', true); return; }
        const chosenHeroes = owned.filter(h => selectedSendIds.has(h.instanceId));
        const hasHighStar = chosenHeroes.some(h => h.stars >= 5);
        try {
            const p = await GameApi.previewBatchDismantleOriginalHeroes(ids);
            await openResearchSureModal(chosenHeroes, p.refund || {}, (confirmIds) => executeBatchSend(confirmIds), { isAuto: false, hasHighStar });
        } catch (e) {
            showToast(e.message || 'Không thể xem trước nguyên liệu Điều Trả.', true);
        }
    });

    // Gốc UIResearch.lua:247-297 (TAB_GlobleValue 10105..10109 = 20): Điều trả nhanh gom 1★–2★ và 3★ dư trên 20 con mỗi hệ.
    // QUY ƯỚC (yêu cầu chủ dự án 2026-12-21): gom thêm TOÀN BỘ tướng 4★–5★ rảnh (không khóa, không ra trận).
    ui.click('Button_fastput', async () => {
        const free = owned.filter(h => !h.locked && !h.deployed && h.stars <= 5)
            .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.instanceId - b.instanceId));
        const oneTwo = free.filter(h => h.stars <= 2 || h.stars >= 4);
        const byRaceStar = new Map();
        free.filter(h => h.stars === 3).forEach(h => {
            const key = `${h.race}:${h.stars}`;
            if (!byRaceStar.has(key)) byRaceStar.set(key, []);
            byRaceStar.get(key).push(h);
        });
        const excessThree = [];
        byRaceStar.forEach(arr => {
            if (arr.length > 20) excessThree.push(...arr.slice(20));
        });
        const maxKeepable = Math.max(0, owned.length - 1);
        const eligible = [...oneTwo, ...excessThree].slice(0, Math.min(60, maxKeepable));
        let refund = {};
        if (eligible.length) {
            try {
                const p = await GameApi.previewBatchDismantleOriginalHeroes(eligible.map(h => h.instanceId));
                refund = p.refund || {};
            } catch { /* bỏ qua */ }
        }
        await openResearchSureModal(eligible, refund, (ids) => executeBatchSend(ids), { isAuto: true, hasHighStar: eligible.some(h => h.stars >= 5) });
    });

    await reload();
    return ui;
}

// =========================================================================
// 3. CỔNG XUYÊN KHÔNG (UIBackOff.csb — 3 TAB THẬT CHUẨN UIBackOff.lua)
//    Tab 1: Giải Ước Anh Hùng (7★..9★)
//    Tab 2: Đổi Khế Ước (10★+)
//    Tab 3: Giải Ước Cao Cấp (10★+ → 9★)
// =========================================================================
export async function openBackOff(initialPage = 1) {
    const itemHeroLayout = await getItemHeroLayout();
    const ui = await openHvbvScreen('UIBackOff', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.hide('Panel_use_item');
    scrubPlaceholderText(ui.root);

    // Ẩn các nhãn sự kiện khuyến mãi 1039 khi không mở event
    ['Text_fuli', 'Text_once', 'Text_1_free', 'Text_fuli_0', 'Text_once_0', 'Text_1_free_0']
        .forEach(n => ui.hide(n));

    ui.text('Text_hero_return', 'Giải Ước Anh Hùng');
    ui.text('Text_cont_conver', 'Đổi Khế Ước');
    ui.text('Text_space_time_return', 'Giải Ước Cao Cấp');
    ui.all('Text_tip').forEach(el => {
        if ((el.textContent || '').includes('sửa thành')) {
            el.textContent = 'Hoàn trả toàn bộ tài nguyên dưỡng, anh hùng phôi chuyển thành Búp Bê tương ứng';
        }
    });

    // Gán icon chuẩn TAB_Item: 1020 (Thư Giải Ước) cho Tab 1, 1021 (Sách Thần Khế) cho Tab 2 & 3
    const p1 = ui.el('Panel_hero_return');
    const p2 = ui.el('Panel_cont_conver');
    const p3 = ui.el('Panel_space_time_return');
    const setIcon = (scope, name, itemId) => {
        const el = scope?.querySelector(`[data-n="${name}"]`);
        if (el) ui.img(el, `${ITEM_IC}${itemId}.png`);
    };
    setIcon(p1, 'Image_dan', 1020);
    setIcon(p1, 'Image_dan_back', 1020);
    setIcon(p2, 'Image_dan_item', 1021);
    setIcon(p2, 'Image_change_dan', 1021);
    setIcon(p3, 'Image_dan', 1021);
    setIcon(p3, 'Image_fallback_item', 1021);

    let page = [1, 2, 3].includes(Number(initialPage)) ? Number(initialPage) : 1;
    let owned = [];
    let backState = { item1020Count: 0, item1021Count: 0, gems: 0, price1020Gems: 50, price1021Gems: 100 };

    // State Tab 1 (Giải Ước Anh Hùng 7★..9★)
    let tab1Hero = null;
    let tab1Preview = null;

    // State Tab 2 (Đổi Khế Ước 10★+)
    let tab2RaceBtn = 6; // 6 = Tất cả, 1..5 = Hệ
    let tab2SourceHero = null;
    let tab2CostHeroes = [];

    // State Tab 3 (Giải Ước Cao Cấp 10★+ → 9★)
    let tab3Hero = null;
    let tab3Preview = null;

    function getExchangeRule(race, stars) {
        const targetRaces = (race >= 1 && race <= 3) ? [1, 2, 3] : ((race === 4 || race === 5) ? [4, 5] : [7]);
        const heroNumber = stars === 10 ? 5 : stars === 11 ? 7 : stars === 12 ? 9 : stars === 13 ? 11 : stars >= 19 ? 17 : 13;
        const costCount = stars === 10 ? 10 : stars === 11 ? 20 : stars === 12 ? 30 : stars === 13 ? 40 : stars >= 19 ? 60 : 50;
        return { heroNumber, targetRaces, costCount, costItemId: 1021 };
    }

    function updateStoneCounters() {
        const n1 = p1?.querySelector('[data-n="Text_num"]');
        if (n1) n1.textContent = fmtCompact(backState.item1020Count);
        const n2 = p2?.querySelector('[data-n="Text_items_num"]');
        if (n2) n2.textContent = fmtCompact(backState.item1021Count);
        const n3 = p3?.querySelector('[data-n="Text_num"]');
        if (n3) n3.textContent = fmtCompact(backState.item1021Count);
    }

    async function openBuyStonePopup(itemId) {
        const is1020 = itemId === 1020;
        const unitPrice = is1020 ? backState.price1020Gems : backState.price1021Gems;
        const name = is1020 ? 'Thư Giải Ước' : 'Sách Thần Khế';
        const desc = is1020
            ? 'Dùng cho Giải Ước Anh Hùng 7★–9★ (hoàn trả bản thể 5★, Búp Bê phôi và 100% tài nguyên).'
            : 'Dùng cho Đổi Khế Ước & Giải Ước Cao Cấp Anh Hùng 10★ trở lên.';
        const qty = await openShopBuyModal({
            name,
            itemCellOpts: { icon: `${ITEM_IC}${itemId}.png`, quality: is1020 ? 4 : 5 },
            unitPrice,
            balance: Number(state.data?.profile?.gems || 0),
            currencyIcon: `${ITEM_IC}8002.png`,
            currencyName: 'Kim Cương',
            maxQty: 50,
            initialQty: 10,
            confirmLabel: 'Mua',
        });
        if (!qty) return;
        try {
            backState = await GameApi.buyOriginalBackOffStone(itemId, qty);
            updateStoneCounters();
            await refreshState();
            showToast(`Đã mua ${qty}× ${name}!`);
        } catch (err) {
            showToast(err.message || `Không thể mua ${name}.`, true);
        }
    }

    // Wire nút + mua Thư Giải Ước (1020) / Sách Thần Khế (1021)
    const inc1 = p1?.querySelector('[data-n="Button_increase"]');
    if (inc1) ui.click(inc1, () => openBuyStonePopup(1020));
    const inc2 = p2?.querySelector('[data-n="Button_item_add"]');
    if (inc2) ui.click(inc2, () => openBuyStonePopup(1021));
    const inc3 = p3?.querySelector('[data-n="Button_increase"]');
    if (inc3) ui.click(inc3, () => openBuyStonePopup(1021));

    // ---- TAB 1: Giải Ước Anh Hùng (7★..9★) ----
    async function renderTab1() {
        const selItem = p1?.querySelector('[data-n="Panel_select_item"]');
        const plusBtn = p1?.querySelector('[data-n="Button_select_plus"]');
        const choiceTxt = p1?.querySelector('[data-n="Text_choice"]');
        const heroItem = p1?.querySelector('[data-n="Panel_hero_item"]');
        const shardItem = p1?.querySelector('[data-n="Panel_shards_item"]');
        const raceIc = p1?.querySelector('[data-n="Image_race_type"]');
        const randTxt = p1?.querySelector('[data-n="Text_random"]');
        const coinNum = p1?.querySelector('[data-n="Text_coin_num"]');

        if (selItem) selItem.innerHTML = '';
        if (heroItem) heroItem.innerHTML = '';
        if (shardItem) shardItem.innerHTML = '';

        if (!tab1Hero || !owned.some(h => h.instanceId === tab1Hero.instanceId)) {
            tab1Hero = null;
            tab1Preview = null;
            if (plusBtn) ui.show(plusBtn, true);
            if (choiceTxt) { ui.show(choiceTxt, true); choiceTxt.textContent = 'Chọn anh hùng 7★–9★ giải ước'; }
            if (raceIc) ui.hide(raceIc);
            if (randTxt) randTxt.textContent = 'Búp Bê Phôi 5★–6★';
            if (coinNum) coinNum.textContent = '0';
            return;
        }

        if (plusBtn) ui.hide(plusBtn);
        if (choiceTxt) ui.hide(choiceTxt);
        if (selItem) mountItem(selItem, makeHeroCell(itemHeroLayout, tab1Hero, { size: 108, onClick: () => pickTab1Hero() }));
        if (raceIc) { ui.img(raceIc, uiTex(RACE_ICONS[tab1Hero.race] || 'common_33.png')); ui.show(raceIc, true); }

        try {
            tab1Preview = await GameApi.previewOriginalBackOffReturn(tab1Hero.instanceId);
            if (coinNum) coinNum.textContent = String(tab1Preview.costCount);
            if (heroItem) {
                const selfCell = heroItemCell(itemHeroLayout, {
                    size: 108,
                    quality: 4,
                    icon: `${HEAD}${tab1Preview.selfModelId || tab1Hero.modelId}.png`,
                    raceTex: RACE_ICONS[tab1Hero.race] || 'common_33.png',
                    stars: 5,
                });
                const cnt = document.createElement('div');
                cnt.className = 'hvu-item-num';
                cnt.textContent = `x${tab1Preview.selfCopiesCount}`;
                selfCell.appendChild(cnt);
                mountItem(heroItem, selfCell);
            }
            const firstDoll = (tab1Preview.dolls || [])[0];
            if (shardItem && firstDoll) {
                mountItem(shardItem, itemCell({
                    size: 108,
                    quality: firstDoll.star >= 6 ? 5 : 4,
                    icon: `${ITEM_IC}${firstDoll.icon}.png`,
                    count: `x${firstDoll.count}`,
                }));
                if (randTxt) randTxt.textContent = firstDoll.name;
            }
        } catch (e) {
            tab1Preview = null;
            showToast(e.message || 'Không xem trước được Giải Ước.', true);
        }
    }

    function pickTab1Hero() {
        const candidates = owned.filter(h => h.stars >= 7 && h.stars <= 9);
        if (!candidates.length) {
            showToast('Chưa có Anh Hùng 7★–9★ trong kho để Giải Ước Anh Hùng.', true);
        }
        openBackOffChoiceModal({
            heroes: candidates,
            maxSelect: 1,
            initialHeroIds: tab1Hero ? [tab1Hero.instanceId] : [],
            descText: 'Chọn Anh Hùng 7★–9★ để Giải Ước (hoàn trả bản thể 5★ + Búp Bê phôi + 100% tài nguyên)',
            onConfirm: async (picked) => {
                tab1Hero = picked[0] || null;
                await renderTab1();
            },
        });
    }

    const p1Sel = p1?.querySelector('[data-n="Panel_select_item"]');
    const p1Plus = p1?.querySelector('[data-n="Button_select_plus"]');
    if (p1Sel) ui.click(p1Sel, () => pickTab1Hero());
    if (p1Plus) ui.click(p1Plus, () => pickTab1Hero());

    const btnCost1 = p1?.querySelector('[data-n="Button_cost"]');
    if (btnCost1) {
        ui.click(btnCost1, () => {
            if (!tab1Hero || !tab1Preview) {
                showToast('Hãy chọn 1 Anh Hùng 7★–9★ trước khi Giải Ước.', true);
                return;
            }
            if (backState.item1020Count < tab1Preview.costCount) {
                showToast(`Cần ${tab1Preview.costCount} Thư Giải Ước (đang có ${backState.item1020Count}). Bấm dấu + để mua thêm.`, true);
                return;
            }
            const items = [
                {
                    name: `${tab1Preview.heroName} 5★`,
                    icon: `${HEAD}${tab1Preview.selfModelId || tab1Hero.modelId}.png`,
                    count: tab1Preview.selfCopiesCount,
                    countText: `x${tab1Preview.selfCopiesCount}`,
                    quality: 4,
                },
                ...(tab1Preview.dolls || []).map(d => ({
                    name: d.name,
                    icon: `${ITEM_IC}${d.icon}.png`,
                    count: d.count,
                    countText: `x${d.count}`,
                    quality: d.star >= 6 ? 5 : 4,
                })),
                tab1Preview.goldRefunded > 0 && { name: 'Vàng', icon: `${ITEM_IC}8001.png`, count: tab1Preview.goldRefunded, quality: 3 },
                tab1Preview.heroExpRefunded > 0 && { name: 'EXP AH', icon: `${ITEM_IC}8005.png`, count: tab1Preview.heroExpRefunded, quality: 3 },
                tab1Preview.breakthroughStonesRefunded > 0 && { name: 'Đá Tiến Bậc', icon: `${ITEM_IC}1001.png`, count: tab1Preview.breakthroughStonesRefunded, quality: 4 },
            ].filter(Boolean);

            openTipsResolveModal({
                desc: `Tiêu hao ${tab1Preview.costCount} Thư Giải Ước để Giải Ước ${tab1Preview.heroName} (${tab1Preview.currentStars}★). Toàn bộ vật phẩm hoàn trả:`,
                items,
                confirmLabel: 'Giải Ước',
                onConfirm: () => withActionLock(async () => {
                    try {
                        const res = await GameApi.executeOriginalBackOffReturn(tab1Hero.instanceId);
                        tab1Hero = null;
                        tab1Preview = null;
                        backState = res.state || backState;
                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                        await refreshState();
                        await reloadAll();
                        await openRewardModal({ title: 'Giải Ước Thành Công', items });
                    } catch (e) {
                        showToast(e.message || 'Giải Ước thất bại.', true);
                    }
                }),
            });
        });
    }

    // ---- TAB 2: Đổi Khế Ước (10★+) ----
    function renderTab2() {
        for (let i = 1; i <= 6; i++) {
            const b = p2?.querySelector(`[data-n="Button_type_${i}"]`);
            if (!b) continue;
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', i !== tab2RaceBtn);
        }

        const list = p2?.querySelector('[data-n="ListView_list_hero"]');
        const noList = p2?.querySelector('[data-n="Image_no_list"]');
        const tenStarHeroes = owned.filter(h => h.stars >= 10 && h.race !== 7 && (tab2RaceBtn === 6 || h.race === tab2RaceBtn));
        if (noList) ui.show(noList, tenStarHeroes.length === 0);

        if (tab2SourceHero && !owned.some(h => h.instanceId === tab2SourceHero.instanceId && h.stars >= 10)) {
            tab2SourceHero = null;
            tab2CostHeroes = [];
        }

        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'row';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '10px';
            list.style.overflowX = 'auto';
            list.style.overflowY = 'hidden';
            tenStarHeroes.forEach(h => {
                list.appendChild(makeHeroCell(itemHeroLayout, h, {
                    size: 102,
                    selected: tab2SourceHero?.instanceId === h.instanceId,
                    locked: h.locked,
                    deployed: h.deployed,
                    onClick: () => {
                        if (h.locked) { showToast('Anh Hùng đang bị khóa.', true); return; }
                        if (tab2SourceHero?.instanceId === h.instanceId) {
                            tab2SourceHero = null;
                            tab2CostHeroes = [];
                        } else {
                            tab2SourceHero = h;
                            tab2CostHeroes = [];
                        }
                        renderTab2();
                    },
                }));
            });
        }

        const leftModel = p2?.querySelector('[data-n="Panel_model_left"]');
        const rightModel = p2?.querySelector('[data-n="Panel_model_right"]');
        const plusItem = p2?.querySelector('[data-n="Panel_heroplus_item"]');
        const plusBtn = p2?.querySelector('[data-n="Button_plus"]');
        const numHero = p2?.querySelector('[data-n="Text_num_hero"]');
        const chNum = p2?.querySelector('[data-n="Text_change_num"]');

        if (leftModel) {
            mountCleanPortrait(leftModel, tab2SourceHero?.modelId || null);
        }

        const rule = tab2SourceHero ? getExchangeRule(tab2SourceHero.race, tab2SourceHero.stars) : null;
        if (chNum) chNum.textContent = rule ? String(rule.costCount) : '0';

        if (plusItem) plusItem.innerHTML = '';
        if (rightModel) rightModel.innerHTML = '';

        if (!tab2SourceHero || !rule) {
            if (plusBtn) ui.show(plusBtn, true);
            if (numHero) ui.hide(numHero);
            return;
        }

        if (numHero) {
            ui.show(numHero, true);
            numHero.textContent = `${tab2CostHeroes.length}/${rule.heroNumber}`;
            numHero.style.color = tab2CostHeroes.length >= rule.heroNumber ? '#86efac' : '#ffe873';
        }

        if (tab2CostHeroes.length > 0) {
            const firstTarget = tab2CostHeroes[0];
            if (plusBtn) ui.hide(plusBtn);
            if (plusItem) mountItem(plusItem, makeHeroCell(itemHeroLayout, firstTarget, { size: 108, onClick: () => pickTab2Copies() }));
            if (rightModel) {
                mountCleanPortrait(rightModel, firstTarget.modelId);
            }
        } else {
            if (plusBtn) ui.show(plusBtn, true);
        }
    }

    function pickTab2Copies() {
        if (!tab2SourceHero) {
            showToast('Hãy chọn 1 Anh Hùng 10★ trở lên ở danh sách bên dưới trước.', true);
            return;
        }
        const rule = getExchangeRule(tab2SourceHero.race, tab2SourceHero.stars);
        const candidates = owned.filter(h =>
            h.stars === 5
            && !h.deployed
            && h.originalHeroId !== tab2SourceHero.originalHeroId
            && rule.targetRaces.includes(h.race)
        );
        if (!candidates.length) {
            showToast(`Cần ${rule.heroNumber} bản thể 5★ cùng loại của Anh Hùng đích (${rule.targetRaces.map(r => RACE_NAMES[r]).join('/')}).`, true);
        }
        openBackOffChoiceModal({
            heroes: candidates,
            maxSelect: rule.heroNumber,
            initialHeroIds: tab2CostHeroes.map(h => h.instanceId),
            sameHeroIdOnly: true,
            descText: `Chọn đúng ${rule.heroNumber} bản thể 5★ cùng 1 Anh Hùng đích để Đổi Khế Ước ${tab2SourceHero.name} (${tab2SourceHero.stars}★)`,
            onConfirm: (picked) => {
                tab2CostHeroes = picked;
                renderTab2();
            },
        });
    }

    for (let i = 1; i <= 6; i++) {
        const b = p2?.querySelector(`[data-n="Button_type_${i}"]`);
        if (b) ui.click(b, () => { tab2RaceBtn = i; renderTab2(); });
    }
    const p2Plus = p2?.querySelector('[data-n="Button_plus"]');
    const p2Slot = p2?.querySelector('[data-n="Panel_heroplus_item"]');
    if (p2Plus) ui.click(p2Plus, () => pickTab2Copies());
    if (p2Slot) ui.click(p2Slot, () => pickTab2Copies());

    const btnChange = p2?.querySelector('[data-n="Button_change"]');
    if (btnChange) {
        ui.click(btnChange, async () => {
            if (!tab2SourceHero) { showToast('Hãy chọn 1 Anh Hùng 10★+ trước.', true); return; }
            const rule = getExchangeRule(tab2SourceHero.race, tab2SourceHero.stars);
            if (tab2CostHeroes.length < rule.heroNumber) {
                showToast(`Cần chọn đủ ${rule.heroNumber} bản thể 5★ của Anh Hùng đích (đang chọn ${tab2CostHeroes.length}).`, true);
                return;
            }
            if (backState.item1021Count < rule.costCount) {
                showToast(`Cần ${rule.costCount} Sách Thần Khế (đang có ${backState.item1021Count}). Bấm dấu + để mua thêm.`, true);
                return;
            }
            const targetName = tab2CostHeroes[0].name;
            const ok = await openComicConfirmModal({
                title: 'Xác nhận Đổi Khế Ước',
                desc: `Tiêu hao ${rule.costCount} Sách Thần Khế + ${rule.heroNumber} bản thể 5★ ${targetName} để đổi ${tab2SourceHero.name} (${tab2SourceHero.stars}★) thành ${targetName} (${tab2SourceHero.stars}★)? Bạn sẽ nhận lại ${rule.heroNumber} bản thể 5★ ${tab2SourceHero.name}.`,
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.convertOriginalBackOffHero(tab2SourceHero.instanceId, tab2CostHeroes.map(h => h.instanceId));
                    backState = res.state || backState;
                    tab2SourceHero = null;
                    tab2CostHeroes = [];
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                    await refreshState();
                    await reloadAll();
                    showToast(res.message || 'Đổi Khế Ước thành công!');
                } catch (e) {
                    showToast(e.message || 'Không thể Đổi Khế Ước.', true);
                }
            });
        });
    }

    // ---- TAB 3: Giải Ước Cao Cấp (10★+ → 9★) ----
    async function renderTab3() {
        const heroShow = p3?.querySelector('[data-n="Panel_hero_show"]');
        const modelEl = p3?.querySelector('[data-n="Panel_model"]');
        const upPanel = p3?.querySelector('[data-n="Panel_up"]');
        const namePanel = p3?.querySelector('[data-n="Panel_name"]');
        const choiceTxt = p3?.querySelector('[data-n="Text_choice"]');
        const list = p3?.querySelector('[data-n="ListView_list"]');
        const fbNum = p3?.querySelector('[data-n="Text_fallback_num"]');

        if (!tab3Hero || !owned.some(h => h.instanceId === tab3Hero.instanceId && h.stars >= 10)) {
            tab3Hero = null;
            tab3Preview = null;
            if (heroShow) ui.show(heroShow, true);
            if (modelEl) { modelEl.innerHTML = ''; ui.hide(modelEl); }
            if (upPanel) ui.hide(upPanel);
            if (namePanel) ui.hide(namePanel);
            if (choiceTxt) { ui.show(choiceTxt, true); choiceTxt.textContent = 'Chọn anh hùng 10★+ giải ước'; }
            if (fbNum) fbNum.textContent = '0';
            if (list) {
                list.innerHTML = '';
                list.style.display = 'flex';
                list.style.flexDirection = 'row';
                list.style.gap = '10px';
                [10031, 1001, 8005].forEach(iid => {
                    const c = itemCell({ size: 96, quality: iid === 10031 ? 5 : 4, icon: `${ITEM_IC}${iid}.png` });
                    c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
                    list.appendChild(c);
                });
            }
            return;
        }

        if (heroShow) ui.hide(heroShow);
        if (choiceTxt) ui.hide(choiceTxt);
        if (modelEl) {
            ui.show(modelEl, true);
            mountCleanPortrait(modelEl, tab3Hero.modelId);
        }
        if (namePanel) {
            ui.show(namePanel, true);
            const nm = namePanel.querySelector('[data-n="Text_name"]');
            if (nm) nm.textContent = tab3Hero.name;
            const rc = namePanel.querySelector('[data-n="Image_race"]');
            if (rc) ui.img(rc, uiTex(RACE_ICONS[tab3Hero.race] || 'common_33.png'));
        }

        try {
            tab3Preview = await GameApi.previewOriginalBackOffReturn(tab3Hero.instanceId);
            if (fbNum) fbNum.textContent = String(tab3Preview.costCount);
            if (upPanel) {
                ui.show(upPanel, true);
                setOriginalStars(upPanel.querySelector('[data-n="Panel_star"]'), upPanel.querySelector('[data-n="Panel_star_high"]'), tab3Preview.currentStars);
                setOriginalStars(upPanel.querySelector('[data-n="Panel_star_next"]'), upPanel.querySelector('[data-n="Panel_star_high_next"]'), tab3Preview.targetStars);
                const lvNow = upPanel.querySelector('[data-n="Text_lv_now"]');
                const lvNext = upPanel.querySelector('[data-n="Text_lv_next"]');
                if (lvNow) lvNow.textContent = `Lv.${tab3Preview.currentLevel}`;
                if (lvNext) lvNext.textContent = `Lv.${tab3Preview.targetLevel}`;
            }
            if (list) {
                list.innerHTML = '';
                list.style.display = 'flex';
                list.style.flexDirection = 'row';
                list.style.flexWrap = 'nowrap';
                list.style.gap = '10px';
                list.style.overflowX = 'auto';
                // Bản thể 5★ hoàn lại
                const selfCell = heroItemCell(itemHeroLayout, {
                    size: 96,
                    quality: 4,
                    icon: `${HEAD}${tab3Preview.selfModelId || tab3Hero.modelId}.png`,
                    raceTex: RACE_ICONS[tab3Hero.race] || 'common_33.png',
                    stars: 5,
                });
                selfCell.style.position = 'relative'; selfCell.style.left = ''; selfCell.style.top = '';
                const cnt = document.createElement('div');
                cnt.className = 'hvu-item-num';
                cnt.textContent = `x${tab3Preview.selfCopiesCount}`;
                selfCell.appendChild(cnt);
                list.appendChild(selfCell);

                (tab3Preview.dolls || []).forEach(d => {
                    const c = itemCell({ size: 96, quality: d.star >= 6 ? 5 : 4, icon: `${ITEM_IC}${d.icon}.png`, count: `x${d.count}` });
                    c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
                    list.appendChild(c);
                });
                if (tab3Preview.goldRefunded > 0) {
                    const c = itemCell({ size: 96, quality: 3, icon: `${ITEM_IC}8001.png`, count: fmtCompact(tab3Preview.goldRefunded) });
                    c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
                    list.appendChild(c);
                }
                if (tab3Preview.heroExpRefunded > 0) {
                    const c = itemCell({ size: 96, quality: 3, icon: `${ITEM_IC}8005.png`, count: fmtCompact(tab3Preview.heroExpRefunded) });
                    c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
                    list.appendChild(c);
                }
            }
        } catch (e) {
            tab3Preview = null;
            showToast(e.message || 'Không xem trước được Giải Ước Cao Cấp.', true);
        }
    }

    function pickTab3Hero() {
        const candidates = owned.filter(h => h.stars >= 10);
        if (!candidates.length) {
            showToast('Chưa có Anh Hùng 10★ trở lên để Giải Ước Cao Cấp.', true);
        }
        openBackOffChoiceModal({
            heroes: candidates,
            maxSelect: 1,
            initialHeroIds: tab3Hero ? [tab3Hero.instanceId] : [],
            descText: 'Chọn Anh Hùng 10★ trở lên để Giải Ước Cao Cấp về 9★ (Lv ≤ 205) và hoàn trả bản thể 5★ + Búp Bê phôi',
            onConfirm: async (picked) => {
                tab3Hero = picked[0] || null;
                await renderTab3();
            },
        });
    }

    const p3Plus = p3?.querySelector('[data-n="Button_plus_space"]');
    const p3Model = p3?.querySelector('[data-n="Panel_model"]');
    if (p3Plus) ui.click(p3Plus, () => pickTab3Hero());
    if (p3Model) ui.click(p3Model, () => pickTab3Hero());

    const btnFallback = p3?.querySelector('[data-n="Button_fallback"]');
    if (btnFallback) {
        ui.click(btnFallback, () => {
            if (!tab3Hero || !tab3Preview) {
                showToast('Hãy chọn 1 Anh Hùng 10★+ trước khi Giải Ước Cao Cấp.', true);
                return;
            }
            if (backState.item1021Count < tab3Preview.costCount) {
                showToast(`Cần ${tab3Preview.costCount} Sách Thần Khế (đang có ${backState.item1021Count}). Bấm dấu + để mua thêm.`, true);
                return;
            }
            const items = [
                {
                    name: `${tab3Preview.heroName} 5★`,
                    icon: `${HEAD}${tab3Preview.selfModelId || tab3Hero.modelId}.png`,
                    count: tab3Preview.selfCopiesCount,
                    countText: `x${tab3Preview.selfCopiesCount}`,
                    quality: 4,
                },
                ...(tab3Preview.dolls || []).map(d => ({
                    name: d.name,
                    icon: `${ITEM_IC}${d.icon}.png`,
                    count: d.count,
                    countText: `x${d.count}`,
                    quality: d.star >= 6 ? 5 : 4,
                })),
                tab3Preview.goldRefunded > 0 && { name: 'Vàng', icon: `${ITEM_IC}8001.png`, count: tab3Preview.goldRefunded, quality: 3 },
                tab3Preview.heroExpRefunded > 0 && { name: 'EXP AH', icon: `${ITEM_IC}8005.png`, count: tab3Preview.heroExpRefunded, quality: 3 },
                tab3Preview.breakthroughStonesRefunded > 0 && { name: 'Đá Tiến Bậc', icon: `${ITEM_IC}1001.png`, count: tab3Preview.breakthroughStonesRefunded, quality: 4 },
            ].filter(Boolean);

            openTipsResolveModal({
                desc: `Tiêu hao ${tab3Preview.costCount} Sách Thần Khế để hạ ${tab3Preview.heroName} (${tab3Preview.currentStars}★ → 9★, Lv.${tab3Preview.targetLevel}) và hoàn trả:`,
                items,
                confirmLabel: 'Giải Ước',
                onConfirm: () => withActionLock(async () => {
                    try {
                        const res = await GameApi.executeOriginalBackOffReturn(tab3Hero.instanceId);
                        tab3Hero = null;
                        tab3Preview = null;
                        backState = res.state || backState;
                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                        await refreshState();
                        await reloadAll();
                        await openRewardModal({ title: 'Giải Ước Cao Cấp Thành Công', items });
                    } catch (e) {
                        showToast(e.message || 'Giải Ước Cao Cấp thất bại.', true);
                    }
                }),
            });
        });
    }

    async function switchPage(nextPage) {
        page = nextPage;
        const bgEl = ui.el('Image_big_bg');
        if (bgEl) ui.img(bgEl, `${IMG_BASE}UIBackOff/backoff_bg_${page}.png`);

        ui.show('Panel_hero_return', page === 1);
        ui.show('Panel_cont_conver', page === 2);
        ui.show('Panel_space_time_return', page === 3);

        [
            ['Button_hero_return', 'Text_hero_return', 1],
            ['Button_cont_conver', 'Text_cont_conver', 2],
            ['Button_space_time_return', 'Text_space_time_return', 3],
        ].forEach(([bn, tn, idx]) => {
            const b = ui.el(bn);
            const t = ui.el(tn);
            if (b) b.style.filter = page === idx ? 'brightness(1.28) drop-shadow(0 0 6px rgba(255,216,102,.55))' : 'brightness(.72)';
            if (t) {
                t.style.color = page === idx ? '#ffe873' : '#d6d3d1';
                t.style.textShadow = '-1.5px 0 #1c0d04,1.5px 0 #1c0d04,0 -1.5px #1c0d04,0 1.5px #1c0d04';
            }
        });

        updateStoneCounters();
        if (page === 1) await renderTab1();
        else if (page === 2) renderTab2();
        else await renderTab3();
    }

    ui.click('Button_hero_return', () => switchPage(1));
    ui.click('Button_cont_conver', () => switchPage(2));
    ui.click('Button_space_time_return', () => switchPage(3));

    // Luật 29 — Hủy hiệp ước Anh Hùng (TAB_Rule[29] -> TAB_Describe[1252, 1537])
    ui.click('Button_details', () => openRuleModal({
        title: 'Hủy hiệp ước Anh Hùng',
        sections: [
            {
                heading: 'Quy tắc (Luật 29)',
                lines: [
                    '1. Có thể hủy hẹn anh hùng 7, 8 sao và 9 sao (tốn 10 / 20 / 30 Thư Giải Ước 1020), hủy hẹn xong được nhận Búp Bê Anh Hùng hệ này và Thẻ Bản Thể 5★ số lượng nhất định.',
                    '2. Hủy hẹn hoàn trả tất cả vật phẩm dưỡng anh hùng tốn (100% Vàng, EXP, Đá Tiến Bậc) và tự động tháo toàn bộ trang bị, Ấn Ký, Thiên Phú, Bảo Khí.',
                ],
            },
        ],
    }));
    // Luật 30 — Đổi Khế Ước (TAB_Rule[30] -> TAB_Describe[1252, 1538])
    ui.click('Button_details_1', () => openRuleModal({
        title: 'Đổi Khế Ước',
        sections: [
            {
                heading: 'Quy tắc (Luật 30)',
                lines: [
                    '1. Có thể chuyển đổi anh hùng 10–23 sao thành anh hùng khác cùng nhóm hệ, chuyển đổi cần Sách Thần Khế (1021) và mấy anh hùng 5★ tương đồng của tướng đích (10★ cần 5, 11★ cần 7, 12★ cần 9, 13★ cần 11, 14–18★ cần 13, 19–23★ cần 17).',
                    '2. Giữa Chiến Đấu – Ma Pháp – Khoa Học có thể chuyển đổi qua lại; giữa Thần Minh và Ác Ma có thể chuyển đổi qua lại.',
                    '3. Anh hùng phe Hỗn Loạn không chuyển sang phe khác.',
                    '4. Anh hùng mới kế thừa nguyên cấp, sao, đột phá, trang bị, Ấn Ký, đội hình; mọi tài nguyên dưỡng trên các bản thể 5★ nguyên liệu sẽ được hoàn trả toàn bộ.',
                ],
            },
        ],
    }));
    // Luật 31 — Hủy hiệp ước cao cấp (TAB_Rule[31] -> TAB_Describe[1252, 1539])
    ui.click('Button_details_2', () => openRuleModal({
        title: 'Hủy hiệp ước cao cấp',
        sections: [
            {
                heading: 'Quy tắc (Luật 31)',
                lines: [
                    '1. Anh Hùng bất kỳ 10–23 sao có thể hủy hẹn cao cấp, sau khi hủy hẹn anh hùng giảm xuống 9 sao.',
                    '2. Anh hùng hủy hẹn sẽ tốn Sách Thần Khế (1021), cấp sao anh hùng hủy hẹn khác nhau thì số lượng vật phẩm tốn khác nhau (10–60 sách theo TAB_Return).',
                    '3. Sau khi anh hùng hủy hẹn, trang bị anh hùng, chuyên thuộc, Ấn Ký kế thừa không đổi; trả về bản thể 5★ và vật liệu thức tỉnh bằng hình thức Búp Bê; Thiên Phú mở ở 11★, 13★ tự tháo trả về túi, và hoàn trả 100% Vàng, EXP, Đá Tiến Bậc vượt cấp.',
                    '4. Khi hủy hẹn, anh hùng vượt giới hạn cấp sẽ giảm xuống tối đa cấp 205.',
                ],
            },
        ],
    }));

    async function reloadAll() {
        const [colData, st] = await Promise.all([
            fetchOwnedWithCatalog(),
            GameApi.getOriginalBackOffState().catch(() => backState),
        ]);
        owned = colData.owned;
        backState = st || backState;
        await switchPage(page);
    }

    await reloadAll();
    return ui;
}
