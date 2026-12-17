// Classic — Bộ popup chuẩn CSB gốc của Học Viện Bá Vương:
// - openComicConfirmModal → UISureAgain.json (hộp xác nhận chuẩn toàn game)
// - openClassicInputModal → UISpaceRename.json (hộp nhập liệu chuẩn)
// - openRuleModal         → UIRule.json (popup quy tắc / lịch sử / mô tả cuộn)
// - openShopBuyModal      → UIShopBuy.json (popup mua cửa hàng có chọn số lượng)
// - openRewardModal       → UIReward.json / UILuckyReward.json (popup nhận thưởng gốc)

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { escapeHtml } from './state.js';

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
    const ui = await openHvbvScreen('UISureAgain', { touchClose: false });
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
                    ${o.desc ? `<div style="font-size:21px;line-height:1.38;color:#2b2b34;white-space:pre-line;word-break:break-word">${escapeHtml(o.desc)}</div>` : ''}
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
export async function openRuleModal({ title = '', sections = [] } = {}) {
    const ui = await openHvbvScreen('UIRule');
    const titleTpl = ui.el('Panel_title');
    const explainTpl = ui.el('Panel_explain');
    if (titleTpl) titleTpl.classList.add('hvu-hide');
    if (explainTpl) explainTpl.classList.add('hvu-hide');

    const list = ui.el('ListView_explain');
    if (list) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 4px 16px';

        const listSections = sections.length
            ? sections
            : [{ heading: title || 'Thông tin', lines: ['Chưa có dữ liệu.'] }];

        listSections.forEach((sec) => {
            if (sec.heading && titleTpl) {
                const head = titleTpl.cloneNode(true);
                head.classList.remove('hvu-hide');
                head.style.position = 'relative';
                head.style.left = '0px';
                head.style.bottom = '0px';
                head.style.width = '474px';
                head.style.height = '48px';
                const t = head.querySelector('[data-n="Text_title"]');
                if (t) {
                    t.textContent = sec.heading;
                    t.style.left = '16px';
                    t.style.bottom = '0px';
                    t.style.width = '442px';
                    t.style.height = '48px';
                    t.style.justifyContent = 'center';
                    t.style.alignItems = 'center';
                    t.style.color = '#3a2c44';
                    t.style.fontSize = '23px';
                    t.style.textShadow = 'none';
                }
                list.appendChild(head);
            }
            (sec.lines || []).forEach((line) => {
                if (!line) return;
                const row = document.createElement('div');
                row.className = 'hvu';
                row.style.cssText = 'position:relative;width:474px;padding:6px 12px;color:#333e5f;'
                    + "font:700 20px/1.42 'HVBV-UTM',system-ui,sans-serif;white-space:pre-wrap;word-break:break-word;text-shadow:none;";
                row.textContent = String(line);
                list.appendChild(row);
            });
        });
    }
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

        const unitPrice = Math.max(0, Number(o.unitPrice || 0));
        const balance = o.balance == null ? null : Math.max(0, Number(o.balance || 0));
        const maxLimit = Math.max(1, Number(o.maxQty || 1));
        const affordableMax = (balance != null && unitPrice > 0)
            ? Math.max(1, Math.min(maxLimit, Math.floor(balance / unitPrice)))
            : maxLimit;
        let qty = Math.max(1, Math.min(maxLimit, Number(o.initialQty || 1)));

        const cell = itemCell(o.itemCellOpts || { quality: 3 });
        mountItem(ui.el('Panel_item'), cell);

        const nm = ui.el('Text_item_name');
        if (nm) {
            nm.textContent = o.name || 'Vật phẩm';
            widenText(nm, 360, 'left');
            nm.style.fontSize = '25px';
            nm.style.color = '#4a2508';
            nm.style.textShadow = 'none';
        }
        const coinImg = ui.el('Image_coin');
        if (coinImg && o.currencyIcon) {
            coinImg.style.backgroundImage = `url('${o.currencyIcon}')`;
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
            pur.textContent = o.stockText || (balance != null ? `Có: ${fmt(balance)}` : '');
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
        if (buyNum) {
            buyNum.style.left = '296px';
            widenText(buyNum, 200, 'left');
            buyNum.style.color = '#2b8a1e';
            buyNum.style.textShadow = 'none';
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

        fitBtnText(ui.el('Button_Sure'), 'Text_sure', o.confirmLabel || 'Mua');
        fitBtnText(ui.el('Button_Close'), 'Text_close', o.cancelLabel || 'Hủy');

        const minusBtn = ui.el('Button_minus');
        const addBtn = ui.el('Button_add');
        const maxBtn = ui.el('Button_max');
        const thumb = ui.el('Button_slippage');

        const sync = () => {
            if (buyNum) buyNum.textContent = maxLimit > 1 ? `${qty}/${maxLimit}` : String(qty);
            const total = qty * unitPrice;
            const lack = balance != null && total > balance;
            if (totNum) {
                const curSuffix = o.currencyName ? ` ${o.currencyName}` : '';
                totNum.textContent = `${fmt(total)}${curSuffix}`;
                totNum.style.color = lack ? '#c62828' : '#1b7a1e';
            }
            const pct = maxLimit <= 1 ? 100 : Math.round(((qty - 1) / (maxLimit - 1)) * 100);
            ui.bar('LoadingBar_slippage', pct);
            if (thumb) thumb.style.left = `${Math.round(192 + (pct / 100) * 212)}px`;
            if (minusBtn) minusBtn.classList.toggle('hvu-disabled', qty <= 1);
            if (addBtn) addBtn.classList.toggle('hvu-disabled', qty >= maxLimit);
            if (maxBtn) maxBtn.classList.toggle('hvu-disabled', maxLimit <= 1);
        };

        ui.click(minusBtn, () => { if (qty > 1) { qty--; sync(); } });
        ui.click(addBtn, () => { if (qty < maxLimit) { qty++; sync(); } });
        ui.click(maxBtn, () => { if (maxLimit > 1) { qty = affordableMax; sync(); } });
        ui.click('Panel_slippage', (ev) => {
            if (maxLimit <= 1) return;
            const rect = ev.currentTarget.getBoundingClientRect();
            const ratio = Math.max(0, Math.min(1, (ev.clientX - rect.left) / Math.max(1, rect.width)));
            qty = Math.max(1, Math.min(maxLimit, 1 + Math.round(ratio * (maxLimit - 1))));
            sync();
        });

        ui.click('Button_Sure', () => done(qty));
        ui.click('Button_Close', () => done(null));
        ui.click('Panel_touch', () => done(null));
        ui.click('Image_28', () => done(null));
        sync();
    });
}

// =====================================================================
// 5. UIReward / UILuckyReward — Popup Nhận thưởng gốc (lưới vật phẩm)
// =====================================================================
export async function openRewardModal(o = {}) {
    const isLucky = Boolean(o.againLabel && typeof o.onAgain === 'function');
    const ui = await openHvbvScreen(isLucky ? 'UILuckyReward' : 'UIReward', { touchClose: !isLucky });
    return new Promise((resolve) => {
        let settled = false;
        const done = (v = true) => {
            if (settled) return;
            settled = true;
            ui.close();
            resolve(v);
        };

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
                card.className = 'hvu';
                card.style.cssText = 'position:relative;width:120px;height:146px;display:flex;flex-direction:column;align-items:center;';
                const slot = document.createElement('div');
                slot.style.cssText = 'position:relative;width:110px;height:110px;';
                mountItem(slot, itemCell({
                    icon: it.icon || '',
                    iconHtml: it.iconHtml || '',
                    quality: it.quality ?? 4,
                    count: it.count != null ? String(it.count) : '',
                    stars: it.stars || 0,
                    lv: it.lv || '',
                }));
                const lbl = document.createElement('div');
                lbl.style.cssText = 'width:118px;margin-top:4px;text-align:center;color:#fff6d6;'
                    + "font:700 17px/1.15 'HVBV-UTM',sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;"
                    + 'text-shadow:-1px 0 #1f0e04,1px 0 #1f0e04,0 -1px #1f0e04,0 1px #1f0e04;';
                lbl.textContent = it.name || '';
                card.append(slot, lbl);
                list.appendChild(card);
            });
        }
    });
}
