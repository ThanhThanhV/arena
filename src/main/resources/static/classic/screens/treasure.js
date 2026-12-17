// Classic — Tầm Bảo (UILucky CSB gốc): vòng quay 8 ô thường / cao cấp, điểm may mắn & rương mốc từ TreasureHuntService.
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { emojiIconKey, packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

let activeUi = null;
let data = null;
let mode = 'normal';
let busy = false;
let lastHits = [];
let timer = null;

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
};

function renderLucky() {
    if (!activeUi || !data) return;
    const ui = activeUi;
    const isPrem = mode === 'premium';
    const slots = isPrem ? (data.premiumWheel || []) : (data.normalWheel || []);
    const tickets = isPrem ? data.premiumTickets : data.normalTickets;
    const currency = isPrem ? data.gems : data.gold;
    const unit = isPrem ? data.premiumGemCost : data.normalGoldCost;
    const cost1 = Math.max(0, 1 - tickets) * unit;
    const cost10 = Math.max(0, 10 - tickets) * unit;
    const can1 = tickets >= 1 || currency >= cost1;
    const can10 = tickets >= 10 || currency >= cost10;

    // 2 tab Thường / Cao Cấp
    const ordBtn = ui.el('Button_ordinary');
    const hiBtn = ui.el('Button_high');
    if (ordBtn) ordBtn.style.filter = !isPrem ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';
    if (hiBtn) hiBtn.style.filter = isPrem ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';

    // Thanh điểm may mắn & mốc rương
    ui.text('Text_totalpoints', `${data.luck}/${data.luckMax}`);
    ui.bar('LoadingBar_Activity', Math.min(100, (Number(data.luck || 0) / Math.max(1, Number(data.luckMax || 100))) * 100));

    const pray = ui.el('Panel_pray');
    if (pray) {
        pray.querySelectorAll('.cl-lucky-ms').forEach(x => x.remove());
        const milestones = data.milestones || [];
        const maxL = Math.max(1, Number(data.luckMax || 100));
        milestones.forEach((m) => {
            const leftPx = Math.round((Number(m.luckRequired || 0) / maxL) * 480) + 12;
            const b = document.createElement('div');
            b.className = 'hvu hvu-btn cl-lucky-ms';
            b.style.cssText = `left:${leftPx}px;bottom:2px;width:62px;height:62px;`
                + `background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;`
                + `${m.claimed ? 'filter:grayscale(1) brightness(.6)' : m.claimable ? 'filter:drop-shadow(0 0 10px #ffe36b)' : ''}`;
            b.title = `Mốc ${m.luckRequired} điểm May Mắn${m.claimed ? ' (đã nhận)' : m.claimable ? ' — chạm để nhận!' : ''}`;
            const num = document.createElement('div');
            num.className = 'hvu hvu-text';
            num.style.cssText = 'left:0;bottom:-22px;width:62px;height:22px;justify-content:center;font-size:17px;color:#ffe9a6;text-shadow:0 1px 3px #000';
            num.textContent = String(m.luckRequired);
            b.appendChild(num);
            b.onclick = (ev) => {
                ev.stopPropagation();
                if (!m.claimable) { showToast(b.title); return; }
                mutate(() => GameApi.claimTreasureMilestone(m.index), 'Đã nhận rương May Mắn!');
            };
            pray.appendChild(b);
        });
    }

    // 8 ô vật phẩm quanh vòng quay gốc (Panel_item)
    const wheelSlots = ui.all('Panel_item');
    wheelSlots.slice(0, 8).forEach((holder, i) => {
        const s = slots[i];
        holder.innerHTML = '';
        if (!s) return;
        const key = emojiIconKey(s.icon);
        const iconHtml = (key && packIcon(key, 96))
            || `<div style="display:flex;align-items:center;justify-content:center;width:100%;height:100%;font-size:48px">${escapeHtml(s.icon || '🎁')}</div>`;
        const cell = itemCell({ iconHtml, quality: i === 0 || i === 4 ? 5 : 4 });
        if (lastHits.includes(i)) {
            cell.style.outline = '4px solid #ffe36b';
            cell.style.boxShadow = '0 0 22px #ffcf5d';
        }
        cell.title = s.label || '';
        mountItem(holder, cell);

        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'left:-6px;bottom:-16px;width:128px;height:22px;justify-content:center;font-size:14px;color:#fff;'
            + 'background:rgba(14,10,24,.78);border-radius:6px;overflow:hidden;text-overflow:ellipsis';
        lbl.textContent = s.label || '';
        holder.appendChild(lbl);
    });

    // Thanh tài nguyên nhanh giữa vòng quay
    let resBar = ui.root.querySelector('.cl-lucky-res');
    if (!resBar) {
        resBar = document.createElement('div');
        resBar.className = 'hvu hvu-text cl-lucky-res';
        resBar.style.cssText = 'left:120px;bottom:922px;width:480px;height:34px;justify-content:center;border-radius:14px;'
            + 'background:rgba(14,10,28,.8);border:1px solid #d4af5a;font-size:18px;color:#ffe9a6';
        ui.root.appendChild(resBar);
    }
    resBar.textContent = `Vé thường: ${fmt(data.normalTickets)} • Vé cao cấp: ${fmt(data.premiumTickets)} • KC: ${fmtCompact(data.gems)}`;

    // Nút quay ×1, ×10, Làm mới
    ui.text('Text_one', 'Tầm Bảo ×1');
    ui.text('Text_one_num', tickets >= 1 ? '1 Vé' : `${fmtCompact(cost1)} ${isPrem ? 'KC' : 'Vàng'}`);
    ui.text('Text_ten', 'Tầm Bảo ×10');
    ui.text('Text_ten_num', tickets >= 10 ? '10 Vé' : `${fmtCompact(cost10)} ${isPrem ? 'KC' : 'Vàng'}`);
    ui.enable('Button_one', !busy && can1);
    ui.enable('Button_ten', !busy && can10);

    ui.text('Text_beFresh', data.freeRefreshAvailable ? 'Làm mới miễn phí' : 'Làm mới');
    ui.text('Text_cost', data.freeRefreshAvailable ? '' : `${fmt(data.paidRefreshGems)}`);
    ui.show('Image_cost', !data.freeRefreshAvailable);
    ui.show('Panel_free_times', !data.freeRefreshAvailable);
    ui.text('Text_next', 'Miễn phí sau:');
    ui.text('Text_next_time', hms(data.secondsToFreeRefresh || 0));
}

async function load() {
    try {
        data = await GameApi.getTreasure();
        renderLucky();
    } catch (e) {
        showToast(e.message || 'Không tải được Tầm Bảo', true);
    }
}

async function spin(count) {
    if (busy) return;
    busy = true;
    renderLucky();
    try {
        await withActionLock(async () => {
            const r = await GameApi.spinTreasure(mode === 'premium', count);
            data = r.state;
            lastHits = r.hitIndexes || [];
            await refreshState();
            showToast((r.rewards || []).join(' • ') || 'Tầm Bảo thành công!');
        });
    } catch (e) {
        showToast(e.message || 'Tầm Bảo thất bại', true);
    } finally {
        busy = false;
        renderLucky();
    }
}

async function mutate(fn, success) {
    if (busy) return;
    busy = true;
    renderLucky();
    try {
        await withActionLock(async () => {
            data = await fn();
            lastHits = [];
            await refreshState();
            showToast(success);
        });
    } catch (e) {
        showToast(e.message || 'Thao tác thất bại', true);
    } finally {
        busy = false;
        renderLucky();
    }
}

export async function openTreasure() {
    closeTreasure();
    const ui = await openHvbvScreen('UILucky', { touchClose: false });
    activeUi = ui;
    lastHits = [];

    ['Panel_probability', 'Panel_effect_box', 'Button_shop', 'Image_get_tips', 'Text_records', 'ListView_get_tips', 'Panel_item_show'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.text('Text_ordinary', 'Vòng Thường');
    ui.text('Text_advanced', 'Vòng Cao Cấp');
    ui.text('Text_look_more', 'Lịch sử');
    const oneT = ui.el('Text_one'); if (oneT) oneT.style.bottom = '42px';
    const oneN = ui.el('Text_one_num'); if (oneN) { oneN.style.bottom = '12px'; oneN.style.left = '96px'; }
    const tenT = ui.el('Text_ten'); if (tenT) tenT.style.bottom = '42px';
    const tenN = ui.el('Text_ten_num'); if (tenN) { tenN.style.bottom = '12px'; tenN.style.left = '96px'; }

    ui.click('Button_ordinary', () => { mode = 'normal'; lastHits = []; renderLucky(); });
    ui.click('Button_high', () => { mode = 'premium'; lastHits = []; renderLucky(); });
    ui.click('Button_one', () => spin(1));
    ui.click('Button_ten', () => spin(10));
    ui.click('Button_refresh', () => mutate(() => GameApi.refreshTreasure(), 'Đã làm mới vòng quay Tầm Bảo!'));
    ui.click('Button_look_more', () => {
        const hist = (data?.history || []).slice(0, 12);
        openComicConfirmModal({
            ribbonPrefix: 'Lịch sử', ribbonAccent: 'Tầm Bảo',
            title: 'Các lượt quay gần đây',
            desc: hist.length ? hist.join(' • ') : 'Chưa có lượt Tầm Bảo nào.',
            confirmLabel: 'Đóng', hideCancel: true,
        });
    });
    ui.click('Button_tips', () => showToast('Mỗi lượt Tầm Bảo tăng điểm May Mắn để mở rương thưởng ở thanh trên.'));
    ui.click('Button_close', () => closeTreasure());

    await load();
    timer = setInterval(() => {
        if (!activeUi || !data) return;
        if (!data.freeRefreshAvailable && data.secondsToFreeRefresh > 0) {
            data.secondsToFreeRefresh = Math.max(0, data.secondsToFreeRefresh - 1);
            if (data.secondsToFreeRefresh === 0) data.freeRefreshAvailable = true;
            renderLucky();
        }
    }, 1000);
    return ui;
}

export function closeTreasure() {
    if (timer) { clearInterval(timer); timer = null; }
    if (activeUi) { activeUi.close(); activeUi = null; }
}
