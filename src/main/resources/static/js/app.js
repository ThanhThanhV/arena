import { GameApi } from './api.js';
import { AssetLoader } from './asset-loader.js';
import { BattleCanvasRenderer } from './battle-canvas.js';

const state = {
    data: null,
    activeTab: 'lobby',
    heroSubTab: 'heroes',
    pveSubTab: 'campaign',
    shopTab: 'general',
    inventoryTab: 'items',
    selectedEquipId: null,
    selectedInvItemCode: null,
    heroFactionFilter: 'ALL',
    codexFactionFilter: 'ALL',
    equipSlotFilter: 'ALL',
    selectedHeroId: null,
    selectedCodexCode: null,
    heroModalTab: 'stats',
    codexModalTab: 'stats',
    codexStatMode: 'max',
    pickerSlotType: null,
    draftPattern: 'BALANCED',
    draftSlots: new Array(5).fill(null),
    formationDirty: false,
    actionBusy: false,
    selectedSlotIndex: 0,
    afkLoadedAt: Date.now(),
    currentBattleStage: null,
    battleContext: null,
    pveData: null,
    inventoryData: null,
    shopData: null,
    pvpTab: 'opponents',
    pvpData: null,
    pvpDefenseDraft: new Array(5).fill(null),
    guildTab: 'hall',
    guildData: null,
    authStatus: null,
    questTab: 'daily',
    questData: null,
    welfareTab: 'newbie',
    welfareData: null,
    accountMode: 'login',
    speedMultiplier: 1,
    lastReport: null
};

const assetLoader = new AssetLoader();
let battleRenderer = null;
let heroPreviewRenderer = null;

function closeHeroModal() {
    state.selectedHeroId = null;
    state.selectedCodexCode = null;
    state.pickerSlotType = null;
    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;
    document.getElementById('heroModal').style.display = 'none';
}

function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
}

function fmtCompact(n) {
    const val = Number(n || 0);
    const abs = Math.abs(val);
    if (abs >= 1e12) return `${(val / 1e12).toFixed(2).replace(/\.?0+$/, '')}T`;
    if (abs >= 1e9) return `${(val / 1e9).toFixed(2).replace(/\.?0+$/, '')}B`;
    if (abs >= 1e6) return `${(val / 1e6).toFixed(2).replace(/\.?0+$/, '')}M`;
    if (abs >= 100_000) return `${(val / 1e3).toFixed(1).replace(/\.0$/, '')}K`;
    return fmtNum(val);
}

function escapeHtml(value) {
    return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function fmtDuration(sec) {
    const s = Math.max(0, Math.floor(sec));
    const h = String(Math.floor(s / 3600)).padStart(2, '0');
    const m = String(Math.floor((s % 3600) / 60)).padStart(2, '0');
    const ss = String(s % 60).padStart(2, '0');
    return `${h}:${m}:${ss}`;
}

function showToast(message, isError = false) {
    const container = document.getElementById('toastContainer');
    const el = document.createElement('div');
    el.className = `toast${isError ? ' error' : ''}`;
    el.textContent = message;
    container.appendChild(el);
    setTimeout(() => el.remove(), 3200);
}

function heroAvatarHtml(hero, size = 54) {
    const img = assetLoader.getHeroImage(hero.assetKey);
    if (img) {
        return `<div class="hero-avatar" style="width:${size}px;height:${size}px;"><img src="${img.src}" alt="${hero.name}"></div>`;
    }
    const initials = hero.name.slice(0, 2).toUpperCase();
    return `<div class="hero-avatar" style="width:${size}px;height:${size}px;background:linear-gradient(135deg,${hero.primaryColor},${hero.accentColor});">${initials}</div>`;
}

function findHero(id) {
    return state.data?.heroes.find(h => h.id === id) || null;
}

function formatEqStats(eq) {
    const parts = [];
    if (eq.hpBonus > 0) parts.push(`+${fmtNum(eq.hpBonus)} HP`);
    if (eq.atkBonus > 0) parts.push(`+${fmtNum(eq.atkBonus)} Công`);
    if (eq.defBonus > 0) parts.push(`+${fmtNum(eq.defBonus)} Thủ`);
    if (eq.spdBonus > 0) parts.push(`+${eq.spdBonus} Tốc`);
    if (eq.critBonus > 0) parts.push(`+${Math.round(eq.critBonus * 100)}% Bạo`);
    return parts.join(' • ');
}

async function withActionLock(fn) {
    if (state.actionBusy) {
        return;
    }
    state.actionBusy = true;
    try {
        await fn();
    } finally {
        state.actionBusy = false;
    }
}

async function refreshState() {
    state.data = await GameApi.getState();
    state.afkLoadedAt = Date.now();
    if (!state.formationDirty) {
        state.draftPattern = state.data.profile.formationPattern;
        const rawSlots = state.data.formationSlots || [];
        state.draftSlots = Array.from({ length: 5 }, (_, i) => rawSlots.find(s => s.slotIndex === i)?.heroInstanceId ?? null);
    } else {
        const validIds = new Set(state.data.heroes.map(h => h.id));
        state.draftSlots = Array.from({ length: 5 }, (_, i) => {
            const id = state.draftSlots[i];
            return id && validIds.has(id) ? id : null;
        });
    }
    renderAll();
}

function renderAll() {
    if (!state.data) return;
    renderHeader();
    renderLobby();
    renderHeroes();
    renderCodex();
    renderArtifacts();
    renderFormation();
    renderSummon();
    renderStages();
    if (document.getElementById('inventoryModal')?.style.display === 'flex' && state.inventoryData) {
        renderInventoryModal();
    }
    if (state.selectedHeroId) {
        const h = findHero(state.selectedHeroId);
        if (h) {
            renderHeroModal(h);
        } else {
            closeHeroModal();
        }
    } else if (state.selectedCodexCode) {
        const entry = (state.data.codex || []).find(c => c.templateCode === state.selectedCodexCode);
        if (entry) {
            renderCodexModal(entry);
        } else {
            closeHeroModal();
        }
    }
    updateNotificationBadges();
}

function updateNotificationBadges() {
    const setVisible = (id, show) => {
        const el = document.getElementById(id);
        if (el) el.style.display = show ? '' : 'none';
    };

    const tickets = Number(state.data?.profile?.summonTickets || 0);
    setVisible('badgeNavSummon', tickets >= 1);

    const hasStarUpReady = Boolean(state.data?.heroes?.some(h => (h.shards || 0) >= 50));
    const hasCodexClaimable = Boolean(state.data?.codex?.some(c => c.canClaimReward));
    setVisible('badgeCodexTab', hasCodexClaimable);
    setVisible('badgeNavHeroes', hasStarUpReady || hasCodexClaimable);

    const q = state.questData;
    const questBadge = document.getElementById('badgeQuests');
    if (questBadge) {
        const claimable = q
            ? [...(q.daily || []), ...(q.weekly || []), ...(q.achievements || [])]
                .filter(i => i.completed && !i.claimed).length
            : 0;
        if (claimable > 0) {
            questBadge.textContent = claimable > 9 ? '9+' : String(claimable);
            questBadge.style.display = 'inline-flex';
        } else {
            questBadge.style.display = 'none';
        }
    }

    const w = state.welfareData;
    const welfareReady = Boolean(w && (
        (w.canCheckInToday && (w.loginDaysClaimed || 0) < 7)
        || (w.vipTiers || []).some(t => t.unlocked && !t.giftClaimed)
    ));
    setVisible('badgeWelfare', welfareReady);

    const pvpReady = Boolean(state.pvpData && !state.pvpData.dailyRewardClaimed);
    setVisible('badgePvp', pvpReady);

    const guildReady = Boolean(
        state.guildData && state.guildData.inGuild && state.guildData.memberStatus
        && !state.guildData.memberStatus.checkedInToday
    );
    setVisible('badgeGuild', guildReady);
}

async function refreshNotificationBadges() {
    const tasks = [
        GameApi.getQuestsOverview().then(res => { state.questData = res; }),
        GameApi.getWelfareOverview().then(res => { state.welfareData = res; })
    ];
    if (state.authStatus?.authenticated) {
        tasks.push(GameApi.getArenaOverview().then(res => { state.pvpData = res; }));
        tasks.push(GameApi.getGuildOverview().then(res => { state.guildData = res; }));
    }
    await Promise.allSettled(tasks);
    updateNotificationBadges();
}

function renderHeader() {
    const p = state.data.profile;
    document.getElementById('playerName').textContent = p.username;
    document.getElementById('playerLevelBadge').textContent = `Lv.${p.playerLevel}`;
    const powerEl = document.getElementById('totalPowerText');
    powerEl.textContent = fmtCompact(state.data.totalTeamPower);
    powerEl.title = fmtNum(state.data.totalTeamPower);

    const setRes = (id, label, val) => {
        const el = document.getElementById(id);
        el.textContent = fmtCompact(val);
        if (el.parentElement) {
            el.parentElement.title = `${label}: ${fmtNum(val)}`;
        }
    };
    setRes('resGold', 'Vàng', p.gold);
    setRes('resExp', 'EXP Tướng', p.heroExp);
    setRes('resStones', 'Đá Tiến Bậc', p.breakthroughStones);
    setRes('resGems', 'Kim Cương', p.gems);
    setRes('resTickets', 'Vé Chiêu Mộ', p.summonTickets);

    const soulEl = document.getElementById('soulCoinsText');
    soulEl.textContent = fmtCompact(p.soulCoins);
    soulEl.title = `Xu Linh Hồn: ${fmtNum(p.soulCoins)}`;
    document.getElementById('topVipLevel').textContent = String(p.vipLevel ?? 0);
    const accLabel = state.authStatus?.authenticated ? state.authStatus.username : 'Khách';
    document.getElementById('topAccountLabel').textContent = accLabel;
}

function renderLobby() {
    const p = state.data.profile;
    const afk = state.data.afkStatus;
    const nextStageNum = Math.min(state.data.stages.length, p.highestClearedStage + 1);
    const stage = state.data.stages.find(s => s.stageNumber === nextStageNum) || state.data.stages[0];

    const banner = document.getElementById('lobbyHeroBanner');
    if (banner && stage.backgroundKey) {
        banner.style.backgroundImage = `linear-gradient(180deg, rgba(9, 13, 27, 0.42) 0%, rgba(17, 24, 48, 0.25) 45%, rgba(7, 11, 23, 0.92) 100%), url('/assets/backgrounds/${stage.backgroundKey}.jpg')`;
    }

    document.getElementById('lobbyStageTitle').textContent = stage.title;
    document.getElementById('lobbyStageSub').textContent = `Đề nghị: ${fmtCompact(stage.recommendedPower)} • AFK: ${fmtNum(Math.round(afk.goldPerMin))} 🪙/p`;
    document.getElementById('afkRateText').textContent = `Ải ${afk.currentAfkStageCode}: ${fmtNum(Math.round(afk.goldPerMin))} Vàng/p • ${fmtNum(Math.round(afk.expPerMin))} EXP/p`;
    document.getElementById('quickBattleRemain').textContent = Math.max(0, p.quickBattleMaxDaily - p.quickBattleUsedToday);

    const aura = state.data.activeAura;
    const auraEl = document.getElementById('lobbyAuraBanner');
    auraEl.innerHTML = `✨ <strong>${escapeHtml(aura.name)}</strong>`;
    auraEl.title = `${aura.name}: ${aura.description}`;

    // Center Showcase Hero (strongest deployed hero, fallback to strongest hero)
    const deployedHeroes = (state.data.formationSlots || [])
        .map(s => s.heroInstanceId ? findHero(s.heroInstanceId) : null)
        .filter(Boolean);
    const showcaseCandidates = deployedHeroes.length > 0 ? deployedHeroes : (state.data.heroes || []);
    const leadHero = showcaseCandidates.slice().sort((a, b) => (b.stats?.combatPower || 0) - (a.stats?.combatPower || 0))[0] || null;
    const showcaseEl = document.getElementById('lobbyShowcaseHero');
    if (showcaseEl) {
        if (leadHero) {
            const fc = leadHero.factionColor || '#38bdf8';
            showcaseEl.innerHTML = `
                <div class="showcase-pedestal" style="border-color:${fc};box-shadow:0 0 24px ${fc}55;"></div>
                <img class="showcase-sprite" src="/assets/sprites/${leadHero.assetKey}.png" alt="${escapeHtml(leadHero.name)}"
                     onerror="this.onerror=null;this.src='/assets/heroes/${leadHero.assetKey}.jpg';this.style.borderRadius='16px';this.style.height='126px';">
                <div class="showcase-caption" style="border-color:${fc}88;">
                    <span style="color:${leadHero.rarityColor}">${leadHero.stars}★</span>
                    <span>${escapeHtml(leadHero.name)}</span>
                    <span style="color:#facc15;">⚔️${fmtCompact(leadHero.stats.combatPower)}</span>
                </div>
            `;
            showcaseEl.onclick = () => {
                state.selectedCodexCode = null;
                state.selectedHeroId = leadHero.id;
                state.heroModalTab = 'stats';
                state.pickerSlotType = null;
                renderHeroModal(leadHero);
                document.getElementById('heroModal').style.display = 'flex';
            };
        } else {
            showcaseEl.innerHTML = '';
            showcaseEl.onclick = null;
        }
    }

    const strip = document.getElementById('lobbySquadStrip');
    strip.innerHTML = '';
    for (const slot of state.data.formationSlots) {
        const hero = slot.heroInstanceId ? findHero(slot.heroInstanceId) : null;
        const div = document.createElement('div');
        div.className = 'mini-slot';
        if (hero) {
            div.title = `Xem chi tiết ${hero.name}`;
            div.innerHTML = `
                <div style="display:flex;justify-content:center;margin-bottom:2px;">${heroAvatarHtml(hero, 28)}</div>
                <div style="font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(hero.name)}</div>
                <div style="color:#94a3b8;font-size:9px;">Lv.${hero.level}</div>
            `;
            div.addEventListener('click', () => {
                state.selectedCodexCode = null;
                state.selectedHeroId = hero.id;
                state.heroModalTab = 'stats';
                state.pickerSlotType = null;
                renderHeroModal(hero);
                document.getElementById('heroModal').style.display = 'flex';
            });
        } else {
            div.title = 'Xếp tướng vào đội hình';
            div.innerHTML = `<div class="dot" style="background:#334155;color:#94a3b8;width:28px;height:28px;border-radius:8px;">+</div><div style="color:#64748b;">Trống</div>`;
            div.addEventListener('click', () => switchTab('formation'));
        }
        strip.appendChild(div);
    }
    updateAfkTick();
}

function updateAfkTick() {
    if (!state.data) return;
    const afk = state.data.afkStatus;
    const extraSec = Math.floor((Date.now() - state.afkLoadedAt) / 1000);
    const elapsed = Math.min(afk.maxSeconds, afk.elapsedSeconds + extraSec);
    const mins = elapsed / 60;

    document.getElementById('afkTimerText').textContent = fmtDuration(elapsed);
    document.getElementById('afkAccruedGold').textContent = fmtNum(Math.round(afk.goldPerMin * mins));
    document.getElementById('afkAccruedExp').textContent = fmtNum(Math.round(afk.expPerMin * mins));
    document.getElementById('afkAccruedStones').textContent = fmtNum(Math.round(afk.stonesPerMin * mins));

    const claimBtn = document.getElementById('btnClaimAfk');
    if (claimBtn) {
        claimBtn.classList.toggle('btn-afk-ready', elapsed >= 300);
    }
}

function switchHeroSubTab(subTab) {
    if (subTab === 'equipment') {
        openInventoryModal('equipment').catch(e => showToast(e.message, true));
        return;
    }
    state.heroSubTab = subTab;
    document.querySelectorAll('.subtab-btn[data-herotab]').forEach(b => {
        b.classList.toggle('active', b.dataset.herotab === subTab);
    });
    document.getElementById('subtab-heroes').style.display = subTab === 'heroes' ? 'block' : 'none';
    document.getElementById('subtab-codex').style.display = subTab === 'codex' ? 'block' : 'none';
    document.getElementById('subtab-artifacts').style.display = subTab === 'artifacts' ? 'block' : 'none';
}

function renderCodex() {
    const all = state.data.codex || [];
    const ownedCount = all.filter(c => c.owned).length;
    const progressEl = document.getElementById('codexProgressText');
    if (progressEl) {
        progressEl.textContent = `${ownedCount}/${all.length}`;
    }

    const claimable = all.filter(c => c.canClaimReward);
    const totalGems = claimable.reduce((sum, c) => sum + (c.rewardGems || 0), 0);
    const claimAllBtn = document.getElementById('btnClaimAllCodex');
    if (claimAllBtn) {
        if (claimable.length > 0) {
            claimAllBtn.style.display = '';
            claimAllBtn.textContent = `🎁 Nhận hết (+${fmtNum(totalGems)} 💎)`;
        } else {
            claimAllBtn.style.display = 'none';
        }
    }

    const filtered = all.filter(c => state.codexFactionFilter === 'ALL' || c.faction === state.codexFactionFilter);
    const grid = document.getElementById('codexGrid');
    if (!grid) return;
    grid.innerHTML = '';

    for (const c of filtered) {
        const artImg = assetLoader.getHeroImage(c.assetKey);
        const starsDisplay = '★'.repeat(c.baseStars);
        let statusPill = `<span class="codex-status-pill locked">Chưa sở hữu</span>`;
        if (c.canClaimReward) {
            statusPill = `<span class="codex-status-pill claimable">🎁 +${c.rewardGems} 💎</span>`;
        } else if (c.owned) {
            statusPill = `<span class="codex-status-pill owned">✓ Đã mở</span>`;
        }

        const card = document.createElement('div');
        card.className = `hero-card${c.owned ? '' : ' codex-unowned'}`;
        card.style.borderColor = c.owned ? c.rarityColor : 'rgba(148, 163, 184, 0.28)';
        card.innerHTML = `
            <div class="hero-card-art">
                <span class="hero-lv-badge">${c.roleIcon} ${c.roleName}</span>
                <span class="hero-rarity-badge" style="color:${c.rarityColor}">${c.rarity}</span>
                ${c.canClaimReward ? '<span class="hero-card-ready-dot" title="Nhận thưởng Kim Cương Đồ Giám"></span>' : ''}
                ${artImg
                    ? `<img src="${artImg.src}" alt="${escapeHtml(c.name)}">`
                    : `<div style="width:100%;height:100%;display:grid;place-items:center;font-weight:900;font-size:24px;background:linear-gradient(135deg,${c.primaryColor},${c.accentColor});">${escapeHtml(c.name.slice(0, 2).toUpperCase())}</div>`}
                <div class="hero-card-stars">${starsDisplay}</div>
            </div>
            <div class="hero-card-body">
                <div class="hero-card-name">${escapeHtml(c.name)}</div>
                <div class="hero-card-meta">${c.factionName} • Max ${fmtCompact(c.maxStats.combatPower)}</div>
                ${statusPill}
            </div>
        `;
        card.addEventListener('click', () => {
            state.selectedHeroId = null;
            state.selectedCodexCode = c.templateCode;
            state.codexModalTab = 'stats';
            renderCodexModal(c);
            document.getElementById('heroModal').style.display = 'flex';
        });
        grid.appendChild(card);
    }
}

function renderHeroes() {
    const heroes = state.data.heroes.filter(h =>
        state.heroFactionFilter === 'ALL' || h.faction === state.heroFactionFilter
    );
    document.getElementById('heroCountText').textContent = state.data.heroes.length;

    const grid = document.getElementById('heroGrid');
    grid.innerHTML = '';
    for (const h of heroes) {
        const artImg = assetLoader.getHeroImage(h.assetKey);
        const starsDisplay = h.stars <= 5 ? '★'.repeat(h.stars) : `★×${h.stars}`;
        const canUpgradeNotice = h.canStarUpByShards || h.canBreakthrough;
        const card = document.createElement('div');
        card.className = 'hero-card';
        card.style.borderColor = h.rarityColor;
        card.innerHTML = `
            <div class="hero-card-art">
                <span class="hero-lv-badge">Lv.${h.level}</span>
                <span class="hero-rarity-badge" style="color:${h.rarityColor}">${h.rarity}</span>
                ${canUpgradeNotice ? '<span class="hero-card-ready-dot" title="Có thể tăng sao hoặc đột phá"></span>' : ''}
                ${artImg
                    ? `<img src="${artImg.src}" alt="${escapeHtml(h.name)}">`
                    : `<div style="width:100%;height:100%;display:grid;place-items:center;font-weight:900;font-size:24px;background:linear-gradient(135deg,${h.primaryColor},${h.accentColor});">${escapeHtml(h.name.slice(0, 2).toUpperCase())}</div>`}
                <div class="hero-card-stars">${starsDisplay}</div>
            </div>
            <div class="hero-card-body">
                <div class="hero-card-name">${escapeHtml(h.name)}</div>
                <div class="hero-card-meta">${h.roleIcon} ${h.factionName}${h.deployedInFormation ? ' • ⚔️' : ''}</div>
                <div class="hero-card-power" title="Lực chiến: ${fmtNum(h.stats.combatPower)}">⚔️ ${fmtCompact(h.stats.combatPower)}</div>
            </div>
        `;
        card.addEventListener('click', () => {
            state.selectedCodexCode = null;
            state.selectedHeroId = h.id;
            state.heroModalTab = 'stats';
            state.pickerSlotType = null;
            renderHeroModal(h);
            document.getElementById('heroModal').style.display = 'flex';
        });
        grid.appendChild(card);
    }
}

function renderArtifacts() {
    const list = state.data.artifacts || [];
    const grid = document.getElementById('artifactGrid');
    grid.innerHTML = '';

    for (const a of list) {
        const card = document.createElement('div');
        card.className = `artifact-card${a.equipped ? ' equipped' : ''}`;
        card.innerHTML = `
            <div class="row-between">
                <div>
                    <strong style="color:${a.colorHex};font-size:14px;">🔱 ${a.name}</strong>
                    <div style="font-size:11px;color:#94a3b8;">${a.title} ${a.unlocked ? `• Cấp ${a.level}/${a.maxLevel}` : '• Chưa mở khóa'}</div>
                </div>
                ${a.equipped ? '<span class="tag-pill" style="margin:0;">ĐANG TRANG BỊ</span>' : ''}
            </div>
            <div style="font-size:12px;color:#e2e8f0;">${a.description}</div>
            <div style="font-size:11px;color:#38bdf8;">✨ ${a.passiveDesc}</div>
            <div class="equip-actions">
                ${!a.unlocked ? `
                    <button class="btn btn-gold btn-sm btn-art-unlock">🔓 Mở Khóa (${fmtNum(a.unlockGems)} 💎)</button>
                ` : `
                    ${!a.equipped ? `<button class="btn btn-primary btn-sm btn-art-equip">⚡ Trang Bị</button>` : ''}
                    <button class="btn btn-secondary btn-sm btn-art-upgrade" ${a.level >= a.maxLevel ? 'disabled' : ''}>
                        ⬆ Nâng Cấp (${a.level >= a.maxLevel ? 'Max' : `${fmtNum(a.upgradeGoldCost)}🪙 • ${a.upgradeStoneCost}🔮`})
                    </button>
                `}
            </div>
        `;
        const unlockBtn = card.querySelector('.btn-art-unlock');
        if (unlockBtn) unlockBtn.onclick = () => runAction(() => GameApi.unlockArtifact(a.code), `Đã mở khóa ${a.name}!`);
        const equipBtn = card.querySelector('.btn-art-equip');
        if (equipBtn) equipBtn.onclick = () => runAction(() => GameApi.equipArtifact(a.code), `Đã trang bị ${a.name}!`);
        const upgBtn = card.querySelector('.btn-art-upgrade');
        if (upgBtn) upgBtn.onclick = () => runAction(() => GameApi.upgradeArtifact(a.code), `Đã nâng cấp ${a.name}!`);

        grid.appendChild(card);
    }
}

const SKILL_TARGET_LABELS = {
    FRONT_SINGLE: 'Đơn Mục Tiêu Hàng Trước',
    BACK_SINGLE: 'Đơn Mục Tiêu Hàng Sau',
    FRONT_ROW: 'Toàn Bộ Hàng Trước',
    BACK_ROW: 'Toàn Bộ Hàng Sau',
    FRONT_AND_MID: 'Hàng Trước & Giữa',
    MID_AND_BACK: 'Hàng Giữa & Sau',
    LANE_PIERCE: 'Xuyên 1 Hàng Dọc',
    HIGHEST_ATK_ENEMY: 'Chủ Lực Công Cao Nhất',
    RANDOM_2: '2 Mục Tiêu Ngẫu Nhiên',
    RANDOM_3: '3 Mục Tiêu Ngẫu Nhiên',
    ALL_ENEMIES: 'Toàn Bộ Đội Địch',
    LOWEST_HP_ENEMY: 'Địch Ít Máu Nhất',
    LOWEST_HP_ALLY: 'Đồng Minh Ít Máu Nhất',
    LOWEST_HP_ALLIES_2: '2 Đồng Minh Ít Máu',
    HIGHEST_ATK_ALLY: 'Đồng Minh Công Cao Nhất',
    ALL_ALLIES: 'Toàn Bộ Đồng Minh'
};

function targetTypeLabel(type) {
    return SKILL_TARGET_LABELS[type] || type || 'Đơn Mục Tiêu';
}

function renderHeroSkillsListHtml(h, forceUnlocked = false) {
    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    return `
        ${h.activeSkill1 ? `
        <div class="skill-box" style="border-left-color:#38bdf8;">
            <strong>KN 1 • ${h.activeSkill1.name} <span style="font-size:10px;color:#7dd3fc;">(Chủ động • Lượt 1 • CD ${h.activeSkill1.cooldown})</span></strong>
            <div style="font-size:10px;color:#38bdf8;margin-top:2px;">🎯 Mục tiêu: ${targetTypeLabel(h.activeSkill1.targetType)}${(h.activeSkill1.hitCount || 1) > 1 ? ` • 💥 ${h.activeSkill1.hitCount} đòn` : ''}</div>
            <div style="color:#cbd5e1;margin-top:2px;">${h.activeSkill1.description}</div>
        </div>` : ''}
        <div class="skill-box ${p1Unlocked ? '' : 'locked'}" style="border-left-color:${p1Unlocked ? '#22c55e' : '#64748b'};">
            <strong>KN 2 • ${h.passiveName} <span style="font-size:10px;color:${p1Unlocked ? '#4ade80' : '#94a3b8'};">(Bị động 1 • ${forceUnlocked ? 'Mở ở Bậc 2' : (p1Unlocked ? 'Đã mở' : 'Cần Bậc 2')})</span></strong>
            <div style="color:#cbd5e1;margin-top:2px;">${h.passiveDesc}</div>
        </div>
        <div class="skill-box" style="border-left-color:#facc15;">
            <strong>KN 3 • ${h.ultimateSkill.name} <span style="font-size:10px;color:#fde047;">(Tuyệt Kỹ • Lượt ${h.ultimateSkill.firstCastRound} • CD ${h.ultimateSkill.cooldown})</span></strong>
            <div style="font-size:10px;color:#facc15;margin-top:2px;">🎯 Mục tiêu: ${targetTypeLabel(h.ultimateSkill.targetType)}${(h.ultimateSkill.hitCount || 1) > 1 ? ` • 💥 ${h.ultimateSkill.hitCount} đòn` : ''}</div>
            <div style="color:#cbd5e1;margin-top:2px;">${h.ultimateSkill.description}</div>
        </div>
        ${h.passive2Name ? `
        <div class="skill-box ${p2Unlocked ? '' : 'locked'}" style="border-left-color:${p2Unlocked ? '#c084fc' : '#64748b'};">
            <strong>KN 4 • ${h.passive2Name} <span style="font-size:10px;color:${p2Unlocked ? '#d8b4fe' : '#94a3b8'};">(Bị động 2 • ${forceUnlocked ? 'Mở ở Bậc 2' : (p2Unlocked ? 'Đã mở' : 'Cần Bậc 2')})</span></strong>
            <div style="color:#cbd5e1;margin-top:2px;">${h.passive2Desc}</div>
        </div>` : ''}
        <div style="font-size:11px;color:#94a3b8;padding:4px 6px 2px;">
            ⚔️ <strong>Đánh thường (${h.normalSkillName}):</strong> Ưu tiên địch hàng trước cùng làn ngang (100% Công) khi cả 2 KN đang hồi chiêu.
        </div>
    `;
}

function getHeroPreviewModes() {
    return [
        { key: 'ENTER', label: 'Xuất Trận' },
        { key: 'IDLE', label: 'Idle' },
        { key: 'SKILL1', label: 'Kỹ Năng 1' },
        { key: 'BASIC', label: 'Đánh Thường' },
        { key: 'ULTIMATE', label: 'Tuyệt Kỹ' },
        { key: 'HURT', label: 'Trúng Đòn' },
        { key: 'DEATH', label: 'Hạ Gục' },
        { key: 'VICTORY', label: 'Thắng' }
    ];
}

function bindModalPreviewCanvas(heroLike, activePreviewMode) {
    const body = document.getElementById('heroModalBody');
    const previewCanvas = document.getElementById('heroPreviewCanvas');
    if (previewCanvas) {
        heroPreviewRenderer = new BattleCanvasRenderer(previewCanvas, assetLoader, {
            logicalWidth: 440,
            logicalHeight: 205,
            previewMode: true
        });
        heroPreviewRenderer.playHeroPreview(heroLike, activePreviewMode);
        body.querySelectorAll('.preview-btn').forEach(btn => {
            btn.onclick = () => {
                const mode = btn.dataset.preview || 'IDLE';
                state.heroPreviewMode = mode;
                body.querySelectorAll('.preview-btn').forEach(b => b.classList.toggle('active', b === btn));
                heroPreviewRenderer?.playHeroPreview(heroLike, mode);
            };
        });
    }
}

function renderCodexModal(c) {
    const body = document.getElementById('heroModalBody');
    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.codexModalTab || 'stats';
    const statMode = state.codexStatMode || 'max';
    const shownStats = statMode === 'base' ? c.baseStats : c.maxStats;
    const fc = c.factionColor || '#38bdf8';
    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';
    const heroPreviewModel = {
        ...c,
        level: statMode === 'base' ? 1 : 100,
        stats: shownStats
    };

    const statsTabHtml = `
        <div class="subtab-bar" style="grid-template-columns:1fr 1fr;margin-bottom:8px;">
            <button type="button" class="subtab-btn${statMode === 'base' ? ' active' : ''}" data-codexstat="base">Lv.1 • ${c.baseStars}★ (Cơ Bản)</button>
            <button type="button" class="subtab-btn${statMode === 'max' ? ' active' : ''}" data-codexstat="max">Lv.100 • 10★ (Tối Đa)</button>
        </div>
        <div class="detail-stats-grid">
            <div class="stat-chip"><span>❤️ HP</span><strong>${fmtNum(shownStats.hp)}</strong></div>
            <div class="stat-chip"><span>⚔️ Công</span><strong>${fmtNum(shownStats.atk)}</strong></div>
            <div class="stat-chip"><span>🛡️ Thủ</span><strong>${fmtNum(shownStats.def)}</strong></div>
            <div class="stat-chip"><span>💨 Tốc độ</span><strong>${fmtNum(shownStats.spd)}</strong></div>
            <div class="stat-chip"><span>💥 Bạo kích</span><strong>${Math.round(shownStats.critRate * 100)}%</strong></div>
            <div class="stat-chip"><span>⚡ Lực chiến</span><strong style="color:#facc15;">${fmtNum(shownStats.combatPower)}</strong></div>
        </div>
        <div class="aura-banner" style="margin-top:8px;">
            ${c.canClaimReward
                ? `🎁 Bạn đã sở hữu <strong>${escapeHtml(c.name)}</strong>! Bấm nhận thưởng Đồ Giám <strong>+${c.rewardGems} 💎</strong>.`
                : (c.owned
                    ? `✅ Đã mở khóa Đồ Giám & nhận <strong>+${c.rewardGems} 💎</strong>.`
                    : `🔒 Chưa sở hữu — Chiêu mộ tại Cổng Triệu Hồi để mở khóa & nhận <strong>+${c.rewardGems} 💎</strong>.`)}
        </div>
        ${c.canClaimReward ? `<button class="btn btn-gold" id="btnClaimCodexSingle" style="width:100%;">🎁 Nhận Thưởng Đồ Giám (+${c.rewardGems} 💎)</button>` : ''}
    `;

    const previewTabHtml = `
        <div class="hero-preview-box" style="margin-bottom:0;">
            <div class="hero-preview-head">
                <strong>🎬 Xem Thử Hoạt Ảnh</strong>
                <small style="color:#94a3b8;">8 trạng thái chuẩn Idle-RPG</small>
            </div>
            <canvas id="heroPreviewCanvas" class="hero-preview-canvas" width="440" height="205"></canvas>
            <div class="preview-btn-row">
                ${previewModes.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;

    body.innerHTML = `
        <div class="hero-modal-header" style="background:linear-gradient(135deg, ${fc}26, rgba(15, 23, 42, 0.92));border-color:${fc}55;">
            ${heroAvatarHtml(c, 64)}
            <div>
                <div style="font-size:11px;font-weight:800;color:${c.rarityColor}">${c.rarity} • ${'★'.repeat(c.baseStars)} • Đồ Giám</div>
                <h3 style="font-size:17px;">${escapeHtml(c.name)} <small style="font-weight:500;color:#94a3b8;">- ${escapeHtml(c.title)}</small></h3>
                <div style="font-size:11.5px;color:${fc};margin-top:2px;">
                    ${c.factionName} • ${c.roleIcon} ${c.roleName}
                </div>
                <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">
                    ${c.owned ? '<span style="color:#4ade80;">✅ Đã sở hữu</span>' : '<span style="color:#94a3b8;">🔒 Chưa sở hữu</span>'} • Thưởng: <strong style="color:#38bdf8;">+${c.rewardGems} 💎</strong>
                </div>
            </div>
        </div>

        <div class="subtab-bar hero-modal-tabs">
            <button type="button" class="subtab-btn${modalTab === 'stats' ? ' active' : ''}" data-codexmodaltab="stats">📊 Chỉ Số</button>
            <button type="button" class="subtab-btn${modalTab === 'skills' ? ' active' : ''}" data-codexmodaltab="skills">⚡ Kỹ Năng (4)</button>
            <button type="button" class="subtab-btn${modalTab === 'preview' ? ' active' : ''}" data-codexmodaltab="preview">🎬 Hoạt Ảnh</button>
        </div>

        ${modalTab === 'stats' ? statsTabHtml : (modalTab === 'skills' ? renderHeroSkillsListHtml(c, true) : previewTabHtml)}
    `;

    body.querySelectorAll('.subtab-btn[data-codexmodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.codexModalTab = btn.dataset.codexmodaltab || 'stats';
            renderCodexModal(c);
        };
    });
    body.querySelectorAll('.subtab-btn[data-codexstat]').forEach(btn => {
        btn.onclick = () => {
            state.codexStatMode = btn.dataset.codexstat || 'max';
            renderCodexModal(c);
        };
    });
    const claimBtn = document.getElementById('btnClaimCodexSingle');
    if (claimBtn) {
        claimBtn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.claimCodexReward(c.templateCode);
                showToast(`Đồ Giám ${res.heroName}: +${fmtNum(res.gemsGained)} 💎!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
    bindModalPreviewCanvas(heroPreviewModel, activePreviewMode);
}

function renderHeroModal(h) {
    const body = document.getElementById('heroModalBody');
    const stars = '★'.repeat(h.stars);

    const slotOrder = [
        { type: 'WEAPON', label: '⚔️ Vũ Khí' },
        { type: 'ARMOR', label: '🛡️ Giáp' },
        { type: 'BOOTS', label: '👢 Giày' },
        { type: 'ACCESSORY', label: '💍 Phụ Kiện' }
    ];

    const gearHtml = slotOrder.map(s => {
        const eq = (h.equippedItems || []).find(item => item.slotType === s.type);
        if (eq) {
            return `
                <div class="modal-gear-slot" data-slot="${s.type}" style="border-color:${eq.gradeColor}">
                    <strong style="color:${eq.gradeColor}">${s.label} +${eq.enhanceLevel}</strong>
                    <div style="color:#cbd5e1;font-size:10px;">${eq.setName} • ${formatEqStats(eq)}</div>
                    <div style="color:#38bdf8;font-size:10px;">Chạm để đổi / tháo</div>
                </div>
            `;
        }
        return `
            <div class="modal-gear-slot" data-slot="${s.type}">
                <strong style="color:#94a3b8">${s.label}</strong>
                <div style="color:#64748b;font-size:10px;">Trống — Chạm để mặc</div>
            </div>
        `;
    }).join('');

    const setBonusHtml = (h.activeSetBonuses || []).map(b =>
        `<span class="set-chip">${b.setName} (${b.equippedCount} món): ${b.twoPieceDesc}${b.fourPieceActive ? ' + ' + b.fourPieceDesc : ''}</span>`
    ).join('');

    const fodderHeroes = state.data.heroes.filter(other =>
        other.id !== h.id && other.faction === h.faction && !other.deployedInFormation
    );
    const fodderOptions = fodderHeroes.map(f =>
        `<option value="${f.id}">${f.name} (${f.rarity} • Lv.${f.level})</option>`
    ).join('');

    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';

    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.heroModalTab || 'stats';
    const fc = h.factionColor || '#38bdf8';

    const statsTabHtml = `
        <div class="detail-stats-grid">
            <div class="stat-chip"><span>❤️ HP</span><strong>${fmtCompact(h.stats.hp)}</strong></div>
            <div class="stat-chip"><span>⚔️ Công</span><strong>${fmtCompact(h.stats.atk)}</strong></div>
            <div class="stat-chip"><span>🛡️ Thủ</span><strong>${fmtCompact(h.stats.def)}</strong></div>
            <div class="stat-chip"><span>💨 Tốc độ</span><strong>${fmtNum(h.stats.spd)}</strong></div>
            <div class="stat-chip"><span>💥 Bạo kích</span><strong>${Math.round(h.stats.critRate * 100)}%</strong></div>
            <div class="stat-chip"><span>📈 Cấp</span><strong>${h.level}/${h.maxLevelForTier}</strong></div>
        </div>

        <div class="sub-label" style="margin-top:4px;margin-bottom:4px;">Trang Bị Đang Mặc</div>
        <div class="modal-gear-grid">${gearHtml}</div>
        ${setBonusHtml ? `<div style="margin-bottom:6px;">${setBonusHtml}</div>` : ''}

        <div class="detail-actions">
            <button class="btn btn-primary" id="btnModalLv1" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>
                Nâng +1 Cấp<br><small>${fmtNum(h.nextLevelGoldCost)}🪙 • ${fmtNum(h.nextLevelExpCost)}📘</small>
            </button>
            <button class="btn btn-secondary" id="btnModalLv5" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>
                Nâng +5 Cấp<br><small>Tối đa Lv.${h.maxLevelForTier}</small>
            </button>
            <button class="btn btn-gold" id="btnModalBt" ${h.level < h.maxLevelForTier || h.tier >= 6 ? 'disabled' : ''}>
                Đột Phá Bậc ${Math.min(6, h.tier + 1)}<br><small>${h.tier >= 6 ? 'Đã tối đa' : `${fmtNum(h.breakthroughGoldCost)}🪙 • ${fmtNum(h.breakthroughStoneCost)}🔮`}</small>
            </button>
            <button class="btn btn-danger" id="btnModalReset" ${h.level <= 1 && h.tier <= 1 ? 'disabled' : ''}>
                ♻️ Tái Sinh<br><small>Hoàn 100% tài nguyên</small>
            </button>
        </div>
    `;

    const skillsTabHtml = renderHeroSkillsListHtml(h, false);

    const upgradeTabHtml = `
        <div class="starup-box" style="margin-top:0;margin-bottom:10px;">
            <div class="row-between">
                <strong style="font-size:12px;color:#facc15;">⭐ Tăng Sao (${h.stars}★ → ${Math.min(10, h.stars + 1)}★)</strong>
                <small style="color:#94a3b8;">Phí: ${h.stars >= 10 ? 'Max' : fmtNum(h.starUpGoldCost) + '🪙'}</small>
            </div>
            <div class="detail-actions" style="margin-top:0;">
                <button class="btn btn-gold btn-sm" id="btnStarUpShards" ${h.canStarUpByShards ? '' : 'disabled'}>
                    Dùng ${h.starUpShardCost} Mảnh
                </button>
                <button class="btn btn-secondary btn-sm" id="btnBuyShards">
                    👻 Mua +25 Mảnh (200 Xu)
                </button>
            </div>
            <div style="display:flex;gap:6px;">
                <select class="fodder-select" id="selectFodderHero">
                    <option value="">-- Chọn phôi cùng hệ ${h.factionName} --</option>
                    ${fodderOptions}
                </select>
                <button class="btn btn-primary btn-sm" id="btnStarUpFodder" ${h.stars >= 10 || fodderHeroes.length === 0 ? 'disabled' : ''} style="white-space:nowrap;">
                    Tăng bằng Phôi
                </button>
            </div>
            <button class="btn btn-danger btn-sm" id="btnDismantleHero" ${h.deployedInFormation ? 'disabled' : ''}>
                🔥 Phân Rã Tướng ${h.deployedInFormation ? '(Đang ra trận - Hãy gỡ trước)' : '(Nhận Xu Linh Hồn + Hoàn 100%)'}
            </button>
        </div>

        <div class="hero-preview-box" style="margin-bottom:0;">
            <div class="hero-preview-head">
                <strong>🎬 Xem Thử Hoạt Ảnh</strong>
                <small style="color:#94a3b8;">8 trạng thái chuẩn Idle-RPG</small>
            </div>
            <canvas id="heroPreviewCanvas" class="hero-preview-canvas" width="440" height="205"></canvas>
            <div class="preview-btn-row">
                ${previewModes.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;

    body.innerHTML = `
        <div class="hero-modal-header" style="background:linear-gradient(135deg, ${fc}26, rgba(15, 23, 42, 0.92));border-color:${fc}55;">
            ${heroAvatarHtml(h, 64)}
            <div>
                <div style="font-size:11px;font-weight:800;color:${h.rarityColor}">${h.rarity} • ${stars} (${h.stars}/10★)</div>
                <h3 style="font-size:17px;">${escapeHtml(h.name)} <small style="font-weight:500;color:#94a3b8;">- ${escapeHtml(h.title)}</small></h3>
                <div style="font-size:11.5px;color:${fc};margin-top:2px;">
                    ${h.factionName} • ${h.roleIcon} ${h.roleName} • Bậc ${h.tier}/6 (Max Lv.${h.maxLevelForTier})
                </div>
                <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">Mảnh: <strong>${h.shards}/${h.starUpShardCost}</strong> • Lực chiến: <strong style="color:#facc15">${fmtNum(h.stats.combatPower)}</strong></div>
            </div>
        </div>

        <div class="subtab-bar hero-modal-tabs">
            <button type="button" class="subtab-btn${modalTab === 'stats' ? ' active' : ''}" data-heromodaltab="stats">📊 Thuộc Tính</button>
            <button type="button" class="subtab-btn${modalTab === 'skills' ? ' active' : ''}" data-heromodaltab="skills">⚡ Kỹ Năng (4)</button>
            <button type="button" class="subtab-btn${modalTab === 'upgrade' ? ' active' : ''}" data-heromodaltab="upgrade">⭐ Sao &amp; Hoạt Ảnh</button>
        </div>

        ${modalTab === 'stats' ? statsTabHtml : (modalTab === 'skills' ? skillsTabHtml : upgradeTabHtml)}
    `;

    body.querySelectorAll('.subtab-btn[data-heromodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.heroModalTab = btn.dataset.heromodaltab || 'stats';
            renderHeroModal(h);
        };
    });

    bindModalPreviewCanvas(h, activePreviewMode);

    body.querySelectorAll('.modal-gear-slot').forEach(el => {
        el.onclick = () => {
            openHeroGearPickerPopup(h, el.dataset.slot);
        };
    });

    const btnLv1 = document.getElementById('btnModalLv1');
    if (btnLv1) btnLv1.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 1), 'Đã tăng 1 cấp!');
    const btnLv5 = document.getElementById('btnModalLv5');
    if (btnLv5) btnLv5.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 5), 'Đã tăng cấp nhanh!');
    const btnBt = document.getElementById('btnModalBt');
    if (btnBt) btnBt.onclick = () => runAction(() => GameApi.breakthroughHero(h.id), 'Đột phá thành công!');
    const btnReset = document.getElementById('btnModalReset');
    if (btnReset) btnReset.onclick = () => runAction(() => GameApi.resetHero(h.id), 'Đã hoàn trả 100% tài nguyên!');

    const btnStarShards = document.getElementById('btnStarUpShards');
    if (btnStarShards) btnStarShards.onclick = () => runAction(() => GameApi.starUpHero(h.id), 'Tăng sao thành công!');
    const btnBuyShards = document.getElementById('btnBuyShards');
    if (btnBuyShards) btnBuyShards.onclick = () => runAction(() => GameApi.buyShards(h.id), 'Đã đổi +25 mảnh tướng!');
    const btnStarFodder = document.getElementById('btnStarUpFodder');
    if (btnStarFodder) {
        btnStarFodder.onclick = () => {
            const sel = document.getElementById('selectFodderHero');
            const fid = sel.value;
            if (!fid) {
                showToast('Hãy chọn 1 tướng phôi cùng hệ trước.', true);
                return;
            }
            const fodderLabel = sel.options[sel.selectedIndex]?.text || 'tướng phôi';
            if (!window.confirm(`Xác nhận dùng ${fodderLabel} làm phôi tăng sao cho ${h.name}?\nTướng phôi sẽ bị tiêu hao (hoàn 100% Vàng/EXP/Đá & đổi mảnh sang Xu Linh Hồn).`)) {
                return;
            }
            runAction(() => GameApi.starUpHero(h.id, Number(fid)), 'Tăng sao bằng phôi thành công!');
        };
    }
    const btnDismantle = document.getElementById('btnDismantleHero');
    if (btnDismantle) {
        btnDismantle.onclick = () => withActionLock(async () => {
            if (!window.confirm(`Xác nhận Phân Rã ${h.name} (${h.rarity} - Lv.${h.level})?\nTướng sẽ bị xóa vĩnh viễn và hoàn 100% tài nguyên + Xu Linh Hồn.`)) {
                return;
            }
            try {
                const res = await GameApi.dismantleHero(h.id);
                closeHeroModal();
                showToast(`Phân rã thành công: +${fmtNum(res.soulCoinsGained)} 👻 Xu Linh Hồn!`);
                await refreshState();
            } catch (e) {
                showToast(e.message, true);
            }
        });
    }
}

async function runAction(fn, okMsg) {
    await withActionLock(async () => {
        try {
            await fn();
            showToast(okMsg);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    });
}

function renderFormation() {
    const saveBtn = document.getElementById('btnSaveFormation');
    if (saveBtn) {
        saveBtn.textContent = state.formationDirty ? '💾 Lưu Đội Hình *' : '💾 Lưu Đội Hình';
        saveBtn.classList.toggle('btn-gold', state.formationDirty);
        saveBtn.classList.toggle('btn-primary', !state.formationDirty);
    }

    const patBox = document.getElementById('patternSelector');
    patBox.innerHTML = '';
    for (const p of state.data.formationPatterns) {
        const activeSet = new Set(p.activeCells || []);
        const dotsHtml = [0, 1, 2].map(lane =>
            [2, 1, 0].map(col => `<span class="pat-mini-dot${activeSet.has(col * 3 + lane) ? ' on' : ''}"></span>`).join('')
        ).join('');
        const btn = document.createElement('button');
        btn.className = `pattern-btn${state.draftPattern === p.code ? ' active' : ''}`;
        btn.title = p.description;
        btn.innerHTML = `
            <div class="pat-head"><strong>${p.displayName}</strong><span class="pat-shape-pill">${p.shapeCode || ''}</span></div>
            <div class="pat-mini-grid">${dotsHtml}</div>
            <small>${p.description}</small>
        `;
        btn.onclick = () => {
            state.draftPattern = p.code;
            state.formationDirty = true;
            renderFormation();
        };
        patBox.appendChild(btn);
    }

    const eqArt = (state.data.artifacts || []).find(a => a.equipped);
    const artBanner = document.getElementById('formationArtifactBanner');
    artBanner.querySelector('span').innerHTML = eqArt
        ? `🔱 <strong>${eqArt.name} (Lv.${eqArt.level}):</strong> ${eqArt.passiveDesc}`
        : '🔱 Thần Khí: Chưa chọn';

    const factionCounts = {};
    let distinctCount = 0;
    for (const hid of state.draftSlots) {
        if (!hid) continue;
        const h = findHero(hid);
        if (h) {
            if (!factionCounts[h.faction]) distinctCount++;
            factionCounts[h.faction] = (factionCounts[h.faction] || 0) + 1;
        }
    }
    const factionNames = {};
    (state.data.factions || []).forEach(f => { factionNames[f.code] = f.displayName; });
    const countsDesc = Object.entries(factionCounts).map(([f, c]) => `${factionNames[f] || f}: ${c}`).join(' • ');
    const sortedCounts = Object.values(factionCounts).sort((a, b) => b - a);
    const maxC = sortedCounts[0] || 0;
    const secC = sortedCounts[1] || 0;
    let draftAuraText = 'Đội Hình Tự Do (Chưa kích hoạt)';
    if (distinctCount >= 5) draftAuraText = 'Ngũ Hệ Hợp Nhất (+15% Công, +15% HP, +8% Tốc)';
    else if (maxC >= 5) draftAuraText = 'Thuần Hệ Tối Thượng (+20% Công, +20% HP)';
    else if (maxC >= 4) draftAuraText = `Cộng Hưởng Hệ (${maxC}) (+12% Công, +12% HP)`;
    else if (maxC === 3 && secC >= 2) draftAuraText = 'Song Hệ Liên Kết (3+2) (+12% Công, +10% HP)';
    else if (maxC === 3) draftAuraText = 'Tam Hệ Tương Trợ (+8% Công, +8% HP)';
    else if (maxC === 2 && secC >= 2) draftAuraText = 'Song Đôi Cân Bằng (+5% Công, +5% HP)';

    document.getElementById('formationAuraBanner').innerHTML =
        `<strong>Hào Quang đã lưu (${state.data.activeAura.name}):</strong> ${state.data.activeAura.description}`
        + (countsDesc ? `<div style="font-size:10px;color:#38bdf8;margin-top:3px;">Nháp (${countsDesc}) → ${draftAuraText}</div>` : '');

    const activePat = state.data.formationPatterns.find(p => p.code === state.draftPattern) || state.data.formationPatterns[0];
    const activeCells = activePat?.activeCells || [0, 2, 4, 6, 8];
    const colShortNames = ['Trước', 'Giữa', 'Sau'];

    const grid3x3 = document.getElementById('formationGrid3x3');
    grid3x3.innerHTML = '';

    for (let lane = 0; lane < 3; lane++) {
        for (const col of [2, 1, 0]) {
            const cell = col * 3 + lane;
            const slotIdx = activeCells.indexOf(cell);
            if (slotIdx < 0) {
                const locked = document.createElement('div');
                locked.className = 'form-slot locked-cell';
                locked.textContent = '·';
                grid3x3.appendChild(locked);
                continue;
            }
            const hid = state.draftSlots[slotIdx];
            const hero = hid ? findHero(hid) : null;
            const slotEl = document.createElement('div');
            slotEl.className = `form-slot${hero ? ' filled' : ''}${state.selectedSlotIndex === slotIdx ? ' selected' : ''}`;
            const rowTag = colShortNames[col] || '';
            if (hero) {
                slotEl.style.borderColor = hero.factionColor;
                slotEl.innerHTML = `
                    <span class="slot-num">#${slotIdx + 1} ${rowTag}</span>
                    <button class="slot-remove" title="Gỡ">✕</button>
                    ${heroAvatarHtml(hero, 38)}
                    <div style="font-size:11px;font-weight:700;margin-top:3px;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${hero.name}</div>
                    <div style="font-size:9px;color:#94a3b8;">Lv.${hero.level} • ${hero.factionName}</div>
                `;
                slotEl.querySelector('.slot-remove').onclick = (ev) => {
                    ev.stopPropagation();
                    state.draftSlots[slotIdx] = null;
                    state.formationDirty = true;
                    renderFormation();
                };
            } else {
                slotEl.innerHTML = `<span class="slot-num">#${slotIdx + 1} ${rowTag}</span><span style="font-size:20px;color:#475569;">+</span><small style="font-size:10px;color:#64748b;">Trống</small>`;
            }
            slotEl.onclick = () => {
                state.selectedSlotIndex = slotIdx;
                renderFormation();
            };
            grid3x3.appendChild(slotEl);
        }
    }

    const picker = document.getElementById('formationHeroPicker');
    picker.innerHTML = '';
    for (const h of state.data.heroes) {
        const usedAt = state.draftSlots.indexOf(h.id);
        const item = document.createElement('div');
        item.className = `picker-item${usedAt >= 0 ? ' in-team' : ''}`;
        item.innerHTML = `
            ${heroAvatarHtml(h, 42)}
            <div style="font-size:11px;font-weight:700;margin-top:3px;">${h.name}</div>
            <div style="font-size:9px;color:${h.factionColor}">${h.factionName}</div>
            <div style="font-size:9px;color:#facc15">${usedAt >= 0 ? `Ô #${usedAt + 1}` : `⚔️ ${fmtNum(h.stats.combatPower)}`}</div>
        `;
        item.onclick = () => {
            const targetSlot = state.selectedSlotIndex;
            const prevHeroInTarget = state.draftSlots[targetSlot];
            if (usedAt >= 0) {
                state.draftSlots[usedAt] = prevHeroInTarget;
            }
            state.draftSlots[targetSlot] = h.id;
            state.formationDirty = true;
            renderFormation();
        };
        picker.appendChild(item);
    }
}

function renderSummon() {
    const p = state.data.profile;
    document.getElementById('pityText').textContent = `${p.pityCounter} / 30`;
    document.getElementById('pityBar').style.width = `${Math.min(100, (p.pityCounter / 30) * 100)}%`;
    const s1El = document.getElementById('summon1Cost');
    s1El.textContent = p.summonTickets >= 1
        ? `Dùng 1 🎫 (còn ${fmtCompact(p.summonTickets)})`
        : 'Dùng 250 💎';
    s1El.title = `Vé Chiêu Mộ: ${fmtNum(p.summonTickets)}`;
    const s10El = document.getElementById('summon10Cost');
    s10El.textContent = p.summonTickets >= 10
        ? `Dùng 10 🎫 (còn ${fmtCompact(p.summonTickets)})`
        : 'Dùng 2.200 💎';
    s10El.title = `Vé Chiêu Mộ: ${fmtNum(p.summonTickets)}`;
}

function renderStages() {
    const p = state.data.profile;
    document.getElementById('stageProgressPill').textContent = `Đã vượt: ${p.highestClearedStage}/${state.data.stages.length}`;

    const list = document.getElementById('stageList');
    list.innerHTML = '';
    for (const s of state.data.stages) {
        const el = document.createElement('div');
        el.className = `stage-item${s.unlocked ? '' : ' locked'}${s.bossStage ? ' boss' : ''}`;
        const badge = s.cleared ? '✅ Đã qua' : (s.unlocked ? '🔥 Mới' : '🔒 Khóa');
        el.innerHTML = `
            <div class="stage-info">
                <h4>${s.title}</h4>
                <small>${badge} • ${s.enemyCount} địch • Lực chiến ~${fmtNum(s.recommendedPower)} • Quà đầu: ${s.firstClearGems}💎</small>
            </div>
            <button class="btn ${s.unlocked ? 'btn-primary' : 'btn-secondary'} btn-sm" ${s.unlocked ? '' : 'disabled'}>
                ${s.cleared ? 'Đánh lại' : 'Chiến đấu'}
            </button>
        `;
        if (s.unlocked) {
            el.querySelector('button').onclick = () => startStageBattle(s.stageNumber);
        }
        list.appendChild(el);
    }
}

async function startStageBattle(stageNumber) {
    await withActionLock(async () => {
        try {
            switchPveSubTab('campaign');
            const report = await GameApi.battleStage(stageNumber);
            state.currentBattleStage = stageNumber;
            launchArenaReport(report, { mode: 'campaign', stageNumber });
        } catch (e) {
            showToast(e.message, true);
        }
    });
}

function setBattleExpanded(active) {
    const shell = document.querySelector('.phone-shell');
    if (shell) shell.classList.toggle('battle-expanded', Boolean(active));
}

function launchArenaReport(report, context) {
    document.getElementById('pvpModal').style.display = 'none';
    document.getElementById('guildModal').style.display = 'none';
    switchTab('battle');
    state.lastReport = report;
    state.battleContext = context;

    document.getElementById('campaignListView').style.display = 'none';
    document.getElementById('arenaView').style.display = 'flex';
    setBattleExpanded(true);
    document.getElementById('arenaPostButtons').style.display = 'none';
    document.getElementById('battleLogBox').innerHTML = '';
    document.getElementById('arenaStageTitle').textContent = report.stageTitle;
    document.getElementById('arenaRoundBadge').textContent = `Hiệp 1 / 15`;
    document.getElementById('arenaPlayerAura').textContent = `Phe ta: ${report.playerAura.name}`;
    document.getElementById('arenaEnemyAura').textContent = `Phe địch: ${report.enemyAura.name}`;

    if (!battleRenderer) {
        const canvas = document.getElementById('battleCanvas');
        battleRenderer = new BattleCanvasRenderer(canvas, assetLoader, {
            onRoundChange: (r) => {
                document.getElementById('arenaRoundBadge').textContent = `Hiệp ${r} / 15`;
            },
            onEventLog: (ev) => {
                const box = document.getElementById('battleLogBox');
                const line = document.createElement('div');
                line.className = 'log-line';
                line.textContent = `[H${ev.round}] ${ev.message}`;
                box.appendChild(line);
                box.scrollTop = box.scrollHeight;
            },
            onComplete: (rep) => onBattleComplete(rep)
        });
    }
    battleRenderer.setSpeed(state.speedMultiplier);
    battleRenderer.playReport(report);
}

async function runNextStageOrFloor(ctx, report) {
    if (!ctx || ctx.mode === 'campaign') {
        await startStageBattle((report?.stageNumber || state.currentBattleStage || 0) + 1);
        return;
    }
    if (ctx.mode === 'tower') {
        await withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleEndlessTower(), { mode: 'tower' }); } catch (e) { showToast(e.message, true); }
        });
    } else if (ctx.mode === 'faction') {
        await withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleFactionTower(ctx.faction), { mode: 'faction', faction: ctx.faction }); } catch (e) { showToast(e.message, true); }
        });
    }
}

async function onBattleComplete(report) {
    await refreshState();
    const ctx = state.battleContext || { mode: 'campaign', stageNumber: report.stageNumber };
    if (ctx.mode === 'tower' || ctx.mode === 'faction' || ctx.mode === 'dungeon' || ctx.mode === 'boss') {
        await refreshPveOverview();
    } else if (ctx.mode === 'arena' && state.pvpData) {
        state.pvpData = await GameApi.getArenaOverview();
    } else if (ctx.mode === 'guild_boss' && state.guildData) {
        state.guildData = await GameApi.getGuildOverview();
    }
    refreshNotificationBadges().catch(() => {});

    document.getElementById('arenaPostButtons').style.display = 'flex';
    const nextBtn = document.getElementById('btnNextStage');
    const retryBtn = document.getElementById('btnRetryStage');

    const isCampaign = ctx.mode === 'campaign';
    const isTower = ctx.mode === 'tower';
    const isFaction = ctx.mode === 'faction';
    const isArena = ctx.mode === 'arena';
    const isBoss = ctx.mode === 'boss';
    const isGuildBoss = ctx.mode === 'guild_boss';

    let hasNext = false;
    let nextLabel = '▶ Ải Tiếp Theo';
    if (isCampaign && report.victory && report.stageNumber < state.data.stages.length) {
        hasNext = true;
    } else if (isTower && report.victory && state.pveData
            && (state.pveData.maxTowerFloor <= 0 || state.pveData.highestTowerFloor < state.pveData.maxTowerFloor)) {
        hasNext = true;
        nextLabel = '▶ Tầng Tiếp Theo';
    } else if (isFaction && report.victory && state.pveData) {
        const ft = (state.pveData.factionTowers || []).find(t => t.faction === ctx.faction);
        if (ft && ft.highestFloor < ft.maxFloor) {
            hasNext = true;
            nextLabel = '▶ Tầng Tiếp Theo';
        }
    }

    nextBtn.textContent = nextLabel;
    nextBtn.style.display = hasNext ? 'inline-block' : 'none';
    retryBtn.style.display = (((isTower || isFaction) && report.victory) || isArena || isGuildBoss) ? 'none' : 'inline-block';

    const modal = document.getElementById('battleResultModal');
    const body = document.getElementById('battleResultBody');
    const rw = report.rewards;
    const drop = rw.droppedEquipment;
    const anyBoss = isBoss || isGuildBoss;

    let extraBox = '';
    if (isBoss) {
        extraBox = `
            <div style="background:rgba(239,68,68,0.14);border:1px solid rgba(239,68,68,0.35);border-radius:10px;padding:8px;margin-bottom:10px;font-size:12px;">
                <div>Sát thương trận này: <strong style="color:#facc15;font-size:15px;">${fmtNum(ctx.damageDealt)}</strong></div>
                <div style="color:#cbd5e1;">Tổng sát thương hôm nay: <strong>${fmtNum(ctx.dailyTotalDamage)}</strong></div>
            </div>
        `;
    } else if (isGuildBoss) {
        extraBox = `
            <div style="background:rgba(239,68,68,0.14);border:1px solid rgba(239,68,68,0.35);border-radius:10px;padding:8px;margin-bottom:10px;font-size:12px;">
                <div>Boss Bang Cấp ${ctx.bossStage} • Sát thương: <strong style="color:#facc15;font-size:15px;">${fmtNum(ctx.damageDealt)}</strong></div>
                <div style="color:#cbd5e1;">${ctx.bossDefeated ? '💥 Đã hạ gục Boss! Mở khóa Boss cấp tiếp theo!' : `HP Boss còn lại: <strong>${fmtNum(ctx.bossHpRemaining)} / ${fmtNum(ctx.bossMaxHp)}</strong>`}</div>
            </div>
        `;
    } else if (isArena) {
        const deltaText = `${ctx.ratingDelta >= 0 ? '+' : ''}${ctx.ratingDelta}`;
        extraBox = `
            <div style="background:rgba(56,189,248,0.14);border:1px solid rgba(56,189,248,0.35);border-radius:10px;padding:8px;margin-bottom:10px;font-size:12px;">
                <div>Đối thủ: <strong>${escapeHtml(ctx.opponentName)}</strong></div>
                <div>Điểm Rank: <strong>${fmtNum(ctx.oldRating)}</strong> → <strong style="color:${ctx.ratingDelta >= 0 ? '#4ade80' : '#f87171'};">${fmtNum(ctx.newRating)} (${deltaText})</strong></div>
            </div>
        `;
    }

    const titleText = anyBoss
        ? 'HOÀN THÀNH KHIÊU CHIẾN BOSS!'
        : (report.victory ? 'CHIẾN THẮNG!' : 'THẤT BẠI!');

    body.innerHTML = `
        <div style="text-align:center;">
            <div style="font-size:36px;">${anyBoss ? '🐉' : (report.victory ? '🏆' : '💀')}</div>
            <h2 style="color:${anyBoss ? '#facc15' : (report.victory ? '#facc15' : '#f87171')};margin:6px 0;">
                ${titleText}
            </h2>
            <p style="font-size:12px;color:#94a3b8;margin-bottom:10px;">
                ${report.stageTitle} • Kết thúc ở Hiệp ${report.totalRounds}
            </p>
            ${extraBox}
            ${(report.victory || anyBoss || isArena) ? `
                <div style="background:rgba(15,23,42,0.7);border-radius:12px;padding:10px;margin-bottom:14px;">
                    <div style="font-size:11px;color:#38bdf8;font-weight:700;margin-bottom:6px;">
                        ${rw.firstClear ? '✨ Phần thưởng Chiến Thắng!' : '🎁 Phần thưởng'}
                    </div>
                    <div style="display:flex;justify-content:center;gap:12px;flex-wrap:wrap;font-size:13px;font-weight:700;">
                        ${rw.gold > 0 ? `<span>🪙 +${fmtNum(rw.gold)}</span>` : ''}
                        ${rw.heroExp > 0 ? `<span>📘 +${fmtNum(rw.heroExp)}</span>` : ''}
                        ${rw.breakthroughStones > 0 ? `<span>🔮 +${fmtNum(rw.breakthroughStones)}</span>` : ''}
                        ${rw.gems > 0 ? `<span>💎 +${fmtNum(rw.gems)}</span>` : ''}
                        ${rw.summonTickets > 0 ? `<span>🎫 +${rw.summonTickets}</span>` : ''}
                    </div>
                    ${rw.bonusNote ? `<div style="margin-top:8px;font-size:12px;color:#4ade80;font-weight:700;">${rw.bonusNote}</div>` : ''}
                    ${drop ? `<div style="margin-top:6px;font-size:12px;color:${drop.gradeColor};font-weight:700;">🎁 Rơi trang bị: ${drop.slotIcon} ${drop.slotName} [${drop.gradeName}] (${drop.setName})</div>` : ''}
                </div>
            ` : `<p style="font-size:12px;color:#cbd5e1;margin-bottom:14px;">Mẹo: Hãy mặc trang bị, cường hóa, nâng cấp tướng hoặc đổi Thần Khí!</p>`}
            <div style="display:flex;gap:8px;justify-content:center;">
                <button class="btn btn-secondary" id="btnResultClose">Đóng</button>
                ${(isArena || isGuildBoss) ? `<button class="btn btn-primary" id="btnResultReturnMode">${isArena ? '🏆 Về Đấu Trường' : '🏰 Về Bang Hội'}</button>` : ''}
                ${hasNext ? `<button class="btn btn-primary" id="btnResultNext">${nextLabel}</button>` : ''}
            </div>
        </div>
    `;
    modal.style.display = 'flex';
    document.getElementById('btnResultClose').onclick = () => { modal.style.display = 'none'; };
    if (isArena || isGuildBoss) {
        document.getElementById('btnResultReturnMode').onclick = () => {
            modal.style.display = 'none';
            battleRenderer?.stop();
            document.getElementById('arenaView').style.display = 'none';
            setBattleExpanded(false);
            document.getElementById('campaignListView').style.display = 'block';
            switchTab('lobby');
            if (isArena) openPvpModal().catch(e => showToast(e.message, true));
            else openGuildModal().catch(e => showToast(e.message, true));
        };
    }
    if (hasNext) {
        document.getElementById('btnResultNext').onclick = () => {
            modal.style.display = 'none';
            runNextStageOrFloor(ctx, report);
        };
    }
}

async function refreshPveOverview() {
    state.pveData = await GameApi.getPveOverview();
    renderPveModes();
}

function switchPveSubTab(tab) {
    state.pveSubTab = tab;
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
            <p style="font-size:12px;color:#cbd5e1;margin-bottom:10px;">
                Vượt từng tầng để nhận Kim Cương, Đá Đột Phá. Mỗi mốc <strong>5 tầng</strong> thưởng thêm 2 Vé Chiêu Mộ & 1 Rương Trang Bị Lam/Tím!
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
            <small style="color:#94a3b8;">Hệ thống tự chọn tối đa 5 tướng mạnh nhất cùng hệ ra trận. Mỗi 5 tầng tặng Rương Chọn 25 Mảnh!</small>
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
    dunBox.innerHTML = pve.dungeons.map(d => {
        const exhausted = d.usedToday >= d.maxDaily;
        return `
            <div class="card" style="margin-bottom:8px;">
                <div class="row-between">
                    <div>
                        <strong style="font-size:14px;">${d.icon} ${d.name}</strong>
                        <div style="font-size:11px;color:#94a3b8;">${d.description}</div>
                    </div>
                    <span class="timer-badge">Lượt: ${d.maxDaily - d.usedToday}/${d.maxDaily}</span>
                </div>
                <div class="dungeon-tiers-row">
                    ${d.tiers.map(t => `
                        <button class="tier-btn btn-dungeon-run" data-type="${d.type}" data-tier="${t.tier}" ${exhausted ? 'disabled' : ''}>
                            <strong>${t.label}</strong><br>
                            <span style="color:#facc15;">${t.rewardSummary}</span><br>
                            <small style="color:#94a3b8;">~${fmtNum(t.recommendedPower)}</small>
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
            <div class="row-between" style="margin-bottom:6px;">
                <div>
                    <h3 style="color:#f87171;">🐉 ${boss.name}</h3>
                    <small style="color:#94a3b8;">${boss.title} • HP: ${fmtNum(boss.bossHp)}</small>
                </div>
                <span class="timer-badge">Lượt: ${remainBoss}/${boss.maxDailyAttempts}</span>
            </div>
            <div class="detail-stats-grid">
                <div class="stat-chip"><span>🔥 Sát thương hôm nay</span><strong style="color:#facc15;">${fmtNum(boss.dailyDamage)}</strong></div>
                <div class="stat-chip"><span>🏆 Kỷ lục 1 trận</span><strong style="color:#38bdf8;">${fmtNum(boss.bestDamage)}</strong></div>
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
                        <strong style="color:#facc15;">Mốc ${fmtNum(m.damageThreshold)} ST</strong>
                        <div style="color:#cbd5e1;font-size:10px;">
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

function closeItemSelectModal() {
    const modal = document.getElementById('itemSelectModal');
    if (modal) modal.style.display = 'none';
    const body = document.getElementById('itemSelectBody');
    if (body) body.innerHTML = '';
}

function openChestHeroPickerPopup(item) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `${item.icon} Chọn Tướng (${item.name})`;

    if (heroes.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Bạn chưa sở hữu anh hùng nào.</div>';
        modal.style.display = 'flex';
        return;
    }

    let selectedHeroId = heroes[0].id;
    const render = () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn anh hùng nhận mảnh từ ${escapeHtml(item.name)} (còn x${item.quantity})</div>
            <div class="picker-hero-grid">
                ${heroes.map(h => {
                    const isSel = h.id === selectedHeroId;
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-hid="${h.id}">
                            ${heroAvatarHtml(h, 42)}
                            <div style="font-size:11px;font-weight:800;color:${h.factionColor};max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;color:#cbd5e1;">${h.shards}/${h.starUpShardCost} mảnh</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🎁 Xác Nhận Mở</button>
            </div>
        `;

        body.querySelectorAll('.picker-hero-tile').forEach(tile => {
            tile.onclick = () => {
                selectedHeroId = Number(tile.dataset.hid);
                render();
            };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, selectedHeroId);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    };
    render();
    modal.style.display = 'flex';
}

function openHeroGearPickerPopup(hero, slotType) {
    const slotLabels = {
        WEAPON: '⚔️ Vũ Khí',
        ARMOR: '🛡️ Giáp',
        BOOTS: '👢 Giày',
        ACCESSORY: '💍 Phụ Kiện'
    };
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn ${slotLabels[slotType] || slotType} • ${hero.name}`;

    const currentInSlot = (hero.equippedItems || []).find(eq => eq.slotType === slotType);
    const candidates = (state.data?.equipments || [])
        .filter(eq => eq.slotType === slotType && eq.equippedHeroId !== hero.id)
        .sort((a, b) =>
            ((a.equippedHeroId ? 1 : 0) - (b.equippedHeroId ? 1 : 0))
            || (b.maxEnhanceLevel - a.maxEnhanceLevel)
            || (b.enhanceLevel - a.enhanceLevel)
            || (a.id - b.id)
        );

    let selectedEqId = candidates[0]?.id ?? null;
    const render = () => {
        const curHtml = currentInSlot ? `
            <div class="row-between" style="background:rgba(15,23,42,0.85);border:1px solid ${currentInSlot.gradeColor};border-radius:10px;padding:7px 9px;margin-bottom:8px;font-size:11px;">
                <span>Đang mặc: <strong style="color:${currentInSlot.gradeColor};">[${currentInSlot.gradeName}] +${currentInSlot.enhanceLevel}</strong> • ${formatEqStats(currentInSlot)}</span>
                <button type="button" class="btn btn-danger btn-xs" id="btnPopupUnequipSlot">Tháo</button>
            </div>
        ` : '';

        const sel = candidates.find(c => c.id === selectedEqId) || null;
        const gridHtml = candidates.length === 0
            ? '<div class="card" style="text-align:center;color:#94a3b8;font-size:12px;">Không còn trang bị khác cùng loại trong túi.</div>'
            : `<div class="equip-tile-grid">${candidates.map(eq => {
                const owner = eq.equippedHeroId ? findHero(eq.equippedHeroId) : null;
                const isSel = sel && eq.id === sel.id;
                return `
                    <button type="button" class="equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                        style="border-color:${isSel ? '#facc15' : eq.gradeColor};box-shadow:inset 0 0 14px ${eq.gradeColor}26;">
                        <span class="equip-tile-lv">+${eq.enhanceLevel}</span>
                        <span class="equip-tile-ico">${eq.slotIcon}</span>
                        <span class="equip-tile-name" style="color:${eq.gradeColor};">${eq.gradeName}</span>
                        ${owner ? `<span class="equip-tile-owner">${escapeHtml(owner.name)}</span>` : ''}
                    </button>
                `;
            }).join('')}</div>`;

        const detailHtml = sel ? `
            <div class="equip-detail-panel" style="border-left-color:${sel.gradeColor};">
                <div class="equip-head">
                    <div>
                        <strong style="color:${sel.gradeColor};font-size:12.5px;">${sel.slotIcon} ${sel.slotName} [${sel.gradeName}] +${sel.enhanceLevel}/${sel.maxEnhanceLevel}</strong>
                        <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">${sel.setName} • ${formatEqStats(sel)}</div>
                    </div>
                </div>
                <div class="picker-footer" style="margin-top:2px;">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelGearPick">Đóng</button>
                    <button type="button" class="btn btn-primary btn-sm" id="btnConfirmGearPick">⚔️ Mặc Trang Bị Này</button>
                </div>
            </div>
        ` : `<div class="picker-footer"><button type="button" class="btn btn-secondary btn-sm" id="btnCancelGearPick">Đóng</button></div>`;

        body.innerHTML = `${curHtml}${gridHtml}${detailHtml}`;

        const unBtn = body.querySelector('#btnPopupUnequipSlot');
        if (unBtn && currentInSlot) {
            unBtn.onclick = () => {
                closeItemSelectModal();
                runAction(() => GameApi.unequipGear(currentInSlot.id), 'Đã tháo trang bị!');
            };
        }
        body.querySelectorAll('.equip-tile').forEach(tile => {
            tile.onclick = () => {
                selectedEqId = Number(tile.dataset.eqid);
                render();
            };
        });
        body.querySelector('#btnCancelGearPick').onclick = () => closeItemSelectModal();
        const okBtn = body.querySelector('#btnConfirmGearPick');
        if (okBtn && sel) {
            okBtn.onclick = () => {
                closeItemSelectModal();
                runAction(() => GameApi.equipGear(sel.id, hero.id), 'Đã mặc trang bị!');
            };
        }
    };
    render();
    modal.style.display = 'flex';
}

function openEquipHeroPickerPopup(equip) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `${equip.slotIcon} Mặc ${equip.slotName} +${equip.enhanceLevel}`;

    if (heroes.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Bạn chưa có anh hùng nào.</div>';
        modal.style.display = 'flex';
        return;
    }

    let selectedHeroId = equip.equippedHeroId || heroes[0].id;
    const render = () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn tướng trang bị [${equip.gradeName}] ${equip.setName}</div>
            <div class="picker-hero-grid">
                ${heroes.map(h => {
                    const isSel = h.id === selectedHeroId;
                    const isCur = h.id === equip.equippedHeroId;
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-hid="${h.id}">
                            ${heroAvatarHtml(h, 42)}
                            <div style="font-size:11px;font-weight:800;color:${h.factionColor};max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;color:${isCur ? '#4ade80' : '#facc15'};">${isCur ? 'Đang mặc' : `⚔️ ${fmtCompact(h.stats.combatPower)}`}</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelEqHeroPick">Hủy</button>
                <button type="button" class="btn btn-primary btn-sm" id="btnConfirmEqHeroPick">⚔️ Xác Nhận Mặc</button>
            </div>
        `;
        body.querySelectorAll('.picker-hero-tile').forEach(tile => {
            tile.onclick = () => {
                selectedHeroId = Number(tile.dataset.hid);
                render();
            };
        });
        body.querySelector('#btnCancelEqHeroPick').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmEqHeroPick').onclick = () => {
            closeItemSelectModal();
            runAction(() => GameApi.equipGear(equip.id, selectedHeroId), 'Đã trang bị cho tướng!');
        };
    };
    render();
    modal.style.display = 'flex';
}

async function openInventoryModal(initialTab = null) {
    if (initialTab) {
        state.inventoryTab = initialTab;
    }
    state.selectedInvItemCode = null;
    state.inventoryData = await GameApi.getInventory();
    renderInventoryModal();
    document.getElementById('inventoryModal').style.display = 'flex';
}

function renderInventoryEquipmentTab(body) {
    const all = state.data?.equipments || [];
    const sorted = [...all].sort((a, b) =>
        (b.maxEnhanceLevel - a.maxEnhanceLevel)
        || (b.enhanceLevel - a.enhanceLevel)
        || ((b.equippedHeroId ? 1 : 0) - (a.equippedHeroId ? 1 : 0))
        || (a.id - b.id)
    );
    const items = sorted.filter(eq => state.equipSlotFilter === 'ALL' || eq.slotType === state.equipSlotFilter);
    const selectedEquip = items.find(eq => eq.id === state.selectedEquipId) || items[0] || null;
    state.selectedEquipId = selectedEquip ? selectedEquip.id : null;

    const filterChips = [
        { slot: 'ALL', label: 'Tất cả' },
        { slot: 'WEAPON', label: '⚔️ Vũ Khí' },
        { slot: 'ARMOR', label: '🛡️ Giáp' },
        { slot: 'BOOTS', label: '👢 Giày' },
        { slot: 'ACCESSORY', label: '💍 Phụ Kiện' }
    ].map(c => `<button type="button" class="chip${state.equipSlotFilter === c.slot ? ' active' : ''}" data-slot="${c.slot}">${c.label}</button>`).join('');

    const gridHtml = items.length === 0
        ? '<div class="card" style="text-align:center;color:#94a3b8;font-size:12px;">Chưa có trang bị thuộc loại này. Hãy vượt ải để nhặt thêm!</div>'
        : `<div class="equip-tile-grid">${items.map(eq => {
            const owner = eq.equippedHeroId ? findHero(eq.equippedHeroId) : null;
            const isSel = selectedEquip && eq.id === selectedEquip.id;
            return `
                <button type="button" class="equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                    style="border-color:${isSel ? '#facc15' : eq.gradeColor};box-shadow:inset 0 0 14px ${eq.gradeColor}26;"
                    title="${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}">
                    <span class="equip-tile-lv">+${eq.enhanceLevel}</span>
                    ${eq.canForge ? '<span class="equip-tile-forge" title="Đủ phôi Rèn nâng phẩm">🔨</span>' : ''}
                    <span class="equip-tile-ico">${eq.slotIcon}</span>
                    <span class="equip-tile-name" style="color:${eq.gradeColor};">${eq.gradeName}</span>
                    ${owner ? `<span class="equip-tile-owner">${escapeHtml(owner.name)}</span>` : ''}
                </button>
            `;
        }).join('')}</div>`;

    let detailHtml = '';
    if (selectedEquip) {
        const owner = selectedEquip.equippedHeroId ? findHero(selectedEquip.equippedHeroId) : null;
        detailHtml = `
            <div class="equip-detail-panel" style="border-left-color:${selectedEquip.gradeColor};">
                <div class="equip-head">
                    <div>
                        <strong style="color:${selectedEquip.gradeColor};font-size:13px;">${selectedEquip.slotIcon} ${selectedEquip.slotName} [${selectedEquip.gradeName}] +${selectedEquip.enhanceLevel}/${selectedEquip.maxEnhanceLevel}</strong>
                        <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">${selectedEquip.setName} • ${formatEqStats(selectedEquip)}</div>
                    </div>
                    <span style="font-size:11px;color:${owner ? '#4ade80' : '#94a3b8'};">
                        ${owner ? `Đang mặc: ${escapeHtml(owner.name)}` : 'Chưa mặc'}
                    </span>
                </div>
                <div class="equip-actions">
                    <button type="button" class="btn btn-primary btn-xs btn-enh1" ${selectedEquip.enhanceLevel >= selectedEquip.maxEnhanceLevel ? 'disabled' : ''}>
                        +1 (${fmtNum(selectedEquip.enhanceGoldCost)}🪙)
                    </button>
                    <button type="button" class="btn btn-secondary btn-xs btn-enh5" ${selectedEquip.enhanceLevel >= selectedEquip.maxEnhanceLevel ? 'disabled' : ''}>+5</button>
                    <button type="button" class="btn btn-gold btn-xs btn-forge" ${selectedEquip.canForge ? '' : 'disabled'}>
                        🔨 Rèn (${selectedEquip.forgeGoldCost > 0 ? fmtNum(selectedEquip.forgeGoldCost) + '🪙' : 'Max'})
                    </button>
                    ${owner ? `<button type="button" class="btn btn-secondary btn-xs btn-unequip">Tháo</button>` : ''}
                    <button type="button" class="btn btn-primary btn-xs btn-pick-owner">👤 ${owner ? 'Đổi Tướng' : 'Mặc Tướng'}</button>
                </div>
            </div>
        `;
    }

    body.innerHTML = `
        <div class="row-between" style="margin-bottom:6px;">
            <span class="sub-label" style="margin:0;">Lưới Trang Bị (${items.length}/${all.length})</span>
            <small style="color:#94a3b8;font-size:10px;">Rèn: 2 đồ thừa cùng bậc</small>
        </div>
        <div class="filter-chips" id="invEquipSlotFilters" style="margin-bottom:8px;">${filterChips}</div>
        ${gridHtml}
        ${detailHtml}
    `;

    body.querySelectorAll('#invEquipSlotFilters .chip').forEach(chip => {
        chip.onclick = () => {
            state.equipSlotFilter = chip.dataset.slot;
            renderInventoryEquipmentTab(body);
        };
    });

    body.querySelectorAll('.equip-tile').forEach(tile => {
        tile.onclick = () => {
            state.selectedEquipId = Number(tile.dataset.eqid);
            renderInventoryEquipmentTab(body);
        };
    });

    if (selectedEquip) {
        body.querySelector('.btn-enh1').onclick = () => runAction(() => GameApi.enhanceGear(selectedEquip.id, 1), 'Đã cường hóa +1!');
        body.querySelector('.btn-enh5').onclick = () => runAction(() => GameApi.enhanceGear(selectedEquip.id, 5), 'Đã cường hóa nhanh!');
        body.querySelector('.btn-forge').onclick = () => runAction(() => GameApi.forgeGear(selectedEquip.id), 'Rèn nâng phẩm chất thành công!');
        const unBtn = body.querySelector('.btn-unequip');
        if (unBtn) {
            unBtn.onclick = () => runAction(() => GameApi.unequipGear(selectedEquip.id), 'Đã tháo trang bị!');
        }
        body.querySelector('.btn-pick-owner').onclick = () => openEquipHeroPickerPopup(selectedEquip);
    }
}

function renderInventoryModal() {
    const inv = state.inventoryData;
    const body = document.getElementById('inventoryModalBody');
    const itemsList = inv?.items || [];
    const activeShards = (inv?.heroShards || []).filter(s => s.shards > 0);
    const equipList = state.data?.equipments || [];

    const totalItemQty = itemsList.reduce((sum, it) => sum + (it.quantity || 0), 0);
    const btnItems = document.getElementById('invTabBtnItems');
    const btnShards = document.getElementById('invTabBtnShards');
    const btnEquip = document.getElementById('invTabBtnEquip');
    if (btnItems) btnItems.textContent = `📦 Vật Phẩm (${totalItemQty})`;
    if (btnShards) btnShards.textContent = `🧩 Mảnh (${activeShards.length})`;
    if (btnEquip) btnEquip.textContent = `⚔️ Trang Bị (${equipList.length})`;

    document.querySelectorAll('.subtab-btn[data-invtab]').forEach(b => {
        b.classList.toggle('active', b.dataset.invtab === state.inventoryTab);
    });

    if (state.inventoryTab === 'equipment') {
        renderInventoryEquipmentTab(body);
        return;
    }

    if (state.inventoryTab === 'shards') {
        if (activeShards.length === 0) {
            body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Chưa có mảnh anh hùng nào. Hãy chiêu mộ hoặc mở Rương Mảnh!</div>';
            return;
        }
        body.innerHTML = `
            <div class="sub-label">Mảnh Anh Hùng (${activeShards.length} tướng — chạm để xem/tăng sao)</div>
            <div class="inv-shard-grid">
                ${activeShards.map(s => {
                    const pct = Math.min(100, Math.round((s.shards / 50) * 100));
                    return `
                        <div class="inv-shard-tile" data-heroid="${s.heroId}" data-shards="${s.shards}">
                            <div style="font-size:11px;font-weight:800;color:${s.factionColor};white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(s.name)}</div>
                            <div style="font-size:10px;color:#facc15;">${'★'.repeat(Math.max(1, s.stars || 1))}</div>
                            <div style="font-size:11px;font-weight:800;color:${s.shards >= 50 ? '#4ade80' : s.rarityColor};">${s.shards}/50 mảnh</div>
                            <div class="inv-shard-bar"><div class="inv-shard-fill" style="width:${pct}%;"></div></div>
                        </div>
                    `;
                }).join('')}
            </div>
        `;
        body.querySelectorAll('.inv-shard-tile').forEach(card => {
            card.onclick = () => {
                const hid = Number(card.dataset.heroid);
                const shardCount = Number(card.dataset.shards || 0);
                const h = findHero(hid);
                if (!h) return;
                document.getElementById('inventoryModal').style.display = 'none';
                state.selectedCodexCode = null;
                state.selectedHeroId = h.id;
                state.heroModalTab = shardCount >= 50 ? 'upgrade' : 'stats';
                state.pickerSlotType = null;
                renderHeroModal(h);
                document.getElementById('heroModal').style.display = 'flex';
            };
        });
        return;
    }

    const selectedItem = state.selectedInvItemCode
        ? (itemsList.find(it => it.code === state.selectedInvItemCode) || null)
        : null;
    state.selectedInvItemCode = selectedItem ? selectedItem.code : null;

    if (itemsList.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Túi vật phẩm đang trống. Hãy vượt Tháp, Săn Boss hoặc mua ở Cửa Hàng!</div>';
        return;
    }

    const itemsGridHtml = `
        <div class="equip-tile-grid">
            ${itemsList.map(it => {
                const isSel = selectedItem && it.code === selectedItem.code;
                const borderCol = isSel ? '#facc15' : (it.requiresHeroSelection ? '#a855f7' : '#38bdf8');
                return `
                    <button type="button" class="equip-tile inv-item-tile${isSel ? ' selected' : ''}" data-itemcode="${it.code}"
                        style="border-color:${borderCol};box-shadow:inset 0 0 14px ${borderCol}26;">
                        <span class="equip-tile-ico">${it.icon}</span>
                        <span class="inv-item-qty">x${it.quantity}</span>
                    </button>
                `;
            }).join('')}
        </div>
    `;

    const itemDetailHtml = selectedItem ? `
        <div class="equip-detail-panel" style="border-left-color:${selectedItem.requiresHeroSelection ? '#a855f7' : '#facc15'};">
            <div class="equip-head">
                <div>
                    <strong style="color:#f8fafc;font-size:13px;">${selectedItem.icon} ${escapeHtml(selectedItem.name)} <span style="color:#facc15;">(x${selectedItem.quantity})</span></strong>
                    <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">${escapeHtml(selectedItem.description)}</div>
                </div>
            </div>
            <div class="equip-actions" style="justify-content:flex-end;">
                <button type="button" class="btn btn-gold btn-sm" id="btnUseSelectedInvItem">
                    ${selectedItem.requiresHeroSelection ? '🎁 Chọn Mảnh Tướng & Mở' : '✨ Mở / Sử Dụng'}
                </button>
            </div>
        </div>
    ` : '<div style="margin-top:8px;text-align:center;font-size:11px;color:#94a3b8;">Chạm vào ô vật phẩm để xem tên đầy đủ và sử dụng.</div>';

    body.innerHTML = `
        <div class="sub-label">Rương & Vật Phẩm Tiêu Hao (${itemsList.length} loại)</div>
        ${itemsGridHtml}
        ${itemDetailHtml}
    `;

    body.querySelectorAll('.equip-tile[data-itemcode]').forEach(tile => {
        tile.onclick = () => {
            state.selectedInvItemCode = tile.dataset.itemcode;
            renderInventoryModal();
        };
    });

    const useBtn = body.querySelector('#btnUseSelectedInvItem');
    if (useBtn && selectedItem) {
        useBtn.onclick = () => {
            if (selectedItem.requiresHeroSelection) {
                openChestHeroPickerPopup(selectedItem);
                return;
            }
            withActionLock(async () => {
                try {
                    const res = await GameApi.openInventoryItem(selectedItem.code, null);
                    showToast(res.message);
                    state.inventoryData = await GameApi.getInventory();
                    await refreshState();
                    renderInventoryModal();
                } catch (e) { showToast(e.message, true); }
            });
        };
    }
}

async function openShopModal() {
    state.shopData = await GameApi.getShop();
    renderShopModal();
    document.getElementById('shopModal').style.display = 'flex';
}

function renderShopOfferList(container, offers, btnClass) {
    container.innerHTML = offers.map(o => `
        <div class="offer-card${o.purchased ? ' purchased' : ''}">
            <div>
                <strong style="font-size:13px;">${o.icon} ${o.name}</strong>
                <div style="font-size:11px;color:#94a3b8;">${o.description}</div>
            </div>
            <button class="btn ${o.purchased ? 'btn-secondary' : 'btn-primary'} btn-sm ${btnClass}" data-code="${o.code}" ${o.purchased ? 'disabled' : ''}>
                ${o.purchased ? 'Đã mua' : `${fmtNum(o.price)} ${o.currencyIcon}`}
            </button>
        </div>
    `).join('');
}

function renderShopModal() {
    const shop = state.shopData;
    if (!shop) return;

    const p = state.data.profile;
    document.getElementById('shopBalanceStrip').innerHTML = `
        <div class="stat-chip" title="Vàng: ${fmtNum(p.gold)}"><span>🪙</span><strong>${fmtCompact(p.gold)}</strong></div>
        <div class="stat-chip" title="Kim Cương: ${fmtNum(p.gems)}"><span>💎</span><strong>${fmtCompact(p.gems)}</strong></div>
        <div class="stat-chip" title="Xu Linh Hồn: ${fmtNum(p.soulCoins)}"><span>👻</span><strong>${fmtCompact(p.soulCoins)}</strong></div>
    `;

    const refreshBtn = document.getElementById('btnRefreshShop');
    const freeLeft = shop.refreshesUsedToday < shop.freeRefreshLimit;
    refreshBtn.textContent = freeLeft ? '🔄 Làm Mới (Miễn phí)' : `🔄 Làm Mới (${shop.paidRefreshGems}💎)`;

    const offers = state.shopTab === 'soul' ? shop.soulOffers : shop.generalOffers;
    const body = document.getElementById('shopModalBody');
    renderShopOfferList(body, offers, 'btn-buy-offer');

    body.querySelectorAll('.btn-buy-offer').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.buyShopOffer(btn.dataset.code);
                showToast(res.message);
                await refreshState();
                state.shopData = await GameApi.getShop();
                renderShopModal();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

// ============================================================
// Epic 8: PvP Arena & Guild Modals
// ============================================================
async function openPvpModal() {
    state.pvpData = await GameApi.getArenaOverview();
    const rawDef = state.pvpData.defenseSlotHeroIds || [];
    state.pvpDefenseDraft = Array.from({ length: 5 }, (_, i) => rawDef[i] ?? null);
    renderPvpModal();
    document.getElementById('pvpModal').style.display = 'flex';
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
        const left = pvp.dailyAttemptsLimit - pvp.dailyAttemptsUsed;
        body.innerHTML = `
            <div class="sub-label">Đối thủ gợi ý (${left} lượt còn lại • Tỉ lệ Thắng/Thua: ${pvp.wins}W / ${pvp.losses}L)</div>
            ${pvp.opponents.map(o => `
                <div class="offer-card">
                    <div>
                        <strong style="font-size:13px;">${escapeHtml(o.name)} <span style="color:#facc15;">(${fmtNum(o.rating)} điểm)</span></strong>
                        <div style="font-size:11px;color:#94a3b8;">${escapeHtml(o.title)} • Lực chiến: <strong style="color:#f87171;">${fmtNum(o.combatPower)}</strong></div>
                        <div style="font-size:11px;color:#cbd5e1;margin-top:3px;">${o.heroIcons.join(' ')} • ${escapeHtml(o.auraName)}</div>
                    </div>
                    <button class="btn btn-primary btn-sm btn-pvp-challenge" data-idx="${o.index}" ${left <= 0 ? 'disabled' : ''}>⚔️ Đấu</button>
                </div>
            `).join('')}
        `;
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
                } catch (e) { showToast(e.message, true); }
            });
        });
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
                        <div style="background:rgba(15,23,42,0.7);border:1px solid var(--border-soft);border-radius:8px;padding:6px;">
                            <div style="font-size:10px;color:#94a3b8;margin-bottom:4px;">Ô ${idx + 1}: ${lbl}</div>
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
    document.getElementById('guildModal').style.display = 'flex';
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
                        <strong style="font-size:15px;">${escapeHtml(g.bannerIcon)} ${escapeHtml(g.name)} <span style="color:#facc15;">(Lv.${g.level})</span></strong>
                        <span style="font-size:11px;color:#38bdf8;">${escapeHtml(m.roleTitle)} • ${g.memberCount}/${g.maxMembers} TV</span>
                    </div>
                    <div style="font-size:11px;color:#94a3b8;margin:4px 0;">"${escapeHtml(g.notice)}"</div>
                    <div style="font-size:10px;color:#cbd5e1;">EXP Bang: ${fmtNum(g.exp)} / ${fmtNum(g.nextLevelExp)} (${expPct}%) • Cống hiến của bạn: <strong>${fmtNum(m.totalContribution)}</strong></div>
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
                <div style="display:flex;justify-content:flex-end;">
                    <button class="btn btn-secondary btn-xs" id="btnLeaveGuild">🚪 Rời Bang Hội</button>
                </div>
            `;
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
                try {
                    state.guildData = await GameApi.leaveGuild();
                    showToast('Đã rời Bang Hội.');
                    renderGuildModal();
                } catch (e) { showToast(e.message, true); }
            });
        } else {
            body.innerHTML = `
                <div class="sub-label">Thành Lập Bang Hội Mới (Phí: ${fmtNum(gData.createCostGold)} 🪙)</div>
                <div style="background:rgba(15,23,42,0.7);border:1px solid var(--border-soft);border-radius:10px;padding:10px;margin-bottom:10px;">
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
                <div style="background:rgba(239,68,68,0.12);border:1px solid rgba(239,68,68,0.35);border-radius:12px;padding:12px;margin-bottom:10px;">
                    <div class="row-between">
                        <strong style="font-size:14px;">🐉 Boss Bang Hội — Cấp ${g.bossStage}</strong>
                        <span style="font-size:11px;color:#facc15;">Lượt hôm nay: ${m.bossAttemptsUsedToday}/${m.dailyBossLimit}</span>
                    </div>
                    <div class="guild-hp-track"><div class="guild-hp-fill" style="width:${hpPct}%;"></div></div>
                    <div style="font-size:11px;color:#cbd5e1;">HP chung toàn Bang: <strong>${fmtNum(g.bossCurrentHp)} / ${fmtNum(g.bossMaxHp)}</strong> (${hpPct}%)</div>
                    <div style="font-size:11px;color:#94a3b8;margin-top:6px;">Thưởng mỗi trận: 🪙 2.000 • 📘 1.200 EXP • 🏅 80–140 Xu Bang • Kết liễu: +150 🏅 & +150 💎!</div>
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

// ============================================================
// Epic 9: Quests, Welfare/VIP/Giftcode & Multi-Account Modals
// ============================================================
async function openQuestsModal() {
    state.questData = await GameApi.getQuestsOverview();
    renderQuestsModal();
    document.getElementById('questModal').style.display = 'flex';
}

function renderQuestsModal() {
    const q = state.questData;
    if (!q) return;
    updateNotificationBadges();
    document.getElementById('questClaimableBadge').textContent = String(q.claimableCount || 0);
    document.querySelectorAll('[data-questtab]').forEach(b => b.classList.toggle('active', b.dataset.questtab === state.questTab));

    const list = state.questTab === 'weekly'
        ? q.weekly
        : (state.questTab === 'achievements' ? q.achievements : q.daily);
    const body = document.getElementById('questModalBody');
    body.innerHTML = list.map(item => {
        const pct = Math.min(100, Math.round((item.progress / Math.max(1, item.target)) * 100));
        const btnLabel = item.claimed ? 'Đã Nhận' : (item.completed ? '🎁 Nhận Thưởng' : `${item.progress}/${item.target}`);
        const btnClass = item.claimed ? 'btn-secondary' : (item.completed ? 'btn-gold' : 'btn-secondary');
        return `
            <div class="quest-card">
                <div class="row-between">
                    <div>
                        <strong style="font-size:13px;">${escapeHtml(item.title)}</strong>
                        <div style="font-size:11px;color:#94a3b8;">${escapeHtml(item.description)}</div>
                    </div>
                    <button class="btn ${btnClass} btn-sm btn-claim-quest" data-code="${item.code}" ${item.claimed || !item.completed ? 'disabled' : ''}>${btnLabel}</button>
                </div>
                <div class="quest-bar-track"><div class="quest-bar-fill" style="width:${pct}%;"></div></div>
                <div style="font-size:11px;color:#38bdf8;">Phần thưởng: <strong>${escapeHtml(item.rewardSummary)}</strong></div>
            </div>
        `;
    }).join('');

    body.querySelectorAll('.btn-claim-quest').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.claimQuest(btn.dataset.code);
                showToast(res.message);
                await refreshState();
                state.questData = await GameApi.getQuestsOverview();
                renderQuestsModal();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

async function openWelfareModal() {
    state.welfareData = await GameApi.getWelfareOverview();
    renderWelfareModal();
    document.getElementById('welfareModal').style.display = 'flex';
}

function renderWelfareModal() {
    const w = state.welfareData;
    if (!w) return;
    updateNotificationBadges();
    document.getElementById('welfareVipBadge').textContent = String(w.vipLevel);
    document.querySelectorAll('[data-welfaretab]').forEach(b => b.classList.toggle('active', b.dataset.welfaretab === state.welfareTab));
    const body = document.getElementById('welfareModalBody');

    if (state.welfareTab === 'newbie') {
        body.innerHTML = `
            <div class="sub-label">Điểm Danh 7 Ngày Tân Thủ (${w.loginDaysClaimed}/7 ngày)</div>
            <div class="day-grid">
                ${w.newbieDays.map(d => `
                    <div class="day-card${d.claimed ? ' claimed' : (d.claimableNow ? ' claimable' : '')}">
                        <strong>${escapeHtml(d.title)}</strong>
                        <div style="color:#cbd5e1;margin-top:4px;">${escapeHtml(d.rewardSummary)}</div>
                        <div style="margin-top:4px;font-weight:700;color:${d.claimed ? '#4ade80' : (d.claimableNow ? '#facc15' : '#94a3b8')};">
                            ${d.claimed ? '✅ Đã nhận' : (d.claimableNow ? '🎁 Có thể nhận hôm nay!' : '🔒 Chưa mở')}
                        </div>
                    </div>
                `).join('')}
            </div>
            <button class="btn btn-gold btn-sm" id="btnWelfareCheckIn" style="width:100%;" ${w.canCheckInToday ? '' : 'disabled'}>
                ${w.loginDaysClaimed >= 7 ? '🏆 Đã hoàn tất 7 ngày!' : (w.canCheckInToday ? `🎁 Điểm Danh Ngày ${w.loginDaysClaimed + 1}` : '✅ Hôm nay đã điểm danh')}
            </button>
        `;
        document.getElementById('btnWelfareCheckIn').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.welfareCheckIn();
                showToast(res.message);
                await refreshState();
                state.welfareData = await GameApi.getWelfareOverview();
                renderWelfareModal();
            } catch (e) { showToast(e.message, true); }
        });
    } else if (state.welfareTab === 'vip') {
        const pct = w.vipLevel >= w.maxVipLevel ? 100 : Math.min(100, Math.round((w.vipExp / Math.max(1, w.nextVipExp)) * 100));
        body.innerHTML = `
            <div class="quest-card">
                <div class="row-between">
                    <strong>👑 Cấp hiện tại: VIP ${w.vipLevel} / ${w.maxVipLevel}</strong>
                    <span style="font-size:11px;color:#facc15;">${fmtNum(w.vipExp)} / ${fmtNum(w.nextVipExp)} Điểm VIP</span>
                </div>
                <div class="quest-bar-track"><div class="quest-bar-fill" style="width:${pct}%;"></div></div>
                <div style="font-size:11px;color:#cbd5e1;">Đặc quyền đang có: <strong>+${Math.round(w.afkBonusPct * 100)}%</strong> Rương AFK & Tác Chiến Nhanh • <strong>+${w.extraQuickBattles}</strong> lượt Tác Chiến Nhanh/ngày.</div>
                <div style="font-size:10px;color:#94a3b8;margin-top:4px;">Làm nhiệm vụ, điểm danh 7 ngày & nhập Giftcode để cày điểm VIP hoàn toàn miễn phí!</div>
            </div>
            ${w.vipTiers.map(t => `
                <div class="offer-card${t.giftClaimed ? ' purchased' : ''}">
                    <div>
                        <strong style="font-size:13px;">VIP ${t.level} <span style="color:#94a3b8;">(${fmtNum(t.requiredExp)} điểm)</span></strong>
                        <div style="font-size:11px;color:#4ade80;">+${Math.round(t.afkBonusPct * 100)}% AFK • +${t.extraQuickBattles} Tác Chiến Nhanh</div>
                        <div style="font-size:11px;color:#cbd5e1;">Quà mốc: ${escapeHtml(t.giftSummary)}</div>
                    </div>
                    <button class="btn ${t.unlocked && !t.giftClaimed ? 'btn-gold' : 'btn-secondary'} btn-sm btn-claim-vip" data-level="${t.level}" ${!t.unlocked || t.giftClaimed ? 'disabled' : ''}>
                        ${t.giftClaimed ? 'Đã Nhận' : (t.unlocked ? '🎁 Nhận Quà' : '🔒 Khóa')}
                    </button>
                </div>
            `).join('')}
        `;
        body.querySelectorAll('.btn-claim-vip').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.claimVipGift(Number(btn.dataset.level));
                    showToast(res.message);
                    await refreshState();
                    state.welfareData = await GameApi.getWelfareOverview();
                    renderWelfareModal();
                } catch (e) { showToast(e.message, true); }
            });
        });
    } else if (state.welfareTab === 'giftcode') {
        const redeemedSet = new Set(w.redeemedCodes || []);
        body.innerHTML = `
            <div class="sub-label">Nhập Mã Quà Tặng (Giftcode)</div>
            <div style="display:flex;gap:8px;margin-bottom:10px;">
                <input id="inpGiftcode" class="guild-input" style="margin-bottom:0;" maxlength="30" placeholder="Nhập Giftcode (VD: TANTHU2026)..." />
                <button class="btn btn-gold btn-sm" id="btnRedeemGiftcode">Đổi Quà</button>
            </div>
            <div class="sub-label">Mã Quà Tặng Đang Mở (bấm để điền nhanh)</div>
            <div class="filter-chips" style="margin-bottom:10px;">
                ${(w.sampleGiftcodes || []).map(c => {
                    const used = redeemedSet.has(c);
                    return `<button class="chip btn-sample-code" data-code="${escapeHtml(c)}" ${used ? 'disabled' : ''}>${used ? '✅ ' : '🎟️ '}${escapeHtml(c)}</button>`;
                }).join('')}
            </div>
            <div style="font-size:11px;color:#94a3b8;">Đã đổi: ${w.redeemedCodes?.length ? w.redeemedCodes.map(escapeHtml).join(', ') : 'Chưa có'}</div>
        `;
        body.querySelectorAll('.btn-sample-code').forEach(btn => {
            btn.onclick = () => {
                document.getElementById('inpGiftcode').value = btn.dataset.code;
            };
        });
        document.getElementById('btnRedeemGiftcode').onclick = () => withActionLock(async () => {
            try {
                const code = document.getElementById('inpGiftcode').value;
                const res = await GameApi.redeemGiftcode(code);
                showToast(res.message);
                await refreshState();
                state.welfareData = await GameApi.getWelfareOverview();
                renderWelfareModal();
            } catch (e) { showToast(e.message, true); }
        });
    }
}

async function openAccountModal() {
    state.authStatus = await GameApi.getAuthMe();
    renderAccountModal();
    document.getElementById('accountModal').style.display = 'flex';
}

async function resetClientStateAfterAuth() {
    battleRenderer?.stop();
    document.getElementById('arenaView').style.display = 'none';
    setBattleExpanded(false);
    document.getElementById('campaignListView').style.display = 'block';
    document.getElementById('battleResultModal').style.display = 'none';
    document.getElementById('heroModal').style.display = 'none';
    document.getElementById('inventoryModal').style.display = 'none';
    closeItemSelectModal();
    state.battleContext = null;
    state.pveData = null;
    state.inventoryData = null;
    state.inventoryTab = 'items';
    state.selectedEquipId = null;
    state.selectedInvItemCode = null;
    state.shopData = null;
    state.pvpData = null;
    state.guildData = null;
    state.questData = null;
    state.welfareData = null;
    state.formationDirty = false;
    state.selectedHeroId = null;
    state.authStatus = await GameApi.getAuthMe();
    await refreshState();
    await refreshNotificationBadges().catch(() => {});
}

function renderAccountModal() {
    const auth = state.authStatus;
    const body = document.getElementById('accountModalBody');
    if (auth && auth.authenticated) {
        body.innerHTML = `
            <div class="quest-card">
                <div style="font-size:13px;">Đang đăng nhập: <strong>@${escapeHtml(auth.username)}</strong></div>
                <div style="font-size:12px;color:#94a3b8;margin-top:4px;">Tên nhân vật: <strong style="color:#facc15;">${escapeHtml(auth.displayName)}</strong> (Player #${auth.playerId})</div>
            </div>
            <button class="btn btn-secondary btn-sm" id="btnDoLogout" style="width:100%;">🚪 Đăng Xuất (Chuyển về Chế Độ Khách)</button>
        `;
        document.getElementById('btnDoLogout').onclick = () => withActionLock(async () => {
            try {
                await GameApi.logoutAccount();
                await resetClientStateAfterAuth();
                renderAccountModal();
                showToast('Đã đăng xuất về tài khoản Khách.');
            } catch (e) { showToast(e.message, true); }
        });
        return;
    }

    const isReg = state.accountMode === 'register';
    body.innerHTML = `
        <div class="subtab-bar" style="grid-template-columns:1fr 1fr;margin-bottom:10px;">
            <button class="subtab-btn ${!isReg ? 'active' : ''}" id="btnTabAccLogin">🔑 Đăng Nhập</button>
            <button class="subtab-btn ${isReg ? 'active' : ''}" id="btnTabAccRegister">📝 Đăng Ký Mới</button>
        </div>
        <div style="font-size:11px;color:#94a3b8;margin-bottom:8px;">
            ${isReg ? 'Tài khoản mới khởi tạo nhân vật, tướng, bang hội và xếp hạng độc lập!' : `Đang chơi chế độ Khách (${escapeHtml(auth?.displayName || 'Học Viên #01')}).`}
        </div>
        <input id="inpAuthUsername" class="guild-input" maxlength="24" placeholder="Tên đăng nhập (3–24 ký tự, a-z, 0-9, _)..." />
        ${isReg ? `<input id="inpAuthDisplayName" class="guild-input" maxlength="30" placeholder="Tên hiển thị trong game (tùy chọn)..." />` : ''}
        <input id="inpAuthPassword" type="password" class="guild-input" maxlength="72" placeholder="Mật khẩu (ít nhất 6 ký tự)..." />
        ${isReg ? `
            <label style="display:flex;align-items:center;gap:6px;font-size:11px;color:#cbd5e1;margin-bottom:10px;cursor:pointer;">
                <input type="checkbox" id="chkKeepGuest" />
                <span>Giữ lại toàn bộ tiến độ & tướng của phiên Khách hiện tại</span>
            </label>
        ` : ''}
        <button class="btn btn-gold btn-sm" id="btnSubmitAuth" style="width:100%;">
            ${isReg ? '✨ Tạo Tài Khoản & Vào Game' : '🚀 Đăng Nhập'}
        </button>
    `;
    document.getElementById('btnTabAccLogin').onclick = () => {
        state.accountMode = 'login';
        renderAccountModal();
    };
    document.getElementById('btnTabAccRegister').onclick = () => {
        state.accountMode = 'register';
        renderAccountModal();
    };
    document.getElementById('btnSubmitAuth').onclick = () => withActionLock(async () => {
        try {
            const u = document.getElementById('inpAuthUsername').value;
            const pw = document.getElementById('inpAuthPassword').value;
            if (isReg) {
                const dn = document.getElementById('inpAuthDisplayName').value;
                const keepGuest = Boolean(document.getElementById('chkKeepGuest')?.checked);
                await GameApi.registerAccount(u, pw, dn, keepGuest);
                showToast('Đăng ký & đăng nhập thành công!');
            } else {
                await GameApi.loginAccount(u, pw);
                showToast('Đăng nhập thành công!');
            }
            await resetClientStateAfterAuth();
            document.getElementById('accountModal').style.display = 'none';
        } catch (e) { showToast(e.message, true); }
    });
}

function switchTab(tabName) {
    state.activeTab = tabName;
    document.querySelectorAll('.tab-panel').forEach(p => p.classList.remove('active'));
    document.getElementById(`tab-${tabName}`).classList.add('active');
    document.querySelectorAll('.nav-btn').forEach(b => {
        const isActive = b.dataset.nav === tabName;
        b.classList.toggle('active', isActive);
        if (isActive) {
            b.setAttribute('aria-current', 'page');
        } else {
            b.removeAttribute('aria-current');
        }
    });
    if (tabName !== 'battle') {
        setBattleExpanded(false);
    } else {
        setBattleExpanded(document.getElementById('arenaView')?.style.display !== 'none');
    }
    if (tabName === 'battle' && state.pveSubTab !== 'campaign') {
        refreshPveOverview().catch(e => showToast(e.message, true));
    }
}

function visibleModalBackdrops() {
    return [...document.querySelectorAll('.modal-backdrop')]
        .filter(backdrop => backdrop.style.display !== 'none');
}

function topmostModalBackdrop() {
    const visible = visibleModalBackdrops();
    return visible.find(backdrop => backdrop.classList.contains('modal-layer-top'))
        || visible[visible.length - 1]
        || null;
}

function modalFocusableElements(backdrop) {
    return [...backdrop.querySelectorAll(
        'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
    )].filter(element => element.getClientRects().length > 0);
}

function initializeModalAccessibility() {
    const backdrops = [...document.querySelectorAll('.modal-backdrop')];
    const returnFocus = new WeakMap();
    const openBackdrops = new Set();
    const originalBodyOverflow = document.body.style.overflow;
    const originalRootOverflow = document.documentElement.style.overflow;

    const syncModalLayers = () => {
        const topmost = topmostModalBackdrop();
        const hasOpenModal = Boolean(topmost);
        document.body.style.overflow = hasOpenModal ? 'hidden' : originalBodyOverflow;
        document.documentElement.style.overflow = hasOpenModal ? 'hidden' : originalRootOverflow;
        backdrops.forEach(backdrop => {
            const isBackgroundLayer = backdrop !== topmost && backdrop.style.display !== 'none';
            if (isBackgroundLayer) {
                backdrop.setAttribute('aria-hidden', 'true');
                backdrop.setAttribute('inert', '');
            } else {
                backdrop.removeAttribute('aria-hidden');
                backdrop.removeAttribute('inert');
            }
        });
    };

    const observer = new MutationObserver(records => {
        records.forEach(record => {
            const backdrop = record.target;
            const isOpen = backdrop.style.display !== 'none';
            const wasOpen = openBackdrops.has(backdrop);

            if (isOpen && !wasOpen) {
                openBackdrops.add(backdrop);
                returnFocus.set(backdrop, document.activeElement);
                const focusable = modalFocusableElements(backdrop);
                const target = focusable[0] || backdrop.querySelector('.modal-card');
                if (target) {
                    if (!focusable.length && !target.hasAttribute('tabindex')) {
                        target.setAttribute('tabindex', '-1');
                    }
                    target.focus({ preventScroll: true });
                }
                syncModalLayers();
            } else if (!isOpen && wasOpen) {
                openBackdrops.delete(backdrop);
                syncModalLayers();
                const remaining = visibleModalBackdrops();
                const target = returnFocus.get(backdrop);
                if (target?.isConnected && (!remaining.length || remaining.some(modal => modal.contains(target)))) {
                    requestAnimationFrame(() => target.focus({ preventScroll: true }));
                }
            }
        });
    });

    backdrops.forEach(backdrop => observer.observe(backdrop, {
        attributes: true,
        attributeFilter: ['style']
    }));

    backdrops.forEach(backdrop => {
        backdrop.addEventListener('click', event => {
            if (event.target !== backdrop) return;
            backdrop.style.display = 'none';
            if (backdrop.id === 'heroModal') closeHeroModal();
        });
    });

    document.addEventListener('keydown', event => {
        const backdrop = topmostModalBackdrop();
        if (!backdrop) return;

        if (event.key === 'Escape') {
            event.preventDefault();
            backdrop.style.display = 'none';
            if (backdrop.id === 'heroModal') closeHeroModal();
            return;
        }

        if (event.key !== 'Tab') return;
        const focusable = modalFocusableElements(backdrop);
        if (!focusable.length) {
            event.preventDefault();
            backdrop.querySelector('.modal-card')?.focus();
            return;
        }

        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if (event.shiftKey && (document.activeElement === first || !backdrop.contains(document.activeElement))) {
            event.preventDefault();
            last.focus();
        } else if (!event.shiftKey && (document.activeElement === last || !backdrop.contains(document.activeElement))) {
            event.preventDefault();
            first.focus();
        }
    });
}

function bindEvents() {
    document.querySelectorAll('[data-trigger]').forEach(btn => {
        btn.addEventListener('click', () => {
            document.getElementById(btn.dataset.trigger)?.click();
        });
    });

    document.querySelectorAll('[data-nav]').forEach(btn => {
        btn.addEventListener('click', () => switchTab(btn.dataset.nav));
    });

    document.querySelectorAll('.subtab-btn[data-herotab]').forEach(btn => {
        btn.addEventListener('click', () => switchHeroSubTab(btn.dataset.herotab));
    });

    document.querySelectorAll('[data-pvetab]').forEach(btn => {
        btn.addEventListener('click', () => switchPveSubTab(btn.dataset.pvetab));
    });

    document.querySelectorAll('[data-shoptab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.shopTab = btn.dataset.shoptab;
            document.querySelectorAll('[data-shoptab]').forEach(b => b.classList.toggle('active', b === btn));
            renderShopModal();
        });
    });

    document.getElementById('btnOpenInventory').addEventListener('click', () => {
        openInventoryModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseInventoryModal').addEventListener('click', () => {
        document.getElementById('inventoryModal').style.display = 'none';
    });
    document.getElementById('btnCloseItemSelectModal').addEventListener('click', () => {
        closeItemSelectModal();
    });
    document.querySelectorAll('.subtab-btn[data-invtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.inventoryTab = btn.dataset.invtab;
            renderInventoryModal();
        });
    });

    document.getElementById('btnOpenShop').addEventListener('click', () => {
        openShopModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseShopModal').addEventListener('click', () => {
        document.getElementById('shopModal').style.display = 'none';
    });

    // Epic 8: PvP & Guild Modal events
    document.getElementById('btnOpenPvp').addEventListener('click', () => {
        openPvpModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnClosePvpModal').addEventListener('click', () => {
        document.getElementById('pvpModal').style.display = 'none';
    });
    document.querySelectorAll('[data-pvptab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.pvpTab = btn.dataset.pvptab;
            renderPvpModal();
        });
    });
    document.getElementById('btnClaimArenaDaily').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimArenaDaily();
            showToast(res.message);
            await refreshState();
            state.pvpData = await GameApi.getArenaOverview();
            renderPvpModal();
        } catch (e) { showToast(e.message, true); }
    }));

    document.getElementById('btnOpenGuild').addEventListener('click', () => {
        openGuildModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseGuildModal').addEventListener('click', () => {
        document.getElementById('guildModal').style.display = 'none';
    });
    document.querySelectorAll('[data-guildtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.guildTab = btn.dataset.guildtab;
            renderGuildModal();
        });
    });

    // Epic 9: Quest, Welfare/VIP & Account modal events
    document.getElementById('btnOpenQuests').addEventListener('click', () => {
        openQuestsModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseQuestModal').addEventListener('click', () => {
        document.getElementById('questModal').style.display = 'none';
    });
    document.querySelectorAll('[data-questtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.questTab = btn.dataset.questtab;
            renderQuestsModal();
        });
    });

    document.getElementById('btnOpenWelfare').addEventListener('click', () => {
        openWelfareModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseWelfareModal').addEventListener('click', () => {
        document.getElementById('welfareModal').style.display = 'none';
    });
    document.querySelectorAll('[data-welfaretab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.welfareTab = btn.dataset.welfaretab;
            renderWelfareModal();
        });
    });

    document.getElementById('btnOpenAccount').addEventListener('click', () => {
        openAccountModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseAccountModal').addEventListener('click', () => {
        document.getElementById('accountModal').style.display = 'none';
    });
    document.getElementById('btnRefreshShop').addEventListener('click', () => withActionLock(async () => {
        try {
            state.shopData = await GameApi.refreshShop();
            await refreshState();
            renderShopModal();
            showToast('Đã làm mới Cửa Hàng!');
        } catch (e) { showToast(e.message, true); }
    }));

    document.getElementById('btnGoPveModes').addEventListener('click', () => {
        switchTab('battle');
        switchPveSubTab('tower');
    });

    document.getElementById('btnGoArtifacts').addEventListener('click', () => {
        switchTab('heroes');
        switchHeroSubTab('artifacts');
    });

    document.getElementById('btnLobbyQuickFight').addEventListener('click', () => {
        const nextStage = Math.min(state.data.stages.length, state.data.profile.highestClearedStage + 1);
        startStageBattle(nextStage);
    });

    initializeModalAccessibility();

    document.getElementById('btnClaimAfk').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimAfk();
            showToast(`Đã nhận: +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`);
            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    document.getElementById('btnQuickBattle').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.quickBattle();
            showToast(`Tác Chiến Nhanh (+2h): +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`);
            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    document.querySelectorAll('#heroFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#heroFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.heroFactionFilter = chip.dataset.faction;
            renderHeroes();
        });
    });

    document.querySelectorAll('#codexFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#codexFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.codexFactionFilter = chip.dataset.faction;
            renderCodex();
        });
    });

    document.getElementById('btnClaimAllCodex').addEventListener('click', () => withActionLock(async () => {
        const claimable = (state.data?.codex || []).filter(c => c.canClaimReward);
        if (claimable.length === 0) return;
        try {
            let totalGained = 0;
            for (const c of claimable) {
                const res = await GameApi.claimCodexReward(c.templateCode);
                totalGained += res.gemsGained || 0;
            }
            showToast(`Đã nhận toàn bộ Đồ Giám (${claimable.length} tướng): +${fmtNum(totalGained)} 💎!`);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    document.getElementById('btnCloseHeroModal').addEventListener('click', () => {
        closeHeroModal();
    });

    document.getElementById('btnSaveFormation').addEventListener('click', () => withActionLock(async () => {
        try {
            const payload = {
                pattern: state.draftPattern,
                slots: state.draftSlots.map((heroInstanceId, slotIndex) => ({ slotIndex, heroInstanceId }))
            };
            state.data = await GameApi.updateFormation(payload);
            state.afkLoadedAt = Date.now();
            state.formationDirty = false;
            renderAll();
            showToast('Đã lưu đội hình & cập nhật Hào Quang!');
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    const handleSummon = (count) => withActionLock(async () => {
        try {
            const res = await GameApi.summon(count);
            const card = document.getElementById('summonResultCard');
            const grid = document.getElementById('summonResultGrid');
            card.style.display = 'block';
            grid.innerHTML = '';
            for (const p of res.pulls) {
                const div = document.createElement('div');
                div.className = 'pull-card';
                div.style.borderColor = p.rarityColor;
                div.innerHTML = `
                    ${heroAvatarHtml(p, 42)}
                    <div>
                        <div style="font-size:11px;font-weight:800;color:${p.rarityColor}">${p.rarity} • ${p.newHero ? 'MỚI!' : `+${p.shardsGained} Mảnh`}</div>
                        <div style="font-size:12px;font-weight:700;">${p.name}</div>
                        <div style="font-size:10px;color:${p.factionColor}">${p.factionName}</div>
                    </div>
                `;
                grid.appendChild(div);
            }
            showToast(`Triệu hồi x${count} thành công!`);
            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    });

    document.getElementById('btnSummon1').addEventListener('click', () => handleSummon(1));
    document.getElementById('btnSummon10').addEventListener('click', () => handleSummon(10));

    document.getElementById('btnBackToStages').addEventListener('click', () => {
        const mode = state.battleContext?.mode;
        battleRenderer?.stop();
        document.getElementById('arenaView').style.display = 'none';
        setBattleExpanded(false);
        document.getElementById('campaignListView').style.display = 'block';
        if (mode === 'arena') {
            switchTab('lobby');
            openPvpModal().catch(e => showToast(e.message, true));
        } else if (mode === 'guild_boss') {
            switchTab('lobby');
            openGuildModal().catch(e => showToast(e.message, true));
        }
    });

    document.getElementById('btnSpeedToggle').addEventListener('click', (e) => {
        state.speedMultiplier = state.speedMultiplier >= 3 ? 1 : state.speedMultiplier + 1;
        e.target.textContent = `x${state.speedMultiplier}`;
        battleRenderer?.setSpeed(state.speedMultiplier);
    });

    document.getElementById('btnSkipBattle').addEventListener('click', () => {
        battleRenderer?.skipToEnd();
    });

    document.getElementById('btnToggleBattleLog').addEventListener('click', () => {
        const box = document.getElementById('battleLogBox');
        box.style.display = box.style.display === 'none' ? 'block' : 'none';
    });

    document.getElementById('btnRetryStage').addEventListener('click', () => {
        const ctx = state.battleContext;
        if (!ctx) return;
        if (ctx.mode === 'campaign') startStageBattle(ctx.stageNumber);
        else if (ctx.mode === 'tower') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleEndlessTower(), { mode: 'tower' }); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'faction') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleFactionTower(ctx.faction), { mode: 'faction', faction: ctx.faction }); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'dungeon') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleDungeon(ctx.type, ctx.tier), ctx); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'boss') withActionLock(async () => {
            try {
                const res = await GameApi.battleWorldBoss();
                launchArenaReport(res.report, { mode: 'boss', damageDealt: res.damageDealt, dailyTotalDamage: res.dailyTotalDamage });
            } catch (e) { showToast(e.message, true); }
        });
    });

    document.getElementById('btnNextStage').addEventListener('click', () => {
        runNextStageOrFloor(state.battleContext, state.lastReport);
    });
}

async function boot() {
    bindEvents();
    try {
        state.authStatus = await GameApi.getAuthMe();
    } catch {
        state.authStatus = null;
    }
    await refreshState();
    setInterval(updateAfkTick, 1000);
    assetLoader.init().then(() => renderAll());
    refreshNotificationBadges().catch(() => {});
}

boot().catch(err => {
    console.error(err);
    showToast('Không thể khởi tạo dữ liệu game.', true);
});
