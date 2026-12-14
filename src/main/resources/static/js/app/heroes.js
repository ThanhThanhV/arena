// Module app/heroes.js — Danh sách tướng, Đồ giám (codex), Thần Khí

import { GameApi } from '../api.js?v=hvbv125';
import { renderArtifactIcon } from '../item-icons.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtCompact, fmtNum, state } from './core.js';
import { formatStarTierLabel, rarityStarLabel, renderTileStarsHtml } from './shell.js';
import { renderCodexModal, renderHeroModal } from './hero-modal.js';
import { runAction } from './formation.js';
import { openArtifactUpgradeModal } from './upgrade-modals.js';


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
        card.title = `${c.name} (${rarityStarLabel(c.rarity)}) • ${c.factionName} • ${c.roleName}${c.owned ? ' • Đã mở' : ' • Chưa sở hữu'}`;
        card.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${c.roleIcon}</span>
            <span class="hv-tile-lv">${rarityStarLabel(c.rarity)}</span>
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
        card.title = `${h.name} (${rarityStarLabel(h.rarity)} • ${formatStarTierLabel(h.stars)} • Lv.${h.level}) • ${h.factionName} • ⚔️ ${fmtNum(h.stats.combatPower)}`;
        card.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${h.roleIcon}</span>
            <span class="hv-tile-lv">${h.level}</span>
            ${canUpgradeNotice ? '<span class="hv-tile-dot" title="Có thể tăng sao hoặc đột phá"></span>' : ''}
            ${artImg
                ? `<img class="hv-tile-img" src="${artImg.src}" alt="${escapeHtml(h.name)}"${h.skinFilter ? ` style="filter:${escapeHtml(h.skinFilter)}"` : ''}>`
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

export {
    renderCodex, renderHeroes, renderArtifacts
};
