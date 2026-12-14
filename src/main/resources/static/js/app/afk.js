// Module app/afk.js — Epic 11 / BL-52: popup "Lợi ích treo máy" và "Tốc chiến" theo bản gốc Học Viện Bá Vương.
// Bản gốc: bấm rương treo máy mở popup (thời gian tích lũy, tốc độ/phút, danh sách vật phẩm) rồi mới "Nhận";
// Tốc chiến nhận ngay 120 phút lợi ích, mỗi ngày 1 lần miễn phí + mua thêm 3 lần bằng Kim Cương.

import { GameApi } from '../api.js?v=hvbv125';
import { escapeHtml, fmtDuration, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { refreshNotificationBadges } from './shell.js';

const BACKDROP_ID = 'hvAfkModal';
let tickTimer = null;

function ensureBackdrop() {
    let el = document.getElementById(BACKDROP_ID);
    if (!el) {
        el = document.createElement('div');
        el.id = BACKDROP_ID;
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        el.style.display = 'none';
        document.body.appendChild(el);
    }
    return el;
}

function closeAfkModal() {
    const el = document.getElementById(BACKDROP_ID);
    if (el) {
        el.style.display = 'none';
        el.innerHTML = '';
    }
    if (tickTimer) {
        clearInterval(tickTimer);
        tickTimer = null;
    }
}

function shell(ribbonPrefix, ribbonAccent, innerHtml, actionsHtml) {
    return `
        <div class="hv-upg-shell hv-afk-shell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon">
                <span class="hv-upg-ribbon-text">${escapeHtml(ribbonPrefix)} <span class="hv-upg-ribbon-accent">${escapeHtml(ribbonAccent)}</span></span>
            </div>
            <div class="hv-upg-card">
                <div class="hv-upg-inner">${innerHtml}</div>
                <div class="hv-upg-actions">${actionsHtml}</div>
            </div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
}

function show(html) {
    const el = ensureBackdrop();
    el.innerHTML = html;
    el.onclick = (e) => { if (e.target === el) closeAfkModal(); };
    el.style.display = 'flex';
    return el;
}

function rewardTile(icon, value, label) {
    return `<div class="hv-afk-tile" title="${escapeHtml(label)}"><span class="hv-afk-tile-ico">${icon}</span><strong>${value}</strong><small>${escapeHtml(label)}</small></div>`;
}

/** Ước tính lợi ích treo máy tại thời điểm hiện tại (giống shell.updateAfkTick). */
function currentAfk() {
    const afk = state.data.afkStatus;
    const extraSec = Math.floor((Date.now() - state.afkLoadedAt) / 1000);
    const elapsed = Math.min(afk.maxSeconds, afk.elapsedSeconds + extraSec);
    const mins = elapsed / 60;
    return {
        afk,
        elapsed,
        gold: Math.round(afk.goldPerMin * mins),
        exp: Math.round(afk.expPerMin * mins),
        stones: Math.round(afk.stonesPerMin * mins),
        tickets: Math.floor(mins / 120),
        friendship: Math.floor(mins / 30)
    };
}

function renderAfkBody() {
    const c = currentAfk();
    const full = c.elapsed >= c.afk.maxSeconds;
    return `
        <div class="hv-afk-time">Thời gian tích lũy: <strong class="${full ? 'full' : ''}" id="hvAfkElapsed">${fmtDuration(c.elapsed)}</strong>
            <span class="hv-afk-max">/ ${fmtDuration(c.afk.maxSeconds)}${full ? ' — đã đầy!' : ''}</span></div>
        <div class="hv-afk-rates">
            <div><span>🪙</span> ${fmtNum(Math.round(c.afk.goldPerMin))}/m</div>
            <div><span>📘</span> ${fmtNum(Math.round(c.afk.expPerMin))}/m</div>
            <div><span>🔮</span> ${fmtNum(Math.round(c.afk.stonesPerMin * 10) / 10)}/m</div>
            <div><span>🎫</span> 1/120m</div>
        </div>
        <div class="hv-upg-sec-head">Xem lợi ích</div>
        <div class="hv-afk-grid" id="hvAfkGrid">
            ${rewardTile('🪙', fmtNum(c.gold), 'Vàng')}
            ${rewardTile('📘', fmtNum(c.exp), 'EXP Tướng')}
            ${rewardTile('🔮', fmtNum(c.stones), 'Đá Tiến Bậc')}
            ${rewardTile('🎫', fmtNum(c.tickets), 'Vé Triệu Hồi Thường')}
            ${rewardTile('💗', fmtNum(c.friendship), 'Điểm Tình Bạn')}
        </div>
        <div class="hv-afk-stage">Ải treo máy: <strong>${escapeHtml(c.afk.currentAfkStageCode || '')}</strong> — vượt ải cao hơn để tăng lợi ích.</div>`;
}

function openAfkBenefitsModal() {
    if (!state.data?.afkStatus) return;
    show(shell('Lợi ích', 'treo máy', `<div id="hvAfkBody">${renderAfkBody()}</div>`,
        `<button type="button" class="hv-upg-btn blue" id="hvAfkQuickBtn">⚡ Tốc chiến</button>
         <button type="button" class="hv-upg-btn yellow" id="hvAfkClaimBtn">Nhận</button>`));
    tickTimer = setInterval(() => {
        const body = document.getElementById('hvAfkBody');
        if (body) body.innerHTML = renderAfkBody();
    }, 1000);
    document.getElementById('hvAfkQuickBtn').onclick = () => openQuickBattleModal();
    document.getElementById('hvAfkClaimBtn').onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.claimAfk();
            closeAfkModal();
            showToast(`Đã nhận: +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`
                + (res.normalTicketsGained ? `, +${res.normalTicketsGained}🎫` : '')
                + (res.friendshipPointsGained ? `, +${res.friendshipPointsGained}💗` : ''));
            state.summonInfoAt = 0; // vé thường / điểm tình bạn đổi → làm mới màn Triệu Hồi lần sau
            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    });
}

function openQuickBattleModal() {
    const afk = state.data?.afkStatus;
    if (!afk) return;
    if (tickTimer) { clearInterval(tickTimer); tickTimer = null; }
    const left = Math.max(0, afk.quickBattleMaxDaily - afk.quickBattleUsedToday);
    const cost = afk.nextQuickBattleGemCost;
    const g = Math.round(afk.goldPerMin * 120);
    const e = Math.round(afk.expPerMin * 120);
    const s = Math.round(afk.stonesPerMin * 120);
    const btnLabel = cost < 0 ? 'Hết lượt hôm nay' : (cost === 0 ? 'Tốc Chiến miễn phí' : `Tốc Chiến • ${fmtNum(cost)} 💎`);
    show(shell('Tốc', 'chiến', `
        <div class="hv-afk-quick-desc">
            Tốc Chiến có thể nhận <strong class="hv-afk-green">120 phút</strong> lợi ích chiến đấu.<br>
            Mỗi ngày miễn phí <strong>1</strong> lần, mua thêm <strong>3</strong> lần bằng Kim Cương (VIP được thêm lượt).
        </div>
        <div class="hv-upg-sec-head">Phần thưởng</div>
        <div class="hv-afk-grid">
            ${rewardTile('🪙', fmtNum(g), 'Vàng')}
            ${rewardTile('📘', fmtNum(e), 'EXP Tướng')}
            ${rewardTile('🔮', fmtNum(s), 'Đá Tiến Bậc')}
            ${rewardTile('🎫', '1', 'Vé Triệu Hồi Thường')}
            ${rewardTile('💗', '4', 'Điểm Tình Bạn')}
        </div>
        <div class="hv-afk-left">Hôm nay còn: <strong>${left}</strong> lần</div>`,
        `<button type="button" class="hv-upg-btn green" id="hvQuickGoBtn" ${cost < 0 ? 'disabled' : ''}>${btnLabel}</button>`));
    document.getElementById('hvQuickGoBtn').onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.quickBattle();
            closeAfkModal();
            showToast(`Tốc Chiến (+2h): +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`
                + (res.gemsSpent ? ` (−${fmtNum(res.gemsSpent)}💎)` : ''));
            state.summonInfoAt = 0;
            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (err) {
            showToast(err.message, true);
        }
    });
}

export {
    openAfkBenefitsModal, openQuickBattleModal, closeAfkModal
};
