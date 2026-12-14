// Module app/lobby-events.js — Nhóm 2: hàng icon sự kiện ở Thành Chính có đồng hồ đếm ngược (theo bản gốc).
// Số giây lấy từ server (Triệu Hồi miễn phí, Mùa Đấu Trường); mốc reset ngày tính tới 00:00 giờ máy.

import { GameApi } from '../api.js?v=hvbv125';
import { state } from './core.js';
import { fmtHms } from './screens.js';

const ev = { summonAt: 0, freeReady: false, seasonAt: 0, loadedAt: 0, timer: null };

function fmtCountdown(sec) {
    const s = Math.max(0, Math.floor(sec));
    if (s >= 86400) return `${Math.floor(s / 86400)}n ${Math.floor((s % 86400) / 3600)}g`;
    return fmtHms(s);
}

function secondsToMidnight() {
    const now = new Date();
    const next = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
    return (next - now) / 1000;
}

function ensureRow() {
    let row = document.getElementById('hvEventRow');
    if (row) return row;
    const host = document.getElementById('lobbyHeroBanner');
    if (!host) return null;
    row = document.createElement('div');
    row.id = 'hvEventRow';
    row.className = 'hv-event-row';
    row.innerHTML = `
        <button type="button" class="hv-event-ico" data-event="summon" title="Triệu hồi Cao cấp miễn phí mỗi ngày">
            <span class="ico c-pink">🎟️</span><small>Triệu hồi</small><em id="evSummonTime">--:--</em>
        </button>
        <button type="button" class="hv-event-ico" data-event="season" title="Mùa Đấu Trường: rương mùa reset theo tuần">
            <span class="ico c-red">🏆</span><small>Mùa Đấu</small><em id="evSeasonTime">--:--</em>
        </button>
        <button type="button" class="hv-event-ico" data-event="treasure" title="Tầm Bảo & Lịch Luyện làm mới mỗi ngày">
            <span class="ico c-gold">🗝️</span><small>Tầm Bảo</small><em id="evDailyTime">--:--</em>
        </button>`;
    host.appendChild(row);
    row.addEventListener('click', (e) => {
        const btn = e.target.closest('[data-event]');
        if (!btn) return;
        const target = {
            summon: () => document.querySelector('[data-nav="summon"]') || document.getElementById('btnOpenSummon'),
            season: () => document.getElementById('btnOpenPvp'),
            treasure: () => document.getElementById('btnOpenTreasure')
        }[btn.dataset.event]?.();
        target?.click();
    });
    return row;
}

async function loadEventTimes(force = false) {
    if (!force && Date.now() - ev.loadedAt < 60000) return;
    ev.loadedAt = Date.now();
    try {
        const info = await GameApi.getSummonInfo();
        state.summonInfo = info;
        ev.freeReady = Boolean(info.freePremiumAvailable);
        ev.summonAt = Date.now() + (info.secondsUntilFreeReset || 0) * 1000;
    } catch { /* bỏ qua */ }
    try {
        const ar = await GameApi.getArenaOverview();
        ev.seasonAt = Date.now() + (ar.seasonEndsInSeconds || 0) * 1000;
    } catch { /* bỏ qua */ }
    tick();
}

function tick() {
    if (!ensureRow()) return;
    const now = Date.now();
    const sEl = document.getElementById('evSummonTime');
    if (sEl) {
        sEl.textContent = ev.freeReady ? 'Miễn phí' : fmtCountdown((ev.summonAt - now) / 1000);
        sEl.classList.toggle('ready', ev.freeReady);
    }
    const seEl = document.getElementById('evSeasonTime');
    if (seEl) seEl.textContent = ev.seasonAt ? fmtCountdown((ev.seasonAt - now) / 1000) : '--:--';
    const dEl = document.getElementById('evDailyTime');
    if (dEl) dEl.textContent = fmtCountdown(secondsToMidnight());
    if ((ev.summonAt && !ev.freeReady && ev.summonAt <= now) || (ev.seasonAt && ev.seasonAt <= now)) {
        loadEventTimes(false);
    }
}

function initLobbyEvents() {
    ensureRow();
    loadEventTimes(true);
    if (!ev.timer) ev.timer = setInterval(tick, 1000);
    document.addEventListener('hv:state-refreshed', () => loadEventTimes(false));
}

export { initLobbyEvents };
