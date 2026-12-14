// Module app/bounty.js — Epic 13 / BL-61: "Lịch Luyện" theo ảnh gốc Học Viện Bá Vương.
// Bảng nhiệm vụ (sao, thời gian, điều kiện sao/hệ, phần thưởng); "Phái nhanh" tự chọn tướng,
// "Phái đi" mở khay chọn tướng có lọc hệ; hết giờ bấm "Nhận".

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, refreshState, showToast, state, withActionLock } from './core.js';
import { dockScreen, undockScreen } from './shell.js';
import { BACK_ARROW_SVG, FACTION_META, ensureScreenEl, fmtHms } from './screens.js';

const bt = { data: null, loadedAt: 0, picking: null, picked: [], filter: 'ALL' };
let tickTimer = null;

function heroImg(h) {
    const img = h.assetKey ? (assetLoader.getHeroAvatar(h.assetKey) || assetLoader.getHeroImage(h.assetKey)) : null;
    return img ? `<img src="${img.src}" alt="">` : '<span class="hv-fs-noimg">👤</span>';
}

function stars(n) {
    return '★'.repeat(n);
}

function leftOf(q) {
    return Math.max(0, q.secondsLeft - (Date.now() - bt.loadedAt) / 1000);
}

function renderPicker(q) {
    const busy = new Set(bt.data.busyHeroIds || []);
    const heroes = (state.data.heroes || []).filter(h => !busy.has(h.id) && (bt.filter === 'ALL' || h.faction === bt.filter));
    const pickedHeroes = bt.picked.map(id => (state.data.heroes || []).find(h => h.id === id)).filter(Boolean);
    const haveFactions = new Set(pickedHeroes.map(h => h.faction));
    const okStars = pickedHeroes.every(h => h.stars >= q.minHeroStars);
    const okFactions = q.requiredFactions.every(f => haveFactions.has(f));
    const ok = pickedHeroes.length === q.heroSlots && okStars && okFactions;
    return `
        <div class="hv-bt-picker">
            <div class="hv-bt-picker-head">Chi tiết nhiệm vụ: <b>${escapeHtml(q.name)}</b> — cần ${q.heroSlots} tướng ≥${q.minHeroStars}★
                ${q.requiredFactions.map(f => `<span class="hv-bt-fac ${haveFactions.has(f) ? 'ok' : ''}">${FACTION_META[f].icon}</span>`).join('')}</div>
            <div class="hv-bt-slots">${Array.from({ length: q.heroSlots }, (_, i) => {
                const h = pickedHeroes[i];
                return `<div class="hv-bt-slot">${h ? heroImg(h) : '+'}</div>`;
            }).join('')}</div>
            <div class="hv-bt-filter">
                <button type="button" data-bt-filter="ALL" class="${bt.filter === 'ALL' ? 'sel' : ''}">🌈</button>
                ${Object.entries(FACTION_META).map(([k, m]) => `<button type="button" data-bt-filter="${k}" class="${bt.filter === k ? 'sel' : ''}">${m.icon}</button>`).join('')}
            </div>
            <div class="hv-bt-heroes">
                ${heroes.map(h => `
                    <button type="button" class="hv-fs-hero ${bt.picked.includes(h.id) ? 'sel' : ''} ${h.stars < q.minHeroStars ? 'weak' : ''}" data-bt-hero="${h.id}" title="${escapeHtml(h.name)}">
                        ${heroImg(h)}<small>${escapeHtml(h.name)} ${h.stars}★</small>
                    </button>`).join('') || '<div class="hv-forge-empty">Không có tướng rảnh.</div>'}
            </div>
            <div class="hv-bt-picker-actions">
                <span class="hv-bt-cond ${ok ? 'ok' : ''}">${ok ? '✔ Đạt điều kiện' : 'Chưa đạt điều kiện'}</span>
                <button type="button" class="hv-upg-btn green" id="btQuick">Phái nhanh</button>
                <button type="button" class="hv-upg-btn yellow" id="btGo" ${ok ? '' : 'disabled'}>Phái đi</button>
                <button type="button" class="hv-upg-btn blue" id="btCancel">Hủy</button>
            </div>
        </div>`;
}

function render() {
    const el = ensureScreenEl('bountyScreen');
    const d = bt.data;
    if (!d) return;
    const picking = bt.picking != null ? d.quests.find(q => q.id === bt.picking) : null;
    el.innerHTML = `
        <div class="hv-bt-sheet">
            <div class="hv-bt-title">Lịch Luyện <small>Cử anh hùng đi làm nhiệm vụ, hết giờ nhận thưởng</small></div>
            ${picking ? renderPicker(picking) : `
            <div class="hv-bt-list">
                ${d.quests.map(q => {
                    const left = leftOf(q);
                    const status = q.status === 'RUNNING' && left <= 0 ? 'DONE' : q.status;
                    let btn = '';
                    if (status === 'OPEN') btn = `<button type="button" class="hv-pvp-fight" data-bt-open="${q.id}">Phái đi</button>`;
                    else if (status === 'RUNNING') btn = `<span class="hv-bt-timer" data-bt-timer="${q.id}">${fmtHms(left)}</span>`;
                    else if (status === 'DONE') btn = `<button type="button" class="hv-pvp-fight gold" data-bt-claim="${q.id}">Nhận</button>`;
                    else btn = '<span class="hv-bt-done">Đã nhận ✅</span>';
                    return `
                        <div class="hv-bt-quest s${q.stars} ${status === 'CLAIMED' ? 'claimed' : ''}">
                            <div class="hv-bt-stars">${stars(q.stars)}</div>
                            <div class="hv-bt-info">
                                <strong>${escapeHtml(q.name)}</strong>
                                <small>⏱ ${q.durationMinutes >= 60 ? `${q.durationMinutes / 60}h` : `${q.durationMinutes}m`} • ${q.heroSlots} tướng ≥${q.minHeroStars}★
                                    ${q.requiredFactions.map(f => FACTION_META[f].icon).join('')}</small>
                                <small class="rw">${escapeHtml(q.rewardLabel)}</small>
                            </div>
                            ${btn}
                        </div>`;
                }).join('')}
            </div>`}
            <div class="hv-e13-foot">
                <button type="button" class="hv-bag-back-btn" id="btBack" title="Quay lại">${BACK_ARROW_SVG}</button>
                ${picking ? '' : `<button type="button" class="hv-upg-btn blue" id="btRefresh">Làm mới • 💎 ${d.refreshGemCost}</button>`}
            </div>
        </div>`;

    el.querySelector('#btBack').onclick = () => { if (bt.picking != null) { bt.picking = null; render(); } else close(); };
    el.querySelector('#btRefresh')?.addEventListener('click', () => act(() => GameApi.refreshBounty(), 'Đã làm mới Lịch Luyện'));
    el.querySelectorAll('[data-bt-open]').forEach(b => b.onclick = () => { bt.picking = Number(b.dataset.btOpen); bt.picked = []; render(); });
    el.querySelectorAll('[data-bt-claim]').forEach(b => b.onclick = () => act(() => GameApi.claimBounty(Number(b.dataset.btClaim)), 'Đã nhận thưởng Lịch Luyện!'));
    if (picking) {
        el.querySelectorAll('[data-bt-filter]').forEach(b => b.onclick = () => { bt.filter = b.dataset.btFilter; render(); });
        el.querySelectorAll('[data-bt-hero]').forEach(b => b.onclick = () => {
            const id = Number(b.dataset.btHero);
            if (bt.picked.includes(id)) bt.picked = bt.picked.filter(x => x !== id);
            else if (bt.picked.length < picking.heroSlots) bt.picked.push(id);
            render();
        });
        el.querySelector('#btCancel').onclick = () => { bt.picking = null; render(); };
        el.querySelector('#btQuick').onclick = () => act(() => GameApi.quickBounty(picking.id), 'Đã phái anh hùng đi Lịch Luyện!', true);
        el.querySelector('#btGo').onclick = () => act(() => GameApi.dispatchBounty(picking.id, bt.picked), 'Đã phái anh hùng đi Lịch Luyện!', true);
    }
}

function act(fn, okMsg, closePicker = false) {
    withActionLock(async () => {
        try {
            bt.data = await fn();
            bt.loadedAt = Date.now();
            if (closePicker) bt.picking = null;
            render();
            await refreshState();
            showToast(okMsg);
        } catch (e) { showToast(e.message, true); }
    });
}

function close() {
    if (tickTimer) { clearInterval(tickTimer); tickTimer = null; }
    undockScreen('bounty');
}

async function openBountyScreen() {
    try {
        bt.data = await GameApi.getBounty();
        bt.loadedAt = Date.now();
        bt.picking = null;
        render();
        dockScreen('bounty');
        if (tickTimer) clearInterval(tickTimer);
        tickTimer = setInterval(() => {
            const screen = document.getElementById('bountyScreen');
            if (!screen || screen.style.display === 'none') { clearInterval(tickTimer); tickTimer = null; return; }
            let needRender = false;
            document.querySelectorAll('[data-bt-timer]').forEach(t => {
                const q = bt.data.quests.find(x => x.id === Number(t.dataset.btTimer));
                const left = q ? leftOf(q) : 0;
                if (left <= 0) needRender = true;
                else t.textContent = fmtHms(left);
            });
            if (needRender) render();
        }, 1000);
    } catch (e) {
        showToast(e.message, true);
    }
}

export { openBountyScreen };
