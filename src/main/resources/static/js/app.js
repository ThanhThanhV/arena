import { GameApi } from './api.js?v=hvbv125';
import { AssetLoader } from './asset-loader.js?v=hvbv123';
import { BattleCanvasRenderer } from './battle-canvas.js?v=hvbv124';
import { mountHeroDetailIdleCanvas } from './idle-animator.js?v=hvbv123';
import {
    renderEquipIcon,
    renderTalentIcon,
    renderSigilIcon,
    renderItemIcon,
    renderArtifactIcon,
    renderRelicIcon,
    renderDuelMonsterIcon
} from './item-icons.js?v=hvbv125';

const state = {
    data: null,
    activeTab: 'lobby',
    heroSubTab: 'heroes',
    duelDiskSubTab: 'disk',
    duelAppraiseDrops: [],
    duelHelpOpen: false,
    pveSubTab: 'campaign',
    shopTab: 'general',
    inventoryTab: 'items',
    selectedEquipId: null,
    selectedInvItemCode: null,
    heroFactionFilter: 'ALL',
    codexFactionFilter: 'ALL',
    formationFactionFilter: 'ALL',
    equipSlotFilter: 'ALL',
    awakenLabTab: 'awaken',
    awakenLabFaction: 'ALL',
    awakenLabHeroId: null,
    awakenLabHelpOpen: false,
    awakenLabReturnIds: [],
    selectedHeroId: null,
    selectedCodexCode: null,
    heroModalTab: 'stats',
    heroStageView: 'art',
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
    closeSkillDetailPopup();
    document.getElementById('heroModal').style.display = 'none';
}

function withPreservedScroll(rootEl, fn, childSelectors = []) {
    if (!rootEl) {
        fn();
        return;
    }
    const rootTop = rootEl.scrollTop || 0;
    const childTops = childSelectors.map(sel => ({
        sel,
        top: rootEl.querySelector(sel)?.scrollTop || 0
    }));
    fn();
    if (rootTop > 0) rootEl.scrollTop = rootTop;
    for (const c of childTops) {
        if (c.top <= 0) continue;
        const target = rootEl.querySelector(c.sel);
        if (target) target.scrollTop = c.top;
    }
}

function fmtPct(v, decimals = 1) {
    const pct = (Number(v) || 0) * 100;
    const rounded = decimals > 0 ? Math.round(pct * 10) / 10 : Math.round(pct);
    return Number.isInteger(rounded) ? `${rounded}%` : `${rounded.toFixed(1)}%`;
}

function openHeroStatsDetailModal(heroLike, customStats = null, subtitle = '') {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    if (!modal || !body || !heroLike) return;

    const s = customStats || heroLike.stats || {};
    const fc = heroLike.factionColor || '#38bdf8';
    const equippedTalents = (heroLike.talents || []).filter(t => t.equipped);
    const setBonuses = (heroLike.activeSetBonuses || []).filter(b => b.twoPieceActive);

    const basicRows = [
        { ico: '❤️', label: 'HP', val: fmtNum(s.hp || 0) },
        { ico: '⚔️', label: 'Công', val: fmtNum(s.atk || 0) },
        { ico: '🛡️', label: 'Thủ', val: fmtNum(s.def || 0) },
        { ico: '⚡', label: 'Tốc Độ', val: fmtNum(s.spd || 0) }
    ];

    const advRows = [
        { ico: '💥', label: 'Bạo kích', val: fmtPct(s.critRate ?? 0), desc: 'Xác suất đánh chí mạng' },
        { ico: '🛡️', label: 'Kháng Bạo', val: fmtPct(s.critResist ?? 0), desc: 'Giảm tỉ lệ bị địch đánh chí mạng' },
        { ico: '🔥', label: 'ST Bạo kích', val: fmtPct(s.critDamage ?? 1.50), desc: 'Hệ số sát thương khi ra đòn chí mạng' },
        { ico: '🎯', label: 'Chính xác', val: fmtPct(s.accuracy ?? 1.00), desc: 'Triệt tiêu tỉ lệ Né tránh của mục tiêu' },
        { ico: '💨', label: 'Né tránh', val: fmtPct(s.dodge ?? 0), desc: 'Xác suất né hoàn toàn đòn đánh thường' },
        { ico: '🗡️', label: 'Xuyên Giáp', val: fmtPct(s.armorPierce ?? 0), desc: 'Bỏ qua một phần Phòng Thủ mục tiêu' },
        { ico: '🔰', label: 'Tăng Sát Thương', val: fmtPct(s.damageBonus ?? 0), desc: 'Tăng trực tiếp sát thương gây ra' },
        { ico: '🧱', label: 'Miễn Thương', val: fmtPct(s.damageReduction ?? 0), desc: 'Giảm trực tiếp sát thương nhận vào' },
        { ico: '✨', label: 'CX Hiệu ứng', val: fmtPct(s.effectHit ?? 0), desc: 'Tăng tỉ lệ gây Choáng/Thiêu/Độc/Phá Giáp' },
        { ico: '💠', label: 'Kháng Hiệu ứng', val: fmtPct(s.effectResist ?? 0), desc: 'Giảm tỉ lệ dính hiệu ứng bất lợi từ địch' },
        { ico: '🩸', label: 'Hút Máu', val: fmtPct(s.lifeSteal ?? 0), desc: 'Hồi HP theo % sát thương trực tiếp gây ra' },
        { ico: '💚', label: 'Hiệu suất Hồi', val: fmtPct(s.healBonus ?? 0), desc: 'Tăng % lượng HP trị liệu & hồi phục' }
    ];

    titleEl.textContent = `Chi Tiết Thuộc Tính • ${heroLike.name}`;
    body.innerHTML = `
        <div class="hv-stat-modal-head">
            ${heroAvatarHtml(heroLike, 44)}
            <div style="flex:1;min-width:0;">
                <div class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(heroLike.name)} <span style="font-size:11px;color:${fc};">(${escapeHtml(heroLike.factionName || '')})</span></div>
                <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(heroLike.roleName || '')}${subtitle ? ` • ${escapeHtml(subtitle)}` : ''}</div>
            </div>
            <div class="hv-stat-modal-pwr">
                <small>LỰC CHIẾN</small>
                <strong>${fmtNum(s.combatPower || 0)}</strong>
            </div>
        </div>

        <div class="hv-upg-sec-head" style="margin:6px 0;">Thuộc tính cơ bản</div>
        <div class="hv-stat-detail-grid basic">
            ${basicRows.map(r => `
                <div class="hv-stat-detail-cell">
                    <span class="hv-sdc-lbl">${r.ico} ${r.label}</span>
                    <strong class="hv-sdc-val">${r.val}</strong>
                </div>
            `).join('')}
        </div>

        <div class="hv-upg-sec-head" style="margin:8px 0 6px;">Thuộc tính nâng cao (Chiến đấu)</div>
        <div class="hv-stat-detail-grid adv">
            ${advRows.map(r => `
                <div class="hv-stat-detail-cell" title="${escapeHtml(r.desc)}">
                    <span class="hv-sdc-lbl">${r.ico} ${r.label}</span>
                    <strong class="hv-sdc-val${r.val !== '0%' ? ' active' : ''}">${r.val}</strong>
                </div>
            `).join('')}
        </div>

        ${setBonuses.length > 0 ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">Hiệu ứng Bộ Trang Bị</div>
            <div class="hv-stat-extra-list">
                ${setBonuses.map(b => `<div class="hv-stat-extra-row">⚔️ <strong>${escapeHtml(b.setName)} (${b.equippedPieces} món):</strong> ${escapeHtml(b.twoPieceDesc)}${b.fourPieceActive ? ` • ${escapeHtml(b.fourPieceDesc)}` : ''}</div>`).join('')}
            </div>
        ` : ''}

        ${equippedTalents.length > 0 ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">Thiên Phú đang kích hoạt</div>
            <div class="hv-stat-extra-list">
                ${equippedTalents.map(t => `<div class="hv-stat-extra-row">${t.icon} <strong>${escapeHtml(t.name)} ${talentRoman(t.grade)}:</strong> ${escapeHtml(t.description)}</div>`).join('')}
            </div>
        ` : ''}

        ${(heroLike?.sigils || []).some(s => s.equipped && s.sigil) ? `
            <div class="hv-upg-sec-head" style="margin:8px 0 5px;">🔮 Ấn Ký đang trang bị</div>
            <div class="hv-stat-extra-list">
                ${(heroLike.sigils || []).filter(s => s.equipped && s.sigil).map(s => {
                    const sg = s.sigil;
                    const skTxt = `${sg.skill1Icon} ${sg.skill1Name} ${talentRoman(sg.skill1Grade)}`
                        + (sg.skill2Code ? ` • ${sg.skill2Icon} ${sg.skill2Name} ${talentRoman(sg.skill2Grade)}` : '');
                    return `<div class="hv-stat-extra-row">${sg.icon} <strong>${escapeHtml(sg.typeName)} [${escapeHtml(sg.gradeName)}]:</strong> ${escapeHtml(sg.statSummary)} (${escapeHtml(skTxt)})</div>`;
                }).join('')}
            </div>
        ` : ''}

        <div class="picker-footer" style="margin-top:10px;">
            <button type="button" class="btn btn-gold btn-sm" id="btnCloseStatsDetail">Đóng</button>
        </div>
    `;

    const btnClose = document.getElementById('btnCloseStatsDetail');
    if (btnClose) btnClose.onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
}

function fmtCompact(n) {
    const val = Number(n || 0);
    const abs = Math.abs(val);
    if (abs >= 999_500_000_000) return `${(val / 1e12).toFixed(2).replace(/\.?0+$/, '')}T`;
    if (abs >= 999_500_000) return `${(val / 1e9).toFixed(2).replace(/\.?0+$/, '')}B`;
    if (abs >= 999_500) return `${(val / 1e6).toFixed(2).replace(/\.?0+$/, '')}M`;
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

let activeToastTimer = null;
let activeToastRemoveTimer = null;

function showToast(message, isError = false) {
    const text = String(message || '').trim();
    if (!text) return;
    const container = document.getElementById('toastContainer');
    if (!container) return;

    if (activeToastTimer) {
        clearTimeout(activeToastTimer);
        activeToastTimer = null;
    }
    if (activeToastRemoveTimer) {
        clearTimeout(activeToastRemoveTimer);
        activeToastRemoveTimer = null;
    }

    const existing = container.firstElementChild;
    const sameKey = `${isError ? 'E' : 'I'}:${text}`;
    let el;
    if (existing && existing.dataset.toastKey === sameKey) {
        const count = (Number(existing.dataset.repeatCount) || 1) + 1;
        existing.dataset.repeatCount = String(count);
        existing.textContent = count > 1 ? `${text} (×${count})` : text;
        existing.classList.remove('is-leaving', 'is-pulse');
        void existing.offsetWidth;
        existing.classList.add('is-pulse');
        el = existing;
    } else {
        container.innerHTML = '';
        el = document.createElement('div');
        el.className = `toast${isError ? ' error' : ''}`;
        el.dataset.toastKey = sameKey;
        el.dataset.repeatCount = '1';
        el.textContent = text;
        container.appendChild(el);
    }

    const duration = isError ? 2800 : 1900;
    activeToastTimer = setTimeout(() => {
        el.classList.add('is-leaving');
        activeToastRemoveTimer = setTimeout(() => {
            if (el.parentNode) el.remove();
        }, 200);
    }, duration);
}

function heroAvatarHtml(hero, size = 54) {
    const img = assetLoader.getHeroAvatar(hero.assetKey);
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
    renderDuelDisk();
    renderArtifacts();
    renderFormation();
    renderSummon();
    if (state.activeTab === 'awaken-lab') {
        renderAwakenLab();
    }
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

    const hasAwakenReady = Boolean(state.data?.heroes?.some(h => h.awakening?.quickReady));
    setVisible('badgeLobbyAwaken', hasAwakenReady);

    const hasStarUpReady = Boolean(state.data?.heroes?.some(h => (h.shards || 0) >= 50 || h.awakening?.quickReady));
    const hasCodexClaimable = Boolean(state.data?.codex?.some(c => c.canClaimReward));
    setVisible('badgeCodexTab', hasCodexClaimable);
    const dd = state.data?.duelDisk;
    const hasDuelAction = Boolean(dd && (dd.canBreakthrough || (dd.monsters || []).some(m => m.canUpgrade)));
    setVisible('badgeDuelDiskTab', hasDuelAction);
    setVisible('badgeNavHeroes', hasStarUpReady || hasCodexClaimable || hasDuelAction);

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
    if (banner) {
        banner.style.backgroundImage = `linear-gradient(180deg, rgba(16, 36, 82, 0.14) 0%, rgba(18, 42, 92, 0.0) 42%, rgba(12, 24, 58, 0.62) 100%), url('/assets/backgrounds/academy_lobby_city.jpg')`;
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
    const topAvatar = document.getElementById('topAvatarRing');
    if (topAvatar) {
        if (leadHero) {
            const topAvaSrc = assetLoader.getHeroAvatar(leadHero.assetKey)?.src || `/assets/avatars/${leadHero.assetKey}.jpg?v=ava2`;
            topAvatar.innerHTML = `<img src="${topAvaSrc}" alt="${escapeHtml(leadHero.name)}" onerror="this.remove();this.parentElement.textContent='HV';">`;
        } else {
            topAvatar.textContent = 'HV';
        }
    }
    const showcaseEl = document.getElementById('lobbyShowcaseHero');
    if (showcaseEl) {
        if (leadHero) {
            const fc = leadHero.factionColor || '#38bdf8';
            const leadIdle = assetLoader.getHeroIdleSheet(leadHero.assetKey);
            const leadSprite = assetLoader.getHeroSprite(leadHero.assetKey);
            showcaseEl.innerHTML = `
                ${leadIdle
                    ? `<canvas class="hv-companion-sprite hv-idle-chibi-canvas" data-idle-key="${escapeHtml(leadHero.assetKey)}" role="img" aria-label="${escapeHtml(leadHero.name)}"></canvas>`
                    : `<img class="hv-companion-sprite" src="/assets/sprites/${leadHero.assetKey}.png" alt="${escapeHtml(leadHero.name)}"
                           onerror="this.onerror=null;this.src='/assets/heroes/${leadHero.assetKey}.jpg';this.style.borderRadius='50%';">`}
                <span class="hv-companion-tag" style="border-color:${fc};">${escapeHtml(leadHero.name)}</span>
            `;
            const lobbyIdleCanvas = showcaseEl.querySelector('canvas.hv-idle-chibi-canvas');
            if (lobbyIdleCanvas) {
                mountHeroDetailIdleCanvas(lobbyIdleCanvas, leadIdle, leadSprite, 0.45, 152);
            }
            showcaseEl.title = `Tướng đại diện: ${leadHero.name} (Lv.${leadHero.level}) — Chạm để xem chi tiết`;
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

function syncBottomNavActive() {
    document.querySelectorAll('.nav-btn[data-nav]').forEach(b => {
        const isHeroNav = b.dataset.nav === 'heroes';
        const active = isHeroNav
            ? (state.activeTab === 'heroes' && state.heroSubTab !== 'artifacts')
            : (b.dataset.nav === state.activeTab);
        b.classList.toggle('active', active);
    });
    const navArt = document.getElementById('btnNavArtifacts');
    if (navArt) {
        navArt.classList.toggle('active', state.activeTab === 'heroes' && state.heroSubTab === 'artifacts');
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
    document.getElementById('subtab-heroes').style.display = subTab === 'heroes' ? 'flex' : 'none';
    document.getElementById('subtab-codex').style.display = subTab === 'codex' ? 'flex' : 'none';
    const ddEl = document.getElementById('subtab-dueldisk');
    if (ddEl) ddEl.style.display = subTab === 'dueldisk' ? 'flex' : 'none';
    document.getElementById('subtab-artifacts').style.display = subTab === 'artifacts' ? 'flex' : 'none';
    if (subTab === 'dueldisk') renderDuelDisk();
    syncBottomNavActive();
}

function formatStarTierLabel(stars) {
    const s = Math.max(1, Number(stars || 1));
    if (s >= 16) return `☀️ Mặt Trời ${s - 15}`;
    if (s >= 11) return `🌙 Trăng Khuyết ${s - 10}`;
    return `${s}★`;
}

function renderTileStarsHtml(stars) {
    const count = Math.max(1, Number(stars || 1));
    if (count <= 5) {
        return `<span class="hv-tstar-gold">${'★'.repeat(count)}</span>`;
    }
    if (count <= 10) {
        return `<span class="hv-twing">🪶</span><span class="hv-tstar-ruby">${count - 5}</span><span class="hv-twing flip">🪶</span>`;
    }
    if (count <= 15) {
        return `<span class="hv-tstar-moon" title="Trăng Khuyết ${count - 10}">🌙${count - 10}</span>`;
    }
    return `<span class="hv-tstar-sun" title="Mặt Trời ${count - 15}">☀️${count - 15}</span>`;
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
            claimAllBtn.textContent = `🎁 +${fmtCompact(totalGems)}💎`;
        } else {
            claimAllBtn.style.display = 'none';
        }
    }

    const filtered = all.filter(c => state.codexFactionFilter === 'ALL' || c.faction === state.codexFactionFilter);
    const grid = document.getElementById('codexGrid');
    if (!grid) return;
    grid.innerHTML = '';

    for (const c of filtered) {
        const artImg = assetLoader.getHeroAvatar(c.assetKey);
        const fc = c.factionColor || '#38bdf8';
        const card = document.createElement('button');
        card.type = 'button';
        card.className = `hv-roster-tile rarity-${c.rarity}${c.owned ? '' : ' codex-unowned'}`;
        card.title = `${c.name} (${c.rarity}) • ${c.factionName} • ${c.roleName}${c.owned ? ' • Đã mở' : ' • Chưa sở hữu'}`;
        card.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${c.roleIcon}</span>
            <span class="hv-tile-lv">${c.rarity}</span>
            ${c.canClaimReward ? '<span class="hv-tile-dot" title="Nhận thưởng Kim Cương Đồ Giám"></span>' : ''}
            ${artImg
                ? `<img class="hv-tile-img" src="${artImg.src}" alt="${escapeHtml(c.name)}">`
                : `<div class="hv-tile-fallback" style="background:linear-gradient(135deg,${c.primaryColor},${c.accentColor});">${escapeHtml(c.name.slice(0, 2).toUpperCase())}</div>`}
            <div class="hv-tile-stars">${renderTileStarsHtml(c.baseStars)}</div>
            ${c.canClaimReward
                ? `<span class="hv-tile-deployed claim-seal">🎁</span>`
                : (c.owned ? `<span class="hv-tile-deployed owned-seal">✓</span>` : '')}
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
    const heroes = state.data.heroes
        .filter(h => state.heroFactionFilter === 'ALL' || h.faction === state.heroFactionFilter)
        .slice()
        .sort((a, b) =>
            ((b.deployedInFormation ? 1 : 0) - (a.deployedInFormation ? 1 : 0))
            || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0))
            || (b.level - a.level)
            || (a.id - b.id)
        );
    document.getElementById('heroCountText').textContent = state.data.heroes.length;

    const grid = document.getElementById('heroGrid');
    grid.innerHTML = '';
    for (const h of heroes) {
        const artImg = assetLoader.getHeroAvatar(h.assetKey);
        const fc = h.factionColor || '#38bdf8';
        const canUpgradeNotice = h.canStarUpByShards || h.canBreakthrough;
        const card = document.createElement('button');
        card.type = 'button';
        card.className = `hv-roster-tile rarity-${h.rarity}${h.deployedInFormation ? ' is-deployed' : ''}`;
        card.title = `${h.name} (${h.rarity} • ${formatStarTierLabel(h.stars)} • Lv.${h.level}) • ${h.factionName} • ⚔️ ${fmtNum(h.stats.combatPower)}`;
        card.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${h.roleIcon}</span>
            <span class="hv-tile-lv">${h.level}</span>
            ${canUpgradeNotice ? '<span class="hv-tile-dot" title="Có thể tăng sao hoặc đột phá"></span>' : ''}
            ${artImg
                ? `<img class="hv-tile-img" src="${artImg.src}" alt="${escapeHtml(h.name)}">`
                : `<div class="hv-tile-fallback" style="background:linear-gradient(135deg,${h.primaryColor},${h.accentColor});">${escapeHtml(h.name.slice(0, 2).toUpperCase())}</div>`}
            <div class="hv-tile-stars">${renderTileStarsHtml(h.stars)}</div>
            ${h.deployedInFormation ? '<span class="hv-tile-deployed">Trận</span>' : ''}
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
        card.className = `artifact-card hv-artifact-comic${a.equipped ? ' equipped' : ''}`;
        card.innerHTML = `
            <div class="row-between" style="gap:8px;align-items:flex-start;">
                <div style="display:flex;align-items:center;gap:10px;min-width:0;">
                    <div class="hv-art-ico-badge" style="border-color:${a.colorHex};">${renderArtifactIcon(a.code, 42)}</div>
                    <div style="min-width:0;">
                        <strong class="hv-art-name" style="color:${a.colorHex};">${escapeHtml(a.name)}</strong>
                        <div class="hv-art-sub">${escapeHtml(a.title)} ${a.unlocked ? `• Cấp ${a.level}/${a.maxLevel}` : '• Chưa mở khóa'}</div>
                    </div>
                </div>
                ${a.equipped ? '<span class="tag-pill hv-art-eq-pill" style="margin:0;white-space:nowrap;">✓ ĐANG TRANG BỊ</span>' : ''}
            </div>
            <div class="hv-art-desc">${escapeHtml(a.description)}</div>
            <div class="hv-art-passive">✨ ${escapeHtml(a.passiveDesc)}</div>
            ${a.unlocked && a.level < a.maxLevel ? `<div class="hv-comic-muted" style="font-size:10.5px;font-weight:800;margin:2px 0 4px;">Chi phí nâng cấp: <strong>${fmtCompact(a.upgradeGoldCost)}🪙</strong> • <strong>${a.upgradeStoneCost}🔮</strong></div>` : ''}
            <div class="equip-actions hv-art-actions">
                ${!a.unlocked ? `
                    <button class="btn btn-gold btn-sm btn-art-unlock" style="flex:1;white-space:nowrap;">🔓 Mở Khóa (${fmtCompact(a.unlockGems)} 💎)</button>
                ` : `
                    ${!a.equipped ? `<button class="btn btn-primary btn-sm btn-art-equip" style="flex:1;white-space:nowrap;">⚡ Trang Bị</button>` : ''}
                    <button class="btn btn-gold btn-sm btn-art-upgrade" style="flex:1;white-space:nowrap;" ${a.level >= a.maxLevel ? 'disabled' : ''}>
                        ${a.level >= a.maxLevel ? '🏆 Đã Tối Đa' : `⬆ Nâng Cấp (Lv.${a.level + 1})`}
                    </button>
                `}
            </div>
        `;
        const unlockBtn = card.querySelector('.btn-art-unlock');
        if (unlockBtn) unlockBtn.onclick = () => runAction(() => GameApi.unlockArtifact(a.code), `Đã mở khóa ${a.name}!`);
        const equipBtn = card.querySelector('.btn-art-equip');
        if (equipBtn) equipBtn.onclick = () => runAction(() => GameApi.equipArtifact(a.code), `Đã trang bị ${a.name}!`);
        const upgBtn = card.querySelector('.btn-art-upgrade');
        if (upgBtn) upgBtn.onclick = () => openArtifactUpgradeModal(a.code);

        grid.appendChild(card);
    }
}

// ============================================================
// Duel Disk System (Học Viện Bá Vương Exact Reference)
// ============================================================
function renderDuelDisk() {
    const host = document.getElementById('subtab-dueldisk');
    const dd = state.data?.duelDisk;
    if (!host || !dd) return;

    const sub = state.duelDiskSubTab || 'disk';
    const p = state.data?.profile || { gold: 0, gems: 0, breakthroughStones: 0 };
    const hasMonsterUpgrade = (dd.monsters || []).some(m => m.canUpgrade);
    const starsHtml = (n) => '★'.repeat(Math.max(1, Math.min(5, Number(n || 1))));

    let innerHtml = '';
    if (sub === 'appraise') {
        const drops = state.duelAppraiseDrops || [];
        const can1 = p.gold >= 12000 && p.gems >= 40;
        const can5 = p.gold >= 60000 && p.gems >= 200;
        innerHtml = `
            <div class="hv-duel-subcard">
                <div class="hv-duel-appraise-stage">
                    <div class="hv-duel-altar-ring">
                        <div class="hv-duel-altar-core">🎴</div>
                    </div>
                    <div class="hv-duel-altar-title">Giám Định Quái Thú Quyết Đấu</div>
                    <div class="hv-duel-altar-sub">Giám định thẻ bài cổ nhận mảnh Quái Thú SSR/SR • Đủ 30 mảnh tự động kích hoạt!</div>
                    <div class="hv-duel-appraise-btns">
                        <button type="button" class="btn btn-primary btn-sm" id="btnDuelAppraise1" ${can1 ? '' : 'disabled'}>
                            🔍 Giám định x1 (12K🪙+40💎)
                        </button>
                        <button type="button" class="btn btn-gold btn-sm" id="btnDuelAppraise5" ${can5 ? '' : 'disabled'}>
                            ✨ Giám định x5 (60K🪙+200💎)
                        </button>
                    </div>
                </div>
                ${drops.length > 0 ? `
                    <div class="hv-upg-sec-head" style="margin:8px 0 6px;">Kết quả giám định vừa nhận</div>
                    <div class="hv-duel-drop-grid">
                        ${drops.map(d => `
                            <div class="hv-duel-drop-tile" style="border-color:${d.colorHex};">
                                <span class="hv-duel-drop-rar" style="background:${d.colorHex};">${d.rarity}</span>
                                ${renderDuelMonsterIcon(d.code, 44)}
                                <div class="hv-duel-drop-name">${escapeHtml(d.name)}</div>
                                <div class="hv-duel-drop-qty">${d.newlyUnlocked ? '✨ MỞ KHÓA!' : `+${d.shardsGained} Mảnh`}</div>
                            </div>
                        `).join('')}
                    </div>
                ` : ''}
            </div>
        `;
    } else if (sub === 'codex') {
        innerHtml = `
            <div class="hv-duel-subcard">
                <div class="hv-duel-codex-list">
                    ${(dd.monsters || []).map(m => {
                        const pct = m.nextShardsCost > 0 ? Math.min(100, Math.round((m.shards / m.nextShardsCost) * 100)) : 100;
                        const isMax = m.unlocked && m.stars >= m.maxStars;
                        return `
                            <div class="hv-duel-codex-card${m.unlocked ? '' : ' locked'}" style="border-left-color:${m.colorHex};">
                                <div class="hv-duel-codex-ico">${renderDuelMonsterIcon(m.code, 52)}</div>
                                <div class="hv-duel-codex-info">
                                    <div class="row-between" style="gap:6px;">
                                        <strong class="hv-comic-title" style="font-size:12.5px;">${escapeHtml(m.name)}</strong>
                                        <span style="font-size:10.5px;font-weight:900;color:${m.colorHex};">${m.unlocked ? starsHtml(m.stars) : 'Chưa mở'}</span>
                                    </div>
                                    <div class="hv-comic-accent" style="font-size:10.5px;margin-top:2px;">⚡ ${escapeHtml(m.skillName)} (Lv.${m.skillLevel})</div>
                                    <div class="hv-comic-muted" style="font-size:9.8px;margin-top:1px;">${escapeHtml(m.skillDesc)}</div>
                                    <div class="row-between" style="gap:6px;margin-top:5px;align-items:center;">
                                        <div style="flex:1;min-width:0;">
                                            <div class="hv-duel-shard-bar"><span style="width:${pct}%;background:${m.colorHex};"></span></div>
                                            <div style="font-size:9.5px;font-weight:800;color:#475569;margin-top:2px;">${isMax ? '🏆 Đã tối đa 5★' : `Mảnh: ${m.shards}/${m.nextShardsCost} • ${fmtCompact(m.nextGoldCost)}🪙`}</div>
                                        </div>
                                        <button type="button" class="btn ${m.unlocked ? 'btn-gold' : 'btn-primary'} btn-xs btn-duel-up-mon" data-mcode="${m.code}" ${m.canUpgrade ? '' : 'disabled'}>
                                            ${isMax ? 'Max' : (m.unlocked ? '⬆ Tăng ★' : '✨ Kích hoạt')}
                                        </button>
                                    </div>
                                </div>
                            </div>
                        `;
                    }).join('')}
                </div>
            </div>
        `;
    } else {
        // MAIN DUEL DISK STAGE (Exact Học Viện Bá Vương Screenshot Layout!)
        const slots = dd.slots || [];
        const badgeCoreText = dd.isMaxed ? 'MAX' : `B.${dd.tier}`;
        innerHtml = `
            <div class="hv-duel-arena-stage">
                <!-- Iconic Cyber-Metallic Duel Disk Wing SVG Backdrop -->
                <svg class="hv-duel-disk-svg" viewBox="0 0 390 178" preserveAspectRatio="xMidYMid meet" aria-hidden="true">
                    <defs>
                        <linearGradient id="ddMetal" x1="0%" y1="0%" x2="0%" y2="100%">
                            <stop offset="0%" stop-color="#e2e8f0"/><stop offset="55%" stop-color="#94a3b8"/><stop offset="100%" stop-color="#475569"/>
                        </linearGradient>
                        <radialGradient id="ddPadGlow" cx="50%" cy="50%" r="50%">
                            <stop offset="0%" stop-color="#ffffff"/><stop offset="50%" stop-color="#38bdf8"/><stop offset="100%" stop-color="#0284c7" stop-opacity="0"/>
                        </radialGradient>
                    </defs>
                    <!-- Center Core Disc -->
                    <ellipse cx="195" cy="48" rx="64" ry="30" fill="#64748b" stroke="#0f172a" stroke-width="3"/>
                    <ellipse cx="195" cy="43" rx="52" ry="23" fill="url(#ddMetal)" stroke="#0f172a" stroke-width="2.5"/>
                    <path d="M168 38 L222 38 L215 92 L175 92 Z" fill="#b91c1c" stroke="#0f172a" stroke-width="2.5"/>
                    <rect x="171" y="29" width="48" height="17" rx="4" fill="#1e1b4b" stroke="#93c5fd" stroke-width="2"/>
                    <text x="195" y="41" text-anchor="middle" font-size="11" font-weight="900" fill="#e0f2fe">${badgeCoreText}</text>
                    <!-- Duel Disk Wing Blade -->
                    <polygon points="16,92 140,86 195,96 250,86 374,92 332,162 195,170 58,162" fill="url(#ddMetal)" stroke="#0f172a" stroke-width="3.2" stroke-linejoin="round"/>
                    <polygon points="28,96 142,91 195,100 248,91 362,96 326,154 195,161 64,154" fill="#cbd5e1" opacity="0.65"/>
                    <!-- 4 Glowing Cyan Holographic Pads -->
                    <ellipse cx="78" cy="118" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="152" cy="130" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="238" cy="130" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="312" cy="118" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                </svg>

                <!-- 4 Interactive Monster Slots Floating Over the 4 Cyan Pads -->
                <div class="hv-duel-pads-row">
                    ${slots.map(sl => {
                        const m = sl.monster;
                        return `
                            <button type="button" class="hv-duel-pad-card pad-${sl.slotIndex}${m ? ' filled' : ' empty'}" data-dslot="${sl.slotIndex}"
                                title="${m ? `${escapeHtml(m.name)} (${m.stars}★) — Chạm để đổi Quái Thú` : 'Chạm để xuất trận Quái Thú'}">
                                <div class="hv-duel-mon-frame" style="border-color:${m ? m.colorHex : '#64748b'};">
                                    ${m ? `
                                        ${renderDuelMonsterIcon(m.code, 46)}
                                        <span class="hv-duel-mon-stars">${starsHtml(m.stars)}</span>
                                    ` : `<span class="hv-duel-mon-plus">+</span>`}
                                </div>
                                <span class="hv-duel-pad-arrow">▾</span>
                            </button>
                        `;
                    }).join('')}
                </div>

                <!-- Slanted White Nameplate & Fiery Combat Power -->
                <div class="hv-duel-nameplate"><span>Duel Disk</span></div>
                <div class="hv-duel-power-line">
                    <span class="hv-duel-pwr-lbl">Lực Chiến Quyết Đấu</span>
                    <strong class="hv-duel-pwr-val">${fmtNum(dd.duelPower)}</strong>
                </div>
            </div>

            <!-- Lower Cream Comic Card (Exact Học Viện Bá Vương Bottom Half) -->
            <div class="hv-duel-lower-card">
                <div class="hv-duel-skill-sec">
                    <div class="hv-duel-skill-left">
                        <div class="hv-duel-skill-lbl">Điều chỉnh kỹ năng</div>
                        <button type="button" class="hv-duel-rotate-btn" id="btnDuelRotateSkills" title="Xoay thứ tự thi triển kỹ năng">🔄</button>
                    </div>
                    <div class="hv-duel-skill-strip">
                        ${slots.map(sl => {
                            const m = sl.monster;
                            if (!m) {
                                return `<div class="hv-duel-sk-box empty" data-dslot="${sl.slotIndex}"><span>Trống</span></div>`;
                            }
                            return `
                                <button type="button" class="hv-duel-sk-box" data-dskcode="${m.code}" style="border-color:${m.colorHex};" title="${escapeHtml(m.skillName)}: ${escapeHtml(m.skillDesc)}">
                                    <span class="hv-duel-sk-lv">${m.skillLevel}</span>
                                    ${renderDuelMonsterIcon(m.code, 42)}
                                    <span class="hv-duel-sk-nm">${escapeHtml(m.skillName)}</span>
                                </button>
                            `;
                        }).join('')}
                    </div>
                </div>

                <div class="hv-duel-lv-strip">
                    <span>Cấp quyết đấu: <strong style="color:#15803d;">${dd.level}/${dd.maxLevelForTier}</strong></span>
                    <span>Bậc quyết đấu: <strong style="color:#15803d;">Bậc ${dd.tier}</strong></span>
                    <button type="button" class="hv-duel-tier-link" id="btnDuelTierPreview">Xem tổng tiến bậc &gt;&gt;</button>
                </div>

                <div class="hv-duel-stat-box">
                    <div class="hv-duel-stat-title">Thuộc tính quyết đấu:</div>
                    <div class="hv-duel-stat-grid">
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">❤️</span><span>HP</span><strong>${fmtNum(dd.hp)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">⚔️</span><span>Công</span><strong>${fmtNum(dd.atk)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">🛡️</span><span>Thủ</span><strong>${fmtNum(dd.def)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">⚡</span><span>Tốc Độ</span><strong>${fmtNum(dd.spd)}</strong></div>
                    </div>
                </div>

                <div class="hv-duel-inh-row">
                    <strong class="hv-duel-inh-pct">Hệ số kế thừa: ${dd.inheritancePct}%</strong>
                    <span class="hv-duel-inh-note">(Thuộc tính kế thừa = Tổng các thuộc tính cơ bản của anh hùng ra trận / 5 × Hệ số kế thừa)</span>
                </div>

                <div class="hv-duel-upgrade-footer">
                    ${dd.isMaxed ? `
                        <div class="hv-duel-max-banner">Đã đủ cấp (Bậc ${dd.maxTier} • Lv.${dd.maxLevel})</div>
                    ` : (dd.needsBreakthrough ? `
                        <div class="hv-duel-cost-txt">Tiến Bậc ${dd.tier + 1}: <strong>${fmtCompact(dd.breakthroughGoldCost)}🪙</strong> • <strong>${fmtCompact(dd.breakthroughStoneCost)}🔮</strong></div>
                        <button type="button" class="btn btn-gold btn-sm" id="btnDuelBreakthrough" ${dd.canBreakthrough ? '' : 'disabled'} style="width:100%;">
                            🔥 Tiến Bậc Quyết Đấu (→ Bậc ${dd.tier + 1})
                        </button>
                    ` : `
                        <div class="hv-duel-cost-txt">Tăng cấp: <strong>${fmtCompact(dd.nextLevelGoldCost)}🪙</strong> • <strong>${fmtCompact(dd.nextLevelStoneCost)}🔮</strong></div>
                        <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;width:100%;">
                            <button type="button" class="btn btn-primary btn-sm" id="btnDuelLv1" ${dd.canLevelUp ? '' : 'disabled'}>⬆ Tăng cấp</button>
                            <button type="button" class="btn btn-gold btn-sm" id="btnDuelLv5" ${dd.canLevelUp ? '' : 'disabled'}>⚡ +5 Cấp</button>
                        </div>
                    `)}
                </div>
            </div>
        `;
    }

    host.innerHTML = `
        <div class="hv-duel-shell">
            <div class="hv-duel-topbar">
                <div class="hv-duel-subtabs">
                    <button type="button" class="hv-duel-stab${sub === 'appraise' ? ' active' : ''}" data-dsub="appraise">Giám định</button>
                    <button type="button" class="hv-duel-stab${sub === 'disk' ? ' active' : ''}" data-dsub="disk">Duel Disk</button>
                    <button type="button" class="hv-duel-stab${sub === 'codex' ? ' active' : ''}" data-dsub="codex">Sổ Tay${hasMonsterUpgrade ? '<span class="notif-dot"></span>' : ''}</button>
                </div>
                <button type="button" class="hv-duel-help-btn" id="btnDuelHelp" title="Quy tắc Duel Disk">?</button>
            </div>
            ${state.duelHelpOpen ? `
                <div class="hv-duel-help-pop">
                    <strong>🎴 Hệ Thống Duel Disk</strong><br>
                    • Xuất trận tối đa <strong>4 Quái Thú Quyết Đấu</strong> trên bàn Duel Disk để tăng chỉ số &amp; hào quang chiến đấu toàn đội.<br>
                    • Tăng <strong>Cấp quyết đấu (1→210)</strong> &amp; <strong>Tiến Bậc (Bậc 1→7)</strong> để tăng <strong>Hệ số kế thừa (10%→40%)</strong> từ đội hình ra trận.<br>
                    • Vào <strong>Giám định</strong> săn mảnh &amp; vào <strong>Sổ Tay</strong> kích hoạt / tăng sao (1★→5★) nâng cấp kỹ năng Quái Thú!
                </div>
            ` : ''}
            <div class="hv-duel-scroll">${innerHtml}</div>
        </div>
    `;

    host.querySelectorAll('[data-dsub]').forEach(b => {
        b.onclick = () => {
            state.duelDiskSubTab = b.dataset.dsub || 'disk';
            renderDuelDisk();
        };
    });
    const btnHelp = document.getElementById('btnDuelHelp');
    if (btnHelp) btnHelp.onclick = () => { state.duelHelpOpen = !state.duelHelpOpen; renderDuelDisk(); };

    host.querySelectorAll('[data-dslot]').forEach(b => {
        b.onclick = () => openDuelSlotPickerModal(Number(b.dataset.dslot));
    });
    host.querySelectorAll('[data-dskcode]').forEach(b => {
        b.onclick = () => {
            const m = (dd.monsters || []).find(x => x.code === b.dataset.dskcode);
            if (m) openDuelMonsterDetailModal(m);
        };
    });
    const btnRotate = document.getElementById('btnDuelRotateSkills');
    if (btnRotate) {
        btnRotate.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.rotateDuelSkills();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
    const btnTierPrev = document.getElementById('btnDuelTierPreview');
    if (btnTierPrev) btnTierPrev.onclick = () => openDuelTierPreviewModal(dd);

    const btnLv1 = document.getElementById('btnDuelLv1');
    if (btnLv1) btnLv1.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskLevelUp(1);
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnLv5 = document.getElementById('btnDuelLv5');
    if (btnLv5) btnLv5.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskLevelUp(5);
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnBt = document.getElementById('btnDuelBreakthrough');
    if (btnBt) btnBt.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskBreakthrough();
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });

    const btnApp1 = document.getElementById('btnDuelAppraise1');
    if (btnApp1) btnApp1.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.appraiseDuelMonsters(1);
            state.duelAppraiseDrops = res.drops || [];
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnApp5 = document.getElementById('btnDuelAppraise5');
    if (btnApp5) btnApp5.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.appraiseDuelMonsters(5);
            state.duelAppraiseDrops = res.drops || [];
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    host.querySelectorAll('.btn-duel-up-mon').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.upgradeDuelMonster(btn.dataset.mcode);
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

function openDuelSlotPickerModal(slotIndex) {
    const dd = state.data?.duelDisk;
    if (!dd) return;
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const unlocked = (dd.monsters || []).filter(m => m.unlocked);
    const current = (dd.slots || []).find(s => s.slotIndex === slotIndex)?.monster || null;

    titleEl.textContent = `Chọn Quái Thú • Ô số ${slotIndex + 1}`;
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:7px;max-height:340px;overflow-y:auto;margin-bottom:8px;">
            ${unlocked.map(m => {
                const isHere = current && current.code === m.code;
                const onOther = m.deployedSlotIndex !== null && m.deployedSlotIndex !== slotIndex;
                return `
                    <div class="hv-talent-detail-box" style="border-left-color:${m.colorHex};margin-bottom:0;display:flex;align-items:center;gap:8px;">
                        ${renderDuelMonsterIcon(m.code, 42)}
                        <div style="flex:1;min-width:0;">
                            <strong class="hv-comic-title" style="font-size:12.5px;">${escapeHtml(m.name)} (${'★'.repeat(m.stars)})</strong>
                            <div class="hv-comic-accent" style="font-size:10.5px;">⚡ ${escapeHtml(m.skillName)}</div>
                            <div class="hv-comic-muted" style="font-size:9.8px;">${onOther ? `Đang ở ô ${m.deployedSlotIndex + 1} (chạm để hoán đổi)` : (isHere ? 'Đang ở ô này' : 'Sẵn sàng xuất trận')}</div>
                        </div>
                        <button type="button" class="btn ${isHere ? 'btn-danger' : 'btn-gold'} btn-xs btn-pick-duel-mon" data-mcode="${isHere ? '' : m.code}">
                            ${isHere ? 'Gỡ' : (onOther ? 'Đổi chỗ' : 'Ra trận')}
                        </button>
                    </div>
                `;
            }).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelPick">Đóng</button>
        </div>
    `;
    body.querySelectorAll('.btn-pick-duel-mon').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.deployDuelSlot(slotIndex, btn.dataset.mcode || null);
                closeItemSelectModal();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    });
    document.getElementById('btnCloseDuelPick').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openDuelMonsterDetailModal(m) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `${m.name}`;
    body.innerHTML = `
        <div class="hv-talent-detail-box" style="border-left-color:${m.colorHex};margin-bottom:8px;">
            <div style="display:flex;align-items:center;gap:10px;">
                ${renderDuelMonsterIcon(m.code, 52)}
                <div style="flex:1;min-width:0;">
                    <strong class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(m.name)} (${'★'.repeat(m.stars)})</strong>
                    <div class="hv-comic-accent" style="font-size:11.5px;margin-top:2px;">⚡ ${escapeHtml(m.skillName)} • Lv.${m.skillLevel}</div>
                    <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">HP +${fmtNum(m.hpBonus)} • Công +${fmtNum(m.atkBonus)} • Thủ +${fmtNum(m.defBonus)} • Tốc +${m.spdBonus}</div>
                </div>
            </div>
        </div>
        <div class="hv-sigil-skill-card" style="border-left-color:${m.colorHex};margin-bottom:8px;">
            <div class="hv-sigil-skill-desc">${escapeHtml(m.skillDesc)}</div>
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelMonDet">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseDuelMonDet').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openDuelTierPreviewModal(dd) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = 'Tổng Tiến Bậc Duel Disk';
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:6px;margin-bottom:8px;">
            ${(dd.tierPreviews || []).map(tp => `
                <div class="hv-talent-detail-box" style="border-left-color:${tp.reached ? '#22c55e' : '#94a3b8'};margin-bottom:0;opacity:${tp.reached ? '1' : '0.78'};">
                    <div class="row-between">
                        <strong class="hv-comic-title" style="font-size:12px;">Bậc ${tp.tier} ${tp.reached ? '✅' : '🔒'}</strong>
                        <span class="hv-comic-next" style="font-size:11px;">Kế thừa: <strong>${tp.inheritancePct}%</strong> • Max Lv.${tp.maxLevel}</span>
                    </div>
                </div>
            `).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelTiers">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseDuelTiers').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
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

function renderHeroStarsHtml(stars) {
    const count = Math.max(1, Number(stars || 1));
    if (count <= 5) {
        return `<span class="hv-stars-gold">${'★'.repeat(count)}</span>`;
    }
    if (count <= 10) {
        const redStars = count - 5;
        return `<span class="hv-wing">🪶</span><span class="hv-stars-crimson">${'★'.repeat(redStars)}</span><span class="hv-stars-num">${count}★</span><span class="hv-wing flip">🪶</span>`;
    }
    if (count <= 15) {
        const moons = count - 10;
        return `<span class="hv-stars-moon">${'🌙'.repeat(moons)}</span><span class="hv-stars-moon-badge">Trăng ${moons}</span>`;
    }
    const suns = Math.min(5, count - 15);
    return `<span class="hv-stars-sun">${'☀️'.repeat(suns)}</span><span class="hv-stars-sun-badge">Mặt Trời ${suns}</span>`;
}

function renderMiniHeroStarsHtml(stars) {
    const count = Math.max(1, Number(stars || 1));
    if (count <= 5) return `<span class="ms-gold">${'★'.repeat(count)}</span>`;
    if (count <= 10) return `<span class="ms-purple">${'★'.repeat(count - 5)}</span>`;
    if (count <= 15) return `<span class="ms-moon">${'🌙'.repeat(count - 10)}</span>`;
    return `<span class="ms-sun">${'☀️'.repeat(Math.min(5, count - 15))}</span>`;
}

function renderTierFlamesHtml(tier) {
    const cur = Math.max(0, Math.min(6, Number(tier || 0)));
    let html = '';
    for (let i = 1; i <= 6; i++) {
        html += `<span class="hv-flame-pip${i <= cur ? ' lit' : ''}">🔥</span>`;
    }
    return html;
}

const SKILL_EFFECT_GLOSSARY = {
    BURN: {
        title: 'Thiêu Đốt',
        desc: (sk) => `Đơn vị kèm trạng thái này mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.3) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    BLEED: {
        title: 'Chảy Máu',
        desc: (sk) => `Đơn vị bị xuất huyết mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.32) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    POISON: {
        title: 'Trúng Độc',
        desc: (sk) => `Đơn vị nhiễm độc mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.32) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    STUN: {
        title: 'Choáng',
        desc: (sk) => `Đơn vị bị choáng không thể hành động và tự động bỏ qua lượt trong ${sk.effectDuration || 1} lượt.`
    },
    FREEZE: {
        title: 'Đóng Băng',
        desc: (sk) => `Đơn vị bị đóng băng không thể hành động trong ${sk.effectDuration || 1} lượt, đồng thời chịu thêm +15% sát thương từ mọi nguồn.`
    },
    SILENCE: {
        title: 'Câm Lặng',
        desc: (sk) => `Đơn vị bị phong ấn kỹ năng chủ động, chỉ có thể sử dụng đòn đánh thường trong ${sk.effectDuration || 2} lượt.`
    },
    DEF_DOWN: {
        title: 'Phá Giáp',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.2) * 100)}% Phòng Thủ của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    ATK_DOWN: {
        title: 'Giảm Công',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.2) * 100)}% Lực Công của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    SPD_DOWN: {
        title: 'Giảm Tốc',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.25) * 100)}% Tốc Độ hành động của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    HEAL_BLOCK: {
        title: 'Cấm Hồi',
        desc: (sk) => `Mục tiêu không thể nhận bất kỳ hiệu ứng hồi phục HP nào trong ${sk.effectDuration || 2} lượt.`
    },
    ATK_UP: {
        title: 'Tăng Công',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.2) * 100)}% Lực Công cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    DEF_UP: {
        title: 'Tăng Thủ',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.25) * 100)}% Phòng Thủ cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    SPD_UP: {
        title: 'Tăng Tốc',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.18) * 100)}% Tốc Độ ra đòn trong ${sk.effectDuration || 2} lượt.`
    },
    CRIT_UP: {
        title: 'Tăng Bạo Kích',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.2) * 100)}% Tỉ lệ Bạo kích cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    SHIELD: {
        title: 'Khiên Năng Lượng',
        desc: (sk) => `Tạo lớp khiên hấp thụ sát thương tương đương ${Math.round((sk.effectPower || 1.4) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt.`
    },
    TAUNT: {
        title: 'Khiêu Khích',
        desc: (sk) => `Thu hút toàn bộ đòn đánh đơn và kỹ năng xuyên hàng dọc của phe địch nhắm vào bản thân trong ${sk.effectDuration || 2} lượt.`
    },
    IMMUNITY: {
        title: 'Miễn Nhiễm',
        desc: (sk) => `Kháng hoàn toàn mọi hiệu ứng bất lợi và khống chế từ kẻ địch trong ${sk.effectDuration || 2} lượt.`
    }
};

function closeSkillDetailPopup() {
    const pop = document.getElementById('skillDetailPopup');
    if (pop) {
        pop.style.display = 'none';
        pop.innerHTML = '';
    }
}

function openSkillDetailPopup(h, skillIdx, forceUnlocked = false) {
    const pop = document.getElementById('skillDetailPopup');
    if (!pop || !h) return;

    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    const skillLv = forceUnlocked ? 4 : Math.max(1, h.awakening?.currentSkillLevel || 1);
    const nextSkillStar = skillLv === 1 ? 6 : (skillLv === 2 ? 8 : (skillLv === 3 ? 10 : null));
    const skillBonusPct = skillLv === 1 ? 0 : (skillLv === 2 ? 12 : (skillLv === 3 ? 25 : 40));

    let name = '';
    let typeLabel = 'Kỹ năng chủ động';
    let icon = '⚡';
    let iconCls = 'sk-active1';
    let desc = '';
    let metaLineHtml = '';
    let glossaryBlocks = [];
    let footerText = nextSkillStar
        ? `Thức Tỉnh lên ${nextSkillStar}★ để nâng toàn bộ kỹ năng lên Lv ${skillLv + 1}`
        : `Kỹ năng đã đạt cấp tối đa (Lv 4 • +40% hiệu quả)`;
    if (skillBonusPct > 0 && nextSkillStar) {
        footerText = `Đang cộng +${skillBonusPct}% hiệu quả • Thức Tỉnh ${nextSkillStar}★ lên Lv ${skillLv + 1}`;
    }

    const buildActiveDetails = (sk, fallbackIcon, cls) => {
        name = sk.name;
        typeLabel = 'Kỹ năng chủ động';
        icon = fallbackIcon;
        iconCls = cls;
        desc = sk.description;
        const hitsNote = (sk.hitCount || 1) > 1 ? ` • ${sk.hitCount} đòn liên kích` : '';
        metaLineHtml = `
            <div class="hv-skp-meta-line">
                Hồi <span class="hv-skp-green">${sk.cooldown}</span> lượt, lượt thứ <span class="hv-skp-green">${sk.firstCastRound}</span> thi triển
            </div>
            <div class="hv-skp-target-line">
                Mục tiêu: <strong>${escapeHtml(targetTypeLabel(sk.targetType))}</strong>${escapeHtml(hitsNote)}
            </div>
        `;
        if (sk.effectType && SKILL_EFFECT_GLOSSARY[sk.effectType]) {
            const g = SKILL_EFFECT_GLOSSARY[sk.effectType];
            glossaryBlocks.push({ title: g.title, text: g.desc(sk) });
        }
        if (sk.selfShieldMult > 0 && sk.effectType !== 'SHIELD') {
            glossaryBlocks.push({
                title: 'Khiên Tự Thân',
                text: `Tự tạo lớp khiên hấp thụ sát thương bằng ${Math.round(sk.selfShieldMult * 100)}% HP tối đa của bản thân trong ${Math.max(2, sk.effectDuration || 2)} lượt.`
            });
        }
        if (sk.grantsTeamShield && sk.effectType !== 'SHIELD') {
            glossaryBlocks.push({
                title: 'Khiên Toàn Đội',
                text: `Ban lớp khiên hấp thụ sát thương bằng ${Math.round((sk.teamShieldMult || 1.2) * 100)}% lực Công cho toàn bộ đồng minh trong ${Math.max(2, sk.effectDuration || 2)} lượt.`
            });
        }
        if (sk.cleansesAllies) {
            glossaryBlocks.push({
                title: 'Thanh Tẩy',
                text: `Xóa bỏ hiệu ứng bất lợi trên mục tiêu đồng minh (ưu tiên giải hiệu ứng khống chế trước).`
            });
        }
        if (sk.dispelsEnemies) {
            glossaryBlocks.push({
                title: 'Giải Buff',
                text: `Xóa bỏ 1 hiệu ứng có lợi ngẫu nhiên (bao gồm Khiên, Tăng Công, Miễn Nhiễm...) đang tồn tại trên mục tiêu địch.`
            });
        }
    };

    if (skillIdx === 1 && h.activeSkill1) {
        buildActiveDetails(h.activeSkill1, '⚡', 'sk-active1');
    } else if (skillIdx === 3 && h.ultimateSkill) {
        buildActiveDetails(h.ultimateSkill, '🔥', 'sk-ult');
    } else if (skillIdx === 2) {
        name = h.passiveName || 'Nội Tại 1';
        typeLabel = 'Kỹ năng bị động';
        icon = '🛡️';
        iconCls = 'sk-passive1';
        desc = h.passiveDesc || '';
        metaLineHtml = p1Unlocked
            ? `<div class="hv-skp-meta-line">Trạng thái: <span class="hv-skp-green">Đã kích hoạt vĩnh viễn</span></div>`
            : `<div class="hv-skp-meta-line">Mở khóa khi Đột phá <span class="hv-skp-green">Bậc 2</span></div>`;
        glossaryBlocks.push({
            title: 'Cơ chế Nội tại Chỉ số',
            text: 'Cộng trực tiếp vào bảng thuộc tính cơ bản của anh hùng trước khi tính Hào Quang Hệ, Trận Pháp và Thần Khí.'
        });
        footerText = p1Unlocked
            ? (skillLv >= 4 ? 'Kỹ năng đã đạt cấp tối đa' : 'Nội tại đang có hiệu lực trong mọi trận đấu')
            : 'Chưa mở khóa — Cần Đột phá lên Bậc 2';
    } else if (skillIdx === 4) {
        name = h.passive2Name || 'Nội Tại 2';
        typeLabel = 'Kỹ năng bị động';
        icon = '✨';
        iconCls = 'sk-passive2';
        desc = h.passive2Desc || '';
        metaLineHtml = p2Unlocked
            ? `<div class="hv-skp-meta-line">Trạng thái: <span class="hv-skp-green">Đã kích hoạt trong chiến đấu</span></div>`
            : `<div class="hv-skp-meta-line">Mở khóa khi Đột phá <span class="hv-skp-green">Bậc 2</span></div>`;
        if (h.normalSkillName) {
            glossaryBlocks.push({
                title: `Đánh thường: ${h.normalSkillName}`,
                text: 'Khi cả Kỹ năng 1 và Tuyệt kỹ đang hồi chiêu, tướng đánh thường gây 100% Công vào địch hàng trước cùng làn ngang.'
            });
        }
        footerText = p2Unlocked
            ? (skillLv >= 4 ? 'Kỹ năng đã đạt cấp tối đa' : 'Tự động kích hoạt khi đạt điều kiện trong trận')
            : 'Chưa mở khóa — Cần Đột phá lên Bậc 2';
    } else {
        return;
    }

    const glossaryHtml = glossaryBlocks.map(b => `
        <div class="hv-skp-glossary">
            <div class="hv-skp-glossary-head">[${escapeHtml(b.title)}]</div>
            <div class="hv-skp-glossary-body">${escapeHtml(b.text)}</div>
        </div>
    `).join('');

    pop.innerHTML = `
        <div class="hv-skill-popup-card" role="dialog" aria-label="Chi tiết kỹ năng">
            <button type="button" class="hv-skp-close" id="btnCloseSkillPop" title="Đóng">✕</button>
            <div class="hv-skp-header">
                <div class="hv-skp-icon-frame ${iconCls}">
                    <span class="hv-skp-icon-glyph">${icon}</span>
                </div>
                <div class="hv-skp-head-meta">
                    <div class="hv-skp-title">${escapeHtml(name)} <span class="hv-skp-lv">Lv ${skillLv}</span></div>
                    <div class="hv-skp-type">Loại: ${escapeHtml(typeLabel)}</div>
                </div>
            </div>
            <div class="hv-skp-divider"></div>
            <div class="hv-skp-desc">${escapeHtml(desc)}</div>
            ${metaLineHtml}
            ${glossaryHtml}
            <div class="hv-skp-footer">${escapeHtml(footerText)}</div>
        </div>
    `;
    pop.style.display = 'flex';
    const closeBtn = document.getElementById('btnCloseSkillPop');
    if (closeBtn) closeBtn.onclick = closeSkillDetailPopup;
    pop.onclick = (e) => {
        if (e.target === pop) closeSkillDetailPopup();
    };
}

function renderSkillQuickStripHtml(h, forceUnlocked = false) {
    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    const items = [
        h.activeSkill1 ? {
            idx: 1, badge: '1', icon: '⚡', cls: 'sk-active1', unlocked: true,
            name: h.activeSkill1.name
        } : null,
        {
            idx: 2, badge: p1Unlocked ? '2' : '🔒', icon: '🛡️', cls: 'sk-passive1', unlocked: p1Unlocked,
            name: h.passiveName
        },
        h.ultimateSkill ? {
            idx: 3, badge: '3', icon: '🔥', cls: 'sk-ult', unlocked: true,
            name: h.ultimateSkill.name
        } : null,
        h.passive2Name ? {
            idx: 4, badge: p2Unlocked ? '4' : '🔒', icon: '✨', cls: 'sk-passive2', unlocked: p2Unlocked,
            name: h.passive2Name
        } : null
    ].filter(Boolean);

    return `
        <div class="hv-skill-grid-2x2">
            ${items.map(sk => `
                <button type="button" class="hv-sk-sq ${sk.cls}${sk.unlocked ? '' : ' locked'}" data-jump-skill="${sk.idx}" title="${escapeHtml(sk.name)}">
                    <span class="hv-sk-sq-badge">${sk.badge}</span>
                    <span class="hv-sk-sq-ico">${sk.icon}</span>
                    <span class="hv-sk-sq-lbl">${escapeHtml(sk.name)}</span>
                </button>
            `).join('')}
        </div>
    `;
}

function renderHeroSkillsListHtml(h, forceUnlocked = false) {
    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    return `
        ${h.activeSkill1 ? `
        <div class="skill-box hv-skill-card sk-active1" data-open-skill-idx="1" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN1</span><strong>⚡</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.activeSkill1.name)}</strong>
                    <span class="hv-skill-pill pill-cyan">Chủ động • L1 • CD ${h.activeSkill1.cooldown}</span>
                </div>
                <div class="hv-skill-target">🎯 ${targetTypeLabel(h.activeSkill1.targetType)}${(h.activeSkill1.hitCount || 1) > 1 ? ` • 💥 ${h.activeSkill1.hitCount} đòn` : ''}</div>
                <div class="hv-skill-desc">${escapeHtml(h.activeSkill1.description)}</div>
            </div>
        </div>` : ''}
        <div class="skill-box hv-skill-card sk-passive1 ${p1Unlocked ? '' : 'locked'}" data-open-skill-idx="2" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN2</span><strong>🛡️</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.passiveName)}</strong>
                    <span class="hv-skill-pill ${p1Unlocked ? 'pill-green' : 'pill-lock'}">${forceUnlocked ? 'Bị động 1 • Bậc 2' : (p1Unlocked ? 'Bị động 1 • Đã mở' : '🔒 Cần Bậc 2')}</span>
                </div>
                <div class="hv-skill-desc">${escapeHtml(h.passiveDesc)}</div>
            </div>
        </div>
        <div class="skill-box hv-skill-card sk-ult" data-open-skill-idx="3" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN3</span><strong>🔥</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.ultimateSkill.name)}</strong>
                    <span class="hv-skill-pill pill-gold">Tuyệt kỹ • L${h.ultimateSkill.firstCastRound} • CD ${h.ultimateSkill.cooldown}</span>
                </div>
                <div class="hv-skill-target" style="color:#fde047;">🎯 ${targetTypeLabel(h.ultimateSkill.targetType)}${(h.ultimateSkill.hitCount || 1) > 1 ? ` • 💥 ${h.ultimateSkill.hitCount} đòn` : ''}</div>
                <div class="hv-skill-desc">${escapeHtml(h.ultimateSkill.description)}</div>
            </div>
        </div>
        ${h.passive2Name ? `
        <div class="skill-box hv-skill-card sk-passive2 ${p2Unlocked ? '' : 'locked'}" data-open-skill-idx="4" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN4</span><strong>✨</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.passive2Name)}</strong>
                    <span class="hv-skill-pill ${p2Unlocked ? 'pill-purple' : 'pill-lock'}">${forceUnlocked ? 'Nội tại • Bậc 2' : (p2Unlocked ? 'Nội tại • Đã mở' : '🔒 Cần Bậc 2')}</span>
                </div>
                <div class="hv-skill-desc">${escapeHtml(h.passive2Desc)}</div>
            </div>
        </div>` : ''}
        <div class="hv-normal-atk-note">
            ⚔️ <strong>Đánh thường (${escapeHtml(h.normalSkillName)}):</strong> Ưu tiên địch hàng trước cùng làn ngang (100% Công) khi cả 2 KN đang hồi chiêu.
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

function renderHeroPreviewDockHtml(activePreviewMode) {
    const primary = [
        { key: 'BASIC', label: '⚔️ Đánh' },
        { key: 'SKILL1', label: '⚡ KN1' },
        { key: 'ULTIMATE', label: '🔥 Tuyệt Kỹ' }
    ];
    const secondary = [
        { key: 'ENTER', label: 'Xuất Trận' },
        { key: 'IDLE', label: 'Idle' },
        { key: 'HURT', label: 'Trúng Đòn' },
        { key: 'DEATH', label: 'Hạ Gục' },
        { key: 'VICTORY', label: 'Thắng' }
    ];
    const spd = state.previewSpeed || 1;
    return `
        <div class="hv-preview-dock">
            <div class="hv-preview-row primary">
                ${primary.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
                <button type="button" class="preview-btn hv-preview-spd${spd > 1 ? ' active' : ''}" id="btnPreviewSpeed">Tốc x${spd}</button>
            </div>
            <div class="hv-preview-row secondary">
                ${secondary.map(m => `<button type="button" class="preview-btn sm${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;
}

function bindModalPreviewCanvas(heroLike, activePreviewMode) {
    const body = document.getElementById('heroModalBody');
    const previewCanvas = document.getElementById('heroPreviewCanvas');
    if (previewCanvas) {
        const rect = previewCanvas.getBoundingClientRect();
        const aspect = (rect.width > 80 && rect.height > 80) ? (rect.height / rect.width) : (780 / 480);
        const logicalH = Math.max(660, Math.min(920, Math.round(480 * aspect)));
        heroPreviewRenderer = new BattleCanvasRenderer(previewCanvas, assetLoader, {
            logicalWidth: 480,
            logicalHeight: logicalH,
            previewMode: false,
            suppressHudRelics: true
        });
        heroPreviewRenderer.setSpeed(state.previewSpeed || 1);
        heroPreviewRenderer.playHeroPreview(heroLike, activePreviewMode);
        body.querySelectorAll('.preview-btn[data-preview]').forEach(btn => {
            btn.onclick = () => {
                const mode = btn.dataset.preview || 'IDLE';
                state.heroPreviewMode = mode;
                body.querySelectorAll('.preview-btn[data-preview]').forEach(b => b.classList.toggle('active', b === btn));
                heroPreviewRenderer?.setSpeed(state.previewSpeed || 1);
                heroPreviewRenderer?.playHeroPreview(heroLike, mode);
            };
        });
        const spdBtn = document.getElementById('btnPreviewSpeed');
        if (spdBtn) {
            spdBtn.onclick = () => {
                state.previewSpeed = (state.previewSpeed || 1) === 1 ? 2 : 1;
                spdBtn.textContent = `Tốc x${state.previewSpeed}`;
                spdBtn.classList.toggle('active', state.previewSpeed > 1);
                heroPreviewRenderer?.setSpeed(state.previewSpeed);
            };
        }
    }
}

function buildHeroStageVisualHtml(heroLike, viewMode) {
    const artImg = assetLoader.getHeroImage(heroLike.assetKey);
    const spriteImg = assetLoader.getHeroSprite(heroLike.assetKey);
    const idleSheet = assetLoader.getHeroIdleSheet(heroLike.assetKey);
    const fc = heroLike.factionColor || '#38bdf8';
    if (viewMode === 'sprite' && (idleSheet || spriteImg)) {
        const chibiMedia = idleSheet
            ? `<canvas class="hv-stage-chibi hv-stage-chibi-canvas" data-idle-key="${escapeHtml(heroLike.assetKey)}" role="img" aria-label="${escapeHtml(heroLike.name)}"></canvas>`
            : `<img class="hv-stage-chibi hv-stage-chibi-still" src="${spriteImg.src}" alt="${escapeHtml(heroLike.name)}">`;
        return `
            <div class="hv-stage-sprite-bg" style="--faction-glow:${fc};">
                <div class="hv-chibi-anchor">
                    <div class="hv-pedestal-ring"></div>
                    ${chibiMedia}
                </div>
            </div>
        `;
    }
    if (artImg) {
        return `<img class="hv-stage-splash" src="${artImg.src}" alt="${escapeHtml(heroLike.name)}">`;
    }
    return `
        <div class="hv-stage-fallback" style="background:linear-gradient(145deg, ${heroLike.primaryColor || fc}, #0b183a);">
            <span>${escapeHtml((heroLike.name || '?').slice(0, 2).toUpperCase())}</span>
        </div>
    `;
}

function mountHeroStageIdleCanvases(rootEl) {
    if (!rootEl) return;
    rootEl.querySelectorAll('canvas.hv-stage-chibi-canvas[data-idle-key]').forEach((canvasEl, idx) => {
        const key = canvasEl.dataset.idleKey;
        const idleSheet = assetLoader.getHeroIdleSheet(key);
        const fallbackImg = assetLoader.getHeroSprite(key);
        mountHeroDetailIdleCanvas(canvasEl, idleSheet, fallbackImg, 0.35 + idx * 0.7);
    });
}

function renderCodexModal(c) {
    const body = document.getElementById('heroModalBody');
    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.codexModalTab || 'stats';
    const statMode = state.codexStatMode || 'max';
    const stageView = state.heroStageView || 'art';
    const shownStats = statMode === 'base' ? c.baseStats : c.maxStats;
    const fc = c.factionColor || '#38bdf8';
    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';
    const heroPreviewModel = {
        ...c,
        level: statMode === 'base' ? 1 : 100,
        stats: shownStats
    };

    const allCodex = state.data?.codex || [];
    const filteredCodex = allCodex.filter(x => state.codexFactionFilter === 'ALL' || x.faction === state.codexFactionFilter);
    const navList = filteredCodex.some(x => x.templateCode === c.templateCode) ? filteredCodex : allCodex;
    const navIdx = navList.findIndex(x => x.templateCode === c.templateCode);
    const canCycle = navList.length > 1 && navIdx >= 0;

    const drawerContentHtml = `<div class="hv-drawer-title">⚡ Bộ Kỹ Năng Anh Hùng</div>${renderHeroSkillsListHtml(c, true)}`;

    body.innerHTML = `
        <div class="hv-ref-screen rarity-${c.rarity} tab-${modalTab}" style="--faction-glow:${fc};">
            <div class="hv-bg-art-layer">
                ${modalTab === 'preview'
                    ? `<canvas id="heroPreviewCanvas" class="hv-preview-arena-canvas" width="480" height="700"></canvas>`
                    : `${buildHeroStageVisualHtml(c, stageView)}<div class="hv-ref-vignette"></div>`}
            </div>

            <!-- TOP HEADER: Crest | Slanted Gold Name Ribbon + Stars | Top-Right Round Icons -->
            <div class="hv-ref-header">
                <div class="hv-grand-crest rarity-${c.rarity}">
                    <span class="hv-crest-wings">⚜</span>
                    <strong>${c.rarity}</strong>
                </div>

                <div class="hv-name-banner-wrap">
                    <div class="hv-name-ribbon">
                        <span class="hv-faction-orb" style="background:${fc};" title="${escapeHtml(c.factionName)}">${c.roleIcon}</span>
                        <h3>${escapeHtml(c.name)}</h3>
                    </div>
                    <div class="hv-star-plate">
                        ${modalTab === 'preview' ? '<span class="hv-preview-tag">⚔️ XEM THỬ 1v5</span>' : renderHeroStarsHtml(statMode === 'base' ? c.baseStars : 20)}
                    </div>
                </div>

                ${modalTab === 'preview' ? `
                <button type="button" class="hv-preview-exit-btn" id="btnExitPreview" title="Quay lại hồ sơ">✕ Thoát</button>
                ` : `
                <div class="hv-top-icon-pair">
                    <button type="button" class="hv-round-ico-btn" id="btnToggleStageView" title="Đổi Tranh / Mô hình Chibi">
                        <span>${stageView === 'sprite' ? '🎨' : '🧍'}</span>
                        <small>${stageView === 'sprite' ? 'Tranh' : 'Chibi'}</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn${c.canClaimReward ? ' pulse-gold' : ''}" id="btnCodexTopReward" title="Đồ Giám" ${c.canClaimReward ? '' : 'disabled'}>
                        <span>${c.owned ? '💎' : '🔒'}</span>
                        <small>Đồ Giám</small>
                    </button>
                </div>
                `}
            </div>

            <!-- LEFT FLOATING STAT + 2x2 SKILL COLUMN (Exact Reference Layout) -->
            ${modalTab === 'stats' ? `
            <div class="hv-ref-left-col">
                <div class="hv-power-line" title="Lực chiến: ${fmtNum(shownStats.combatPower)}">
                    <span class="hv-power-lbl">LỰC CHIẾN</span>
                    <strong class="hv-power-num">${fmtNum(shownStats.combatPower)}</strong>
                </div>
                <div class="hv-role-line">
                    <span class="hv-role-badge" style="color:${fc};">${c.roleIcon}</span>
                    <span>${escapeHtml(c.roleName)} (${escapeHtml(c.factionName)})</span>
                </div>
                <div class="hv-qual-line">
                    <span>💎 Đồ Giám: <strong>+${c.rewardGems}</strong></span>
                    <span class="hv-cap-tag">${c.owned ? 'Đã sở hữu' : 'Chưa có'}</span>
                </div>
                <div class="hv-lv-line">
                    <span>Cấp: <strong>${statMode === 'base' ? '1/30' : '500/500'}</strong></span>
                    <span class="hv-cap-tag">${statMode === 'base' ? 'Cơ bản' : 'Tối đa'}</span>
                </div>
                <div class="hv-tier-line">
                    <span>Tiến bậc:</span>
                    <div class="hv-flame-row">${renderTierFlamesHtml(statMode === 'base' ? 1 : 6)}</div>
                </div>

                <div class="hv-skew-stats">
                    <div class="hv-skew-row">
                        <span class="hv-sk-k">HP</span>
                        <strong class="hv-sk-v">${fmtNum(shownStats.hp)}</strong>
                        <button type="button" class="hv-info-bang" id="btnHeroStatTip" title="Bạo kích: ${Math.round(shownStats.critRate * 100)}%">!</button>
                    </div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Công</span><strong class="hv-sk-v">${fmtNum(shownStats.atk)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Thủ</span><strong class="hv-sk-v">${fmtNum(shownStats.def)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Tốc Độ</span><strong class="hv-sk-v">${fmtNum(shownStats.spd)}</strong></div>
                </div>
                <div class="hv-stat-tip-pop" id="heroStatTipPop" style="display:none;">
                    💥 Bạo kích: <strong>${Math.round(shownStats.critRate * 100)}%</strong> • ${escapeHtml(c.title)}
                </div>

                ${renderSkillQuickStripHtml(c, true)}

                <button type="button" class="hv-form-badge" id="btnFormBadgeToggle">
                    <small>Hình thái:</small>
                    <strong>${stageView === 'sprite' ? 'Chibi' : 'Tranh'}</strong>
                </button>
            </div>
            ` : (modalTab === 'preview' ? '' : `
            <div class="hv-ref-center-drawer">
                <div class="hv-drawer-scroll">${drawerContentHtml}</div>
            </div>
            `)}

            <!-- RIGHT FLOATING VERTICAL TAB RAIL -->
            <div class="hv-ref-right-rail">
                <button type="button" class="hv-rtab${modalTab === 'stats' ? ' active' : ''}" data-codexmodaltab="stats">
                    <span>✨</span><small>Hồ sơ</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'skills' ? ' active' : ''}" data-codexmodaltab="skills">
                    <span>⚡</span><small>Kỹ năng</small>
                </button>
                <button type="button" class="hv-rtab-circle${modalTab === 'preview' ? ' active' : ''}" data-codexmodaltab="preview" title="Xem hoạt ảnh chiến đấu 1v5">
                    🎬
                </button>
            </div>

            <!-- BOTTOM FLOATING ACTION BAR & YELLOW CHEVRON ARROWS -->
            <div class="hv-ref-bottom-bar">
                ${canCycle ? `<button type="button" class="hv-yellow-chevron left" id="btnPrevHero" title="Tướng trước">◀</button>` : '<span class="hv-chevron-spacer"></span>'}

                <div class="hv-ref-bottom-center">
                    ${modalTab === 'stats' ? `
                        <div class="hv-codex-mode-row">
                            <button type="button" class="hv-mini-pill-btn${statMode === 'base' ? ' active' : ''}" data-codexstat="base">Lv.1 • ${c.baseStars}★</button>
                            <button type="button" class="hv-mini-pill-btn${statMode === 'max' ? ' active' : ''}" data-codexstat="max">Lv.500 • Mặt Trời 5</button>
                        </div>
                        ${c.canClaimReward ? `<button class="btn btn-gold btn-sm" id="btnClaimCodexSingle" style="margin-top:4px;width:100%;">🎁 Nhận Thưởng Đồ Giám (+${c.rewardGems} 💎)</button>` : ''}
                    ` : (modalTab === 'preview' ? renderHeroPreviewDockHtml(activePreviewMode) : '')}
                </div>

                ${canCycle ? `<button type="button" class="hv-yellow-chevron right" id="btnNextHero" title="Tướng kế tiếp">▶</button>` : '<span class="hv-chevron-spacer"></span>'}
            </div>
        </div>
    `;

    mountHeroStageIdleCanvases(body);

    const btnExitCodexPrev = document.getElementById('btnExitPreview');
    if (btnExitCodexPrev) {
        btnExitCodexPrev.onclick = () => {
            state.codexModalTab = 'stats';
            renderCodexModal(c);
        };
    }

    body.querySelectorAll('[data-codexmodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.codexModalTab = btn.dataset.codexmodaltab || 'stats';
            renderCodexModal(c);
        };
    });
    body.querySelectorAll('.hv-sk-sq[data-jump-skill]').forEach(tile => {
        tile.onclick = () => {
            openSkillDetailPopup(c, Number(tile.dataset.jumpSkill), true);
        };
    });
    body.querySelectorAll('[data-open-skill-idx]').forEach(card => {
        card.onclick = () => {
            openSkillDetailPopup(c, Number(card.dataset.openSkillIdx), true);
        };
    });
    body.querySelectorAll('[data-codexstat]').forEach(btn => {
        btn.onclick = () => {
            state.codexStatMode = btn.dataset.codexstat || 'max';
            renderCodexModal(c);
        };
    });
    const tipBtn = document.getElementById('btnHeroStatTip');
    if (tipBtn) {
        tipBtn.onclick = () => {
            openHeroStatsDetailModal(c, shownStats, `${statMode === 'base' ? 'Cơ bản Lv.1' : 'Tối đa Lv.100'} • ${c.title || ''}`);
        };
    }
    const doToggleStage = () => {
        state.heroStageView = state.heroStageView === 'sprite' ? 'art' : 'sprite';
        renderCodexModal(c);
    };
    const toggleBtn = document.getElementById('btnToggleStageView');
    if (toggleBtn) toggleBtn.onclick = doToggleStage;
    const formBadge = document.getElementById('btnFormBadgeToggle');
    if (formBadge) formBadge.onclick = doToggleStage;

    if (canCycle) {
        document.getElementById('btnPrevHero').onclick = () => {
            const prev = navList[(navIdx - 1 + navList.length) % navList.length];
            state.selectedCodexCode = prev.templateCode;
            renderCodexModal(prev);
        };
        document.getElementById('btnNextHero').onclick = () => {
            const next = navList[(navIdx + 1) % navList.length];
            state.selectedCodexCode = next.templateCode;
            renderCodexModal(next);
        };
    }
    const doClaimCodex = () => withActionLock(async () => {
        try {
            const res = await GameApi.claimCodexReward(c.templateCode);
            showToast(`Đồ Giám ${res.heroName}: +${fmtNum(res.gemsGained)} 💎!`);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const claimBtn = document.getElementById('btnClaimCodexSingle');
    if (claimBtn) claimBtn.onclick = doClaimCodex;
    const topClaimBtn = document.getElementById('btnCodexTopReward');
    if (topClaimBtn && c.canClaimReward) topClaimBtn.onclick = doClaimCodex;
    bindModalPreviewCanvas(heroPreviewModel, activePreviewMode);
}

function getEquipGradeStars(eq) {
    const maxLv = Number(eq?.maxEnhanceLevel || 0);
    if (maxLv >= 40) return 5;
    if (maxLv >= 30) return 4;
    if (maxLv >= 20) return 3;
    if (maxLv >= 15) return 2;
    return 1;
}

function renderHeroModal(h) {
    const body = document.getElementById('heroModalBody');
    const stageView = state.heroStageView || 'art';
    const fc = h.factionColor || '#38bdf8';

    const slotOrder = [
        { type: 'WEAPON', icon: '⚔️', short: 'Vũ Khí' },
        { type: 'ACCESSORY', icon: '💍', short: 'Phụ Kiện' },
        { type: 'ARMOR', icon: '🛡️', short: 'Giáp' },
        { type: 'BOOTS', icon: '👢', short: 'Giày' }
    ];

    const equippedItems = h.equippedItems || [];
    const equippedCount = equippedItems.length;
    const gearGridTilesHtml = slotOrder.map(s => {
        const eq = equippedItems.find(item => item.slotType === s.type);
        if (eq) {
            const gStars = '★'.repeat(getEquipGradeStars(eq));
            return `
                <button type="button" class="hv-gear-sq modal-gear-slot equipped" data-slot="${s.type}"
                    style="--gear-color:${eq.gradeColor};"
                    title="${s.short} [${eq.gradeName}] +${eq.enhanceLevel} • ${eq.setName} (${formatEqStats(eq)})">
                    <span class="hv-gear-sq-top">Cấp +${eq.enhanceLevel}</span>
                    <span class="hv-gear-sq-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 42)}</span>
                    <span class="hv-gear-sq-stars">${gStars}</span>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-gear-sq modal-gear-slot empty" data-slot="${s.type}" title="${s.short}: Trống — Chạm để mặc">
                <span class="hv-gear-sq-top empty-top">${s.short}</span>
                <span class="hv-gear-sq-ico dimmed">${renderEquipIcon(s.type, 'GUARDIAN', 'BLUE', 36)}</span>
                <span class="hv-gear-sq-plus">+ Mặc</span>
            </button>
        `;
    }).join('');

    const setBonusList = h.activeSetBonuses || [];
    const setBonusHtml = setBonusList.map(b =>
        `<span class="set-chip">✨ ${escapeHtml(b.setName)} (${b.equippedCount}/4): ${escapeHtml(b.twoPieceDesc)}${b.fourPieceActive ? ' + ' + escapeHtml(b.fourPieceDesc) : ''}</span>`
    ).join('');
    const hasTwoSet = setBonusList.length > 0;
    const hasFourSet = setBonusList.some(b => b.fourPieceActive);
    const primarySet = setBonusList[0] || null;

    const allEquips = state.data?.equipments || [];
    const canQuickEquip = slotOrder.some(s =>
        !equippedItems.some(eq => eq.slotType === s.type)
        && allEquips.some(eq => eq.slotType === s.type && !eq.equippedHeroId)
    );

    const fodderHeroes = state.data.heroes.filter(other =>
        other.id !== h.id && other.faction === h.faction && !other.deployedInFormation
    );
    const fodderOptions = fodderHeroes.map(f =>
        `<option value="${f.id}">${escapeHtml(f.name)} (${f.rarity} • Lv.${f.level})</option>`
    ).join('');

    const allHeroes = state.data?.heroes || [];
    const filteredHeroes = allHeroes.filter(hero => state.heroFactionFilter === 'ALL' || hero.faction === state.heroFactionFilter);
    const navList = filteredHeroes.some(hero => hero.id === h.id) ? filteredHeroes : allHeroes;
    const navIdx = navList.findIndex(hero => hero.id === h.id);
    const canCycle = navList.length > 1 && navIdx >= 0;

    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';

    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.heroModalTab || 'stats';
    const needsBreakthrough = h.level >= h.maxLevelForTier && h.tier < 6;
    const isMaxCap = h.level >= h.maxLevelForTier && h.tier >= 6;
    const shardPct = h.starUpShardCost > 0 ? Math.min(100, Math.round((h.shards / h.starUpShardCost) * 100)) : 100;

    const sigilSlots = h.sigils || [];
    const unequippedSigils = (state.data?.sigils || []).filter(sg => !sg.equippedHeroId);
    const hasFreeSigilSlot = sigilSlots.some(sl => sl.unlocked && !sl.equipped) && unequippedSigils.length > 0;
    const sigilSlotsHtml = (sigilSlots.length > 0 ? sigilSlots : [
        { slotIndex: 0, slotLabel: 'Ấn Ký 1', requiredStars: 5, unlocked: h.stars >= 5, equipped: false, sigil: null },
        { slotIndex: 1, slotLabel: 'Ấn Ký 2', requiredStars: 9, unlocked: h.stars >= 9, equipped: false, sigil: null }
    ]).map(sl => {
        if (!sl.unlocked) {
            return `
                <button type="button" class="hv-rune-tile locked modal-sigil-slot" data-sigilslot="${sl.slotIndex}" data-locked="1" data-reqstars="${sl.requiredStars}"
                    title="${escapeHtml(sl.slotLabel)} mở khóa khi tướng đạt ${sl.requiredStars}★">
                    <span class="hv-rune-ico">🔒</span>
                    <small>${sl.requiredStars}★ mở</small>
                </button>
            `;
        }
        if (sl.equipped && sl.sigil) {
            const sg = sl.sigil;
            return `
                <button type="button" class="hv-rune-tile equipped modal-sigil-slot" data-sigilslot="${sl.slotIndex}" data-sigilid="${sg.id}"
                    style="--sigil-col:${sg.gradeColor};"
                    title="${escapeHtml(sg.typeName)} • ${escapeHtml(sg.statSummary)}">
                    <span class="hv-rune-hex">${renderSigilIcon(sg.sigilType, sg.grade, 40)}</span>
                    <small>${escapeHtml(sg.typeName.replace('Ấn ', ''))}</small>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-rune-tile empty modal-sigil-slot" data-sigilslot="${sl.slotIndex}"
                title="${escapeHtml(sl.slotLabel)} — Chạm để gắn Ấn Ký từ túi">
                ${unequippedSigils.length > 0 ? '<span class="notif-dot"></span>' : ''}
                <span class="hv-rune-ico">➕</span>
                <small>${escapeHtml(sl.slotLabel)}</small>
            </button>
        `;
    }).join('');

    const gearLeftColumnHtml = `
        <div class="hv-ref-gear-col">
            <div class="hv-stand-banner" title="${primarySet ? `${primarySet.setName}: ${primarySet.twoPieceDesc}${primarySet.fourPieceActive ? ' + ' + primarySet.fourPieceDesc : ''}` : 'Mặc 2 hoặc 4 món cùng bộ để kích hoạt bộ trang bị'}">
                <div class="hv-stand-text">
                    <strong>${primarySet ? escapeHtml(primarySet.setName) : 'Trang Bị'}</strong>
                    <small>${primarySet ? `Bộ ${primarySet.equippedCount}/4` : `Đang mặc ${equippedCount}/4`}</small>
                </div>
                <span class="hv-stand-orb">${primarySet ? '✨' : '⚔️'}</span>
            </div>

            <div class="hv-gear-grid-2x2">
                ${gearGridTilesHtml}
            </div>

            <div class="hv-rune-row">
                ${sigilSlotsHtml}
            </div>
        </div>
    `;

    // Awakening material selection state per hero (supports real duplicate copies + shards)
    const allHeroesList = state.data?.heroes || [];
    if (!state.awakenDraft || state.awakenDraft.heroId !== h.id || state.awakenDraft.stars !== h.stars) {
        const aw0 = h.awakening;
        const autoSelfCopies = aw0 && aw0.canAwakenFurther
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === h.templateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))
                .slice(0, aw0.selfCopiesNeeded)
                .map(oh => oh.id)
            : [];
        const autoPartnerHero = aw0?.partnerTemplateCode
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw0.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0]
            : null;
        const autoPartnerMode = aw0?.partnerTemplateCode
            ? (autoPartnerHero ? 'HERO' : (aw0.partnerShardsHave >= aw0.partnerShardsNeeded ? 'SHARDS' : null))
            : null;
        state.awakenDraft = {
            heroId: h.id,
            stars: h.stars,
            selfFodderHeroIds: autoSelfCopies,
            partnerMode: autoPartnerMode, // 'HERO' | 'SHARDS' | null
            partnerFodderHeroId: autoPartnerHero ? autoPartnerHero.id : null,
            factionFodderHeroIds: [],
            factionShardHeroIds: []
        };
    }
    const awDraft = state.awakenDraft;
    const aw = h.awakening;

    // Validate draft entries against latest heroes
    awDraft.selfFodderHeroIds = (awDraft.selfFodderHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.id !== h.id && sh.templateCode === h.templateCode && !sh.deployedInFormation;
    });
    if (awDraft.partnerMode === 'HERO') {
        const ph = awDraft.partnerFodderHeroId ? findHero(awDraft.partnerFodderHeroId) : null;
        if (!ph || ph.id === h.id || ph.templateCode !== aw?.partnerTemplateCode || ph.deployedInFormation) {
            const fallbackPartner = allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw?.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0];
            awDraft.partnerFodderHeroId = fallbackPartner ? fallbackPartner.id : null;
            if (!awDraft.partnerFodderHeroId) awDraft.partnerMode = null;
        }
    }
    const reservedOtherIds = new Set([
        ...(awDraft.selfFodderHeroIds || []),
        ...(awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId ? [awDraft.partnerFodderHeroId] : [])
    ]);
    awDraft.factionFodderHeroIds = (awDraft.factionFodderHeroIds || []).filter(fid => {
        const fh = findHero(fid);
        return fh && fh.id !== h.id && fh.faction === h.faction && !fh.deployedInFormation && !reservedOtherIds.has(fid);
    });
    awDraft.factionShardHeroIds = (awDraft.factionShardHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.faction === h.faction && !awDraft.factionFodderHeroIds.includes(sid) && !reservedOtherIds.has(sid);
    });

    const selfByShardsCount = Math.floor((h.shards || 0) / 50);
    const selfSelectedOrAvailable = aw && aw.canAwakenFurther
        ? Math.min(aw.selfCopiesNeeded, awDraft.selfFodderHeroIds.length + selfByShardsCount)
        : 0;
    const selfReady = aw && aw.canAwakenFurther && selfSelectedOrAvailable >= aw.selfCopiesNeeded;
    const partnerSelectedCount = aw?.partnerTemplateCode
        ? ((awDraft.partnerMode === 'SHARDS' && aw.partnerShardsHave >= aw.partnerShardsNeeded)
            || (awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId != null) ? 1 : 0)
        : 1;
    const factionSelectedCount = awDraft.factionFodderHeroIds.length + awDraft.factionShardHeroIds.length;
    const allAwakenSelected = aw && aw.canAwakenFurther
        && selfReady
        && partnerSelectedCount >= 1
        && factionSelectedCount >= aw.factionFoddersNeeded
        && (state.data?.profile?.gold ?? 0) >= aw.goldCost
        && (state.data?.profile?.breakthroughStones ?? 0) >= (aw.stoneCost || 0);

    const selfImg = assetLoader.getHeroAvatar(h.assetKey);
    const partnerImg = aw?.partnerAssetKey ? assetLoader.getHeroAvatar(aw.partnerAssetKey) : null;
    const firstPickedFactionHero = (awDraft.factionFodderHeroIds[0] && findHero(awDraft.factionFodderHeroIds[0]))
        || (awDraft.factionShardHeroIds[0] && findHero(awDraft.factionShardHeroIds[0]))
        || null;
    const firstPickedFactionImg = firstPickedFactionHero ? assetLoader.getHeroAvatar(firstPickedFactionHero.assetKey) : null;
    const ownedStones = state.data?.profile?.breakthroughStones ?? 0;
    const ownedGold = state.data?.profile?.gold ?? 0;
    const hasSelfEligible = !selfReady && ((state.data?.heroes || []).some(oh => oh.id !== h.id && oh.templateCode === h.templateCode && !oh.deployedInFormation) || (h.shards || 0) >= 50);
    const hasPartnerEligible = Boolean(aw?.partnerTemplateCode) && partnerSelectedCount < 1 && (aw.partnerCanUseHero || aw.partnerShardsHave >= aw.partnerShardsNeeded);
    const hasFactionEligible = Boolean(aw?.canAwakenFurther) && factionSelectedCount < aw.factionFoddersNeeded && Boolean(aw.quickReady);

    const awakenLeftColumnHtml = aw ? `
        <div class="hv-ref-awaken-col">
            <div class="hv-power-line" title="Lực chiến: ${fmtNum(h.stats.combatPower)}">
                <span class="hv-power-lbl">LỰC CHIẾN</span>
                <strong class="hv-power-num">${fmtNum(h.stats.combatPower)}</strong>
            </div>

            ${aw.canAwakenFurther ? `
                <div class="hv-awaken-star-row">
                    <div class="hv-awaken-stars-box">${renderHeroStarsHtml(aw.currentStars)}</div>
                    <span class="hv-awaken-arrow">➜</span>
                    <div class="hv-awaken-stars-box">${renderHeroStarsHtml(aw.nextStars)}</div>
                </div>

                <div class="hv-awaken-stat-lines">
                    <div class="hv-awaken-sline">
                        <span>Cấp tối đa:</span>
                        <strong>${aw.currentMaxLevel}</strong>
                        <span class="hv-awaken-arrow sm">➜</span>
                        <strong class="next">${aw.nextMaxLevel}</strong>
                    </div>
                    <div class="hv-awaken-sline">
                        <span>Tất cả kỹ năng:</span>
                        <strong>${aw.currentSkillLevel}</strong>
                        <span class="hv-awaken-arrow sm">➜</span>
                        <strong class="next">${aw.nextSkillLevel}</strong>
                    </div>
                    <div class="hv-awaken-sline">
                        <span>Công/HP tăng:</span>
                        <strong class="next">+${aw.atkBonusPct}% / +${aw.hpBonusPct}%</strong>
                    </div>
                </div>

                <div class="hv-awaken-mat-label">Tiêu hao</div>
                <div class="hv-awaken-mat-row">
                    <button type="button" class="hv-awaken-mat-card${selfReady ? ' ready' : ' lack'}" id="btnAwakenMatSelf"
                        title="Bản thể ${escapeHtml(aw.selfName)}: ${awDraft.selfFodderHeroIds.length} bản thể trùng + ${aw.selfShardsHave} mảnh (Chạm để chọn)">
                        ${hasSelfEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${selfSelectedOrAvailable}/${aw.selfCopiesNeeded}</span>
                            ${selfImg ? `<img src="${selfImg.src}" alt="${escapeHtml(aw.selfName)}">` : `<span class="hv-awaken-mat-fb">${h.roleIcon}</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(Math.min(5, h.stars))}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${escapeHtml(aw.selfName)}</span>
                    </button>

                    ${aw.partnerTemplateCode ? `
                    <button type="button" class="hv-awaken-mat-card${partnerSelectedCount >= 1 ? ' ready' : ' lack'}" id="btnAwakenMatPartner"
                        title="Tướng chỉ định ${escapeHtml(aw.partnerName)}: Chạm để chọn tiêu hao">
                        ${hasPartnerEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${partnerSelectedCount}/1</span>
                            ${partnerImg ? `<img src="${partnerImg.src}" alt="${escapeHtml(aw.partnerName)}">` : `<span class="hv-awaken-mat-fb">👤</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(5)}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${escapeHtml(aw.partnerName)}</span>
                    </button>
                    ` : ''}

                    <button type="button" class="hv-awaken-mat-card qmark${factionSelectedCount >= aw.factionFoddersNeeded ? ' ready' : ' lack'}" id="btnAwakenMatFaction"
                        title="Phôi cùng hệ ${escapeHtml(h.factionName)}: Đã chọn ${factionSelectedCount}/${aw.factionFoddersNeeded} (Chạm để chọn tiêu hao)">
                        ${hasFactionEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame${firstPickedFactionImg ? '' : ' qmark-bg'}">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${factionSelectedCount}/${aw.factionFoddersNeeded}</span>
                            ${firstPickedFactionImg
                                ? `<img src="${firstPickedFactionImg.src}" alt="${escapeHtml(firstPickedFactionHero.name)}">`
                                : `<span class="hv-awaken-qmark">?</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(firstPickedFactionHero ? firstPickedFactionHero.stars : 5)}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${firstPickedFactionHero && aw.factionFoddersNeeded === 1 ? escapeHtml(firstPickedFactionHero.name) : `Hệ ${escapeHtml(h.factionName)}`}</span>
                    </button>
                </div>

                <div class="hv-awaken-refund-note">
                    (Hoàn trả 100% vật liệu dùng khi tăng cấp, tiến bậc anh hùng: Vàng, Exp, Đá Tiến Bậc)
                </div>
            ` : `
                <div class="hv-awaken-max-box">
                    <div class="hv-awaken-stars-box" style="margin-bottom:6px;">${renderHeroStarsHtml(h.stars)}</div>
                    <strong>🏆 Đã đạt Thức Tỉnh Cực Hạn (${formatStarTierLabel(h.stars)})</strong>
                    <div style="font-size:10.5px;color:#fef08a;margin-top:3px;">Cấp tối đa: ${aw.currentMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel}</div>
                </div>
            `}
        </div>
    ` : '';

    const previewDrawerHtml = `
        <div class="hv-drawer-title">🎬 Xem Thử Hoạt Ảnh Chiến Đấu</div>
        <div class="hero-preview-box" style="margin-bottom:0;">
            <canvas id="heroPreviewCanvas" class="hero-preview-canvas" width="440" height="205"></canvas>
            <div class="preview-btn-row">
                ${previewModes.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;

    const talentSlots = h.talents || [];
    const talentEssence = state.data?.profile?.talentEssence ?? 0;
    const allTalentItems = state.data?.talentItems || [];
    const unequippedTalentItems = allTalentItems.filter(ti => !ti.equippedHeroId);
    const equippedTalentCodes = new Set(talentSlots.filter(s => s.equipped).map(s => s.talentCode));
    const hasEquippableTalent = unequippedTalentItems.some(ti => !equippedTalentCodes.has(ti.talentCode));
    const hasTalentActionDot = talentSlots.some(s => (s.unlocked && !s.equipped && hasEquippableTalent) || s.canMerge);
    const activeTalentSummary = talentSlots
        .filter(s => s.equipped)
        .map(s => `<span class="hv-talent-mini-tag" style="border-color:${s.gradeColor};color:${s.gradeColor};">${s.icon} ${escapeHtml(s.name)} (C.${s.grade})</span>`)
        .join(' ');

    const renderTalentSquareTile = (slot) => {
        if (!slot) return '';
        if (!slot.unlocked) {
            return `
                <div class="hv-talent-sq-wrap">
                    <button type="button" class="hv-talent-sq locked" data-slot="${slot.slotIndex}" data-reqstars="${slot.requiredStars}"
                        title="${escapeHtml(slot.slotLabel)} — Mở khóa ở ${slot.requiredStars}★">
                        <span class="hv-talent-lock-ico">🔒</span>
                    </button>
                    <span class="hv-talent-sq-sub">Mở khóa ${slot.requiredStars}★</span>
                </div>
            `;
        }
        if (!slot.equipped) {
            return `
                <div class="hv-talent-sq-wrap">
                    <button type="button" class="hv-talent-sq empty btn-pick-talent" data-slot="${slot.slotIndex}"
                        title="${escapeHtml(slot.slotLabel)} — Chạm để gắn vật phẩm Thiên Phú từ kho">
                        <span class="hv-talent-plus-ico">+</span>
                    </button>
                    <span class="hv-talent-sq-sub open">Trống</span>
                </div>
            `;
        }
        const toneClass = slot.grade >= 4 ? 'grade-4' : (slot.grade === 3 ? 'grade-3' : (slot.grade === 2 ? 'grade-2' : 'grade-1'));
        const catBg = slot.category === 'OFFENSE'
            ? 'radial-gradient(circle at 50% 42%, #fff3b0 0%, #f59e0b 48%, #7c2d12 100%)'
            : (slot.category === 'DEFENSE'
                ? 'radial-gradient(circle at 50% 42%, #e0f2fe 0%, #38bdf8 48%, #1e3a8a 100%)'
                : 'radial-gradient(circle at 50% 42%, #f3e8ff 0%, #a855f7 48%, #3b0764 100%)');
        return `
            <div class="hv-talent-sq-wrap">
                <button type="button" class="hv-talent-sq equipped ${toneClass} btn-open-eq-talent" data-slot="${slot.slotIndex}"
                    style="background:${catBg};border-color:${slot.gradeColor};"
                    title="${escapeHtml(slot.name)} • Cấp ${slot.grade} (${escapeHtml(slot.gradeLabel)}): ${escapeHtml(slot.description)}">
                    <span class="hv-talent-sq-lv">${slot.grade}</span>
                    ${slot.canMerge ? '<span class="hv-talent-sq-dot" title="Đủ 3 vật phẩm để ghép lên cấp!"></span>' : ''}
                    <span class="hv-talent-sq-ico">${renderTalentIcon(slot.talentCode, slot.grade, 46)}</span>
                    <span class="hv-talent-sq-nm">${escapeHtml(slot.name)}</span>
                </button>
                <span class="hv-talent-sq-sub eq" style="color:${slot.gradeColor};">${escapeHtml(slot.gradeLabel)}</span>
            </div>
        `;
    };

    const talentLeftColumnHtml = `
        <div class="hv-ref-talent-col">
            <div class="hv-talent-top-row single">
                <button type="button" class="hv-talent-qbtn" id="btnTalentHelpTip" title="Quy tắc Thiên Phú">?</button>
            </div>
            <div class="hv-talent-help-pop" id="heroTalentHelpPop" style="display:none;">
                <strong>💠 Quy tắc Thiên Phú</strong><br>
                • 3 ô Thiên Phú mở khóa theo mốc sao: <strong>5★ / 7★ / 10★</strong>.<br>
                • Trang bị vật phẩm Thiên Phú từ kho; ghép <strong>3 vật phẩm cùng loại cùng cấp → 1 cấp cao hơn</strong> (Cấp 1 → 4).<br>
                • Không gắn trùng cùng loại Thiên Phú trên 1 tướng.
            </div>
            <div class="hv-talent-col-stack">
                ${renderTalentSquareTile(talentSlots[0])}
                ${renderTalentSquareTile(talentSlots[1])}
                ${renderTalentSquareTile(talentSlots[2])}
            </div>
        </div>
    `;

    // Bảo Khí (Relic System - Học Viện Bá Vương Exact Orbital Layout)
    const relicSlotOrder = [
        { type: 'CROWN', label: 'Vương Miện', pos: 0 },
        { type: 'CHALICE', label: 'Chén Thánh', pos: 1 },
        { type: 'TOME', label: 'Ma Điển', pos: 2 },
        { type: 'PENDANT', label: 'Bảo Liễn', pos: 3 }
    ];
    const heroRelics = h.equippedRelics || [];
    const heroRelicSets = h.activeRelicSetBonuses || [];
    const primaryRelicSet = heroRelicSets[0] || null;
    const unequippedRelics = (state.data?.relics || []).filter(r => !r.equippedHeroId);
    const hasRelicActionDot = heroRelics.length < 4 && unequippedRelics.length > 0;
    const renderRelicStars = (stars) => '★'.repeat(Math.max(1, Math.min(5, Number(stars || 1))));
    const heroArtImg = assetLoader.getHeroAvatar(h.assetKey);

    const relicSlotsOrbitalHtml = relicSlotOrder.map(s => {
        const eq = heroRelics.find(r => r.slotType === s.type);
        if (eq) {
            return `
                <button type="button" class="hv-relic-slot pos-${s.pos} equipped modal-relic-slot"
                    data-rslot="${s.type}" data-relicid="${eq.id}"
                    style="--relic-col:${eq.gradeColor};"
                    title="${escapeHtml(eq.slotName)} [${escapeHtml(eq.setName)}] • ${escapeHtml(eq.statSummary)}">
                    <span class="hv-relic-grade-bar">${escapeHtml(eq.gradeName)}</span>
                    ${eq.enhanceLevel > 0 ? `<span class="hv-relic-enh">+${eq.enhanceLevel}</span>` : ''}
                    <span class="hv-relic-ico">${renderRelicIcon(eq.slotType, eq.setType, eq.grade, 42)}</span>
                    <span class="hv-relic-stars">${renderRelicStars(eq.stars)}</span>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-relic-slot pos-${s.pos} empty modal-relic-slot"
                data-rslot="${s.type}"
                title="${escapeHtml(s.label)} — Chạm để trang bị Bảo Khí">
                <span class="hv-relic-grade-bar empty">${escapeHtml(s.label)}</span>
                <span class="hv-relic-ico dimmed">${renderRelicIcon(s.type, 'VOID_AEGIS', 'RARE', 34)}</span>
                <span class="hv-relic-plus">+ Mặc</span>
            </button>
        `;
    }).join('');

    const relicLeftColumnHtml = `
        <div class="hv-ref-relic-stage">
            <button type="button" class="hv-relic-mgr-btn" id="btnRelicSetManager" title="Quản lý bộ đồ Bảo Khí">
                <span class="hv-relic-mgr-ring">🛡️</span>
                <small>Quản lý bộ đồ</small>
            </button>

            <div class="hv-relic-wheel-wrap">
                <div class="hv-relic-wheel${primaryRelicSet?.fourPieceActive ? ' full-set' : (primaryRelicSet ? ' two-set' : '')}"
                    style="--wheel-glow:${primaryRelicSet ? primaryRelicSet.colorHex : '#34d399'};">
                    <div class="hv-relic-wheel-ring"></div>
                    <div class="hv-relic-wheel-core" id="btnRelicCoreInfo" title="Xem cộng hưởng Bộ Bảo Khí">
                        <span class="hv-relic-core-glyph">${primaryRelicSet?.fourPieceActive ? '⚜' : (primaryRelicSet ? '✦' : '✧')}</span>
                        <small>${primaryRelicSet ? `${primaryRelicSet.equippedCount}/4` : `${heroRelics.length}/4`}</small>
                    </div>
                </div>
                ${relicSlotsOrbitalHtml}
            </div>

            <button type="button" class="hv-relic-help-btn" id="btnRelicHelpTip" title="Quy tắc Bảo Khí">?</button>
            <div class="hv-talent-help-pop hv-relic-help-pop" id="heroRelicHelpPop" style="display:none;">
                <strong>🏺 Hệ Thống Bảo Khí</strong><br>
                • Mỗi tướng trang bị 4 vị trí: <strong>Vương Miện, Chén Thánh, Ma Điển, Bảo Liễn</strong>.<br>
                • Phẩm chất: <strong>Thường → Hiếm → Sử Thi → Truyền Thuyết → Hoàn mỹ</strong>.<br>
                • Mặc <strong>2 món / 4 món</strong> cùng bộ để kích hoạt hiệu ứng Cộng Hưởng cực mạnh.<br>
                • Cường hóa tăng cấp (+20) và Tăng Sao (tối đa 5★) bằng phôi cùng phẩm.
            </div>

            <button type="button" class="hv-relic-link-row" id="btnRelicLinkBonus" title="Cộng Hưởng Bảo Khí của ${escapeHtml(h.name)}">
                <span class="hv-relic-chain">🔗</span>
                <div class="hv-relic-link-ava" style="border-color:${primaryRelicSet ? primaryRelicSet.colorHex : '#facc15'};">
                    ${heroArtImg ? `<img src="${heroArtImg.src}" alt="${escapeHtml(h.name)}">` : `<span>${h.roleIcon}</span>`}
                    <span class="hv-relic-link-lv">${h.level}</span>
                </div>
                <span class="hv-relic-chain">🔗</span>
                ${primaryRelicSet ? `<span class="hv-relic-set-chip" style="border-color:${primaryRelicSet.colorHex};">${escapeHtml(primaryRelicSet.setName)} (${primaryRelicSet.equippedCount}/4)</span>` : ''}
            </button>
        </div>
    `;

    const drawerContentHtml = `<div class="hv-drawer-title">⚡ Bộ Kỹ Năng Anh Hùng (Lv.${h.skillLevel || 1})</div>${renderHeroSkillsListHtml(h, false)}`;

    body.innerHTML = `
        <div class="hv-ref-screen rarity-${h.rarity} tab-${modalTab}" style="--faction-glow:${fc};">
            <div class="hv-bg-art-layer">
                ${modalTab === 'preview'
                    ? `<canvas id="heroPreviewCanvas" class="hv-preview-arena-canvas" width="480" height="700"></canvas>`
                    : `${buildHeroStageVisualHtml(h, stageView)}<div class="hv-ref-vignette"></div>`}
            </div>

            <!-- TOP HEADER: Grand Crest | Slanted Gold Name Ribbon + Stars | Top-Right Round Icons -->
            <div class="hv-ref-header">
                <div class="hv-grand-crest rarity-${h.rarity}">
                    <span class="hv-crest-wings">⚜</span>
                    <strong>${h.rarity}</strong>
                </div>

                <div class="hv-name-banner-wrap">
                    <div class="hv-name-ribbon">
                        <span class="hv-faction-orb" style="background:${fc};" title="${escapeHtml(h.factionName)}">${h.roleIcon}</span>
                        <h3>${escapeHtml(h.name)}</h3>
                    </div>
                    <div class="hv-star-plate">
                        ${modalTab === 'preview' ? '<span class="hv-preview-tag">⚔️ XEM THỬ 1v5</span>' : renderHeroStarsHtml(h.stars)}
                    </div>
                </div>

                ${modalTab === 'preview' ? `
                <button type="button" class="hv-preview-exit-btn" id="btnExitPreview" title="Quay lại chi tiết tướng">✕ Thoát</button>
                ` : `
                <div class="hv-top-icon-pair">
                    <button type="button" class="hv-round-ico-btn" id="btnToggleStageView" title="Đổi Tranh / Mô hình Chibi">
                        <span>${stageView === 'sprite' ? '🎨' : '🧍'}</span>
                        <small>${stageView === 'sprite' ? 'Tranh' : 'Chibi'}</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn" id="btnTopSplitToShards" ${h.canSplitToShards ? '' : 'disabled'}
                        title="${escapeHtml(h.canSplitToShards ? 'Tách bản thể Lv.1 này thành +50 Mảnh cho bản chính' : (h.splitBlockReason || 'Chỉ tách được tướng Lv.1, không đeo đồ/Thiên Phú, không ra trận'))}">
                        <span>🧩</span>
                        <small>Tách</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn reset-btn" id="btnModalReset" title="Tái sinh: Hoàn 100% tài nguyên" ${h.level <= 1 && h.tier <= 1 ? 'disabled' : ''}>
                        <span>♻️</span>
                        <small>Tái sinh</small>
                    </button>
                </div>
                `}
            </div>

            <!-- UPPER-RIGHT CIRCULAR GEAR MEDALLION (Exact Reference Position) -->
            <button type="button" class="hv-gear-medallion" data-heromodaltab="gear" title="Trang bị đang mặc: ${equippedCount}/4 (Chạm để mở)">
                <span class="hv-medallion-badge">${equippedCount}/4</span>
                <span class="hv-medallion-ico">⚔️</span>
                <span class="hv-medallion-lv">Lv.${h.level}</span>
            </button>

            <!-- LEFT FLOATING COLUMN: Dưỡng (Stats + 2x2 Skills) OR Trang bị (2x2 Gear + Runes + Artifact) -->
            ${modalTab === 'stats' ? `
            <div class="hv-ref-left-col">
                <div class="hv-power-line" title="Lực chiến: ${fmtNum(h.stats.combatPower)}">
                    <span class="hv-power-lbl">LỰC CHIẾN</span>
                    <strong class="hv-power-num">${fmtNum(h.stats.combatPower)}</strong>
                </div>
                <div class="hv-role-line">
                    <span class="hv-role-badge" style="color:${fc};">${h.roleIcon}</span>
                    <span>${escapeHtml(h.roleName)} (${escapeHtml(h.factionName)})</span>
                </div>
                <div class="hv-qual-line">
                    <span>🧩 Mảnh: <strong>${h.shards}/${h.starUpShardCost}</strong></span>
                </div>
                <div class="hv-lv-line">
                    <span>Cấp: <strong>${h.level}/${h.maxLevelForTier}</strong></span>
                    ${needsBreakthrough ? '<span class="hv-cap-tag ready">Cần đột phá</span>' : (isMaxCap ? '<span class="hv-cap-tag">Đã đầy cấp</span>' : '')}
                </div>
                <div class="hv-tier-line">
                    <span>Tiến bậc:</span>
                    <div class="hv-flame-row">${renderTierFlamesHtml(h.tier)}</div>
                </div>

                <div class="hv-skew-stats">
                    <div class="hv-skew-row">
                        <span class="hv-sk-k">HP</span>
                        <strong class="hv-sk-v">${fmtNum(h.stats.hp)}</strong>
                        <button type="button" class="hv-info-bang" id="btnHeroStatTip" title="Xem Bạo kích & Bộ trang bị">!</button>
                    </div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Công</span><strong class="hv-sk-v">${fmtNum(h.stats.atk)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Thủ</span><strong class="hv-sk-v">${fmtNum(h.stats.def)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Tốc Độ</span><strong class="hv-sk-v">${fmtNum(h.stats.spd)}</strong></div>
                </div>
                <div class="hv-stat-tip-pop" id="heroStatTipPop" style="display:none;">
                    💥 Bạo kích: <strong>${Math.round(h.stats.critRate * 100)}%</strong> • Bậc ${h.tier}/6
                    ${setBonusHtml ? `<div style="margin-top:3px;">${setBonusHtml}</div>` : ''}
                    ${activeTalentSummary ? `<div style="margin-top:4px;display:flex;flex-wrap:wrap;gap:3px;">${activeTalentSummary}</div>` : ''}
                </div>

                ${renderSkillQuickStripHtml(h, false)}

                <button type="button" class="hv-form-badge" id="btnFormBadgeToggle">
                    <small>Hình thái:</small>
                    <strong>${stageView === 'sprite' ? 'Chibi' : 'Tranh'}</strong>
                </button>
            </div>
            ` : (modalTab === 'gear' ? gearLeftColumnHtml : (modalTab === 'talents' ? talentLeftColumnHtml : (modalTab === 'relics' ? relicLeftColumnHtml : (modalTab === 'upgrade' ? awakenLeftColumnHtml : (modalTab === 'preview' ? '' : `
            <div class="hv-ref-center-drawer">
                <div class="hv-drawer-scroll">${drawerContentHtml}</div>
            </div>
            `)))))}

            <!-- RIGHT FLOATING VERTICAL TAB RAIL (Exact Reference: Dưỡng / Trang bị / Thiên phú / Bảo Khí / Kỹ năng / Thức tỉnh + 🎬) -->
            <div class="hv-ref-right-rail">
                <button type="button" class="hv-rtab${modalTab === 'stats' ? ' active' : ''}" data-heromodaltab="stats">
                    <span>✨</span><small>Dưỡng</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'gear' ? ' active' : ''}" data-heromodaltab="gear">
                    <span>⚔️</span><small>Trang bị</small>${hasFreeSigilSlot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'talents' ? ' active' : ''}" data-heromodaltab="talents">
                    <span>💠</span><small>Thiên phú</small>${hasTalentActionDot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'relics' ? ' active' : ''}" data-heromodaltab="relics">
                    <span>🏺</span><small>Bảo Khí</small>${hasRelicActionDot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'skills' ? ' active' : ''}" data-heromodaltab="skills">
                    <span>⚡</span><small>Kỹ năng</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'upgrade' ? ' active' : ''}" data-heromodaltab="upgrade">
                    <span>💥</span><small>Thức tỉnh</small>${aw?.quickReady ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab-circle${modalTab === 'preview' ? ' active' : ''}" data-heromodaltab="preview" title="Xem hoạt ảnh chiến đấu">
                    🎬
                </button>
            </div>

            <!-- BOTTOM FLOATING ACTION STRIP & YELLOW CHEVRON ARROWS -->
            <div class="hv-ref-bottom-bar">
                ${canCycle ? `<button type="button" class="hv-yellow-chevron left" id="btnPrevHero" title="Tướng trước">◀</button>` : '<span class="hv-chevron-spacer"></span>'}

                <div class="hv-ref-bottom-center">
                    ${modalTab === 'stats' ? `
                        <div class="hv-float-cost-line">
                            ${needsBreakthrough
                                ? `🔮 Đột phá Bậc ${h.tier + 1}: <strong>${fmtCompact(h.breakthroughGoldCost)}🪙</strong> • <strong>${fmtCompact(h.breakthroughStoneCost)}🔮</strong>`
                                : (isMaxCap
                                    ? `🏆 Đã đạt cấp tối đa Bậc 6 (Lv.${h.level})`
                                    : `⬆ Lv.${h.level + 1}: <strong>${fmtCompact(h.nextLevelGoldCost)}🪙</strong> • <strong>${fmtCompact(h.nextLevelExpCost)}📘</strong>`)}
                        </div>
                        <div class="hv-float-upgrade-row">
                            <button class="btn ${needsBreakthrough ? 'btn-secondary' : 'btn-primary'} btn-xs" id="btnModalLv1" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>⬆ Tăng cấp</button>
                            <button class="btn btn-secondary btn-xs" id="btnModalLv5" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>+5 Cấp</button>
                            <button class="btn btn-gold btn-xs${needsBreakthrough ? ' hv-bt-pulse' : ''}" id="btnModalBt" ${h.level < h.maxLevelForTier || h.tier >= 6 ? 'disabled' : ''}>🔥 Đột phá</button>
                        </div>
                    ` : (modalTab === 'gear' ? `
                        <div class="hv-gear-bottom-actions">
                            ${canQuickEquip ? `<button type="button" class="hv-green-cta gold-cta" id="btnGearQuickEquip">⚡ Mặc nhanh</button>` : ''}
                            <button type="button" class="hv-green-cta" id="btnGearQuickUnequip" ${equippedCount === 0 ? 'disabled' : ''}>Gỡ nhanh</button>
                            <button type="button" class="hv-green-cta gold-cta" id="btnGearCraftSigil">🔮 Ấn Ký</button>
                        </div>
                    ` : (modalTab === 'talents' ? `
                        <div class="hv-talent-bottom-actions">
                            <button type="button" class="hv-talent-cta-yellow" id="btnViewHeroTalents">Xem Thiên Phú</button>
                            <button type="button" class="hv-talent-cta-blue" id="btnQuickMergeTalents">⚡ Ghép Nhanh${unequippedTalentItems.some(ti => ti.canMerge) ? '<span class="notif-dot"></span>' : ''}</button>
                            <button type="button" class="hv-talent-cta-green" id="btnOpenTalentShop">Tiệm Thiên Phú</button>
                        </div>
                    ` : (modalTab === 'relics' ? `
                        <div class="hv-relic-bottom-actions">
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicCodex">Sổ tay</button>
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicExplore">Thám hiểm</button>
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicShop">Cửa Hàng</button>
                        </div>
                    ` : (modalTab === 'upgrade' && aw?.canAwakenFurther ? `
                        <div class="hv-awaken-cta-stack">
                            <div class="hv-awaken-cost-bar">
                                ${(aw.stoneCost || 0) > 0 ? `<span class="hv-awaken-cost-item${ownedStones >= aw.stoneCost ? '' : ' lack'}" title="Đá Tiến Bậc">🔮 ${fmtCompact(ownedStones)}/${fmtCompact(aw.stoneCost)}</span>` : ''}
                                ${(aw.goldCost || 0) > 0 ? `<span class="hv-awaken-cost-item${ownedGold >= aw.goldCost ? '' : ' lack'}" title="Vàng">🪙 ${fmtCompact(ownedGold)}/${fmtCompact(aw.goldCost)}</span>` : ''}
                            </div>
                            <button type="button" class="hv-awaken-cta-green${allAwakenSelected ? ' ready' : ''}" id="btnAwakenConfirm">
                                Thức Tỉnh
                            </button>
                        </div>
                    ` : (modalTab === 'preview' ? renderHeroPreviewDockHtml(activePreviewMode) : '')))))}
                </div>

                ${canCycle ? `<button type="button" class="hv-yellow-chevron right" id="btnNextHero" title="Tướng kế tiếp">▶</button>` : '<span class="hv-chevron-spacer"></span>'}
            </div>
        </div>
    `;

    mountHeroStageIdleCanvases(body);

    const btnExitHeroPrev = document.getElementById('btnExitPreview');
    if (btnExitHeroPrev) {
        btnExitHeroPrev.onclick = () => {
            state.heroModalTab = 'stats';
            renderHeroModal(h);
        };
    }

    body.querySelectorAll('[data-heromodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.heroModalTab = btn.dataset.heromodaltab || 'stats';
            renderHeroModal(h);
        };
    });

    body.querySelectorAll('.hv-sk-sq[data-jump-skill]').forEach(tile => {
        tile.onclick = () => {
            openSkillDetailPopup(h, Number(tile.dataset.jumpSkill), false);
        };
    });
    body.querySelectorAll('[data-open-skill-idx]').forEach(card => {
        card.onclick = () => {
            openSkillDetailPopup(h, Number(card.dataset.openSkillIdx), false);
        };
    });

    const tipBtn = document.getElementById('btnHeroStatTip');
    if (tipBtn) {
        tipBtn.onclick = () => {
            openHeroStatsDetailModal(h, h.stats, `Lv.${h.level} • Bậc ${h.tier}/6 • ${formatStarTierLabel(h.stars)}`);
        };
    }

    const doToggleStage = () => {
        state.heroStageView = state.heroStageView === 'sprite' ? 'art' : 'sprite';
        renderHeroModal(h);
    };
    const toggleBtn = document.getElementById('btnToggleStageView');
    if (toggleBtn) toggleBtn.onclick = doToggleStage;
    const formBadge = document.getElementById('btnFormBadgeToggle');
    if (formBadge) formBadge.onclick = doToggleStage;

    const btnQuickEquip = document.getElementById('btnGearQuickEquip');
    if (btnQuickEquip) {
        btnQuickEquip.onclick = () => withActionLock(async () => {
            try {
                let count = 0;
                for (const s of slotOrder) {
                    if (equippedItems.some(eq => eq.slotType === s.type)) continue;
                    const best = allEquips
                        .filter(eq => eq.slotType === s.type && !eq.equippedHeroId)
                        .sort((a, b) => (b.maxEnhanceLevel - a.maxEnhanceLevel) || (b.enhanceLevel - a.enhanceLevel) || (a.id - b.id))[0];
                    if (best) {
                        await GameApi.equipGear(best.id, h.id);
                        count++;
                    }
                }
                if (count > 0) {
                    showToast(`Đã mặc nhanh ${count} trang bị cho ${h.name}!`);
                    await refreshState();
                } else {
                    showToast('Không còn trang bị trống phù hợp trong túi.', true);
                }
            } catch (e) { showToast(e.message, true); }
        });
    }

    const btnQuickUnequip = document.getElementById('btnGearQuickUnequip');
    if (btnQuickUnequip) {
        btnQuickUnequip.onclick = () => withActionLock(async () => {
            try {
                for (const eq of equippedItems) {
                    await GameApi.unequipGear(eq.id);
                }
                showToast(`Đã gỡ nhanh toàn bộ trang bị của ${h.name}!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    if (canCycle) {
        document.getElementById('btnPrevHero').onclick = () => {
            const prev = navList[(navIdx - 1 + navList.length) % navList.length];
            state.selectedHeroId = prev.id;
            state.awakenDraft = null;
            renderHeroModal(prev);
        };
        document.getElementById('btnNextHero').onclick = () => {
            const next = navList[(navIdx + 1) % navList.length];
            state.selectedHeroId = next.id;
            state.awakenDraft = null;
            renderHeroModal(next);
        };
    }

    bindModalPreviewCanvas(h, activePreviewMode);

    body.querySelectorAll('.modal-gear-slot').forEach(el => {
        el.onclick = () => {
            const slotType = el.dataset.slot;
            const currentEq = (h.equippedItems || []).find(eq => eq.slotType === slotType);
            if (currentEq) {
                openEquipmentUpgradeModal(currentEq.id, h);
            } else {
                openHeroGearPickerPopup(h, slotType);
            }
        };
    });

    body.querySelectorAll('.modal-sigil-slot').forEach(el => {
        el.onclick = () => {
            if (el.dataset.locked === '1') {
                const req = el.dataset.reqstars || '9';
                showToast(`Ô Ấn Ký này mở khóa khi tướng đạt ${req}★! Đang chuyển sang Thức Tỉnh...`);
                state.heroModalTab = 'upgrade';
                renderHeroModal(h);
                return;
            }
            const slotIdx = Number(el.dataset.sigilslot);
            const sigilId = el.dataset.sigilid ? Number(el.dataset.sigilid) : null;
            if (sigilId) {
                openSigilDetailModal(sigilId, h, slotIdx);
            } else {
                openSigilPickerPopup(h, slotIdx);
            }
        };
    });

    const btnGearCraftSigil = document.getElementById('btnGearCraftSigil');
    if (btnGearCraftSigil) {
        btnGearCraftSigil.onclick = () => openCraftSigilPopup();
    }

    const btnTalentHelp = document.getElementById('btnTalentHelpTip');
    if (btnTalentHelp) {
        btnTalentHelp.onclick = () => {
            const pop = document.getElementById('heroTalentHelpPop');
            if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
        };
    }

    const btnViewTalents = document.getElementById('btnViewHeroTalents');
    if (btnViewTalents) {
        btnViewTalents.onclick = () => openViewHeroTalentsPopup(h);
    }

    const btnQuickMergeTalents = document.getElementById('btnQuickMergeTalents');
    if (btnQuickMergeTalents) {
        btnQuickMergeTalents.onclick = () => openQuickMergeTalentModal('ALL');
    }

    const btnTalentShop = document.getElementById('btnOpenTalentShop');
    if (btnTalentShop) {
        btnTalentShop.onclick = () => openCraftTalentPopup();
    }

    // Bảo Khí Tab Event Bindings
    body.querySelectorAll('.modal-relic-slot').forEach(el => {
        el.onclick = () => {
            const slotType = el.dataset.rslot;
            const relicId = el.dataset.relicid ? Number(el.dataset.relicid) : null;
            if (relicId) {
                openRelicDetailModal(relicId, h);
            } else {
                openRelicPickerPopup(h, slotType);
            }
        };
    });
    const btnRelicMgr = document.getElementById('btnRelicSetManager');
    if (btnRelicMgr) btnRelicMgr.onclick = () => openRelicSetManagerModal(h);
    const btnRelicCore = document.getElementById('btnRelicCoreInfo');
    if (btnRelicCore) btnRelicCore.onclick = () => openRelicSetManagerModal(h);
    const btnRelicLink = document.getElementById('btnRelicLinkBonus');
    if (btnRelicLink) btnRelicLink.onclick = () => openRelicSetManagerModal(h);
    const btnRelicHelp = document.getElementById('btnRelicHelpTip');
    if (btnRelicHelp) {
        btnRelicHelp.onclick = () => {
            const pop = document.getElementById('heroRelicHelpPop');
            if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
        };
    }
    const btnRelicCodex = document.getElementById('btnRelicCodex');
    if (btnRelicCodex) btnRelicCodex.onclick = () => openRelicCodexModal();
    const btnRelicExplore = document.getElementById('btnRelicExplore');
    if (btnRelicExplore) btnRelicExplore.onclick = () => openRelicExploreModal();
    const btnRelicShop = document.getElementById('btnRelicShop');
    if (btnRelicShop) btnRelicShop.onclick = () => openRelicShopModal();

    body.querySelectorAll('.hv-talent-sq.locked').forEach(btn => {
        btn.onclick = () => {
            const req = btn.dataset.reqstars;
            showToast(`Ô này mở khóa khi tướng đạt ${req}★! Đang chuyển sang Tăng sao...`);
            state.heroModalTab = 'upgrade';
            renderHeroModal(h);
        };
    });
    body.querySelectorAll('.btn-pick-talent').forEach(btn => {
        btn.onclick = () => {
            openTalentPickerPopup(h, Number(btn.dataset.slot));
        };
    });
    body.querySelectorAll('.btn-open-eq-talent').forEach(btn => {
        btn.onclick = () => {
            const slotIdx = Number(btn.dataset.slot);
            const slot = (h.talents || []).find(s => s.slotIndex === slotIdx);
            if (slot && slot.equipped) {
                openEquippedTalentDetailPopup(h, slot);
            }
        };
    });

    const btnLv1 = document.getElementById('btnModalLv1');
    if (btnLv1) btnLv1.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 1), 'Đã tăng 1 cấp!');
    const btnLv5 = document.getElementById('btnModalLv5');
    if (btnLv5) btnLv5.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 5), 'Đã tăng cấp nhanh!');
    const btnBt = document.getElementById('btnModalBt');
    if (btnBt) btnBt.onclick = () => runAction(() => GameApi.breakthroughHero(h.id), 'Đột phá thành công!');
    const btnReset = document.getElementById('btnModalReset');
    if (btnReset) btnReset.onclick = async () => {
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Xác nhận',
            ribbonAccent: 'Tái Sinh',
            sectionTitle: 'Thông tin tái sinh',
            avatarHtml: heroAvatarHtml(h, 44),
            title: `${h.name} • Lv.${h.level} (Bậc ${h.tier})`,
            desc: 'Đưa tướng về Lv.1 (Bậc 1) mà vẫn giữ nguyên bản thể và số sao.',
            note: 'Hoàn trả 100% Vàng, EXP và Đá Đột Phá đã đầu tư vào tướng này.',
            cancelLabel: 'Hủy',
            confirmLabel: 'Tái Sinh',
            confirmTone: 'yellow'
        });
        if (!ok) return;
        runAction(() => GameApi.resetHero(h.id), 'Đã hoàn trả 100% tài nguyên!');
    };

    const btnAwSelf = document.getElementById('btnAwakenMatSelf');
    if (btnAwSelf && aw) btnAwSelf.onclick = () => openAwakenSelfModal(h, aw, awDraft);

    const btnAwPartner = document.getElementById('btnAwakenMatPartner');
    if (btnAwPartner && aw) btnAwPartner.onclick = () => openAwakenPartnerPickerModal(h, aw, awDraft);

    const btnAwFaction = document.getElementById('btnAwakenMatFaction');
    if (btnAwFaction && aw) btnAwFaction.onclick = () => openAwakenFactionFodderModal(h, aw, awDraft);

    const doSplitToShards = () => withActionLock(async () => {
        if (!h.canSplitToShards) {
            showToast(h.splitBlockReason || 'Không đủ điều kiện tách tướng.', true);
            return;
        }
        const totalShards = 50 + (h.shards || 0);
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Xác nhận',
            ribbonAccent: 'Tách Tướng',
            sectionTitle: 'Tách bản thể thành Mảnh',
            avatarHtml: heroAvatarHtml(h, 44),
            title: `${h.name} • Lv.1 (${formatStarTierLabel(h.stars)})`,
            desc: `Chuyển đổi bản thể này thành +${totalShards} 🧩 Mảnh ${h.name}.`,
            note: 'Bản thể Lv.1 này sẽ biến mất và toàn bộ Mảnh được cộng thẳng vào bản thể chính cùng tướng.',
            cancelLabel: 'Hủy',
            confirmLabel: 'Tách Ngay',
            confirmTone: 'yellow'
        });
        if (!ok) return;
        try {
            const res = await GameApi.splitHeroToShards(h.id);
            closeHeroModal();
            showToast(res.message);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    });
    const btnTopSplit = document.getElementById('btnTopSplitToShards');
    if (btnTopSplit) btnTopSplit.onclick = doSplitToShards;

    const btnAwakenConfirm = document.getElementById('btnAwakenConfirm');
    if (btnAwakenConfirm && aw) {
        btnAwakenConfirm.onclick = () => withActionLock(async () => {
            if (!selfReady) {
                showToast(`Thiếu bản thể ${aw.selfName}. Hãy quay thêm bản thể hoặc chạm ô ${aw.selfName}!`, true);
                openAwakenSelfModal(h, aw, awDraft);
                return;
            }
            if (aw.partnerTemplateCode && partnerSelectedCount < 1) {
                showToast(`Chưa chọn tướng chỉ định ${aw.partnerName}. Hãy chạm vào ô ${aw.partnerName}!`, true);
                openAwakenPartnerPickerModal(h, aw, awDraft);
                return;
            }
            if (factionSelectedCount < aw.factionFoddersNeeded) {
                showToast(`Cần chọn đủ ${aw.factionFoddersNeeded} phôi cùng hệ ${h.factionName} (đã chọn ${factionSelectedCount}/${aw.factionFoddersNeeded}).`, true);
                openAwakenFactionFodderModal(h, aw, awDraft);
                return;
            }
            if ((aw.stoneCost || 0) > 0 && (state.data?.profile?.breakthroughStones ?? 0) < aw.stoneCost) {
                showToast(`Cần ${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc để Thức Tỉnh lên ${formatStarTierLabel(aw.nextStars)}.`, true);
                return;
            }
            const consumedSummary = [];
            for (const sid of awDraft.selfFodderHeroIds) {
                const sh = findHero(sid);
                if (sh) consumedSummary.push(`Bản thể ${sh.name} (Lv.${sh.level})`);
            }
            const selfByShards = Math.max(0, aw.selfCopiesNeeded - awDraft.selfFodderHeroIds.length);
            if (selfByShards > 0) {
                consumedSummary.push(`${selfByShards * 50} Mảnh ${aw.selfName}`);
            }
            if (aw.partnerTemplateCode) {
                if (awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId) {
                    const ph = findHero(awDraft.partnerFodderHeroId);
                    if (ph) consumedSummary.push(`Tướng chỉ định ${ph.name} (Lv.${ph.level})`);
                } else {
                    consumedSummary.push(`50 Mảnh ${aw.partnerName}`);
                }
            }
            for (const fid of awDraft.factionFodderHeroIds) {
                const fh = findHero(fid);
                if (fh) consumedSummary.push(`Phôi ${fh.name} (Lv.${fh.level})`);
            }
            for (const fsid of awDraft.factionShardHeroIds) {
                const fsh = findHero(fsid);
                if (fsh) consumedSummary.push(`30 Mảnh ${fsh.name}`);
            }
            if ((aw.stoneCost || 0) > 0) {
                consumedSummary.push(`${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc`);
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Thức Tỉnh',
                sectionTitle: 'Tiến hóa Thức Tỉnh',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name}: ${formatStarTierLabel(h.stars)} ➜ ${formatStarTierLabel(aw.nextStars)}`,
                desc: `Cấp tối đa ${aw.currentMaxLevel} ➜ ${aw.nextMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel} ➜ Lv.${aw.nextSkillLevel}`,
                sub: consumedSummary.length > 0 ? `Tiêu hao: ${consumedSummary.join(' • ')}` : '',
                note: 'Hoàn trả 100% Vàng, EXP, Đá Tiến Bậc & tự động tháo Trang bị / Thiên Phú của tướng phôi về túi đồ.',
                cancelLabel: 'Hủy',
                confirmLabel: 'Thức Tỉnh',
                confirmTone: 'green'
            });
            if (!ok) return;
            try {
                await GameApi.awakenHero(h.id, {
                    selfFodderHeroIds: awDraft.selfFodderHeroIds,
                    partnerFodderHeroId: awDraft.partnerMode === 'HERO' ? awDraft.partnerFodderHeroId : null,
                    usePartnerHeroAsFodder: awDraft.partnerMode === 'HERO',
                    factionFodderHeroIds: awDraft.factionFodderHeroIds,
                    factionShardHeroIds: awDraft.factionShardHeroIds
                });
                state.awakenDraft = null;
                showToast(`🌟 Thức Tỉnh thành công ${h.name} lên ${formatStarTierLabel(aw.nextStars)}!`);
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

let lastFormSlotTap = { slotIdx: -1, time: 0 };

function renderFormation() {
    const saveBtn = document.getElementById('btnSaveFormation');
    if (saveBtn) {
        saveBtn.textContent = state.formationDirty ? 'Lưu bày trận *' : 'Lưu bày trận';
        saveBtn.classList.toggle('is-dirty', Boolean(state.formationDirty));
    }

    const activePat = state.data.formationPatterns.find(p => p.code === state.draftPattern) || state.data.formationPatterns[0];
    const activeCells = activePat?.activeCells || [0, 2, 4, 6, 8];

    const buildDotsHtml = (cells) => {
        const s = new Set(cells || []);
        return [0, 1, 2].map(lane =>
            [2, 1, 0].map(col => `<span class="pat-mini-dot${s.has(col * 3 + lane) ? ' on' : ''}"></span>`).join('')
        ).join('');
    };

    const diamondEl = document.getElementById('formPatternDiamond');
    if (diamondEl) {
        diamondEl.innerHTML = `<div class="pat-mini-grid hv-diamond-dots">${buildDotsHtml(activeCells)}</div>`;
        diamondEl.title = `${activePat.displayName}: ${activePat.description}`;
    }

    const patBox = document.getElementById('patternSelector');
    patBox.innerHTML = '';
    for (const p of state.data.formationPatterns) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = `hv-pat-row-btn${state.draftPattern === p.code ? ' active' : ''}`;
        btn.title = p.description;
        btn.innerHTML = `
            <span class="hv-pat-row-name">${escapeHtml(p.displayName)}</span>
            <span class="pat-mini-grid">${buildDotsHtml(p.activeCells)}</span>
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
    if (artBanner) {
        const lblSpan = artBanner.querySelector('span');
        if (lblSpan) {
            lblSpan.innerHTML = eqArt
                ? `<span style="display:inline-flex;align-items:center;gap:4px;">${renderArtifactIcon(eqArt.code, 18)}<strong>Lv.${eqArt.level}</strong></span>`
                : '🔱 Chưa chọn';
        }
        artBanner.title = eqArt
            ? `${eqArt.name} Lv.${eqArt.level} (Triển khai sau mỗi 3 hiệp): ${eqArt.description}`
            : 'Chọn Thần Khí cho toàn đội (Triển khai sau mỗi 3 hiệp)';
        artBanner.style.cursor = 'pointer';
        artBanner.onclick = (e) => {
            if (e.target && e.target.closest('#btnGoArtifacts')) return;
            openFormationArtifactPickerModal();
        };
    }

    // Học Viện Bá Vương: 4 Duel Disk Monster Cards directly below formation (click any card to equip/swap!)
    const duelBar = document.getElementById('formationDuelDiskBar');
    if (duelBar) {
        const ddSlots = state.data?.duelDisk?.slots || [];
        duelBar.innerHTML = [0, 1, 2, 3].map(idx => {
            const sl = ddSlots.find(s => s.slotIndex === idx);
            const m = sl && sl.equipped ? sl.monster : null;
            if (!m) {
                return `
                    <button type="button" class="hv-form-dd-card empty" data-form-dslot="${idx}" title="Ô Duel Disk #${idx + 1} (Chạm để trang bị Quái Thú)">
                        <span class="hv-form-dd-plus">+</span>
                    </button>
                `;
            }
            return `
                <button type="button" class="hv-form-dd-card filled" data-form-dslot="${idx}" style="border-color:${m.colorHex};"
                    title="Ô #${idx + 1}: ${escapeHtml(m.name)} • ${escapeHtml(m.skillName)} (Lv.${m.skillLevel}) — Chạm để đổi">
                    ${renderDuelMonsterIcon(m.code, 34)}
                    <span class="hv-form-dd-lv">${m.skillLevel || m.stars || 1}</span>
                </button>
            `;
        }).join('');
        duelBar.querySelectorAll('[data-form-dslot]').forEach(btn => {
            btn.onclick = () => openDuelSlotPickerModal(Number(btn.dataset.formDslot));
        });
    }
    const btnFormRot = document.getElementById('btnFormDuelRotate');
    if (btnFormRot) {
        btnFormRot.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.rotateDuelSkills();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    const factionCounts = {};
    let distinctCount = 0;
    let draftPowerSum = 0;
    for (const hid of state.draftSlots) {
        if (!hid) continue;
        const h = findHero(hid);
        if (h) {
            draftPowerSum += (h.stats?.combatPower || 0);
            if (!factionCounts[h.faction]) distinctCount++;
            factionCounts[h.faction] = (factionCounts[h.faction] || 0) + 1;
        }
    }
    const powerEl = document.getElementById('formDraftPower');
    if (powerEl) {
        const savedIds = (state.data?.formationSlots || []).map(s => s.heroInstanceId).filter(Boolean);
        const draftIds = (state.draftSlots || []).filter(Boolean);
        const savedHeroSum = savedIds.reduce((acc, hid) => acc + (findHero(hid)?.stats?.combatPower || 0), 0);
        const sameHeroSet = savedIds.length === draftIds.length
            && savedIds.every(id => draftIds.includes(id));
        let shownPower = draftPowerSum;
        if (state.data?.totalTeamPower) {
            if (!state.formationDirty || sameHeroSet) {
                shownPower = state.data.totalTeamPower;
            } else if (savedHeroSum > 0 && draftPowerSum > 0) {
                shownPower = Math.round(draftPowerSum * (state.data.totalTeamPower / savedHeroSum));
            }
        }
        powerEl.textContent = fmtNum(shownPower);
    }
    const topRightEl = document.getElementById('formTopRightSummary');
    if (topRightEl) {
        const deployedCount = (state.draftSlots || []).filter(Boolean).length;
        topRightEl.textContent = `${activePat.displayName} • ${deployedCount}/5`;
    }

    const factionNames = {};
    (state.data.factions || []).forEach(f => { factionNames[f.code] = f.displayName; });
    const countsDesc = Object.entries(factionCounts).map(([f, c]) => `${factionNames[f] || f}: ${c}`).join(' • ');
    const sortedCounts = Object.values(factionCounts).sort((a, b) => b - a);
    const maxC = sortedCounts[0] || 0;
    const secC = sortedCounts[1] || 0;
    let draftAuraShort = 'Đội Hình Tự Do';
    let draftAuraText = 'Đội Hình Tự Do (Chưa kích hoạt)';
    if (distinctCount >= 5) { draftAuraShort = 'Ngũ Hệ Hợp Nhất'; draftAuraText = 'Ngũ Hệ Hợp Nhất (+15% Công, +15% HP, +8% Tốc)'; }
    else if (maxC >= 5) { draftAuraShort = 'Thuần Hệ Tối Thượng'; draftAuraText = 'Thuần Hệ Tối Thượng (+20% Công, +20% HP)'; }
    else if (maxC >= 4) { draftAuraShort = `Cộng Hưởng (${maxC})`; draftAuraText = `Cộng Hưởng Hệ (${maxC}) (+12% Công, +12% HP)`; }
    else if (maxC === 3 && secC >= 2) { draftAuraShort = 'Song Hệ (3+2)'; draftAuraText = 'Song Hệ Liên Kết (3+2) (+12% Công, +10% HP)'; }
    else if (maxC === 3) { draftAuraShort = 'Tam Hệ Tương Trợ'; draftAuraText = 'Tam Hệ Tương Trợ (+8% Công, +8% HP)'; }
    else if (maxC === 2 && secC >= 2) { draftAuraShort = 'Song Đôi Cân Bằng'; draftAuraText = 'Song Đôi Cân Bằng (+5% Công, +5% HP)'; }

    const auraShortEl = document.getElementById('formAuraShort');
    if (auraShortEl) auraShortEl.textContent = draftAuraShort;

    document.getElementById('formationAuraBanner').innerHTML =
        `<strong>Hào Quang đã lưu (${state.data.activeAura.name}):</strong> ${state.data.activeAura.description}`
        + (countsDesc ? `<div style="font-size:10px;color:#38bdf8;margin-top:3px;">Nháp (${countsDesc}) → ${draftAuraText}</div>` : '');

    const colShortNames = ['Trước', 'Giữa', 'Sau'];
    const grid3x3 = document.getElementById('formationGrid3x3');
    grid3x3.innerHTML = '';
    grid3x3.classList.remove('is-dragging');
    const pickerCardEl = document.querySelector('#tab-formation .hv-form-picker-card');

    const syncSelectedSlotClass = (newIdx) => {
        state.selectedSlotIndex = newIdx;
        grid3x3.querySelectorAll('.hv-chibi-slot[data-slot-idx]').forEach((el) => {
            el.classList.toggle('selected', Number(el.dataset.slotIdx) === newIdx);
        });
    };

    const resolveDropTarget = (clientX, clientY) => {
        const activeEls = Array.from(grid3x3.querySelectorAll('.hv-chibi-slot[data-slot-idx]'));
        let bestIdx = null;
        let bestDist = Infinity;
        for (const el of activeEls) {
            const r = el.getBoundingClientRect();
            const inside = clientX >= r.left - 8 && clientX <= r.right + 8
                && clientY >= r.top - 12 && clientY <= r.bottom + 12;
            const cx = r.left + r.width * 0.5;
            const cy = r.bottom - 24;
            const d = Math.hypot(clientX - cx, clientY - cy);
            if (inside && d < bestDist) {
                bestDist = d;
                bestIdx = Number(el.dataset.slotIdx);
            }
        }
        if (bestIdx !== null) return { slotIdx: bestIdx, inPicker: false };
        // Gentle snap near any ring center within 46px
        for (const el of activeEls) {
            const r = el.getBoundingClientRect();
            const d = Math.hypot(clientX - (r.left + r.width * 0.5), clientY - (r.bottom - 14));
            if (d < 46 && d < bestDist) {
                bestDist = d;
                bestIdx = Number(el.dataset.slotIdx);
            }
        }
        if (bestIdx !== null) return { slotIdx: bestIdx, inPicker: false };
        if (pickerCardEl) {
            const pr = pickerCardEl.getBoundingClientRect();
            if (clientX >= pr.left && clientX <= pr.right && clientY >= pr.top && clientY <= pr.bottom) {
                return { slotIdx: null, inPicker: true };
            }
        }
        return { slotIdx: null, inPicker: false };
    };

    for (let lane = 0; lane < 3; lane++) {
        for (const col of [2, 1, 0]) {
            const cell = col * 3 + lane;
            const slotIdx = activeCells.indexOf(cell);
            if (slotIdx < 0) {
                const locked = document.createElement('div');
                locked.className = 'hv-chibi-slot locked';
                grid3x3.appendChild(locked);
                continue;
            }
            const hid = state.draftSlots[slotIdx];
            const hero = hid ? findHero(hid) : null;
            const slotEl = document.createElement('div');
            slotEl.className = `hv-chibi-slot${hero ? ' filled' : ' empty'}${state.selectedSlotIndex === slotIdx ? ' selected' : ''}`;
            slotEl.dataset.slotIdx = String(slotIdx);
            slotEl.style.zIndex = String(2 + lane * 3);
            const rowTag = colShortNames[col] || '';
            if (hero) {
                const idleSheet = assetLoader.getHeroIdleSheet(hero.assetKey);
                const spriteImg = assetLoader.getHeroSprite(hero.assetKey);
                const artImg = assetLoader.getHeroAvatar(hero.assetKey);
                const imgSrc = spriteImg ? spriteImg.src : (artImg ? artImg.src : '');
                const phaseVal = (0.35 + slotIdx * 1.15).toFixed(2);
                const unitVisualHtml = idleSheet
                    ? `<canvas class="hv-chibi-unit hv-chibi-unit-canvas" data-idle-key="${escapeHtml(hero.assetKey)}" data-idle-phase="${phaseVal}" role="img" aria-label="${escapeHtml(hero.name)}"></canvas>`
                    : (imgSrc
                        ? `<img class="hv-chibi-unit" src="${imgSrc}" alt="${escapeHtml(hero.name)}">`
                        : `<div class="hv-chibi-fallback">${escapeHtml(hero.name.slice(0, 2))}</div>`);
                slotEl.title = `${hero.name} (Lv.${hero.level}) • Ô #${slotIdx + 1} (${rowTag}) — Kéo thả để đổi vị trí • Nhấp đúp để cất vào kho`;
                slotEl.innerHTML = `
                    <div class="hv-chibi-hud">
                        <span class="hv-chibi-fac" style="background:${hero.factionColor};">${hero.roleIcon}</span>
                        <div class="hv-chibi-hp-col">
                            <span class="hv-chibi-lv">${hero.level}</span>
                            <span class="hv-chibi-hpbar"><span></span></span>
                        </div>
                    </div>
                    ${unitVisualHtml}
                    <div class="hv-chibi-ring"></div>
                `;

                slotEl.addEventListener('pointerdown', (e) => {
                    if (e.button != null && e.button !== 0) return;
                    if (e.pointerType === 'mouse') e.preventDefault();
                    const startX = e.clientX;
                    const startY = e.clientY;
                    let isDragging = false;
                    let hoveredSlotIdx = null;
                    let hoveredPicker = false;
                    let ghostEl = null;

                    const clearDropHighlights = () => {
                        grid3x3.querySelectorAll('.hv-chibi-slot.drop-target').forEach(el => el.classList.remove('drop-target'));
                        if (pickerCardEl) pickerCardEl.classList.remove('drop-remove-hover');
                    };

                    const onMove = (ev) => {
                        const dist = Math.hypot(ev.clientX - startX, ev.clientY - startY);
                        if (!isDragging && dist >= 8) {
                            isDragging = true;
                            lastFormSlotTap = { slotIdx: -1, time: 0 };
                            slotEl.classList.add('dragging-source');
                            grid3x3.classList.add('is-dragging');
                            ghostEl = document.createElement('div');
                            ghostEl.className = 'hv-drag-ghost';
                            if (imgSrc) {
                                ghostEl.innerHTML = `<img src="${imgSrc}" alt="${escapeHtml(hero.name)}">`;
                            }
                            document.body.appendChild(ghostEl);
                        }
                        if (!isDragging) return;
                        if (ghostEl) {
                            ghostEl.style.transform = `translate3d(${ev.clientX - 56}px, ${ev.clientY - 78}px, 0) scale(1.06)`;
                        }
                        const hit = resolveDropTarget(ev.clientX, ev.clientY);
                        hoveredSlotIdx = hit.slotIdx;
                        hoveredPicker = hit.inPicker;
                        clearDropHighlights();
                        if (hoveredSlotIdx !== null && hoveredSlotIdx !== slotIdx) {
                            const targetEl = grid3x3.querySelector(`.hv-chibi-slot[data-slot-idx="${hoveredSlotIdx}"]`);
                            if (targetEl) targetEl.classList.add('drop-target');
                        } else if (hoveredPicker && pickerCardEl) {
                            pickerCardEl.classList.add('drop-remove-hover');
                        }
                    };

                    const cleanup = () => {
                        window.removeEventListener('pointermove', onMove);
                        window.removeEventListener('pointerup', onUp);
                        window.removeEventListener('pointercancel', onCancel);
                        slotEl.classList.remove('dragging-source');
                        grid3x3.classList.remove('is-dragging');
                        clearDropHighlights();
                        if (ghostEl) {
                            ghostEl.remove();
                            ghostEl = null;
                        }
                    };

                    const onUp = (ev) => {
                        if (isDragging) {
                            const finalHit = resolveDropTarget(ev.clientX, ev.clientY);
                            const destSlot = finalHit.slotIdx ?? hoveredSlotIdx;
                            const dropToPicker = finalHit.inPicker || hoveredPicker;
                            cleanup();
                            if (destSlot !== null && destSlot !== slotIdx) {
                                const prevDest = state.draftSlots[destSlot];
                                state.draftSlots[destSlot] = state.draftSlots[slotIdx];
                                state.draftSlots[slotIdx] = prevDest;
                                state.selectedSlotIndex = destSlot;
                                state.formationDirty = true;
                                renderFormation();
                            } else if (dropToPicker) {
                                state.draftSlots[slotIdx] = null;
                                state.selectedSlotIndex = slotIdx;
                                state.formationDirty = true;
                                renderFormation();
                            }
                            return;
                        }

                        cleanup();
                        const now = performance.now();
                        if (lastFormSlotTap.slotIdx === slotIdx && (now - lastFormSlotTap.time) <= 380) {
                            // Double-click / double-tap -> return hero to warehouse
                            lastFormSlotTap = { slotIdx: -1, time: 0 };
                            state.draftSlots[slotIdx] = null;
                            state.selectedSlotIndex = slotIdx;
                            state.formationDirty = true;
                            renderFormation();
                        } else {
                            lastFormSlotTap = { slotIdx, time: now };
                            syncSelectedSlotClass(slotIdx);
                        }
                    };

                    const onCancel = () => {
                        cleanup();
                    };

                    window.addEventListener('pointermove', onMove, { passive: true });
                    window.addEventListener('pointerup', onUp);
                    window.addEventListener('pointercancel', onCancel);
                });
            } else {
                slotEl.title = `Ô #${slotIdx + 1} (${rowTag}) — Trống (Chạm chọn ô rồi chọn tướng bên dưới hoặc kéo tướng vào đây)`;
                slotEl.innerHTML = `
                    <span class="hv-chibi-empty-tag">#${slotIdx + 1} ${rowTag}</span>
                    <span class="hv-chibi-plus">+</span>
                    <div class="hv-chibi-ring empty-ring"></div>
                `;
                slotEl.onclick = () => {
                    lastFormSlotTap = { slotIdx: -1, time: 0 };
                    syncSelectedSlotClass(slotIdx);
                };
            }
            grid3x3.appendChild(slotEl);
        }
    }

    grid3x3.querySelectorAll('canvas.hv-chibi-unit-canvas[data-idle-key]').forEach((canvasEl, idx) => {
        const key = canvasEl.dataset.idleKey;
        const sheet = assetLoader.getHeroIdleSheet(key);
        const fallback = assetLoader.getHeroSprite(key);
        const phase = Number(canvasEl.dataset.idlePhase || (0.35 + idx * 1.15));
        mountHeroDetailIdleCanvas(canvasEl, sheet, fallback, phase, 216);
    });

    const picker = document.getElementById('formationHeroPicker');
    const prevPickerScroll = picker ? picker.scrollTop : 0;
    picker.innerHTML = '';
    const pickerHeroes = state.data.heroes
        .filter(h => state.formationFactionFilter === 'ALL' || h.faction === state.formationFactionFilter)
        .slice()
        .sort((a, b) =>
            ((state.draftSlots.includes(b.id) ? 1 : 0) - (state.draftSlots.includes(a.id) ? 1 : 0))
            || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0))
            || (b.level - a.level)
        );

    for (const h of pickerHeroes) {
        const usedAt = state.draftSlots.indexOf(h.id);
        const artImg = assetLoader.getHeroAvatar(h.assetKey);
        const fc = h.factionColor || '#38bdf8';
        const item = document.createElement('button');
        item.type = 'button';
        item.className = `hv-roster-tile hv-fpick-tile rarity-${h.rarity}${usedAt >= 0 ? ' in-team' : ''}`;
        item.title = `${h.name} (Lv.${h.level} • ${formatStarTierLabel(h.stars)} • ⚔️ ${fmtNum(h.stats.combatPower)})${usedAt >= 0 ? ` — Đang ở ô #${usedAt + 1} (Chạm để gỡ)` : ' — Chạm để xếp vào đội'}`;
        item.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${h.roleIcon}</span>
            <span class="hv-tile-lv">${h.level}</span>
            ${artImg
                ? `<img class="hv-tile-img" src="${artImg.src}" alt="${escapeHtml(h.name)}">`
                : `<div class="hv-tile-fallback" style="background:linear-gradient(135deg,${h.primaryColor},${h.accentColor});">${escapeHtml(h.name.slice(0, 2).toUpperCase())}</div>`}
            <div class="hv-tile-stars">${renderTileStarsHtml(h.stars)}</div>
            ${usedAt >= 0 ? '<span class="hv-fpick-check">✓</span>' : ''}
        `;
        item.onclick = () => {
            if (usedAt >= 0) {
                state.draftSlots[usedAt] = null;
                state.selectedSlotIndex = usedAt;
            } else {
                let targetSlot = state.selectedSlotIndex;
                if (state.draftSlots[targetSlot] != null) {
                    const firstEmpty = state.draftSlots.findIndex(x => x == null);
                    if (firstEmpty >= 0) targetSlot = firstEmpty;
                }
                state.draftSlots[targetSlot] = h.id;
                const nextEmpty = state.draftSlots.findIndex(x => x == null);
                if (nextEmpty >= 0) state.selectedSlotIndex = nextEmpty;
            }
            state.formationDirty = true;
            renderFormation();
        };
        picker.appendChild(item);
    }
    if (prevPickerScroll > 0) picker.scrollTop = prevPickerScroll;
}

function computeHeroRefundPreview(h) {
    let gold = 0;
    let exp = 0;
    let stones = 0;
    for (let lv = 1; lv < (h.level || 1); lv++) {
        gold += 120 + lv * 45;
        exp += 80 + lv * 35;
    }
    for (let tr = 1; tr < (h.tier || 1); tr++) {
        gold += 1200 * tr * tr;
        stones += 50 * tr;
    }
    const baseSoul = h.rarity === 'SSR' ? 600 : (h.rarity === 'SR' ? 250 : 100);
    const soulGain = baseSoul + (h.shards || 0) * 4;
    const splitShards = 50 + (h.shards || 0);
    return { gold, exp, stones, soulGain, splitShards };
}

function getOrBuildAwakenDraft(h) {
    const allHeroesList = state.data?.heroes || [];
    const aw = h.awakening;
    if (!state.awakenDraft || state.awakenDraft.heroId !== h.id || state.awakenDraft.stars !== h.stars) {
        const autoSelfCopies = aw && aw.canAwakenFurther
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === h.templateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))
                .slice(0, aw.selfCopiesNeeded)
                .map(oh => oh.id)
            : [];
        const autoPartnerHero = aw && aw.partnerTemplateCode
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0]
            : null;
        const autoPartnerMode = aw && aw.partnerTemplateCode
            ? (autoPartnerHero ? 'HERO' : (aw.partnerShardsHave >= aw.partnerShardsNeeded ? 'SHARDS' : null))
            : null;
        state.awakenDraft = {
            heroId: h.id,
            stars: h.stars,
            selfFodderHeroIds: autoSelfCopies,
            partnerMode: autoPartnerMode,
            partnerFodderHeroId: autoPartnerHero ? autoPartnerHero.id : null,
            factionFodderHeroIds: [],
            factionShardHeroIds: []
        };
    }
    const awDraft = state.awakenDraft;
    awDraft.selfFodderHeroIds = (awDraft.selfFodderHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.id !== h.id && sh.templateCode === h.templateCode && !sh.deployedInFormation;
    });
    if (awDraft.partnerMode === 'HERO') {
        const ph = awDraft.partnerFodderHeroId ? findHero(awDraft.partnerFodderHeroId) : null;
        if (!ph || ph.id === h.id || ph.templateCode !== aw?.partnerTemplateCode || ph.deployedInFormation) {
            const fallbackPartner = allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw?.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0];
            awDraft.partnerFodderHeroId = fallbackPartner ? fallbackPartner.id : null;
            if (!awDraft.partnerFodderHeroId) awDraft.partnerMode = null;
        }
    }
    const reservedOtherIds = new Set([
        ...(awDraft.selfFodderHeroIds || []),
        ...(awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId ? [awDraft.partnerFodderHeroId] : [])
    ]);
    awDraft.factionFodderHeroIds = (awDraft.factionFodderHeroIds || []).filter(fid => {
        const fh = findHero(fid);
        return fh && fh.id !== h.id && fh.faction === h.faction && !fh.deployedInFormation && !reservedOtherIds.has(fid);
    });
    awDraft.factionShardHeroIds = (awDraft.factionShardHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.faction === h.faction && !awDraft.factionFodderHeroIds.includes(sid) && !reservedOtherIds.has(sid);
    });

    const selfByShardsCount = Math.floor((h.shards || 0) / 50);
    const selfSelectedOrAvailable = aw && aw.canAwakenFurther
        ? Math.min(aw.selfCopiesNeeded, awDraft.selfFodderHeroIds.length + selfByShardsCount)
        : 0;
    const selfReady = Boolean(aw && aw.canAwakenFurther && selfSelectedOrAvailable >= aw.selfCopiesNeeded);
    const partnerSelectedCount = aw?.partnerTemplateCode
        ? ((awDraft.partnerMode === 'SHARDS' && aw.partnerShardsHave >= aw.partnerShardsNeeded)
            || (awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId != null) ? 1 : 0)
        : 1;
    const factionSelectedCount = awDraft.factionFodderHeroIds.length + awDraft.factionShardHeroIds.length;
    const allAwakenSelected = Boolean(aw && aw.canAwakenFurther
        && selfReady
        && partnerSelectedCount >= 1
        && factionSelectedCount >= aw.factionFoddersNeeded
        && (state.data?.profile?.gold ?? 0) >= aw.goldCost
        && (state.data?.profile?.breakthroughStones ?? 0) >= (aw.stoneCost || 0));

    return {
        awDraft,
        selfSelectedOrAvailable,
        selfReady,
        partnerSelectedCount,
        factionSelectedCount,
        allAwakenSelected
    };
}

function estimateHeroAwakenProgress(h, allHeroes) {
    const aw = h.awakening;
    if (!aw || !aw.canAwakenFurther) return { have: 1, need: 1, ready: false, maxed: true };
    const totalNeed = 1 + aw.selfCopiesNeeded + (aw.partnerTemplateCode ? 1 : 0) + aw.factionFoddersNeeded;
    const selfHave = Math.min(aw.selfCopiesNeeded, aw.selfCopiesHave || 0);
    const partnerHave = aw.partnerTemplateCode
        ? ((aw.partnerCanUseHero || (aw.partnerShardsHave >= aw.partnerShardsNeeded)) ? 1 : 0)
        : 0;
    const otherSameFaction = allHeroes.filter(oh => oh.id !== h.id && oh.faction === h.faction && !oh.deployedInFormation).length;
    const approxFactionAvail = Math.max(0, otherSameFaction - Math.min(aw.selfDuplicateCopiesHave || 0, aw.selfCopiesNeeded) - (aw.partnerCanUseHero ? 1 : 0));
    const factionHave = Math.min(aw.factionFoddersNeeded, approxFactionAvail);
    const have = Math.min(totalNeed, 1 + selfHave + partnerHave + factionHave);
    return { have, need: totalNeed, ready: Boolean(aw.quickReady), maxed: false };
}

function renderAwakenLab(resetScroll = false) {
    const root = document.getElementById('awakenLabRoot');
    if (!root || !state.data) return;
    const prevLabScroll = resetScroll ? 0 : (root.querySelector('.hv-awlab-grid-scroll')?.scrollTop || 0);

    const allHeroes = state.data.heroes || [];
    const labTab = state.awakenLabTab || 'awaken';
    const facFilter = state.awakenLabFaction || 'ALL';
    const FACTION_META = [
        { key: 'ALL', icon: '🌈', label: 'Tất cả', color: '#facc15' },
        { key: 'SCIENCE', icon: '⚙️', label: 'Khoa Học', color: '#38bdf8' },
        { key: 'MAGIC', icon: '✨', label: 'Ma Pháp', color: '#a855f7' },
        { key: 'COMBAT', icon: '🔥', label: 'Võ Đạo', color: '#f97316' },
        { key: 'DEMON', icon: '😈', label: 'Ác Ma', color: '#e11d48' },
        { key: 'DIVINE', icon: '☀️', label: 'Thần Minh', color: '#eab308' }
    ];
    const facIconMap = { SCIENCE: '⚙️', MAGIC: '✨', COMBAT: '🔥', DEMON: '😈', DIVINE: '☀️' };

    const filtered = allHeroes
        .filter(h => facFilter === 'ALL' || h.faction === facFilter)
        .sort((a, b) => {
            if (labTab === 'awaken') {
                const ar = a.awakening?.quickReady ? 1 : 0;
                const br = b.awakening?.quickReady ? 1 : 0;
                if (br !== ar) return br - ar;
                const ac = a.awakening?.canAwakenFurther ? 1 : 0;
                const bc = b.awakening?.canAwakenFurther ? 1 : 0;
                if (bc !== ac) return bc - ac;
                return (b.stars - a.stars) || (b.level - a.level) || (b.stats.combatPower - a.stats.combatPower);
            }
            const aInvest = (a.level > 1 || a.tier > 1) ? 2 : (a.canSplitToShards ? 1 : 0);
            const bInvest = (b.level > 1 || b.tier > 1) ? 2 : (b.canSplitToShards ? 1 : 0);
            return (bInvest - aInvest) || (b.level - a.level) || (b.stars - a.stars) || (a.id - b.id);
        });

    let selected = filtered.find(h => h.id === state.awakenLabHeroId) || filtered[0] || allHeroes[0] || null;
    state.awakenLabHeroId = selected ? selected.id : null;

    if (!selected) {
        root.innerHTML = `<div class="hv-awlab-upper" style="flex:1;justify-content:center;align-items:center;color:#e2e8f0;font-weight:800;">Chưa có anh hùng nào. Hãy vào Triệu Hồi trước!</div>`;
        return;
    }

    const h = selected;
    const aw = h.awakening;
    const fc = h.factionColor || '#38bdf8';
    const fIco = facIconMap[h.faction] || h.roleIcon || '✦';
    const idleSheet = assetLoader.getHeroIdleSheet(h.assetKey);
    const spriteImg = assetLoader.getHeroSprite(h.assetKey);
    const artImg = assetLoader.getHeroAvatar(h.assetKey);

    const draftInfo = getOrBuildAwakenDraft(h);
    const { awDraft, selfSelectedOrAvailable, selfReady, partnerSelectedCount, factionSelectedCount, allAwakenSelected } = draftInfo;
    const refund = computeHeroRefundPreview(h);

    // Keep batch return selection valid against latest undeployed heroes
    const validHeroMap = new Map(allHeroes.map(x => [x.id, x]));
    state.awakenLabReturnIds = (state.awakenLabReturnIds || []).filter(id => {
        const x = validHeroMap.get(id);
        return x && !x.deployedInFormation;
    });
    const batchReturnSet = new Set(state.awakenLabReturnIds);
    const batchHeroes = state.awakenLabReturnIds.map(id => validHeroMap.get(id)).filter(Boolean);
    const isBatchReturn = labTab === 'return' && batchHeroes.length > 0;
    const batchTotals = batchHeroes.reduce((acc, bh) => {
        const rf = computeHeroRefundPreview(bh);
        acc.gold += rf.gold;
        acc.exp += rf.exp;
        acc.stones += rf.stones;
        acc.soulGain += rf.soulGain;
        if (bh.canSplitToShards) {
            acc.splittableIds.push(bh.id);
            acc.splitShards += rf.splitShards;
        }
        return acc;
    }, { gold: 0, exp: 0, stones: 0, soulGain: 0, splittableIds: [], splitShards: 0 });

    const showNext = labTab === 'awaken' && aw?.canAwakenFurther;
    const statLvLabel = showNext ? `Cấp: Lv.${aw.nextMaxLevel}` : `Cấp: Lv.${h.level}`;
    const shownAtk = showNext ? Math.round(h.stats.atk * (1 + (aw.atkBonusPct || 0) / 100)) : h.stats.atk;
    const shownHp = showNext ? Math.round(h.stats.hp * (1 + (aw.hpBonusPct || 0) / 100)) : h.stats.hp;
    const shownDef = showNext ? Math.round(h.stats.def * (1 + ((aw.atkBonusPct || 0) * 0.5) / 100)) : h.stats.def;
    const shownSpd = showNext ? h.stats.spd + 6 : h.stats.spd;
    const targetStars = showNext ? aw.nextStars : h.stars;

    const partnerImg = aw?.partnerAssetKey ? assetLoader.getHeroAvatar(aw.partnerAssetKey) : null;
    const selfStarsText = '★'.repeat(Math.min(5, h.stars));
    const canReset = h.level > 1 || h.tier > 1;
    const canDismantle = !h.deployedInFormation && allHeroes.length > 1;

    const quickRsrCandidates = filtered.filter(oh => !oh.deployedInFormation && oh.level === 1 && oh.tier === 1 && (oh.rarity === 'R' || oh.rarity === 'SR'));
    const quickDupCandidates = (() => {
        const byTpl = new Map();
        for (const oh of allHeroes) {
            if (!byTpl.has(oh.templateCode)) byTpl.set(oh.templateCode, []);
            byTpl.get(oh.templateCode).push(oh);
        }
        const picks = [];
        for (const list of byTpl.values()) {
            if (list.length < 2) continue;
            // Keep highest-star/level copy as primary, pick remaining eligible Lv.1 copies in current filter
            const sortedCopies = [...list].sort((a, b) => (b.stars - a.stars) || (b.level - a.level) || (a.id - b.id));
            const primaryId = sortedCopies[0].id;
            for (const c of sortedCopies) {
                if (c.id !== primaryId && c.canSplitToShards && filtered.some(f => f.id === c.id)) {
                    picks.push(c);
                }
            }
        }
        return picks;
    })();

    const middleStripHtml = labTab === 'awaken'
        ? (aw?.canAwakenFurther ? `
            <div class="hv-awlab-mat-slots">
                <div class="hv-awlab-slot is-base" title="Bản chính: ${escapeHtml(h.name)} (${formatStarTierLabel(h.stars)})">
                    <div class="hv-awlab-slot-frame">
                        <span class="hv-awlab-slot-fac" style="background:${fc};">${fIco}</span>
                        <span class="hv-awlab-slot-cnt">1/1</span>
                        ${artImg ? `<img src="${artImg.src}" alt="${escapeHtml(h.name)}">` : `<span>${fIco}</span>`}
                        <span class="hv-awlab-slot-stars">${selfStarsText}</span>
                    </div>
                    <span class="hv-awlab-slot-nm">${escapeHtml(h.name)}</span>
                </div>

                <button type="button" class="hv-awlab-slot${selfReady ? ' ready' : ' lack'}" id="btnLabMatSelf"
                    title="Bản thể ${escapeHtml(aw.selfName)} (Chạm để chọn bản thể/mảnh)">
                    ${!selfReady && (aw.selfCopiesHave || 0) > 0 ? '<span class="hv-awlab-slot-dot"></span>' : ''}
                    <div class="hv-awlab-slot-frame">
                        <span class="hv-awlab-slot-fac" style="background:${fc};">${fIco}</span>
                        <span class="hv-awlab-slot-cnt">${selfSelectedOrAvailable}/${aw.selfCopiesNeeded}</span>
                        ${artImg ? `<img src="${artImg.src}" alt="${escapeHtml(aw.selfName)}">` : `<span>${fIco}</span>`}
                        <span class="hv-awlab-slot-stars">★★★★★</span>
                    </div>
                    <span class="hv-awlab-slot-nm">${escapeHtml(aw.selfName)}</span>
                </button>

                ${aw.partnerTemplateCode ? `
                <button type="button" class="hv-awlab-slot${partnerSelectedCount >= 1 ? ' ready' : ' lack'}" id="btnLabMatPartner"
                    title="Tướng chỉ định ${escapeHtml(aw.partnerName)} (Chạm để chọn)">
                    ${partnerSelectedCount < 1 && (aw.partnerCanUseHero || aw.partnerShardsHave >= aw.partnerShardsNeeded) ? '<span class="hv-awlab-slot-dot"></span>' : ''}
                    <div class="hv-awlab-slot-frame">
                        <span class="hv-awlab-slot-fac" style="background:${fc};">${fIco}</span>
                        <span class="hv-awlab-slot-cnt">${partnerSelectedCount}/1</span>
                        ${partnerImg ? `<img src="${partnerImg.src}" alt="${escapeHtml(aw.partnerName)}">` : `<span>👤</span>`}
                        <span class="hv-awlab-slot-stars">★★★★★</span>
                    </div>
                    <span class="hv-awlab-slot-nm">${escapeHtml(aw.partnerName)}</span>
                </button>
                ` : ''}

                ${(() => {
                    const pickedLabFac = (awDraft.factionFodderHeroIds[0] && findHero(awDraft.factionFodderHeroIds[0]))
                        || (awDraft.factionShardHeroIds[0] && findHero(awDraft.factionShardHeroIds[0]))
                        || null;
                    const pickedLabFacImg = pickedLabFac ? assetLoader.getHeroAvatar(pickedLabFac.assetKey) : null;
                    return `
                <button type="button" class="hv-awlab-slot qmark${factionSelectedCount >= aw.factionFoddersNeeded ? ' ready' : ' lack'}" id="btnLabMatFaction"
                    title="Phôi cùng hệ ${escapeHtml(h.factionName)}: ${factionSelectedCount}/${aw.factionFoddersNeeded} (Chạm để chọn)">
                    ${factionSelectedCount < aw.factionFoddersNeeded && aw.quickReady ? '<span class="hv-awlab-slot-dot"></span>' : ''}
                    <div class="hv-awlab-slot-frame">
                        <span class="hv-awlab-slot-fac" style="background:${fc};">${fIco}</span>
                        <span class="hv-awlab-slot-cnt">${factionSelectedCount}/${aw.factionFoddersNeeded}</span>
                        ${pickedLabFacImg ? `<img src="${pickedLabFacImg.src}" alt="${escapeHtml(pickedLabFac.name)}">` : `<span class="hv-awlab-slot-qmark">?</span>`}
                        <span class="hv-awlab-slot-stars">${renderMiniHeroStarsHtml(pickedLabFac ? pickedLabFac.stars : 5)}</span>
                    </div>
                    <span class="hv-awlab-slot-nm">${pickedLabFac && aw.factionFoddersNeeded === 1 ? escapeHtml(pickedLabFac.name) : 'Cùng hệ'}</span>
                </button>`;
                })()}
            </div>
            <div class="hv-awlab-cta-col">
                <button type="button" class="hv-awaken-cta-green hv-awlab-cta-green${allAwakenSelected ? ' ready' : ''}" id="btnLabAwakenConfirm">Thức Tỉnh</button>
                ${(aw.stoneCost || 0) > 0 ? `<span class="hv-awlab-stone-chip${(state.data?.profile?.breakthroughStones ?? 0) >= aw.stoneCost ? '' : ' lack'}" title="Đá Tiến Bậc yêu cầu cho bậc Trăng Khuyết / Mặt Trời">🔮 ${fmtCompact(aw.stoneCost)}</span>` : ''}
            </div>
        ` : `
            <div style="flex:1;text-align:center;color:#fde047;font-size:12px;font-weight:900;padding:8px 4px;">
                🏆 ${escapeHtml(h.name)} đã đạt Thức Tỉnh Cực Hạn (${formatStarTierLabel(h.stars)})!
            </div>
        `)
        : (isBatchReturn ? `
            <div class="hv-awlab-mat-slots" style="align-items:center;">
                <div class="hv-awlab-refund-tile" title="Tổng Xu Linh Hồn khi Phân Rã Nhanh">
                    <span class="hv-awlab-refund-ico">👻</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(batchTotals.soulGain)}</span>
                    <span class="hv-awlab-refund-lbl">Xu Hồn</span>
                </div>
                <div class="hv-awlab-refund-tile" title="Tổng Mảnh nhận được khi Tách Nhanh bản thể Lv.1 trùng">
                    <span class="hv-awlab-refund-ico">🧩</span>
                    <span class="hv-awlab-refund-val">${batchTotals.splittableIds.length > 0 ? '+' + fmtCompact(batchTotals.splitShards) : '0'}</span>
                    <span class="hv-awlab-refund-lbl">Tách Mảnh</span>
                </div>
                <div class="hv-awlab-refund-tile" title="Tổng Vàng hoàn trả">
                    <span class="hv-awlab-refund-ico">🪙</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(batchTotals.gold)}</span>
                    <span class="hv-awlab-refund-lbl">Vàng</span>
                </div>
                <div class="hv-awlab-refund-tile" title="Tổng EXP hoàn trả">
                    <span class="hv-awlab-refund-ico">📘</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(batchTotals.exp)}</span>
                    <span class="hv-awlab-refund-lbl">EXP</span>
                </div>
            </div>
            <div class="hv-awlab-return-btns">
                <button type="button" class="btn btn-danger btn-xs" id="btnLabBatchDismantle">⚡ Điều trả (${batchHeroes.length})</button>
                <div style="display:flex;gap:4px;">
                    <button type="button" class="btn btn-primary btn-xs" id="btnLabBatchSplit" ${batchTotals.splittableIds.length > 0 ? '' : 'disabled'} title="Tách nhanh ${batchTotals.splittableIds.length} bản thể Lv.1 trùng thành +${batchTotals.splitShards} Mảnh">🧩 Tách (${batchTotals.splittableIds.length})</button>
                    <button type="button" class="btn btn-secondary btn-xs" id="btnLabClearBatch" title="Bỏ chọn toàn bộ">✕ Hủy</button>
                </div>
            </div>
        ` : `
            <div class="hv-awlab-mat-slots" style="align-items:center;">
                <div class="hv-awlab-refund-tile" title="Vàng hoàn trả khi Tái Sinh / Phân Rã">
                    <span class="hv-awlab-refund-ico">🪙</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(refund.gold)}</span>
                    <span class="hv-awlab-refund-lbl">Vàng</span>
                </div>
                <div class="hv-awlab-refund-tile" title="EXP hoàn trả khi Tái Sinh / Phân Rã">
                    <span class="hv-awlab-refund-ico">📘</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(refund.exp)}</span>
                    <span class="hv-awlab-refund-lbl">EXP</span>
                </div>
                <div class="hv-awlab-refund-tile" title="Đá Tiến Bậc hoàn trả khi Tái Sinh / Phân Rã">
                    <span class="hv-awlab-refund-ico">🔮</span>
                    <span class="hv-awlab-refund-val">${fmtCompact(refund.stones)}</span>
                    <span class="hv-awlab-refund-lbl">Đá Bậc</span>
                </div>
                <div class="hv-awlab-refund-tile" title="Xu Linh Hồn khi Phân Rã hoặc +Mảnh khi Tách">
                    <span class="hv-awlab-refund-ico">${h.canSplitToShards ? '🧩' : '👻'}</span>
                    <span class="hv-awlab-refund-val">${h.canSplitToShards ? '+' + refund.splitShards : fmtCompact(refund.soulGain)}</span>
                    <span class="hv-awlab-refund-lbl">${h.canSplitToShards ? 'Tách Mảnh' : 'Xu Hồn'}</span>
                </div>
            </div>
            <div class="hv-awlab-return-btns">
                <button type="button" class="btn btn-gold btn-xs" id="btnLabResetHero" ${canReset ? '' : 'disabled'} title="Đưa về Lv.1 Bậc 1, hoàn 100% tài nguyên">♻️ Tái Sinh</button>
                <div style="display:flex;gap:4px;">
                    <button type="button" class="btn btn-primary btn-xs" id="btnLabSplitHero" ${h.canSplitToShards ? '' : 'disabled'} title="${escapeHtml(h.canSplitToShards ? 'Tách bản thể Lv.1 thành +50 Mảnh' : (h.splitBlockReason || 'Chỉ tách tướng Lv.1 không mặc đồ/Thiên Phú'))}">🧩 Tách</button>
                    <button type="button" class="btn btn-danger btn-xs" id="btnLabDismantleHero" ${canDismantle ? '' : 'disabled'} title="${h.deployedInFormation ? 'Gỡ khỏi đội hình trước khi Phân Rã' : 'Phân Rã nhận Xu Linh Hồn + hoàn 100% tài nguyên'}">🔥 Rã</button>
                </div>
            </div>
        `);

    root.innerHTML = `
        <div class="hv-awlab-upper">
            <div class="hv-awlab-pedestal" aria-hidden="true"></div>

            <div class="hv-awlab-tabs">
                <button type="button" class="hv-awlab-tab-btn${labTab === 'awaken' ? ' active' : ''}" data-awlabtab="awaken">Thức Tỉnh</button>
                <button type="button" class="hv-awlab-tab-btn${labTab === 'return' ? ' active' : ''}" data-awlabtab="return">Điều Trả</button>
            </div>

            <div class="hv-awlab-stage-body">
                <div class="hv-awlab-stats">
                    <div class="hv-awlab-stats-head">
                        <span id="btnAwLabStatDetail" style="cursor:pointer;" title="Chạm xem đầy đủ thuộc tính nâng cao">! ${statLvLabel}</span>
                        <button type="button" class="hv-awlab-inspect-btn" id="btnAwLabInspectHero" title="Xem chi tiết tướng">🔍</button>
                    </div>
                    <div class="hv-awlab-stat-row">
                        <span class="hv-awlab-stat-ico">⚔️</span>
                        <span class="hv-awlab-stat-val">${fmtNum(shownAtk)}</span>
                        ${showNext ? '<span class="hv-awlab-stat-up">⬆</span>' : ''}
                    </div>
                    <div class="hv-awlab-stat-row">
                        <span class="hv-awlab-stat-ico">❤️</span>
                        <span class="hv-awlab-stat-val">${fmtNum(shownHp)}</span>
                        ${showNext ? '<span class="hv-awlab-stat-up">⬆</span>' : ''}
                    </div>
                    <div class="hv-awlab-stat-row">
                        <span class="hv-awlab-stat-ico">🛡️</span>
                        <span class="hv-awlab-stat-val">${fmtNum(shownDef)}</span>
                        ${showNext ? '<span class="hv-awlab-stat-up">⬆</span>' : ''}
                    </div>
                    <div class="hv-awlab-stat-row">
                        <span class="hv-awlab-stat-ico">⚡</span>
                        <span class="hv-awlab-stat-val">${fmtNum(shownSpd)}</span>
                        ${showNext ? '<span class="hv-awlab-stat-up">⬆</span>' : ''}
                    </div>
                </div>

                <div class="hv-awlab-chibi-wrap">
                    ${idleSheet
                        ? `<canvas class="hv-awlab-chibi-img hv-awlab-chibi-canvas" data-idle-key="${escapeHtml(h.assetKey)}" role="img" aria-label="${escapeHtml(h.name)}"></canvas>`
                        : (spriteImg
                            ? `<img class="hv-awlab-chibi-img" src="${spriteImg.src}" alt="${escapeHtml(h.name)}">`
                            : `<div class="hv-awlab-chibi-fb">${artImg ? `<img src="${artImg.src}" alt="${escapeHtml(h.name)}">` : ''}</div>`)}
                </div>

                <div class="hv-awlab-hero-meta">
                    <div class="hv-awlab-name-line">
                        <span>${escapeHtml(h.name)}</span>
                        <span class="hv-awlab-fac-orb" style="background:${fc};" title="${escapeHtml(h.factionName)}">${fIco}</span>
                    </div>
                    <div class="hv-awlab-star-line">${renderHeroStarsHtml(targetStars)}</div>
                </div>
            </div>
        </div>

        <div class="hv-awlab-mat-strip">
            ${middleStripHtml}
        </div>

        <div class="hv-awlab-drawer">
            <div class="hv-awlab-drawer-head">
                <span class="hv-awlab-drawer-title">
                    ${labTab === 'awaken'
                        ? 'Anh hùng thức tỉnh nhận được'
                        : (isBatchReturn
                            ? `Đã chọn ${batchHeroes.length} tướng`
                            : 'Chọn anh hùng điều trả')}
                </span>
                <div style="display:flex;align-items:center;gap:4px;">
                    ${labTab === 'return' ? `
                        <button type="button" class="btn btn-gold btn-xs hv-awlab-qpick-btn" id="btnLabQuickPickRsr" ${quickRsrCandidates.length > 0 ? '' : 'disabled'} title="Chọn nhanh toàn bộ tướng R &amp; SR Lv.1 chưa ra trận">⚡ R/SR (${quickRsrCandidates.length})</button>
                        <button type="button" class="btn btn-primary btn-xs hv-awlab-qpick-btn" id="btnLabQuickPickDups" ${quickDupCandidates.length > 0 ? '' : 'disabled'} title="Chọn nhanh toàn bộ bản thể Lv.1 trùng có thể Tách Mảnh">🧩 Trùng (${quickDupCandidates.length})</button>
                    ` : ''}
                    <button type="button" class="btn btn-gold hv-awlab-help-btn" id="btnAwLabHelp" title="Quy tắc Phòng Thức Tỉnh">?</button>
                </div>
            </div>
            ${state.awakenLabHelpOpen ? `
                <div class="hv-awlab-help-pop">
                    ${labTab === 'awaken'
                        ? '<strong>🌟 Quy tắc Thức Tỉnh:</strong> Chọn tướng bên dưới, chạm từng ô nguyên liệu để chọn bản thể / tướng chỉ định / phôi cùng hệ rồi nhấn <strong>Thức Tỉnh</strong>. Hoàn trả 100% tài nguyên đầu tư của tướng phôi & tự tháo đồ về túi.'
                        : '<strong>♻️ Quy tắc Điều Trả & Điều Trả Nhanh:</strong> Bấm <strong>⚡ R/SR</strong> hoặc <strong>🧩 Trùng</strong> (hoặc chạm nhiều thẻ tướng chưa ra trận) để <strong>Điều trả nhanh</strong> hàng loạt nhận Xu Linh Hồn / Mảnh. Tướng đã nâng cấp có thể <strong>♻️ Tái Sinh</strong> hoàn 100% tài nguyên.'}
                </div>
            ` : ''}
            <div class="hv-awlab-grid-scroll">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty" style="padding:24px 8px;">Không có anh hùng nào thuộc hệ này.</div>'
                    : `<div class="hv-awlab-grid">
                        ${filtered.map(oh => {
                            const isBatchPicked = labTab === 'return' && batchReturnSet.has(oh.id);
                            const isSel = labTab === 'return' ? (isBatchReturn ? isBatchPicked : oh.id === h.id) : (oh.id === h.id);
                            const ohImg = assetLoader.getHeroAvatar(oh.assetKey);
                            const ohFac = facIconMap[oh.faction] || oh.roleIcon || '✦';
                            const prog = estimateHeroAwakenProgress(oh, allHeroes);
                            const nextSt = oh.awakening?.canAwakenFurther ? oh.awakening.nextStars : oh.stars;
                            const starDisplay = nextSt >= 16
                                ? `<span class="hv-awlab-tile-stars sun">${'☀️'.repeat(Math.min(5, nextSt - 15))}</span>`
                                : (nextSt >= 11
                                    ? `<span class="hv-awlab-tile-stars moon">${'🌙'.repeat(Math.min(5, nextSt - 10))}</span>`
                                    : (nextSt >= 6
                                        ? `<span class="hv-awlab-tile-stars purple">${'★'.repeat(Math.min(5, nextSt - 5))}</span>`
                                        : `<span class="hv-awlab-tile-stars">${'★'.repeat(nextSt)}</span>`));
                            const pct = Math.min(100, Math.round((prog.have / Math.max(1, prog.need)) * 100));
                            const showDot = labTab === 'awaken' ? prog.ready : (oh.canSplitToShards || oh.level > 1);
                            return `
                                <button type="button" class="hv-awlab-tile rarity-${escapeHtml(oh.rarity)}${isSel ? ' selected' : ''}${labTab === 'return' && oh.deployedInFormation ? ' is-deployed' : ''}" data-labheroid="${oh.id}">
                                    ${showDot ? '<span class="hv-awlab-tile-dot"></span>' : ''}
                                    <div class="hv-awlab-tile-frame">
                                        <span class="hv-awlab-tile-fac" style="background:${oh.factionColor || '#38bdf8'};">${ohFac}</span>
                                        <span class="hv-awlab-tile-lv">Lv.${oh.level}</span>
                                        ${ohImg ? `<img src="${ohImg.src}" alt="${escapeHtml(oh.name)}">` : ''}
                                        ${starDisplay}
                                        ${isSel ? '<span class="hv-awlab-tile-check">✔</span>' : ''}
                                    </div>
                                    ${labTab === 'awaken' ? `
                                        <div class="hv-awlab-tile-bar">
                                            <span class="hv-awlab-tile-bar-fill${prog.ready ? '' : ' partial'}" style="width:${pct}%"></span>
                                            <span class="hv-awlab-tile-bar-txt">${prog.maxed ? 'MAX' : `${prog.have}/${prog.need}`}</span>
                                        </div>
                                    ` : `
                                        <span class="hv-awlab-tile-sub">${oh.deployedInFormation ? '⚔️ ' : ''}${escapeHtml(oh.name)}</span>
                                    `}
                                </button>
                            `;
                        }).join('')}
                    </div>`
                }
            </div>
            <div class="hv-awlab-bottom-bar">
                <button type="button" class="hv-bag-back-btn" id="btnAwLabBack" title="Quay về Thành Chính">
                    <svg viewBox="0 0 64 32" width="44" height="22" aria-hidden="true">
                        <path d="M4 16 L24 4 L21 12 L60 12 L52 20 L21 20 L24 28 Z" fill="#facc15" stroke="#1e0b00" stroke-width="2.5" stroke-linejoin="round"/>
                    </svg>
                </button>
                <div class="hv-awlab-fac-row">
                    ${FACTION_META.map(fm => {
                        const hasReadyInFac = labTab === 'awaken' && allHeroes.some(oh => (fm.key === 'ALL' || oh.faction === fm.key) && oh.awakening?.quickReady);
                        return `
                            <button type="button" class="hv-awlab-fac-btn${facFilter === fm.key ? ' active' : ''}" data-awlabfac="${fm.key}"
                                style="background:radial-gradient(circle at 35% 30%, ${fm.color}, #1e293b);" title="${fm.label}">
                                <span>${fm.icon}</span>
                                ${hasReadyInFac ? '<span class="notif-dot"></span>' : ''}
                            </button>
                        `;
                    }).join('')}
                </div>
            </div>
        </div>
    `;

    const awLabCanvas = root.querySelector('canvas.hv-awlab-chibi-canvas[data-idle-key]');
    if (awLabCanvas) {
        const key = awLabCanvas.dataset.idleKey;
        mountHeroDetailIdleCanvas(awLabCanvas, assetLoader.getHeroIdleSheet(key), assetLoader.getHeroSprite(key), 0.5, 220);
    }

    root.querySelectorAll('[data-awlabtab]').forEach(btn => {
        btn.onclick = () => {
            state.awakenLabTab = btn.dataset.awlabtab || 'awaken';
            state.awakenLabReturnIds = [];
            renderAwakenLab(true);
        };
    });
    root.querySelectorAll('[data-awlabfac]').forEach(btn => {
        btn.onclick = () => {
            state.awakenLabFaction = btn.dataset.awlabfac || 'ALL';
            renderAwakenLab(true);
        };
    });
    if (prevLabScroll > 0) {
        const sc = root.querySelector('.hv-awlab-grid-scroll');
        if (sc) sc.scrollTop = prevLabScroll;
    }
    root.querySelectorAll('[data-labheroid]').forEach(btn => {
        btn.onclick = () => {
            const nextId = Number(btn.dataset.labheroid);
            if (labTab === 'return') {
                const clickedHero = validHeroMap.get(nextId);
                state.awakenLabHeroId = nextId;
                if (clickedHero && !clickedHero.deployedInFormation) {
                    const idx = state.awakenLabReturnIds.indexOf(nextId);
                    if (idx >= 0) {
                        state.awakenLabReturnIds.splice(idx, 1);
                    } else if (clickedHero.level === 1 && clickedHero.tier === 1) {
                        state.awakenLabReturnIds.push(nextId);
                    } else if (state.awakenLabReturnIds.length > 0) {
                        state.awakenLabReturnIds.push(nextId);
                    }
                } else {
                    state.awakenLabReturnIds = [];
                }
                renderAwakenLab();
                return;
            }
            if (state.awakenLabHeroId !== nextId) {
                state.awakenLabHeroId = nextId;
                state.awakenDraft = null;
                renderAwakenLab();
            }
        };
    });

    const btnQuickRsr = document.getElementById('btnLabQuickPickRsr');
    if (btnQuickRsr) {
        btnQuickRsr.onclick = () => {
            if (quickRsrCandidates.length === 0) return;
            state.awakenLabReturnIds = quickRsrCandidates.map(x => x.id);
            state.awakenLabHeroId = quickRsrCandidates[0].id;
            renderAwakenLab();
            showToast(`Đã chọn nhanh ${quickRsrCandidates.length} tướng R/SR Lv.1 để Điều Trả Nhanh!`);
        };
    }
    const btnQuickDups = document.getElementById('btnLabQuickPickDups');
    if (btnQuickDups) {
        btnQuickDups.onclick = () => {
            if (quickDupCandidates.length === 0) return;
            state.awakenLabReturnIds = quickDupCandidates.map(x => x.id);
            state.awakenLabHeroId = quickDupCandidates[0].id;
            renderAwakenLab();
            showToast(`Đã chọn nhanh ${quickDupCandidates.length} bản thể Lv.1 trùng để Tách / Điều Trả Nhanh!`);
        };
    }
    const btnClearBatch = document.getElementById('btnLabClearBatch');
    if (btnClearBatch) {
        btnClearBatch.onclick = () => {
            state.awakenLabReturnIds = [];
            renderAwakenLab();
        };
    }
    const btnBatchDismantle = document.getElementById('btnLabBatchDismantle');
    if (btnBatchDismantle && batchHeroes.length > 0) {
        btnBatchDismantle.onclick = () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Điều Trả Nhanh',
                sectionTitle: `Phân rã nhanh ${batchHeroes.length} anh hùng`,
                icon: '⚡',
                iconBg: 'linear-gradient(180deg,#fca5a5,#ef4444)',
                title: `Điều trả ${batchHeroes.length} anh hùng đã chọn`,
                desc: `Nhận +${fmtNum(batchTotals.soulGain)} 👻 Xu Linh Hồn${batchTotals.gold > 0 ? ` • +${fmtCompact(batchTotals.gold)}🪙 Vàng` : ''}${batchTotals.exp > 0 ? ` • +${fmtCompact(batchTotals.exp)}📘 EXP` : ''}${batchTotals.stones > 0 ? ` • +${fmtCompact(batchTotals.stones)}🔮 Đá` : ''}.`,
                note: 'Các tướng đã chọn sẽ bị phân rã khỏi Kho Anh Hùng (Trang bị & Thiên Phú tự động hoàn về túi đồ).',
                cancelLabel: 'Hủy',
                confirmLabel: `⚡ Điều trả (${batchHeroes.length})`,
                confirmTone: 'red'
            });
            if (!ok) return;
            try {
                const res = await GameApi.batchReturnHeroes(batchHeroes.map(x => x.id), 'DISMANTLE');
                state.awakenLabReturnIds = [];
                state.awakenLabHeroId = null;
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
    const btnBatchSplit = document.getElementById('btnLabBatchSplit');
    if (btnBatchSplit && batchTotals.splittableIds.length > 0) {
        btnBatchSplit.onclick = () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Tách Nhanh',
                sectionTitle: `Tách nhanh ${batchTotals.splittableIds.length} bản thể Lv.1 trùng`,
                icon: '🧩',
                iconBg: 'linear-gradient(180deg,#93c5fd,#2563eb)',
                title: `Tách ${batchTotals.splittableIds.length} bản thể thành +${fmtNum(batchTotals.splitShards)} Mảnh`,
                desc: 'Toàn bộ Mảnh sẽ được cộng thẳng vào bản thể chính tương ứng của từng tướng.',
                note: 'Chỉ tách các bản thể Lv.1 không mặc đồ/Thiên Phú, không ra trận và vẫn còn bản chính.',
                cancelLabel: 'Hủy',
                confirmLabel: `🧩 Tách (${batchTotals.splittableIds.length})`,
                confirmTone: 'yellow'
            });
            if (!ok) return;
            try {
                const res = await GameApi.batchReturnHeroes(batchTotals.splittableIds, 'SPLIT');
                state.awakenLabReturnIds = [];
                state.awakenLabHeroId = null;
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
    const btnBack = document.getElementById('btnAwLabBack');
    if (btnBack) btnBack.onclick = () => switchTab('lobby');

    const btnHelp = document.getElementById('btnAwLabHelp');
    if (btnHelp) btnHelp.onclick = () => {
        state.awakenLabHelpOpen = !state.awakenLabHelpOpen;
        renderAwakenLab();
    };

    const btnInspect = document.getElementById('btnAwLabInspectHero');
    if (btnInspect) btnInspect.onclick = () => {
        state.selectedCodexCode = null;
        state.selectedHeroId = h.id;
        state.heroModalTab = labTab === 'awaken' ? 'upgrade' : 'stats';
        renderHeroModal(h);
        document.getElementById('heroModal').style.display = 'flex';
    };
    const btnLabStatDetail = document.getElementById('btnAwLabStatDetail');
    if (btnLabStatDetail) btnLabStatDetail.onclick = () => {
        openHeroStatsDetailModal(h, h.stats, `Lv.${h.level} • Bậc ${h.tier}/6 • ${formatStarTierLabel(h.stars)}`);
    };

    // Awaken Tab material pickers & confirm
    const btnSelf = document.getElementById('btnLabMatSelf');
    if (btnSelf && aw) btnSelf.onclick = () => openAwakenSelfModal(h, aw, awDraft);
    const btnPartner = document.getElementById('btnLabMatPartner');
    if (btnPartner && aw) btnPartner.onclick = () => openAwakenPartnerPickerModal(h, aw, awDraft);
    const btnFaction = document.getElementById('btnLabMatFaction');
    if (btnFaction && aw) btnFaction.onclick = () => openAwakenFactionFodderModal(h, aw, awDraft);

    const btnLabAwaken = document.getElementById('btnLabAwakenConfirm');
    if (btnLabAwaken && aw) {
        btnLabAwaken.onclick = () => withActionLock(async () => {
            if (!selfReady) {
                showToast(`Thiếu bản thể ${aw.selfName}. Hãy quay thêm hoặc chạm ô ${aw.selfName}!`, true);
                openAwakenSelfModal(h, aw, awDraft);
                return;
            }
            if (aw.partnerTemplateCode && partnerSelectedCount < 1) {
                showToast(`Chưa chọn tướng chỉ định ${aw.partnerName}. Hãy chạm ô ${aw.partnerName}!`, true);
                openAwakenPartnerPickerModal(h, aw, awDraft);
                return;
            }
            if (factionSelectedCount < aw.factionFoddersNeeded) {
                showToast(`Cần chọn đủ ${aw.factionFoddersNeeded} phôi cùng hệ ${h.factionName} (${factionSelectedCount}/${aw.factionFoddersNeeded}).`, true);
                openAwakenFactionFodderModal(h, aw, awDraft);
                return;
            }
            if ((aw.stoneCost || 0) > 0 && (state.data?.profile?.breakthroughStones ?? 0) < aw.stoneCost) {
                showToast(`Cần ${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc để Thức Tỉnh lên ${formatStarTierLabel(aw.nextStars)}.`, true);
                return;
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Thức Tỉnh',
                sectionTitle: 'Tiến hóa Thức Tỉnh',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name}: ${formatStarTierLabel(h.stars)} ➜ ${formatStarTierLabel(aw.nextStars)}`,
                desc: `Cấp tối đa ${aw.currentMaxLevel} ➜ ${aw.nextMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel} ➜ Lv.${aw.nextSkillLevel}`,
                sub: (aw.stoneCost || 0) > 0 ? `Tiêu hao thêm: ${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc + ${fmtNum(aw.goldCost)} 🪙 Vàng` : '',
                note: 'Hoàn trả 100% Vàng, EXP, Đá Tiến Bậc & tự động tháo Trang bị / Thiên Phú của tướng phôi về túi đồ.',
                cancelLabel: 'Hủy',
                confirmLabel: 'Thức Tỉnh',
                confirmTone: 'green'
            });
            if (!ok) return;
            try {
                await GameApi.awakenHero(h.id, {
                    selfFodderHeroIds: awDraft.selfFodderHeroIds,
                    partnerFodderHeroId: awDraft.partnerMode === 'HERO' ? awDraft.partnerFodderHeroId : null,
                    usePartnerHeroAsFodder: awDraft.partnerMode === 'HERO',
                    factionFodderHeroIds: awDraft.factionFodderHeroIds,
                    factionShardHeroIds: awDraft.factionShardHeroIds
                });
                state.awakenDraft = null;
                showToast(`🌟 Thức Tỉnh thành công ${h.name} lên ${formatStarTierLabel(aw.nextStars)}!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    // Điều trả Tab: Reset / Split / Dismantle
    const btnLabReset = document.getElementById('btnLabResetHero');
    if (btnLabReset && canReset) {
        btnLabReset.onclick = () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Tái Sinh',
                sectionTitle: 'Điều trả tài nguyên anh hùng',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name} • Lv.${h.level} (Bậc ${h.tier})`,
                desc: `Hoàn trả ${fmtCompact(refund.gold)}🪙 Vàng • ${fmtCompact(refund.exp)}📘 EXP • ${fmtCompact(refund.stones)}🔮 Đá Tiến Bậc.`,
                note: 'Đưa tướng về Lv.1 (Bậc 1), giữ nguyên bản thể và số sao.',
                cancelLabel: 'Hủy',
                confirmLabel: '♻️ Tái Sinh',
                confirmTone: 'yellow'
            });
            if (!ok) return;
            try {
                await GameApi.resetHero(h.id);
                showToast(`♻️ Đã Tái Sinh ${h.name} và hoàn trả 100% tài nguyên!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    const btnLabSplit = document.getElementById('btnLabSplitHero');
    if (btnLabSplit && h.canSplitToShards) {
        btnLabSplit.onclick = () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Tách Tướng',
                sectionTitle: 'Tách bản thể thành Mảnh',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name} • Lv.1 (${formatStarTierLabel(h.stars)})`,
                desc: `Chuyển đổi bản thể này thành +${refund.splitShards} 🧩 Mảnh ${h.name}.`,
                note: 'Bản thể Lv.1 này sẽ biến mất và toàn bộ Mảnh cộng thẳng vào bản chính cùng tướng.',
                cancelLabel: 'Hủy',
                confirmLabel: '🧩 Tách Ngay',
                confirmTone: 'yellow'
            });
            if (!ok) return;
            try {
                const res = await GameApi.splitHeroToShards(h.id);
                state.awakenLabHeroId = null;
                showToast(res.message || `Đã tách thành +${res.shardsGained} Mảnh!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    const btnLabDismantle = document.getElementById('btnLabDismantleHero');
    if (btnLabDismantle && canDismantle) {
        btnLabDismantle.onclick = () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Phân Rã',
                sectionTitle: 'Cảnh báo xóa vĩnh viễn',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name} (${h.rarity} • Lv.${h.level})`,
                desc: `Nhận +${fmtNum(refund.soulGain)} 👻 Xu Linh Hồn và hoàn trả 100% tài nguyên đầu tư.`,
                note: 'Tướng này sẽ bị xóa vĩnh viễn khỏi Kho Anh Hùng (Trang bị & Thiên Phú tự động trả về túi).',
                cancelLabel: 'Hủy',
                confirmLabel: '🔥 Phân Rã',
                confirmTone: 'red'
            });
            if (!ok) return;
            try {
                const res = await GameApi.dismantleHero(h.id);
                state.awakenLabHeroId = null;
                showToast(`🔥 Phân rã thành công: +${fmtNum(res.soulCoinsGained)} 👻 Xu Linh Hồn!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
}

function renderSummon() {
    const p = state.data.profile;
    const pity = Math.max(0, Math.min(30, p.pityCounter || 0));
    const remain = Math.max(1, 30 - pity);
    const pct = Math.min(100, Math.round((pity / 30) * 100));

    const pityTextEl = document.getElementById('pityText');
    const pityBarEl = document.getElementById('pityBar');
    const pityRemainEl = document.getElementById('summonPityRemain');
    const pityRingTextEl = document.getElementById('summonPityRingText');
    const pityRingEl = document.getElementById('summonPityChestRing');
    const ticketCounterEl = document.getElementById('summonTicketCounter');
    const tabDotEl = document.getElementById('badgeSummonTabDot');

    if (pityTextEl) pityTextEl.textContent = `${pity} / 30`;
    if (pityBarEl) pityBarEl.style.width = `${pct}%`;
    if (pityRemainEl) pityRemainEl.textContent = String(remain);
    if (pityRingTextEl) pityRingTextEl.textContent = `${pity}/30`;
    if (pityRingEl) {
        pityRingEl.style.setProperty('--pity-pct', `${pct}%`);
        pityRingEl.style.cursor = 'pointer';
        pityRingEl.onclick = () => showToast(`🎁 Bảo hiểm Triệu Hồi: ${pity}/30 lượt — còn ${remain} lượt nữa chắc chắn ra tướng SSR 5★!`);
    }
    if (ticketCounterEl) {
        ticketCounterEl.textContent = fmtCompact(p.summonTickets);
        ticketCounterEl.title = `Vé Chiêu Mộ: ${fmtNum(p.summonTickets)}`;
    }
    if (tabDotEl) tabDotEl.style.display = p.summonTickets >= 10 ? 'block' : 'none';

    const s1El = document.getElementById('summon1Cost');
    if (s1El) {
        s1El.textContent = p.summonTickets >= 1 ? '1' : '250 💎';
        s1El.title = `Vé Chiêu Mộ: ${fmtNum(p.summonTickets)}`;
    }
    const s10El = document.getElementById('summon10Cost');
    if (s10El) {
        s10El.textContent = p.summonTickets >= 10 ? '10' : '2.200 💎';
        s10El.title = `Vé Chiêu Mộ: ${fmtNum(p.summonTickets)}`;
    }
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
                <small>${badge} • ${s.enemyCount} địch • LC ~${fmtNum(s.recommendedPower)} • <span class="stage-gem-chip">Quà đầu: ${s.firstClearGems} 💎</span></small>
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

function estimateSnapshotPower(units) {
    return (units || []).reduce((sum, u) => {
        const hp = Number(u.maxHp || 0);
        const atk = Number(u.atk || 0);
        const def = Number(u.def || 0);
        const spd = Number(u.spd || 100);
        return sum + Math.round(hp * 0.18 + atk * 2.2 + def * 1.4 + spd * 3.0);
    }, 0);
}

function getArtifactBadgeIcon(code) {
    if (code === 'ART_SUN_BLADE') return '🗡️';
    if (code === 'ART_AEGIS_CORE') return '🛡️';
    if (code === 'ART_CHRONO_ORB') return '🔮';
    return '🔱';
}

function renderArenaHudFromReport(report, context) {
    const units = report.initialUnits || [];
    const pUnits = units.filter(u => u.playerSide);
    const eUnits = units.filter(u => !u.playerSide);

    const playerName = state.data?.profile?.username || 'Học Viên';
    const playerPower = (context?.mode === 'faction' || !state.data?.totalTeamPower)
        ? estimateSnapshotPower(pUnits)
        : state.data.totalTeamPower;
    const enemyPower = estimateSnapshotPower(eUnits);

    const pNameEl = document.getElementById('arenaPlayerName');
    const pPwrEl = document.getElementById('arenaPlayerPower');
    const ePwrEl = document.getElementById('arenaEnemyPower');
    const pAuraBadge = document.getElementById('arenaPlayerAuraBadge');
    const eAuraBadge = document.getElementById('arenaEnemyAuraBadge');
    const pAuraCount = document.getElementById('arenaPlayerAuraCount');
    const eAuraCount = document.getElementById('arenaEnemyAuraCount');

    if (pNameEl) pNameEl.textContent = playerName;
    if (pPwrEl) pPwrEl.textContent = fmtNum(playerPower);
    if (ePwrEl) ePwrEl.textContent = fmtNum(enemyPower);
    if (pAuraCount) pAuraCount.textContent = String(pUnits.length);
    if (eAuraCount) eAuraCount.textContent = String(eUnits.length);
    if (pAuraBadge && report.playerAura) {
        pAuraBadge.title = `${report.playerAura.name}: ${report.playerAura.description || ''}`;
        pAuraBadge.classList.toggle('aura-active', (report.playerAura.atkBonusPct || 0) > 0 || (report.playerAura.hpBonusPct || 0) > 0);
    }
    if (eAuraBadge && report.enemyAura) {
        eAuraBadge.title = `${report.enemyAura.name}: ${report.enemyAura.description || ''}`;
        eAuraBadge.classList.toggle('aura-active', (report.enemyAura.atkBonusPct || 0) > 0 || (report.enemyAura.hpBonusPct || 0) > 0);
    }

    const renderCorner = (elId, unit) => {
        const el = document.getElementById(elId);
        if (!el) return;
        if (!unit) {
            el.innerHTML = '';
            return;
        }
        const imgUrl = assetLoader.getHeroAvatar(unit.assetKey)?.src || '';
        el.innerHTML = imgUrl
            ? `<img src="${escapeHtml(imgUrl)}" alt="${escapeHtml(unit.name)}" class="hv-btl-corner-img">`
            : `<span class="hv-btl-corner-fallback">${escapeHtml((unit.name || '?')[0])}</span>`;
    };

    const pLead = pUnits.slice().sort((a, b) => (b.atk || 0) - (a.atk || 0))[0] || pUnits[0];
    const eLead = eUnits.find(u => u.boss) || eUnits.slice().sort((a, b) => (b.atk || 0) - (a.atk || 0))[0] || eUnits[0];
    renderCorner('arenaPlayerCornerPortrait', pLead);
    renderCorner('arenaEnemyCornerPortrait', eLead);

    renderArenaDuelDiskFooter(1, null);
}

function renderArenaDuelDiskFooter(activeRound = 1, castingCode = null) {
    const pStrip = document.getElementById('arenaPlayerMiniStrip');
    const eStrip = document.getElementById('arenaEnemyMiniStrip');
    const ddSlots = state.data?.duelDisk?.slots || [];
    const deployed = ddSlots.filter(s => s && s.equipped && s.monster);
    const activeCode = deployed.length > 0
        ? deployed[(Math.max(1, activeRound) - 1) % deployed.length].monster.code
        : null;

    if (pStrip) {
        pStrip.innerHTML = [0, 1, 2, 3].map(idx => {
            const sl = ddSlots.find(s => s.slotIndex === idx);
            const m = sl && sl.equipped ? sl.monster : null;
            if (!m) {
                return `<div class="hv-btl-mini-tile is-duel-slot is-duel-empty" data-duel-slot="${idx}" title="Ô Duel Disk #${idx + 1} trống"><span>🎴</span></div>`;
            }
            const isActive = activeCode && m.code === activeCode;
            const isCasting = castingCode && m.code === castingCode;
            return `
                <button type="button" class="hv-btl-mini-tile is-duel-slot${isActive ? ' is-duel-active' : ''}${isCasting ? ' is-duel-casting' : ''}"
                    data-duel-code="${escapeHtml(m.code)}" data-duel-slot="${idx}" style="border-color:${m.colorHex};"
                    title="Duel Disk #${idx + 1}: ${escapeHtml(m.name)} • ${escapeHtml(m.skillName)} (Lv.${m.skillLevel})">
                    ${renderDuelMonsterIcon(m.code, 30)}
                    <span class="hv-btl-mini-lv">${m.skillLevel || m.stars || 1}</span>
                </button>
            `;
        }).join('');
        pStrip.querySelectorAll('[data-duel-code]').forEach(btn => {
            btn.onclick = () => {
                const m = (state.data?.duelDisk?.monsters || []).find(x => x.code === btn.dataset.duelCode);
                if (m) openDuelMonsterDetailModal(m);
            };
        });
    }

    if (eStrip) {
        eStrip.innerHTML = [0, 1, 2, 3].map(idx =>
            `<div class="hv-btl-mini-tile is-duel-slot is-duel-empty enemy" title="Duel Disk Địch #${idx + 1}"><span>🎴</span></div>`
        ).join('');
    }
}

function syncArenaDuelDiskFooter(activeRound, castingCode = null) {
    const pStrip = document.getElementById('arenaPlayerMiniStrip');
    if (!pStrip) return;
    const ddSlots = state.data?.duelDisk?.slots || [];
    const deployed = ddSlots.filter(s => s && s.equipped && s.monster);
    const activeCode = deployed.length > 0
        ? deployed[(Math.max(1, activeRound) - 1) % deployed.length].monster.code
        : null;
    pStrip.querySelectorAll('.hv-btl-mini-tile.is-duel-slot').forEach(tile => {
        const code = tile.dataset.duelCode || '';
        const isActive = Boolean(activeCode && code === activeCode);
        const isCasting = Boolean(castingCode && code === castingCode);
        tile.classList.toggle('is-duel-active', isActive);
        tile.classList.remove('is-duel-casting');
        if (isCasting) {
            void tile.offsetWidth;
            tile.classList.add('is-duel-casting');
        }
    });
}

function syncArenaMiniUnit(_u) {
    // Bottom footer tiles now display the 4 Duel Disk Monster Cards (matching Học Viện Bá Vương)
}

function syncBattleSpeedButton() {
    const btn = document.getElementById('btnSpeedToggle');
    if (!btn) return;
    btn.textContent = state.speedMultiplier > 1 ? `Tốc x${state.speedMultiplier}` : 'Tốc x1';
    btn.classList.toggle('is-boosted', state.speedMultiplier > 1);
}

function launchArenaReport(report, context) {
    state.battleRunSeq = (state.battleRunSeq || 0) + 1;
    const runSeq = state.battleRunSeq;
    document.getElementById('pvpModal').style.display = 'none';
    document.getElementById('guildModal').style.display = 'none';
    document.getElementById('battleResultModal').style.display = 'none';
    switchTab('battle');
    state.lastReport = report;
    state.battleContext = context;

    document.getElementById('campaignListView').style.display = 'none';
    document.getElementById('arenaView').style.display = 'flex';
    setBattleExpanded(true);
    document.getElementById('arenaPostButtons').style.display = 'none';
    const skipBtn = document.getElementById('btnSkipBattle');
    if (skipBtn) {
        skipBtn.textContent = 'Bỏ qua';
        skipBtn.title = 'Bỏ qua diễn hoạt';
    }
    document.getElementById('battleLogBox').style.display = 'none';
    document.getElementById('battleLogBox').innerHTML = '';
    const stageTitleEl = document.getElementById('arenaStageTitle');
    if (stageTitleEl) {
        const rawTitle = report.stageTitle || '';
        const shortTitle = rawTitle.includes(' - ') ? rawTitle.split(' - ').slice(-1)[0] : rawTitle;
        stageTitleEl.textContent = shortTitle;
        stageTitleEl.title = rawTitle;
    }
    document.getElementById('arenaRoundBadge').textContent = `1/15`;
    document.getElementById('arenaPlayerAura').textContent = `Phe ta: ${report.playerAura.name}`;
    document.getElementById('arenaEnemyAura').textContent = `Phe địch: ${report.enemyAura.name}`;
    renderArenaHudFromReport(report, context);
    syncBattleSpeedButton();

    if (!battleRenderer) {
        const canvas = document.getElementById('battleCanvas');
        battleRenderer = new BattleCanvasRenderer(canvas, assetLoader, {
            logicalWidth: 480,
            logicalHeight: 700,
            onRoundChange: (r) => {
                document.getElementById('arenaRoundBadge').textContent = `${r}/15`;
                syncArenaDuelDiskFooter(r, null);
            },
            onDuelDiskTrigger: (actorUnitId, r) => {
                const code = String(actorUnitId || '').replace(/^DUEL:/, '');
                syncArenaDuelDiskFooter(r || 1, code);
            },
            onUnitStateChange: (u) => syncArenaMiniUnit(u),
            onEventLog: (ev) => {
                const box = document.getElementById('battleLogBox');
                const line = document.createElement('div');
                let logKind = '';
                if (ev.type === 'ROUND_START') logKind = ' log-round';
                else if (ev.type === 'DEATH' || ev.type === 'UNIT_DEATH') logKind = ' log-ko';
                else if (ev.type === 'HEAL' || ev.type === 'SHIELD') logKind = ' log-heal';
                else if (ev.type === 'BUFF' || ev.type === 'ARTIFACT' || ev.type === 'ARTIFACT_SKILL' || ev.type === 'DUEL_DISK_SKILL') logKind = ' log-buff';
                else if (ev.crit || ev.type === 'ULTIMATE') logKind = ' log-crit';
                line.className = `log-line${logKind}`;
                line.textContent = `[H${ev.round}] ${ev.message}`;
                box.appendChild(line);
                box.scrollTop = box.scrollHeight;
            },
            onComplete: (rep) => onBattleComplete(rep)
        });
    }
    const equippedArt = (state.data?.artifacts || []).find(a => a.equipped);
    const artifactOpt = equippedArt ? {
        code: equippedArt.code,
        name: equippedArt.name,
        colorHex: equippedArt.colorHex,
        icon: getArtifactBadgeIcon(equippedArt.code)
    } : null;

    battleRenderer.setSpeed(state.speedMultiplier);
    battleRenderer.playReport(report, { artifact: artifactOpt, duelDisk: state.data?.duelDisk || null });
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
    const completedSeq = state.battleRunSeq || 0;
    const ctx = state.battleContext || { mode: 'campaign', stageNumber: report.stageNumber };

    document.getElementById('arenaPostButtons').style.display = 'flex';
    const skipBtn = document.getElementById('btnSkipBattle');
    if (skipBtn) {
        skipBtn.textContent = 'Kết quả';
        skipBtn.title = 'Xem bảng kết quả trận đấu';
    }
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
    if (isCampaign && report.victory && report.stageNumber < (state.data?.stages?.length || 0)) {
        hasNext = true;
    } else if (isTower && report.victory && state.pveData
            && (state.pveData.maxTowerFloor <= 0 || (report.stageNumber || state.pveData.highestTowerFloor) < state.pveData.maxTowerFloor)) {
        hasNext = true;
        nextLabel = '▶ Tầng Tiếp Theo';
    } else if (isFaction && report.victory && state.pveData) {
        const ft = (state.pveData.factionTowers || []).find(t => t.faction === ctx.faction);
        if (ft && (report.stageNumber || ft.highestFloor) < ft.maxFloor) {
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
            <div class="hv-res-extra-box boss">
                <div>Sát thương trận này: <strong style="color:#b45309;font-size:15px;">${fmtNum(ctx.damageDealt)}</strong></div>
                <div class="hv-comic-muted">Tổng sát thương hôm nay: <strong>${fmtNum(ctx.dailyTotalDamage)}</strong></div>
            </div>
        `;
    } else if (isGuildBoss) {
        extraBox = `
            <div class="hv-res-extra-box boss">
                <div>Boss Bang Cấp ${ctx.bossStage} • Sát thương: <strong style="color:#b45309;font-size:15px;">${fmtNum(ctx.damageDealt)}</strong></div>
                <div class="hv-comic-muted">${ctx.bossDefeated ? '💥 Đã hạ gục Boss! Mở khóa Boss cấp tiếp theo!' : `HP Boss còn lại: <strong>${fmtNum(ctx.bossHpRemaining)} / ${fmtNum(ctx.bossMaxHp)}</strong>`}</div>
            </div>
        `;
    } else if (isArena) {
        const deltaText = `${ctx.ratingDelta >= 0 ? '+' : ''}${ctx.ratingDelta}`;
        extraBox = `
            <div class="hv-res-extra-box arena">
                <div>Đối thủ: <strong>${escapeHtml(ctx.opponentName)}</strong></div>
                <div>Điểm Rank: <strong>${fmtNum(ctx.oldRating)}</strong> → <strong style="color:${ctx.ratingDelta >= 0 ? '#15803d' : '#dc2626'};">${fmtNum(ctx.newRating)} (${deltaText})</strong></div>
            </div>
        `;
    }

    const titleText = anyBoss
        ? 'HOÀN THÀNH KHIÊU CHIẾN BOSS!'
        : (report.victory ? 'CHIẾN THẮNG!' : 'THẤT BẠI!');

    body.innerHTML = `
        <div style="text-align:center;">
            <div style="font-size:34px;line-height:1.1;">${anyBoss ? '🐉' : (report.victory ? '🏆' : '💀')}</div>
            <h2 style="color:${anyBoss ? '#b45309' : (report.victory ? '#b45309' : '#dc2626')};font-size:20px;font-weight:900;margin:4px 0 3px;">
                ${titleText}
            </h2>
            <p class="hv-comic-muted" style="font-size:12px;font-weight:700;margin-bottom:10px;">
                ${escapeHtml(report.stageTitle)} • Kết thúc ở Hiệp ${report.totalRounds}
            </p>
            ${extraBox}
            ${(report.victory || anyBoss || isArena) ? `
                <div class="hv-talent-detail-box" style="border-left-color:#f59e0b;margin-bottom:12px;text-align:center;">
                    <div class="hv-comic-next" style="font-size:11.5px;margin-bottom:6px;">
                        ${rw.firstClear ? '✨ Phần thưởng Chiến Thắng!' : '🎁 Phần thưởng'}
                    </div>
                    <div class="hv-comic-title" style="display:flex;justify-content:center;gap:12px;flex-wrap:wrap;font-size:13px;">
                        ${rw.gold > 0 ? `<span>🪙 +${fmtNum(rw.gold)}</span>` : ''}
                        ${rw.heroExp > 0 ? `<span>📘 +${fmtNum(rw.heroExp)}</span>` : ''}
                        ${rw.breakthroughStones > 0 ? `<span>🔮 +${fmtNum(rw.breakthroughStones)}</span>` : ''}
                        ${rw.gems > 0 ? `<span>💎 +${fmtNum(rw.gems)}</span>` : ''}
                        ${rw.summonTickets > 0 ? `<span>🎫 +${rw.summonTickets}</span>` : ''}
                    </div>
                    ${rw.bonusNote ? `<div style="margin-top:6px;font-size:12px;color:#15803d;font-weight:800;">${escapeHtml(rw.bonusNote)}</div>` : ''}
                    ${drop ? `<div style="margin-top:6px;font-size:12px;color:#b45309;font-weight:800;">🎁 Rơi trang bị: ${drop.slotIcon} ${escapeHtml(drop.slotName)} [${escapeHtml(drop.gradeName)}] (${escapeHtml(drop.setName)})</div>` : ''}
                </div>
            ` : `<div class="hv-confirm-note" style="margin-bottom:12px;">Mẹo: Hãy mặc trang bị, cường hóa, nâng cấp tướng hoặc đổi Thần Khí!</div>`}
            <div style="display:flex;gap:8px;justify-content:center;flex-wrap:wrap;">
                <button class="btn btn-secondary btn-sm" id="btnResultClose">Đóng</button>
                ${(isArena || isGuildBoss) ? `<button class="btn btn-primary btn-sm" id="btnResultReturnMode">${isArena ? '🏆 Về Đấu Trường' : '🏰 Về Bang Hội'}</button>` : ''}
                ${hasNext ? `<button class="btn btn-gold btn-sm" id="btnResultNext">${nextLabel}</button>` : ''}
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

    // Refresh backend progression & rewards immediately in background without delaying Skip/Victory popup
    try {
        await refreshState();
        if (completedSeq !== state.battleRunSeq) return;
        if (ctx.mode === 'tower' || ctx.mode === 'faction' || ctx.mode === 'dungeon' || ctx.mode === 'boss') {
            await refreshPveOverview();
        } else if (ctx.mode === 'arena' && state.pvpData) {
            state.pvpData = await GameApi.getArenaOverview();
        } else if (ctx.mode === 'guild_boss' && state.guildData) {
            state.guildData = await GameApi.getGuildOverview();
        }
        refreshNotificationBadges().catch(() => {});
    } catch (_) {}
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

function closeItemSelectModal() {
    const modal = document.getElementById('itemSelectModal');
    if (modal) {
        modal.style.display = 'none';
        modal.classList.remove('hv-awaken-pick-mode');
    }
    const body = document.getElementById('itemSelectBody');
    if (body) body.innerHTML = '';
}

function openChestHeroPickerPopup(item) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Tướng Nhận Mảnh`;

    if (heroes.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Bạn chưa sở hữu anh hùng nào.</div>';
        modal.style.display = 'flex';
        return;
    }

    let selectedHeroId = heroes[0].id;
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn anh hùng nhận mảnh từ ${escapeHtml(item.name)} (còn x${item.quantity})</div>
            <div class="picker-hero-grid">
                ${heroes.map(h => {
                    const isSel = h.id === selectedHeroId;
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-hid="${h.id}">
                            ${heroAvatarHtml(h, 42)}
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;font-weight:800;color:#b45309;">${h.shards}/${h.starUpShardCost} mảnh</div>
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
    }, ['.picker-hero-grid']);
    render();
    modal.style.display = 'flex';
}

const RED_EQUIP_SET_CHOICES = [
    { code: 'VALOR',    name: 'Bộ Chiến Thần',  accent: '#ef4444', bonus2: '2 món: +10% Công',              bonus4: '4 món: +12% Bạo kích' },
    { code: 'GUARDIAN', name: 'Bộ Thiết Vệ',    accent: '#38bdf8', bonus2: '2 món: +12% HP',                bonus4: '4 món: +18% Thủ' },
    { code: 'TEMPEST',  name: 'Bộ Cuồng Phong', accent: '#22d3ee', bonus2: '2 món: +10 Tốc',                bonus4: '4 món: +10% Công, +10 Tốc' },
    { code: 'ARCANE',   name: 'Bộ Huyền Bí',    accent: '#a855f7', bonus2: '2 món: +8% Công, +8% HP',       bonus4: '4 món: +14% Công, +8% Bạo' }
];

const RED_SIGIL_TYPE_CHOICES = [
    { code: 'ATTACK',  name: 'Ấn Công Kích',  stats: '+11% Công • +271 Công',          accent: '#ef4444' },
    { code: 'LIFE',    name: 'Ấn Sinh Mệnh',  stats: '+11% HP • +1.283 HP',            accent: '#22c55e' },
    { code: 'SPEED',   name: 'Ấn Tốc Độ',     stats: '+29 Tốc Độ • +7% HP',            accent: '#38bdf8' },
    { code: 'CRIT',    name: 'Ấn Bạo Kích',   stats: '+9% Bạo kích • +17% ST Bạo',     accent: '#f59e0b' },
    { code: 'GUARD',   name: 'Ấn Thủ Hộ',     stats: '+14% Thủ • +7% Miễn Thương',     accent: '#60a5fa' },
    { code: 'CONTROL', name: 'Ấn Khống Chế',  stats: '+11% CX H.Ứng • +11% Kháng H.Ứng', accent: '#a855f7' }
];

const RED_RELIC_SET_CHOICES = [
    { code: 'CRIMSON_FLAME',   name: 'Liệt Diễm Bá Vương',   accent: '#ef4444', bonus2: '2 món: +10% Công, +6% Bạo Kích',             bonus4: '4 món: +18% ST Bạo, +10% Tăng ST' },
    { code: 'VOID_AEGIS',      name: 'Bất Diệt Thánh Thuẫn', accent: '#38bdf8', bonus2: '2 món: +12% HP, +10% Thủ',                   bonus4: '4 món: +12% Miễn Thương, +12% Kháng Bạo' },
    { code: 'STORM_TEMPEST',   name: 'Cuồng Phong Cực Tốc',  accent: '#22d3ee', bonus2: '2 món: +18 Tốc Độ, +8% Công',                bonus4: '4 món: +12% Xuyên Giáp, +10% CX Hiệu Ứng' },
    { code: 'CELESTIAL_GRACE', name: 'Thiên Giới Thánh Quang', accent: '#facc15', bonus2: '2 món: +10% HP, +10% Trị Liệu',            bonus4: '4 món: +12% Kháng H.Ứng, +8% Né, +8% Miễn ST' }
];

function openRedEquipSetPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Bộ Trang Bị Đỏ`;

    let selectedSet = RED_EQUIP_SET_CHOICES[0].code;
    const slots = ['WEAPON', 'ARMOR', 'BOOTS', 'ACCESSORY'];
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 bộ để nhận nguyên 4 món Trang Bị Phẩm Đỏ (còn x${item.quantity})</div>
            <div class="hv-chest-pick-list">
                ${RED_EQUIP_SET_CHOICES.map(s => {
                    const isSel = s.code === selectedSet;
                    return `
                        <button type="button" class="hv-chest-set-card${isSel ? ' selected' : ''}" data-set="${s.code}" style="--set-accent:${s.accent};">
                            <div class="hv-chest-set-head">
                                <strong>${escapeHtml(s.name)}</strong>
                                <span class="hv-chest-red-tag">Phẩm Đỏ • 4 món</span>
                            </div>
                            <div class="hv-chest-set-icons">
                                ${slots.map(sl => `<span class="hv-chest-mini-ico">${renderEquipIcon(sl, s.code, 'RED', 34)}</span>`).join('')}
                            </div>
                            <div class="hv-chest-set-bonuses">
                                <div>${escapeHtml(s.bonus2)}</div>
                                <div>${escapeHtml(s.bonus4)}</div>
                            </div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🎁 Nhận Trọn Bộ</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-set-card').forEach(btn => {
            btn.onclick = () => { selectedSet = btn.dataset.set; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedSet);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-pick-list']);
    render();
    modal.style.display = 'flex';
}

function openRedSigilPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Ấn Ký Phẩm Đỏ`;

    let selectedType = RED_SIGIL_TYPE_CHOICES[0].code;
    const render = () => withPreservedScroll(body, () => {
        const cur = RED_SIGIL_TYPE_CHOICES.find(x => x.code === selectedType) || RED_SIGIL_TYPE_CHOICES[0];
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 Ấn Ký Phẩm Đỏ (kèm 2 kỹ năng ngẫu nhiên bậc II–III, còn x${item.quantity})</div>
            <div class="hv-chest-sigil-grid">
                ${RED_SIGIL_TYPE_CHOICES.map(s => {
                    const isSel = s.code === selectedType;
                    return `
                        <button type="button" class="hv-chest-sigil-tile${isSel ? ' selected' : ''}" data-stype="${s.code}" style="--set-accent:${s.accent};">
                            <span class="hv-chest-sigil-ico">${renderSigilIcon(s.code, 'RED', 44)}</span>
                            <div class="hv-chest-sigil-name">${escapeHtml(s.name)}</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="hv-chest-sigil-preview">
                <strong>${escapeHtml(cur.name)} • Phẩm Đỏ</strong>
                <div>${escapeHtml(cur.stats)}</div>
                <div style="font-size:10.5px;color:#b45309;font-weight:800;">✨ Nhận ngẫu nhiên 2 kỹ năng nội tại (Bậc II – III)</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">🔮 Xác Nhận Nhận Ấn</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-sigil-tile').forEach(btn => {
            btn.onclick = () => { selectedType = btn.dataset.stype; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedType);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-sigil-grid']);
    render();
    modal.style.display = 'flex';
}

function openRedRelicSetPickerPopup(item) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn Bộ Bảo Khí Đỏ`;

    let selectedSet = RED_RELIC_SET_CHOICES[0].code;
    const slots = ['CROWN', 'CHALICE', 'TOME', 'PENDANT'];
    const render = () => withPreservedScroll(body, () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn 1 bộ để nhận nguyên 4 món Bảo Khí Phẩm Đỏ - Truyền Thuyết (còn x${item.quantity})</div>
            <div class="hv-chest-pick-list">
                ${RED_RELIC_SET_CHOICES.map(s => {
                    const isSel = s.code === selectedSet;
                    return `
                        <button type="button" class="hv-chest-set-card${isSel ? ' selected' : ''}" data-rset="${s.code}" style="--set-accent:${s.accent};">
                            <div class="hv-chest-set-head">
                                <strong>${escapeHtml(s.name)}</strong>
                                <span class="hv-chest-red-tag">Truyền Thuyết • 4 món</span>
                            </div>
                            <div class="hv-chest-set-icons">
                                ${slots.map(sl => `<span class="hv-chest-mini-ico">${renderRelicIcon(sl, s.code, 'LEGENDARY', 34)}</span>`).join('')}
                            </div>
                            <div class="hv-chest-set-bonuses">
                                <div>${escapeHtml(s.bonus2)}</div>
                                <div>${escapeHtml(s.bonus4)}</div>
                            </div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">👑 Nhận Trọn Bộ</button>
            </div>
        `;
        body.querySelectorAll('.hv-chest-set-card').forEach(btn => {
            btn.onclick = () => { selectedSet = btn.dataset.rset; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedSet);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.hv-chest-pick-list']);
    render();
    modal.style.display = 'flex';
}

function openHero5StarShardPickerPopup(item) {
    const allChoices = state.inventoryData?.fiveStarHeroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn 50 Mảnh Tướng 5★`;

    if (allChoices.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Không tìm thấy danh sách tướng 5★.</div>';
        modal.style.display = 'flex';
        return;
    }

    let factionFilter = 'ALL';
    let selectedCode = allChoices[0].templateCode;
    const factions = [
        { code: 'ALL', label: 'Tất cả' },
        { code: 'SCIENCE', label: 'Khoa Học' },
        { code: 'MAGIC', label: 'Phép Thuật' },
        { code: 'COMBAT', label: 'Chiến Đấu' },
        { code: 'DEMON', label: 'Ác Ma' },
        { code: 'DIVINE', label: 'Thần Minh' }
    ];

    const render = () => withPreservedScroll(body, () => {
        const filtered = factionFilter === 'ALL'
            ? allChoices
            : allChoices.filter(h => h.factionCode === factionFilter);
        if (!filtered.some(h => h.templateCode === selectedCode) && filtered.length > 0) {
            selectedCode = filtered[0].templateCode;
        }
        const curHero = allChoices.find(h => h.templateCode === selectedCode) || filtered[0];

        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:5px;">Chọn 1 tướng 5★ (SSR) để nhận ngay +50 Mảnh (còn x${item.quantity})</div>
            <div class="hv-chest-hero-filters">
                ${factions.map(f => `<button type="button" class="hv-tcat-btn${factionFilter === f.code ? ' active' : ''}" data-hf="${f.code}">${f.label}</button>`).join('')}
            </div>
            <div class="picker-hero-grid" style="max-height:260px;overflow-y:auto;">
                ${filtered.map(h => {
                    const isSel = h.templateCode === selectedCode;
                    const ava = assetLoader.getHeroAvatar(h.assetKey);
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-tcode="${h.templateCode}">
                            <div class="hv-chest-h5-ava" style="border-color:${h.factionColor || '#f59e0b'};">
                                ${ava ? `<img src="${ava.src}" alt="${escapeHtml(h.name)}">` : `<span>⭐</span>`}
                                <span class="hv-chest-h5-badge" style="background:${h.owned ? '#16a34a' : '#dc2626'};">${h.owned ? 'Đã có' : 'Mới'}</span>
                            </div>
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:9.5px;font-weight:800;color:${h.factionColor || '#b45309'};">${escapeHtml(h.factionName)} • ${h.currentShards} mảnh</div>
                        </button>
                    `;
                }).join('')}
            </div>
            ${curHero ? `
                <div class="hv-chest-sigil-preview" style="margin-top:6px;">
                    <strong>${escapeHtml(curHero.name)} • ${escapeHtml(curHero.factionName)} (${escapeHtml(curHero.roleName)})</strong>
                    <div style="font-size:10.5px;color:#b45309;font-weight:800;">⭐ Nhận ngay +50 Mảnh ${escapeHtml(curHero.name)} ${curHero.owned ? '(cộng thẳng vào tướng để Thức Tỉnh)' : '(vào Túi Mảnh — đủ 50 mảnh ghép ngay tướng 5★)'}</div>
                </div>
            ` : ''}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelItemPicker">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnConfirmChestOpen">⭐ Nhận 50 Mảnh</button>
            </div>
        `;
        body.querySelectorAll('[data-hf]').forEach(b => {
            b.onclick = () => { factionFilter = b.dataset.hf; render(); };
        });
        body.querySelectorAll('.picker-hero-tile[data-tcode]').forEach(tile => {
            tile.onclick = () => { selectedCode = tile.dataset.tcode; render(); };
        });
        body.querySelector('#btnCancelItemPicker').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmChestOpen').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.openInventoryItem(item.code, null, selectedCode);
                closeItemSelectModal();
                showToast(res.message);
                state.inventoryData = await GameApi.getInventory();
                await refreshState();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    }, ['.picker-hero-grid']);
    render();
    modal.style.display = 'flex';
}

function openChestSelectorForItem(item) {
    const kind = item?.selectionKind || (item?.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
    if (kind === 'EQUIP_SET') { openRedEquipSetPickerPopup(item); return true; }
    if (kind === 'SIGIL_TYPE') { openRedSigilPickerPopup(item); return true; }
    if (kind === 'RELIC_SET') { openRedRelicSetPickerPopup(item); return true; }
    if (kind === 'HERO_5STAR_TEMPLATE') { openHero5StarShardPickerPopup(item); return true; }
    if (kind === 'OWNED_HERO') { openChestHeroPickerPopup(item); return true; }
    return false;
}

const TALENT_ROMAN = ['I', 'II', 'III', 'IV'];

function talentRoman(grade) {
    return TALENT_ROMAN[Math.max(0, Math.min(3, (grade || 1) - 1))];
}

function talentGradeColor(grade) {
    if (grade >= 4) return '#facc15';
    if (grade === 3) return '#c084fc';
    if (grade === 2) return '#38bdf8';
    return '#4ade80';
}

function talentCategoryBg(category, grade = 1) {
    if (grade >= 4) {
        return 'radial-gradient(circle at 50% 42%, #fff1f2 0%, #ef4444 52%, #7f1d1d 100%)';
    }
    if (category === 'OFFENSE') {
        return 'radial-gradient(circle at 50% 42%, #fff7cc 0%, #f59e0b 52%, #9a3412 100%)';
    }
    if (category === 'DEFENSE') {
        return 'radial-gradient(circle at 50% 42%, #e0f2fe 0%, #38bdf8 52%, #1e3a8a 100%)';
    }
    return 'radial-gradient(circle at 50% 42%, #f3e8ff 0%, #a855f7 52%, #3b0764 100%)';
}

let activeComicConfirmResolver = null;

function closeComicConfirmModal(result = false) {
    const el = document.getElementById('hvConfirmModal');
    if (el) {
        el.style.display = 'none';
        el.innerHTML = '';
    }
    const resolver = activeComicConfirmResolver;
    activeComicConfirmResolver = null;
    if (resolver) resolver(Boolean(result));
}

function openComicConfirmModal(cfg = {}) {
    if (activeComicConfirmResolver) {
        closeComicConfirmModal(false);
    }
    const backdrop = document.getElementById('hvConfirmModal');
    if (!backdrop) return Promise.resolve(false);

    return new Promise((resolve) => {
        activeComicConfirmResolver = resolve;

        const iconBlock = cfg.avatarHtml
            ? `<div style="flex-shrink:0;display:flex;align-items:center;justify-content:center;">${cfg.avatarHtml}</div>`
            : `<div class="hv-upg-tier-icon" style="background:${cfg.iconBg || 'linear-gradient(180deg,#fef08a,#f59e0b)'};border-color:#1e1b2e;"><span>${cfg.icon || '⚠️'}</span></div>`;

        backdrop.innerHTML = `
            <div class="hv-upg-shell" id="hvConfirmShell">
                <div class="hv-upg-yellow-strip"></div>
                <div class="hv-upg-ribbon">
                    <span class="hv-upg-ribbon-text">${escapeHtml(cfg.ribbonPrefix || 'Xác nhận')} <span class="hv-upg-ribbon-accent">${escapeHtml(cfg.ribbonAccent || 'thao tác')}</span></span>
                </div>
                <div class="hv-upg-card">
                    <div class="hv-upg-inner">
                        <div class="hv-upg-sec-head">${escapeHtml(cfg.sectionTitle || 'Thông báo xác nhận')}</div>
                        <div class="hv-upg-tier-box next">
                            ${iconBlock}
                            <div class="hv-upg-tier-info">
                                <div class="hv-upg-tier-title">${escapeHtml(cfg.title || 'Xác nhận thực hiện?')}</div>
                                ${cfg.desc ? `<div class="hv-upg-tier-desc">${escapeHtml(cfg.desc)}</div>` : ''}
                                ${cfg.sub ? `<div class="hv-upg-tier-sub">${escapeHtml(cfg.sub)}</div>` : ''}
                            </div>
                        </div>
                        ${cfg.note ? `<div class="hv-confirm-note">${escapeHtml(cfg.note)}</div>` : ''}
                    </div>
                    <div class="hv-upg-actions">
                        <button type="button" class="hv-upg-btn ${cfg.cancelTone || 'blue'}" id="hvConfirmCancelBtn">${escapeHtml(cfg.cancelLabel || 'Hủy')}</button>
                        <button type="button" class="hv-upg-btn ${cfg.confirmTone || 'yellow'}" id="hvConfirmOkBtn">${escapeHtml(cfg.confirmLabel || 'Xác nhận')}</button>
                    </div>
                </div>
            </div>
            <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>
        `;

        backdrop.onclick = (e) => {
            if (e.target === backdrop) {
                closeComicConfirmModal(false);
            }
        };
        const btnCancel = document.getElementById('hvConfirmCancelBtn');
        const btnOk = document.getElementById('hvConfirmOkBtn');
        if (btnCancel) btnCancel.onclick = () => closeComicConfirmModal(false);
        if (btnOk) btnOk.onclick = () => closeComicConfirmModal(true);

        backdrop.style.display = 'flex';
    });
}

function closeComicUpgradeModal() {
    const el = document.getElementById('hvUpgradeModal');
    if (el) {
        el.style.display = 'none';
        el.innerHTML = '';
    }
}

function refreshAwakenViews(hero) {
    if (state.selectedHeroId && document.getElementById('heroModal')?.style.display === 'flex') {
        renderHeroModal(hero);
    }
    if (state.activeTab === 'awaken-lab') {
        renderAwakenLab();
    }
}

function renderAwakenConsumeTileHtml(item) {
    const facIcons = { SCIENCE: '⚙️', MAGIC: '✨', COMBAT: '🔥', DEMON: '😈', DIVINE: '☀️' };
    const img = item.assetKey ? assetLoader.getHeroAvatar(item.assetKey) : null;
    const facColor = item.factionColor || '#38bdf8';
    const facIco = facIcons[item.faction] || item.roleIcon || '✦';
    const classes = [
        'hv-awp-tile',
        `rarity-${item.rarity || 'SSR'}`,
        item.isShard ? 'is-shard' : '',
        item.selected ? 'selected' : '',
        item.locked ? 'locked' : ''
    ].filter(Boolean).join(' ');
    return `
        <button type="button" class="${classes}" data-awp-kind="${item.kind}" data-awp-id="${item.id}" ${item.disabled ? 'disabled' : ''} title="${escapeHtml(item.tooltip || item.name)}">
            <div class="hv-awp-frame">
                <span class="hv-awp-fac" style="background:${facColor};">${facIco}</span>
                <span class="hv-awp-lv">${escapeHtml(String(item.topRightLabel))}</span>
                ${img ? `<img src="${img.src}" alt="${escapeHtml(item.name)}">` : `<span>${facIco}</span>`}
                <span class="hv-awp-stars">${renderMiniHeroStarsHtml(item.stars || 5)}</span>
                ${item.selected ? `
                    <span class="hv-awp-check">
                        <span class="hv-awp-check-mark">✓</span>
                        ${item.selectedBadge ? `<span class="hv-awp-check-sub">${escapeHtml(item.selectedBadge)}</span>` : ''}
                    </span>
                ` : ''}
                ${item.locked ? `<span class="hv-awp-lock-tag">Ra trận</span>` : ''}
            </div>
            <span class="hv-awp-name">${escapeHtml(item.name)}</span>
        </button>
    `;
}

function renderAwakenConsumeModalShell({ selectedCount, neededCount, tilesHtml, showQuickFill, showMoreBar, moreBarHtml }) {
    return `
        <div class="hv-awp-head">
            <span class="hv-awp-count">Đã chọn: <strong>${selectedCount}/${neededCount}</strong></span>
            ${showQuickFill ? `<button type="button" class="hv-awp-quick-link" id="btnAwpQuickFill">⚡ Chọn nhanh</button>` : ''}
        </div>
        <div class="hv-awp-tray">
            <div class="hv-awp-grid">
                ${tilesHtml}
                <button type="button" class="hv-awp-tile" id="btnAwpPlusMore" title="Tìm thêm tướng / Đổi mảnh">
                    <div class="hv-awp-plus-frame"><span class="hv-awp-plus-sign">+</span></div>
                    <span class="hv-awp-name">&nbsp;</span>
                </button>
            </div>
        </div>
        ${showMoreBar ? `<div class="hv-awp-more-bar">${moreBarHtml}</div>` : ''}
        <div class="hv-awp-refund">Anh Hùng bị tiêu hao, hoàn trả 100% Vàng, Exp, Đá Tăng Bậc tốn khi tăng cấp, tăng bậc anh hùng</div>
        <div class="hv-awp-footer">
            <button type="button" class="hv-awp-confirm-btn" id="btnAwpConfirmClose">Chọn</button>
        </div>
    `;
}

function openAwakenSelfModal(hero, aw, draft) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let showMore = false;

    const render = () => withPreservedScroll(body, () => {
        const latest = findHero(hero.id) || hero;
        const curAw = latest.awakening || aw;
        const soulCoins = state.data?.profile?.soulCoins ?? 0;
        const dupCopies = (state.data?.heroes || [])
            .filter(oh => oh.id !== latest.id && oh.templateCode === latest.templateCode)
            .sort((a, b) => ((a.deployedInFormation ? 1 : 0) - (b.deployedInFormation ? 1 : 0)) || (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id));
        const selectedDupCount = draft.selfFodderHeroIds.length;
        const shardCopiesAvail = Math.floor((latest.shards || 0) / 50);
        const totalSelected = Math.min(curAw.selfCopiesNeeded, selectedDupCount + shardCopiesAvail);

        modal.classList.add('hv-awaken-pick-mode');
        titleEl.textContent = 'Chọn tiêu hao';

        const tileItems = dupCopies.map(dc => {
            const isPicked = draft.selfFodderHeroIds.includes(dc.id);
            const isLocked = Boolean(dc.deployedInFormation);
            const canPick = !isLocked && (isPicked || selectedDupCount < curAw.selfCopiesNeeded);
            return renderAwakenConsumeTileHtml({
                kind: 'self-hero',
                id: dc.id,
                name: dc.name,
                assetKey: dc.assetKey,
                faction: dc.faction,
                factionColor: dc.factionColor,
                roleIcon: dc.roleIcon,
                rarity: dc.rarity,
                stars: dc.stars,
                topRightLabel: dc.level,
                selected: isPicked,
                locked: isLocked,
                disabled: !canPick,
                tooltip: isLocked ? `${dc.name} đang trong đội hình xuất trận` : `${dc.name} Lv.${dc.level} (${formatStarTierLabel(dc.stars)})`
            });
        });

        if (shardCopiesAvail > 0) {
            const usedShardCopies = Math.min(shardCopiesAvail, Math.max(0, curAw.selfCopiesNeeded - selectedDupCount));
            tileItems.push(renderAwakenConsumeTileHtml({
                kind: 'self-shard',
                id: latest.id,
                name: `Mảnh (${latest.shards})`,
                assetKey: latest.assetKey,
                faction: latest.faction,
                factionColor: latest.factionColor,
                roleIcon: latest.roleIcon,
                rarity: latest.rarity,
                stars: Math.min(5, latest.stars),
                topRightLabel: `x${latest.shards}`,
                isShard: true,
                selected: usedShardCopies > 0,
                selectedBadge: usedShardCopies > 0 ? `Tự bù x${usedShardCopies}` : '',
                disabled: true,
                tooltip: `Tự động dùng ${usedShardCopies * 50} mảnh ${latest.name} nếu chưa chọn đủ bản thể`
            }));
        }

        body.innerHTML = renderAwakenConsumeModalShell({
            selectedCount: totalSelected,
            neededCount: curAw.selfCopiesNeeded,
            tilesHtml: tileItems.join(''),
            showQuickFill: false,
            showMoreBar: showMore,
            moreBarHtml: `
                <span style="font-size:10.5px;font-weight:800;color:#181c28;">🧩 Mảnh: <strong>${latest.shards}</strong> • 👻 ${fmtCompact(soulCoins)}</span>
                <div style="display:flex;gap:5px;">
                    <button type="button" class="btn btn-primary btn-xs" id="btnAwSelfBuyShards" ${soulCoins < 200 ? 'disabled' : ''}>+25 Mảnh (200👻)</button>
                    <button type="button" class="btn btn-gold btn-xs" id="btnAwpGoSummon">✨ Triệu Hồi</button>
                </div>
            `
        });

        body.querySelectorAll('[data-awp-kind="self-hero"]').forEach(b => {
            b.onclick = () => {
                const cid = Number(b.dataset.awpId);
                const idx = draft.selfFodderHeroIds.indexOf(cid);
                if (idx >= 0) {
                    draft.selfFodderHeroIds.splice(idx, 1);
                } else {
                    draft.factionFodderHeroIds = draft.factionFodderHeroIds.filter(id => id !== cid);
                    draft.factionShardHeroIds = draft.factionShardHeroIds.filter(id => id !== cid);
                    draft.selfFodderHeroIds.push(cid);
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        });

        const plusBtn = document.getElementById('btnAwpPlusMore');
        if (plusBtn) plusBtn.onclick = () => { showMore = !showMore; render(); };

        const confirmBtn = document.getElementById('btnAwpConfirmClose');
        if (confirmBtn) confirmBtn.onclick = () => closeItemSelectModal();

        const goSummon = document.getElementById('btnAwpGoSummon');
        if (goSummon) {
            goSummon.onclick = () => {
                closeItemSelectModal();
                closeHeroModal();
                switchTab('summon');
            };
        }

        const buyBtn = document.getElementById('btnAwSelfBuyShards');
        if (buyBtn) {
            buyBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.buyShards(latest.id);
                    showToast(`Đã đổi +25 mảnh cho ${latest.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    }, ['.hv-awp-tray']);
    render();
    modal.style.display = 'flex';
}

function openAwakenPartnerPickerModal(hero, aw, draft) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let showMore = false;

    const render = () => withPreservedScroll(body, () => {
        const latest = findHero(hero.id) || hero;
        const curAw = latest.awakening || aw;
        const partnerCopies = (state.data?.heroes || [])
            .filter(oh => oh.id !== latest.id && oh.templateCode === curAw.partnerTemplateCode)
            .sort((a, b) => ((a.deployedInFormation ? 1 : 0) - (b.deployedInFormation ? 1 : 0)) || (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id));
        const primaryPartner = partnerCopies[0] || null;
        const soulCoins = state.data?.profile?.soulCoins ?? 0;
        const canUseShards = curAw.partnerShardsHave >= curAw.partnerShardsNeeded;
        const selectedCount = (draft.partnerMode === 'HERO' && draft.partnerFodderHeroId)
            || (draft.partnerMode === 'SHARDS' && canUseShards) ? 1 : 0;

        modal.classList.add('hv-awaken-pick-mode');
        titleEl.textContent = 'Chọn tiêu hao';

        const tileItems = partnerCopies.map(pc => {
            const isPicked = draft.partnerMode === 'HERO' && draft.partnerFodderHeroId === pc.id;
            const isLocked = Boolean(pc.deployedInFormation);
            return renderAwakenConsumeTileHtml({
                kind: 'partner-hero',
                id: pc.id,
                name: pc.name,
                assetKey: pc.assetKey,
                faction: pc.faction,
                factionColor: pc.factionColor,
                roleIcon: pc.roleIcon,
                rarity: pc.rarity,
                stars: pc.stars,
                topRightLabel: pc.level,
                selected: isPicked,
                locked: isLocked,
                disabled: isLocked,
                tooltip: isLocked ? `${pc.name} đang trong đội hình xuất trận` : `${pc.name} Lv.${pc.level} (${formatStarTierLabel(pc.stars)})`
            });
        });

        if (canUseShards || draft.partnerMode === 'SHARDS') {
            tileItems.push(renderAwakenConsumeTileHtml({
                kind: 'partner-shard',
                id: primaryPartner?.id || 0,
                name: `Mảnh ${curAw.partnerName}`,
                assetKey: curAw.partnerAssetKey,
                faction: latest.faction,
                factionColor: latest.factionColor,
                roleIcon: latest.roleIcon,
                rarity: 'SSR',
                stars: 5,
                topRightLabel: `${curAw.partnerShardsHave}/50`,
                isShard: true,
                selected: draft.partnerMode === 'SHARDS',
                selectedBadge: draft.partnerMode === 'SHARDS' ? '50 mảnh' : '',
                disabled: !canUseShards && draft.partnerMode !== 'SHARDS',
                tooltip: `Dùng 50 mảnh ${curAw.partnerName}`
            }));
        }

        body.innerHTML = renderAwakenConsumeModalShell({
            selectedCount,
            neededCount: 1,
            tilesHtml: tileItems.join(''),
            showQuickFill: false,
            showMoreBar: showMore,
            moreBarHtml: `
                <span style="font-size:10.5px;font-weight:800;color:#181c28;">🧩 ${escapeHtml(curAw.partnerName)}: <strong>${curAw.partnerShardsHave}/50</strong></span>
                <div style="display:flex;gap:5px;">
                    ${primaryPartner ? `<button type="button" class="btn btn-primary btn-xs" id="btnAwPartnerBuy25" ${soulCoins < 200 ? 'disabled' : ''}>+25 Mảnh (200👻)</button>` : ''}
                    <button type="button" class="btn btn-gold btn-xs" id="btnAwpGoSummon">✨ Triệu Hồi</button>
                </div>
            `
        });

        body.querySelectorAll('[data-awp-kind="partner-hero"]').forEach(b => {
            b.onclick = () => {
                const pid = Number(b.dataset.awpId);
                if (draft.partnerMode === 'HERO' && draft.partnerFodderHeroId === pid) {
                    draft.partnerMode = null;
                    draft.partnerFodderHeroId = null;
                } else {
                    draft.partnerMode = 'HERO';
                    draft.partnerFodderHeroId = pid;
                    draft.factionFodderHeroIds = draft.factionFodderHeroIds.filter(id => id !== pid);
                    draft.factionShardHeroIds = draft.factionShardHeroIds.filter(id => id !== pid);
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        });

        body.querySelectorAll('[data-awp-kind="partner-shard"]').forEach(b => {
            b.onclick = () => {
                if (draft.partnerMode === 'SHARDS') {
                    draft.partnerMode = null;
                } else {
                    draft.partnerMode = 'SHARDS';
                    draft.partnerFodderHeroId = null;
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        });

        const plusBtn = document.getElementById('btnAwpPlusMore');
        if (plusBtn) plusBtn.onclick = () => { showMore = !showMore; render(); };

        const confirmBtn = document.getElementById('btnAwpConfirmClose');
        if (confirmBtn) confirmBtn.onclick = () => closeItemSelectModal();

        const goSummon = document.getElementById('btnAwpGoSummon');
        if (goSummon) {
            goSummon.onclick = () => {
                closeItemSelectModal();
                closeHeroModal();
                switchTab('summon');
            };
        }

        const bBuy = document.getElementById('btnAwPartnerBuy25');
        if (bBuy && primaryPartner) {
            bBuy.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.buyShards(primaryPartner.id);
                    showToast(`Đã đổi +25 mảnh cho ${curAw.partnerName}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    }, ['.hv-awp-tray']);
    render();
    modal.style.display = 'flex';
}

function openAwakenFactionFodderModal(hero, aw, draft) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let showMore = false;

    const render = () => withPreservedScroll(body, () => {
        const latest = findHero(hero.id) || hero;
        const curAw = latest.awakening || aw;
        const needed = curAw.factionFoddersNeeded;
        const shardUnit = curAw.factionShardsPerFodder || 30;
        const soulCoins = state.data?.profile?.soulCoins ?? 0;

        const reservedIds = new Set([
            ...(draft.selfFodderHeroIds || []),
            ...(draft.partnerMode === 'HERO' && draft.partnerFodderHeroId ? [draft.partnerFodderHeroId] : [])
        ]);
        const sameFaction = (state.data?.heroes || [])
            .filter(oh => oh.faction === latest.faction && !reservedIds.has(oh.id))
            .sort((a, b) => ((a.deployedInFormation ? 1 : 0) - (b.deployedInFormation ? 1 : 0)) || (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id));
        const totalSelected = draft.factionFodderHeroIds.length + draft.factionShardHeroIds.length;

        const getSpareShards = (oh) => {
            let s = oh.shards;
            if (oh.id === latest.id) {
                const restSelf = Math.max(0, curAw.selfCopiesNeeded - (draft.selfFodderHeroIds || []).length);
                s = Math.max(0, s - restSelf * 50);
            }
            if (draft.partnerMode === 'SHARDS' && curAw.partnerHeroId === oh.id) {
                s = Math.max(0, s - curAw.partnerShardsNeeded);
            }
            const usedUnits = draft.factionShardHeroIds.filter(id => id === oh.id).length;
            return { spareTotal: s, usedUnits, remainingAfterDraft: Math.max(0, s - usedUnits * shardUnit) };
        };

        modal.classList.add('hv-awaken-pick-mode');
        titleEl.textContent = 'Chọn tiêu hao';

        const tileItems = [];
        // 1. Eligible same-faction hero copies (excluding the awakening target itself)
        for (const oh of sameFaction) {
            if (oh.id === latest.id) continue;
            const isPicked = draft.factionFodderHeroIds.includes(oh.id);
            const isLocked = Boolean(oh.deployedInFormation);
            const canToggle = !isLocked && (isPicked || totalSelected < needed);
            tileItems.push(renderAwakenConsumeTileHtml({
                kind: 'faction-hero',
                id: oh.id,
                name: oh.name,
                assetKey: oh.assetKey,
                faction: oh.faction,
                factionColor: oh.factionColor,
                roleIcon: oh.roleIcon,
                rarity: oh.rarity,
                stars: oh.stars,
                topRightLabel: oh.level,
                selected: isPicked,
                locked: isLocked,
                disabled: !canToggle,
                tooltip: isLocked ? `${oh.name} đang trong đội hình xuất trận` : `${oh.name} Lv.${oh.level} (${formatStarTierLabel(oh.stars)})`
            }));
        }

        // 2. Spare shard stacks from same-faction heroes (as square shard tiles)
        for (const oh of sameFaction) {
            if (draft.factionFodderHeroIds.includes(oh.id)) continue;
            const info = getSpareShards(oh);
            const maxUnits = Math.floor(info.spareTotal / shardUnit);
            if (maxUnits <= 0 && info.usedUnits <= 0) continue;
            const canAdd = info.remainingAfterDraft >= shardUnit && totalSelected < needed;
            const canTap = info.usedUnits > 0 || canAdd;
            tileItems.push(renderAwakenConsumeTileHtml({
                kind: 'faction-shard',
                id: oh.id,
                name: `Mảnh ${oh.name}`,
                assetKey: oh.assetKey,
                faction: oh.faction,
                factionColor: oh.factionColor,
                roleIcon: oh.roleIcon,
                rarity: oh.rarity,
                stars: Math.min(5, oh.stars),
                topRightLabel: `x${info.spareTotal}`,
                isShard: true,
                selected: info.usedUnits > 0,
                selectedBadge: info.usedUnits > 0 ? `x${info.usedUnits} (${info.usedUnits * shardUnit})` : '',
                disabled: !canTap,
                tooltip: `Dùng ${shardUnit} mảnh ${oh.name} / 1 phôi (chạm để tăng/bỏ chọn)`
            }));
        }

        const buyTarget = sameFaction.find(oh => oh.id !== latest.id) || latest;

        body.innerHTML = renderAwakenConsumeModalShell({
            selectedCount: totalSelected,
            neededCount: needed,
            tilesHtml: tileItems.join(''),
            showQuickFill: needed > 1 && totalSelected < needed,
            showMoreBar: showMore,
            moreBarHtml: `
                <span style="font-size:10.5px;font-weight:800;color:#181c28;">Hệ ${escapeHtml(latest.factionName)} • 👻 ${fmtCompact(soulCoins)}</span>
                <div style="display:flex;gap:5px;">
                    <button type="button" class="btn btn-primary btn-xs" id="btnAwFactionBuy25" ${soulCoins < 200 ? 'disabled' : ''}>+25 Mảnh ${escapeHtml(buyTarget.name)}</button>
                    <button type="button" class="btn btn-gold btn-xs" id="btnAwpGoSummon">✨ Triệu Hồi</button>
                </div>
            `
        });

        body.querySelectorAll('[data-awp-kind="faction-hero"]').forEach(b => {
            b.onclick = () => {
                const fid = Number(b.dataset.awpId);
                const idx = draft.factionFodderHeroIds.indexOf(fid);
                if (idx >= 0) {
                    draft.factionFodderHeroIds.splice(idx, 1);
                } else {
                    draft.factionShardHeroIds = draft.factionShardHeroIds.filter(id => id !== fid);
                    draft.factionFodderHeroIds.push(fid);
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        });

        body.querySelectorAll('[data-awp-kind="faction-shard"]').forEach(b => {
            b.onclick = () => {
                const sid = Number(b.dataset.awpId);
                const oh = sameFaction.find(x => x.id === sid);
                if (!oh) return;
                const info = getSpareShards(oh);
                const canAddMore = info.remainingAfterDraft >= shardUnit && totalSelected < needed;
                if (canAddMore) {
                    draft.factionShardHeroIds.push(sid);
                } else if (info.usedUnits > 0) {
                    draft.factionShardHeroIds = draft.factionShardHeroIds.filter(id => id !== sid);
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        });

        const quickBtn = document.getElementById('btnAwpQuickFill');
        if (quickBtn) {
            quickBtn.onclick = () => {
                draft.factionFodderHeroIds = [];
                draft.factionShardHeroIds = [];
                let picked = 0;
                for (const oh of sameFaction) {
                    if (picked >= needed) break;
                    if (oh.id === latest.id || oh.deployedInFormation) continue;
                    if (oh.level === 1) {
                        draft.factionFodderHeroIds.push(oh.id);
                        picked++;
                    }
                }
                for (const oh of sameFaction) {
                    if (picked >= needed) break;
                    if (draft.factionFodderHeroIds.includes(oh.id)) continue;
                    const info = getSpareShards(oh);
                    const maxUnits = Math.floor(info.spareTotal / shardUnit);
                    for (let u = 0; u < maxUnits && picked < needed; u++) {
                        draft.factionShardHeroIds.push(oh.id);
                        picked++;
                    }
                }
                for (const oh of sameFaction) {
                    if (picked >= needed) break;
                    if (oh.id === latest.id || oh.deployedInFormation) continue;
                    if (draft.factionFodderHeroIds.includes(oh.id) || draft.factionShardHeroIds.includes(oh.id)) continue;
                    draft.factionFodderHeroIds.push(oh.id);
                    picked++;
                }
                if (picked < needed) {
                    showToast(`Mới đủ ${picked}/${needed} phôi cùng hệ. Bấm dấu + để tìm thêm!`, true);
                }
                refreshAwakenViews(findHero(hero.id) || hero);
                render();
            };
        }

        const plusBtn = document.getElementById('btnAwpPlusMore');
        if (plusBtn) plusBtn.onclick = () => { showMore = !showMore; render(); };

        const confirmBtn = document.getElementById('btnAwpConfirmClose');
        if (confirmBtn) confirmBtn.onclick = () => closeItemSelectModal();

        const goSummon = document.getElementById('btnAwpGoSummon');
        if (goSummon) {
            goSummon.onclick = () => {
                closeItemSelectModal();
                closeHeroModal();
                switchTab('summon');
            };
        }

        const buyBtn = document.getElementById('btnAwFactionBuy25');
        if (buyBtn) {
            buyBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.buyShards(buyTarget.id);
                    showToast(`Đã đổi +25 mảnh ${buyTarget.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    }, ['.hv-awp-tray']);

    render();
    modal.style.display = 'flex';
}

function openComicUpgradeModal(cfg) {
    const backdrop = document.getElementById('hvUpgradeModal');
    if (!backdrop) return;

    const renderTierBox = (tier, isNext) => {
        if (!tier) return '';
        return `
            <div class="hv-upg-tier-box${isNext ? ' next' : ''}">
                <div class="hv-upg-tier-icon" style="background:${tier.bg || 'linear-gradient(180deg,#fef08a,#f59e0b)'};border-color:${tier.borderColor || '#1e1b2e'};">
                    ${tier.badge ? `<span class="hv-upg-tier-icon-lv">${escapeHtml(tier.badge)}</span>` : ''}
                    <span>${tier.icon}</span>
                </div>
                <div class="hv-upg-tier-info">
                    <div class="hv-upg-tier-title">${escapeHtml(tier.title)}</div>
                    <div class="hv-upg-tier-desc">${escapeHtml(tier.desc)}</div>
                    ${tier.sub ? `<div class="hv-upg-tier-sub">${escapeHtml(tier.sub)}</div>` : ''}
                </div>
            </div>
        `;
    };

    const matsHtml = (cfg.materials || []).map(m => `
        <div class="hv-upg-mat-item">
            <div class="hv-upg-mat-icon ${m.tone || ''}"${m.bg ? ` style="background:${m.bg};border-color:${m.borderColor || '#9a3412'};"` : ''}>${m.icon}</div>
            <div class="hv-upg-mat-meta">
                <div class="hv-upg-mat-name">${escapeHtml(m.name)}</div>
                <div class="hv-upg-mat-qty${m.enough ? '' : ' lack'}">${escapeHtml(m.qtyText)}</div>
            </div>
        </div>
    `).join('');

    const buttonsHtml = (cfg.buttons || []).map((b, idx) => `
        <button type="button" class="hv-upg-btn ${b.tone || 'yellow'}" data-upg-btn="${idx}" ${b.disabled ? 'disabled' : ''}>
            ${escapeHtml(b.label)}
        </button>
    `).join('');

    backdrop.innerHTML = `
        <div class="hv-upg-shell" id="hvUpgShell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon">
                <span class="hv-upg-ribbon-text">${escapeHtml(cfg.ribbonPrefix || 'Tăng cấp')} <span class="hv-upg-ribbon-accent">${escapeHtml(cfg.ribbonAccent || 'kỹ năng')}</span></span>
            </div>
            <div class="hv-upg-card">
                <div class="hv-upg-inner">
                    <div class="hv-upg-sec-head">${escapeHtml(cfg.sectionTitle || 'Cấp kỹ năng')}</div>
                    ${renderTierBox(cfg.currentTier, false)}
                    ${cfg.nextTier ? renderTierBox(cfg.nextTier, true) : `
                        <div class="hv-upg-tier-box next" style="justify-content:center;padding:12px;">
                            <strong style="color:#b45309;font-size:12.5px;">🏆 Đã đạt cấp độ tối đa!</strong>
                        </div>
                    `}
                    ${cfg.materials && cfg.materials.length > 0 ? `
                        <div class="hv-upg-sec-head">${escapeHtml(cfg.matSectionTitle || 'Tăng cấp cần')}</div>
                        <div class="hv-upg-mat-row">${matsHtml}</div>
                    ` : ''}
                </div>
                <div class="hv-upg-actions">${buttonsHtml}</div>
            </div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>
    `;

    backdrop.onclick = (e) => {
        if (e.target === backdrop) {
            closeComicUpgradeModal();
        }
    };

    (cfg.buttons || []).forEach((b, idx) => {
        const el = backdrop.querySelector(`[data-upg-btn="${idx}"]`);
        if (el && typeof b.onClick === 'function') {
            el.onclick = b.onClick;
        }
    });

    backdrop.style.display = 'flex';
}

function openEquippedTalentDetailPopup(hero, slot) {
    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const latestSlot = (latestHero.talents || []).find(s => s.slotIndex === slot.slotIndex);
        if (!latestSlot || !latestSlot.equipped) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const isMax = latestSlot.grade >= latestSlot.maxGrade;
        const haveCopies = latestSlot.availableMergeCopies || 0;
        const needCopies = latestSlot.requiredMergeCopies || 2;
        const goldCost = latestSlot.mergeGoldCost || 0;
        const unequippedBag = (state.data?.talentItems || []).filter(t => !t.equippedHeroId);
        const cascade = isMax
            ? { canUpgrade: false, targetGrade: latestSlot.grade, totalMerges: 0, totalGold: 0 }
            : simulateQuickUpgradeTarget({ id: latestSlot.itemId, talentCode: latestSlot.talentCode, grade: latestSlot.grade, maxGrade: latestSlot.maxGrade }, unequippedBag, p.gold);
        const showCascadeBtn = !isMax && cascade.canUpgrade && (cascade.targetGrade > latestSlot.grade + 1 || !latestSlot.canMerge);

        openComicUpgradeModal({
            ribbonPrefix: 'Tăng cấp',
            ribbonAccent: 'kỹ năng',
            sectionTitle: 'Cấp kỹ năng',
            currentTier: {
                icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade, 46),
                bg: talentCategoryBg(latestSlot.category, latestSlot.grade),
                borderColor: latestSlot.gradeColor,
                badge: `C.${latestSlot.grade}`,
                title: `${latestSlot.name} ${talentRoman(latestSlot.grade)}`,
                desc: latestSlot.description
            },
            nextTier: !isMax && latestSlot.nextGradeDescription ? {
                icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade + 1, 46),
                bg: talentCategoryBg(latestSlot.category, latestSlot.grade + 1),
                borderColor: talentGradeColor(latestSlot.grade + 1),
                badge: `C.${latestSlot.grade + 1}`,
                title: `${latestSlot.name} ${talentRoman(latestSlot.grade + 1)}`,
                desc: latestSlot.nextGradeDescription
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade, 36),
                    bg: talentCategoryBg(latestSlot.category, latestSlot.grade),
                    borderColor: latestSlot.gradeColor,
                    name: `Phôi ${latestSlot.name} ${talentRoman(latestSlot.grade)} (Túi)`,
                    qtyText: `${haveCopies}/${needCopies}`,
                    enough: haveCopies >= needCopies
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(goldCost)}`,
                    enough: p.gold >= goldCost
                }
            ],
            buttons: [
                {
                    label: 'Tháo kỹ năng',
                    tone: 'green',
                    onClick: () => withActionLock(async () => {
                        try {
                            await GameApi.unequipTalent(latestHero.id, latestSlot.slotIndex);
                            closeComicUpgradeModal();
                            showToast(`Đã tháo [${latestSlot.name}] trả về Túi Đồ!`);
                            await refreshState();
                        } catch (e) { showToast(e.message, true); }
                    })
                },
                {
                    label: 'Đổi',
                    tone: 'blue',
                    onClick: () => {
                        closeComicUpgradeModal();
                        openTalentPickerPopup(latestHero, latestSlot.slotIndex);
                    }
                },
                {
                    label: isMax ? 'Đã tối đa' : (showCascadeBtn ? `⚡ Ghép → ${talentRoman(cascade.targetGrade)}` : 'Tăng cấp'),
                    tone: 'yellow',
                    disabled: isMax || (!latestSlot.canMerge && !cascade.canUpgrade),
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = showCascadeBtn
                                ? await GameApi.quickMergeTalentItem(latestSlot.itemId)
                                : await GameApi.mergeTalentItem(latestSlot.itemId);
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

function openBagTalentUpgradeModal(itemId) {
    const render = () => {
        const ti = (state.data?.talentItems || []).find(t => t.id === itemId && !t.equippedHeroId);
        if (!ti) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const isMax = ti.grade >= ti.maxGrade;
        const unequippedBag = (state.data?.talentItems || []).filter(t => !t.equippedHeroId);
        const totalInBag = unequippedBag.filter(
            x => x.talentCode === ti.talentCode && x.grade === ti.grade
        ).length;
        const goldCost = ti.mergeGoldCost || 0;
        const cascade = isMax
            ? { canUpgrade: false, targetGrade: ti.grade, totalMerges: 0, totalGold: 0 }
            : simulateQuickUpgradeTarget(ti, unequippedBag, p.gold);
        const sameCodeSim = simulateQuickMergeBag(
            unequippedBag.filter(x => x.talentCode === ti.talentCode),
            p.gold,
            'ALL',
            4
        );
        const canQuickBatch = !isMax && (sameCodeSim.totalMerges >= 1 || cascade.canUpgrade);
        const quickLabel = (cascade.canUpgrade && cascade.targetGrade > ti.grade + 1)
            ? `⚡ Ghép → ${talentRoman(cascade.targetGrade)}`
            : `⚡ Ghép nhanh${sameCodeSim.totalMerges > 1 ? ` (×${sameCodeSim.totalMerges})` : ''}`;

        openComicUpgradeModal({
            ribbonPrefix: 'Tăng cấp',
            ribbonAccent: 'Thiên Phú',
            sectionTitle: 'Ghép 3 vật phẩm cùng cấp',
            currentTier: {
                icon: renderTalentIcon(ti.talentCode, ti.grade, 46),
                bg: talentCategoryBg(ti.category, ti.grade),
                borderColor: ti.gradeColor,
                badge: `C.${ti.grade}`,
                title: `${ti.name} ${talentRoman(ti.grade)}`,
                desc: ti.description
            },
            nextTier: !isMax && ti.nextGradeDescription ? {
                icon: renderTalentIcon(ti.talentCode, ti.grade + 1, 46),
                bg: talentCategoryBg(ti.category, ti.grade + 1),
                borderColor: talentGradeColor(ti.grade + 1),
                badge: `C.${ti.grade + 1}`,
                title: `${ti.name} ${talentRoman(ti.grade + 1)}`,
                desc: ti.nextGradeDescription
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderTalentIcon(ti.talentCode, ti.grade, 36),
                    bg: talentCategoryBg(ti.category, ti.grade),
                    borderColor: ti.gradeColor,
                    name: `Phù ${ti.name} ${talentRoman(ti.grade)}`,
                    qtyText: `${totalInBag}/3`,
                    enough: totalInBag >= 3
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(goldCost)}`,
                    enough: p.gold >= goldCost
                }
            ],
            buttons: [
                {
                    label: 'Đóng',
                    tone: 'green',
                    onClick: closeComicUpgradeModal
                },
                ...(canQuickBatch ? [{
                    label: quickLabel,
                    tone: 'blue',
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = (cascade.canUpgrade && !ti.canMerge)
                                ? await GameApi.quickMergeTalentItem(ti.id)
                                : await GameApi.mergeAllTalents({ talentCode: ti.talentCode, maxTargetGrade: 4 });
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }] : []),
                {
                    label: isMax ? 'Đã tối đa' : 'Tăng cấp',
                    tone: 'yellow',
                    disabled: isMax || !ti.canMerge,
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = await GameApi.mergeTalentItem(ti.id);
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

function openEquipmentUpgradeModal(equipId, ownerHero = null) {
    const GRADE_NEXT = {
        GREEN: { code: 'BLUE', name: 'Lam', color: '#38bdf8', mult: 1.5 },
        BLUE: { code: 'PURPLE', name: 'Tím', color: '#c084fc', mult: 2.2 },
        PURPLE: { code: 'ORANGE', name: 'Cam', color: '#f97316', mult: 3.1 },
        ORANGE: { code: 'RED', name: 'Đỏ', color: '#ef4444', mult: 4.2 },
        RED: null
    };

    const render = () => {
        const eq = (state.data?.equipments || []).find(e => e.id === equipId);
        if (!eq) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const hero = eq.equippedHeroId ? findHero(eq.equippedHeroId) : ownerHero;
        const atMaxEnhance = eq.enhanceLevel >= eq.maxEnhanceLevel;
        const nextGradeInfo = GRADE_NEXT[eq.grade] || null;
        const canEnhance = !atMaxEnhance && p.gold >= eq.enhanceGoldCost;

        const nextStatPreview = !atMaxEnhance
            ? `Cường hóa lên +${eq.enhanceLevel + 1}: tăng ~10% chỉ số gốc trang bị (${eq.setName}).`
            : (nextGradeInfo
                ? `Rèn lên phẩm [${nextGradeInfo.name}]: tăng mạnh chỉ số & mở rộng giới hạn cường hóa!`
                : 'Trang bị đã đạt cường hóa và phẩm chất tối đa!');

        const unequippedSameGrade = (state.data?.equipments || []).filter(
            x => !x.equippedHeroId && x.id !== eq.id && x.grade === eq.grade
        ).length;

        const materials = [];
        if (!atMaxEnhance) {
            materials.push({
                icon: renderItemIcon('GOLD_POUCH', 34),
                tone: 'gold',
                name: 'Vàng cường hóa',
                qtyText: `${fmtCompact(p.gold)}/${fmtCompact(eq.enhanceGoldCost)}`,
                enough: p.gold >= eq.enhanceGoldCost
            });
        }
        if (nextGradeInfo) {
            materials.push({
                icon: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 34),
                tone: 'blue',
                name: `Phôi [${eq.gradeName}] rèn`,
                qtyText: `${unequippedSameGrade}/2`,
                enough: unequippedSameGrade >= 2
            });
            if (atMaxEnhance) {
                materials.push({
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng rèn phẩm',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(eq.forgeGoldCost)}`,
                    enough: p.gold >= eq.forgeGoldCost
                });
            }
        }

        const buttons = [];
        if (hero && eq.equippedHeroId === hero.id) {
            buttons.push({
                label: 'Tháo trang bị',
                tone: 'green',
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.unequipGear(eq.id);
                        closeComicUpgradeModal();
                        showToast(`Đã tháo ${eq.slotName} trả về Túi Đồ!`);
                        await refreshState();
                    } catch (e) { showToast(e.message, true); }
                })
            });
            buttons.push({
                label: 'Đổi',
                tone: 'blue',
                onClick: () => {
                    closeComicUpgradeModal();
                    openHeroGearPickerPopup(hero, eq.slotType);
                }
            });
        } else {
            buttons.push({
                label: 'Đóng',
                tone: 'blue',
                onClick: closeComicUpgradeModal
            });
            buttons.push({
                label: 'Mặc lên tướng',
                tone: 'green',
                onClick: () => {
                    closeComicUpgradeModal();
                    openEquipHeroPickerPopup(eq);
                }
            });
        }

        if (!atMaxEnhance) {
            buttons.push({
                label: 'Tăng cấp +1',
                tone: 'yellow',
                disabled: !canEnhance,
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.enhanceGear(eq.id, 1);
                        showToast(`Cường hóa ${eq.slotName} lên +${eq.enhanceLevel + 1}!`);
                        await refreshState();
                        render();
                    } catch (e) { showToast(e.message, true); }
                })
            });
        } else if (nextGradeInfo) {
            buttons.push({
                label: `Rèn [${nextGradeInfo.name}]`,
                tone: 'yellow',
                disabled: !eq.canForge,
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.forgeGear(eq.id);
                        showToast(`Rèn thành công ${eq.slotName} lên phẩm [${nextGradeInfo.name}]!`);
                        await refreshState();
                        render();
                    } catch (e) { showToast(e.message, true); }
                })
            });
        } else {
            buttons.push({ label: 'Đã tối đa', tone: 'yellow', disabled: true });
        }

        openComicUpgradeModal({
            ribbonPrefix: atMaxEnhance && nextGradeInfo ? 'Rèn' : 'Cường hóa',
            ribbonAccent: atMaxEnhance && nextGradeInfo ? 'phẩm chất' : 'trang bị',
            sectionTitle: 'Cấp trang bị',
            currentTier: {
                icon: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 46),
                bg: `radial-gradient(circle at 50% 42%, #ffffff 0%, ${eq.gradeColor} 65%, #1e1b2e 100%)`,
                borderColor: eq.gradeColor,
                badge: `+${eq.enhanceLevel}`,
                title: `${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}/${eq.maxEnhanceLevel}`,
                desc: formatEqStats(eq),
                sub: `Bộ: ${eq.setName}${hero && eq.equippedHeroId ? ` • Đang mặc: ${hero.name}` : ' • Trong Túi Đồ'}`
            },
            nextTier: (!atMaxEnhance || nextGradeInfo) ? {
                icon: renderEquipIcon(eq.slotType, eq.setType, atMaxEnhance && nextGradeInfo ? nextGradeInfo.code : eq.grade, 46),
                bg: `radial-gradient(circle at 50% 42%, #ffffff 0%, ${atMaxEnhance && nextGradeInfo ? nextGradeInfo.color : eq.gradeColor} 65%, #1e1b2e 100%)`,
                borderColor: atMaxEnhance && nextGradeInfo ? nextGradeInfo.color : eq.gradeColor,
                badge: atMaxEnhance && nextGradeInfo ? nextGradeInfo.name : `+${eq.enhanceLevel + 1}`,
                title: atMaxEnhance && nextGradeInfo
                    ? `${eq.slotName} [${nextGradeInfo.name}] +${eq.enhanceLevel}`
                    : `${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel + 1}/${eq.maxEnhanceLevel}`,
                desc: nextStatPreview
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials,
            buttons
        });
    };
    render();
}

function openFormationArtifactPickerModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    if (!modal || !titleEl || !body) return;

    const render = () => withPreservedScroll(body, () => {
        const list = state.data?.artifacts || [];
        titleEl.textContent = 'Chọn Thần Khí Đội Hình';
        body.innerHTML = `
            <div class="hv-talent-replace-note" style="margin-bottom:8px;">
                Thần Khí là <strong>trang bị chung của toàn đội</strong>, tự động triển khai <strong>sau mỗi 3 hiệp</strong> trong trận đấu.
            </div>
            <div class="hv-talent-slot-list" style="margin-bottom:8px;">
                ${list.map(a => `
                    <div class="hv-talent-detail-box" style="border-left-color:${a.equipped ? '#16a34a' : a.colorHex};padding:8px 9px;${a.equipped ? 'background:#f0fdf4;' : ''}">
                        <div class="row-between" style="gap:8px;align-items:center;margin-bottom:4px;">
                            <div style="display:flex;align-items:center;gap:8px;min-width:0;">
                                <div class="hv-art-ico-badge" style="border-color:${a.colorHex};width:40px;height:40px;flex-shrink:0;">${renderArtifactIcon(a.code, 34)}</div>
                                <div style="min-width:0;">
                                    <strong class="hv-comic-title" style="font-size:12.5px;color:${a.colorHex};">${escapeHtml(a.name)}</strong>
                                    <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(a.title)} • ${a.unlocked ? `Cấp ${a.level}/${a.maxLevel}` : 'Chưa mở khóa'}</div>
                                </div>
                            </div>
                            ${a.equipped
                                ? `<span class="tag-pill hv-art-eq-pill" style="margin:0;white-space:nowrap;">✓ Đang dùng</span>`
                                : (a.unlocked
                                    ? `<button type="button" class="btn btn-gold btn-xs btn-form-pick-art" data-artcode="${a.code}">⚔️ Trang bị</button>`
                                    : `<button type="button" class="btn btn-primary btn-xs btn-form-unlock-art" data-artcode="${a.code}">🔓 ${fmtCompact(a.unlockGems)}💎</button>`)}
                        </div>
                        <div class="hv-comic-accent" style="font-size:11px;line-height:1.35;">${escapeHtml(a.description)}</div>
                        <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">✨ ${escapeHtml(a.passiveDesc)}</div>
                    </div>
                `).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseFormArtPick" style="flex:1;">Đóng</button>
            </div>
        `;

        body.querySelectorAll('.btn-form-pick-art').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                const code = btn.dataset.artcode;
                const art = list.find(x => x.code === code);
                try {
                    await GameApi.equipArtifact(code);
                    closeItemSelectModal();
                    showToast(`Đã trang bị Thần Khí [${art?.name || code}] cho đội hình!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        });

        body.querySelectorAll('.btn-form-unlock-art').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                const code = btn.dataset.artcode;
                const art = list.find(x => x.code === code);
                try {
                    await GameApi.unlockArtifact(code);
                    showToast(`Đã mở khóa Thần Khí [${art?.name || code}]!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        });

        const btnClose = document.getElementById('btnCloseFormArtPick');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
    }, ['.hv-talent-slot-list']);

    render();
    modal.style.display = 'flex';
}

function openArtifactUpgradeModal(artifactCode) {
    const render = () => {
        const a = (state.data?.artifacts || []).find(x => x.code === artifactCode);
        if (!a || !a.unlocked) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, breakthroughStones: 0 };
        const isMax = a.level >= a.maxLevel;
        const canUp = !isMax && p.gold >= a.upgradeGoldCost && p.breakthroughStones >= a.upgradeStoneCost;

        openComicUpgradeModal({
            ribbonPrefix: 'Nâng cấp',
            ribbonAccent: 'Thần Khí',
            sectionTitle: 'Cấp Thần Khí',
            currentTier: {
                icon: renderArtifactIcon(a.code, 46),
                bg: `radial-gradient(circle at 50% 42%, #fffbeb 0%, ${a.colorHex} 60%, #1e1b2e 100%)`,
                borderColor: a.colorHex,
                badge: `Lv.${a.level}`,
                title: `${a.name} • Cấp ${a.level}/${a.maxLevel}`,
                desc: a.passiveDesc,
                sub: a.description
            },
            nextTier: !isMax ? {
                icon: renderArtifactIcon(a.code, 46),
                bg: `radial-gradient(circle at 50% 42%, #fffbeb 0%, ${a.colorHex} 60%, #0f172a 100%)`,
                borderColor: '#facc15',
                badge: `Lv.${a.level + 1}`,
                title: `${a.name} • Cấp ${a.level + 1}/${a.maxLevel}`,
                desc: `Tăng thêm +8% hiệu quả kỹ năng & chỉ số bị động toàn đội hình!`
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderItemIcon('STONES', 34),
                    tone: 'purple',
                    name: 'Đá Tiến Bậc',
                    qtyText: `${fmtCompact(p.breakthroughStones)}/${fmtCompact(a.upgradeStoneCost)}`,
                    enough: p.breakthroughStones >= a.upgradeStoneCost
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(a.upgradeGoldCost)}`,
                    enough: p.gold >= a.upgradeGoldCost
                }
            ],
            buttons: [
                {
                    label: 'Đóng',
                    tone: 'green',
                    onClick: closeComicUpgradeModal
                },
                {
                    label: isMax ? 'Đã tối đa' : 'Tăng cấp',
                    tone: 'yellow',
                    disabled: !canUp,
                    onClick: () => withActionLock(async () => {
                        try {
                            await GameApi.upgradeArtifact(a.code);
                            showToast(`Đã nâng cấp ${a.name} lên Lv.${a.level + 1}!`);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

function openViewHeroTalentsPopup(hero) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let viewTab = 'active';
    let catalogCat = 'ALL';

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const slots = latestHero.talents || [];
        const equipped = slots.filter(s => s.equipped);
        const allItems = state.data?.talentItems || [];
        const unequipped = allItems.filter(ti => !ti.equippedHeroId);
        const canMergeAll = unequipped.some(ti => ti.canMerge);
        const catalog = state.data?.talentCatalog || [];
        const filteredCat = catalogCat === 'ALL' ? catalog : catalog.filter(t => t.category === catalogCat);
        const gradeTags = ['I', 'II', 'III', 'IV'];

        titleEl.textContent = `Tổng Quan Thiên Phú • ${latestHero.name}`;
        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:8px;">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${viewTab === 'active' ? ' active' : ''}" data-vtab="active">💠 Đang gắn (${equipped.length}/3)</button>
                    <button type="button" class="hv-tcat-btn${viewTab === 'codex' ? ' active' : ''}" data-vtab="codex">📖 ${catalog.length} Thiên Phú</button>
                </div>
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Túi: <strong>${unequipped.length}</strong></span>
            </div>
            ${viewTab === 'active' ? `
                <div class="hv-talent-slot-list" style="margin-bottom:10px;">
                    ${slots.map(s => {
                        if (!s.unlocked) {
                            return `
                                <div class="hv-talent-detail-box" style="border-left-color:#94a3b8;padding:7px 9px;opacity:0.85;">
                                    <div class="row-between" style="gap:6px;">
                                        <strong class="hv-comic-muted" style="font-size:12px;">🔒 ${escapeHtml(s.slotLabel)}</strong>
                                        <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Mở khóa ở ${s.requiredStars}★</span>
                                    </div>
                                </div>
                            `;
                        }
                        if (!s.equipped) {
                            return `
                                <div class="hv-talent-detail-box" style="border-left-color:#f59e0b;padding:7px 9px;">
                                    <div class="row-between" style="gap:6px;">
                                        <div>
                                            <strong class="hv-comic-title" style="font-size:12px;">➕ ${escapeHtml(s.slotLabel)} • Đang trống</strong>
                                            <div class="hv-comic-muted" style="font-size:10.5px;">Đã mở khóa — gắn Thiên Phú từ túi để kích hoạt.</div>
                                        </div>
                                        <button type="button" class="btn btn-gold btn-xs btn-view-equip-slot" data-slot="${s.slotIndex}">Gắn ngay</button>
                                    </div>
                                </div>
                            `;
                        }
                        return `
                            <div class="hv-talent-detail-box" style="border-left-color:${s.gradeColor};padding:7px 9px;">
                                <div class="row-between" style="gap:6px;margin-bottom:2px;">
                                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderTalentIcon(s.talentCode, s.grade, 22)} ${escapeHtml(s.name)} ${talentRoman(s.grade)} (${escapeHtml(s.gradeLabel)})</strong>
                                    <button type="button" class="btn btn-primary btn-xs btn-view-manage-slot" data-slot="${s.slotIndex}">${s.canMerge ? '⬆️ Nâng cấp' : 'Chi tiết'}</button>
                                </div>
                                <div class="hv-comic-accent" style="font-size:11.5px;">${escapeHtml(s.description)}</div>
                            </div>
                        `;
                    }).join('')}
                </div>
            ` : `
                <div class="hv-talent-cat-filters" style="margin-bottom:8px;">
                    <button type="button" class="hv-tcat-btn${catalogCat === 'ALL' ? ' active' : ''}" data-ccat="ALL">Tất cả (${catalog.length})</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'OFFENSE' ? ' active' : ''}" data-ccat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'DEFENSE' ? ' active' : ''}" data-ccat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'UTILITY' ? ' active' : ''}" data-ccat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <div class="hv-talent-slot-list" style="max-height:290px;overflow-y:auto;margin-bottom:10px;padding-right:2px;">
                    ${filteredCat.map(t => {
                        const bagCnt = unequipped.filter(ti => ti.talentCode === t.code).length;
                        const eqCnt = allItems.filter(ti => ti.equippedHeroId && ti.talentCode === t.code).length;
                        return `
                            <div class="hv-talent-detail-box" style="border-left-color:${t.categoryColor};padding:7px 9px;">
                                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12px;">${renderTalentIcon(t.code, 2, 20)} ${escapeHtml(t.name)} <span class="hv-comic-muted" style="font-weight:700;">(${escapeHtml(t.categoryName)})</span></strong>
                                    <span class="hv-comic-muted" style="font-size:10px;font-weight:800;">Túi: ${bagCnt}${eqCnt > 0 ? ` • Đang gắn: ${eqCnt}` : ''}</span>
                                </div>
                                <div class="hv-talent-tier-list">
                                    ${(t.gradeDescriptions || []).map((desc, idx) => `
                                        <div class="hv-talent-tier-line">
                                            <span class="hv-talent-tier-tag" style="color:${talentGradeColor(idx + 1)};border-color:${talentGradeColor(idx + 1)};">C.${gradeTags[idx]}</span>
                                            <span>${escapeHtml(desc)}</span>
                                        </div>
                                    `).join('')}
                                </div>
                            </div>
                        `;
                    }).join('')}
                </div>
            `}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseViewTalents">Đóng</button>
                <button type="button" class="btn btn-primary btn-sm" id="btnViewGoBagTalents">🎒 Kho Thiên Phú</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnViewMergeAllTalents" ${canMergeAll ? '' : 'disabled'}>⚡ Ghép Nhanh 3→1</button>
            </div>
        `;

        body.querySelectorAll('[data-vtab]').forEach(b => {
            b.onclick = () => { viewTab = b.dataset.vtab || 'active'; render(); };
        });
        body.querySelectorAll('[data-ccat]').forEach(b => {
            b.onclick = () => { catalogCat = b.dataset.ccat || 'ALL'; render(); };
        });
        body.querySelectorAll('.btn-view-equip-slot').forEach(b => {
            b.onclick = () => openTalentPickerPopup(latestHero, Number(b.dataset.slot));
        });
        body.querySelectorAll('.btn-view-manage-slot').forEach(b => {
            b.onclick = () => {
                const sIdx = Number(b.dataset.slot);
                const slot = (latestHero.talents || []).find(x => x.slotIndex === sIdx);
                if (slot && slot.equipped) {
                    closeItemSelectModal();
                    openEquippedTalentDetailPopup(latestHero, slot);
                }
            };
        });
        document.getElementById('btnCloseViewTalents').onclick = closeItemSelectModal;
        document.getElementById('btnViewGoBagTalents').onclick = () => {
            closeItemSelectModal();
            closeHeroModal();
            openInventoryModal('talents');
        };
        const btnMerge = document.getElementById('btnViewMergeAllTalents');
        if (btnMerge) {
            btnMerge.onclick = () => openQuickMergeTalentModal('ALL', () => openViewHeroTalentsPopup(latestHero));
        }
    };
    render();
    modal.style.display = 'flex';
}

const TALENT_MERGE_GOLD = [0, 3000, 8000, 20000];

function simulateQuickUpgradeTarget(target, unequippedItems, gold) {
    const startGrade = Number(target?.grade || 1);
    const maxGrade = Number(target?.maxGrade || 4);
    if (!target || startGrade >= maxGrade) {
        return { canUpgrade: false, targetGrade: startGrade, totalMerges: 0, totalGold: 0 };
    }
    const counts = { 1: 0, 2: 0, 3: 0, 4: 0 };
    for (const ti of (unequippedItems || [])) {
        if (ti.talentCode === target.talentCode && ti.id !== target.id) {
            const g = Math.max(1, Math.min(4, Number(ti.grade || 1)));
            counts[g]++;
        }
    }
    let goldLeft = Number(gold || 0);
    let curGrade = startGrade;
    let totalMerges = 0;
    let totalGold = 0;

    const takeOrSynth = (g, cMap, gRef, mRef) => {
        if (cMap[g] > 0) {
            cMap[g]--;
            return true;
        }
        if (g <= 1) return false;
        const cost = TALENT_MERGE_GOLD[g - 1] || 0;
        if (gRef.v < cost) return false;
        gRef.v -= cost;
        mRef.v += 1;
        for (let i = 0; i < 3; i++) {
            if (!takeOrSynth(g - 1, cMap, gRef, mRef)) return false;
        }
        return true;
    };

    while (curGrade < maxGrade) {
        const directCost = TALENT_MERGE_GOLD[curGrade] || 0;
        if (goldLeft < directCost) break;
        const trialCounts = { ...counts };
        const trialGold = { v: goldLeft - directCost };
        const trialSub = { v: 0 };
        if (takeOrSynth(curGrade, trialCounts, trialGold, trialSub)
            && takeOrSynth(curGrade, trialCounts, trialGold, trialSub)) {
            Object.assign(counts, trialCounts);
            totalGold += (goldLeft - trialGold.v);
            goldLeft = trialGold.v;
            totalMerges += 1 + trialSub.v;
            curGrade++;
        } else {
            break;
        }
    }
    return { canUpgrade: curGrade > startGrade, targetGrade: curGrade, totalMerges, totalGold };
}

function simulateQuickMergeBag(unequippedItems, gold, category = 'ALL', maxTargetGrade = 4) {
    const cap = Math.max(2, Math.min(4, Number(maxTargetGrade || 4)));
    const catalog = state.data?.talentCatalog || [];
    const byCode = new Map();
    for (const ti of (unequippedItems || [])) {
        if (category !== 'ALL' && ti.category !== category) continue;
        if (!byCode.has(ti.talentCode)) {
            byCode.set(ti.talentCode, { sample: ti, counts: { 1: 0, 2: 0, 3: 0, 4: 0 } });
        }
        const g = Math.max(1, Math.min(4, Number(ti.grade || 1)));
        byCode.get(ti.talentCode).counts[g]++;
    }

    let goldLeft = Number(gold || 0);
    let totalMerges = 0;
    let totalGold = 0;
    const producedMap = new Map();

    const orderedCodes = catalog.length > 0
        ? catalog.map(c => c.code).filter(c => byCode.has(c))
        : Array.from(byCode.keys());

    for (let g = 1; g < cap; g++) {
        const cost = TALENT_MERGE_GOLD[g] || 0;
        for (const code of orderedCodes) {
            const entry = byCode.get(code);
            if (!entry) continue;
            while (entry.counts[g] >= 3 && goldLeft >= cost) {
                entry.counts[g] -= 3;
                entry.counts[g + 1] += 1;
                goldLeft -= cost;
                totalGold += cost;
                totalMerges++;
                const pKey = `${code}_${g + 1}`;
                const cur = producedMap.get(pKey) || {
                    talentCode: code,
                    name: entry.sample.name,
                    icon: entry.sample.icon,
                    category: entry.sample.category,
                    grade: g + 1,
                    gradeColor: talentGradeColor(g + 1),
                    count: 0
                };
                cur.count++;
                producedMap.set(pKey, cur);
            }
        }
    }

    // Net outputs (subtract intermediate items consumed by subsequent cascade steps)
    const results = Array.from(producedMap.values()).sort((a, b) =>
        (b.grade - a.grade) || a.name.localeCompare(b.name)
    );
    return { totalMerges, totalGold, results };
}

function openQuickMergeTalentModal(initialCat = 'ALL', onDone = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let activeCat = initialCat || 'ALL';
    let maxTargetGrade = 4;

    const render = () => {
        const p = state.data?.profile || { gold: 0 };
        const unequipped = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId);
        const sim = simulateQuickMergeBag(unequipped, p.gold, activeCat, maxTargetGrade);
        titleEl.textContent = '⚡ Ghép Nhanh Thiên Phú (3→1)';

        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:6px;">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-qmcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-qmcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-qmcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-qmcat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <span class="hv-talent-bal-pill" title="Vàng hiện có">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
            </div>
            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Ghép tối đa tới:</span>
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 2 ? ' active' : ''}" data-qmgrade="2">Cấp II</button>
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 3 ? ' active' : ''}" data-qmgrade="3">Cấp III</button>
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 4 ? ' active' : ''}" data-qmgrade="4">Cấp IV (Siêu)</button>
                </div>
            </div>
            <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:4px;">
                    <strong class="hv-comic-title" style="font-size:12px;">📦 Dự kiến kết quả ghép dây chuyền</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;"><strong>${sim.totalMerges}</strong> lượt • <strong>${fmtCompact(sim.totalGold)}🪙</strong></span>
                </div>
                ${sim.totalMerges === 0
                    ? `<div class="hv-comic-muted" style="font-size:11px;padding:10px 2px;text-align:center;">Chưa có bộ 3 Thiên Phú chưa trang bị nào phù hợp để ghép trong phạm vi đã chọn.</div>`
                    : `<div class="hv-talent-grid" style="max-height:200px;margin-bottom:4px;">
                        ${sim.results.map(r => `
                            <div class="hv-talent-tile" style="--tcat-col:${r.gradeColor};cursor:default;">
                                <span class="hv-talent-tile-grade" style="background:${r.gradeColor};">${talentRoman(r.grade)}</span>
                                <span class="hv-talent-tile-qty">+${r.count}</span>
                                <span class="hv-talent-tile-ico">${renderTalentIcon(r.talentCode, r.grade, 38)}</span>
                                <span class="hv-talent-tile-name">${escapeHtml(r.name)}</span>
                            </div>
                        `).join('')}
                    </div>`
                }
                <div class="hv-comic-muted" style="font-size:10px;">Chỉ ghép vật phẩm chưa trang bị trong túi • Tự động ghép dây chuyền 3→1 theo cấp đã chọn.</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelQuickMerge">${typeof onDone === 'function' ? '← Quay lại' : 'Đóng'}</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecQuickMerge" ${sim.totalMerges > 0 ? '' : 'disabled'}>
                    ⚡ Ghép Nhanh (${sim.totalMerges} lượt)
                </button>
            </div>
        `;

        body.querySelectorAll('[data-qmcat]').forEach(b => {
            b.onclick = () => { activeCat = b.dataset.qmcat || 'ALL'; render(); };
        });
        body.querySelectorAll('[data-qmgrade]').forEach(b => {
            b.onclick = () => { maxTargetGrade = Number(b.dataset.qmgrade || 4); render(); };
        });
        const btnCancel = document.getElementById('btnCancelQuickMerge');
        if (btnCancel) btnCancel.onclick = () => {
            if (typeof onDone === 'function') onDone();
            else closeItemSelectModal();
        };
        const btnExec = document.getElementById('btnExecQuickMerge');
        if (btnExec && sim.totalMerges > 0) {
            btnExec.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.mergeAllTalents({
                        category: activeCat,
                        maxTargetGrade
                    });
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function groupTalentItems(items) {
    const map = new Map();
    for (const ti of items) {
        const key = `${ti.talentCode}_${ti.grade}_${ti.equippedHeroId || 0}`;
        let grp = map.get(key);
        if (!grp) {
            grp = { key, sample: ti, count: 0, ids: [] };
            map.set(key, grp);
        }
        grp.count++;
        grp.ids.push(ti.id);
    }
    return Array.from(map.values()).sort((a, b) =>
        (b.sample.grade - a.sample.grade)
        || ((a.sample.equippedHeroId ? 1 : 0) - (b.sample.equippedHeroId ? 1 : 0))
        || a.sample.name.localeCompare(b.sample.name)
    );
}

function openTalentPickerPopup(hero, slotIndex) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let activeCat = 'ALL';
    let selectedKey = null;

    const render = () => {
        const prevGrid = body.querySelector('.hv-talent-grid');
        const prevGridScroll = prevGrid ? prevGrid.scrollTop : 0;
        const latestHero = findHero(hero.id) || hero;
        const slots = latestHero.talents || [];
        const targetSlot = slots.find(s => s.slotIndex === slotIndex);
        const usedElsewhere = new Set(
            slots.filter(s => s.equipped && s.slotIndex !== slotIndex).map(s => s.talentCode)
        );
        titleEl.textContent = `Chọn Thiên Phú • Ô ${slotIndex + 1} (${latestHero.name})`;

        const allItems = state.data?.talentItems || [];
        const unequipped = allItems.filter(ti => !ti.equippedHeroId);
        const groups = groupTalentItems(unequipped);
        const filtered = activeCat === 'ALL'
            ? groups
            : groups.filter(g => g.sample.category === activeCat);

        if (!filtered.some(g => g.key === selectedKey)) {
            const firstOk = filtered.find(g => !usedElsewhere.has(g.sample.talentCode)) || filtered[0];
            selectedKey = firstOk?.key || null;
        }
        const selGrp = filtered.find(g => g.key === selectedKey) || null;
        const sel = selGrp?.sample || null;
        const isDuplicate = sel ? usedElsewhere.has(sel.talentCode) : true;

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-tcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-tcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-tcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-tcat="UTILITY">✨ Bổ Trợ</button>
                </div>
            </div>
            ${targetSlot?.equipped ? `
                <div class="hv-talent-replace-note">
                    Ô ${slotIndex + 1} đang gắn: <strong>${targetSlot.icon} ${escapeHtml(targetSlot.name)} ${talentRoman(targetSlot.grade)}</strong> • Thay thế sẽ trả vật phẩm cũ về túi miễn phí.
                </div>
            ` : ''}
            ${filtered.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có vật phẩm Thiên Phú rảnh nào trong túi thuộc nhóm này.</div>`
                : `<div class="hv-talent-grid">
                    ${filtered.map(g => {
                        const ti = g.sample;
                        const isSel = selGrp && g.key === selGrp.key;
                        const isUsed = usedElsewhere.has(ti.talentCode);
                        return `
                            <button type="button" class="hv-talent-tile${isSel ? ' selected' : ''}${isUsed ? ' used' : ''}"
                                data-gkey="${g.key}" style="--tcat-col:${ti.gradeColor};">
                                <span class="hv-talent-tile-grade" style="background:${ti.gradeColor};">${talentRoman(ti.grade)}</span>
                                <span class="hv-talent-tile-qty">x${g.count}</span>
                                <span class="hv-talent-tile-ico">${renderTalentIcon(ti.talentCode, ti.grade, 38)}</span>
                                <span class="hv-talent-tile-name">${escapeHtml(ti.name)}</span>
                                ${isUsed ? '<span class="hv-talent-tile-badge">Đã gắn</span>' : ''}
                            </button>
                        `;
                    }).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:13px;">${renderTalentIcon(sel.talentCode, sel.grade, 22)} ${escapeHtml(sel.name)} ${talentRoman(sel.grade)} (${escapeHtml(sel.gradeLabel)})</strong>
                        <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Trong túi: x${selGrp.count}</span>
                    </div>
                    <div class="hv-comic-accent" style="font-size:11.5px;margin-bottom:4px;">${escapeHtml(sel.description)}</div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelTalentPick">Đóng</button>
                        ${targetSlot?.equipped ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipTalentInsidePicker">Tháo</button>` : ''}
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmTalentPick" ${isDuplicate ? 'disabled' : ''}>
                            ${isDuplicate ? 'Đã gắn ở ô khác' : `⚔️ Trang bị (${talentRoman(sel.grade)})`}
                        </button>
                    </div>
                </div>
            ` : `
                <div class="picker-footer">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelTalentPick">Đóng</button>
                    ${targetSlot?.equipped ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipTalentInsidePicker">Tháo</button>` : ''}
                </div>
            `}
        `;

        body.querySelectorAll('.hv-tcat-btn').forEach(btn => {
            btn.onclick = () => { activeCat = btn.dataset.tcat || 'ALL'; render(); };
        });
        body.querySelectorAll('.hv-talent-tile').forEach(tile => {
            tile.onclick = () => { selectedKey = tile.dataset.gkey; render(); };
        });
        const newGrid = body.querySelector('.hv-talent-grid');
        if (newGrid && prevGridScroll > 0) newGrid.scrollTop = prevGridScroll;
        const btnCancel = document.getElementById('btnCancelTalentPick');
        if (btnCancel) btnCancel.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnUnequipTalentInsidePicker');
        if (btnUnequip && targetSlot?.equipped) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipTalent(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${targetSlot.name}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnConfirm = document.getElementById('btnConfirmTalentPick');
        if (btnConfirm && sel && !isDuplicate) {
            btnConfirm.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipTalent(latestHero.id, slotIndex, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị [${sel.name} ${talentRoman(sel.grade)}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openCraftTalentPopup(onReturn = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const catalog = state.data?.talentCatalog || [];

    titleEl.textContent = 'Tiệm Thiên Phú (Đổi Phù Cấp I)';
    let activeCat = 'ALL';
    let selectedCode = catalog[0]?.code || null;

    const render = () => {
        const prevCraftGrid = body.querySelector('.hv-talent-grid');
        const prevCraftScroll = prevCraftGrid ? prevCraftGrid.scrollTop : 0;
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const filtered = activeCat === 'ALL' ? catalog : catalog.filter(t => t.category === activeCat);
        if (!filtered.some(t => t.code === selectedCode) && filtered.length > 0) {
            selectedCode = filtered[0].code;
        }
        const sel = catalog.find(t => t.code === selectedCode) || null;
        const ownedLv1 = sel ? (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId && ti.talentCode === sel.code && ti.grade === 1).length : 0;
        const canCraft1 = sel && p.gold >= sel.learnGoldCost && p.talentEssence >= sel.learnEssenceCost;
        const canCraft3 = sel && p.gold >= sel.learnGoldCost * 3 && p.talentEssence >= sel.learnEssenceCost * 3;
        const gradeLabels = ['Cấp I (Sơ)', 'Cấp II (Trung)', 'Cấp III (Cao)', 'Cấp IV (Siêu)'];
        const gradeColors = ['#4ade80', '#38bdf8', '#c084fc', '#facc15'];

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-tcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-tcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-tcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-tcat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <div style="display:flex;gap:4px;align-items:center;">
                    <span class="hv-talent-bal-pill" title="Tinh Hoa Thiên Phú">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
                    <span class="hv-talent-bal-pill" title="Vàng hiện có">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-grid">
                ${filtered.map(t => {
                    const isSel = sel && t.code === sel.code;
                    const cnt = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId && ti.talentCode === t.code).length;
                    return `
                        <button type="button" class="hv-talent-tile${isSel ? ' selected' : ''}" data-tcode="${t.code}" style="--tcat-col:${t.categoryColor};">
                            ${cnt > 0 ? `<span class="hv-talent-tile-qty">Kho:${cnt}</span>` : ''}
                            <span class="hv-talent-tile-ico">${renderTalentIcon(t.code, 1, 38)}</span>
                            <span class="hv-talent-tile-name">${escapeHtml(t.name)}</span>
                        </button>
                    `;
                }).join('')}
            </div>
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.categoryColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:13px;">${renderTalentIcon(sel.code, 1, 22)} ${escapeHtml(sel.name)} (Cấp I)</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">Túi Cấp I: <strong>x${ownedLv1}</strong></span>
                    </div>
                    <div class="hv-talent-tier-list">
                        ${(sel.gradeDescriptions || []).map((desc, idx) => `
                            <div class="hv-talent-tier-line">
                                <span class="hv-talent-tier-tag" style="color:${gradeColors[idx]};border-color:${gradeColors[idx]};">${gradeLabels[idx]}</span>
                                <span>${escapeHtml(desc)}</span>
                            </div>
                        `).join('')}
                    </div>
                    <div class="hv-comic-muted" style="font-size:10.5px;margin-top:5px;">
                        Giá mỗi phù Cấp I: <strong>${sel.learnEssenceCost}💠 + ${fmtCompact(sel.learnGoldCost)}🪙</strong> (x3: <strong>${sel.learnEssenceCost * 3}💠 + ${fmtCompact(sel.learnGoldCost * 3)}🪙</strong>)
                    </div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-xs" id="btnCloseCraftTalent">${typeof onReturn === 'function' ? '← Quay lại' : 'Đóng'}</button>
                        <button type="button" class="btn btn-primary btn-xs" id="btnCraftQuickMerge">⚡ Ghép Nhanh</button>
                        <button type="button" class="btn btn-primary btn-xs" id="btnCraftTalent1" ${canCraft1 ? '' : 'disabled'}>Đổi x1</button>
                        <button type="button" class="btn btn-gold btn-xs" id="btnCraftTalent3" ${canCraft3 ? '' : 'disabled'}>Đổi x3</button>
                    </div>
                </div>
            ` : ''}
        `;

        body.querySelectorAll('.hv-tcat-btn').forEach(b => { b.onclick = () => { activeCat = b.dataset.tcat || 'ALL'; render(); }; });
        body.querySelectorAll('.hv-talent-tile').forEach(b => { b.onclick = () => { selectedCode = b.dataset.tcode; render(); }; });
        const newCraftGrid = body.querySelector('.hv-talent-grid');
        if (newCraftGrid && prevCraftScroll > 0) newCraftGrid.scrollTop = prevCraftScroll;
        const btnClose = document.getElementById('btnCloseCraftTalent');
        if (btnClose) btnClose.onclick = () => {
            if (typeof onReturn === 'function') onReturn();
            else closeItemSelectModal();
        };
        const doCraft = (qty) => withActionLock(async () => {
            try {
                await GameApi.craftTalentItems(sel.code, qty);
                showToast(`Đã đổi x${qty} [${sel.name} - Cấp I] vào kho Thiên Phú!`);
                await refreshState();
                render();
            } catch (e) { showToast(e.message, true); }
        });
        const b1 = document.getElementById('btnCraftTalent1');
        if (b1 && sel) b1.onclick = () => doCraft(1);
        const b3 = document.getElementById('btnCraftTalent3');
        if (b3 && sel) b3.onclick = () => doCraft(3);
        const bQm = document.getElementById('btnCraftQuickMerge');
        if (bQm) bQm.onclick = () => openQuickMergeTalentModal(activeCat, () => openCraftTalentPopup(onReturn));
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
        .filter(eq => eq.slotType === slotType && !eq.equippedHeroId)
        .sort((a, b) =>
            (b.maxEnhanceLevel - a.maxEnhanceLevel)
            || (b.enhanceLevel - a.enhanceLevel)
            || (a.id - b.id)
        );

    let selectedEqId = candidates[0]?.id ?? null;
    const render = () => {
        const curHtml = currentInSlot ? `
            <div class="row-between hv-talent-replace-note" style="margin-bottom:8px;font-size:11px;">
                <span>Đang mặc: <strong>[${currentInSlot.gradeName}] +${currentInSlot.enhanceLevel}</strong> • ${formatEqStats(currentInSlot)}</span>
                <button type="button" class="btn btn-danger btn-xs" id="btnPopupUnequipSlot">Tháo</button>
            </div>
        ` : '';

        const sel = candidates.find(c => c.id === selectedEqId) || null;
        const gridHtml = candidates.length === 0
            ? '<div class="card hv-comic-muted" style="text-align:center;font-size:12px;">Không còn trang bị chưa mặc cùng loại trong túi.</div>'
            : `<div class="equip-tile-grid">${candidates.map(eq => {
                const isSel = sel && eq.id === sel.id;
                return `
                    <button type="button" class="equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                        style="border-color:${isSel ? '#ea580c' : eq.gradeColor};">
                        <span class="equip-tile-lv">+${eq.enhanceLevel}</span>
                        <span class="equip-tile-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 40)}</span>
                        <span class="equip-tile-name" style="color:${eq.gradeColor};">${eq.gradeName}</span>
                    </button>
                `;
            }).join('')}</div>`;

        const detailHtml = sel ? `
            <div class="equip-detail-panel" style="border-left-color:${sel.gradeColor};">
                <div class="equip-head">
                    <div>
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderEquipIcon(sel.slotType, sel.setType, sel.grade, 24)} ${sel.slotName} [${sel.gradeName}] +${sel.enhanceLevel}/${sel.maxEnhanceLevel}</strong>
                        <div class="hv-comic-accent" style="font-size:11px;margin-top:2px;">${sel.setName} • ${formatEqStats(sel)}</div>
                    </div>
                </div>
                <div class="picker-footer" style="margin-top:6px;">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelGearPick">Đóng</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnConfirmGearPick">⚔️ Mặc Trang Bị Này</button>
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
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;font-weight:800;color:${isCur ? '#15803d' : '#b45309'};">${isCur ? 'Đang mặc' : `⚔️ ${fmtCompact(h.stats.combatPower)}`}</div>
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

function renderInventoryEquipmentTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị trang bị CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const all = (state.data?.equipments || []).filter(eq => !eq.equippedHeroId);
    const sorted = [...all].sort((a, b) =>
        (b.maxEnhanceLevel - a.maxEnhanceLevel)
        || (b.enhanceLevel - a.enhanceLevel)
        || (a.id - b.id)
    );
    const items = sorted.filter(eq => state.equipSlotFilter === 'ALL' || eq.slotType === state.equipSlotFilter);
    if (!items.some(eq => eq.id === state.selectedEquipId)) {
        state.selectedEquipId = null;
    }

    const filterChips = [
        { slot: 'ALL', label: 'Tất cả' },
        { slot: 'WEAPON', label: '⚔️ Vũ Khí' },
        { slot: 'ARMOR', label: '🛡️ Giáp' },
        { slot: 'BOOTS', label: '👢 Giày' },
        { slot: 'ACCESSORY', label: '💍 Phụ Kiện' }
    ].map(c => `<button type="button" class="chip hv-bag-chip${state.equipSlotFilter === c.slot ? ' active' : ''}" data-slot="${c.slot}">${c.label}</button>`).join('');

    const gridHtml = items.length === 0
        ? '<div class="hv-bag-empty">Không có trang bị chưa mặc nào trong túi. Tháo trang bị từ tướng hoặc vượt ải để nhận thêm!</div>'
        : `<div class="hv-bag-grid-5col">${items.map(eq => {
            const isSel = state.selectedEquipId === eq.id;
            return `
                <button type="button" class="hv-bag-tile equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                    style="--tile-tone:${eq.gradeColor};"
                    title="${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}">
                    <span class="hv-bag-lv">+${eq.enhanceLevel}</span>
                    ${eq.canForge ? '<span class="hv-bag-forge" title="Đủ phôi Rèn nâng phẩm">🔨</span>' : ''}
                    <span class="hv-bag-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 44)}</span>
                    <span class="hv-bag-qty">${eq.gradeName}</span>
                </button>
            `;
        }).join('')}</div>`;

    body.innerHTML = `
        <div class="hv-bag-filter-row" id="invEquipSlotFilters">${filterChips}</div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">${gridHtml}</div>
        </div>
    `;

    body.querySelectorAll('#invEquipSlotFilters .chip').forEach(chip => {
        chip.onclick = () => {
            state.equipSlotFilter = chip.dataset.slot;
            renderInventoryEquipmentTab(body, true);
        };
    });

    body.querySelectorAll('.equip-tile').forEach(tile => {
        tile.onclick = () => {
            const eqId = Number(tile.dataset.eqid);
            state.selectedEquipId = eqId;
            renderInventoryEquipmentTab(body);
            openEquipmentUpgradeModal(eqId, null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
}

function renderInventoryTalentsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị vật phẩm Thiên Phú CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allItems = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId);
    const p = state.data?.profile || { gold: 0, talentEssence: 0 };
    const filter = state.invTalentCatFilter || 'ALL';
    const groups = groupTalentItems(allItems);
    const filtered = filter === 'ALL' ? groups : groups.filter(g => g.sample.category === filter);
    const quickSim = simulateQuickMergeBag(allItems, p.gold || 0, filter, 4);

    if (!filtered.some(g => g.key === state.selectedInvTalentKey)) {
        state.selectedInvTalentKey = null;
    }

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;gap:5px;">
            <div style="display:flex;gap:4px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-tinvcat="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'OFFENSE' ? ' active' : ''}" data-tinvcat="OFFENSE">⚔️ Công</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'DEFENSE' ? ' active' : ''}" data-tinvcat="DEFENSE">🛡️ Thủ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'UTILITY' ? ' active' : ''}" data-tinvcat="UTILITY">✨ Bổ Trợ</button>
            </div>
            <div style="display:flex;gap:4px;align-items:center;width:100%;">
                <button type="button" class="btn btn-gold btn-xs" id="btnBagMergeAllTalents" style="flex:1;">⚡ Ghép Nhanh${quickSim.totalMerges > 0 ? ` (${quickSim.totalMerges} lượt)` : ''}</button>
                <button type="button" class="btn btn-primary btn-xs" id="btnBagCraftTalent" style="flex:1;">✨ Tiệm B.1 (${fmtCompact(p.talentEssence || 0)}💠)</button>
            </div>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có vật phẩm Thiên Phú chưa trang bị nào trong nhóm này.</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(g => {
                            const ti = g.sample;
                            const isSel = state.selectedInvTalentKey === g.key;
                            return `
                                <button type="button" class="hv-bag-tile inv-talent-tile${isSel ? ' selected' : ''}" data-tgkey="${g.key}" data-tid="${ti.id}"
                                    style="--tile-tone:${ti.gradeColor};"
                                    title="${escapeHtml(ti.name)} ${talentRoman(ti.grade)} • x${g.count}">
                                    ${ti.canMerge ? '<span class="hv-bag-ribbon" style="background:#eab308;color:#1f0d00;">Ghép!</span>' : ''}
                                    <span class="hv-bag-tl-badge" style="background:${ti.gradeColor};">${talentRoman(ti.grade)}</span>
                                    <span class="hv-bag-ico">${renderTalentIcon(ti.talentCode, ti.grade, 44)}</span>
                                    <span class="hv-bag-qty">x${g.count}</span>
                                </button>
                            `;
                        }).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-tinvcat]').forEach(btn => {
        btn.onclick = () => {
            state.invTalentCatFilter = btn.dataset.tinvcat || 'ALL';
            renderInventoryTalentsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-talent-tile').forEach(tile => {
        tile.onclick = () => {
            state.selectedInvTalentKey = tile.dataset.tgkey;
            const tid = Number(tile.dataset.tid);
            renderInventoryTalentsTab(body);
            openBagTalentUpgradeModal(tid);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnMergeAll = document.getElementById('btnBagMergeAllTalents');
    if (btnMergeAll) {
        btnMergeAll.onclick = () => openQuickMergeTalentModal(filter, () => {
            closeItemSelectModal();
            renderInventoryModal();
        });
    }
    const btnCraft = document.getElementById('btnBagCraftTalent');
    if (btnCraft) btnCraft.onclick = () => openCraftTalentPopup();
}

const SIGIL_TYPE_CATALOG = [
    { code: 'LIFE', name: 'Ấn Sinh Mệnh', icon: '❤️', color: '#22c55e', desc: 'Tăng mạnh HP% & HP cố định' },
    { code: 'ATTACK', name: 'Ấn Công Kích', icon: '⚔️', color: '#ef4444', desc: 'Tăng mạnh Công% & Công cố định' },
    { code: 'SPEED', name: 'Ấn Tốc Độ', icon: '⚡', color: '#38bdf8', desc: 'Tăng Tốc Độ & HP%' },
    { code: 'CRIT', name: 'Ấn Bạo Kích', icon: '💥', color: '#f59e0b', desc: 'Tăng Bạo kích% & ST Bạo kích%' },
    { code: 'GUARD', name: 'Ấn Thủ Hộ', icon: '🛡️', color: '#60a5fa', desc: 'Tăng Thủ% & Miễn Thương%' },
    { code: 'CONTROL', name: 'Ấn Khống Chế', icon: '🔮', color: '#a855f7', desc: 'Tăng CX Hiệu ứng & Kháng Hiệu ứng' }
];

const SIGIL_CRAFT_GRADES = [
    { code: 'GREEN', label: 'Lục', color: '#4ade80', gold: 3000, essence: 30, desc: '1 kỹ năng Cấp I' },
    { code: 'BLUE', label: 'Lam', color: '#38bdf8', gold: 8000, essence: 80, desc: '1 kỹ năng Cấp I–II' },
    { code: 'PURPLE', label: 'Tím', color: '#c084fc', gold: 20000, essence: 200, desc: '1 kỹ năng Cấp II' }
];

function openSigilDetailModal(sigilId, ownerHero = null, slotIndex = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const sg = (state.data?.sigils || []).find(x => x.id === sigilId);
        if (!sg) {
            closeItemSelectModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const latestHero = ownerHero ? (findHero(ownerHero.id) || ownerHero) : null;
        const isHeroEquipContext = Boolean(latestHero && slotIndex !== null);
        const isMaxGrade = !sg.nextGradeName;

        titleEl.textContent = sg.typeName;
        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:${sg.gradeColor};margin-bottom:8px;">
                <div style="display:flex;align-items:center;gap:10px;">
                    <span class="hv-rune-hex" style="--sigil-col:${sg.gradeColor};width:46px;height:46px;flex-shrink:0;">${renderSigilIcon(sg.sigilType, sg.grade, 46)}</span>
                    <div style="min-width:0;">
                        <strong class="hv-comic-title" style="font-size:14px;">${escapeHtml(sg.typeName)}</strong>
                        <div class="hv-comic-accent" style="font-size:12px;font-weight:900;margin-top:2px;">${escapeHtml(sg.statSummary)}</div>
                    </div>
                </div>
            </div>

            <div class="hv-upg-sec-head" style="margin:6px 0 5px;">Kỹ năng Ấn Ký</div>
            <div class="hv-sigil-skill-card" style="border-left-color:${sg.skill1GradeColor};">
                <div class="hv-sigil-skill-head">
                    <span class="hv-inline-ico-title">${renderTalentIcon(sg.skill1Code, sg.skill1Grade, 26)} ${escapeHtml(sg.skill1Name)} ${talentRoman(sg.skill1Grade)}</span>
                </div>
                <div class="hv-sigil-skill-desc">${escapeHtml(sg.skill1Desc)}</div>
            </div>
            ${sg.skill2Code ? `
                <div class="hv-sigil-skill-card" style="border-left-color:${sg.skill2GradeColor};">
                    <div class="hv-sigil-skill-head">
                        <span class="hv-inline-ico-title">${renderTalentIcon(sg.skill2Code, sg.skill2Grade, 26)} ${escapeHtml(sg.skill2Name)} ${talentRoman(sg.skill2Grade)}</span>
                    </div>
                    <div class="hv-sigil-skill-desc">${escapeHtml(sg.skill2Desc)}</div>
                </div>
            ` : ''}

            ${!isHeroEquipContext && !isMaxGrade ? `
                <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                    <div class="row-between" style="gap:6px;">
                        <strong class="hv-comic-title" style="font-size:11.5px;">⬆️ Hợp Thành → ${escapeHtml(sg.nextGradeName)}</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">Phôi cùng loại: ${sg.availableFodderCount}/${sg.requiredFodderCount} • ${fmtCompact(sg.synthesizeGoldCost)}🪙</span>
                    </div>
                </div>
            ` : ''}

            <div class="picker-footer">
                ${isHeroEquipContext ? `
                    <button type="button" class="btn btn-secondary btn-sm" id="btnSigilClose">Đóng</button>
                    <button type="button" class="btn btn-danger btn-sm" id="btnSigilUnequip">Tháo</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnSigilSwap">🔄 Thay đổi</button>
                ` : `
                    <button type="button" class="btn btn-secondary btn-sm" id="btnSigilClose">Đóng</button>
                    <button type="button" class="btn btn-primary btn-sm" id="btnSigilReforge">Đúc Lại${sg.pendingReforge ? ' •' : ''}</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnSigilSynth" ${sg.canSynthesize ? '' : 'disabled'}>${isMaxGrade ? 'Tối đa' : `Hợp (${sg.nextGradeName})`}</button>
                `}
            </div>
        `;

        const btnClose = document.getElementById('btnSigilClose');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnSigilUnequip');
        if (btnUnequip && latestHero) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipSigil(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${sg.typeName}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSwap = document.getElementById('btnSigilSwap');
        if (btnSwap && latestHero) {
            btnSwap.onclick = () => openSigilPickerPopup(latestHero, slotIndex);
        }
        const btnReforge = document.getElementById('btnSigilReforge');
        if (btnReforge) {
            btnReforge.onclick = () => {
                closeItemSelectModal();
                openSigilReforgeModal(sg.id);
            };
        }
        const btnSynth = document.getElementById('btnSigilSynth');
        if (btnSynth && sg.canSynthesize) {
            btnSynth.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.synthesizeSigil(sg.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function sigilGradeRoman(tier) {
    return ['I', 'II', 'III', 'IV', 'V'][Math.max(0, Math.min(4, Number(tier || 1) - 1))];
}

function openSigilReforgeModal(sigilId) {
    const backdrop = document.getElementById('hvUpgradeModal');
    if (!backdrop) return;

    let luckyMode = false;
    let showHelp = false;
    let showLuckyHelp = false;
    let showSkillCodex = false;

    const renderSkillRow = (skillCode, name, grade, desc) => `
        <div class="hv-sref-skill-item">
            <div class="hv-sref-skill-ico">${renderTalentIcon(skillCode, grade, 34)}</div>
            <div class="hv-sref-skill-txt">
                <div class="hv-sref-skill-name">${escapeHtml(name)} ${talentRoman(grade)}</div>
                <div class="hv-sref-skill-desc">${escapeHtml(desc)}</div>
            </div>
        </div>
    `;

    const renderStatRows = (lines) => (lines || []).map(st => `
        <div class="hv-sref-stat-row">
            <span class="hv-sref-stat-badge">${st.icon}</span>
            <span>${escapeHtml(st.label)}: ${escapeHtml(st.value)}</span>
        </div>
    `).join('');

    const render = () => {
        const sg = (state.data?.sigils || []).find(x => x.id === sigilId);
        if (!sg) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const mult = luckyMode ? 2 : 1;
        const essNeed = (sg.reforgeEssenceCost || 0) * mult;
        const goldNeed = (sg.reforgeGoldCost || 0) * mult;
        const enoughEss = (p.talentEssence || 0) >= essNeed;
        const enoughGold = (p.gold || 0) >= goldNeed;
        const canRoll = enoughEss && enoughGold;
        const pity = sg.reforgePity || 0;
        const pityMax = sg.reforgePityMax || 25;
        const pityRemain = Math.max(1, pityMax - pity);
        const pityPct = Math.min(100, Math.round((pity / pityMax) * 100));
        const pend = sg.pendingReforge || null;
        const catalog = state.data?.talentCatalog || [];

        backdrop.innerHTML = `
            <div class="hv-upg-wrap">
                <div class="hv-upg-card hv-sref-card">
                    <div class="hv-upg-ribbon">
                        <span class="hv-upg-ribbon-pre">Đúc Lại</span>
                        <span class="hv-upg-ribbon-acc">Ấn Ký</span>
                    </div>
                    <div class="hv-upg-yellow-strip"></div>
                    <button type="button" class="hv-sref-help-btn" id="btnSrefHelp" title="Quy tắc Đúc Lại Ấn Ký">?</button>

                    <div class="hv-upg-body" style="padding:18px 10px 12px;">
                        ${showHelp ? `
                            <div class="hv-sref-help-pop">
                                <strong>🔮 Quy tắc Đúc Lại Ấn Ký:</strong> Đúc lại sẽ lắc ngẫu nhiên <strong>Thuộc tính cơ bản</strong> và <strong>Kỹ năng Ấn Ký</strong> sang cột <em>Sau khi đúc lại</em>. Thuộc tính cũ vẫn được giữ nguyên cho đến khi bạn bấm <strong>Lưu</strong>. Đạt đủ <strong>${pityMax} lần</strong> chắc chắn xuất hiện kỹ năng bậc cao nhất!
                            </div>
                        ` : ''}

                        <div class="hv-sref-hero-area">
                            <div class="hv-sref-diamonds" aria-hidden="true">
                                <span></span><span class="mid"></span><span></span>
                            </div>
                            <div class="hv-sref-emblem-box" style="border-color:${sg.gradeColor};">
                                <span class="hv-rune-hex" style="--sigil-col:${sg.gradeColor};width:50px;height:50px;">${renderSigilIcon(sg.sigilType, sg.grade, 48)}</span>
                            </div>
                            <div class="hv-sref-plate">
                                <span>Ấn Ký ${sigilGradeRoman(sg.gradeTier)}</span>
                            </div>
                        </div>

                        <div class="hv-sref-col-labels">
                            <span>Trước khi đúc lại</span>
                            <span></span>
                            <span>Sau khi đúc lại</span>
                        </div>

                        <div class="hv-sref-compare">
                            <div class="hv-sref-col">
                                <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                <div class="hv-sref-stat-list">${renderStatRows(sg.statLines)}</div>
                                <div class="hv-sref-sec-hdr">Kỹ năng Ấn Ký</div>
                                <div class="hv-sref-skill-list">
                                    ${renderSkillRow(sg.skill1Code, sg.skill1Name, sg.skill1Grade, sg.skill1Desc)}
                                    ${sg.skill2Code ? renderSkillRow(sg.skill2Code, sg.skill2Name, sg.skill2Grade, sg.skill2Desc) : ''}
                                </div>
                            </div>

                            <div class="hv-sref-arrow-mid" aria-hidden="true">»</div>

                            <div class="hv-sref-col">
                                ${pend ? `
                                    <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                    <div class="hv-sref-stat-list">${renderStatRows(pend.statLines)}</div>
                                    <div class="hv-sref-sec-hdr">Kỹ năng Ấn Ký</div>
                                    <div class="hv-sref-skill-list">
                                        ${renderSkillRow(pend.skill1Code, pend.skill1Name, pend.skill1Grade, pend.skill1Desc)}
                                        ${pend.skill2Code ? renderSkillRow(pend.skill2Code, pend.skill2Name, pend.skill2Grade, pend.skill2Desc) : ''}
                                    </div>
                                ` : `
                                    <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                    <div class="hv-sref-empty-right">
                                        <span style="font-size:22px;">🔮</span>
                                        <span>Chạm <strong>Đúc lại</strong> để xem trước thuộc tính &amp; kỹ năng mới</span>
                                    </div>
                                `}
                            </div>
                        </div>

                        <div class="hv-sref-footer-zone">
                            <div class="hv-sref-pity-text">
                                Đúc lại ${pityRemain} lần sẽ xuất hiện kỹ năng hiếm
                                <button type="button" class="hv-sref-view-link" id="btnSrefViewSkills">Xem kỹ năng</button>
                            </div>

                            ${showSkillCodex ? `
                                <div class="hv-sref-codex-box">
                                    ${catalog.map(t => `
                                        <div class="hv-sref-codex-item">
                                            ${t.icon} <strong>${escapeHtml(t.name)}</strong>: ${escapeHtml((t.gradeDescriptions || [])[Math.max(0, Math.min(3, (sg.gradeTier >= 5 ? 3 : sg.gradeTier - 1)))] || t.summary)}
                                        </div>
                                    `).join('')}
                                </div>
                            ` : ''}

                            <div class="hv-sref-cost-row">
                                <div class="hv-sref-cost-pill${enoughEss ? '' : ' lack'}" title="Tinh Hoa Thiên Phú: hiện có / yêu cầu">
                                    <span>💠</span>
                                    <span>${fmtCompact(p.talentEssence || 0)}/${fmtCompact(essNeed)}</span>
                                </div>
                                <div class="hv-sref-cost-pill${enoughGold ? '' : ' lack'}" title="Vàng: hiện có / yêu cầu">
                                    <span>🪙</span>
                                    <span>${fmtCompact(p.gold || 0)}/${fmtCompact(goldNeed)}</span>
                                </div>
                            </div>

                            <div class="hv-sref-pity-bar" title="Tiến độ bảo hiểm kỹ năng hiếm: ${pity}/${pityMax}">
                                <div class="hv-sref-pity-fill" style="width:${pityPct}%;"></div>
                                <span class="hv-sref-pity-num">${pity}/${pityMax}</span>
                            </div>

                            <div class="hv-sref-btn-row">
                                <button type="button" class="hv-upg-btn green" id="btnSrefRoll" ${canRoll ? '' : 'disabled'}>Đúc lại</button>
                                <button type="button" class="hv-upg-btn green" id="btnSrefSave" ${pend ? '' : 'disabled'}>Lưu</button>
                            </div>

                            <div class="hv-sref-lucky-row">
                                <label style="display:inline-flex;align-items:center;gap:6px;cursor:pointer;">
                                    <input type="checkbox" id="chkSrefLucky" ${luckyMode ? 'checked' : ''}>
                                    <span>Đúc Lại May Mắn</span>
                                </label>
                                <button type="button" class="hv-sref-lucky-q" id="btnSrefLuckyHelp" title="Thông tin Đúc Lại May Mắn">?</button>
                            </div>

                            ${showLuckyHelp ? `
                                <div class="hv-sref-help-pop" style="margin-top:6px;margin-bottom:0;">
                                    <strong>🍀 Đúc Lại May Mắn:</strong> Tốn <strong>×2</strong> Tinh Hoa &amp; Vàng nhưng tăng mạnh tỷ lệ xuất hiện kỹ năng bậc cao nhất (<strong>80%</strong>) và cộng <strong>+2 điểm</strong> tiến độ bảo hiểm mỗi lần đúc!
                                </div>
                            ` : ''}
                        </div>
                    </div>
                </div>
                <div class="hv-upg-hint">Nhấp vào chỗ trống để đóng</div>
            </div>
        `;

        backdrop.onclick = (e) => {
            if (e.target === backdrop || e.target.classList.contains('hv-upg-wrap') || e.target.classList.contains('hv-upg-hint')) {
                closeComicUpgradeModal();
            }
        };
        document.getElementById('btnSrefHelp').onclick = () => { showHelp = !showHelp; render(); };
        document.getElementById('btnSrefLuckyHelp').onclick = () => { showLuckyHelp = !showLuckyHelp; render(); };
        document.getElementById('btnSrefViewSkills').onclick = () => { showSkillCodex = !showSkillCodex; render(); };
        document.getElementById('chkSrefLucky').onchange = (e) => { luckyMode = Boolean(e.target.checked); render(); };

        const btnRoll = document.getElementById('btnSrefRoll');
        if (btnRoll && canRoll) {
            btnRoll.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.reforgeSigil(sg.id, luckyMode);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSave = document.getElementById('btnSrefSave');
        if (btnSave && pend) {
            btnSave.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.saveSigilReforge(sg.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    backdrop.style.display = 'flex';
}

function openSigilPickerPopup(hero, slotIndex) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let gradeFilter = 'ALL';
    let selectedId = null;

    const render = () => {
        const prevGrid = body.querySelector('.hv-talent-grid');
        const prevScroll = prevGrid ? prevGrid.scrollTop : 0;
        const latestHero = findHero(hero.id) || hero;
        const equippedSigil = (latestHero.sigils || []).find(s => s.slotIndex === slotIndex) || null;
        const unequipped = (state.data?.sigils || [])
            .filter(sg => !sg.equippedHeroId)
            .sort((a, b) => (b.gradeTier - a.gradeTier) || a.typeName.localeCompare(b.typeName));
        const filtered = gradeFilter === 'ALL' ? unequipped : unequipped.filter(sg => sg.grade === gradeFilter);
        if (!filtered.some(sg => sg.id === selectedId)) {
            selectedId = filtered[0]?.id || null;
        }
        const sel = filtered.find(sg => sg.id === selectedId) || null;
        titleEl.textContent = `Chọn Ấn Ký • Ô ${slotIndex + 1} (${latestHero.name})`;

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'ALL' ? ' active' : ''}" data-sgf="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'GOLD' ? ' active' : ''}" data-sgf="GOLD">Vàng</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'RED' ? ' active' : ''}" data-sgf="RED">Đỏ</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'PURPLE' ? ' active' : ''}" data-sgf="PURPLE">Tím</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'BLUE' ? ' active' : ''}" data-sgf="BLUE">Lam</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'GREEN' ? ' active' : ''}" data-sgf="GREEN">Lục</button>
                </div>
            </div>
            ${filtered.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có Ấn Ký rảnh nào trong túi.</div>`
                : `<div class="hv-talent-grid">
                    ${filtered.map(sg => `
                        <button type="button" class="hv-talent-tile${sel && sg.id === sel.id ? ' selected' : ''}" data-sgid="${sg.id}" style="--tcat-col:${sg.gradeColor};">
                            <span class="hv-talent-tile-ico">${renderSigilIcon(sg.sigilType, sg.grade, 42)}</span>
                            <span class="hv-talent-tile-name">${escapeHtml(sg.typeName.replace('Ấn ', ''))}</span>
                        </button>
                    `).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderSigilIcon(sel.sigilType, sel.grade, 24)} ${escapeHtml(sel.typeName)}</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">${escapeHtml(sel.statSummary)}</span>
                    </div>
                    <div class="hv-comic-accent hv-inline-ico-title" style="font-size:11px;margin-top:2px;">${renderTalentIcon(sel.skill1Code, sel.skill1Grade, 18)} <span><strong>${escapeHtml(sel.skill1Name)} ${talentRoman(sel.skill1Grade)}:</strong> ${escapeHtml(sel.skill1Desc)}</span></div>
                    ${sel.skill2Code ? `<div class="hv-comic-accent hv-inline-ico-title" style="font-size:11px;margin-top:3px;">${renderTalentIcon(sel.skill2Code, sel.skill2Grade, 18)} <span><strong>${escapeHtml(sel.skill2Name)} ${talentRoman(sel.skill2Grade)}:</strong> ${escapeHtml(sel.skill2Desc)}</span></div>` : ''}
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelSigilPick">Đóng</button>
                        ${equippedSigil ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipSigilInsidePicker">Tháo</button>` : ''}
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmSigilPick">${equippedSigil ? '🔄 Thay đổi' : '⚔️ Trang bị'}</button>
                    </div>
                </div>
            ` : `
                <div class="picker-footer">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelSigilPick">Đóng</button>
                    ${equippedSigil ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipSigilInsidePicker">Tháo</button>` : ''}
                </div>
            `}
        `;

        body.querySelectorAll('[data-sgf]').forEach(b => { b.onclick = () => { gradeFilter = b.dataset.sgf || 'ALL'; render(); }; });
        body.querySelectorAll('[data-sgid]').forEach(b => { b.onclick = () => { selectedId = Number(b.dataset.sgid); render(); }; });
        const newGrid = body.querySelector('.hv-talent-grid');
        if (newGrid && prevScroll > 0) newGrid.scrollTop = prevScroll;

        const btnCancel = document.getElementById('btnCancelSigilPick');
        if (btnCancel) btnCancel.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnUnequipSigilInsidePicker');
        if (btnUnequip && equippedSigil) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipSigil(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${equippedSigil.typeName}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnConfirm = document.getElementById('btnConfirmSigilPick');
        if (btnConfirm && sel) {
            btnConfirm.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipSigil(latestHero.id, slotIndex, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị [${sel.typeName} - ${sel.gradeName}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openCraftSigilPopup(onReturn = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let selectedType = 'ATTACK';
    let selectedGrade = 'BLUE';

    const render = () => {
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const typeObj = SIGIL_TYPE_CATALOG.find(t => t.code === selectedType) || SIGIL_TYPE_CATALOG[0];
        const gradeObj = SIGIL_CRAFT_GRADES.find(g => g.code === selectedGrade) || SIGIL_CRAFT_GRADES[1];
        const canCraft = p.gold >= gradeObj.gold && p.talentEssence >= gradeObj.essence;

        titleEl.textContent = '🔮 Tiệm Đúc Ấn Ký';
        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:6px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn Loại Ấn Ký:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-grid" style="grid-template-columns:repeat(3,1fr);max-height:160px;">
                ${SIGIL_TYPE_CATALOG.map(t => `
                    <button type="button" class="hv-talent-tile${t.code === selectedType ? ' selected' : ''}" data-cstype="${t.code}" style="--tcat-col:${t.color};">
                        <span class="hv-talent-tile-ico">${renderSigilIcon(t.code, selectedGrade, 40)}</span>
                        <span class="hv-talent-tile-name">${escapeHtml(t.name)}</span>
                    </button>
                `).join('')}
            </div>
            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Phẩm chất đúc:</span>
                <div class="hv-talent-cat-filters">
                    ${SIGIL_CRAFT_GRADES.map(g => `
                        <button type="button" class="hv-tcat-btn${g.code === selectedGrade ? ' active' : ''}" data-csgrade="${g.code}">${g.label}</button>
                    `).join('')}
                </div>
            </div>
            <div class="hv-talent-detail-box" style="border-left-color:${gradeObj.color};margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderSigilIcon(typeObj.code, selectedGrade, 24)} ${escapeHtml(typeObj.name)} [${gradeObj.label}]</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${gradeObj.essence}💠 + ${fmtCompact(gradeObj.gold)}🪙</span>
                </div>
                <div class="hv-comic-accent" style="font-size:11px;">• ${escapeHtml(typeObj.desc)} • Ngẫu nhiên ${escapeHtml(gradeObj.desc)}</div>
                <div class="hv-comic-muted" style="font-size:10px;margin-top:3px;">Ghép 3 Ấn Ký cùng phẩm để Hợp Thành lên Đỏ / Vàng (mở khóa Kỹ năng 2).</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseCraftSigil">${typeof onReturn === 'function' ? '← Quay lại' : 'Đóng'}</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecCraftSigil" ${canCraft ? '' : 'disabled'}>🔮 Đúc Ấn Ký (${gradeObj.essence}💠)</button>
            </div>
        `;

        body.querySelectorAll('[data-cstype]').forEach(b => { b.onclick = () => { selectedType = b.dataset.cstype; render(); }; });
        body.querySelectorAll('[data-csgrade]').forEach(b => { b.onclick = () => { selectedGrade = b.dataset.csgrade; render(); }; });
        const btnClose = document.getElementById('btnCloseCraftSigil');
        if (btnClose) btnClose.onclick = () => {
            if (typeof onReturn === 'function') onReturn();
            else closeItemSelectModal();
        };
        const btnExec = document.getElementById('btnExecCraftSigil');
        if (btnExec && canCraft) {
            btnExec.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.craftSigil(selectedType, selectedGrade);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function renderInventorySigilsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị Ấn Ký CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allSigils = (state.data?.sigils || [])
        .filter(sg => !sg.equippedHeroId)
        .sort((a, b) => (b.gradeTier - a.gradeTier) || a.typeName.localeCompare(b.typeName));
    const filter = state.invSigilGradeFilter || 'ALL';
    const filtered = filter === 'ALL' ? allSigils : allSigils.filter(sg => sg.grade === filter);
    const p = state.data?.profile || { talentEssence: 0 };

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;">
            <div style="display:flex;gap:3px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-sinvgr="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'GOLD' ? ' active' : ''}" data-sinvgr="GOLD">Vàng</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'RED' ? ' active' : ''}" data-sinvgr="RED">Đỏ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'PURPLE' ? ' active' : ''}" data-sinvgr="PURPLE">Tím</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'BLUE' ? ' active' : ''}" data-sinvgr="BLUE">Lam</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'GREEN' ? ' active' : ''}" data-sinvgr="GREEN">Lục</button>
            </div>
            <button type="button" class="btn btn-gold btn-xs" id="btnBagCraftSigil">🔮 Đúc (${fmtCompact(p.talentEssence || 0)}💠)</button>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có Ấn Ký chưa trang bị nào trong nhóm này. Bấm <strong>🔮 Đúc</strong> để chế tạo thêm!</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(sg => `
                            <button type="button" class="hv-bag-tile inv-sigil-tile" data-sigilid="${sg.id}"
                                style="--tile-tone:${sg.gradeColor};"
                                title="${escapeHtml(sg.typeName)} • ${escapeHtml(sg.statSummary)}">
                                ${sg.canSynthesize ? '<span class="hv-bag-ribbon" style="background:#eab308;color:#1f0d00;">Hợp!</span>' : ''}
                                <span class="hv-bag-ico">${renderSigilIcon(sg.sigilType, sg.grade, 46)}</span>
                                <span class="hv-bag-qty" style="font-size:9.5px;left:2px;right:2px;text-align:center;">${escapeHtml(sg.typeName.replace('Ấn ', ''))}</span>
                            </button>
                        `).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-sinvgr]').forEach(btn => {
        btn.onclick = () => {
            state.invSigilGradeFilter = btn.dataset.sinvgr || 'ALL';
            renderInventorySigilsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-sigil-tile').forEach(tile => {
        tile.onclick = () => {
            openSigilDetailModal(Number(tile.dataset.sigilid), null, null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnCraft = document.getElementById('btnBagCraftSigil');
    if (btnCraft) btnCraft.onclick = () => openCraftSigilPopup(() => {
        closeItemSelectModal();
        renderInventoryModal();
    });
}

// ============================================================
// Bảo Khí (Relic System - Học Viện Bá Vương)
// ============================================================
const RELIC_SETS_CATALOG = [
    {
        code: 'CRIMSON_FLAME',
        name: 'Liệt Diễm Bá Vương',
        color: '#ef4444',
        twoDesc: '+10% Công, +6% Bạo Kích',
        fourDesc: '+18% ST Bạo Kích, +10% Tăng ST'
    },
    {
        code: 'VOID_AEGIS',
        name: 'Bất Diệt Thánh Thuẫn',
        color: '#38bdf8',
        twoDesc: '+12% HP, +10% Thủ',
        fourDesc: '+12% Miễn Thương, +12% Kháng Bạo'
    },
    {
        code: 'STORM_TEMPEST',
        name: 'Cuồng Phong Cực Tốc',
        color: '#22d3ee',
        twoDesc: '+18 Tốc Độ, +8% Công',
        fourDesc: '+12% Xuyên Giáp, +10% CX Hiệu Ứng'
    },
    {
        code: 'CELESTIAL_GRACE',
        name: 'Thiên Giới Thánh Quang',
        color: '#facc15',
        twoDesc: '+10% HP, +10% Trị Liệu',
        fourDesc: '+12% Kháng Hiệu Ứng, +8% Né Tránh, +8% Miễn Thương'
    }
];

const RELIC_SLOTS_CATALOG = [
    { code: 'CROWN', name: 'Vương Miện' },
    { code: 'CHALICE', name: 'Chén Thánh' },
    { code: 'TOME', name: 'Ma Điển' },
    { code: 'PENDANT', name: 'Bảo Liễn' }
];

const RELIC_SHOP_GRADES = [
    { code: 'EPIC', label: 'Sử Thi', color: '#c084fc', gold: 18000, gems: 0 },
    { code: 'LEGENDARY', label: 'Truyền Thuyết', color: '#ef4444', gold: 40000, gems: 120 },
    { code: 'PERFECT', label: 'Hoàn mỹ', color: '#facc15', gold: 80000, gems: 300 }
];

function openRelicDetailModal(relicId, ownerHero = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const r = (state.data?.relics || []).find(x => x.id === relicId);
        if (!r) {
            closeItemSelectModal();
            return;
        }
        const latestHero = ownerHero ? (findHero(ownerHero.id) || ownerHero)
            : (r.equippedHeroId ? findHero(r.equippedHeroId) : null);
        const setInfo = RELIC_SETS_CATALOG.find(s => s.code === r.setType);
        const isMaxEnh = r.enhanceLevel >= r.maxEnhanceLevel;
        const isMaxStar = r.stars >= r.maxStars;
        const starStr = '★'.repeat(Math.max(1, r.stars));

        titleEl.textContent = `${r.slotName} • ${r.setName}`;
        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:${r.gradeColor};margin-bottom:8px;">
                <div style="display:flex;align-items:center;gap:10px;">
                    <div class="hv-relic-modal-ico" style="border-color:${r.gradeColor};">
                        ${renderRelicIcon(r.slotType, r.setType, r.grade, 48)}
                    </div>
                    <div style="min-width:0;flex:1;">
                        <div class="row-between" style="gap:6px;">
                            <strong class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(r.slotName)}${r.enhanceLevel > 0 ? ` +${r.enhanceLevel}` : ''}</strong>
                            <span style="font-size:12px;color:#f59e0b;letter-spacing:1px;text-shadow:0 1px 1px #000;">${starStr}</span>
                        </div>
                        <div class="hv-comic-accent" style="font-size:12px;font-weight:900;margin-top:2px;">${escapeHtml(r.statSummary)}</div>
                        <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">Bộ: <strong style="color:${r.setColor};">${escapeHtml(r.setName)}</strong></div>
                    </div>
                </div>
            </div>

            ${setInfo ? `
                <div class="hv-upg-sec-head" style="margin:5px 0 4px;">Hiệu ứng Bộ ${escapeHtml(setInfo.name)}</div>
                <div class="hv-sigil-skill-card" style="border-left-color:${setInfo.color};margin-bottom:8px;">
                    <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(setInfo.twoDesc)}</div>
                    <div class="hv-sigil-skill-desc" style="margin-top:2px;"><strong>4 món:</strong> ${escapeHtml(setInfo.fourDesc)}</div>
                </div>
            ` : ''}

            <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:4px;">
                    <strong class="hv-comic-title" style="font-size:11.5px;">⬆ Cường hóa (${r.enhanceLevel}/${r.maxEnhanceLevel})</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${isMaxEnh ? 'Tối đa' : `${fmtCompact(r.enhanceGoldCost)}🪙`}</span>
                </div>
                <div class="row-between" style="gap:6px;">
                    <strong class="hv-comic-title" style="font-size:11.5px;">★ Tăng Sao (${r.stars}/${r.maxStars}★)</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${isMaxStar ? 'Tối đa' : `Phôi cùng loại: ${r.availableStarFodders}/1 • ${fmtCompact(r.starUpGoldCost)}🪙`}</span>
                </div>
            </div>

            <div class="picker-footer">
                ${latestHero && r.equippedHeroId === latestHero.id ? `
                    <button type="button" class="btn btn-danger btn-xs" id="btnRelicUnequip">Tháo</button>
                    <button type="button" class="btn btn-secondary btn-xs" id="btnRelicSwap">Đổi</button>
                ` : `
                    <button type="button" class="btn btn-secondary btn-xs" id="btnRelicClose">Đóng</button>
                    <button type="button" class="btn btn-primary btn-xs" id="btnRelicEquipHero">Mặc lên tướng</button>
                `}
                <button type="button" class="btn btn-primary btn-xs" id="btnRelicEnh" ${r.canEnhance ? '' : 'disabled'}>${isMaxEnh ? 'Max Lv' : 'Cường hóa'}</button>
                <button type="button" class="btn btn-gold btn-xs" id="btnRelicStar" ${r.canStarUp ? '' : 'disabled'}>${isMaxStar ? 'Max ★' : 'Tăng ★'}</button>
            </div>
        `;

        const btnClose = document.getElementById('btnRelicClose');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnRelicUnequip');
        if (btnUnequip) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipRelic(r.id);
                    closeItemSelectModal();
                    showToast(`Đã tháo ${r.slotName} trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSwap = document.getElementById('btnRelicSwap');
        if (btnSwap && latestHero) {
            btnSwap.onclick = () => openRelicPickerPopup(latestHero, r.slotType);
        }
        const btnEquipHero = document.getElementById('btnRelicEquipHero');
        if (btnEquipHero) {
            btnEquipHero.onclick = () => openRelicHeroAssignPopup(r);
        }
        const btnEnh = document.getElementById('btnRelicEnh');
        if (btnEnh && r.canEnhance) {
            btnEnh.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.enhanceRelic(r.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnStar = document.getElementById('btnRelicStar');
        if (btnStar && r.canStarUp) {
            btnStar.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.starUpRelic(r.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicHeroAssignPopup(relic) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Mặc ${relic.slotName} • ${relic.setName}`;
    let selectedHeroId = heroes[0]?.id ?? null;

    const render = () => {
        body.innerHTML = `
            <div class="picker-hero-grid">
                ${heroes.map(h => `
                    <button type="button" class="picker-hero-tile${h.id === selectedHeroId ? ' selected' : ''}" data-rhid="${h.id}">
                        ${heroAvatarHtml(h, 42)}
                        <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                        <div style="font-size:10px;font-weight:800;color:#b45309;">${(h.equippedRelics || []).length}/4 Bảo Khí</div>
                    </button>
                `).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicHero">Hủy</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnOkRelicHero" ${selectedHeroId ? '' : 'disabled'}>Xác nhận mặc</button>
            </div>
        `;
        body.querySelectorAll('[data-rhid]').forEach(b => { b.onclick = () => { selectedHeroId = Number(b.dataset.rhid); render(); }; });
        document.getElementById('btnCancelRelicHero').onclick = closeItemSelectModal;
        const okBtn = document.getElementById('btnOkRelicHero');
        if (okBtn && selectedHeroId) {
            okBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipRelic(selectedHeroId, relic.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị ${relic.slotName} [${relic.setName}]!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };
    render();
    modal.style.display = 'flex';
}

function openRelicPickerPopup(hero, slotType) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const slotObj = RELIC_SLOTS_CATALOG.find(s => s.code === slotType);
    let selectedId = null;

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const candidates = (state.data?.relics || [])
            .filter(r => r.slotType === slotType && !r.equippedHeroId)
            .sort((a, b) => (b.powerScore - a.powerScore) || (b.gradeTier - a.gradeTier) || (b.stars - a.stars));
        if (!candidates.some(r => r.id === selectedId)) {
            selectedId = candidates[0]?.id ?? null;
        }
        const sel = candidates.find(r => r.id === selectedId) || null;
        titleEl.textContent = `Chọn ${slotObj?.name || slotType} • ${latestHero.name}`;

        body.innerHTML = `
            ${candidates.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có ${slotObj?.name || 'Bảo Khí'} rảnh trong túi.<br>Vào <strong>Thám hiểm</strong> hoặc <strong>Cửa Hàng</strong> để tìm thêm!</div>`
                : `<div class="hv-talent-grid">
                    ${candidates.map(r => `
                        <button type="button" class="hv-talent-tile${sel && r.id === sel.id ? ' selected' : ''}" data-rpid="${r.id}" style="--tcat-col:${r.gradeColor};">
                            ${r.enhanceLevel > 0 ? `<span class="hv-talent-tile-grade" style="background:#0f172a;color:#fde047;">+${r.enhanceLevel}</span>` : ''}
                            <span class="hv-talent-tile-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 40)}</span>
                            <span class="hv-talent-tile-name" style="color:#f59e0b;">${'★'.repeat(r.stars)}</span>
                        </button>
                    `).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:3px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderRelicIcon(sel.slotType, sel.setType, sel.grade, 24)} ${escapeHtml(sel.setName)}</strong>
                        <span style="font-size:11px;color:#f59e0b;font-weight:900;">${'★'.repeat(sel.stars)}</span>
                    </div>
                    <div class="hv-comic-accent" style="font-size:11.5px;font-weight:900;">${escapeHtml(sel.statSummary)}</div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicPick">Đóng</button>
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmRelicPick">Trang bị</button>
                    </div>
                </div>
            ` : `<div class="picker-footer"><button type="button" class="btn btn-secondary btn-sm" id="btnCancelRelicPick">Đóng</button></div>`}
        `;

        body.querySelectorAll('[data-rpid]').forEach(b => { b.onclick = () => { selectedId = Number(b.dataset.rpid); render(); }; });
        document.getElementById('btnCancelRelicPick').onclick = closeItemSelectModal;
        const okBtn = document.getElementById('btnConfirmRelicPick');
        if (okBtn && sel) {
            okBtn.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipRelic(latestHero.id, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị ${sel.slotName} [${sel.setName}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicSetManagerModal(hero) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const eq = latestHero.equippedRelics || [];
        const sets = latestHero.activeRelicSetBonuses || [];
        const totalPower = eq.reduce((acc, r) => acc + (r.powerScore || 0), 0);
        titleEl.textContent = `Quản lý bộ đồ • ${latestHero.name}`;

        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:#facc15;margin-bottom:8px;">
                <div class="row-between" style="margin-bottom:6px;">
                    <strong class="hv-comic-title" style="font-size:12.5px;">Đang mặc (${eq.length}/4 Bảo Khí)</strong>
                    <span class="hv-comic-next" style="font-size:11px;">Điểm Bảo Khí: +${fmtNum(totalPower)}</span>
                </div>
                ${eq.length === 0
                    ? `<div class="hv-comic-muted" style="font-size:11px;">Chưa trang bị Bảo Khí nào. Bấm <strong>Mặc nhanh bộ mạnh nhất</strong> bên dưới!</div>`
                    : `<div style="display:grid;grid-template-columns:repeat(2,1fr);gap:6px;">
                        ${eq.map(r => `
                            <div style="display:flex;align-items:center;gap:6px;padding:5px;border-radius:6px;background:#f8fafc;border:1.5px solid ${r.gradeColor};">
                                ${renderRelicIcon(r.slotType, r.setType, r.grade, 32)}
                                <div style="min-width:0;">
                                    <div style="font-size:10.5px;font-weight:900;color:#181826;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(r.slotName)} ${'★'.repeat(r.stars)}</div>
                                    <div style="font-size:9.5px;font-weight:800;color:#b45309;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(r.setName)}</div>
                                </div>
                            </div>
                        `).join('')}
                    </div>`
                }
            </div>

            <div class="hv-upg-sec-head" style="margin:6px 0 4px;">Cộng Hưởng Bộ Bảo Khí</div>
            ${sets.length === 0
                ? `<div class="hv-comic-muted" style="font-size:11px;margin-bottom:8px;">Mặc 2 hoặc 4 món cùng bộ để kích hoạt hiệu ứng Cộng Hưởng!</div>`
                : sets.map(sb => `
                    <div class="hv-sigil-skill-card" style="border-left-color:${sb.colorHex};margin-bottom:6px;">
                        <div class="hv-sigil-skill-head">
                            <span style="color:${sb.colorHex};">${escapeHtml(sb.setName)} (${sb.equippedCount}/4)</span>
                        </div>
                        <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(sb.twoPieceDesc)}</div>
                        <div class="hv-sigil-skill-desc" style="opacity:${sb.fourPieceActive ? '1' : '0.45'};"><strong>4 món:</strong> ${escapeHtml(sb.fourPieceDesc)}</div>
                    </div>
                `).join('')
            }

            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-xs" id="btnCloseRelicMgr">Đóng</button>
                <button type="button" class="btn btn-danger btn-xs" id="btnRelicMgrUnequipAll" ${eq.length === 0 ? 'disabled' : ''}>Gỡ toàn bộ</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnRelicMgrQuickEquip">⚡ Mặc nhanh bộ mạnh nhất</button>
            </div>
        `;

        document.getElementById('btnCloseRelicMgr').onclick = closeItemSelectModal;
        const btnUnAll = document.getElementById('btnRelicMgrUnequipAll');
        if (btnUnAll && eq.length > 0) {
            btnUnAll.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipAllRelics(latestHero.id);
                    showToast(`Đã gỡ toàn bộ Bảo Khí của ${latestHero.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnQuick = document.getElementById('btnRelicMgrQuickEquip');
        if (btnQuick) {
            btnQuick.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.quickEquipRelics(latestHero.id);
                    showToast(`Đã mặc nhanh bộ Bảo Khí mạnh nhất cho ${latestHero.name}!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openRelicCodexModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const allRelics = state.data?.relics || [];

    titleEl.textContent = 'Sổ tay Bảo Khí';
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:8px;max-height:360px;overflow-y:auto;margin-bottom:8px;">
            ${RELIC_SETS_CATALOG.map(st => {
                const ownedSlots = new Set(allRelics.filter(r => r.setType === st.code).map(r => r.slotType));
                return `
                    <div class="hv-talent-detail-box" style="border-left-color:${st.color};margin-bottom:0;">
                        <div class="row-between" style="margin-bottom:6px;">
                            <strong class="hv-comic-title" style="font-size:13px;color:${st.color};">${escapeHtml(st.name)}</strong>
                            <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Sở hữu: ${ownedSlots.size}/4 vị trí</span>
                        </div>
                        <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px;margin-bottom:6px;">
                            ${RELIC_SLOTS_CATALOG.map(sl => {
                                const has = ownedSlots.has(sl.code);
                                return `
                                    <div style="display:flex;flex-direction:column;align-items:center;gap:2px;opacity:${has ? '1' : '0.45'};">
                                        ${renderRelicIcon(sl.code, st.code, 'PERFECT', 40)}
                                        <span style="font-size:9.5px;font-weight:800;color:#334155;">${sl.name}</span>
                                    </div>
                                `;
                            }).join('')}
                        </div>
                        <div class="hv-sigil-skill-desc"><strong>2 món:</strong> ${escapeHtml(st.twoDesc)}</div>
                        <div class="hv-sigil-skill-desc" style="margin-top:2px;"><strong>4 món:</strong> ${escapeHtml(st.fourDesc)}</div>
                    </div>
                `;
            }).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicCodex">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseRelicCodex').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openRelicExploreModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let lastRewards = [];

    const zones = [
        { code: 'RUINS', name: 'Di Tích Học Viện', desc: 'Rơi Thường / Hiếm / Sử Thi', gold: 8000, gems: 0, color: '#38bdf8' },
        { code: 'TEMPLE', name: 'Đền Cổ Bóng Tối', desc: 'Rơi Hiếm / Sử Thi / Truyền Thuyết / Hoàn mỹ', gold: 15000, gems: 50, color: '#c084fc' },
        { code: 'SANCTUARY', name: 'Thánh Điện Hoàng Kim', desc: 'Tỉ lệ cao Truyền Thuyết & Hoàn mỹ (28%)', gold: 20000, gems: 120, color: '#facc15' }
    ];

    const render = () => {
        const p = state.data?.profile || { gold: 0, gems: 0 };
        titleEl.textContent = 'Thám hiểm Bảo Khí';
        body.innerHTML = `
            <div class="row-between" style="margin-bottom:8px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn vùng di tích để săn Bảo Khí:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
                    <span class="hv-talent-bal-pill">💎 <strong>${fmtCompact(p.gems)}</strong></span>
                </div>
            </div>
            <div style="display:flex;flex-direction:column;gap:7px;margin-bottom:8px;">
                ${zones.map(z => `
                    <div class="hv-talent-detail-box" style="border-left-color:${z.color};margin-bottom:0;">
                        <div class="row-between" style="gap:6px;margin-bottom:4px;">
                            <div>
                                <strong class="hv-comic-title" style="font-size:12.5px;">🧭 ${escapeHtml(z.name)}</strong>
                                <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(z.desc)}</div>
                            </div>
                        </div>
                        <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px;">
                            <button type="button" class="btn btn-primary btn-xs btn-explore-go" data-zone="${z.code}" data-cnt="1" style="white-space:nowrap;">
                                x1 (${fmtCompact(z.gold)}🪙${z.gems > 0 ? `+${z.gems}💎` : ''})
                            </button>
                            <button type="button" class="btn btn-gold btn-xs btn-explore-go" data-zone="${z.code}" data-cnt="5" style="white-space:nowrap;">
                                x5 (${fmtCompact(z.gold * 5)}🪙${z.gems > 0 ? `+${z.gems * 5}💎` : ''})
                            </button>
                        </div>
                    </div>
                `).join('')}
            </div>
            ${lastRewards.length > 0 ? `
                <div class="hv-upg-sec-head" style="margin:4px 0;">Kết quả vừa nhận (${lastRewards.length})</div>
                <div class="hv-talent-grid" style="grid-template-columns:repeat(5,1fr);max-height:110px;margin-bottom:8px;">
                    ${lastRewards.map(r => `
                        <div class="hv-talent-tile" style="--tcat-col:${r.gradeColor};cursor:default;">
                            <span class="hv-talent-tile-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 36)}</span>
                            <span class="hv-talent-tile-name" style="font-size:9px;">${escapeHtml(r.gradeName)}</span>
                        </div>
                    `).join('')}
                </div>
            ` : ''}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicExplore">Đóng</button>
            </div>
        `;

        body.querySelectorAll('.btn-explore-go').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.exploreRelics(btn.dataset.zone, Number(btn.dataset.cnt || 1));
                    lastRewards = res.rewards || [];
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        });
        document.getElementById('btnCloseRelicExplore').onclick = closeItemSelectModal;
    };

    render();
    modal.style.display = 'flex';
}

function openRelicShopModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let selectedSet = 'CRIMSON_FLAME';
    let selectedSlot = 'CROWN';
    let selectedGrade = 'PERFECT';

    const render = () => {
        const p = state.data?.profile || { gold: 0, gems: 0 };
        const stObj = RELIC_SETS_CATALOG.find(s => s.code === selectedSet) || RELIC_SETS_CATALOG[0];
        const slObj = RELIC_SLOTS_CATALOG.find(s => s.code === selectedSlot) || RELIC_SLOTS_CATALOG[0];
        const grObj = RELIC_SHOP_GRADES.find(g => g.code === selectedGrade) || RELIC_SHOP_GRADES[2];
        const canBuy = p.gold >= grObj.gold && p.gems >= grObj.gems;

        titleEl.textContent = 'Cửa Hàng Bảo Khí';
        body.innerHTML = `
            <div class="row-between" style="margin-bottom:6px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn Bộ Bảo Khí:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
                    <span class="hv-talent-bal-pill">💎 <strong>${fmtCompact(p.gems)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-cat-filters" style="margin-bottom:8px;">
                ${RELIC_SETS_CATALOG.map(s => `
                    <button type="button" class="hv-tcat-btn${s.code === selectedSet ? ' active' : ''}" data-rshopset="${s.code}">${escapeHtml(s.name.split(' ')[0])} ${escapeHtml(s.name.split(' ')[1])}</button>
                `).join('')}
            </div>

            <div class="hv-talent-grid" style="grid-template-columns:repeat(4,1fr);margin-bottom:8px;">
                ${RELIC_SLOTS_CATALOG.map(sl => `
                    <button type="button" class="hv-talent-tile${sl.code === selectedSlot ? ' selected' : ''}" data-rshopslot="${sl.code}" style="--tcat-col:${grObj.color};">
                        <span class="hv-talent-tile-ico">${renderRelicIcon(sl.code, selectedSet, selectedGrade, 40)}</span>
                        <span class="hv-talent-tile-name">${sl.name}</span>
                    </button>
                `).join('')}
            </div>

            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Phẩm chất:</span>
                <div class="hv-talent-cat-filters">
                    ${RELIC_SHOP_GRADES.map(g => `
                        <button type="button" class="hv-tcat-btn${g.code === selectedGrade ? ' active' : ''}" data-rshopgr="${g.code}">${g.label}</button>
                    `).join('')}
                </div>
            </div>

            <div class="hv-talent-detail-box" style="border-left-color:${grObj.color};margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderRelicIcon(slObj.code, stObj.code, grObj.code, 24)} ${slObj.name} • ${escapeHtml(stObj.name)}</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${fmtCompact(grObj.gold)}🪙${grObj.gems > 0 ? ` + ${grObj.gems}💎` : ''}</span>
                </div>
                <div class="hv-comic-accent" style="font-size:10.5px;">2 món: ${escapeHtml(stObj.twoDesc)} • 4 món: ${escapeHtml(stObj.fourDesc)}</div>
            </div>

            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseRelicShop">Đóng</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecBuyRelic" ${canBuy ? '' : 'disabled'}>Mua Bảo Khí</button>
            </div>
        `;

        body.querySelectorAll('[data-rshopset]').forEach(b => { b.onclick = () => { selectedSet = b.dataset.rshopset; render(); }; });
        body.querySelectorAll('[data-rshopslot]').forEach(b => { b.onclick = () => { selectedSlot = b.dataset.rshopslot; render(); }; });
        body.querySelectorAll('[data-rshopgr]').forEach(b => { b.onclick = () => { selectedGrade = b.dataset.rshopgr; render(); }; });
        document.getElementById('btnCloseRelicShop').onclick = closeItemSelectModal;
        const btnBuy = document.getElementById('btnExecBuyRelic');
        if (btnBuy && canBuy) {
            btnBuy.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.buyRelicFromShop(selectedSet, selectedSlot, selectedGrade);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function renderInventoryRelicsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị Bảo Khí CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allRelics = (state.data?.relics || [])
        .filter(r => !r.equippedHeroId)
        .sort((a, b) => (b.gradeTier - a.gradeTier) || (b.stars - a.stars) || (b.enhanceLevel - a.enhanceLevel));
    const filter = state.invRelicGradeFilter || 'ALL';
    const filtered = filter === 'ALL' ? allRelics : allRelics.filter(r => r.grade === filter);

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;">
            <div style="display:flex;gap:3px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-rinvgr="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'PERFECT' ? ' active' : ''}" data-rinvgr="PERFECT">Hoàn mỹ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'LEGENDARY' ? ' active' : ''}" data-rinvgr="LEGENDARY">T.Thuyết</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'EPIC' ? ' active' : ''}" data-rinvgr="EPIC">Sử Thi</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'RARE' ? ' active' : ''}" data-rinvgr="RARE">Hiếm</button>
            </div>
            <button type="button" class="btn btn-gold btn-xs" id="btnBagExploreRelic">🧭 Thám hiểm</button>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có Bảo Khí chưa trang bị nào trong nhóm này. Bấm <strong>🧭 Thám hiểm</strong> để săn thêm!</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(r => `
                            <button type="button" class="hv-bag-tile inv-relic-tile" data-relicid="${r.id}"
                                style="--tile-tone:${r.gradeColor};"
                                title="${escapeHtml(r.slotName)} [${escapeHtml(r.setName)}] • ${escapeHtml(r.statSummary)}">
                                ${r.enhanceLevel > 0 ? `<span class="hv-bag-lv">+${r.enhanceLevel}</span>` : ''}
                                <span class="hv-bag-ico">${renderRelicIcon(r.slotType, r.setType, r.grade, 46)}</span>
                                <span class="hv-bag-qty" style="font-size:9px;left:2px;right:2px;text-align:center;color:#fde047;">${'★'.repeat(r.stars)}</span>
                            </button>
                        `).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-rinvgr]').forEach(btn => {
        btn.onclick = () => {
            state.invRelicGradeFilter = btn.dataset.rinvgr || 'ALL';
            renderInventoryRelicsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-relic-tile').forEach(tile => {
        tile.onclick = () => {
            openRelicDetailModal(Number(tile.dataset.relicid), null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnExplore = document.getElementById('btnBagExploreRelic');
    if (btnExplore) btnExplore.onclick = () => openRelicExploreModal();
}

function renderInventoryModal(resetScroll = false) {
    const inv = state.inventoryData;
    const body = document.getElementById('inventoryModalBody');
    const prevBagScroll = resetScroll ? 0 : (body?.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    const itemsList = inv?.items || [];
    const activeShards = (inv?.heroShards || []).filter(s => s.shards > 0);
    const equipList = state.data?.equipments || [];
    const hasShardReady = activeShards.some(s => s.shards >= 50);

    const btnItems = document.getElementById('invTabBtnItems');
    const btnShards = document.getElementById('invTabBtnShards');
    const btnEquip = document.getElementById('invTabBtnEquip');
    const btnTalents = document.getElementById('invTabBtnTalents');
    const btnSigils = document.getElementById('invTabBtnSigils');
    const btnRelics = document.getElementById('invTabBtnRelics');
    const talentItems = state.data?.talentItems || [];
    const hasTalentMerge = talentItems.some(ti => !ti.equippedHeroId && ti.canMerge);
    const sigilItems = state.data?.sigils || [];
    const hasSigilSynth = sigilItems.some(sg => !sg.equippedHeroId && sg.canSynthesize);
    const relicItems = state.data?.relics || [];
    const hasRelicStarUp = relicItems.some(r => !r.equippedHeroId && r.canStarUp);
    if (btnItems) btnItems.innerHTML = `Vật phẩm`;
    if (btnEquip) btnEquip.innerHTML = `Trang bị`;
    if (btnTalents) btnTalents.innerHTML = `Thiên phú${hasTalentMerge ? '<span class="notif-dot"></span>' : ''}`;
    if (btnSigils) btnSigils.innerHTML = `Ấn ký${hasSigilSynth ? '<span class="notif-dot"></span>' : ''}`;
    if (btnRelics) btnRelics.innerHTML = `Bảo khí${hasRelicStarUp ? '<span class="notif-dot"></span>' : ''}`;
    if (btnShards) btnShards.innerHTML = `Mảnh${hasShardReady ? '<span class="notif-dot"></span>' : ''}`;

    document.querySelectorAll('.subtab-btn[data-invtab]').forEach(b => {
        b.classList.toggle('active', b.dataset.invtab === state.inventoryTab);
    });

    if (state.inventoryTab === 'equipment') {
        renderInventoryEquipmentTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'talents') {
        renderInventoryTalentsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'sigils') {
        renderInventorySigilsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'relics') {
        renderInventoryRelicsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'shards') {
        if (activeShards.length === 0) {
            body.innerHTML = `<div class="hv-bag-frame-scroll"><div class="hv-bag-frame"><div class="hv-bag-empty">Chưa có mảnh anh hùng nào. Hãy chiêu mộ hoặc mở Rương Mảnh!</div></div></div>`;
            return;
        }
        body.innerHTML = `
            <div class="hv-bag-frame-scroll">
                <div class="hv-bag-frame">
                    <div class="hv-bag-grid-5col">
                        ${activeShards.map(s => {
                            const h = s.heroId ? findHero(s.heroId) : null;
                            const artImg = h ? assetLoader.getHeroAvatar(h.assetKey) : (s.assetKey ? assetLoader.getHeroAvatar(s.assetKey) : null);
                            const pct = Math.min(100, Math.round((s.shards / 50) * 100));
                            const ready = s.shards >= 50;
                            const isUnownedStash = !s.heroId;
                            return `
                                <button type="button" class="hv-bag-tile inv-shard-tile${ready ? ' shard-ready' : ''}" data-heroid="${s.heroId || ''}" data-tcode="${s.templateCode || ''}" data-shards="${s.shards}" data-hname="${escapeHtml(s.name)}"
                                    style="--tile-tone:${ready ? '#ef4444' : (s.rarityColor || '#a855f7')};"
                                    title="${escapeHtml(s.name)}: ${s.shards}/50 mảnh (${isUnownedStash ? 'Chạm để ghép triệu hồi' : 'Chạm để tăng sao'})">
                                    ${ready ? `<span class="hv-bag-ribbon">${isUnownedStash ? 'Ghép' : 'Sử dụng'}</span>` : ''}
                                    ${artImg
                                        ? `<img class="hv-bag-shard-img" src="${artImg.src}" alt="${escapeHtml(s.name)}">`
                                        : `<span class="hv-bag-ico">🧩</span>`}
                                    <span class="hv-bag-qty">${s.shards}/50</span>
                                    <span class="hv-bag-shard-bar"><span style="width:${pct}%"></span></span>
                                </button>
                            `;
                        }).join('')}
                    </div>
                </div>
            </div>
        `;
        body.querySelectorAll('.inv-shard-tile').forEach(card => {
            card.onclick = async () => {
                const hid = card.dataset.heroid ? Number(card.dataset.heroid) : null;
                const tcode = card.dataset.tcode || '';
                const hname = card.dataset.hname || 'Anh Hùng';
                const shardCount = Number(card.dataset.shards || 0);
                if (!hid && tcode) {
                    if (shardCount < 50) {
                        showToast(`Cần đủ 50 mảnh ${hname} để ghép triệu hồi (hiện có ${shardCount}/50).`, true);
                        return;
                    }
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Ghép Mảnh',
                        ribbonAccent: 'Tướng 5★',
                        sectionTitle: 'Triệu hồi từ Mảnh',
                        icon: '⭐',
                        iconBg: 'linear-gradient(180deg,#fef08a,#dc2626)',
                        title: `Ghép 50 Mảnh → ${hname} (5★)`,
                        desc: `Tiêu hao 50 mảnh ${hname} để triệu hồi ngay bản thể anh hùng 5★ vào Kho Anh Hùng.`,
                        note: 'Tướng nhận được ở cấp Lv.1 (5★) và tự động mở khóa trong Sổ Tay.',
                        cancelLabel: 'Đóng',
                        confirmLabel: '✨ Ghép Tướng 5★',
                        confirmTone: 'yellow'
                    });
                    if (!ok) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.fuseHeroShards(tcode);
                            showToast(res.message);
                            state.inventoryData = await GameApi.getInventory();
                            await refreshState();
                            renderInventoryModal();
                        } catch (e) { showToast(e.message, true); }
                    });
                    return;
                }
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
        body.innerHTML = `<div class="hv-bag-frame-scroll"><div class="hv-bag-frame"><div class="hv-bag-empty">Túi vật phẩm đang trống. Hãy vượt Tháp, Săn Boss hoặc mua ở Cửa Hàng!</div></div></div>`;
        return;
    }

    const itemsGridHtml = `
        <div class="hv-bag-grid-5col">
            ${itemsList.map(it => {
                const isSel = selectedItem && it.code === selectedItem.code;
                const kind = it.selectionKind || (it.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
                const isSelector = kind !== 'NONE';
                const tone = (kind === 'EQUIP_SET' || kind === 'SIGIL_TYPE' || kind === 'RELIC_SET')
                    ? '#dc2626'
                    : (isSelector ? '#f59e0b' : '#e11d48');
                return `
                    <button type="button" class="hv-bag-tile inv-item-tile${isSel ? ' selected' : ''}" data-itemcode="${it.code}"
                        style="--tile-tone:${tone};"
                        title="${escapeHtml(it.name)} (x${it.quantity})">
                        <span class="hv-bag-ribbon">${isSelector ? 'Tự chọn' : 'Sử dụng'}</span>
                        <span class="hv-bag-ico">${renderItemIcon(it.code, 44)}</span>
                        <span class="hv-bag-qty">${it.quantity}</span>
                    </button>
                `;
            }).join('')}
        </div>
    `;

    body.innerHTML = `
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">${itemsGridHtml}</div>
        </div>
    `;

    body.querySelectorAll('.inv-item-tile[data-itemcode]').forEach(tile => {
        tile.onclick = () => {
            const item = itemsList.find(it => it.code === tile.dataset.itemcode);
            if (!item) return;
            state.selectedInvItemCode = item.code;
            renderInventoryModal();
            openBagItemConfirmModal(item);
        };
    });
    if (prevBagScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevBagScroll;
    }
}

async function openBagItemConfirmModal(item) {
    if (!item) return;
    const kind = item.selectionKind || (item.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
    const isSelector = kind !== 'NONE';
    const ctaMap = {
        EQUIP_SET: '🎁 Chọn Bộ Trang Bị',
        SIGIL_TYPE: '🔮 Chọn Ấn Ký Đỏ',
        RELIC_SET: '👑 Chọn Bộ Bảo Khí',
        HERO_5STAR_TEMPLATE: '⭐ Chọn Tướng 5★',
        OWNED_HERO: '🎁 Chọn Mảnh'
    };
    const noteMap = {
        EQUIP_SET: 'Tiếp theo bạn sẽ chọn 1 bộ Trang Bị phẩm Đỏ và nhận trọn bộ 4 món.',
        SIGIL_TYPE: 'Tiếp theo bạn sẽ chọn 1 loại Ấn Ký phẩm Đỏ (kèm 2 kỹ năng bậc II–III).',
        RELIC_SET: 'Tiếp theo bạn sẽ chọn 1 bộ Bảo Khí phẩm Đỏ (Truyền Thuyết) đủ 4 món.',
        HERO_5STAR_TEMPLATE: 'Tiếp theo bạn sẽ chọn 1 anh hùng 5★ (SSR) bất kỳ để nhận ngay 50 Mảnh.',
        OWNED_HERO: 'Tiếp theo bạn sẽ chọn anh hùng muốn nhận Mảnh từ rương này.'
    };
    const ok = await openComicConfirmModal({
        ribbonPrefix: 'Xác nhận',
        ribbonAccent: isSelector ? 'Mở Túi' : 'Sử dụng',
        sectionTitle: 'Thông tin vật phẩm',
        icon: renderItemIcon(item.code, 44),
        iconBg: (kind === 'EQUIP_SET' || kind === 'SIGIL_TYPE' || kind === 'RELIC_SET')
            ? 'linear-gradient(180deg,#fca5a5,#dc2626)'
            : (isSelector ? 'linear-gradient(180deg,#fef08a,#f59e0b)' : 'linear-gradient(180deg,#fda4af,#e11d48)'),
        title: `${item.name} (x${item.quantity})`,
        desc: item.description,
        note: noteMap[kind] || 'Sử dụng 1 vật phẩm từ Túi Đồ và nhận thưởng ngay lập tức.',
        cancelLabel: 'Đóng',
        confirmLabel: ctaMap[kind] || '✨ Sử Dụng',
        confirmTone: 'yellow'
    });
    if (!ok) return;

    if (openChestSelectorForItem(item)) {
        return;
    }
    withActionLock(async () => {
        try {
            const res = await GameApi.openInventoryItem(item.code, null);
            showToast(res.message);
            state.inventoryData = await GameApi.getInventory();
            await refreshState();
            renderInventoryModal();
        } catch (e) { showToast(e.message, true); }
    });
}

async function openShopModal() {
    state.shopData = await GameApi.getShop();
    renderShopModal();
    document.getElementById('shopModal').style.display = 'flex';
}

function renderShopOfferList(container, offers, btnClass) {
    if (!offers || offers.length === 0) {
        container.innerHTML = '<div class="hv-shop-empty">Hiện chưa có vật phẩm nào. Hãy thử làm mới cửa hàng!</div>';
        return;
    }
    container.innerHTML = offers.map((o, idx) => {
        const isRedGift = String(o.code || '').includes('_BOX');
        const tone = isRedGift ? '#dc2626' : (idx % 3 === 0 ? '#e11d48' : (idx % 3 === 1 ? '#f59e0b' : '#9333ea'));
        return `
            <div class="hv-shop-offer-card${o.purchased ? ' purchased' : ''}">
                <div class="hv-offer-head">
                    <strong>${escapeHtml(o.name)}</strong>
                    <span class="hv-offer-stock">${o.purchased ? 'Đã bán hết' : 'Còn: 1'}</span>
                </div>
                <div class="hv-offer-body">
                    <div class="hv-offer-left">
                        <div class="hv-offer-icon-sq" style="--tile-tone:${tone};">
                            <span>${renderItemIcon(o.code, 44)}</span>
                        </div>
                        <div class="hv-offer-desc">${escapeHtml(o.description)}</div>
                    </div>
                    <div class="hv-offer-divider"></div>
                    <button type="button" class="hv-offer-buy-btn ${btnClass}" data-code="${o.code}" ${o.purchased ? 'disabled' : ''}>
                        ${o.purchased ? 'Đã mua' : `${fmtNum(o.price)} ${o.currencyIcon}`}
                    </button>
                </div>
            </div>
        `;
    }).join('');
}

function renderShopModal() {
    const shop = state.shopData;
    if (!shop) return;

    document.querySelectorAll('[data-shoptab]').forEach(b => {
        b.classList.toggle('active', b.dataset.shoptab === state.shopTab);
    });

    const isSoul = state.shopTab === 'soul';
    const titleEl = document.getElementById('shopBannerTitle');
    const subEl = document.getElementById('shopBannerSub');
    if (titleEl) titleEl.textContent = isSoul ? 'Tiệm Linh Hồn' : 'Tiệm Học Viện';
    if (subEl) subEl.textContent = isSoul
        ? 'Dùng Xu Linh Hồn đổi Mảnh Tướng SSR & vật phẩm hiếm'
        : 'Đang bán vật phẩm ưu đãi giới hạn hôm nay';

    const p = state.data.profile;
    document.getElementById('shopBalanceStrip').innerHTML = `
        <span class="hv-shop-bal-pill" title="Vàng: ${fmtNum(p.gold)}">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
        <span class="hv-shop-bal-pill" title="Kim Cương: ${fmtNum(p.gems)}">💎 <strong>${fmtCompact(p.gems)}</strong></span>
        <span class="hv-shop-bal-pill" title="Xu Linh Hồn: ${fmtNum(p.soulCoins)}">👻 <strong>${fmtCompact(p.soulCoins)}</strong></span>
        <span class="hv-shop-bal-pill" title="Tinh Hoa Thiên Phú: ${fmtNum(p.talentEssence || 0)}">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
    `;

    const refreshLbl = document.getElementById('shopRefreshLabel');
    const freeLeft = shop.refreshesUsedToday < shop.freeRefreshLimit;
    if (refreshLbl) {
        refreshLbl.textContent = freeLeft ? 'Miễn phí' : `${shop.paidRefreshGems}💎`;
    }

    const offers = isSoul ? shop.soulOffers : shop.generalOffers;
    const body = document.getElementById('shopModalBody');
    const shopScroll = body?.closest('.hv-shop-scroll');
    const prevShopTop = shopScroll ? shopScroll.scrollTop : 0;
    renderShopOfferList(body, offers, 'btn-buy-offer');
    if (shopScroll && prevShopTop > 0) shopScroll.scrollTop = prevShopTop;

    body.querySelectorAll('.btn-buy-offer').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            const offer = offers.find(o => o.code === btn.dataset.code);
            if (!offer || offer.purchased) return;
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Mua Hàng',
                sectionTitle: 'Thông tin giao dịch',
                icon: renderItemIcon(offer.code, 44),
                iconBg: 'linear-gradient(180deg,#fef08a,#f59e0b)',
                title: offer.name,
                desc: offer.description,
                note: `Chi phí: ${fmtNum(offer.price)} ${offer.currencyIcon} — Bạn có chắc muốn mua vật phẩm này?`,
                cancelLabel: 'Hủy',
                confirmLabel: `Mua (${fmtCompact(offer.price)}${offer.currencyIcon})`,
                confirmTone: 'yellow'
            });
            if (!ok) return;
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
    closeHeroModal();
    closeComicUpgradeModal();
    closeComicConfirmModal(false);
    closeSkillDetailPopup();
    ['inventoryModal', 'shopModal', 'pvpModal', 'guildModal', 'questModal', 'welfareModal'].forEach(id => {
        const el = document.getElementById(id);
        if (el) el.style.display = 'none';
    });
    closeItemSelectModal();
    state.battleContext = null;
    state.lastReport = null;
    state.awakenDraft = null;
    state.awakenLabHeroId = null;
    state.awakenLabTab = 'awaken';
    state.awakenLabFaction = 'ALL';
    state.awakenLabHelpOpen = false;
    state.awakenLabReturnIds = [];
    state.selectedTalentItemId = null;
    state.selectedCodexCode = null;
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
    syncBottomNavActive();
    const formPop = document.getElementById('formInfoPop');
    if (formPop && tabName !== 'formation') formPop.style.display = 'none';
    const viewport = document.querySelector('.main-viewport');
    if (viewport) {
        viewport.classList.toggle('lobby-fullbleed', tabName === 'lobby');
        viewport.classList.toggle('heroes-fullbleed', tabName === 'heroes');
        viewport.classList.toggle('formation-fullbleed', tabName === 'formation');
        viewport.classList.toggle('summon-fullbleed', tabName === 'summon');
        viewport.classList.toggle('awaken-lab-fullbleed', tabName === 'awaken-lab');
    }
    if (tabName === 'awaken-lab') {
        renderAwakenLab();
    }
    if (tabName !== 'battle') {
        setBattleExpanded(false);
    } else {
        setBattleExpanded(document.getElementById('arenaView')?.style.display !== 'none');
    }
    if (tabName === 'battle' && state.pveSubTab !== 'campaign') {
        refreshPveOverview().catch(e => showToast(e.message, true));
    }
}

function bindEvents() {
    document.querySelectorAll('[data-nav]').forEach(btn => {
        btn.addEventListener('click', () => {
            switchTab(btn.dataset.nav);
            if (btn.dataset.nav === 'heroes') switchHeroSubTab('heroes');
        });
    });

    document.querySelectorAll('.subtab-btn[data-herotab]').forEach(btn => {
        btn.addEventListener('click', () => switchHeroSubTab(btn.dataset.herotab));
    });

    document.querySelectorAll('[data-herotab-jump]').forEach(btn => {
        btn.addEventListener('click', () => {
            if (state.activeTab !== 'heroes') switchTab('heroes');
            switchHeroSubTab(btn.dataset.herotabJump);
        });
    });

    document.getElementById('btnShopGoWelfare')?.addEventListener('click', () => {
        document.getElementById('shopModal').style.display = 'none';
        openWelfareModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnShopGoSummon')?.addEventListener('click', () => {
        document.getElementById('shopModal').style.display = 'none';
        switchTab('summon');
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
    const navBagBtn = document.getElementById('btnNavBag');
    if (navBagBtn) navBagBtn.addEventListener('click', () => {
        openInventoryModal('items').catch(e => showToast(e.message, true));
    });
    const navGuildBtn = document.getElementById('btnNavGuild');
    if (navGuildBtn) navGuildBtn.addEventListener('click', () => {
        openGuildModal().catch(e => showToast(e.message, true));
    });
    const navArtBtn = document.getElementById('btnNavArtifacts');
    if (navArtBtn) navArtBtn.addEventListener('click', () => {
        switchTab('heroes');
        switchHeroSubTab('artifacts');
    });
    document.querySelectorAll('[data-open-welfare]').forEach(btn => {
        btn.addEventListener('click', () => openWelfareModal().catch(e => showToast(e.message, true)));
    });
    document.querySelectorAll('[data-open-shop]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.shopTab = btn.dataset.openShop || 'general';
            openShopModal().catch(e => showToast(e.message, true));
        });
    });
    document.querySelectorAll('[data-open-codex]').forEach(btn => {
        btn.addEventListener('click', () => {
            switchTab('heroes');
            switchHeroSubTab('codex');
        });
    });
    document.querySelectorAll('[data-open-equip-bag]').forEach(btn => {
        btn.addEventListener('click', () => openInventoryModal('equipment').catch(e => showToast(e.message, true)));
    });
    document.querySelectorAll('[data-open-quests]').forEach(btn => {
        btn.addEventListener('click', () => openQuestsModal().catch(e => showToast(e.message, true)));
    });
    document.querySelectorAll('[data-open-pvp-rank]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.pvpTab = 'leaderboard';
            openPvpModal().catch(e => showToast(e.message, true));
        });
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
        const shop = state.shopData;
        const isPaid = shop && shop.refreshesUsedToday >= shop.freeRefreshLimit;
        if (isPaid) {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Làm Mới',
                sectionTitle: 'Làm mới Cửa Hàng',
                icon: '🔄',
                iconBg: 'linear-gradient(180deg,#bfdbfe,#3b82f6)',
                title: `Làm mới toàn bộ vật phẩm (${shop.paidRefreshGems}💎)`,
                desc: 'Đã hết lượt làm mới miễn phí hôm nay.',
                note: `Tiêu hao ${shop.paidRefreshGems} 💎 Kim Cương để làm mới lại tất cả mặt hàng.`,
                cancelLabel: 'Hủy',
                confirmLabel: `Làm mới (${shop.paidRefreshGems}💎)`,
                confirmTone: 'yellow'
            });
            if (!ok) return;
        }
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

    document.getElementById('btnGoArtifacts').addEventListener('click', (e) => {
        e.stopPropagation();
        openFormationArtifactPickerModal();
    });

    const btnFormRightArt = document.getElementById('btnFormRightArt');
    if (btnFormRightArt) {
        btnFormRightArt.addEventListener('click', () => {
            openFormationArtifactPickerModal();
        });
    }

    const btnArtGoForm = document.getElementById('btnArtifactsGoFormation');
    if (btnArtGoForm) {
        btnArtGoForm.addEventListener('click', () => {
            switchTab('formation');
        });
    }

    document.getElementById('btnLobbyQuickFight').addEventListener('click', () => {
        const nextStage = Math.min(state.data.stages.length, state.data.profile.highestClearedStage + 1);
        startStageBattle(nextStage);
    });

    document.querySelectorAll('.modal-backdrop').forEach(backdrop => {
        backdrop.addEventListener('click', (e) => {
            if (e.target === backdrop) {
                if (backdrop.id === 'itemSelectModal') {
                    closeItemSelectModal();
                } else if (backdrop.id === 'heroModal') {
                    closeHeroModal();
                } else {
                    backdrop.style.display = 'none';
                }
            }
        });
    });

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            const confirmModal = document.getElementById('hvConfirmModal');
            if (confirmModal && confirmModal.style.display !== 'none') {
                closeComicConfirmModal(false);
                return;
            }
            const upgModal = document.getElementById('hvUpgradeModal');
            if (upgModal && upgModal.style.display !== 'none') {
                closeComicUpgradeModal();
                return;
            }
            const skillPop = document.getElementById('skillDetailPopup');
            if (skillPop && skillPop.style.display !== 'none') {
                closeSkillDetailPopup();
                return;
            }
            const sumRate = document.getElementById('summonRatePopup');
            if (sumRate && sumRate.style.display !== 'none') {
                sumRate.style.display = 'none';
                return;
            }
            const sumCard = document.getElementById('summonResultCard');
            if (sumCard && sumCard.style.display !== 'none') {
                if (typeof summonSkipNow === 'function') {
                    summonSkipNow();
                } else {
                    cancelSummonReveal();
                    sumCard.style.display = 'none';
                }
                return;
            }
            const topPicker = document.getElementById('itemSelectModal');
            if (topPicker && topPicker.style.display !== 'none') {
                closeItemSelectModal();
                return;
            }
            const openBackdrops = Array.from(document.querySelectorAll('.modal-backdrop'))
                .filter(b => b.style.display !== 'none');
            const topModal = openBackdrops[openBackdrops.length - 1];
            if (topModal) {
                if (topModal.id === 'heroModal') {
                    closeHeroModal();
                } else {
                    topModal.style.display = 'none';
                }
            }
        }
    });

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

    document.querySelectorAll('#formationFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#formationFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.formationFactionFilter = chip.dataset.faction;
            renderFormation();
        });
    });

    const toggleFormInfo = () => {
        const pop = document.getElementById('formInfoPop');
        if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
    };
    document.getElementById('btnToggleFormAura')?.addEventListener('click', toggleFormInfo);
    document.getElementById('btnToggleFormCounter')?.addEventListener('click', toggleFormInfo);

    document.getElementById('btnAutoFormation')?.addEventListener('click', () => {
        const top5 = (state.data?.heroes || [])
            .slice()
            .sort((a, b) => ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0)) || (b.level - a.level))
            .slice(0, 5);
        state.draftSlots = new Array(5).fill(null);
        top5.forEach((hero, i) => { state.draftSlots[i] = hero.id; });
        state.formationDirty = true;
        renderFormation();
        showToast('Đã tự động xếp 5 anh hùng mạnh nhất! Nhấn "Lưu bày trận" để lưu.');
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

    const SUMMON_FACTION_ICONS = { SCIENCE: '⚙️', MAGIC: '✦', COMBAT: '✊', DEMON: '👁️', DIVINE: '☀️' };
    const buildTarotCardHtml = (p, idx, startRevealed, isSingle) => {
        const stars = p.rarity === 'SSR' ? 5 : (p.rarity === 'SR' ? 4 : 3);
        const starIcons = '★'.repeat(stars);
        const fIco = SUMMON_FACTION_ICONS[p.faction] || '✦';
        const imgUrl = assetLoader.getHeroImage(p.assetKey)?.src || '';
        const media = imgUrl
            ? `<img src="${escapeHtml(imgUrl)}" alt="${escapeHtml(p.name)}" class="hv-tarot-img">`
            : `<div class="hv-tarot-fb" style="background:${p.factionColor}">${escapeHtml((p.name || '?')[0])}</div>`;
        const tagHtml = p.newHero
            ? `<span class="hv-tarot-tag is-new">MỚI</span>`
            : '';
        const is5Star = stars >= 5;
        return `
            <div class="hv-tarot-flip-slot${startRevealed ? ' is-revealed' : ' is-facedown'}${is5Star ? ' is-5star-slot' : ''}${isSingle ? ' is-single' : ''}" data-pull-idx="${idx}" data-rarity="${escapeHtml(p.rarity)}">
                <div class="hv-tarot-flipper">
                    <div class="hv-tarot-face hv-tarot-face-front">
                        <div class="hv-tarot-wrap${is5Star ? ' is-5star' : ''}${isSingle ? ' is-single' : ''}">
                            <div class="hv-tarot-card rarity-${escapeHtml(p.rarity)}${is5Star ? ' is-5star' : ''}${isSingle ? ' is-single' : ''}">
                                <div class="hv-tarot-inner">
                                    <div class="hv-tarot-art">
                                        ${media}
                                        <span class="hv-tarot-faction" style="background:${escapeHtml(p.factionColor || '#38bdf8')}">${fIco}</span>
                                        <span class="hv-tarot-spark">✦</span>
                                        ${tagHtml}
                                    </div>
                                    <div class="hv-tarot-ribbon"><span>${escapeHtml(p.name)}</span></div>
                                    <div class="hv-tarot-stars">${starIcons}</div>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div class="hv-tarot-face hv-tarot-face-back">
                        <div class="hv-tarot-back-shell">
                            <div class="hv-tarot-back-inner">
                                <div class="hv-tarot-back-ring">✦</div>
                                <span class="hv-tarot-back-lbl">Academy</span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        `;
    };

    let summonRevealToken = 0;
    let summonRevealTimers = [];
    let summonSkipNow = null;

    const cancelSummonReveal = () => {
        summonRevealToken++;
        for (const t of summonRevealTimers) clearTimeout(t);
        summonRevealTimers = [];
        summonSkipNow = null;
    };

    const renderSummonGridCards = (pulls, startRevealed) => {
        const grid = document.getElementById('summonResultGrid');
        if (!grid) return;
        grid.style.display = '';
        if (pulls.length === 10) {
            // Iconic Học Viện Bá Vương 3-4-3 staggered vertical diamond formation
            const leftCol = [1, 4, 7].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            const midCol = [0, 3, 6, 9].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            const rightCol = [2, 5, 8].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            grid.className = 'hv-sum-tarot-formation is-ten';
            grid.innerHTML = `
                <div class="hv-tarot-col side-col">${leftCol}</div>
                <div class="hv-tarot-col center-col">${midCol}</div>
                <div class="hv-tarot-col side-col">${rightCol}</div>
            `;
        } else {
            grid.className = 'hv-sum-tarot-formation is-single-wrap';
            grid.innerHTML = pulls.map((p, idx) => buildTarotCardHtml(p, idx, startRevealed, pulls.length === 1)).join('');
        }
    };

    const finishSummonRevealImmediately = () => {
        cancelSummonReveal();
        const topBar = document.getElementById('summonFlipTopBar');
        const actions = document.getElementById('summonResultActions');
        const grid = document.getElementById('summonResultGrid');
        if (grid) {
            grid.querySelectorAll('.hv-tarot-flip-slot').forEach(slot => {
                slot.classList.remove('is-facedown', 'is-flipping');
                slot.classList.add('is-revealed');
            });
        }
        if (topBar) topBar.style.display = 'none';
        if (actions) actions.style.display = 'flex';
    };

    const playInGridCardByCardFlip = (pulls) => {
        cancelSummonReveal();
        const myToken = summonRevealToken;
        const topBar = document.getElementById('summonFlipTopBar');
        const counterEl = document.getElementById('summonRevealCounter');
        const actions = document.getElementById('summonResultActions');
        const grid = document.getElementById('summonResultGrid');

        // 1. Render ALL 10 (or 1) cards FACE-DOWN in their exact 3-4-3 positions
        renderSummonGridCards(pulls, false);
        if (topBar) topBar.style.display = 'flex';
        if (counterEl) counterEl.textContent = `Đang mở: 0 / ${pulls.length}`;
        if (actions) actions.style.display = 'none';

        let revealedCount = 0;
        const flipSlotElement = (slotEl) => {
            if (!slotEl || slotEl.classList.contains('is-revealed') || slotEl.classList.contains('is-flipping')) {
                return false;
            }
            slotEl.classList.remove('is-facedown');
            slotEl.classList.add('is-flipping');
            revealedCount++;
            if (counterEl) counterEl.textContent = `Đang mở: ${revealedCount} / ${pulls.length}`;

            const isSsr = slotEl.dataset.rarity === 'SSR';
            const settleTimer = setTimeout(() => {
                if (myToken !== summonRevealToken) return;
                slotEl.classList.remove('is-flipping');
                slotEl.classList.add('is-revealed');
            }, isSsr ? 780 : 620);
            summonRevealTimers.push(settleTimer);
            return true;
        };

        // Allow manual tap on any face-down card to flip it immediately too
        if (grid) {
            grid.querySelectorAll('.hv-tarot-flip-slot').forEach(slotEl => {
                slotEl.onclick = () => {
                    if (myToken !== summonRevealToken) return;
                    flipSlotElement(slotEl);
                    if (revealedCount >= pulls.length) {
                        const doneTimer = setTimeout(() => {
                            if (myToken !== summonRevealToken) return;
                            finishSummonRevealImmediately();
                        }, 650);
                        summonRevealTimers.push(doneTimer);
                    }
                };
            });
        }

        summonSkipNow = () => {
            if (myToken !== summonRevealToken) return;
            finishSummonRevealImmediately();
        };

        // 2. Flip cards sequentially 1 -> 10 (one card spins and reveals at a time)
        const flipNext = (idx) => {
            if (myToken !== summonRevealToken) return;
            if (idx >= pulls.length) {
                const doneTimer = setTimeout(() => {
                    if (myToken !== summonRevealToken) return;
                    finishSummonRevealImmediately();
                }, 420);
                summonRevealTimers.push(doneTimer);
                return;
            }
            const slotEl = grid?.querySelector(`.hv-tarot-flip-slot[data-pull-idx="${idx}"]`);
            const alreadyDone = !flipSlotElement(slotEl);
            const isSsr = pulls[idx]?.rarity === 'SSR';
            const stepDelay = alreadyDone ? 40 : (isSsr ? 860 : 520);
            const nextTimer = setTimeout(() => flipNext(idx + 1), stepDelay);
            summonRevealTimers.push(nextTimer);
        };

        // Brief pause so user clearly sees all 10 face-down cards before Card 1 begins spinning
        const startTimer = setTimeout(() => flipNext(0), 260);
        summonRevealTimers.push(startTimer);
    };

    const handleSummon = (count) => withActionLock(async () => {
        try {
            const curHeroes = (state.data?.heroes || []).length;
            const maxSlots = state.data?.profile?.maxHeroSlots || 100;
            if (curHeroes + count > maxSlots) {
                showToast(`Kho tướng không đủ chỗ trống (${curHeroes}/${maxSlots}, cần ${count} ô trống)! Hãy Tách mảnh, Phân rã hoặc Thức Tỉnh bớt tướng.`, true);
                return;
            }
            const skipAnim = Boolean(document.getElementById('chkSummonSkip')?.checked);
            const res = await GameApi.summon(count);
            const card = document.getElementById('summonResultCard');
            const pulls = res.pulls || [];
            card.style.display = 'flex';

            if (skipAnim) {
                cancelSummonReveal();
                renderSummonGridCards(pulls, true);
                const topBar = document.getElementById('summonFlipTopBar');
                const actions = document.getElementById('summonResultActions');
                if (topBar) topBar.style.display = 'none';
                if (actions) actions.style.display = 'flex';
            } else {
                playInGridCardByCardFlip(pulls);
            }

            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    });

    document.getElementById('btnSkipSummonReveal')?.addEventListener('click', (e) => {
        e.stopPropagation();
        if (typeof summonSkipNow === 'function') summonSkipNow();
    });

    document.getElementById('btnSummon1').addEventListener('click', () => handleSummon(1));
    document.getElementById('btnSummon10').addEventListener('click', () => handleSummon(10));
    document.getElementById('btnSummonAgain10')?.addEventListener('click', () => handleSummon(10));
    document.getElementById('btnCloseSummonResult')?.addEventListener('click', () => {
        cancelSummonReveal();
        document.getElementById('summonResultCard').style.display = 'none';
    });
    document.getElementById('summonResultCard')?.addEventListener('click', (e) => {
        if (e.target.id === 'summonResultCard') {
            if (typeof summonSkipNow === 'function') {
                summonSkipNow();
            } else {
                cancelSummonReveal();
                e.target.style.display = 'none';
            }
        }
    });
    document.getElementById('btnSummonBack')?.addEventListener('click', () => switchTab('lobby'));
    document.getElementById('btnSummonToCodex')?.addEventListener('click', () => {
        switchTab('heroes');
        switchHeroSubTab('codex');
    });
    const sumRatePop = document.getElementById('summonRatePopup');
    const openSumRates = () => { if (sumRatePop) sumRatePop.style.display = 'flex'; };
    document.getElementById('btnSummonRateInfo')?.addEventListener('click', openSumRates);
    document.getElementById('btnSummonPityInfo')?.addEventListener('click', openSumRates);
    document.getElementById('btnCloseSummonRatePop')?.addEventListener('click', () => {
        if (sumRatePop) sumRatePop.style.display = 'none';
    });
    sumRatePop?.addEventListener('click', (e) => {
        if (e.target === sumRatePop) sumRatePop.style.display = 'none';
    });

    const summonBannerArt = {
        standard: '/assets/heroes/mag_lyra.jpg?v=hd1024',
        premium: '/assets/heroes/div_tohka.jpg?v=hd1024',
        divine: '/assets/heroes/div_gilgamesh.jpg?v=hd1024_gil2'
    };
    document.querySelectorAll('.hv-sum-tab').forEach(btn => {
        btn.addEventListener('click', () => {
            document.querySelectorAll('.hv-sum-tab').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            const img = document.getElementById('summonShowcaseImg');
            if (img) img.src = summonBannerArt[btn.dataset.sumtab] || summonBannerArt.premium;
        });
    });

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

    document.getElementById('btnSpeedToggle').addEventListener('click', () => {
        state.speedMultiplier = state.speedMultiplier >= 3 ? 1 : state.speedMultiplier + 1;
        syncBattleSpeedButton();
        battleRenderer?.setSpeed(state.speedMultiplier);
    });

    document.getElementById('btnSkipBattle').addEventListener('click', () => {
        if (battleRenderer && !battleRenderer.completeDispatched) {
            battleRenderer.skipToEnd();
            return;
        }
        const modal = document.getElementById('battleResultModal');
        if (modal && state.lastReport) {
            modal.style.display = 'flex';
        }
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
