import { GameApi } from './api.js';
import { AssetLoader } from './asset-loader.js';
import { BattleCanvasRenderer } from './battle-canvas.js';

const state = {
    data: null,
    activeTab: 'lobby',
    heroSubTab: 'heroes',
    pveSubTab: 'campaign',
    shopTab: 'general',
    heroFactionFilter: 'ALL',
    equipSlotFilter: 'ALL',
    selectedHeroId: null,
    pickerSlotType: null,
    draftPattern: 'BALANCED',
    draftSlots: new Array(6).fill(null),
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
    pvpDefenseDraft: new Array(6).fill(null),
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

function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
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
        state.draftSlots = state.data.formationSlots.map(s => s.heroInstanceId);
    } else {
        const validIds = new Set(state.data.heroes.map(h => h.id));
        state.draftSlots = state.draftSlots.map(id => (id && validIds.has(id) ? id : null));
    }
    renderAll();
}

function renderAll() {
    if (!state.data) return;
    renderHeader();
    renderLobby();
    renderHeroes();
    renderEquipments();
    renderArtifacts();
    renderFormation();
    renderSummon();
    renderStages();
    if (state.selectedHeroId) {
        const h = findHero(state.selectedHeroId);
        if (h) {
            renderHeroModal(h);
        } else {
            state.selectedHeroId = null;
            document.getElementById('heroModal').style.display = 'none';
        }
    }
}

function renderHeader() {
    const p = state.data.profile;
    document.getElementById('playerName').textContent = p.username;
    document.getElementById('playerLevelBadge').textContent = `Lv.${p.playerLevel}`;
    document.getElementById('totalPowerText').textContent = fmtNum(state.data.totalTeamPower);
    document.getElementById('resGold').textContent = fmtNum(p.gold);
    document.getElementById('resExp').textContent = fmtNum(p.heroExp);
    document.getElementById('resStones').textContent = fmtNum(p.breakthroughStones);
    document.getElementById('resGems').textContent = fmtNum(p.gems);
    document.getElementById('resTickets').textContent = fmtNum(p.summonTickets);
    document.getElementById('soulCoinsText').textContent = fmtNum(p.soulCoins);
    document.getElementById('topVipLevel').textContent = String(p.vipLevel ?? 0);
    const accLabel = state.authStatus?.authenticated ? state.authStatus.username : 'Khách';
    document.getElementById('topAccountLabel').textContent = accLabel;
}

function renderLobby() {
    const p = state.data.profile;
    const afk = state.data.afkStatus;
    const nextStageNum = Math.min(state.data.stages.length, p.highestClearedStage + 1);
    const stage = state.data.stages.find(s => s.stageNumber === nextStageNum) || state.data.stages[0];

    document.getElementById('lobbyStageTitle').textContent = stage.title;
    document.getElementById('lobbyStageSub').textContent = `Lực chiến đề nghị: ${fmtNum(stage.recommendedPower)} • Sản lượng AFK: ${fmtNum(Math.round(afk.goldPerMin))} Vàng/phút`;
    document.getElementById('afkRateText').textContent = `Tốc độ ải ${afk.currentAfkStageCode}: ${fmtNum(Math.round(afk.goldPerMin))} Vàng/phút • ${fmtNum(Math.round(afk.expPerMin))} EXP/phút`;
    document.getElementById('quickBattleRemain').textContent = Math.max(0, p.quickBattleMaxDaily - p.quickBattleUsedToday);

    const aura = state.data.activeAura;
    document.getElementById('lobbyAuraBanner').innerHTML = `<strong>${aura.name}:</strong> ${aura.description}`;

    const strip = document.getElementById('lobbySquadStrip');
    strip.innerHTML = '';
    for (const slot of state.data.formationSlots) {
        const hero = slot.heroInstanceId ? findHero(slot.heroInstanceId) : null;
        const div = document.createElement('div');
        div.className = 'mini-slot';
        if (hero) {
            div.innerHTML = `
                <div style="display:flex;justify-content:center;margin-bottom:4px;">${heroAvatarHtml(hero, 32)}</div>
                <div style="font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${hero.name}</div>
                <div style="color:#94a3b8;">Lv.${hero.level}</div>
            `;
        } else {
            div.innerHTML = `<div class="dot" style="background:#334155;color:#94a3b8;width:32px;height:32px;border-radius:10px;">+</div><div style="color:#64748b;">Trống</div>`;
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
}

function switchHeroSubTab(subTab) {
    state.heroSubTab = subTab;
    document.querySelectorAll('.subtab-btn[data-herotab]').forEach(b => {
        b.classList.toggle('active', b.dataset.herotab === subTab);
    });
    document.getElementById('subtab-heroes').style.display = subTab === 'heroes' ? 'block' : 'none';
    document.getElementById('subtab-equipment').style.display = subTab === 'equipment' ? 'block' : 'none';
    document.getElementById('subtab-artifacts').style.display = subTab === 'artifacts' ? 'block' : 'none';
}

function renderHeroes() {
    const heroes = state.data.heroes.filter(h =>
        state.heroFactionFilter === 'ALL' || h.faction === state.heroFactionFilter
    );
    document.getElementById('heroCountText').textContent = state.data.heroes.length;

    const grid = document.getElementById('heroGrid');
    grid.innerHTML = '';
    for (const h of heroes) {
        const card = document.createElement('div');
        card.className = 'hero-card';
        card.style.borderColor = h.rarityColor;
        card.innerHTML = `
            <span class="hero-lv-badge">Lv.${h.level}</span>
            <span class="hero-rarity-badge" style="color:${h.rarityColor}">${h.stars}★ ${h.rarity}</span>
            ${heroAvatarHtml(h, 54)}
            <div class="hero-card-name">${h.name}</div>
            <div class="hero-card-meta">${h.roleIcon} ${h.factionName}${h.equippedItems.length > 0 ? ` • ⚔️${h.equippedItems.length}` : ''}</div>
            <div class="hero-card-power">⚔️ ${fmtNum(h.stats.combatPower)}</div>
        `;
        card.addEventListener('click', () => {
            state.selectedHeroId = h.id;
            state.pickerSlotType = null;
            renderHeroModal(h);
            document.getElementById('heroModal').style.display = 'flex';
        });
        grid.appendChild(card);
    }
}

function renderEquipments() {
    const all = state.data.equipments || [];
    document.getElementById('equipCountText').textContent = all.length;

    const items = all.filter(eq => state.equipSlotFilter === 'ALL' || eq.slotType === state.equipSlotFilter);
    const grid = document.getElementById('equipmentGrid');
    grid.innerHTML = '';

    if (items.length === 0) {
        grid.innerHTML = '<div class="card" style="text-align:center;color:#94a3b8;font-size:12px;">Chưa có trang bị thuộc loại này. Hãy vượt ải để nhặt thêm!</div>';
        return;
    }

    for (const eq of items) {
        const owner = eq.equippedHeroId ? findHero(eq.equippedHeroId) : null;
        const card = document.createElement('div');
        card.className = 'equip-card';
        card.style.borderLeftColor = eq.gradeColor;

        const heroOpts = state.data.heroes
            .map(h => `<option value="${h.id}" ${eq.equippedHeroId === h.id ? 'selected' : ''}>${h.name} (${h.factionName})</option>`)
            .join('');

        card.innerHTML = `
            <div class="equip-head">
                <div>
                    <strong style="color:${eq.gradeColor};font-size:13px;">${eq.slotIcon} ${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}/${eq.maxEnhanceLevel}</strong>
                    <div style="font-size:11px;color:#cbd5e1;">${eq.setName} • ${formatEqStats(eq)}</div>
                </div>
                <span style="font-size:11px;color:${owner ? '#4ade80' : '#94a3b8'};">
                    ${owner ? `Đang mặc: ${owner.name}` : 'Chưa mặc'}
                </span>
            </div>
            <div class="equip-actions">
                <button class="btn btn-primary btn-xs btn-enh1" ${eq.enhanceLevel >= eq.maxEnhanceLevel ? 'disabled' : ''}>
                    +1 (${fmtNum(eq.enhanceGoldCost)}🪙)
                </button>
                <button class="btn btn-secondary btn-xs btn-enh5" ${eq.enhanceLevel >= eq.maxEnhanceLevel ? 'disabled' : ''}>+5</button>
                <button class="btn btn-gold btn-xs btn-forge" ${eq.canForge ? '' : 'disabled'}>
                    🔨 Rèn (${eq.forgeGoldCost > 0 ? fmtNum(eq.forgeGoldCost) + '🪙' : 'Max'})
                </button>
                ${owner ? `<button class="btn btn-secondary btn-xs btn-unequip">Tháo</button>` : ''}
                <select class="fodder-select eq-hero-pick" style="width:auto;padding:3px 6px;font-size:11px;">
                    <option value="">-- Mặc cho tướng --</option>
                    ${heroOpts}
                </select>
            </div>
        `;

        card.querySelector('.btn-enh1').onclick = () => runAction(() => GameApi.enhanceGear(eq.id, 1), 'Đã cường hóa +1!');
        card.querySelector('.btn-enh5').onclick = () => runAction(() => GameApi.enhanceGear(eq.id, 5), 'Đã cường hóa nhanh!');
        card.querySelector('.btn-forge').onclick = () => runAction(() => GameApi.forgeGear(eq.id), 'Rèn nâng phẩm chất thành công!');
        const unBtn = card.querySelector('.btn-unequip');
        if (unBtn) {
            unBtn.onclick = () => runAction(() => GameApi.unequipGear(eq.id), 'Đã tháo trang bị!');
        }
        card.querySelector('.eq-hero-pick').onchange = (ev) => {
            const hid = ev.target.value;
            if (hid) {
                runAction(() => GameApi.equipGear(eq.id, Number(hid)), 'Đã trang bị cho tướng!');
            }
        };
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

    let gearPickerHtml = '';
    if (state.pickerSlotType) {
        const candidates = (state.data.equipments || []).filter(eq =>
            eq.slotType === state.pickerSlotType && eq.equippedHeroId !== h.id
        );
        const currentInSlot = (h.equippedItems || []).find(eq => eq.slotType === state.pickerSlotType);
        gearPickerHtml = `
            <div style="background:rgba(15,23,42,0.85);border:1px solid #38bdf8;border-radius:10px;padding:8px;margin-bottom:8px;">
                <div class="row-between" style="margin-bottom:6px;">
                    <strong style="font-size:11px;color:#38bdf8;">Chọn trang bị cho ô ${state.pickerSlotType}</strong>
                    ${currentInSlot ? `<button class="btn btn-danger btn-xs" id="btnModalUnequipSlot">Tháo món đang mặc</button>` : ''}
                </div>
                ${candidates.length === 0 ? '<div style="font-size:11px;color:#94a3b8;">Không có món khác cùng loại.</div>' :
                    candidates.map(c => `
                        <div class="row-between" style="padding:4px 0;border-top:1px solid rgba(148,163,184,0.1);font-size:11px;">
                            <span><strong style="color:${c.gradeColor}">[${c.gradeName}] +${c.enhanceLevel}</strong> ${c.setName} (${formatEqStats(c)})</span>
                            <button class="btn btn-primary btn-xs btn-pick-gear" data-eqid="${c.id}">Mặc</button>
                        </div>
                    `).join('')
                }
            </div>
        `;
    }

    const fodderHeroes = state.data.heroes.filter(other =>
        other.id !== h.id && other.faction === h.faction && !other.deployedInFormation
    );
    const fodderOptions = fodderHeroes.map(f =>
        `<option value="${f.id}">${f.name} (${f.rarity} • Lv.${f.level})</option>`
    ).join('');

    body.innerHTML = `
        <div style="display:flex;gap:12px;align-items:center;margin-bottom:10px;">
            ${heroAvatarHtml(h, 68)}
            <div>
                <div style="font-size:11px;font-weight:800;color:${h.rarityColor}">${h.rarity} • ${stars} (${h.stars}/10★)</div>
                <h3 style="font-size:18px;">${h.name} <small style="font-weight:500;color:#94a3b8;">- ${h.title}</small></h3>
                <div style="font-size:12px;color:${h.factionColor};margin-top:2px;">
                    ${h.factionName} • ${h.roleIcon} ${h.roleName} • Bậc ${h.tier}/6 (Max Lv.${h.maxLevelForTier})
                </div>
                <div style="font-size:11px;color:#cbd5e1;margin-top:2px;">Mảnh: <strong>${h.shards}/${h.starUpShardCost}</strong> • Lực chiến: <strong style="color:#facc15">${fmtNum(h.stats.combatPower)}</strong></div>
            </div>
        </div>

        <div class="detail-stats-grid">
            <div class="stat-chip"><span>❤️ HP</span><strong>${fmtNum(h.stats.hp)}</strong></div>
            <div class="stat-chip"><span>⚔️ Công</span><strong>${fmtNum(h.stats.atk)}</strong></div>
            <div class="stat-chip"><span>🛡️ Thủ</span><strong>${fmtNum(h.stats.def)}</strong></div>
            <div class="stat-chip"><span>💨 Tốc độ</span><strong>${fmtNum(h.stats.spd)}</strong></div>
            <div class="stat-chip"><span>💥 Bạo kích</span><strong>${Math.round(h.stats.critRate * 100)}%</strong></div>
            <div class="stat-chip"><span>📈 Cấp</span><strong>${h.level} / ${h.maxLevelForTier}</strong></div>
        </div>

        <div class="sub-label" style="margin-top:6px;">Trang Bị Đang Mặc</div>
        <div class="modal-gear-grid">${gearHtml}</div>
        ${setBonusHtml ? `<div style="margin-bottom:8px;">${setBonusHtml}</div>` : ''}
        ${gearPickerHtml}

        <div class="skill-box">
            <strong>Đánh thường: ${h.normalSkillName}</strong>
            <div style="color:#cbd5e1;margin-top:2px;">Gây 100% Công lên mục tiêu hàng trước, hồi +50 Nộ.</div>
        </div>
        <div class="skill-box" style="border-left-color:#facc15;">
            <strong>Tuyệt Kỹ (100 Nộ): ${h.ultimateSkill.name}</strong>
            <div style="color:#cbd5e1;margin-top:2px;">${h.ultimateSkill.description}</div>
        </div>
        <div class="skill-box ${h.passiveUnlocked ? '' : 'locked'}" style="border-left-color:${h.passiveUnlocked ? '#22c55e' : '#64748b'};">
            <strong>Nội Tại: ${h.passiveName} ${h.passiveUnlocked ? '(Đã mở)' : '(Cần Bậc 2)'}</strong>
            <div style="color:#cbd5e1;margin-top:2px;">${h.passiveDesc}</div>
        </div>

        <div class="detail-actions">
            <button class="btn btn-primary" id="btnModalLv1" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>
                Nâng +1 Cấp<br><small>${fmtNum(h.nextLevelGoldCost)}🪙 • ${fmtNum(h.nextLevelExpCost)}📘</small>
            </button>
            <button class="btn btn-secondary" id="btnModalLv5" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>
                Nâng +5 Cấp<br><small>Tối đa đến Lv.${h.maxLevelForTier}</small>
            </button>
            <button class="btn btn-gold" id="btnModalBt" ${h.level < h.maxLevelForTier || h.tier >= 6 ? 'disabled' : ''}>
                Đột Phá Bậc ${Math.min(6, h.tier + 1)}<br><small>${h.tier >= 6 ? 'Đã tối đa' : `${fmtNum(h.breakthroughGoldCost)}🪙 • ${fmtNum(h.breakthroughStoneCost)}🔮`}</small>
            </button>
            <button class="btn btn-danger" id="btnModalReset" ${h.level <= 1 && h.tier <= 1 ? 'disabled' : ''}>
                ♻️ Tái Sinh<br><small>Hoàn 100% tài nguyên</small>
            </button>
        </div>

        <div class="starup-box">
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
    `;

    body.querySelectorAll('.modal-gear-slot').forEach(el => {
        el.onclick = () => {
            const st = el.dataset.slot;
            state.pickerSlotType = state.pickerSlotType === st ? null : st;
            renderHeroModal(h);
        };
    });
    const unequipBtn = document.getElementById('btnModalUnequipSlot');
    if (unequipBtn) {
        const cur = (h.equippedItems || []).find(eq => eq.slotType === state.pickerSlotType);
        unequipBtn.onclick = () => {
            state.pickerSlotType = null;
            runAction(() => GameApi.unequipGear(cur.id), 'Đã tháo trang bị!');
        };
    }
    body.querySelectorAll('.btn-pick-gear').forEach(btn => {
        btn.onclick = () => {
            const eqId = Number(btn.dataset.eqid);
            state.pickerSlotType = null;
            runAction(() => GameApi.equipGear(eqId, h.id), 'Đã mặc trang bị!');
        };
    });

    document.getElementById('btnModalLv1').onclick = () => runAction(() => GameApi.levelUpHero(h.id, 1), 'Đã tăng 1 cấp!');
    document.getElementById('btnModalLv5').onclick = () => runAction(() => GameApi.levelUpHero(h.id, 5), 'Đã tăng cấp nhanh!');
    document.getElementById('btnModalBt').onclick = () => runAction(() => GameApi.breakthroughHero(h.id), 'Đột phá thành công!');
    document.getElementById('btnModalReset').onclick = () => runAction(() => GameApi.resetHero(h.id), 'Đã hoàn trả 100% tài nguyên!');
    document.getElementById('btnStarUpShards').onclick = () => runAction(() => GameApi.starUpHero(h.id), 'Tăng sao thành công!');
    document.getElementById('btnBuyShards').onclick = () => runAction(() => GameApi.buyShards(h.id), 'Đã đổi +25 mảnh tướng!');
    document.getElementById('btnStarUpFodder').onclick = () => {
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
    document.getElementById('btnDismantleHero').onclick = () => withActionLock(async () => {
        if (!window.confirm(`Xác nhận Phân Rã ${h.name} (${h.rarity} - Lv.${h.level})?\nTướng sẽ bị xóa vĩnh viễn và hoàn 100% tài nguyên + Xu Linh Hồn.`)) {
            return;
        }
        try {
            const res = await GameApi.dismantleHero(h.id);
            state.selectedHeroId = null;
            document.getElementById('heroModal').style.display = 'none';
            showToast(`Phân rã thành công: +${fmtNum(res.soulCoinsGained)} 👻 Xu Linh Hồn!`);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    });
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
        const btn = document.createElement('button');
        btn.className = `pattern-btn${state.draftPattern === p.code ? ' active' : ''}`;
        btn.innerHTML = `<strong>${p.displayName}</strong><small>${p.description}</small>`;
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
    else if (maxC >= 6) draftAuraText = 'Thuần Hệ Tối Thượng (+20% Công, +20% HP)';
    else if (maxC >= 4) draftAuraText = `Cộng Hưởng Hệ (${maxC}) (+12% Công, +12% HP)`;
    else if (maxC === 3 && secC >= 2) draftAuraText = 'Song Hệ Liên Kết (3+2) (+12% Công, +10% HP)';
    else if (maxC === 3) draftAuraText = 'Tam Hệ Tương Trợ (+8% Công, +8% HP)';
    else if (maxC === 2 && secC >= 2) draftAuraText = 'Song Đôi Cân Bằng (+5% Công, +5% HP)';

    document.getElementById('formationAuraBanner').innerHTML =
        `<strong>Hào Quang đã lưu (${state.data.activeAura.name}):</strong> ${state.data.activeAura.description}`
        + (countsDesc ? `<div style="font-size:10px;color:#38bdf8;margin-top:3px;">Nháp (${countsDesc}) → ${draftAuraText}</div>` : '');

    const frontRow = document.getElementById('frontSlotsRow');
    const backRow = document.getElementById('backSlotsRow');
    frontRow.innerHTML = '';
    backRow.innerHTML = '';

    for (let i = 0; i < 6; i++) {
        const hid = state.draftSlots[i];
        const hero = hid ? findHero(hid) : null;
        const slotEl = document.createElement('div');
        slotEl.className = `form-slot${hero ? ' filled' : ''}${state.selectedSlotIndex === i ? ' selected' : ''}`;
        if (hero) {
            slotEl.style.borderColor = hero.factionColor;
            slotEl.innerHTML = `
                <span class="slot-num">#${i + 1}</span>
                <button class="slot-remove" title="Gỡ">✕</button>
                ${heroAvatarHtml(hero, 40)}
                <div style="font-size:11px;font-weight:700;margin-top:3px;">${hero.name}</div>
                <div style="font-size:9px;color:#94a3b8;">Lv.${hero.level} • ${hero.factionName}</div>
            `;
            slotEl.querySelector('.slot-remove').onclick = (ev) => {
                ev.stopPropagation();
                state.draftSlots[i] = null;
                state.formationDirty = true;
                renderFormation();
            };
        } else {
            slotEl.innerHTML = `<span class="slot-num">#${i + 1}</span><span style="font-size:20px;color:#475569;">+</span><small style="font-size:10px;color:#64748b;">Trống</small>`;
        }
        slotEl.onclick = () => {
            state.selectedSlotIndex = i;
            renderFormation();
        };
        (i <= 2 ? frontRow : backRow).appendChild(slotEl);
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
    document.getElementById('summon1Cost').textContent = p.summonTickets >= 1
        ? `Dùng 1 🎫 (còn ${p.summonTickets})`
        : 'Dùng 250 💎';
    document.getElementById('summon10Cost').textContent = p.summonTickets >= 10
        ? `Dùng 10 🎫 (còn ${p.summonTickets})`
        : 'Dùng 2.200 💎';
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

function launchArenaReport(report, context) {
    document.getElementById('pvpModal').style.display = 'none';
    document.getElementById('guildModal').style.display = 'none';
    switchTab('battle');
    state.lastReport = report;
    state.battleContext = context;

    document.getElementById('campaignListView').style.display = 'none';
    document.getElementById('arenaView').style.display = 'block';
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
            <div class="aura-banner">Lực chiến đề nghị Tầng ${nextFloor}: <strong>${fmtNum(pve.nextTowerRecommendedPower)}</strong></div>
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
            <small style="color:#94a3b8;">Hệ thống tự chọn tối đa 6 tướng mạnh nhất cùng hệ ra trận. Mỗi 5 tầng tặng Rương Chọn 25 Mảnh!</small>
        </div>
        <div class="stage-list">
            ${pve.factionTowers.map(ft => `
                <div class="stage-item" style="border-left:4px solid ${ft.factionColor};">
                    <div class="stage-info">
                        <h4 style="color:${ft.factionColor};">Tháp ${ft.factionName} (${ft.highestFloor}/${ft.maxFloor})</h4>
                        <small>Đang có: ${ft.ownedHeroCount} tướng • Đề nghị tầng kế: ${fmtNum(ft.nextRecommendedPower)}</small>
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

async function openInventoryModal() {
    state.inventoryData = await GameApi.getInventory();
    renderInventoryModal();
    document.getElementById('inventoryModal').style.display = 'flex';
}

function renderInventoryModal() {
    const inv = state.inventoryData;
    const body = document.getElementById('inventoryModalBody');
    const heroOptions = state.data.heroes
        .map(h => `<option value="${h.id}">${h.name} (${h.factionName} • ${h.shards} mảnh)</option>`)
        .join('');

    const itemsHtml = inv.items.length === 0
        ? '<div style="font-size:12px;color:#94a3b8;margin-bottom:10px;">Túi vật phẩm đang trống. Hãy vượt Tháp, Săn Boss hoặc mua ở Cửa Hàng!</div>'
        : inv.items.map(it => `
            <div class="offer-card">
                <div style="flex:1;">
                    <strong style="font-size:13px;">${it.icon} ${it.name} <span style="color:#facc15;">(x${it.quantity})</span></strong>
                    <div style="font-size:11px;color:#94a3b8;">${it.description}</div>
                    ${it.requiresHeroSelection ? `<select class="fodder-select inv-hero-select" data-code="${it.code}" style="margin-top:6px;">${heroOptions}</select>` : ''}
                </div>
                <button class="btn btn-gold btn-sm btn-open-inv" data-code="${it.code}" data-needhero="${it.requiresHeroSelection}">Mở</button>
            </div>
        `).join('');

    const shardsHtml = inv.heroShards.filter(s => s.shards > 0).length === 0
        ? '<div style="font-size:11px;color:#94a3b8;">Chưa có mảnh tướng dư nào.</div>'
        : inv.heroShards.filter(s => s.shards > 0).map(s => `
            <div class="stat-chip">
                <span style="color:${s.factionColor};">${s.name} (${s.stars}★)</span>
                <strong style="color:${s.rarityColor};">${s.shards} mảnh</strong>
            </div>
        `).join('');

    body.innerHTML = `
        <div class="sub-label">Rương & Vật Phẩm Tiêu Hao</div>
        ${itemsHtml}
        <div class="sub-label" style="margin-top:10px;">Mảnh Anh Hùng Hiện Có</div>
        <div class="detail-stats-grid">${shardsHtml}</div>
    `;

    body.querySelectorAll('.btn-open-inv').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const code = btn.dataset.code;
                let heroId = null;
                if (btn.dataset.needhero === 'true') {
                    const sel = body.querySelector(`.inv-hero-select[data-code="${code}"]`);
                    heroId = sel ? Number(sel.value) : null;
                }
                const res = await GameApi.openInventoryItem(code, heroId);
                showToast(res.message);
                await refreshState();
                state.inventoryData = await GameApi.getInventory();
                renderInventoryModal();
            } catch (e) { showToast(e.message, true); }
        });
    });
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
        <div class="stat-chip"><span>🪙</span><strong>${fmtNum(p.gold)}</strong></div>
        <div class="stat-chip"><span>💎</span><strong>${fmtNum(p.gems)}</strong></div>
        <div class="stat-chip"><span>👻</span><strong>${fmtNum(p.soulCoins)}</strong></div>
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
    state.pvpDefenseDraft = [...(state.pvpData.defenseSlotHeroIds || new Array(6).fill(null))];
    renderPvpModal();
    document.getElementById('pvpModal').style.display = 'flex';
}

function renderPvpModal() {
    const pvp = state.pvpData;
    if (!pvp) return;

    document.getElementById('pvpBalanceStrip').innerHTML = `
        <div class="stat-chip"><span>🏅 ${pvp.rankTierName}</span><strong>#${pvp.playerRank} (${fmtNum(pvp.rating)})</strong></div>
        <div class="stat-chip"><span>🏆 Xu ĐT</span><strong>${fmtNum(pvp.arenaCoins)}</strong></div>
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
        const slotLabels = ['Tuyến Đầu 1', 'Tuyến Đầu 2', 'Tuyến Đầu 3', 'Hậu Tuyến 4', 'Hậu Tuyến 5', 'Hậu Tuyến 6'];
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
            const copied = new Array(6).fill(null);
            for (const s of (state.data.formationSlots || [])) {
                if (s.slotIndex >= 0 && s.slotIndex < 6) {
                    copied[s.slotIndex] = s.heroInstanceId || null;
                }
            }
            state.pvpDefenseDraft = copied;
            renderPvpModal();
        };
        document.getElementById('btnSavePvpDef').onclick = () => withActionLock(async () => {
            try {
                state.pvpData = await GameApi.updateArenaDefense(state.pvpDefenseDraft);
                state.pvpDefenseDraft = [...(state.pvpData.defenseSlotHeroIds || new Array(6).fill(null))];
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

    document.getElementById('guildCoinsBadge').textContent = fmtNum(gData.guildCoins);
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
    document.getElementById('campaignListView').style.display = 'block';
    document.getElementById('battleResultModal').style.display = 'none';
    document.getElementById('heroModal').style.display = 'none';
    state.battleContext = null;
    state.pveData = null;
    state.inventoryData = null;
    state.shopData = null;
    state.pvpData = null;
    state.guildData = null;
    state.questData = null;
    state.welfareData = null;
    state.formationDirty = false;
    state.selectedHeroId = null;
    state.authStatus = await GameApi.getAuthMe();
    await refreshState();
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
        b.classList.toggle('active', b.dataset.nav === tabName);
    });
    if (tabName === 'battle' && state.pveSubTab !== 'campaign') {
        refreshPveOverview().catch(e => showToast(e.message, true));
    }
}

function bindEvents() {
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

    document.getElementById('btnClaimAfk').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimAfk();
            showToast(`Đã nhận: +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    document.getElementById('btnQuickBattle').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.quickBattle();
            showToast(`Tác Chiến Nhanh (+2h): +${fmtNum(res.goldGained)}🪙, +${fmtNum(res.expGained)}📘, +${fmtNum(res.stonesGained)}🔮`);
            await refreshState();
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

    document.querySelectorAll('#equipSlotFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#equipSlotFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.equipSlotFilter = chip.dataset.slot;
            renderEquipments();
        });
    });

    document.getElementById('btnCloseHeroModal').addEventListener('click', () => {
        state.selectedHeroId = null;
        state.pickerSlotType = null;
        document.getElementById('heroModal').style.display = 'none';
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
        state.speedMultiplier = state.speedMultiplier === 1 ? 2 : 1;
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
}

boot().catch(err => {
    console.error(err);
    showToast('Không thể khởi tạo dữ liệu game.', true);
});
