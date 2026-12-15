// Module app/treasure.js — Epic 13 / BL-59: Tầm Bảo (vòng quay may mắn) theo ảnh gốc Học Viện Bá Vương.
// Tab Thường / Cao cấp, thanh May mắn x/1000 + rương mốc, vòng 8 ô, Lịch sử Tầm Bảo,
// nút "Tầm bảo 1 lần" / "Làm mới" (miễn phí mỗi 3h) / "Tầm bảo 10 lần".

import { GameApi } from '../api.js?v=hvbv125';
import { renderItemIcon } from '../item-icons.js?v=hvbv148';
import { escapeHtml, fmtCompact, fmtNum, refreshState, showToast, withActionLock } from './core.js';
import { dockScreen, undockScreen } from './shell.js';
import { BACK_ARROW_SVG, ensureScreenEl, fmtHms } from './screens.js';

const tr = { tab: 'normal', data: null, spinning: false, highlight: -1, loadedAt: 0 };
let tickTimer = null;

// Ô vòng quay là vật phẩm túi → icon gốc qua renderItemIcon; tài nguyên giữ emoji (gói icon tự thay bằng ảnh gốc)
const WHEEL_ITEM_CODES = { GOLD_POUCH: 'GOLD_POUCH', SHARD_BOX: 'SHARD_SELECTOR_25', GEAR_CHEST: 'GEAR_CHEST_BLUE', RED_SIGIL_BOX: 'RED_SIGIL_BOX' };
function wheelIcon(s) {
    const code = WHEEL_ITEM_CODES[s.code];
    return code ? renderItemIcon(code, 28) : s.icon;
}

function wheel() {
    return tr.tab === 'premium' ? tr.data.premiumWheel : tr.data.normalWheel;
}

function render() {
    const el = ensureScreenEl('treasureScreen');
    const d = tr.data;
    if (!d) return;
    const premium = tr.tab === 'premium';
    const slots = wheel();
    const tickets = premium ? d.premiumTickets : d.normalTickets;
    const tIco = premium ? '🎏' : '🧧'; // Vé Tầm Bảo Cao Cấp / Vé Tầm Bảo (icon gốc qua gói)
    const cost1 = tickets >= 1 ? `${tIco} 1` : (premium ? `💎 ${d.premiumGemCost}` : `🪙 ${fmtCompact(d.normalGoldCost)}`);
    const cost10 = tickets >= 10 ? `${tIco} 10` : (premium ? `💎 ${d.premiumGemCost * 10}` : `🪙 ${fmtCompact(d.normalGoldCost * 10)}`);
    const pct = Math.min(100, Math.round((d.luck / d.luckMax) * 100));
    el.innerHTML = `
        <div class="hv-tb-sheet ${premium ? 'premium' : ''}">
            <div class="hv-tb-tabs">
                <button type="button" class="hv-tb-tab ${!premium ? 'active' : ''}" data-tb-tab="normal">Thường</button>
                <button type="button" class="hv-tb-tab ${premium ? 'active' : ''}" data-tb-tab="premium">Cao cấp</button>
                <span class="hv-tb-help" title="Mỗi lượt quay nhận 1 phần thưởng trên vòng. Thường: +${2} May mắn, Cao cấp: +${10} May mắn. Đủ mốc nhận rương; đủ 1000 bắt đầu vòng mới.">?</span>
            </div>
            <div class="hv-tb-luck">
                <div class="hv-tb-luck-label">${fmtNum(d.luck)}/${fmtNum(d.luckMax)}<small>May mắn</small></div>
                <div class="hv-tb-luck-track">
                    <div class="hv-tb-luck-fill" style="width:${pct}%"></div>
                    ${d.milestones.map(m => `
                        <button type="button" class="hv-tb-ms ${m.claimed ? 'claimed' : ''} ${m.claimable ? 'ready' : ''}" data-ms="${m.index}"
                                style="left:${Math.round((m.luckRequired / d.luckMax) * 100)}%" title="${m.luckRequired}: ${escapeHtml(m.rewardLabel)}">
                            <span>${m.claimed ? '✅' : '🎁'}</span><small>${m.luckRequired}</small>
                        </button>`).join('')}
                </div>
            </div>
            <div class="hv-tb-wheel">
                ${slots.map((s, i) => {
                    const ang = (i / slots.length) * Math.PI * 2 - Math.PI / 2;
                    const x = 50 + Math.cos(ang) * 38;
                    const y = 50 + Math.sin(ang) * 38;
                    return `<div class="hv-tb-slot r-${s.rarity} ${tr.highlight === i ? 'hit' : ''}" style="left:${x}%;top:${y}%" title="${escapeHtml(s.label)}">
                        <span>${wheelIcon(s)}</span><small>${escapeHtml(s.label)}</small></div>`;
                }).join('')}
                <div class="hv-tb-center">
                    <div class="hv-tb-center-title">Thưởng May Mắn</div>
                    <div class="hv-tb-history">
                        <b>Lịch sử Tầm Bảo</b>
                        ${(d.history || []).slice(0, 5).map(h => `<div>${escapeHtml(h)}</div>`).join('') || '<div>Chưa quay lần nào</div>'}
                    </div>
                </div>
            </div>
            <div class="hv-tb-actions">
                <button type="button" class="hv-tb-btn gold" id="tbSpin1"><span>Tầm bảo 1 lần</span><small>${cost1}</small></button>
                <button type="button" class="hv-tb-btn green" id="tbRefresh">
                    <span>${d.freeRefreshAvailable ? 'Miễn phí làm mới' : 'Làm mới'}</span>
                    <small id="tbRefreshSub">${d.freeRefreshAvailable ? 'Đổi vòng quay' : `💎 ${d.paidRefreshGems} • ${fmtHms(d.secondsToFreeRefresh)}`}</small>
                </button>
                <button type="button" class="hv-tb-btn gold" id="tbSpin10"><span>Tầm bảo 10 lần</span><small>${cost10}</small></button>
            </div>
            <div class="hv-e13-foot">
                <button type="button" class="hv-bag-back-btn" id="tbBack" title="Quay lại">${BACK_ARROW_SVG}</button>
                <span class="hv-e13-bal">${tIco} ${tickets} • 🪙 ${fmtCompact(d.gold)} • 💎 ${fmtCompact(d.gems)}</span>
            </div>
        </div>`;

    el.querySelectorAll('[data-tb-tab]').forEach(b => { b.onclick = () => { tr.tab = b.dataset.tbTab; tr.highlight = -1; render(); }; });
    el.querySelector('#tbBack').onclick = () => close();
    el.querySelector('#tbSpin1').onclick = () => spin(1);
    el.querySelector('#tbSpin10').onclick = () => spin(10);
    el.querySelector('#tbRefresh').onclick = () => withActionLock(async () => {
        try { tr.data = await GameApi.refreshTreasure(); tr.loadedAt = Date.now(); tr.highlight = -1; render(); showToast('Đã làm mới vòng quay!'); }
        catch (e) { showToast(e.message, true); }
    });
    el.querySelectorAll('.hv-tb-ms.ready').forEach(b => {
        b.onclick = () => withActionLock(async () => {
            try { tr.data = await GameApi.claimTreasureMilestone(Number(b.dataset.ms)); render(); await refreshState(); showToast('Đã nhận rương May mắn!'); }
            catch (e) { showToast(e.message, true); }
        });
    });
}

function spin(count) {
    if (tr.spinning) return;
    withActionLock(async () => {
        try {
            const res = await GameApi.spinTreasure(tr.tab === 'premium', count);
            tr.spinning = true;
            // Hiệu ứng ô sáng chạy vòng rồi dừng ở ô trúng (lượt cuối)
            const n = wheel().length;
            const target = res.hitIndexes[res.hitIndexes.length - 1];
            const steps = n * 2 + ((target - (tr.highlight < 0 ? 0 : tr.highlight) + n) % n);
            let i = 0;
            await new Promise((resolve) => {
                const step = () => {
                    tr.highlight = (Math.max(0, tr.highlight) + 1) % n;
                    document.querySelectorAll('#treasureScreen .hv-tb-slot').forEach((s, k) => s.classList.toggle('hit', k === tr.highlight));
                    i++;
                    if (i >= steps) { resolve(); return; }
                    setTimeout(step, 40 + Math.max(0, i - steps + 8) * 35);
                };
                step();
            });
            tr.highlight = target;
            tr.data = res.state;
            tr.loadedAt = Date.now();
            tr.spinning = false;
            render();
            showToast(count === 1 ? `🎉 Nhận: ${res.rewards[0]}` : `🎉 Tầm bảo x10: ${res.rewards.join(', ')}`);
            await refreshState();
        } catch (e) {
            tr.spinning = false;
            showToast(e.message, true);
        }
    });
}

function close() {
    if (tickTimer) { clearInterval(tickTimer); tickTimer = null; }
    undockScreen('treasure');
}

async function openTreasureScreen() {
    try {
        tr.data = await GameApi.getTreasure();
        tr.loadedAt = Date.now();
        tr.highlight = -1;
        render();
        dockScreen('treasure');
        if (tickTimer) clearInterval(tickTimer);
        tickTimer = setInterval(() => {
            const screen = document.getElementById('treasureScreen');
            if (!screen || screen.style.display === 'none') { clearInterval(tickTimer); tickTimer = null; return; }
            const sub = document.getElementById('tbRefreshSub');
            if (!sub || !tr.data || tr.data.freeRefreshAvailable) return;
            const left = tr.data.secondsToFreeRefresh - (Date.now() - tr.loadedAt) / 1000;
            if (left <= 0) { openTreasureScreen(); return; }
            sub.textContent = `💎 ${tr.data.paidRefreshGems} • ${fmtHms(left)}`;
        }, 1000);
    } catch (e) {
        showToast(e.message, true);
    }
}

export { openTreasureScreen };
