// Module app/awaken-modals.js — Modal xác nhận kiểu comic, modal tiêu hao Thức Tỉnh, modal nâng cấp comic

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, findHero, fmtCompact, refreshState, showToast, state, withActionLock, withPreservedScroll } from './core.js';
import { formatStarTierLabel, switchTab } from './shell.js';
import { renderMiniHeroStarsHtml } from './hero-skills.js';
import { closeHeroModal, renderHeroModal } from './hero-modal.js';
import { renderAwakenLab } from './awaken-lab.js';
import { closeItemSelectModal } from './pickers.js';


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
    const facIcons = { SCIENCE: '⚙️', MAGIC: '✨', COMBAT: '🔥', DEMON: '😈', DIVINE: '☀️', CHAOS: '🌀' };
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

export {
    closeComicConfirmModal, openComicConfirmModal, closeComicUpgradeModal, openAwakenSelfModal, openAwakenPartnerPickerModal,
    openAwakenFactionFodderModal, openComicUpgradeModal
};
