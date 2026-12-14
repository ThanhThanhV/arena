// Module app/social.js — Epic 8: modal Đấu Trường PvP & Bang Hội

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { dockScreen, updateNotificationBadges } from './shell.js';
import { battleRenderer, launchArenaReport } from './battle.js';
import { openComicConfirmModal } from './awaken-modals.js';
import { renderShopOfferList } from './bag-shop.js';
import { openChat, openGuildMembers, openPlayerCard } from './social-hub.js';


// ============================================================
// Epic 8: PvP Arena & Guild Modals
// ============================================================
async function openPvpModal() {
    state.pvpData = await GameApi.getArenaOverview();
    const rawDef = state.pvpData.defenseSlotHeroIds || [];
    state.pvpDefenseDraft = Array.from({ length: 5 }, (_, i) => rawDef[i] ?? null);
    renderPvpModal();
    dockScreen('pvp');
}

function renderPvpModal() {
    const pvp = state.pvpData;
    if (!pvp) return;
    updateNotificationBadges();

    document.getElementById('pvpBalanceStrip').innerHTML = `
        <div class="stat-chip"><span>🏅 ${pvp.rankTierName}</span><strong>#${pvp.playerRank} (${fmtNum(pvp.rating)})</strong></div>
        <div class="stat-chip" title="Xu Đấu Trường: ${fmtNum(pvp.arenaCoins)}"><span>🏆 Xu ĐT</span><strong>${fmtCompact(pvp.arenaCoins)}</strong></div>
        <div class="stat-chip"><span>⚔️ Lượt hôm nay</span><strong>${pvp.dailyAttemptsUsed}/${pvp.dailyAttemptsLimit}</strong></div>
    `;

    const dailyBtn = document.getElementById('btnClaimArenaDaily');
    dailyBtn.disabled = pvp.dailyRewardClaimed;
    dailyBtn.textContent = pvp.dailyRewardClaimed
        ? '✅ Đã nhận thưởng ngày'
        : `🎁 Thưởng (+${pvp.dailyRewardCoins}🏆 +${pvp.dailyRewardGems}💎)`;

    document.querySelectorAll('[data-pvptab]').forEach(b => b.classList.toggle('active', b.dataset.pvptab === state.pvpTab));
    const body = document.getElementById('pvpModalBody');

    if (state.pvpTab === 'opponents') {
        // Epic 12 / BL-58 — bố cục theo ảnh gốc: danh sách 3 đối thủ có avatar, nút xanh "Khiêu chiến miễn phí",
        // vé khiêu chiến (+), "Bỏ qua chiến đấu" (mở sau 10 trận), "Làm mới", Rương Mùa Đấu + đếm ngược kết thúc mùa.
        const freeLeft = Math.max(0, pvp.dailyAttemptsLimit - pvp.dailyAttemptsUsed);
        const canFight = freeLeft > 0 || pvp.challengeTickets > 0;
        const avatar = (key) => {
            const img = key ? (assetLoader.getHeroAvatar(key) || assetLoader.getHeroImage?.(key)) : null;
            return `<span class="hv-pvp-ava">${img ? `<img src="${img.src}" alt="">` : '👤'}</span>`;
        };
        const s = Math.max(0, Math.round(pvp.seasonEndsInSeconds || 0));
        const seasonLeft = `${Math.floor(s / 3600)}:${String(Math.floor((s % 3600) / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
        const chests = pvp.seasonChests || [];
        const maxNeed = chests.length ? chests[chests.length - 1].battlesRequired : 1;
        body.innerHTML = `
            <div class="hv-pvp-topline">
                <span>Xếp hạng: <b>${pvp.playerRank}</b></span>
                <span>Điểm: <b>${fmtNum(pvp.rating)}</b></span>
                <span class="hv-pvp-tickets" title="Vé Khiêu Chiến (dùng khi hết ${pvp.dailyAttemptsLimit} lượt miễn phí)">🎫 <b>${pvp.challengeTickets}</b>
                    <button type="button" class="hv-pvp-plus" id="btnPvpBuyTicket" title="Mua 1 Vé Khiêu Chiến (${pvp.challengeTicketGemCost}💎)">+</button></span>
            </div>
            <div class="hv-pvp-list">
                ${pvp.opponents.map(o => `
                    <div class="hv-pvp-opp${o.realPlayer ? ' real' : ''}">
                        ${avatar((o.heroAssetKeys || [])[0])}
                        <div class="hv-pvp-opp-info">
                            <strong>${o.realPlayer ? `<button type="button" class="hv-pvp-real" data-pcard="${o.playerId}" title="Xem thông tin người chơi">${escapeHtml(o.name)}</button> <em class="hv-pvp-real-tag">ID ${o.playerId}</em>` : escapeHtml(o.name)}</strong>
                            <small>Điểm: <b>${fmtNum(o.rating)}</b></small>
                            <small>Lực chiến <b class="lc">${fmtNum(o.combatPower)}</b></small>
                        </div>
                        <button type="button" class="hv-pvp-fight btn-pvp-challenge" data-idx="${o.index}" ${canFight ? '' : 'disabled'}>
                            ${freeLeft > 0 ? 'Khiêu chiến<br>miễn phí' : 'Khiêu chiến<br>🎫 1'}
                        </button>
                    </div>`).join('')}
            </div>
            <div class="hv-pvp-tools">
                <label class="hv-pvp-skip ${pvp.skipUnlocked ? '' : 'locked'}" title="${pvp.skipUnlocked ? '' : 'Mở sau 10 lần khiêu chiến'}">
                    <input type="checkbox" id="chkPvpSkip" ${state.pvpSkipBattle && pvp.skipUnlocked ? 'checked' : ''} ${pvp.skipUnlocked ? '' : 'disabled'}> Bỏ qua chiến đấu
                </label>
                <button type="button" class="hv-upg-btn yellow" id="btnPvpRefresh">Làm mới</button>
            </div>
            <div class="hv-pvp-season">
                <div class="hv-pvp-season-head"><span>🏆 Rương Mùa Đấu</span><span>Kết thúc: <b>${seasonLeft}</b></span></div>
                <div class="hv-pvp-season-track">
                    <div class="hv-pvp-season-fill" style="width:${Math.min(100, Math.round((pvp.seasonBattles / maxNeed) * 100))}%"></div>
                    ${chests.map(c => `
                        <button type="button" class="hv-pvp-chest ${c.claimed ? 'claimed' : ''} ${c.claimable ? 'ready' : ''}" data-chest="${c.index}"
                                style="left:${Math.round((c.battlesRequired / maxNeed) * 100)}%"
                                title="${c.battlesRequired} trận: +${c.gems}💎 +${c.arenaCoins}🏆">
                            <span>${c.claimed ? '✅' : '🎁'}</span><small>${c.battlesRequired}</small>
                        </button>`).join('')}
                </div>
                <div class="hv-pvp-season-note">Đã đấu <b>${pvp.seasonBattles}</b> trận mùa này • Thắng/Thua: ${pvp.wins}W / ${pvp.losses}L • Miễn phí còn ${freeLeft}/${pvp.dailyAttemptsLimit}</div>
            </div>
        `;
        const skipChk = document.getElementById('chkPvpSkip');
        if (skipChk) skipChk.onchange = () => { state.pvpSkipBattle = skipChk.checked; };
        document.getElementById('btnPvpRefresh').onclick = () => withActionLock(async () => {
            try { state.pvpData = await GameApi.refreshArenaOpponents(); renderPvpModal(); } catch (e) { showToast(e.message, true); }
        });
        document.getElementById('btnPvpBuyTicket').onclick = () => withActionLock(async () => {
            try {
                state.pvpData = await GameApi.buyArenaTickets(1);
                await refreshState();
                renderPvpModal();
                showToast(`Đã mua 1 Vé Khiêu Chiến (−${pvp.challengeTicketGemCost}💎)`);
            } catch (e) { showToast(e.message, true); }
        });
        body.querySelectorAll('.hv-pvp-chest.ready').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    state.pvpData = await GameApi.claimArenaSeasonChest(Number(btn.dataset.chest));
                    await refreshState();
                    renderPvpModal();
                    showToast('Đã nhận Rương Mùa Đấu!');
                } catch (e) { showToast(e.message, true); }
            });
        });
        body.querySelectorAll('[data-pcard]').forEach(b => { b.onclick = () => openPlayerCard(Number(b.dataset.pcard)); });
        body.querySelectorAll('.btn-pvp-challenge').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.challengeArenaOpponent(Number(btn.dataset.idx));
                    launchArenaReport(res.report, {
                        mode: 'arena',
                        opponentName: res.opponentName,
                        oldRating: res.oldRating,
                        newRating: res.newRating,
                        ratingDelta: res.ratingDelta
                    });
                    // Bản gốc: sau 10 trận có thể "Bỏ qua chiến đấu" để xem ngay kết quả
                    if (state.pvpSkipBattle && pvp.skipUnlocked) battleRenderer?.skipToEnd();
                } catch (e) { showToast(e.message, true); }
            });
        });
    } else if (state.pvpTab === 'history') {
        const hist = pvp.history || [];
        body.innerHTML = hist.length ? `
            <div class="sub-label">10 trận gần nhất</div>
            ${hist.map(h => `
                <div class="rank-row">
                    <div>
                        <strong style="color:${h.victory ? '#4ade80' : '#f87171'};">${h.victory ? 'Thắng' : 'Thua'}</strong> vs ${escapeHtml(h.opponentName)}
                        <div style="font-size:10px;color:#94a3b8;">${new Date(h.epochSeconds * 1000).toLocaleString('vi-VN')}</div>
                    </div>
                    <strong style="color:${h.ratingDelta >= 0 ? '#4ade80' : '#f87171'};">${h.ratingDelta >= 0 ? '+' : ''}${h.ratingDelta}</strong>
                </div>`).join('')}`
            : '<div class="hv-shop-empty">Chưa có trận đấu nào.</div>';
    } else if (state.pvpTab === 'defense') {
        const heroes = state.data?.heroes || [];
        const usedIds = new Set(state.pvpDefenseDraft.filter(Boolean));
        const activePat = (state.data?.formationPatterns || []).find(p => p.code === state.data?.profile?.formationPattern)
            || state.data?.formationPatterns?.[0];
        const activeCells = activePat?.activeCells || [0, 2, 4, 6, 8];
        const colLabels = ['Hàng Trước', 'Hàng Giữa', 'Hàng Sau'];
        const slotLabels = Array.from({ length: 5 }, (_, i) => colLabels[Math.floor((activeCells[i] ?? i) / 3)] || 'Đội Hình');
        body.innerHTML = `
            <div class="sub-label">Đội hình Thủ Thành (Lực chiến thủ hiện tại: <strong style="color:#facc15;">${fmtNum(pvp.defensePower)}</strong>)</div>
            <div class="defense-slot-grid">
                ${slotLabels.map((lbl, idx) => {
                    const curId = state.pvpDefenseDraft[idx];
                    const opts = `<option value="">-- Trống --</option>` + heroes.map(h => {
                        const disabled = curId !== h.id && usedIds.has(h.id) ? 'disabled' : '';
                        const sel = curId === h.id ? 'selected' : '';
                        return `<option value="${h.id}" ${sel} ${disabled}>${h.roleIcon} ${h.name} (Lv.${h.level})</option>`;
                    }).join('');
                    return `
                        <div class="hv-def-slot-box">
                            <div class="hv-def-slot-lbl">Ô ${idx + 1}: ${lbl}</div>
                            <select class="fodder-select pvp-def-select" data-slot="${idx}">${opts}</select>
                        </div>
                    `;
                }).join('')}
            </div>
            <div style="display:flex;gap:8px;justify-content:flex-end;margin-top:8px;">
                <button class="btn btn-secondary btn-sm" id="btnCopyActiveDef">📋 Chép Đội Hình Chính</button>
                <button class="btn btn-gold btn-sm" id="btnSavePvpDef">💾 Lưu Thủ Thành</button>
            </div>
        `;
        body.querySelectorAll('.pvp-def-select').forEach(sel => {
            sel.onchange = () => {
                const slot = Number(sel.dataset.slot);
                state.pvpDefenseDraft[slot] = sel.value ? Number(sel.value) : null;
                renderPvpModal();
            };
        });
        document.getElementById('btnCopyActiveDef').onclick = () => {
            const copied = new Array(5).fill(null);
            for (const s of (state.data.formationSlots || [])) {
                if (s.slotIndex >= 0 && s.slotIndex < 5) {
                    copied[s.slotIndex] = s.heroInstanceId || null;
                }
            }
            state.pvpDefenseDraft = copied;
            renderPvpModal();
        };
        document.getElementById('btnSavePvpDef').onclick = () => withActionLock(async () => {
            try {
                state.pvpData = await GameApi.updateArenaDefense(state.pvpDefenseDraft);
                const rawDef = state.pvpData.defenseSlotHeroIds || [];
                state.pvpDefenseDraft = Array.from({ length: 5 }, (_, i) => rawDef[i] ?? null);
                renderPvpModal();
                showToast('Đã lưu đội hình Thủ Thành Đấu Trường!');
            } catch (e) { showToast(e.message, true); }
        });
    } else if (state.pvpTab === 'leaderboard') {
        body.innerHTML = `
            <div class="sub-label">Bảng Xếp Hạng Đấu Trường (Cao nhất: ${fmtNum(pvp.peakRating)} điểm)</div>
            ${pvp.leaderboard.map(e => `
                <div class="rank-row${e.isPlayer ? ' is-player' : ''}">
                    <div>
                        <strong style="color:${e.rank <= 3 ? '#facc15' : '#e2e8f0'};">#${e.rank} ${escapeHtml(e.name)}</strong>
                        <div style="font-size:10px;color:#94a3b8;">${escapeHtml(e.title)} • LC ${fmtNum(e.combatPower)}</div>
                    </div>
                    <strong style="color:#38bdf8;">${fmtNum(e.rating)} đ</strong>
                </div>
            `).join('')}
        `;
    } else if (state.pvpTab === 'shop') {
        renderShopOfferList(body, pvp.shopOffers, 'btn-buy-pvp-offer');
        body.querySelectorAll('.btn-buy-pvp-offer').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.buyArenaShopOffer(btn.dataset.code);
                    showToast(res.message);
                    await refreshState();
                    state.pvpData = await GameApi.getArenaOverview();
                    renderPvpModal();
                } catch (e) { showToast(e.message, true); }
            });
        });
    }
}

async function openGuildModal() {
    state.guildData = await GameApi.getGuildOverview();
    renderGuildModal();
    dockScreen('guild'); // Epic 11 / BL-53: Bang Hội là màn có thanh trên + thanh dưới như bản gốc
}

function renderGuildModal() {
    const gData = state.guildData;
    if (!gData) return;
    updateNotificationBadges();

    const guildCoinsEl = document.getElementById('guildCoinsBadge');
    guildCoinsEl.textContent = fmtCompact(gData.guildCoins);
    guildCoinsEl.title = `Xu Bang Hội: ${fmtNum(gData.guildCoins)}`;
    document.querySelectorAll('[data-guildtab]').forEach(b => b.classList.toggle('active', b.dataset.guildtab === state.guildTab));
    const body = document.getElementById('guildModalBody');

    if (state.guildTab === 'hall') {
        if (gData.inGuild && gData.currentGuild) {
            const g = gData.currentGuild;
            const m = gData.memberStatus;
            const expPct = Math.min(100, Math.round((g.exp / Math.max(1, g.nextLevelExp)) * 100));
            const donateLeft = m.dailyDonateLimit - m.donationsUsedToday;
            body.innerHTML = `
                <div class="stat-chip" style="display:block;padding:10px;margin-bottom:10px;">
                    <div class="row-between">
                        <strong style="font-size:15px;color:#ffffff;">${escapeHtml(g.bannerIcon)} ${escapeHtml(g.name)} <span style="color:#fde68a;">(Lv.${g.level})</span></strong>
                        <span style="font-size:11px;color:#bae6fd;font-weight:800;">${escapeHtml(m.roleTitle)} • ${g.memberCount}/${g.maxMembers} TV</span>
                    </div>
                    <div style="font-size:11.5px;color:rgba(241,245,249,0.94);margin:5px 0;font-style:italic;">"${escapeHtml(g.notice)}"</div>
                    <div style="font-size:10.5px;color:rgba(226,232,240,0.9);">EXP Bang: ${fmtNum(g.exp)} / ${fmtNum(g.nextLevelExp)} (${expPct}%) • Cống hiến của bạn: <strong style="color:#fef08a;">${fmtNum(m.totalContribution)}</strong></div>
                </div>
                <button class="btn btn-gold btn-sm" id="btnGuildCheckIn" style="width:100%;margin-bottom:6px;" ${m.checkedInToday ? 'disabled' : ''}>
                    ${m.checkedInToday ? '✅ Đã Điểm Danh Hôm Nay' : '📅 Điểm Danh Bang (+60 Xu Bang 🏅)'}
                </button>
                <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px;margin-bottom:10px;">
                    <button class="btn btn-primary btn-sm" id="btnDonateGold" ${donateLeft <= 0 ? 'disabled' : ''}>
                        🪙 Góp ${fmtNum(m.goldDonateCost)} (+80🏅)
                    </button>
                    <button class="btn btn-primary btn-sm" id="btnDonateGem" ${donateLeft <= 0 ? 'disabled' : ''}>
                        💎 Góp ${fmtNum(m.gemDonateCost)} (+150🏅)
                    </button>
                </div>
                <div style="font-size:11px;color:#94a3b8;margin-bottom:10px;">Lượt Cống Hiến hôm nay còn: <strong>${donateLeft}/${m.dailyDonateLimit}</strong></div>
                <div style="display:flex;justify-content:space-between;gap:6px;">
                    <span style="display:flex;gap:6px;">
                        <button class="btn btn-primary btn-xs" id="btnGuildMembers">👥 Thành viên</button>
                        <button class="btn btn-primary btn-xs" id="btnGuildChat">💬 Chat bang</button>
                    </span>
                    <button class="btn btn-secondary btn-xs" id="btnLeaveGuild">🚪 Rời Bang Hội</button>
                </div>
            `;
            document.getElementById('btnGuildMembers').onclick = () => openGuildMembers();
            document.getElementById('btnGuildChat').onclick = () => openChat('GUILD');
            document.getElementById('btnGuildCheckIn').onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.guildCheckIn();
                    showToast(res.message);
                    state.guildData = await GameApi.getGuildOverview();
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
            document.getElementById('btnDonateGold').onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.guildDonate('GOLD');
                    showToast(res.message);
                    await refreshState();
                    state.guildData = await GameApi.getGuildOverview();
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
            document.getElementById('btnDonateGem').onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.guildDonate('GEMS');
                    showToast(res.message);
                    await refreshState();
                    state.guildData = await GameApi.getGuildOverview();
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
            document.getElementById('btnLeaveGuild').onclick = () => withActionLock(async () => {
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Xác nhận',
                    ribbonAccent: 'Rời Bang',
                    sectionTitle: 'Rời khỏi Bang Hội',
                    icon: '🚪',
                    iconBg: 'linear-gradient(180deg,#fecaca,#ef4444)',
                    title: gData.guild?.name || 'Bang Hội hiện tại',
                    desc: 'Bạn có chắc chắn muốn rời khỏi Bang Hội này không?',
                    note: 'Bạn sẽ không thể đánh Boss Bang hoặc điểm danh Bang cho đến khi gia nhập Bang Hội mới.',
                    cancelLabel: 'Ở lại',
                    confirmLabel: 'Rời Bang',
                    confirmTone: 'red'
                });
                if (!ok) return;
                try {
                    state.guildData = await GameApi.leaveGuild();
                    showToast('Đã rời Bang Hội.');
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
        } else {
            body.innerHTML = `
                <div class="sub-label">Thành Lập Bang Hội Mới (Phí: ${fmtNum(gData.createCostGold)} 🪙)</div>
                <div class="hv-guild-form-box">
                    <input id="inpGuildName" class="guild-input" maxlength="30" placeholder="Nhập tên Bang Hội (2–30 ký tự)..." />
                    <input id="inpGuildNotice" class="guild-input" maxlength="120" placeholder="Khẩu hiệu Bang Hội (tùy chọn)..." />
                    <button class="btn btn-gold btn-sm" id="btnCreateGuild" style="width:100%;">🏰 Lập Bang (${fmtNum(gData.createCostGold)} 🪙)</button>
                </div>
                <div class="sub-label">Danh Sách Bang Hội Hiện Có</div>
                ${gData.directory.map(g => `
                    <div class="offer-card">
                        <div>
                            <strong style="font-size:13px;">${escapeHtml(g.bannerIcon)} ${escapeHtml(g.name)} (Lv.${g.level})</strong>
                            <div style="font-size:11px;color:#94a3b8;">${g.memberCount}/${g.maxMembers} thành viên • Boss Cấp ${g.bossStage}</div>
                            <div style="font-size:10px;color:#cbd5e1;">${escapeHtml(g.notice)}</div>
                        </div>
                        <button class="btn btn-primary btn-sm btn-join-guild" data-id="${g.id}">Gia Nhập</button>
                    </div>
                `).join('')}
            `;
            document.getElementById('btnCreateGuild').onclick = () => withActionLock(async () => {
                try {
                    const name = document.getElementById('inpGuildName').value;
                    const notice = document.getElementById('inpGuildNotice').value;
                    state.guildData = await GameApi.createGuild(name, '⚔️', notice);
                    await refreshState();
                    renderGuildModal();
                    showToast('Thành lập Bang Hội thành công!');
                } catch (e) { showToast(e.message, true); }
            });
            body.querySelectorAll('.btn-join-guild').forEach(btn => {
                btn.onclick = () => withActionLock(async () => {
                    try {
                        state.guildData = await GameApi.joinGuild(Number(btn.dataset.id));
                        renderGuildModal();
                        showToast('Gia nhập Bang Hội thành công!');
                    } catch (e) { showToast(e.message, true); }
                });
            });
        }
    } else if (state.guildTab === 'boss') {
        if (!gData.inGuild || !gData.currentGuild) {
            body.innerHTML = `<div style="text-align:center;padding:20px;color:#94a3b8;font-size:12px;">Hãy gia nhập hoặc lập Bang Hội ở tab <strong>Đại Sảnh</strong> để khiêu chiến Boss Bang!</div>`;
        } else {
            const g = gData.currentGuild;
            const m = gData.memberStatus;
            const hpPct = Math.max(0, Math.min(100, Math.round((g.bossCurrentHp / Math.max(1, g.bossMaxHp)) * 100)));
            const left = m.dailyBossLimit - m.bossAttemptsUsedToday;
            body.innerHTML = `
                <div class="hv-guild-boss-card">
                    <div class="row-between">
                        <strong style="font-size:14px;color:#b91c1c;">🐉 Boss Bang Hội — Cấp ${g.bossStage}</strong>
                        <span style="font-size:11px;color:#b45309;font-weight:900;">Lượt hôm nay: ${m.bossAttemptsUsedToday}/${m.dailyBossLimit}</span>
                    </div>
                    <div class="guild-hp-track"><div class="guild-hp-fill" style="width:${hpPct}%;"></div></div>
                    <div style="font-size:11.5px;color:#1e293b;font-weight:700;">HP chung toàn Bang: <strong>${fmtNum(g.bossCurrentHp)} / ${fmtNum(g.bossMaxHp)}</strong> (${hpPct}%)</div>
                    <div style="font-size:11px;color:#475569;margin-top:6px;">Thưởng mỗi trận: 🪙 2.000 • 📘 1.200 EXP • 🏅 80–140 Xu Bang • Kết liễu: +150 🏅 &amp; +150 💎!</div>
                    <button class="btn btn-primary btn-sm" id="btnBattleGuildBoss" style="width:100%;margin-top:10px;" ${left <= 0 ? 'disabled' : ''}>
                        ⚔️ Khiêu Chiến Boss Bang (${left} lượt còn lại)
                    </button>
                </div>
            `;
            document.getElementById('btnBattleGuildBoss').onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.battleGuildBoss();
                    launchArenaReport(res.report, {
                        mode: 'guild_boss',
                        bossStage: res.bossStage,
                        damageDealt: res.damageDealt,
                        bossDefeated: res.bossDefeated,
                        bossHpRemaining: res.bossHpRemaining,
                        bossMaxHp: res.bossMaxHp
                    });
                } catch (e) { showToast(e.message, true); }
            });
        }
    } else if (state.guildTab === 'tech') {
        body.innerHTML = `
            <div class="sub-label">Kỹ Năng Bang Hội (Cộng chỉ số vĩnh viễn theo vai trò tướng)</div>
            ${gData.techs.map(t => `
                <div class="tech-card">
                    <div>
                        <strong style="font-size:13px;">${t.icon} ${t.roleName} <span style="color:#facc15;">(Lv.${t.level}/${t.maxLevel})</span></strong>
                        <div style="font-size:11px;color:#4ade80;margin-top:2px;">Hiệu ứng: ${t.bonusSummary}</div>
                    </div>
                    <button class="btn ${t.canUpgrade ? 'btn-gold' : 'btn-secondary'} btn-sm btn-up-tech" data-role="${t.role}" ${t.level >= t.maxLevel || !t.canUpgrade ? 'disabled' : ''}>
                        ${t.level >= t.maxLevel ? 'Tối Đa' : `Nâng (${fmtNum(t.upgradeCostCoins)} 🏅)`}
                    </button>
                </div>
            `).join('')}
        `;
        body.querySelectorAll('.btn-up-tech').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    state.guildData = await GameApi.upgradeGuildTech(btn.dataset.role);
                    await refreshState();
                    renderGuildModal();
                    showToast('Đã nâng cấp Kỹ Năng Bang Hội!');
                } catch (e) { showToast(e.message, true); }
            });
        });
    } else if (state.guildTab === 'shop') {
        renderShopOfferList(body, gData.shopOffers, 'btn-buy-guild-offer');
        body.querySelectorAll('.btn-buy-guild-offer').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.buyGuildShopOffer(btn.dataset.code);
                    showToast(res.message);
                    await refreshState();
                    state.guildData = await GameApi.getGuildOverview();
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
        });
    }
}

export {
    openPvpModal, renderPvpModal, openGuildModal, renderGuildModal
};
