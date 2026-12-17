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
    // GET song song lần đầu trong ngày có thể đụng khoá lạc quan (HTTP 409) khi server tạo/reset bản ghi ngày → thử lại 1 lần
    if (res.status === 409 && !isMutating && !options.__retried409) {
        await new Promise(r => setTimeout(r, 150));
        return requestJson(url, { ...options, __retried409: true }, retriedCsrf);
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
    // Chinh chiến gốc (chapter_pb) — TAB_Level 600 ải, treo máy, Tốc chiến, quà vượt ải, TAB_StageClear
    getChapter: () => requestJson('/api/original/chapter'),
    getChapterLevels: (chapterId) => requestJson(`/api/original/chapter/${chapterId}/levels`),
    challengeLevel: (levelId) => requestJson(`/api/original/chapter/challenge/${levelId}`, { method: 'POST' }),
    claimHangup: () => requestJson('/api/original/chapter/hangup/claim', { method: 'POST' }),
    fastFight: () => requestJson('/api/original/chapter/fast', { method: 'POST' }),
    claimExtraAward: () => requestJson('/api/original/chapter/extra-award', { method: 'POST' }),
    claimStageClear: () => requestJson('/api/original/chapter/stage-clear/claim', { method: 'POST' }),
    setHangupChapter: (chapterId) => requestJson(`/api/original/chapter/hangup-chapter/${chapterId}`, { method: 'POST' }),
    // PvE gốc: Tháp Vô Tận (TAB_ClimbTower) + Phó bản ngày (TAB_Instance)
    getOriginalTower: () => requestJson('/api/original/tower'),
    challengeOriginalTower: () => requestJson('/api/original/tower/challenge', { method: 'POST' }),
    sweepOriginalTower: () => requestJson('/api/original/tower/sweep', { method: 'POST' }),
    claimOriginalTowerStageClear: () => requestJson('/api/original/tower/stage-clear/claim', { method: 'POST' }),
    getOriginalInstances: () => requestJson('/api/original/instances'),
    challengeOriginalInstance: (type, difficulty) => requestJson(`/api/original/instances/${type}/challenge/${difficulty}`, { method: 'POST' }),
    sweepOriginalInstance: (type, all = false) => requestJson(`/api/original/instances/${type}/sweep?all=${all}`, { method: 'POST' }),
    // Cung Hades gốc (TAB_PurgatoryTower)
    getOriginalPurgatory: () => requestJson('/api/original/purgatory'),
    challengeOriginalPurgatory: (layer) => requestJson(`/api/original/purgatory/challenge/${layer}`, { method: 'POST' }),
    sweepOriginalPurgatory: () => requestJson('/api/original/purgatory/sweep', { method: 'POST' }),
    buyOriginalPurgatory: () => requestJson('/api/original/purgatory/buy', { method: 'POST' }),
    claimOriginalPurgatoryStar: (type, index) => requestJson(`/api/original/purgatory/star-reward/${type}/${index}`, { method: 'POST' }),
    getOriginalHeroCollection: () => requestJson('/api/original-heroes/collection'),
    getOriginalHeroFormation: () => requestJson('/api/original-heroes/formation'),
    updateOriginalHeroFormation: (payload) => requestJson('/api/original-heroes/formation', {
        method: 'PUT',
        body: JSON.stringify(payload)
    }),
    grantOriginalHeroTutorialFirstSummon: () => requestJson('/api/original-heroes/tutorial-first-summon', { method: 'POST' }),
    getOriginalHeroSummonCatalog: () => requestJson('/api/original-heroes/summon/catalog'),
    getOriginalHeroSummonState: () => requestJson('/api/original-heroes/summon/state'),
    pullOriginalHeroSummon: (banner = 'PREMIUM', count = 1) => requestJson(
        `/api/original-heroes/summon/pull?banner=${encodeURIComponent(banner)}&count=${count}`,
        { method: 'POST' }
    ),
    redeemOriginalHeroSummonLucky: () => requestJson('/api/original-heroes/summon/lucky-redeem', { method: 'POST' }),
    getOriginalFactionSummon: () => requestJson('/api/original-heroes/faction-summon'),
    pullOriginalFactionSummon: (crystalId = 1, count = 1) => requestJson(
        `/api/original-heroes/faction-summon/pull?crystalId=${crystalId}&count=${count}`,
        { method: 'POST' }
    ),
    transmuteOriginalHero: (instanceId) => requestJson(
        `/api/original-heroes/faction-summon/transmute/${instanceId}`,
        { method: 'POST' }
    ),
    buyOriginalFactionShopHero: (originalHeroId) => requestJson(
        `/api/original-heroes/faction-summon/shop/${originalHeroId}`,
        { method: 'POST' }
    ),
    getOriginalHeroCodex: () => requestJson('/api/original-heroes/codex'),
    claimOriginalHeroCodex: (originalHeroId) => requestJson(
        `/api/original-heroes/codex/${originalHeroId}/claim`,
        { method: 'POST' }
    ),
    getOriginalHeroSkins: (instanceId) => requestJson(`/api/original-heroes/skins/${instanceId}`),
    unlockOriginalHeroSkin: (instanceId, modelId) => requestJson(
        `/api/original-heroes/skins/${instanceId}/unlock/${encodeURIComponent(modelId)}`,
        { method: 'POST' }
    ),
    equipOriginalHeroSkin: (instanceId, modelId = '') => requestJson(
        `/api/original-heroes/skins/${instanceId}/equip${modelId ? `?modelId=${encodeURIComponent(modelId)}` : ''}`,
        { method: 'POST' }
    ),
    // GĐ 3.9: Giải Phóng tướng 13★+ (TAB_HeroLiberation)
    getOriginalHeroLiberation: (instanceId) => requestJson(`/api/original-heroes/liberation/${instanceId}`),
    lightOriginalLiberationFire: (instanceId, step) => requestJson(
        `/api/original-heroes/liberation/${instanceId}/light-fire/${step}`, { method: 'POST' }
    ),
    breakthroughOriginalLiberation: (instanceId) => requestJson(
        `/api/original-heroes/liberation/${instanceId}/breakthrough`, { method: 'POST' }
    ),
    // GĐ 6.1: Tháp Cộng Hưởng (UIResonance)
    getResonance: () => requestJson('/api/resonance'),
    assignResonanceSlot: (slotIndex, instanceId) => requestJson(
        `/api/resonance/slots/${slotIndex}/assign?instanceId=${instanceId}`, { method: 'POST' }
    ),
    removeResonanceSlot: (slotIndex) => requestJson(
        `/api/resonance/slots/${slotIndex}`, { method: 'DELETE' }
    ),
    unlockResonanceSlot: () => requestJson('/api/resonance/slots/unlock', { method: 'POST' }),
    // GĐ 6.0c: Nhiệm vụ gốc (mission_pb: Daily / DailyActive / Achievement / MainTask)
    getOriginalMissions: () => requestJson('/api/original/missions'),
    claimOriginalDailyMission: (id) => requestJson(`/api/original/missions/daily/${id}/claim`, { method: 'POST' }),
    claimOriginalDailyActive: (id) => requestJson(`/api/original/missions/daily-active/${id}/claim`, { method: 'POST' }),
    claimOriginalAchievement: (id) => requestJson(`/api/original/missions/achievements/${id}/claim`, { method: 'POST' }),
    claimOriginalMainTask: (id) => requestJson(`/api/original/missions/main-tasks/${id}/claim`, { method: 'POST' }),
    // GĐ 6.0d: Túi đồ gốc (item_pb: mở rương / hộp tự chọn / ghép mảnh / bán)
    getOriginalBag: () => requestJson('/api/original/bag'),
    useOriginalBagItem: (itemId, count = 1, choiceIndex = null) => requestJson(
        `/api/original/bag/${itemId}/use?count=${count}${choiceIndex != null ? `&choiceIndex=${choiceIndex}` : ''}`,
        { method: 'POST' }
    ),
    composeOriginalHeroShards: (itemId, times = 1) => requestJson(
        `/api/original/bag/${itemId}/compose?times=${times}`, { method: 'POST' }
    ),
    sellOriginalBagItem: (itemId, count = 1) => requestJson(
        `/api/original/bag/${itemId}/sell?count=${count}`, { method: 'POST' }
    ),
    // GĐ 6.0f: Cửa hàng gốc (TAB_Shop/Goods), Mua Vàng (TAB_Gold) & Quà Online (TAB_HangupTime)
    getOriginalShop: (shopId = 1) => requestJson(`/api/original/shop/${shopId}`),
    refreshOriginalShop: (shopId = 1) => requestJson(`/api/original/shop/${shopId}/refresh`, { method: 'POST' }),
    buyOriginalShopGoods: (shopId, goodsId) => requestJson(`/api/original/shop/${shopId}/buy/${goodsId}`, { method: 'POST' }),
    getOriginalGoldBuy: () => requestJson('/api/original/gold'),
    buyOriginalGold: (tierId) => requestJson(`/api/original/gold/buy/${tierId}`, { method: 'POST' }),
    getOriginalOnline: () => requestJson('/api/original/online'),
    claimOriginalOnline: (id) => requestJson(`/api/original/online/${id}/claim`, { method: 'POST' }),
    // C3: Hộp Thư gốc (mail_pb: MSG_MAIL_LOAD / READ / ALL_READ / DELETE, TAB_Mail)
    getOriginalMail: () => requestJson('/api/original/mail'),
    readOriginalMail: (id) => requestJson(`/api/original/mail/${id}/read`, { method: 'POST' }),
    claimAllOriginalMail: () => requestJson('/api/original/mail/claim-all', { method: 'POST' }),
    deleteOriginalMail: (mailIds = null) => requestJson('/api/original/mail/delete', {
        method: 'POST',
        body: JSON.stringify({ mailIds: mailIds && mailIds.length ? mailIds : null }),
    }),
    // C4: Quà VIP & Đặc quyền VIP gốc (TAB_VipPrivilege / TAB_Vip / TAB_VipShow / recharge_pb)
    getOriginalVip: () => requestJson('/api/original/vip'),
    claimOriginalVipGift: (vipLevel) => requestJson(`/api/original/vip/claim/${vipLevel}`, { method: 'POST' }),
    // GĐ 3.5–3.8: Kho đồ canonical, Trang bị/Rune/Thiên Phú/Bảo Khí & Thức Tỉnh/Tái Sinh/Điều Trả
    getOriginalHeroLoadout: (instanceId) => requestJson(`/api/original-heroes/loadout/${instanceId}`),
    getOriginalEquipmentCatalogForSlot: (originalHeroId, slotIndex) =>
        requestJson(`/api/original-heroes/${originalHeroId}/equipment-catalog/${slotIndex}`),
    craftOriginalEquipment: (configId) => requestJson(`/api/original-heroes/loadout/equipment/craft?configId=${configId}`, { method: 'POST' }),
    enhanceOriginalEquipment: (equipmentId) => requestJson(`/api/original-heroes/loadout/equipment/${equipmentId}/enhance`, { method: 'POST' }),
    equipOriginalEquipment: (instanceId, slotIndex, equipmentId) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/equipment/${slotIndex}/equip?equipmentId=${equipmentId}`, { method: 'POST' }
    ),
    unequipOriginalEquipment: (instanceId, slotIndex) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/equipment/${slotIndex}/unequip`, { method: 'POST' }
    ),
    quickEquipOriginalEquipment: (instanceId) => requestJson(`/api/original-heroes/loadout/${instanceId}/equipment/quick-equip`, { method: 'POST' }),
    unequipAllOriginalEquipment: (instanceId) => requestJson(`/api/original-heroes/loadout/${instanceId}/equipment/unequip-all`, { method: 'POST' }),
    equipOriginalRune: (instanceId, slotIndex, sigilId) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/runes/${slotIndex}/equip?sigilId=${sigilId}`, { method: 'POST' }
    ),
    unequipOriginalRune: (instanceId, slotIndex) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/runes/${slotIndex}/unequip`, { method: 'POST' }
    ),
    equipOriginalTalent: (instanceId, slotIndex, talentItemId) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/talents/${slotIndex}/equip?talentItemId=${talentItemId}`, { method: 'POST' }
    ),
    unequipOriginalTalent: (instanceId, slotIndex) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/talents/${slotIndex}/unequip`, { method: 'POST' }
    ),
    equipOriginalRelic: (instanceId, relicId) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/relics/equip?relicId=${relicId}`, { method: 'POST' }
    ),
    unequipOriginalRelic: (instanceId, relicId) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/relics/unequip?relicId=${relicId}`, { method: 'POST' }
    ),
    quickEquipOriginalRelics: (instanceId) => requestJson(`/api/original-heroes/loadout/${instanceId}/relics/quick-equip`, { method: 'POST' }),
    unequipAllOriginalRelics: (instanceId) => requestJson(`/api/original-heroes/loadout/${instanceId}/relics/unequip-all`, { method: 'POST' }),
    getOriginalHeroLock: (instanceId) => requestJson(`/api/original-hero-progression/instances/${instanceId}/lock`),
    setOriginalHeroLock: (instanceId, locked) => requestJson(
        `/api/original-hero-progression/instances/${instanceId}/lock`,
        { method: 'POST', body: JSON.stringify({ locked: !!locked }) }
    ),
    getOriginalAwakenPreview: (instanceId) => requestJson(`/api/original-hero-progression/instances/${instanceId}/awaken-preview`),
    awakenOriginalHero: (instanceId, fodderInstanceIds, fodderItemIds = []) => requestJson(
        `/api/original-hero-progression/instances/${instanceId}/awaken`,
        { method: 'POST', body: JSON.stringify({ fodderInstanceIds, fodderItemIds }) }
    ),
    resetOriginalHero: (instanceId) => requestJson(`/api/original-hero-progression/instances/${instanceId}/reset`, { method: 'POST' }),
    dismantleOriginalHero: (instanceId) => requestJson(`/api/original-hero-progression/instances/${instanceId}/dismantle`, { method: 'POST' }),
    getOriginalHeroSourceData: (originalHeroId) => requestJson(`/api/original-heroes/${originalHeroId}/source-data`),
    getOriginalHeroInstanceProgression: (instanceId) => requestJson(`/api/original-hero-progression/instances/${instanceId}`),
    levelUpOriginalHeroInstance: (instanceId, times = 1) => requestJson(
        `/api/original-hero-progression/instances/${instanceId}/level-up?times=${times}`,
        { method: 'POST' }
    ),
    breakthroughOriginalHeroInstance: (instanceId) => requestJson(
        `/api/original-hero-progression/instances/${instanceId}/breakthrough`,
        { method: 'POST' }
    ),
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
    decomposeTalentItems: (itemId, count = 1) => requestJson(
        `/api/talents/${itemId}/decompose?count=${count}`,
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
    craftTalentItems: (talentCode, count = 1, currency = 'ESSENCE') => requestJson(
        `/api/talents/craft?talentCode=${encodeURIComponent(talentCode)}&count=${count}&currency=${encodeURIComponent(currency)}`,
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
    decomposeSigil: (sigilId) => requestJson(
        `/api/sigils/${sigilId}/decompose`,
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
    summon: (count = 1, banner = 'PREMIUM') => requestJson(`/api/summon?count=${count}&banner=${encodeURIComponent(banner)}`, { method: 'POST' }),
    getSummonInfo: () => requestJson('/api/summon/info'),
    redeemSummonPoints: () => requestJson('/api/summon/points/redeem', { method: 'POST' }),
    getIdleBattle: () => requestJson('/api/campaign/idle-battle'),
    // Epic 13B: cấu hình client, thưởng online, nhiệm vụ chính, hộp thư, thông tin cá nhân
    getClientConfig: () => requestJson('/api/client-config'),
    onlineHeartbeat: () => requestJson('/api/online/heartbeat', { method: 'POST' }),
    claimOnline: (i) => requestJson(`/api/online/claim/${i}`, { method: 'POST' }),
    getMainQuest: () => requestJson('/api/main-quest'),
    claimMainQuest: () => requestJson('/api/main-quest/claim', { method: 'POST' }),
    getMail: () => requestJson('/api/mail'),
    readMail: (id) => requestJson(`/api/mail/${id}/read`, { method: 'POST' }),
    claimMail: (id) => requestJson(`/api/mail/${id}/claim`, { method: 'POST' }),
    claimAllMail: () => requestJson('/api/mail/claim-all', { method: 'POST' }),
    getProfileCard: () => requestJson('/api/profile-card'),
    setProfileTitle: (code) => requestJson(`/api/profile-card/title/${code}`, { method: 'POST' }),
    // Skin tướng + công cụ demo (test-mode)
    getHeroSkins: (heroId) => requestJson(`/api/heroes/${heroId}/skins`),
    buyHeroSkin: (heroId, code) => requestJson(`/api/heroes/${heroId}/skins/${code}/buy`, { method: 'POST' }),
    equipHeroSkin: (heroId, code) => requestJson(`/api/heroes/${heroId}/skins/${code}/equip`, { method: 'POST' }),
    devGrantHero: (code) => requestJson(`/api/dev/grant-hero/${code}`, { method: 'POST' }),
    // BL-64: Chiến Lệnh
    getBattlePass: () => requestJson('/api/battle-pass'),
    claimPass: (level, premium) => requestJson(`/api/battle-pass/claim/${level}?premium=${premium ? 'true' : 'false'}`, { method: 'POST' }),
    claimAllPass: () => requestJson('/api/battle-pass/claim-all', { method: 'POST' }),
    unlockPassPremium: () => requestJson('/api/battle-pass/unlock-premium', { method: 'POST' }),
    buyPassLevel: () => requestJson('/api/battle-pass/buy-level', { method: 'POST' }),
    // Nhóm 3: Bạn bè, Chat, thành viên Bang hội, thẻ người chơi khác
    getPlayerCard: (id) => requestJson(`/api/profile-card/player/${id}`),
    getFriends: () => requestJson('/api/friends'),
    searchFriends: (q) => requestJson(`/api/friends/search?q=${encodeURIComponent(q || '')}`),
    friendRequest: (id) => requestJson(`/api/friends/${id}/request`, { method: 'POST' }),
    friendAccept: (id) => requestJson(`/api/friends/${id}/accept`, { method: 'POST' }),
    friendDecline: (id) => requestJson(`/api/friends/${id}/decline`, { method: 'POST' }),
    friendRemove: (id) => requestJson(`/api/friends/${id}/remove`, { method: 'POST' }),
    friendGift: (id) => requestJson(`/api/friends/${id}/gift`, { method: 'POST' }),
    friendGiftAll: () => requestJson('/api/friends/gift-all', { method: 'POST' }),
    friendClaimGifts: () => requestJson('/api/friends/gifts/claim', { method: 'POST' }),
    getGuildMembers: () => requestJson('/api/guild/members'),
    getRanks: () => requestJson('/api/ranks'),
    getRankBoard: (type) => requestJson(`/api/ranks/${encodeURIComponent(type)}`),
    getChat: (channel, afterId = 0) => requestJson(`/api/chat?channel=${channel}&afterId=${afterId}`),
    sendChat: (channel, content, afterId = 0) => requestJson(`/api/chat?afterId=${afterId}`, { method: 'POST', body: JSON.stringify({ channel, content }) }),
    // Epic 13: Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện
    getTreasure: () => requestJson('/api/treasure'),
    spinTreasure: (premium, count) => requestJson(`/api/treasure/spin?premium=${premium}&count=${count}`, { method: 'POST' }),
    refreshTreasure: () => requestJson('/api/treasure/refresh', { method: 'POST' }),
    claimTreasureMilestone: (i) => requestJson(`/api/treasure/milestone/${i}/claim`, { method: 'POST' }),
    getFactionSummon: () => requestJson('/api/faction-summon'),
    factionSummon: (faction, count = 1) => requestJson(`/api/faction-summon?faction=${faction}&count=${count}`, { method: 'POST' }),
    transmuteHero: (heroId) => requestJson(`/api/faction-summon/transmute/${heroId}`, { method: 'POST' }),
    buyFactionHero: (code) => requestJson(`/api/faction-summon/shop/${code}`, { method: 'POST' }),
    getBounty: () => requestJson('/api/bounty'),
    refreshBounty: () => requestJson('/api/bounty/refresh', { method: 'POST' }),
    dispatchBounty: (id, heroIds) => requestJson(`/api/bounty/${id}/dispatch`, { method: 'POST', body: JSON.stringify({ heroIds }) }),
    quickBounty: (id) => requestJson(`/api/bounty/${id}/quick`, { method: 'POST' }),
    claimBounty: (id) => requestJson(`/api/bounty/${id}/claim`, { method: 'POST' }),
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
    refreshArenaOpponents: () => requestJson('/api/arena/refresh', { method: 'POST' }),
    buyArenaTickets: (count = 1) => requestJson(`/api/arena/tickets/buy?count=${count}`, { method: 'POST' }),
    claimArenaSeasonChest: (index) => requestJson(`/api/arena/season-chest/${index}/claim`, { method: 'POST' }),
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
    }),

    // GĐ 6.1: Điều Trả hàng loạt (UIResearch) & Điện Anh Linh (UIHeroUpload)
    previewBatchDismantleOriginalHeroes: (instanceIds) => requestJson('/api/original-hero-progression/instances/batch-dismantle-preview', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    batchDismantleOriginalHeroes: (instanceIds) => requestJson('/api/original-hero-progression/instances/batch-dismantle', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    getHeroUploadOverview: () => requestJson('/api/original/hero-upload'),
    uploadHeroSouls: (instanceIds) => requestJson('/api/original/hero-upload/upload', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    rebornHeroSoul: (index) => requestJson(`/api/original/hero-upload/reborn/${index}`, { method: 'POST' }),
    claimHeroUploadDailyGift: () => requestJson('/api/original/hero-upload/daily-gift', { method: 'POST' }),
    claimHeroUploadAchievement: (tierId) => requestJson(`/api/original/hero-upload/achievement/${tierId}`, { method: 'POST' })
};
