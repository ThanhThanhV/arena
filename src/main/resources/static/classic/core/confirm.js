// Classic — Bộ popup chuẩn CSB gốc của Học Viện Bá Vương:
// - openComicConfirmModal → UISureAgain.json (hộp xác nhận chuẩn toàn game)
// - openClassicInputModal → UISpaceRename.json (hộp nhập liệu chuẩn)
// - openRuleModal         → UIRule.json (popup quy tắc / lịch sử / mô tả cuộn)
// - openShopBuyModal      → UIShopBuy.json (popup mua cửa hàng có chọn số lượng)
// - openRewardModal       → UIReward.json / UILuckyReward.json (popup nhận thưởng gốc)

import { itemCell, mountItem, openHvbvScreen, stackPanel, uiTex } from '../engine/csb-ui.js';
import { GameApi } from './api.js';
import { attachSourceButton } from '../screens/get-away.js';
import { escapeHtml, fmtCompact, showToast } from './state.js';

const ITEM_TIPS_QUALITY_COLORS = ['#ffffff', '#22c55e', '#38bdf8', '#c084fc', '#f97316', '#ef4444', '#facc15'];
const itemMetaCache = new Map();

function inferItemIdFromObj(it) {
    if (!it || typeof it !== 'object') return 0;
    const direct = Number(it.itemId ?? it.configId ?? 0);
    if (Number.isFinite(direct) && direct > 0) return direct;
    const rawIcon = String(it.icon || '');
    const m = /item_(\d+)\.png/i.exec(rawIcon) || /^(\d+)$/.exec(rawIcon.trim());
    if (m) return Number(m[1]) || 0;
    return 0;
}

function resolveRewardIconUrl(it) {
    if (!it) return '';
    const rawIcon = it.icon == null ? '' : String(it.icon).trim();
    if (rawIcon.startsWith('/') || rawIcon.startsWith('http') || rawIcon.startsWith('data:')) return rawIcon;
    const iconId = Number(rawIcon || it.itemId || it.configId || 0);
    if (!iconId) return '';
    const type = Number(it.itemType || 0);
    const isHero = it.target === 'hero' || it.kind === 'hero' || it.type === 'hero'
        || type === 5001 || type === 5002
        || (!type && iconId >= 100000 && iconId <= 999999);
    return isHero
        ? `/classic-game/res/icon/HeroHead/herohead_${iconId}.png`
        : `/classic-game/res/icon/Item/item_${iconId}.png`;
}

function buildTipsAccountBlock(ui, text, color) {
    const b = ui.clone('Panel_account_des');
    if (!b) return null;
    const t = b.el('Text_account');
    if (t) {
        t.textContent = String(text || '');
        Object.assign(t.style, {
            bottom: 'auto',
            top: '4px',
            height: 'auto',
            whiteSpace: 'normal',
            alignItems: 'flex-start',
            lineHeight: '1.35',
            wordBreak: 'break-word',
        });
        if (color) t.style.color = color;
    }
    const lines = String(text || '').split('\n').reduce((sum, seg) => sum + Math.max(1, Math.ceil(seg.length / 32)), 0);
    b.root.style.height = `${lines * 27 + 12}px`;
    return b.root;
}

// =====================================================================
// 0. UITipsItem (Read-only) — Xem chi tiết vật phẩm khi nhấp vào ô thưởng
// =====================================================================
export async function openItemDetailModal(it = {}) {
    if (!it || typeof it !== 'object') return null;
    const itemId = inferItemIdFromObj(it);
    let meta = null;
    if (itemId > 0) {
        const cached = itemMetaCache.get(itemId);
        if (cached && (Date.now() - cached.at) < 4000) {
            meta = cached.data;
        } else {
            try {
                const fetched = await GameApi.getOriginalBagItemDetail(itemId);
                if (fetched && typeof fetched === 'object') {
                    meta = fetched;
                    itemMetaCache.set(itemId, { at: Date.now(), data: fetched });
                }
            } catch {
                meta = cached?.data || null;
            }
        }
    }

    const ui = await openHvbvScreen('UITipsItem', { touchClose: true });
    const pt = ui.el('Panel_touch');
    if (pt) pt.style.backgroundColor = 'rgba(8, 6, 18, 0.72)';
    ui.click('Panel_touch', () => ui.close());
    ui.click('Image_close', () => ui.close());
    const bgCard = ui.el('Image_Sure_Gg') || ui.el('Image_bg');
    if (bgCard) bgCard.style.backgroundColor = '#f4ead2';

    const name = meta?.name || it.name || (itemId ? `Vật phẩm #${itemId}` : 'Vật phẩm');
    const quality = Math.max(1, Math.min(6, Number(meta?.quality ?? it.quality ?? 3)));
    const iconUrl = resolveRewardIconUrl({
        icon: it.icon || meta?.icon || itemId,
        itemId: itemId || meta?.itemId,
        itemType: meta?.itemType ?? it.itemType,
        target: it.target,
        kind: it.kind,
        type: it.type,
    });
    const receivedCount = it.count != null && it.count !== '' ? String(it.count) : '';
    const ownedCount = meta != null && meta.count != null ? Number(meta.count) : null;

    mountItem(ui.el('Panel_item_show'), itemCell({
        icon: iconUrl,
        iconHtml: it.iconHtml || '',
        quality,
        count: ownedCount != null ? fmtCompact(ownedCount) : receivedCount,
        stars: it.stars || meta?.star || 0,
        lv: it.lv || '',
    }));

    const nm = ui.text('Text_item_name', name);
    if (nm) {
        nm.style.color = ITEM_TIPS_QUALITY_COLORS[quality] || '#ffffff';
        nm.style.textShadow = '-1.5px 0 #2b1404,1.5px 0 #2b1404,0 -1.5px #2b1404,0 1.5px #2b1404';
    }
    attachSourceButton(ui, itemId);
    if (ownedCount != null) {
        ui.text('Text_num_title', 'Đang có:');
        ui.text('Text_num', fmtCompact(ownedCount));
    } else {
        ui.text('Text_num_title', 'Số lượng:');
        ui.text('Text_num', receivedCount || '1');
    }

    const blocks = [];
    const fn = ui.clone('Panel_function');
    if (fn) {
        const fd = fn.text('Text_basic_des', 'Loại:');
        const typeLabel = meta?.typeDesc || it.typeDesc || (itemId >= 8000 && itemId < 9000 ? 'Tiền tệ / Tài nguyên' : 'Vật phẩm');
        const fv = fn.text('Text_basic_des_0', typeLabel);
        if (fd) fd.style.fontSize = '20px';
        if (fv) { fv.style.left = '82px'; fv.style.fontSize = '20px'; }
        fn.hide('Panel_item_type');
        blocks.push(fn.root);
    }
    if (receivedCount) {
        const gotBlk = buildTipsAccountBlock(ui, `Nhận được: ×${receivedCount}`, '#15803d');
        if (gotBlk) blocks.push(gotBlk);
    }
    const descMain = meta?.describe || it.desc || it.describe || it.subtitle || '';
    if (descMain) {
        const dBlk = buildTipsAccountBlock(ui, descMain, '#3b2410');
        if (dBlk) blocks.push(dBlk);
    } else {
        const fallbackBlk = buildTipsAccountBlock(ui, `${name} — vật phẩm nhận được trong Học Viện Bá Vương.`, '#5c3a1e');
        if (fallbackBlk) blocks.push(fallbackBlk);
    }
    if (it.desc && meta?.describe && it.desc !== meta.describe) {
        const extraBlk = buildTipsAccountBlock(ui, it.desc, '#5c3a1e');
        if (extraBlk) blocks.push(extraBlk);
    }
    if (Number(meta?.sellPrice || 0) > 0) {
        const sellBlk = buildTipsAccountBlock(ui, `Giá bán: ${fmtCompact(meta.sellPrice)} Vàng / cái`, '#8a4b00');
        if (sellBlk) blocks.push(sellBlk);
    }

    stackPanel({
        panel: ui.el('Panel_tips_show'),
        bg: ui.el('Image_Sure_Gg'),
        list: ui.el('ListView_1'),
        items: blocks,
        padBottom: 20,
    });
    return ui;
}

/** Quy chuẩn 1 mục phần thưởng bất kỳ từ response backend sang định dạng openRewardModal. */
export function normalizeRewardItem(raw) {
    if (!raw || typeof raw !== 'object') return null;
    const itemId = Number(raw.itemId ?? raw.configId ?? raw.id ?? 0);
    const countVal = raw.count ?? raw.num ?? raw.amount ?? raw.quantity ?? raw.qty ?? 1;
    const countNum = Number(countVal);
    if (Number.isFinite(countNum) && countNum <= 0) return null;
    const name = raw.name || raw.itemName || raw.heroName || raw.title || (itemId ? `Vật phẩm #${itemId}` : 'Vật phẩm');
    const quality = Math.max(1, Math.min(6, Number(raw.quality ?? raw.gradeQuality ?? (raw.stars ? Math.min(6, raw.stars) : 3))));
    const icon = resolveRewardIconUrl({
        icon: raw.icon ?? raw.iconUrl ?? raw.modelId ?? itemId,
        itemId,
        itemType: raw.itemType,
        target: raw.target,
        kind: raw.kind,
        type: raw.type,
    });
    return {
        itemId: itemId || undefined,
        itemType: raw.itemType,
        target: raw.target,
        name,
        icon,
        iconHtml: raw.iconHtml || '',
        quality,
        count: Number.isFinite(countNum) ? fmtCompact(countNum) : String(countVal),
        rawCount: Number.isFinite(countNum) ? countNum : undefined,
        stars: Number(raw.stars || raw.star || 0) || 0,
        lv: raw.lv || (raw.level > 0 && raw.target === 'hero' ? `Lv.${raw.level}` : ''),
        desc: raw.desc || raw.describe || raw.subtitle || '',
        typeDesc: raw.typeDesc || '',
    };
}

/** Tự động trích xuất danh sách vật phẩm nhận được từ bất kỳ response backend nào. */
export function extractRewardItems(res, fallbackItems = []) {
    const out = [];
    const pushRaw = (x) => {
        const norm = normalizeRewardItem(x);
        if (norm) out.push(norm);
    };
    if (Array.isArray(res)) {
        res.forEach(pushRaw);
    } else if (res && typeof res === 'object') {
        const arrayKeys = ['award', 'rewards', 'items', 'refundItems', 'refund', 'grantedItems', 'granted', 'loot', 'drops', 'results'];
        for (const k of arrayKeys) {
            if (Array.isArray(res[k]) && res[k].length) {
                res[k].forEach(pushRaw);
                break;
            }
        }
        if (!out.length && Array.isArray(res.mintedSigils) && res.mintedSigils.length) {
            const sigilQ = { GREEN: 2, BLUE: 3, PURPLE: 4, RED: 5, GOLD: 6 };
            res.mintedSigils.forEach((s) => pushRaw({
                itemId: s.itemId || 7001,
                name: s.typeName ? `Ấn Ký ${s.typeName}` : (s.name || 'Ấn Ký'),
                quality: sigilQ[s.grade] || 5,
                icon: s.icon || '/classic-game/res/icon/Item/item_7001.png',
                count: 1,
                desc: [s.skill1Name, s.skill2Name].filter(Boolean).join(' + '),
            }));
        }
        if (!out.length && res.sigil && typeof res.sigil === 'object') {
            const s = res.sigil;
            const sigilQ = { GREEN: 2, BLUE: 3, PURPLE: 4, RED: 5, GOLD: 6 };
            pushRaw({
                itemId: s.itemId || 7001,
                name: s.typeName ? `Ấn Ký ${s.typeName}` : (s.name || 'Ấn Ký'),
                quality: sigilQ[s.grade] || 4,
                icon: s.icon || '/classic-game/res/icon/Item/item_7001.png',
                count: 1,
                desc: [s.skill1Name, s.skill2Name].filter(Boolean).join(' + '),
            });
        }
        if (!out.length && res.relic && typeof res.relic === 'object') {
            const rl = res.relic;
            const relicQ = { COMMON: 2, RARE: 3, EPIC: 4, LEGENDARY: 5, PERFECT: 6 };
            pushRaw({
                itemId: rl.itemId || 0,
                name: rl.name || 'Bảo Khí',
                quality: relicQ[rl.quality] || 4,
                icon: rl.icon || '',
                count: 1,
                desc: rl.effectDesc || rl.setName || '',
            });
        }
        if (!out.length && res.equipment && typeof res.equipment === 'object') {
            const eq = res.equipment;
            pushRaw({
                itemId: eq.configId || eq.itemId || 0,
                name: eq.name || 'Trang bị',
                quality: eq.quality || 4,
                icon: eq.icon || eq.configId || 0,
                count: Number(res.craftedCount || eq.count || 1),
            });
        }
        if (!out.length && res.item && typeof res.item === 'object') {
            pushRaw(res.item);
        }
        // Các trường số lượng tài nguyên trực tiếp (Vàng, Kim Cương, Đá Tiến Bậc, EXP, Xu Bang, Mảnh Ấn Ký...)
        if (!out.length) {
            const scalarMap = [
                [res.goldGained ?? res.goldRefunded ?? res.goldAwarded ?? res.gold, 8001, 'Vàng', 3],
                [res.gemsAwarded ?? res.gemsGained ?? res.gemsRefunded ?? res.diamondsGained, 8002, 'Kim Cương', 5],
                [res.heroExpGained ?? res.heroExpRefunded ?? res.heroExp, 8005, 'EXP Anh Hùng', 3],
                [res.breakthroughStonesRefunded ?? res.breakthroughStonesGained ?? res.breakthroughStones, 1001, 'Đá Tiến Bậc', 4],
                [res.soulCoinsRefunded ?? res.soulCoinsGained, 8015, 'Tình Báo Anh Hùng', 4],
                [res.forgePointsGained, 8021, 'Điểm Đúc', 4],
                [res.guildCoinsRefunded ?? res.guildCoinsGained, 8011, 'Xu Bang', 4],
                [res.sigilShardsGained ?? res.sigilShardsRefunded ?? res.refundShards, 8028, 'Mảnh Ấn Ký', 4],
                [res.friendshipPointsGained, 8027, 'Điểm Tình Bạn', 3],
            ];
            for (const [val, id, label, q] of scalarMap) {
                const n = Number(val || 0);
                if (n > 0) pushRaw({ itemId: id, name: label, icon: id, quality: q, count: n });
            }
        }
    }
    if (!out.length && Array.isArray(fallbackItems) && fallbackItems.length) {
        fallbackItems.forEach(pushRaw);
    }
    return out;
}

/** Mở popup nhận vật phẩm chuẩn UIReward nếu có ít nhất 1 vật phẩm. Click từng ô xem chi tiết UITipsItem. */
export async function showRewardPopup(res, opts = {}) {
    const items = extractRewardItems(opts.items ? opts.items : res, opts.fallbackItems || []);
    if (!items.length) return false;
    await openRewardModal({
        title: opts.title || 'NHẬN THƯỞNG',
        subtitle: opts.subtitle || '',
        items,
        zIndex: opts.zIndex,
    });
    return true;
}

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function fitBtnText(btnEl, childName, text) {
    if (!btnEl) return;
    const t = btnEl.querySelector(`[data-n="${childName}"]`);
    if (!t) return;
    const bw = parseFloat(btnEl.style.width || '162') || 162;
    const bh = parseFloat(btnEl.style.height || '68') || 68;
    t.textContent = text;
    t.style.left = '8px';
    t.style.bottom = '0px';
    t.style.width = `${Math.max(60, bw - 16)}px`;
    t.style.height = `${bh}px`;
    t.style.display = 'flex';
    t.style.alignItems = 'center';
    t.style.justifyContent = 'center';
    t.style.whiteSpace = 'nowrap';
    t.style.fontSize = String(text).length > 12 ? '21px' : '25px';
    t.style.color = '#fff';
    t.style.textShadow = '-2px 0 #3a1904,2px 0 #3a1904,0 -2px #3a1904,0 2px #3a1904';
}

function widenText(el, width, align = 'left') {
    if (!el) return;
    el.style.width = `${width}px`;
    el.style.whiteSpace = 'nowrap';
    el.style.overflow = 'hidden';
    el.style.textOverflow = 'ellipsis';
    el.style.display = 'block';
    el.style.textAlign = align;
}

// =====================================================================
// 1. UISureAgain — Hộp xác nhận chuẩn bản gốc
// =====================================================================
export async function openComicConfirmModal(o = {}) {
    const ui = await openHvbvScreen('UISureAgain', { touchClose: false, ...(o.zIndex ? { zIndex: Number(o.zIndex) } : {}) });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v) => {
            if (settled) return;
            settled = true;
            ui.close();
            resolve(v);
        };

        const sureBtn = ui.el('Button_Sure');
        const closeBtn = ui.el('Button_Close');
        ui.hide('Panel_line');
        fitBtnText(sureBtn, 'Text_sure', o.confirmLabel || 'Xác nhận');
        fitBtnText(closeBtn, 'Text_close', o.cancelLabel || 'Hủy');

        if (o.confirmTone === 'red' && sureBtn) {
            sureBtn.style.filter = 'hue-rotate(-26deg) saturate(1.45)';
        }
        if (o.hideCancel && closeBtn && sureBtn) {
            closeBtn.classList.add('hvu-hide');
            sureBtn.style.left = `${Math.round((720 - (parseFloat(sureBtn.style.width) || 200)) / 2)}px`;
        }

        const tips = ui.el('Text_tips');
        if (tips) {
            tips.textContent = '';
            tips.style.left = '62px';
            tips.style.bottom = '578px';
            tips.style.width = '596px';
            tips.style.height = '226px';
            tips.style.display = 'flex';
            tips.style.alignItems = 'center';
            tips.style.justifyContent = 'center';
            tips.style.overflowY = 'auto';
            tips.style.pointerEvents = 'auto';
            tips.style.whiteSpace = 'normal';
            tips.style.textShadow = 'none';

            const tag = [o.ribbonPrefix, o.ribbonAccent].filter(Boolean).join(' ') || o.sectionTitle || '';
            const descText = o.desc ?? o.message ?? '';
            const hasMedia = Boolean(o.avatarHtml || o.icon);
            const wrap = document.createElement('div');
            wrap.style.cssText = `width:100%;max-height:100%;box-sizing:border-box;padding:8px 12px;display:flex;`
                + `gap:16px;align-items:center;justify-content:${hasMedia ? 'flex-start' : 'center'};`
                + `text-align:${hasMedia ? 'left' : 'center'};color:#2b2016;font-family:'HVBV-UTM',system-ui,sans-serif;`;
            wrap.innerHTML = `
                ${hasMedia ? `<div style="flex:none;width:74px;height:74px;display:grid;place-items:center;border-radius:10px;background:rgba(90,52,18,.12);border:2px solid #b98b4e">${o.avatarHtml || o.icon}</div>` : ''}
                <div style="flex:1;min-width:0">
                    ${tag ? `<div style="display:inline-block;padding:2px 12px;margin-bottom:6px;border-radius:999px;background:#b96e1d;color:#fff7dc;font-size:17px;font-weight:800">${escapeHtml(tag)}</div>` : ''}
                    ${o.title ? `<div style="font-size:25px;font-weight:900;color:#6b2b08;line-height:1.22;margin-bottom:6px">${escapeHtml(o.title)}</div>` : ''}
                    ${descText ? `<div style="font-size:21px;line-height:1.38;color:#2b2b34;white-space:pre-line;word-break:break-word">${escapeHtml(descText)}</div>` : ''}
                    ${o.sub ? `<div style="font-size:19px;line-height:1.3;color:#7a4512;font-weight:700;margin-top:6px;white-space:pre-line">${escapeHtml(o.sub)}</div>` : ''}
                    ${o.note ? `<div style="font-size:17px;line-height:1.3;color:#6f5b46;margin-top:5px;white-space:pre-line">${escapeHtml(o.note)}</div>` : ''}
                </div>`;
            tips.appendChild(wrap);
        }

        ui.click(sureBtn, () => done(true));
        if (closeBtn) ui.click(closeBtn, () => done(false));
        ui.click('Panel_touch', () => done(false));
        ui.click('Image_28', () => done(false));
        ui.overlay.addEventListener('click', (ev) => {
            const t = ev.target;
            if (t === ui.overlay || t.classList?.contains('hvu-stage')) done(false);
        });
    });
}

// =====================================================================
// 2. UISpaceRename — Hộp nhập liệu chuẩn bản gốc (Giftcode / Đổi tên)
// =====================================================================
export async function openClassicInputModal(o = {}) {
    const ui = await openHvbvScreen('UISpaceRename', { touchClose: false });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v) => {
            if (settled) return;
            settled = true;
            ui.close();
            resolve(v);
        };

        ui.hide('Text_name_cost');
        ui.hide('Panel_line');
        fitBtnText(ui.el('Button_sure'), 'Text_sure', o.confirmLabel || 'Xác nhận');
        fitBtnText(ui.el('Button_close'), 'Text_close', o.cancelLabel || 'Hủy');

        const des = ui.el('Text_name_des');
        if (des) {
            des.textContent = o.inputLabel || 'Nhập:';
            des.style.left = '86px';
            des.style.width = '84px';
            des.style.fontSize = '22px';
            des.style.color = '#3b2410';
            des.style.textShadow = 'none';
        }

        const noteEl = ui.el('Text_name_free');
        if (noteEl) {
            const noteText = [o.title, o.desc].filter(Boolean).join(' — ');
            noteEl.textContent = noteText;
            noteEl.style.left = '76px';
            noteEl.style.bottom = '648px';
            noteEl.style.width = '568px';
            noteEl.style.height = '58px';
            noteEl.style.justifyContent = 'center';
            noteEl.style.textAlign = 'center';
            noteEl.style.whiteSpace = 'pre-wrap';
            noteEl.style.fontSize = '19px';
            noteEl.style.lineHeight = '1.28';
            noteEl.style.color = '#4a3520';
            noteEl.style.textShadow = 'none';
        }

        const fieldHost = ui.el('TextField_name');
        const input = document.createElement('input');
        input.type = 'text';
        input.maxLength = Number(o.maxLength || 60);
        input.placeholder = o.placeholder || '';
        input.value = o.initialValue || '';
        input.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;box-sizing:border-box;padding:0 14px;'
            + "border:0;outline:none;background:transparent;color:#2b1c0e;font:700 22px 'HVBV-UTM',system-ui,sans-serif;";
        if (fieldHost) {
            fieldHost.textContent = '';
            fieldHost.style.pointerEvents = 'auto';
            fieldHost.appendChild(input);
        }

        ui.click('Button_sure', () => done(input.value.trim()));
        ui.click('Button_close', () => done(null));
        ui.click('Panel_touch', () => done(null));
        ui.click('Image_17', () => done(null));
        input.addEventListener('keydown', (e) => {
            if (e.key === 'Enter') done(input.value.trim());
            if (e.key === 'Escape') done(null);
        });
        setTimeout(() => input.focus(), 30);
    });
}

// =====================================================================
// 3. UIRule — Popup Quy tắc / Lịch sử / Thông tin cuộn chuẩn bản gốc
// =====================================================================
export async function openRuleModal({ title = '', sections = [], zIndex = 0 } = {}) {
    const ui = await openHvbvScreen('UIRule', zIndex ? { zIndex: Number(zIndex) } : {});
    const titleTpl = ui.el('Panel_title');
    const explainTpl = ui.el('Panel_explain');
    if (titleTpl) titleTpl.classList.add('hvu-hide');
    if (explainTpl) explainTpl.classList.add('hvu-hide');

    // Thay tiêu đề ảnh mặc định "Hướng dẫn" (Image_title) bằng tiêu đề thực khi có truyền title
    const cleanTitle = String(title || '').trim();
    if (cleanTitle && cleanTitle.toLowerCase() !== 'hướng dẫn') {
        ui.hide('Image_title');
        const ribbon = ui.el('Image_7');
        if (ribbon) {
            let hdr = ribbon.querySelector('.cl-rule-hdr');
            if (!hdr) {
                hdr = document.createElement('div');
                hdr.className = 'hvu hvu-text cl-rule-hdr';
                hdr.style.cssText = 'left:12px;bottom:0;width:342px;height:58px;justify-content:center;align-items:center;'
                    + 'font:900 22px HVBV-UTM,sans-serif;color:#fff7d6;text-shadow:-1.5px 0 #3a1904,1.5px 0 #3a1904,0 -1.5px #3a1904,0 1.5px #3a1904;'
                    + 'white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
                ribbon.appendChild(hdr);
            }
            hdr.textContent = cleanTitle;
        }
    }

    const list = ui.el('ListView_explain');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';
        list.style.padding = '6px 4px 18px';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';
        list.style.pointerEvents = 'auto';
        list.style.boxSizing = 'border-box';

        const listSections = sections.length
            ? sections
            : [{ heading: title || 'Thông tin', lines: ['Chưa có dữ liệu.'] }];

        listSections.forEach((sec) => {
            const headingText = sec.heading || sec.title || '';
            const lineList = Array.isArray(sec.lines) ? sec.lines : (sec.body ? [sec.body] : []);
            if (headingText && titleTpl) {
                const head = titleTpl.cloneNode(true);
                head.classList.remove('hvu-hide');
                head.style.position = 'relative';
                head.style.left = '0px';
                head.style.bottom = '0px';
                head.style.width = '474px';
                head.style.height = '44px';
                head.style.flex = '0 0 auto';
                const imgBg = head.querySelector('[data-n="Image_1"]');
                if (imgBg) {
                    const s9 = imgBg.querySelector('.hvu-s9');
                    if (s9) s9.remove();
                    imgBg.style.height = '44px';
                    imgBg.style.bottom = '0px';
                    imgBg.style.background = `url('${uiTex('common_107.png')}') center/100% 100% no-repeat`;
                }
                const t = head.querySelector('[data-n="Text_title"]');
                if (t) {
                    t.textContent = headingText;
                    t.style.left = '16px';
                    t.style.bottom = '0px';
                    t.style.width = '442px';
                    t.style.height = '44px';
                    t.style.justifyContent = 'center';
                    t.style.alignItems = 'center';
                    t.style.color = '#3a2c44';
                    t.style.fontSize = '22px';
                    t.style.textShadow = 'none';
                }
                list.appendChild(head);
            }
            lineList.forEach((line) => {
                if (!line) return;
                const row = document.createElement('div');
                row.className = 'hvu';
                row.style.cssText = 'position:relative;flex:0 0 auto;width:470px;box-sizing:border-box;padding:4px 10px;color:#333e5f;'
                    + "font:700 17.5px/1.38 'HVBV-UTM',system-ui,sans-serif;white-space:pre-wrap;word-break:break-word;text-shadow:none;";
                row.textContent = String(line);
                list.appendChild(row);
            });
        });
    }
    const closeHint = ui.el('Image_2');
    if (closeHint) closeHint.style.bottom = '252px';
    return ui;
}

// =====================================================================
// 4. UIShopBuy — Popup Mua Cửa Hàng gốc (chọn số lượng & thanh trượt)
// =====================================================================
export async function openShopBuyModal(o = {}) {
    const ui = await openHvbvScreen('UIShopBuy', { touchClose: false });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v) => {
            if (settled) return;
            settled = true;
            ui.close();
            resolve(v);
        };

        const unitPrice = Math.max(0, Number(o.unitPrice ?? o.price ?? 0));
        const balance = o.balance == null ? null : Math.max(0, Number(o.balance || 0));
        const minLimit = Math.max(0, Number(o.minQty ?? o.minLimit ?? 1));
        const maxLimit = Math.max(minLimit, Number(o.maxQty ?? o.maxLimit ?? 1));
        const span = Math.max(0, maxLimit - minLimit);
        const affordableMax = (balance != null && unitPrice > 0)
            ? Math.max(minLimit, Math.min(maxLimit, Math.floor(balance / unitPrice)))
            : maxLimit;
        const defaultStart = o.initialQty ?? o.defaultQty ?? Math.max(1, minLimit);
        let qty = Math.max(minLimit, Math.min(maxLimit, Math.trunc(Number(defaultStart) || 0)));

        const resolvedIcon = o.icon || o.iconUrl || o.itemIcon || '';
        const resolvedQuality = o.quality ?? o.itemQuality ?? 3;
        const resolvedName = o.name || o.itemName || 'Vật phẩm';
        const resolvedCurrencyIcon = o.currencyIcon || o.currencyIconUrl || '';
        const resolvedStockText = o.stockText || o.subtitle || '';

        const cellOpts = o.itemCellOpts || (resolvedIcon ? { icon: resolvedIcon, quality: resolvedQuality } : { quality: resolvedQuality });
        const cell = itemCell(cellOpts);
        mountItem(ui.el('Panel_item'), cell);

        const nm = ui.el('Text_item_name');
        if (nm) {
            nm.textContent = resolvedName;
            widenText(nm, 360, 'left');
            nm.style.fontSize = '25px';
            nm.style.color = '#4a2508';
            nm.style.textShadow = 'none';
        }
        const coinImg = ui.el('Image_coin');
        if (coinImg && resolvedCurrencyIcon) {
            coinImg.style.backgroundImage = `url('${resolvedCurrencyIcon}')`;
        }
        const coinNum = ui.el('Text_coin_num');
        if (coinNum) {
            coinNum.textContent = fmt(unitPrice);
            coinNum.style.left = '278px';
            coinNum.style.width = '106px';
            coinNum.style.justifyContent = 'center';
            coinNum.style.fontSize = '22px';
        }
        const pur = ui.el('Text_purchase');
        if (pur) {
            pur.textContent = resolvedStockText || (balance != null ? `Có: ${fmt(balance)}` : '');
            widenText(pur, 236, 'left');
            pur.style.fontSize = '20px';
            pur.style.color = '#af4e00';
            pur.style.textShadow = 'none';
        }

        const buyDes = ui.el('Text_buy_des');
        if (buyDes) {
            buyDes.textContent = 'Số lượng mua:';
            widenText(buyDes, 180, 'left');
            buyDes.style.color = '#474746';
            buyDes.style.textShadow = 'none';
        }
        const buyNum = ui.el('Text_buy_num');
        let qtyInput = null;
        if (buyNum) {
            buyNum.style.left = '296px';
            widenText(buyNum, 220, 'left');
            buyNum.style.color = '#2b8a1e';
            buyNum.style.textShadow = 'none';
            if (span > 0) {
                buyNum.textContent = '';
                buyNum.style.pointerEvents = 'auto';
                buyNum.style.display = 'flex';
                buyNum.style.alignItems = 'center';
                buyNum.style.gap = '4px';
                qtyInput = document.createElement('input');
                qtyInput.type = 'text';
                qtyInput.inputMode = 'numeric';
                qtyInput.setAttribute('aria-label', 'Số lượng mua');
                qtyInput.maxLength = String(maxLimit).length;
                qtyInput.value = String(qty);
                qtyInput.style.cssText = 'width:58px;height:30px;padding:0 6px;box-sizing:border-box;text-align:center;'
                    + 'border:1.5px solid #b58d58;border-radius:6px;background:rgba(255,250,236,0.92);color:#1f7a18;'
                    + "font:800 21px 'HVBV-UTM',system-ui,sans-serif;outline:none;pointer-events:auto;";
                const maxLbl = document.createElement('span');
                maxLbl.textContent = `/${maxLimit}`;
                maxLbl.style.cssText = 'color:#5c4630;font:700 20px "HVBV-UTM",system-ui,sans-serif;';
                buyNum.append(qtyInput, maxLbl);
            }
        }
        const totDes = ui.el('Text_total');
        if (totDes) {
            totDes.textContent = 'Tổng chi phí:';
            widenText(totDes, 175, 'left');
            totDes.style.color = '#474746';
            totDes.style.textShadow = 'none';
        }
        const totNum = ui.el('Text_total_num');
        if (totNum) {
            totNum.style.left = '290px';
            widenText(totNum, 320, 'left');
            totNum.style.textShadow = 'none';
        }

        const sureBtn = ui.el('Button_Sure');
        fitBtnText(sureBtn, 'Text_sure', o.confirmLabel || 'Mua');
        fitBtnText(ui.el('Button_Close'), 'Text_close', o.cancelLabel || 'Hủy');

        const minusBtn = ui.el('Button_minus');
        const addBtn = ui.el('Button_add');
        const maxBtn = ui.el('Button_max');
        const thumb = ui.el('Button_slippage');
        const track = ui.el('Panel_slippage');

        let holdDelay = null;
        let holdInterval = null;
        const stopHold = () => {
            if (holdDelay) { clearTimeout(holdDelay); holdDelay = null; }
            if (holdInterval) { clearInterval(holdInterval); holdInterval = null; }
        };
        const finish = (v) => {
            stopHold();
            done(v);
        };

        const sync = (fromInput = false) => {
            if (qtyInput && !fromInput) {
                qtyInput.value = String(qty);
            } else if (!qtyInput && buyNum) {
                buyNum.textContent = span > 0 ? `${qty}/${maxLimit}` : String(qty);
            }
            const total = qty * unitPrice;
            const lack = balance != null && total > balance;
            if (totNum) {
                const curSuffix = o.currencyName ? ` ${o.currencyName}` : '';
                totNum.textContent = `${fmt(total)}${curSuffix}`;
                totNum.style.color = lack ? '#c62828' : (qty <= 0 ? '#7a6a58' : '#1b7a1e');
            }
            const pct = span <= 0 ? 100 : Math.round(((qty - minLimit) / span) * 100);
            ui.bar('LoadingBar_slippage', pct);
            if (thumb) thumb.style.left = `${Math.round(192 + (pct / 100) * 212)}px`;
            if (minusBtn) minusBtn.classList.toggle('hvu-disabled', qty <= minLimit);
            if (addBtn) addBtn.classList.toggle('hvu-disabled', qty >= maxLimit);
            if (maxBtn) maxBtn.classList.toggle('hvu-disabled', span <= 0);
            if (sureBtn) sureBtn.classList.toggle('hvu-disabled', qty <= 0 || lack);
        };

        const setQty = (next, fromInput = false) => {
            const clamped = Math.max(minLimit, Math.min(maxLimit, Math.trunc(Number(next) || 0)));
            if (clamped !== qty || !fromInput) {
                qty = clamped;
                sync(fromInput);
            }
        };

        const bindStepBtn = (btn, delta) => {
            if (!btn) return;
            const step = () => {
                const next = qty + delta;
                if (next < minLimit || next > maxLimit) { stopHold(); return; }
                setQty(next);
            };
            btn.addEventListener('pointerdown', (ev) => {
                if (ev.button !== 0 && ev.pointerType === 'mouse') return;
                ev.preventDefault();
                stopHold();
                step();
                holdDelay = setTimeout(() => {
                    holdInterval = setInterval(step, 55);
                }, 320);
            });
            ['pointerup', 'pointerleave', 'pointercancel'].forEach((t) => btn.addEventListener(t, stopHold));
        };
        bindStepBtn(minusBtn, -1);
        bindStepBtn(addBtn, +1);

        ui.click(maxBtn, () => {
            if (span > 0) setQty(affordableMax);
        });

        const applySliderClientX = (clientX) => {
            if (span <= 0 || !track) return;
            const rect = track.getBoundingClientRect();
            const ratio = Math.max(0, Math.min(1, (clientX - rect.left) / Math.max(1, rect.width)));
            setQty(minLimit + Math.round(ratio * span));
        };
        const bindSliderDrag = (el) => {
            if (!el) return;
            el.style.touchAction = 'none';
            el.addEventListener('pointerdown', (ev) => {
                if (span <= 0) return;
                ev.preventDefault();
                try { el.setPointerCapture(ev.pointerId); } catch (_) {}
                applySliderClientX(ev.clientX);
                const onMove = (mEv) => applySliderClientX(mEv.clientX);
                const onUp = () => {
                    el.removeEventListener('pointermove', onMove);
                    el.removeEventListener('pointerup', onUp);
                    el.removeEventListener('pointercancel', onUp);
                };
                el.addEventListener('pointermove', onMove);
                el.addEventListener('pointerup', onUp);
                el.addEventListener('pointercancel', onUp);
            });
        };
        bindSliderDrag(track);
        bindSliderDrag(thumb);

        if (qtyInput) {
            qtyInput.addEventListener('focus', () => qtyInput.select());
            qtyInput.addEventListener('input', () => {
                const digits = qtyInput.value.replace(/\D+/g, '');
                if (digits !== qtyInput.value) qtyInput.value = digits;
                if (digits === '') {
                    qty = minLimit;
                    sync(true);
                    return;
                }
                const parsed = Math.max(minLimit, Math.min(maxLimit, parseInt(digits, 10)));
                if (String(parsed) !== digits) qtyInput.value = String(parsed);
                setQty(parsed, true);
            });
            qtyInput.addEventListener('blur', () => {
                const parsed = qtyInput.value === '' ? minLimit : parseInt(qtyInput.value, 10);
                setQty(Number.isFinite(parsed) ? parsed : minLimit, false);
            });
            qtyInput.addEventListener('keydown', (ev) => {
                if (ev.key === 'Enter') {
                    qtyInput.blur();
                    sureBtn?.click();
                } else if (ev.key === 'Escape') {
                    finish(null);
                }
            });
        }

        ui.click(sureBtn, async () => {
            const total = qty * unitPrice;
            if (qty <= 0) {
                showToast('Vui lòng chọn số lượng từ 1 trở lên.', true);
                return;
            }
            if (balance != null && total > balance) {
                showToast(`Không đủ ${o.currencyName || 'tài nguyên'} (cần ${fmt(total)}, đang có ${fmt(balance)}).`, true);
                return;
            }
            const chosen = qty;
            finish(chosen);
            if (typeof o.onBuy === 'function') {
                await o.onBuy(chosen);
            }
        });
        ui.click('Button_Close', () => finish(null));
        ui.click('Panel_touch', () => finish(null));
        ui.click('Image_28', () => finish(null));
        sync();
    });
}

// =====================================================================
// 5. UIReward / UILuckyReward — Popup Nhận thưởng gốc (lưới vật phẩm)
// =====================================================================
export async function openRewardModal(o = {}) {
    const isLucky = Boolean(o.againLabel && typeof o.onAgain === 'function');
    const ui = await openHvbvScreen(isLucky ? 'UILuckyReward' : 'UIReward', { touchClose: !isLucky, zIndex: Number(o.zIndex || 1650) });
    return new Promise((resolve) => {
        let settled = false;
        const closeUi = ui.close;
        const done = (v = true) => {
            if (settled) return;
            settled = true;
            closeUi();
            resolve(v);
        };
        ui.close = () => done(true); // phím Esc / chạm nền cũng phải trả lời, nếu không nơi đang chờ bị khóa thao tác

        // Tiêu đề chúc mừng vào Panel_title_effect (bản gốc là Spine banner)
        const titleFx = ui.el('Panel_title_effect');
        if (titleFx) {
            titleFx.innerHTML = '';
            const banner = document.createElement('div');
            banner.style.cssText = 'position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none;';
            banner.innerHTML = `<div style="font:900 38px/1.1 'HVBV-Cafeta','HVBV-UTM',sans-serif;color:#ffe978;letter-spacing:1px;`
                + `text-shadow:-3px 0 #5a2204,3px 0 #5a2204,0 -3px #5a2204,0 3px #5a2204,0 5px 10px rgba(0,0,0,.65)">${escapeHtml(o.title || 'NHẬN THƯỞNG')}</div>`
                + (o.subtitle ? `<div style="margin-top:6px;font:700 20px 'HVBV-UTM',sans-serif;color:#fff6d6;text-shadow:0 2px 4px #000">${escapeHtml(o.subtitle)}</div>` : '');
            titleFx.appendChild(banner);
        }

        if (!isLucky) {
            ui.hide('Text_title');
            ui.hide('Text_congratulate');
            ui.hide('Panel_high_call');
            ui.hide('Panel_guide_close');
            ui.click('Panel_touch', () => done(true));
            ui.click('Image_close', () => done(true));
        } else {
            fitBtnText(ui.el('Button_1'), 'Text_2', o.confirmLabel || 'Xác nhận');
            fitBtnText(ui.el('Button_1_0'), 'Text_again', o.againLabel);
            ui.click('Button_1', () => done('close'));
            ui.click('Button_1_0', () => {
                done('again');
                o.onAgain();
            });
            ui.click('Panel_touch', () => done('close'));
        }

        const tpl = ui.el('Panel_goods');
        if (tpl) tpl.classList.add('hvu-hide');
        const list = ui.el('ListView_reward');
        if (list) {
            list.innerHTML = '';
            list.style.justifyContent = 'center';
            list.style.alignItems = 'flex-start';
            list.style.gap = '10px 10px';
            list.style.padding = '8px 4px';

            (o.items || []).forEach((it) => {
                const card = document.createElement('div');
                card.className = 'hvu hvu-clickable';
                card.title = 'Nhấp để xem chi tiết vật phẩm';
                card.style.cssText = 'position:relative;width:120px;height:146px;display:flex;flex-direction:column;align-items:center;cursor:pointer;pointer-events:auto;';
                const slot = document.createElement('div');
                slot.style.cssText = 'position:relative;width:110px;height:110px;pointer-events:none;';
                const normIcon = resolveRewardIconUrl(it);
                mountItem(slot, itemCell({
                    icon: normIcon,
                    iconHtml: it.iconHtml || '',
                    quality: it.quality ?? 4,
                    count: it.count != null ? String(it.count) : '',
                    stars: it.stars || 0,
                    lv: it.lv || '',
                }));
                const lbl = document.createElement('div');
                lbl.style.cssText = 'width:118px;margin-top:4px;text-align:center;color:#fff6d6;pointer-events:none;'
                    + "font:700 17px/1.15 'HVBV-UTM',sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;"
                    + 'text-shadow:-1px 0 #1f0e04,1px 0 #1f0e04,0 -1px #1f0e04,0 1px #1f0e04;';
                lbl.textContent = it.name || '';
                card.append(slot, lbl);
                card.onclick = (ev) => {
                    ev.stopPropagation();
                    openItemDetailModal({ ...it, icon: normIcon || it.icon });
                };
                list.appendChild(card);
            });
        }
    });
}

// =====================================================================
// 6. UITipsSelect — Popup Hộp Quà Tự Chọn chuẩn bản gốc (UITipsSelect.lua)
// =====================================================================
export async function openTipsSelectModal(o = {}) {
    const choices = Array.isArray(o.choices) ? o.choices : [];
    if (!choices.length) return null;
    const maxQty = Math.max(1, Math.min(999, Number(o.maxQty || 1)));
    const allowQty = o.allowQty !== false && maxQty > 1;
    const unitPrice = Number(o.unitPrice || 0);
    const currencyLabel = o.currencyLabel || 'KC';
    const balance = o.balance != null ? Number(o.balance) : null;

    const ui = await openHvbvScreen('UITipsSelect', { touchClose: true, zIndex: Number(o.zIndex || 1420) });
    ui.hide('Panel_item');
    ui.hide('Panel_line');

    return new Promise((resolve) => {
        let settled = false;
        let selectedIdx = 0;
        let qty = 1;

        const finish = (val = null) => {
            if (settled) return;
            settled = true;
            ui.close();
            resolve(val);
        };

        ui.show('Panel_more', allowQty);
        ui.show('Panel_one', !allowQty);

        const listHost = ui.el(allowQty ? 'ListView_goods' : 'ListView_reward_goods');
        const desEl = ui.el(allowQty ? 'Text_des' : 'Text_reward_des');
        const numTextEl = ui.el('Text_number');
        const numField = ui.el('TextField_number');
        if (numField) numField.style.display = 'none';

        // Gán nút tiêu đề / mô tả chuẩn không cắt chữ
        if (desEl) {
            desEl.style.left = '60px';
            desEl.style.width = '600px';
            desEl.style.transform = 'none';
            desEl.style.justifyContent = 'center';
            desEl.style.textAlign = 'center';
            desEl.style.fontSize = '18px';
        }

        const sureBtn = ui.el('Button_Sure');
        const sureTxt = ui.el('Text_sure');

        const syncSummary = () => {
            const cur = choices[selectedIdx] || choices[0];
            if (numTextEl) numTextEl.textContent = String(qty);
            if (desEl && cur) {
                const ownPart = cur.owned != null ? ` · Đang có: ${fmt(cur.owned)}` : '';
                const pricePart = unitPrice > 0 ? ` · Giá: ${fmt(unitPrice * qty)} ${currencyLabel}` : '';
                desEl.textContent = `${cur.name}${pricePart}${ownPart}`;
                desEl.style.color = (balance != null && unitPrice * qty > balance) ? '#dc2626' : '#4a2508';
            }
            if (sureTxt) {
                sureTxt.textContent = o.confirmLabel
                    ? (allowQty && qty > 1 ? `${o.confirmLabel} ×${qty}` : o.confirmLabel)
                    : (unitPrice > 0 ? `Mua ×${qty}` : `Nhận ×${qty}`);
            }
            if (sureBtn && balance != null && unitPrice > 0) {
                ui.enable(sureBtn, unitPrice * qty <= balance);
            }
        };

        const renderGrid = () => {
            if (!listHost) return;
            listHost.innerHTML = '';
            listHost.style.display = 'grid';
            listHost.style.gridTemplateColumns = 'repeat(4, minmax(0, 1fr))';
            listHost.style.gap = '10px 8px';
            listHost.style.padding = '8px 6px';
            listHost.style.alignContent = 'start';
            listHost.style.overflowY = 'auto';

            choices.forEach((c, idx) => {
                const cell = ui.clone('Panel_item');
                if (!cell) return;
                const wrap = cell.root;
                wrap.style.position = 'relative';
                wrap.style.left = '0px';
                wrap.style.bottom = 'auto';
                wrap.style.top = 'auto';
                wrap.style.width = '126px';
                wrap.style.height = '144px';
                wrap.style.pointerEvents = 'auto';
                wrap.style.cursor = 'pointer';
                wrap.style.borderRadius = '10px';
                const isSel = idx === selectedIdx;
                wrap.style.background = isSel ? 'rgba(251,191,36,.24)' : 'transparent';
                wrap.style.boxShadow = isSel ? 'inset 0 0 0 2px #d97706' : 'none';

                const icHost = cell.el('Panel_item_show');
                if (icHost) {
                    icHost.style.left = '8px';
                    icHost.style.bottom = '32px';
                    mountItem(icHost, itemCell({
                        icon: c.iconUrl || '',
                        quality: Math.max(1, Math.min(6, Number(c.quality || 4))),
                        count: c.packCount > 1 ? c.packCount : (c.badgeCount ?? ''),
                        size: 108,
                    }));
                }

                // Dấu tích xanh chuẩn hệ thống common_99.png khi đang chọn
                if (isSel) {
                    const chk = document.createElement('div');
                    chk.className = 'hvu';
                    chk.style.cssText = `right:4px;top:4px;width:36px;height:36px;background:url('${uiTex('common_99.png')}') center/contain no-repeat;z-index:12;pointer-events:none`;
                    wrap.appendChild(chk);
                }

                const nm = cell.el('Text_item_name');
                if (nm) {
                    cell.text(nm, c.name || '');
                    nm.style.left = '0px';
                    nm.style.width = '126px';
                    nm.style.transform = 'none';
                    nm.style.justifyContent = 'center';
                    nm.style.textAlign = 'center';
                    nm.style.fontSize = '13px';
                    nm.style.lineHeight = '1.15';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.color = '#4a2508';
                    nm.style.textShadow = 'none';
                }

                wrap.title = c.desc || c.name || '';
                wrap.onclick = (ev) => {
                    ev.stopPropagation();
                    selectedIdx = idx;
                    renderGrid();
                    syncSummary();
                };
                listHost.appendChild(wrap);
            });
        };

        if (allowQty) {
            const capQty = () => {
                if (balance != null && unitPrice > 0) {
                    return Math.max(1, Math.min(maxQty, Math.floor(balance / unitPrice)));
                }
                return maxQty;
            };
            ui.click('Button_reduce', () => {
                qty = Math.max(1, qty - 1);
                syncSummary();
            });
            ui.click('Button_add', () => {
                qty = Math.min(capQty(), qty + 1);
                syncSummary();
            });
            ui.click('Button_max', () => {
                qty = capQty();
                syncSummary();
            });
            // Cho phép nhập trực tiếp số lượng khi bấm vào ô Image_number
            const imgNum = ui.el('Image_number');
            if (imgNum) {
                imgNum.style.pointerEvents = 'auto';
                imgNum.style.cursor = 'pointer';
                imgNum.onclick = (ev) => {
                    ev.stopPropagation();
                    const curCap = capQty();
                    const nextVal = Math.min(curCap, qty + 10);
                    qty = nextVal === qty ? 1 : nextVal;
                    syncSummary();
                };
            }
        }

        ui.click('Button_Sure', async () => {
            const cur = choices[selectedIdx];
            if (!cur) {
                showToast('Vui lòng chọn 1 vật phẩm.', true);
                return;
            }
            if (balance != null && unitPrice * qty > balance) {
                showToast(`Không đủ ${currencyLabel} (cần ${fmt(unitPrice * qty)} ${currencyLabel}).`, true);
                return;
            }
            const result = { choice: cur, index: selectedIdx, quantity: qty };
            if (typeof o.onConfirm === 'function') {
                const ok = await o.onConfirm(result);
                if (ok === false) return;
            }
            finish(result);
        });

        ui.click('Panel_touch', () => finish(null));
        ui.click('Image_11', () => finish(null));

        renderGrid();
        syncSummary();
    });
}
