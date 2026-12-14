// Module app/shell.js — renderAll, switchTab, thông báo badge, header, Sảnh chính (lobby), AFK tick, điều hướng tab tướng

import { GameApi } from '../api.js?v=hvbv125';
import { mountHeroDetailIdleCanvas } from '../idle-animator.js?v=hvbv145';
import { assetLoader, escapeHtml, findHero, fmtCompact, fmtDuration, fmtNum, heroAvatarHtml, showToast, state } from './core.js';
import { renderArtifacts, renderCodex, renderHeroes } from './heroes.js';
import { renderDuelDisk } from './duel-disk.js';
import { closeHeroModal, renderCodexModal, renderHeroModal } from './hero-modal.js';
import { renderFormation } from './formation.js';
import { renderAwakenLab } from './awaken-lab.js';
import { renderStages, renderSummon, setBattleExpanded, tickSummonCountdown } from './battle.js';
import { isIdleVisible, renderIdleHud, showBattleHome, stopIdleScene } from './idle.js';
import { refreshPveOverview } from './pve.js';
import { openInventoryModal } from './inventory.js';
import { renderInventoryModal } from './bag-shop.js';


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
    if (state.activeTab === 'summon') tickSummonCountdown();
    if (isIdleVisible()) renderIdleHud();
}

// Epic 11 / BL-53 — Túi & Bang Hội là "màn" như bản gốc: nằm giữa thanh trên và thanh dưới (không che HUD / nav)
const DOCKED_SCREENS = {
    bag: { el: 'inventoryModal', nav: 'btnNavBag' },
    guild: { el: 'guildModal', nav: 'btnNavGuild' },
    // Epic 12 / BL-56, BL-58: Cửa hàng & Đấu Trường là màn toàn màn hình (giữ HUD + thanh dưới) như bản gốc
    shop: { el: 'shopModal', nav: null },
    forge: { el: 'forgeScreen', nav: null }, // Epic 12 / BL-57 — màn Đúc (tạo bởi app/forge.js)
    // Epic 13: Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện (tạo bởi app/treasure.js, faction-summon.js, bounty.js)
    treasure: { el: 'treasureScreen', nav: null },
    fsummon: { el: 'factionSummonScreen', nav: null },
    bounty: { el: 'bountyScreen', nav: null },
    pvp: { el: 'pvpModal', nav: null }
};

function activeDockedScreen() {
    for (const [key, cfg] of Object.entries(DOCKED_SCREENS)) {
        const el = document.getElementById(cfg.el);
        if (el && el.classList.contains('hv-docked-screen') && el.style.display !== 'none') return key;
    }
    return null;
}

function layoutDockedScreen(el) {
    const shellEl = document.querySelector('.phone-shell');
    const hud = document.querySelector('.top-bar');
    const nav = document.querySelector('.bottom-nav');
    if (!shellEl || !hud || !nav) return;
    const s = shellEl.getBoundingClientRect();
    const h = hud.getBoundingClientRect();
    const n = nav.getBoundingClientRect();
    const set = (prop, val) => el.style.setProperty(prop, val, 'important');
    set('top', `${Math.round(h.bottom)}px`);
    set('left', `${Math.round(s.left)}px`);
    set('right', 'auto');
    set('bottom', 'auto');
    set('width', `${Math.round(s.width)}px`);
    set('height', `${Math.max(0, Math.round(n.top - h.bottom))}px`);
}

function dockScreen(key) {
    const cfg = DOCKED_SCREENS[key];
    const el = cfg && document.getElementById(cfg.el);
    if (!el) return;
    for (const other of Object.keys(DOCKED_SCREENS)) {
        if (other !== key) undockScreen(other);
    }
    el.classList.add('hv-docked-screen');
    el.style.display = 'flex';
    layoutDockedScreen(el);
    syncBottomNavActive();
}

function undockScreen(key) {
    const keys = key ? [key] : Object.keys(DOCKED_SCREENS);
    for (const k of keys) {
        const el = document.getElementById(DOCKED_SCREENS[k].el);
        if (!el || !el.classList.contains('hv-docked-screen')) continue;
        el.style.display = 'none';
        el.classList.remove('hv-docked-screen');
        ['top', 'left', 'right', 'bottom', 'width', 'height'].forEach(p => el.style.removeProperty(p));
    }
    syncBottomNavActive();
}

window.addEventListener('resize', () => {
    const key = activeDockedScreen();
    if (key) layoutDockedScreen(document.getElementById(DOCKED_SCREENS[key].el));
});

document.addEventListener('hv:battle-view', () => syncBottomNavActive());

function syncBottomNavActive() {
    const dockedKey = activeDockedScreen();
    const docked = dockedKey === 'bag' || dockedKey === 'guild' ? dockedKey : null; // màn không có nút riêng giữ nguyên nút đang sáng
    // Epic 12 / BL-55: tab Ra Trận (cảnh treo máy / bản đồ ải) và Mạo Hiểm (Tháp, Tháp Hệ, Phó Bản, Boss) dùng chung tab-battle
    const adventure = state.activeTab === 'battle' && state.battleView === 'list' && state.pveSubTab && state.pveSubTab !== 'campaign';
    document.querySelectorAll('.nav-btn[data-nav]').forEach(b => {
        const isHeroNav = b.dataset.nav === 'heroes';
        let active = !docked && (isHeroNav
            ? (state.activeTab === 'heroes' && state.heroSubTab !== 'artifacts')
            : (b.dataset.nav === state.activeTab));
        if (b.dataset.nav === 'battle' && adventure) active = false;
        b.classList.toggle('active', active);
    });
    document.getElementById('btnNavAdventure')?.classList.toggle('active', !docked && adventure);
    const navArt = document.getElementById('btnNavArtifacts');
    if (navArt) {
        navArt.classList.toggle('active', !docked && state.activeTab === 'heroes' && state.heroSubTab === 'artifacts');
    }
    for (const [key, cfg] of Object.entries(DOCKED_SCREENS)) {
        if (cfg.nav) document.getElementById(cfg.nav)?.classList.toggle('active', docked === key);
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

// Nhóm 2 — bản gốc hiển thị độ hiếm bằng sao (3★/4★/5★) và có dòng "Tư chất" (số tự đặt: 3★=10, 4★=12, 5★=15).
const RARITY_STARS = { R: 3, SR: 4, SSR: 5 };
const RARITY_APTITUDE = { R: 10, SR: 12, SSR: 15 };
function rarityStarLabel(rarity) {
    return `${RARITY_STARS[rarity] || 3}★`;
}
function heroAptitude(rarity) {
    return RARITY_APTITUDE[rarity] || 10;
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

function switchTab(tabName) {
    state.activeTab = tabName;
    undockScreen();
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
        viewport.classList.toggle('battle-idle-fullbleed', tabName === 'battle');
        viewport.classList.toggle('awaken-lab-fullbleed', tabName === 'awaken-lab');
    }
    if (tabName === 'awaken-lab') {
        renderAwakenLab();
    }
    if (tabName !== 'battle') {
        setBattleExpanded(false);
        stopIdleScene();
    } else {
        const fighting = document.getElementById('arenaView')?.style.display !== 'none';
        setBattleExpanded(fighting);
        if (!fighting) showBattleHome();
    }
    if (tabName === 'battle' && state.pveSubTab !== 'campaign') {
        refreshPveOverview().catch(e => showToast(e.message, true));
    }
}

export {
    renderAll, updateNotificationBadges, refreshNotificationBadges, updateAfkTick, switchHeroSubTab,
    formatStarTierLabel, renderTileStarsHtml, switchTab, dockScreen, undockScreen, rarityStarLabel, heroAptitude
};
