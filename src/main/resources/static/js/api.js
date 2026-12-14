function getCookie(name) {
    const prefix = `${name}=`;
    for (const part of document.cookie.split(';')) {
        const trimmed = part.trim();
        if (trimmed.startsWith(prefix)) {
            return decodeURIComponent(trimmed.substring(prefix.length));
        }
    }
    return null;
}

async function requestJson(url, options = {}, retriedCsrf = false) {
    const method = (options.method || 'GET').toUpperCase();
    const isMutating = method !== 'GET' && method !== 'HEAD';
    const extraHeaders = {};
    if (isMutating) {
        let csrf = getCookie('XSRF-TOKEN');
        if (!csrf) {
            await fetch('/api/auth/me', { credentials: 'same-origin' });
            csrf = getCookie('XSRF-TOKEN');
        }
        if (csrf) {
            extraHeaders['X-XSRF-TOKEN'] = csrf;
        }
    }
    const res = await fetch(url, {
        credentials: 'same-origin',
        headers: { 'Content-Type': 'application/json', ...extraHeaders, ...(options.headers || {}) },
        ...options
    });
    if (res.status === 403 && isMutating && !retriedCsrf) {
        await fetch('/api/auth/me', { credentials: 'same-origin' });
        return requestJson(url, options, true);
    }
    const text = await res.text();
    let data = null;
    if (text) {
        try {
            data = JSON.parse(text);
        } catch {
            data = { message: text };
        }
    }
    if (!res.ok) {
        const msg = data?.message || `Lỗi máy chủ (${res.status})`;
        throw new Error(msg);
    }
    return data;
}

export const GameApi = {
    getState: () => requestJson('/api/state'),
    claimAfk: () => requestJson('/api/afk/claim', { method: 'POST' }),
    quickBattle: () => requestJson('/api/afk/quick-battle', { method: 'POST' }),
    levelUpHero: (id, times = 1) => requestJson(`/api/heroes/${id}/level-up?times=${times}`, { method: 'POST' }),
    breakthroughHero: (id) => requestJson(`/api/heroes/${id}/breakthrough`, { method: 'POST' }),
    resetHero: (id) => requestJson(`/api/heroes/${id}/reset`, { method: 'POST' }),
    starUpHero: (id, fodderHeroId = null) => {
        const q = fodderHeroId ? `?fodderHeroId=${fodderHeroId}` : '';
        return requestJson(`/api/heroes/${id}/star-up${q}`, { method: 'POST' });
    },
    awakenHero: (id, payload) => requestJson(`/api/heroes/${id}/awaken`, {
        method: 'POST',
        body: JSON.stringify(payload || { usePartnerHeroAsFodder: false, factionFodderHeroIds: [], factionShardHeroIds: [] })
    }),
    dismantleHero: (id) => requestJson(`/api/heroes/${id}/dismantle`, { method: 'POST' }),
    splitHeroToShards: (id) => requestJson(`/api/heroes/${id}/split-to-shards`, { method: 'POST' }),
    batchReturnHeroes: (heroIds, mode = 'DISMANTLE') => requestJson('/api/heroes/batch-return', {
        method: 'POST',
        body: JSON.stringify({ heroIds, mode })
    }),
    buyShards: (id) => requestJson(`/api/heroes/${id}/buy-shards`, { method: 'POST' }),
    equipTalent: (heroId, slotIndex, talentItemId) => requestJson(
        `/api/heroes/${heroId}/talents/${slotIndex}/equip?talentItemId=${talentItemId}`,
        { method: 'POST' }
    ),
    unequipTalent: (heroId, slotIndex) => requestJson(
        `/api/heroes/${heroId}/talents/${slotIndex}/unequip`,
        { method: 'POST' }
    ),
    mergeTalentItem: (itemId) => requestJson(
        `/api/talents/${itemId}/merge`,
        { method: 'POST' }
    ),
    quickMergeTalentItem: (itemId) => requestJson(
        `/api/talents/${itemId}/quick-merge`,
        { method: 'POST' }
    ),
    mergeAllTalents: (opts = {}) => {
        const params = new URLSearchParams();
        if (opts && opts.category && opts.category !== 'ALL') params.set('category', opts.category);
        if (opts && opts.talentCode) params.set('talentCode', opts.talentCode);
        if (opts && opts.maxTargetGrade) params.set('maxTargetGrade', String(opts.maxTargetGrade));
        const qs = params.toString();
        return requestJson(`/api/talents/merge-all${qs ? `?${qs}` : ''}`, { method: 'POST' });
    },
    craftTalentItems: (talentCode, count = 1) => requestJson(
        `/api/talents/craft?talentCode=${encodeURIComponent(talentCode)}&count=${count}`,
        { method: 'POST' }
    ),
    equipSigil: (heroId, slotIndex, sigilId) => requestJson(
        `/api/heroes/${heroId}/sigils/${slotIndex}/equip?sigilId=${sigilId}`,
        { method: 'POST' }
    ),
    unequipSigil: (heroId, slotIndex) => requestJson(
        `/api/heroes/${heroId}/sigils/${slotIndex}/unequip`,
        { method: 'POST' }
    ),
    reforgeSigil: (sigilId, lucky = false) => requestJson(
        `/api/sigils/${sigilId}/reforge?lucky=${lucky ? 'true' : 'false'}`,
        { method: 'POST' }
    ),
    saveSigilReforge: (sigilId) => requestJson(
        `/api/sigils/${sigilId}/save-reforge`,
        { method: 'POST' }
    ),
    synthesizeSigil: (sigilId) => requestJson(
        `/api/sigils/${sigilId}/synthesize`,
        { method: 'POST' }
    ),
    craftSigil: (sigilType, grade = 'BLUE') => requestJson(
        `/api/sigils/craft?sigilType=${encodeURIComponent(sigilType)}&grade=${encodeURIComponent(grade)}`,
        { method: 'POST' }
    ),
    equipRelic: (heroId, relicId) => requestJson(
        `/api/heroes/${heroId}/relics/equip?relicId=${relicId}`,
        { method: 'POST' }
    ),
    unequipRelic: (relicId) => requestJson(
        `/api/relics/${relicId}/unequip`,
        { method: 'POST' }
    ),
    quickEquipRelics: (heroId) => requestJson(
        `/api/heroes/${heroId}/relics/quick-equip`,
        { method: 'POST' }
    ),
    unequipAllRelics: (heroId) => requestJson(
        `/api/heroes/${heroId}/relics/unequip-all`,
        { method: 'POST' }
    ),
    enhanceRelic: (relicId) => requestJson(
        `/api/relics/${relicId}/enhance`,
        { method: 'POST' }
    ),
    starUpRelic: (relicId) => requestJson(
        `/api/relics/${relicId}/star-up`,
        { method: 'POST' }
    ),
    exploreRelics: (zone = 'RUINS', count = 1) => requestJson(
        `/api/relics/explore?zone=${encodeURIComponent(zone)}&count=${count}`,
        { method: 'POST' }
    ),
    buyRelicFromShop: (setType, slotType, grade = 'EPIC') => requestJson(
        `/api/relics/shop/buy?setType=${encodeURIComponent(setType)}&slotType=${encodeURIComponent(slotType)}&grade=${encodeURIComponent(grade)}`,
        { method: 'POST' }
    ),
    duelDiskLevelUp: (times = 1) => requestJson(`/api/duel-disk/level-up?times=${times}`, { method: 'POST' }),
    duelDiskBreakthrough: () => requestJson('/api/duel-disk/breakthrough', { method: 'POST' }),
    deployDuelSlot: (slotIndex, monsterCode = null) => {
        const q = monsterCode ? `?monsterCode=${encodeURIComponent(monsterCode)}` : '';
        return requestJson(`/api/duel-disk/slots/${slotIndex}${q}`, { method: 'POST' });
    },
    rotateDuelSkills: () => requestJson('/api/duel-disk/rotate-skills', { method: 'POST' }),
    appraiseDuelMonsters: (count = 1) => requestJson(`/api/duel-disk/appraise?count=${count}`, { method: 'POST' }),
    upgradeDuelMonster: (monsterCode) => requestJson(`/api/duel-disk/monsters/${encodeURIComponent(monsterCode)}/upgrade`, { method: 'POST' }),
    claimCodexReward: (templateCode) => requestJson(`/api/codex/claim/${encodeURIComponent(templateCode)}`, { method: 'POST' }),
    equipGear: (equipmentId, heroId) => requestJson(`/api/equipment/${equipmentId}/equip?heroId=${heroId}`, { method: 'POST' }),
    unequipGear: (equipmentId) => requestJson(`/api/equipment/${equipmentId}/unequip`, { method: 'POST' }),
    enhanceGear: (equipmentId, times = 1) => requestJson(`/api/equipment/${equipmentId}/enhance?times=${times}`, { method: 'POST' }),
    forgeGear: (equipmentId) => requestJson(`/api/equipment/${equipmentId}/forge`, { method: 'POST' }),
    unlockArtifact: (code) => requestJson(`/api/artifacts/${code}/unlock`, { method: 'POST' }),
    equipArtifact: (code) => requestJson(`/api/artifacts/${code}/equip`, { method: 'POST' }),
    upgradeArtifact: (code) => requestJson(`/api/artifacts/${code}/upgrade`, { method: 'POST' }),
    updateFormation: (payload) => requestJson('/api/formation', {
        method: 'PUT',
        body: JSON.stringify(payload)
    }),
    summon: (count = 1) => requestJson(`/api/summon?count=${count}`, { method: 'POST' }),
    battleStage: (stageNumber) => requestJson(`/api/campaign/battle/${stageNumber}`, { method: 'POST' }),

    // Epic 7: PvE Modes, Inventory & Shop
    getPveOverview: () => requestJson('/api/pve/overview'),
    battleEndlessTower: () => requestJson('/api/pve/tower/battle', { method: 'POST' }),
    battleFactionTower: (faction) => requestJson(`/api/pve/faction-tower/${faction}/battle`, { method: 'POST' }),
    battleDungeon: (type, tier = 1) => requestJson(`/api/pve/dungeon/${type}/battle?tier=${tier}`, { method: 'POST' }),
    battleWorldBoss: () => requestJson('/api/pve/boss/battle', { method: 'POST' }),
    claimBossMilestone: (index) => requestJson(`/api/pve/boss/claim/${index}`, { method: 'POST' }),
    getInventory: () => requestJson('/api/inventory'),
    openInventoryItem: (itemCode, heroId = null, choiceCode = null) => {
        const params = new URLSearchParams({ itemCode });
        if (heroId != null) params.set('heroId', String(heroId));
        if (choiceCode) params.set('choiceCode', String(choiceCode));
        return requestJson(`/api/inventory/open?${params.toString()}`, { method: 'POST' });
    },
    fuseHeroShards: (templateCode) => requestJson(`/api/inventory/fuse-shards?templateCode=${encodeURIComponent(templateCode)}`, { method: 'POST' }),
    getShop: () => requestJson('/api/shop'),
    buyShopOffer: (offerCode) => requestJson(`/api/shop/buy/${offerCode}`, { method: 'POST' }),
    refreshShop: () => requestJson('/api/shop/refresh', { method: 'POST' }),

    // Epic 8: PvP Arena & Guild
    getArenaOverview: () => requestJson('/api/arena/overview'),
    updateArenaDefense: (slotHeroIds) => requestJson('/api/arena/defense', {
        method: 'PUT',
        body: JSON.stringify({ slotHeroIds })
    }),
    challengeArenaOpponent: (opponentIndex) => requestJson(`/api/arena/challenge/${opponentIndex}`, { method: 'POST' }),
    claimArenaDaily: () => requestJson('/api/arena/claim-daily', { method: 'POST' }),
    buyArenaShopOffer: (offerCode) => requestJson(`/api/arena/shop/buy/${offerCode}`, { method: 'POST' }),

    getGuildOverview: () => requestJson('/api/guild/overview'),
    createGuild: (name, bannerIcon, notice) => requestJson('/api/guild/create', {
        method: 'POST',
        body: JSON.stringify({ name, bannerIcon, notice })
    }),
    joinGuild: (guildId) => requestJson(`/api/guild/join/${guildId}`, { method: 'POST' }),
    leaveGuild: () => requestJson('/api/guild/leave', { method: 'POST' }),
    guildCheckIn: () => requestJson('/api/guild/check-in', { method: 'POST' }),
    guildDonate: (type = 'GOLD') => requestJson(`/api/guild/donate?type=${type}`, { method: 'POST' }),
    battleGuildBoss: () => requestJson('/api/guild/boss/battle', { method: 'POST' }),
    upgradeGuildTech: (role) => requestJson(`/api/guild/tech/${role}/upgrade`, { method: 'POST' }),
    buyGuildShopOffer: (offerCode) => requestJson(`/api/guild/shop/buy/${offerCode}`, { method: 'POST' }),

    // Epic 9: Quests, Welfare, VIP, Giftcode & Auth
    getAuthMe: () => requestJson('/api/auth/me'),
    registerAccount: (username, password, displayName, keepGuestProgress = false) => requestJson('/api/auth/register', {
        method: 'POST',
        body: JSON.stringify({ username, password, displayName, keepGuestProgress })
    }),
    loginAccount: (username, password) => requestJson('/api/auth/login', {
        method: 'POST',
        body: JSON.stringify({ username, password })
    }),
    logoutAccount: () => requestJson('/api/auth/logout', { method: 'POST' }),

    getQuestsOverview: () => requestJson('/api/quests/overview'),
    claimQuest: (code) => requestJson(`/api/quests/claim/${code}`, { method: 'POST' }),

    getWelfareOverview: () => requestJson('/api/welfare/overview'),
    welfareCheckIn: () => requestJson('/api/welfare/check-in', { method: 'POST' }),
    claimVipGift: (vipLevel) => requestJson(`/api/welfare/vip/claim/${vipLevel}`, { method: 'POST' }),
    redeemGiftcode: (code) => requestJson('/api/welfare/giftcode/redeem', {
        method: 'POST',
        body: JSON.stringify({ code })
    })
};
