// Module app/awaken-lab.js — Phòng Thức Tỉnh (Awaken Lab): ước tính, bản nháp, render

import { GameApi } from '../api.js?v=hvbv125';
import { mountHeroDetailIdleCanvas } from '../idle-animator.js?v=hvbv145';
import { assetLoader, escapeHtml, findHero, fmtCompact, fmtNum, heroAvatarHtml, openHeroStatsDetailModal, refreshState, showToast, state, withActionLock } from './core.js';
import { formatStarTierLabel, switchTab } from './shell.js';
import { renderHeroStarsHtml, renderMiniHeroStarsHtml } from './hero-skills.js';
import { renderHeroModal } from './hero-modal.js';
import { openAwakenFactionFodderModal, openAwakenPartnerPickerModal, openAwakenSelfModal, openComicConfirmModal } from './awaken-modals.js';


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
        { key: 'MAGIC', icon: '✨', label: 'Ma Pháp', color: '#22c55e' },
        { key: 'COMBAT', icon: '🔥', label: 'Chiến Đấu', color: '#ef4444' },
        { key: 'DEMON', icon: '😈', label: 'Ác Ma', color: '#a855f7' },
        { key: 'DIVINE', icon: '☀️', label: 'Thần Minh', color: '#eab308' },
        { key: 'CHAOS', icon: '🌀', label: 'Hỗn Loạn', color: '#f97316' }
    ];
    const facIconMap = { SCIENCE: '⚙️', MAGIC: '✨', COMBAT: '🔥', DEMON: '😈', DIVINE: '☀️', CHAOS: '🌀' };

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

export {
    renderAwakenLab
};
