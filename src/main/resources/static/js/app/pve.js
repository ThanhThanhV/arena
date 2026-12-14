// Module app/pve.js — Tổng quan & các chế độ PvE (Tháp, Phó bản, Boss)

import { GameApi } from '../api.js?v=hvbv125';
import { fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { launchArenaReport } from './battle.js';


async function refreshPveOverview() {
    state.pveData = await GameApi.getPveOverview();
    renderPveModes();
}

function switchPveSubTab(tab) {
    state.pveSubTab = tab;
    document.dispatchEvent(new CustomEvent('hv:battle-view')); // cập nhật nút Ra Trận / Mạo Hiểm ở thanh dưới
    document.querySelectorAll('[data-pvetab]').forEach(b => b.classList.toggle('active', b.dataset.pvetab === tab));
    document.getElementById('pve-campaign').style.display = tab === 'campaign' ? 'block' : 'none';
    document.getElementById('pve-tower').style.display = tab === 'tower' ? 'block' : 'none';
    document.getElementById('pve-faction').style.display = tab === 'faction' ? 'block' : 'none';
    document.getElementById('pve-dungeon').style.display = tab === 'dungeon' ? 'block' : 'none';
    document.getElementById('pve-boss').style.display = tab === 'boss' ? 'block' : 'none';
    if (tab !== 'campaign' && !state.pveData) {
        refreshPveOverview().catch(e => showToast(e.message, true));
    } else if (state.pveData) {
        renderPveModes();
    }
}

function renderPveModes() {
    const pve = state.pveData;
    if (!pve) return;

    // 1. Endless Tower
    const towerBox = document.getElementById('pve-tower');
    const isEndlessTower = !pve.maxTowerFloor || pve.maxTowerFloor <= 0;
    const nextFloor = isEndlessTower ? (pve.highestTowerFloor + 1) : Math.min(pve.maxTowerFloor, pve.highestTowerFloor + 1);
    const towerClearedAll = !isEndlessTower && pve.highestTowerFloor >= pve.maxTowerFloor;
    const towerCapLabel = isEndlessTower ? '∞ (Vô Cực)' : pve.maxTowerFloor;
    towerBox.innerHTML = `
        <div class="card">
            <div class="card-header">
                <div>
                    <h3>🗼 Tháp Thử Thách Vô Cực</h3>
                    <small>Tầng hiện tại: <strong>${pve.highestTowerFloor} / ${towerCapLabel}</strong></small>
                </div>
                <span class="timer-badge">Tầng ${nextFloor}</span>
            </div>
            <p class="hv-pve-desc">
                Vượt từng tầng để nhận Kim Cương, Đá Đột Phá. Mỗi mốc <strong>5 tầng</strong> thưởng thêm 2 Vé Chiêu Mộ &amp; 1 Rương Trang Bị Lam/Tím!
            </p>
            <div class="aura-banner" title="Lực chiến đầy đủ: ${fmtNum(pve.nextTowerRecommendedPower)}">Lực chiến đề nghị Tầng ${nextFloor}: <strong>${fmtCompact(pve.nextTowerRecommendedPower)}</strong></div>
            <button class="btn btn-primary" id="btnBattleTower" style="width:100%;" ${towerClearedAll ? 'disabled' : ''}>
                ${towerClearedAll ? '🏆 Đã chinh phục toàn bộ Tháp!' : `⚔️ Khiêu Chiến Tầng ${nextFloor}`}
            </button>
        </div>
    `;
    if (!towerClearedAll) {
        document.getElementById('btnBattleTower').onclick = () => withActionLock(async () => {
            try {
                const rep = await GameApi.battleEndlessTower();
                launchArenaReport(rep, { mode: 'tower' });
            } catch (e) { showToast(e.message, true); }
        });
    }

    // 2. Faction Towers
    const facBox = document.getElementById('pve-faction');
    facBox.innerHTML = `
        <div class="card" style="margin-bottom:8px;">
            <h3>⚡ Tháp Ngũ Hệ (Tối đa 30 tầng/hệ)</h3>
            <small class="hv-pve-muted">Hệ thống tự chọn tối đa 5 tướng mạnh nhất cùng hệ ra trận. Mỗi 5 tầng tặng Rương Chọn 25 Mảnh!</small>
        </div>
        <div class="stage-list">
            ${pve.factionTowers.map(ft => `
                <div class="stage-item" style="border-left:4px solid ${ft.factionColor};">
                    <div class="stage-info">
                        <h4 style="color:${ft.factionColor};">Tháp ${ft.factionName} (${ft.highestFloor}/${ft.maxFloor})</h4>
                        <small title="${fmtNum(ft.nextRecommendedPower)}">Đang có: ${ft.ownedHeroCount} tướng • Đề nghị tầng kế: ${fmtCompact(ft.nextRecommendedPower)}</small>
                    </div>
                    <button class="btn ${ft.ownedHeroCount > 0 && ft.highestFloor < ft.maxFloor ? 'btn-primary' : 'btn-secondary'} btn-sm btn-fac-tower"
                            data-faction="${ft.faction}" ${ft.ownedHeroCount === 0 || ft.highestFloor >= ft.maxFloor ? 'disabled' : ''}>
                        ${ft.highestFloor >= ft.maxFloor ? 'Max' : `Tầng ${ft.highestFloor + 1}`}
                    </button>
                </div>
            `).join('')}
        </div>
    `;
    facBox.querySelectorAll('.btn-fac-tower').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const rep = await GameApi.battleFactionTower(btn.dataset.faction);
                launchArenaReport(rep, { mode: 'faction', faction: btn.dataset.faction });
            } catch (e) { showToast(e.message, true); }
        });
    });

    // 3. Daily Dungeons
    const dunBox = document.getElementById('pve-dungeon');
    dunBox.innerHTML = `
        <div class="card" style="margin-bottom:8px;">
            <div class="row-between">
                <div>
                    <h3>💎 Phó Bản Tài Nguyên</h3>
                    <small class="hv-pve-muted">Khiêu chiến mỗi ngày để thu thập Vàng, EXP, Đá &amp; Mảnh Tướng</small>
                </div>
            </div>
        </div>
    ` + pve.dungeons.map(d => {
        const exhausted = d.usedToday >= d.maxDaily;
        return `
            <div class="card" style="margin-bottom:8px;">
                <div class="row-between">
                    <div>
                        <strong style="font-size:14px;">${d.icon} ${d.name}</strong>
                        <div class="hv-pve-muted" style="font-size:11px;">${d.description}</div>
                    </div>
                    <span class="timer-badge">Lượt: ${d.maxDaily - d.usedToday}/${d.maxDaily}</span>
                </div>
                <div class="dungeon-tiers-row">
                    ${d.tiers.map(t => `
                        <button class="tier-btn btn-dungeon-run" data-type="${d.type}" data-tier="${t.tier}" ${exhausted ? 'disabled' : ''}>
                            <strong>${t.label}</strong><br>
                            <span style="color:#fde047;">${t.rewardSummary}</span><br>
                            <small style="color:#e0f2fe;font-weight:700;">~${fmtNum(t.recommendedPower)}</small>
                        </button>
                    `).join('')}
                </div>
            </div>
        `;
    }).join('');
    dunBox.querySelectorAll('.btn-dungeon-run').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const rep = await GameApi.battleDungeon(btn.dataset.type, Number(btn.dataset.tier));
                launchArenaReport(rep, { mode: 'dungeon', type: btn.dataset.type, tier: Number(btn.dataset.tier) });
            } catch (e) { showToast(e.message, true); }
        });
    });

    // 4. World Boss
    const boss = pve.boss;
    const bossBox = document.getElementById('pve-boss');
    const remainBoss = Math.max(0, boss.maxDailyAttempts - boss.attemptsUsed);
    bossBox.innerHTML = `
        <div class="card" style="border-color:rgba(239,68,68,0.45);margin-bottom:8px;">
            <div class="row-between" style="margin-bottom:6px;gap:6px;">
                <div style="min-width:0;">
                    <h3 style="color:#dc2626;">🐉 ${boss.name}</h3>
                    <div class="hv-pve-muted" style="font-size:11px;">${boss.title}</div>
                    <div style="font-size:11.5px;color:#b45309;font-weight:900;margin-top:2px;">❤️ HP: ${fmtNum(boss.bossHp)}</div>
                </div>
                <span class="timer-badge" style="white-space:nowrap;flex-shrink:0;">Lượt: ${remainBoss}/${boss.maxDailyAttempts}</span>
            </div>
            <div class="detail-stats-grid">
                <div class="stat-chip"><span style="white-space:nowrap;">🔥 ST hôm nay</span><strong style="color:#facc15;">${fmtNum(boss.dailyDamage)}</strong></div>
                <div class="stat-chip"><span style="white-space:nowrap;">🏆 Kỷ lục trận</span><strong style="color:#38bdf8;">${fmtNum(boss.bestDamage)}</strong></div>
            </div>
            <button class="btn btn-danger" id="btnFightBoss" style="width:100%;" ${remainBoss === 0 ? 'disabled' : ''}>
                ${remainBoss === 0 ? 'Đã hết lượt Săn Boss hôm nay' : '⚔️ Khiêu Chiến Boss'}
            </button>
        </div>
        <div class="card">
            <div class="sub-label">Mốc Thưởng Tổng Sát Thương Ngày</div>
            ${boss.milestones.map(m => `
                <div class="milestone-row">
                    <div>
                        <strong style="color:#b45309;">Mốc ${fmtNum(m.damageThreshold)} ST</strong>
                        <div class="hv-pve-muted" style="font-size:10.5px;">
                            ${fmtNum(m.gold)}🪙 • ${m.gems}💎${m.tickets > 0 ? ` • ${m.tickets}🎫` : ''}${m.bonusItemName ? ` • 🎁 ${m.bonusItemName}` : ''}
                        </div>
                    </div>
                    <button class="btn ${m.claimed ? 'btn-secondary' : (m.reached ? 'btn-gold' : 'btn-secondary')} btn-xs btn-boss-claim"
                            data-idx="${m.index}" ${!m.reached || m.claimed ? 'disabled' : ''}>
                        ${m.claimed ? 'Đã nhận' : (m.reached ? 'Nhận' : 'Chưa đạt')}
                    </button>
                </div>
            `).join('')}
        </div>
    `;
    if (remainBoss > 0) {
        document.getElementById('btnFightBoss').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.battleWorldBoss();
                launchArenaReport(res.report, {
                    mode: 'boss',
                    damageDealt: res.damageDealt,
                    dailyTotalDamage: res.dailyTotalDamage
                });
            } catch (e) { showToast(e.message, true); }
        });
    }
    bossBox.querySelectorAll('.btn-boss-claim').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.claimBossMilestone(Number(btn.dataset.idx));
                showToast(`Đã nhận mốc Boss: +${fmtNum(res.gold)}🪙, +${res.gems}💎${res.chestItemName ? ', +1 ' + res.chestItemName : ''}`);
                await refreshState();
                await refreshPveOverview();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

export {
    refreshPveOverview, switchPveSubTab
};
