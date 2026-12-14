// Module app/battle-pass.js — BL-64: Chiến Lệnh (mùa 28 ngày, 30 cấp, hàng Thường + Cao cấp).

import { GameApi } from '../api.js?v=hvbv125';
import { fmtNum, refreshState, showToast, withActionLock } from './core.js';
import { fmtHms } from './screens.js';

let pass = null;

function popupEl() {
    let el = document.getElementById('hvPassModal');
    if (!el) {
        el = document.createElement('div');
        el.id = 'hvPassModal';
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        el.onclick = (e) => { if (e.target === el) el.style.display = 'none'; };
        document.body.appendChild(el);
    }
    return el;
}

function fmtLeft(sec) {
    const s = Math.max(0, Math.floor(sec));
    return s >= 86400 ? `${Math.floor(s / 86400)} ngày ${Math.floor((s % 86400) / 3600)} giờ` : fmtHms(s);
}

function tile(r, state) {
    // state: claimed | ready | locked | wait
    return `<div class="hv-bp-tile ${state}" title="${r.label} ×${fmtNum(r.amount)}">
        <span class="ico">${r.icon}</span><b>${fmtNum(r.amount)}</b>
        ${state === 'claimed' ? '<i class="mark">✓</i>' : state === 'locked' ? '<i class="mark">🔒</i>' : ''}
    </div>`;
}

function render() {
    const p = pass;
    if (!p) return;
    const pct = Math.round((p.xpInLevel / p.xpPerLevel) * 100);
    const rows = p.levels.map(l => {
        const fState = l.freeClaimed ? 'claimed' : l.reached ? 'ready' : 'wait';
        const pState = l.premiumClaimed ? 'claimed' : !p.premium ? 'locked' : l.reached ? 'ready' : 'wait';
        return `<div class="hv-bp-row${l.reached ? ' reached' : ''}${l.level === p.level + 1 ? ' next' : ''}">
            <button type="button" class="hv-bp-cell" data-claim="${l.level}" data-prem="0" ${fState === 'ready' ? '' : 'disabled'}>${tile(l.free, fState)}</button>
            <div class="hv-bp-lv"><span>${l.level}</span></div>
            <button type="button" class="hv-bp-cell prem" data-claim="${l.level}" data-prem="1" ${pState === 'ready' ? '' : 'disabled'}>${tile(l.premium, pState)}</button>
        </div>`;
    }).join('');
    const el = popupEl();
    el.innerHTML = `
        <div class="hv-upg-shell hv-afk-shell hv-bp-shell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon"><span class="hv-upg-ribbon-text">Chiến <span class="hv-upg-ribbon-accent">Lệnh</span></span></div>
            <div class="hv-upg-card"><div class="hv-upg-inner">
                <div class="hv-bp-head">
                    <div class="hv-bp-badge"><small>Cấp</small><b>${p.level}</b></div>
                    <div class="hv-bp-headinfo">
                        <div class="hv-bp-season">Mùa ${p.seasonNumber} · còn ${fmtLeft(p.secondsLeft)}</div>
                        <div class="hv-bp-bar"><div style="width:${p.level >= p.maxLevel ? 100 : pct}%"></div>
                            <span>${p.level >= p.maxLevel ? 'Tối đa' : `${p.xpInLevel}/${p.xpPerLevel} XP`}</span></div>
                        <div class="hv-bp-src" title="${p.xpSources.join('\n')}">ⓘ XP từ nhiệm vụ ngày/tuần và trận chiến (hôm nay ${p.battleXpToday}/${p.battleXpCap})</div>
                    </div>
                </div>
                <div class="hv-bp-cols"><span>Thường</span><span></span><span class="prem">Cao cấp ${p.premium ? '✓' : '🔒'}</span></div>
                <div class="hv-bp-list">${rows}</div>
            </div>
            <div class="hv-upg-actions">
                ${p.premium ? '' : `<button type="button" class="hv-upg-btn yellow" id="bpUnlock">Mở Cao cấp ${fmtNum(p.premiumGemCost)}💎</button>`}
                <button type="button" class="hv-upg-btn blue" id="bpBuyLevel" ${p.level >= p.maxLevel ? 'disabled' : ''}>+1 cấp ${fmtNum(p.levelGemCost)}💎</button>
                <button type="button" class="hv-upg-btn yellow" id="bpClaimAll" ${p.claimable > 0 ? '' : 'disabled'}>Nhận tất cả (${p.claimable})</button>
            </div></div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
    el.style.display = 'flex';
    const next = el.querySelector('.hv-bp-row.next') || el.querySelector('.hv-bp-row:last-child');
    next?.scrollIntoView({ block: 'center' });

    const run = (fn) => withActionLock(async () => {
        try {
            const res = await fn();
            pass = res.pass;
            showToast(res.message);
            render();
            updateBadge();
            refreshState().catch(() => {});
        } catch (e) { showToast(e.message, true); }
    });
    el.querySelectorAll('[data-claim]').forEach(b => b.onclick = () => run(() => GameApi.claimPass(b.dataset.claim, b.dataset.prem === '1')));
    el.querySelector('#bpClaimAll')?.addEventListener('click', () => run(() => GameApi.claimAllPass()));
    el.querySelector('#bpBuyLevel')?.addEventListener('click', () => run(() => GameApi.buyPassLevel()));
    el.querySelector('#bpUnlock')?.addEventListener('click', () => run(() => GameApi.unlockPassPremium()));
}

function updateBadge() {
    const dot = document.getElementById('badgePass');
    if (dot) dot.style.display = pass && pass.claimable > 0 ? '' : 'none';
}

async function openBattlePass() {
    try {
        pass = await GameApi.getBattlePass();
        render();
        updateBadge();
    } catch (e) { showToast(e.message, true); }
}

async function refreshPassBadge() {
    try { pass = await GameApi.getBattlePass(); updateBadge(); } catch { /* bỏ qua */ }
}

function initBattlePass() {
    document.getElementById('btnIdlePass')?.addEventListener('click', () => openBattlePass());
    refreshPassBadge();
    document.addEventListener('hv:state-refreshed', () => {
        if (document.getElementById('hvPassModal')?.style.display !== 'flex') refreshPassBadge();
    });
}

export { initBattlePass, openBattlePass };
