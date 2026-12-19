// Classic — C7 Tầm Bảo gốc (UILucky CSB gốc, TAB_Turntable + TAB_Turnbox + TAB_Drop -> /api/original/lucky/**).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playUiSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { openRewardModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openShopCentre } from './misc.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_HEAD = '/classic-game/res/icon/HeroHead/herohead_';

let activeUi = null;
let data = null;
let modeType = 1; // 1 = Thường (TAB_Turnbox[1]), 2 = Cao Cấp (TAB_Turnbox[2])
let busy = false;
let lastHits = [];
let timer = null;

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
};

function luckyItemIcon(item) {
    const icon = Number(item?.icon || item?.itemId || 8001);
    const itemType = Number(item?.itemType || 0);
    if ((itemType === 5001 || itemType === 6001) && icon >= 100000) {
        return `${ICON_HEAD}${icon}.png`;
    }
    return `${ICON_ITEM}${icon}.png`;
}

function currentMode() {
    if (!data) return null;
    return modeType === 2 ? data.premium : data.normal;
}

function renderLucky() {
    if (!activeUi || !data) return;
    const ui = activeUi;
    const m = currentMode();
    if (!m) return;

    const isPrem = modeType === 2;
    const slots = m.slots || [];
    const tickets = Number(m.ticketsOwned || 0);
    const gems = Number(data.gems || 0);
    const singleNeed = Number(m.singleTicketCost || 1);
    const multiNeed = Number(m.multiTicketCost || (isPrem ? 10 : 12));
    const singleTimes = Number(m.singleTimes || 1);
    const multiTimes = Number(m.multiTimes || (isPrem ? 10 : 15));
    const gemPer = Number(m.fallbackGemPerTicket || (isPrem ? 200 : 30));

    const miss1 = Math.max(0, singleNeed - tickets);
    const missMulti = Math.max(0, multiNeed - tickets);
    const can1 = tickets >= singleNeed || gems >= miss1 * gemPer;
    const canMulti = tickets >= multiNeed || gems >= missMulti * gemPer;

    // 2 tab Thường / Cao Cấp + chấm đỏ I8 khi có rương mốc nhận được (UILucky.lua:89-90)
    const ordBtn = ui.el('Button_ordinary');
    const hiBtn = ui.el('Button_high');
    if (ordBtn) ordBtn.style.filter = !isPrem ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';
    if (hiBtn) hiBtn.style.filter = isPrem ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';
    const setTabDot = (btn, show) => {
        if (!btn) return;
        let dot = btn.querySelector('.cl-lucky-dot');
        if (show) {
            if (!dot) {
                dot = document.createElement('span');
                dot.className = 'cl-lucky-dot';
                dot.style.cssText = 'position:absolute;top:4px;right:6px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px #ef4444;pointer-events:none;z-index:8';
                btn.appendChild(dot);
            }
        } else if (dot) {
            dot.remove();
        }
    };
    setTabDot(ordBtn, (data.normal?.milestones || []).some(ms => ms.claimable));
    setTabDot(hiBtn, (data.premium?.milestones || []).some(ms => ms.claimable));

    // Thanh điểm may mắn & 5 mốc rương gốc (100/300/500/700/1000)
    ui.text('Text_totalpoints', `${m.luck}/${m.luckMax}`);
    ui.bar('LoadingBar_Activity', Math.min(100, (Number(m.luck || 0) / Math.max(1, Number(m.luckMax || 1000))) * 100));

    const pray = ui.el('Panel_pray');
    if (pray) {
        pray.querySelectorAll('.cl-lucky-ms').forEach(x => x.remove());
        const milestones = m.milestones || [];
        const maxL = Math.max(1, Number(m.luckMax || 1000));
        milestones.forEach((ms) => {
            const leftPx = Math.round((Number(ms.pointsRequired || 0) / maxL) * 480) + 12;
            const b = document.createElement('div');
            b.className = 'hvu hvu-btn cl-lucky-ms';
            b.style.cssText = `left:${leftPx}px;bottom:2px;width:62px;height:62px;`
                + `background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;`
                + `${ms.claimed ? 'filter:grayscale(1) brightness(.6)' : ms.claimable ? 'filter:drop-shadow(0 0 10px #ffe36b)' : ''}`;
            const previewTxt = (ms.previewRewards || []).slice(0, 3).map(r => `${r.name} ×${fmtCompact(r.count)}`).join(', ');
            b.title = `Mốc ${ms.pointsRequired} điểm${previewTxt ? ` (${previewTxt})` : ''}${ms.claimed ? ' — Đã nhận' : ms.claimable ? ' — Chạm để nhận!' : ''}`;
            const num = document.createElement('div');
            num.className = 'hvu hvu-text';
            num.style.cssText = 'left:0;bottom:-22px;width:62px;height:22px;justify-content:center;font-size:17px;color:#ffe9a6;text-shadow:0 1px 3px #000';
            num.textContent = ms.claimed ? '✓' : String(ms.pointsRequired);
            b.appendChild(num);
            b.onclick = (ev) => {
                ev.stopPropagation();
                if (!ms.claimable) { showToast(b.title); return; }
                claimMilestone(ms.index);
            };
            pray.appendChild(b);
        });
    }

    // 8 ô vật phẩm gốc quanh vòng quay (Panel_item) — dùng icon thật từ TAB_Item / HeroHead
    const wheelSlots = ui.all('Panel_item');
    wheelSlots.slice(0, 8).forEach((holder, i) => {
        const s = slots[i];
        holder.innerHTML = '';
        if (!s) return;
        const cell = itemCell({
            icon: luckyItemIcon(s),
            quality: Math.max(2, Math.min(6, Number(s.quality || (s.rare ? 5 : 3)))),
            count: s.count > 1 ? s.count : undefined,
        });
        if (lastHits.includes(i)) {
            cell.style.outline = '4px solid #ffe36b';
            cell.style.boxShadow = '0 0 22px #ffcf5d';
        }
        cell.title = `${s.name} ×${fmt(s.count)}`;
        mountItem(holder, cell);

        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;left:-10px;bottom:-22px;width:136px;min-height:20px;max-height:30px;line-height:1.15;text-align:center;font-size:11.5px;color:#fff;'
            + 'background:rgba(14,10,24,.88);border-radius:6px;white-space:normal;overflow:hidden;text-overflow:ellipsis;padding:2px 4px;box-sizing:border-box';
        lbl.textContent = s.name || '';
        holder.appendChild(lbl);
    });

    // Thanh tài nguyên gọn bên dưới mốc rương (không đè số 100..1000 hay số vé bên trái)
    let resBar = ui.root.querySelector('.cl-lucky-res');
    if (!resBar) {
        resBar = document.createElement('div');
        resBar.className = 'hvu hvu-text cl-lucky-res';
        resBar.style.cssText = 'left:124px;bottom:922px;width:548px;height:32px;justify-content:center;border-radius:14px;'
            + 'background:rgba(14,10,28,.88);border:1px solid #d4af5a;font-size:15px;color:#ffe9a6;z-index:10';
        ui.root.appendChild(resBar);
    }
    resBar.textContent = `Vé thường: ${fmtCompact(data.normal?.ticketsOwned)} • Vé cao cấp: ${fmtCompact(data.premium?.ticketsOwned)} • Điểm TB: ${fmtCompact(data.luckyShopPoints)} • KC: ${fmtCompact(gems)}`;

    // Hiển thị icon & số vé chuẩn theo vòng (Thường: item_1004, Cao Cấp: item_1005)
    ui.text('Text_have_num', fmtCompact(tickets));
    const ticketUrl = `${ICON_ITEM}${m.ticketItemId || (isPrem ? 1005 : 1004)}.png`;
    const gemUrl = `${ICON_ITEM}8002.png`;
    const haveIcon = ui.el('Image_have_icon');
    if (haveIcon) ui.img(haveIcon, ticketUrl);
    const btnOneIcon = ui.el('Button_one')?.querySelector('[data-n="Image_item_icon"]');
    if (btnOneIcon) ui.img(btnOneIcon, miss1 === 0 ? ticketUrl : gemUrl);
    const btnTenIcon = ui.el('Button_ten')?.querySelector('[data-n="Image_item_icon"]');
    if (btnTenIcon) ui.img(btnTenIcon, missMulti === 0 ? ticketUrl : gemUrl);

    // Nút quay ×1 & ×15 (Thường: 12 vé) / ×10 (Cao Cấp: 10 vé) chuẩn TAB_Turnbox
    ui.text('Text_one', `Tầm Bảo ×${singleTimes}`);
    const oneNum = ui.text('Text_one_num', miss1 === 0 ? `${singleNeed} Vé` : `${fmtCompact(miss1 * gemPer)} KC`);
    if (oneNum) { oneNum.style.left = '0px'; oneNum.style.width = '100%'; oneNum.style.justifyContent = 'center'; }

    ui.text('Text_ten', `Tầm Bảo ×${multiTimes}`);
    const tenNum = ui.text('Text_ten_num', missMulti === 0 ? `${multiNeed} Vé` : `${fmtCompact(missMulti * gemPer)} KC`);
    if (tenNum) { tenNum.style.left = '0px'; tenNum.style.width = '100%'; tenNum.style.justifyContent = 'center'; }

    ui.enable('Button_one', !busy && can1);
    ui.enable('Button_ten', !busy && canMulti);

    ui.show('Text_beFresh', m.freeRefreshAvailable);
    ui.text('Text_beFresh', 'Làm mới miễn phí');
    ui.show('Text_fresh', !m.freeRefreshAvailable);
    ui.text('Text_fresh', 'Làm mới');
    ui.text('Text_cost', m.freeRefreshAvailable ? '' : `${fmt(m.paidRefreshGems)}`);
    ui.show('Image_cost', !m.freeRefreshAvailable);
    ui.show('Panel_free_times', !m.freeRefreshAvailable);
    ui.text('Text_next', 'Miễn phí sau:');
    ui.text('Text_next_time', hms(m.secondsToFreeRefresh || 0));
}

async function load() {
    try {
        data = await GameApi.getOriginalLucky();
        renderLucky();
    } catch (e) {
        showToast(e.message || 'Không tải được Tầm Bảo', true);
    }
}

async function spin(multi) {
    if (busy) return;
    busy = true;
    renderLucky();
    playUiSfx('ui_tiger_roulette');
    try {
        await withActionLock(async () => {
            const r = await GameApi.spinOriginalLucky(modeType, multi);
            data = r.overview;
            lastHits = r.hitSlotIndexes || [];
            await refreshState();
            const slots = currentMode()?.slots || [];
            const hasRare = lastHits.some(i => slots[i]?.rare);
            playUiSfx(hasRare ? 'ui_tiger_jackpot' : 'ui_tiger_extract');
            const rewardItems = (r.rewards || []).map((it) => ({
                icon: luckyItemIcon(it),
                quality: Math.max(2, Math.min(6, Number(it.quality || 4))),
                count: it.count,
                name: it.name || `#${it.itemId}`,
            }));
            if (rewardItems.length) {
                const againTimes = multi ? (currentMode()?.multiTimes || 10) : 1;
                openRewardModal({
                    title: 'NHẬN THƯỞNG TẦM BẢO',
                    items: rewardItems,
                    againLabel: `Thêm ${againTimes} lần`,
                    onAgain: () => spin(multi),
                });
            } else {
                showToast(r.message || 'Tầm Bảo thành công!');
            }
        });
    } catch (e) {
        showToast(e.message || 'Tầm Bảo thất bại', true);
    } finally {
        busy = false;
        renderLucky();
    }
}

async function claimMilestone(index) {
    if (busy) return;
    busy = true;
    renderLucky();
    try {
        await withActionLock(async () => {
            const r = await GameApi.claimOriginalLuckyMilestone(modeType, index);
            data = r.overview;
            await refreshState();
            const rewardItems = (r.rewards || []).map((it) => ({
                icon: luckyItemIcon(it),
                quality: Math.max(2, Math.min(6, Number(it.quality || 4))),
                count: it.count,
                name: it.name || `#${it.itemId}`,
            }));
            if (rewardItems.length) {
                openRewardModal({
                    title: 'RƯƠNG MỐC MAY MẮN',
                    items: rewardItems,
                });
            } else {
                showToast(r.message || 'Đã nhận rương May Mắn!');
            }
        });
    } catch (e) {
        showToast(e.message || 'Không mở được rương mốc.', true);
    } finally {
        busy = false;
        renderLucky();
    }
}

async function refreshWheel() {
    if (busy) return;
    busy = true;
    renderLucky();
    try {
        await withActionLock(async () => {
            data = await GameApi.refreshOriginalLucky(modeType);
            lastHits = [];
            await refreshState();
            showToast('Đã làm mới bàn quay Tầm Bảo!');
        });
    } catch (e) {
        showToast(e.message || 'Làm mới thất bại', true);
    } finally {
        busy = false;
        renderLucky();
    }
}

function parseProbabilityLines(raw) {
    if (!raw) return ['Đang cập nhật tỉ lệ rơi.'];
    const parts = String(raw).split('|').filter(Boolean);
    const lines = [];
    for (let i = 0; i < parts.length; i += 2) {
        const name = parts[i];
        const pct = parts[i + 1] || '';
        lines.push(`• ${name}: ${pct}`);
    }
    return lines.length ? lines : ['Đang cập nhật tỉ lệ rơi.'];
}

export async function openTreasure() {
    closeTreasure();
    const ui = await openHvbvScreen('UILucky', { touchClose: false });
    activeUi = ui;
    lastHits = [];

    ['Panel_probability', 'Panel_effect_box', 'Image_get_tips', 'Text_records', 'ListView_get_tips', 'Panel_item_show',
        'Text_beFresh', 'Text_fresh', 'Image_cost', 'Panel_free_times']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    const shopBtn = ui.el('Button_shop');
    if (shopBtn) {
        shopBtn.classList.remove('hvu-hide');
        ui.click(shopBtn, () => openShopCentre('lucky', { onClose: () => load() }));
    }
    ui.text('Text_ordinary', 'Vòng Thường');
    ui.text('Text_advanced', 'Vòng Cao Cấp');
    ui.text('Text_look_more', 'Lịch sử');
    const oneT = ui.el('Text_one'); if (oneT) { oneT.style.bottom = '42px'; oneT.style.left = '0px'; oneT.style.width = '100%'; oneT.style.justifyContent = 'center'; }
    const oneN = ui.el('Text_one_num'); if (oneN) { oneN.style.bottom = '12px'; oneN.style.left = '0px'; oneN.style.width = '100%'; oneN.style.justifyContent = 'center'; }
    const tenT = ui.el('Text_ten'); if (tenT) { tenT.style.bottom = '42px'; tenT.style.left = '0px'; tenT.style.width = '100%'; tenT.style.justifyContent = 'center'; }
    const tenN = ui.el('Text_ten_num'); if (tenN) { tenN.style.bottom = '12px'; tenN.style.left = '0px'; tenN.style.width = '100%'; tenN.style.justifyContent = 'center'; }

    ui.click('Button_ordinary', () => { modeType = 1; lastHits = []; renderLucky(); });
    ui.click('Button_high', () => { modeType = 2; lastHits = []; renderLucky(); });
    ui.click('Button_one', () => spin(false));
    ui.click('Button_ten', () => spin(true));
    ui.click('Button_refresh', () => refreshWheel());
    ui.click('Button_look_more', () => {
        const hist = (data?.history || []).slice(0, 15);
        openRuleModal({
            title: 'Lịch sử Tầm Bảo',
            sections: [{
                heading: 'Các lượt quay gần đây',
                lines: hist.length
                    ? hist.map((x, idx) => `${idx + 1}. [${x.type === 2 ? 'Cao Cấp' : 'Thường'}] ${x.name} ×${fmt(x.count)}${x.rare ? ' ★' : ''}`)
                    : ['Chưa có lượt Tầm Bảo nào.'],
            }],
        });
    });
    ui.click('Button_tips', () => {
        const m = currentMode();
        openRuleModal({
            title: `Quy tắc & Tỉ lệ (${modeType === 2 ? 'Vòng Cao Cấp' : 'Vòng Thường'})`,
            sections: [
                {
                    heading: 'Cơ chế Tầm Bảo (TAB_Rule 9 & 12)',
                    lines: [
                        '• Vòng Thường: 1 Vé = 1 lần, 12 Vé = 15 lần (tặng thêm 3 lần!).',
                        '• Vòng Cao Cấp: 1 Vé = 1 lần, 10 Vé = 10 lần; phần thưởng phẩm chất cao hơn.',
                        '• Mỗi lượt quay nhận 10 điểm May Mắn + 10 Điểm Tầm Bảo (8017) dùng để đổi tướng tại Tiệm Tầm Bảo.',
                        '• Đạt mốc 100/300/500/700/1000 điểm mở rương thưởng; hoàn thành đủ 5 rương tự mở vòng thưởng mới.',
                        '• Làm mới bàn quay miễn phí mỗi 3 giờ, dùng 50 Kim Cương làm mới ngay, và tự động reset vòng quay lúc 0h mỗi ngày.',
                    ],
                },
                {
                    heading: 'Tỉ lệ rơi vật phẩm',
                    lines: parseProbabilityLines(m?.probabilityText),
                },
            ],
        });
    });
    ui.click('Button_close', () => closeTreasure());

    await load();
    timer = setInterval(() => {
        if (!activeUi || !data) return;
        let changed = false;
        for (const key of ['normal', 'premium']) {
            const m = data[key];
            if (m && !m.freeRefreshAvailable && m.secondsToFreeRefresh > 0) {
                m.secondsToFreeRefresh = Math.max(0, m.secondsToFreeRefresh - 1);
                if (m.secondsToFreeRefresh === 0) m.freeRefreshAvailable = true;
                changed = true;
            }
        }
        if (changed) renderLucky();
    }, 1000);
    return ui;
}

export function closeTreasure() {
    if (timer) { clearInterval(timer); timer = null; }
    if (activeUi) { activeUi.close(); activeUi = null; }
}
