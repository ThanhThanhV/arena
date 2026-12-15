// Module app/battle.js — Chiêu mộ, chọn ải, HUD đấu trường, phát trận (battleRenderer), kết thúc trận

import { BattleCanvasRenderer } from '../battle-canvas.js?v=hvbv147';
import { GameApi } from '../api.js?v=hvbv125';
import { renderDuelMonsterIcon } from '../item-icons.js?v=hvbv148';
import { assetLoader, escapeHtml, fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { refreshNotificationBadges, switchTab } from './shell.js';
import { openDuelMonsterDetailModal } from './duel-disk.js';
import { refreshPveOverview, switchPveSubTab } from './pve.js';
import { openGuildModal, openPvpModal } from './social.js';
import { showBattleHome, stopIdleScene } from './idle.js';
import { showVsIntro } from './vs-intro.js';

let battleRenderer = null;

// Epic 11 / BL-51 — 3 banner Triệu Hồi theo bản gốc (Thường / Cao cấp / Tình bạn) + điểm triệu hồi 1000.
const SUMMON_BANNER_META = {
    NORMAL: {
        icon: '🎟️', rates: '5★ 0,4% • 4★ 1,5% • 3★ 98,1%',
        currency: (i) => i.normalTickets, currencyName: 'Vé Triệu Hồi Thường',
        cost1: (i) => (i.freeNormalAvailable ? 'Miễn phí' : '1'), cost10: () => '10',
        free: (i) => i.freeNormalAvailable
    },
    PREMIUM: {
        icon: '🎫', rates: '5★ 10% • 4★ 13% • 3★ 77%',
        currency: (i) => i.premiumTickets, currencyName: 'Vé Chiêu Mộ',
        cost1: (i) => (i.freePremiumAvailable ? 'Miễn phí' : (i.premiumTickets >= 1 ? '1' : `${fmtNum(i.premiumGemCostSingle)} 💎`)),
        cost10: (i) => (i.premiumTickets >= 10 ? '10' : `${fmtNum(i.premiumGemCostTen)} 💎`),
        free: (i) => i.freePremiumAvailable
    },
    FRIENDSHIP: {
        icon: '💗', rates: '5★ 1% • 4★ 13,5% • 3★ 85,5%',
        currency: (i) => i.friendshipPoints, currencyName: 'Điểm Tình Bạn',
        cost1: (i) => String(i.friendshipCostPerPull), cost10: (i) => String(i.friendshipCostPerPull * 10),
        free: () => false
    }
};

let summonInfoLoading = false;

function loadSummonInfo() {
    if (summonInfoLoading) return;
    summonInfoLoading = true;
    GameApi.getSummonInfo()
        .then((info) => setSummonInfo(info))
        .catch(() => {})
        .finally(() => { summonInfoLoading = false; });
}

function setSummonInfo(info) {
    if (!info) return;
    state.summonInfo = info;
    state.summonInfoAt = Date.now();
    renderSummon();
}

function fmtHms(sec) {
    const s = Math.max(0, Math.floor(sec));
    const h = String(Math.floor(s / 3600)).padStart(2, '0');
    const m = String(Math.floor((s % 3600) / 60)).padStart(2, '0');
    const ss = String(s % 60).padStart(2, '0');
    return `${h}:${m}:${ss}`;
}

/** Gọi mỗi giây (shell.updateAfkTick) để chạy đồng hồ "Miễn phí sau". */
function tickSummonCountdown() {
    const info = state.summonInfo;
    const el = document.getElementById('pityText');
    if (!info || !el) return;
    const left = info.secondsUntilFreeReset - (Date.now() - (state.summonInfoAt || Date.now())) / 1000;
    if (left <= 0 && state.activeTab === 'summon') {
        loadSummonInfo();
        return;
    }
    el.textContent = fmtHms(left);
}

function renderSummon() {
    const banner = state.summonBanner || 'PREMIUM';
    const info = state.summonInfo;
    if (!info || Date.now() - (state.summonInfoAt || 0) > 15000) {
        loadSummonInfo(); // tải/ làm mới (vé thường & điểm tình bạn thay đổi khi nhận Rương treo máy)
    }
    if (!info) return;
    const meta = SUMMON_BANNER_META[banner] || SUMMON_BANNER_META.PREMIUM;

    document.querySelectorAll('#tab-summon .hv-sum-tab').forEach((b) => {
        b.classList.toggle('active', b.dataset.sumtab === banner);
    });
    const setText = (id, txt) => { const el = document.getElementById(id); if (el) el.textContent = txt; };
    const showDot = (id, on) => { const el = document.getElementById(id); if (el) el.style.display = on ? 'block' : 'none'; };
    showDot('badgeSummonNormalDot', info.freeNormalAvailable || info.normalTickets >= 10);
    showDot('badgeSummonTabDot', info.freePremiumAvailable || info.premiumTickets >= 10);
    showDot('badgeSummonFriendDot', info.friendshipPoints >= info.friendshipCostPerPull * 10);

    setText('summonRateCaption', meta.rates);
    const freeCap = document.getElementById('summonFreeCaption');
    if (freeCap) freeCap.style.visibility = banner === 'FRIENDSHIP' || meta.free(info) ? 'hidden' : 'visible';
    tickSummonCountdown();

    // Headline giống bản gốc: Cao cấp hiển thị số lượt còn lại tới 5★ chắc chắn
    const headline = document.getElementById('summonHeadline');
    const subline = document.getElementById('summonSubline');
    if (headline && subline) {
        if (banner === 'PREMIUM') {
            const remain = Math.max(1, info.pityThreshold - info.pityCounter);
            headline.innerHTML = `<span class="hv-sum-gold" id="summonPityRemain">${remain}</span> lần triệu hồi nhận anh hùng <span class="hv-sum-gold">5 sao</span>`;
            subline.innerHTML = 'Triệu hồi <strong>x10</strong> đảm bảo ít nhất <strong>1 anh hùng 5★</strong>';
        } else if (banner === 'NORMAL') {
            headline.innerHTML = 'Triệu hồi <span class="hv-sum-gold">thường</span> mỗi ngày';
            subline.innerHTML = '<strong>1</strong> lượt miễn phí mỗi ngày • Vé rơi từ Rương treo máy';
        } else {
            headline.innerHTML = 'Triệu hồi <span class="hv-sum-gold">tình bạn</span>';
            subline.innerHTML = `Mỗi lượt tốn <strong>${info.friendshipCostPerPull}</strong> Điểm Tình Bạn 💗`;
        }
    }

    // Điểm triệu hồi 1000 (biểu tượng 💝 bên phải)
    const pts = info.summonPoints || 0;
    const goal = info.summonPointsGoal || 1000;
    const pct = Math.min(100, Math.round((pts / goal) * 100));
    setText('summonPityRingText', `${fmtNum(pts)}/${fmtNum(goal)}`);
    const ring = document.getElementById('summonPityChestRing');
    if (ring) ring.style.setProperty('--pity-pct', `${pct}%`);
    const rail = document.getElementById('btnSummonPityInfo');
    if (rail) rail.classList.toggle('ready', pts >= goal);

    const cur = meta.currency(info) || 0;
    setText('summonTicketIcon', meta.icon);
    setText('summonTicketCounter', fmtCompact(cur));
    const badge = document.getElementById('summonTicketBadge');
    if (badge) badge.title = `${meta.currencyName}: ${fmtNum(cur)}`;

    const cost1 = meta.cost1(info);
    setText('summon1Icon', cost1 === 'Miễn phí' ? '🆓' : meta.icon);
    setText('summon1Cost', cost1);
    setText('summon10Icon', meta.icon);
    setText('summon10Cost', meta.cost10(info));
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
    return { playerName, playerPower, enemyPower };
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
    document.getElementById('idleView').style.display = 'none';
    stopIdleScene();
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
    const hudInfo = renderArenaHudFromReport(report, context);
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

    battleRenderer.stop();
    // Nhóm 2: màn chuẩn bị trận (VS + đội địch trên sân) trước khi phát diễn hoạt.
    showVsIntro(report, { ...hudInfo, enemyName: stageTitleEl?.textContent || 'Phe địch' }).then(choice => {
        if (runSeq !== state.battleRunSeq) return;
        battleRenderer.setSpeed(state.speedMultiplier);
        battleRenderer.playReport(report, { artifact: artifactOpt, duelDisk: state.data?.duelDisk || null });
        if (choice === 'skip') battleRenderer.skipToEnd();
    });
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
            setBattleExpanded(false);
            showBattleHome();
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

export {
    loadSummonInfo, setSummonInfo, tickSummonCountdown,
    battleRenderer, renderSummon, renderStages, startStageBattle, setBattleExpanded, syncBattleSpeedButton,
    launchArenaReport, runNextStageOrFloor
};
