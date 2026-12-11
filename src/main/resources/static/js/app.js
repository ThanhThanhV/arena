import { GameApi } from './api.js';
import { AssetLoader } from './asset-loader.js';
import { BattleCanvasRenderer } from './battle-canvas.js';

const state = {
    data: null,
    activeTab: 'lobby',
    heroSubTab: 'heroes',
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
    speedMultiplier: 1,
    lastReport: null
};

const assetLoader = new AssetLoader();
let battleRenderer = null;

function fmtNum(n) {
    return Number(n || 0).toLocaleString('vi-VN');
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
}

function renderLobby() {
    const p = state.data.profile;
    const afk = state.data.afkStatus;
    const nextStageNum = Math.min(state.data.stages.length, p.highestClearedStage + 1);
    const stage = state.data.stages.find(s => s.stageNumber === nextStageNum) || state.data.stages[0];

    document.getElementById('lobbyStageTitle').textContent = stage.title;
    document.getElementById('lobbyStageSub').textContent = `Lực chiến đề nghị: ${fmtNum(stage.recommendedPower)} • Sản lượng AFK: ${fmtNum(afk.goldPerMin)} Vàng/phút`;
    document.getElementById('afkRateText').textContent = `Tốc độ ải ${afk.currentAfkStageCode}: ${fmtNum(afk.goldPerMin)} Vàng/phút • ${fmtNum(afk.expPerMin)} EXP/phút`;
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
    document.querySelectorAll('.subtab-btn').forEach(b => {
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
            switchTab('battle');
            const report = await GameApi.battleStage(stageNumber);
            state.currentBattleStage = stageNumber;
            state.lastReport = report;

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
        } catch (e) {
            showToast(e.message, true);
        }
    });
}

async function onBattleComplete(report) {
    document.getElementById('arenaPostButtons').style.display = 'flex';
    const nextBtn = document.getElementById('btnNextStage');
    const hasNext = report.victory && report.stageNumber < state.data.stages.length;
    nextBtn.style.display = hasNext ? 'inline-block' : 'none';

    await refreshState();

    const modal = document.getElementById('battleResultModal');
    const body = document.getElementById('battleResultBody');
    const rw = report.rewards;
    const drop = rw.droppedEquipment;

    body.innerHTML = `
        <div style="text-align:center;">
            <div style="font-size:36px;">${report.victory ? '🏆' : '💀'}</div>
            <h2 style="color:${report.victory ? '#facc15' : '#f87171'};margin:6px 0;">
                ${report.victory ? 'CHIẾN THẮNG!' : 'THẤT BẠI!'}
            </h2>
            <p style="font-size:12px;color:#94a3b8;margin-bottom:12px;">
                ${report.stageTitle} • Kết thúc ở Hiệp ${report.totalRounds}
            </p>
            ${report.victory ? `
                <div style="background:rgba(15,23,42,0.7);border-radius:12px;padding:10px;margin-bottom:14px;">
                    <div style="font-size:11px;color:#38bdf8;font-weight:700;margin-bottom:6px;">
                        ${rw.firstClear ? '✨ Phần thưởng Vượt Ải Lần Đầu!' : '🎁 Phần thưởng Vượt Ải'}
                    </div>
                    <div style="display:flex;justify-content:center;gap:12px;flex-wrap:wrap;font-size:13px;font-weight:700;">
                        <span>🪙 +${fmtNum(rw.gold)}</span>
                        <span>📘 +${fmtNum(rw.heroExp)}</span>
                        <span>🔮 +${fmtNum(rw.breakthroughStones)}</span>
                        ${rw.gems > 0 ? `<span>💎 +${fmtNum(rw.gems)}</span>` : ''}
                        ${rw.summonTickets > 0 ? `<span>🎫 +${rw.summonTickets}</span>` : ''}
                    </div>
                    ${drop ? `<div style="margin-top:8px;font-size:12px;color:${drop.gradeColor};font-weight:700;">🎁 Rơi trang bị: ${drop.slotIcon} ${drop.slotName} [${drop.gradeName}] (${drop.setName})</div>` : ''}
                </div>
            ` : `<p style="font-size:12px;color:#cbd5e1;margin-bottom:14px;">Mẹo: Hãy mặc trang bị, cường hóa, nâng cấp tướng hoặc đổi Thần Khí!</p>`}
            <div style="display:flex;gap:8px;justify-content:center;">
                <button class="btn btn-secondary" id="btnResultClose">Đóng</button>
                ${hasNext ? `<button class="btn btn-primary" id="btnResultNext">▶ Ải Tiếp Theo</button>` : ''}
            </div>
        </div>
    `;
    modal.style.display = 'flex';
    document.getElementById('btnResultClose').onclick = () => { modal.style.display = 'none'; };
    if (hasNext) {
        document.getElementById('btnResultNext').onclick = () => {
            modal.style.display = 'none';
            startStageBattle(report.stageNumber + 1);
        };
    }
}

function switchTab(tabName) {
    state.activeTab = tabName;
    document.querySelectorAll('.tab-panel').forEach(p => p.classList.remove('active'));
    document.getElementById(`tab-${tabName}`).classList.add('active');
    document.querySelectorAll('.nav-btn').forEach(b => {
        b.classList.toggle('active', b.dataset.nav === tabName);
    });
}

function bindEvents() {
    document.querySelectorAll('[data-nav]').forEach(btn => {
        btn.addEventListener('click', () => switchTab(btn.dataset.nav));
    });

    document.querySelectorAll('.subtab-btn').forEach(btn => {
        btn.addEventListener('click', () => switchHeroSubTab(btn.dataset.herotab));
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
        battleRenderer?.stop();
        document.getElementById('arenaView').style.display = 'none';
        document.getElementById('campaignListView').style.display = 'block';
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
        if (state.currentBattleStage) startStageBattle(state.currentBattleStage);
    });

    document.getElementById('btnNextStage').addEventListener('click', () => {
        if (state.currentBattleStage) startStageBattle(state.currentBattleStage + 1);
    });
}

async function boot() {
    bindEvents();
    await refreshState();
    setInterval(updateAfkTick, 1000);
    assetLoader.init().then(() => renderAll());
}

boot().catch(err => {
    console.error(err);
    showToast('Không thể khởi tạo dữ liệu game.', true);
});
