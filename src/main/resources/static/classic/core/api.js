import { getSummonStorageMode } from './summon-storage.js';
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

// ------------------------------------------------------------------
// Tầng tối ưu độ trễ toàn hệ thống:
// 1. Gộp GET trùng đang bay (in-flight deduplication)
// 2. Bộ nhớ đệm TTL ngắn cho GET (catalog tĩnh 2 phút, trạng thái người chơi 3 giây)
// 3. Tự động xóa cache động ngay sau mọi POST/PUT/DELETE/PATCH hoặc đổi tài khoản
// ------------------------------------------------------------------
const DEFAULT_GET_TTL_MS = 3000;
const STATIC_GET_TTL_MS = 120000;
const MAX_CACHE_ENTRIES = 160;

const inFlightGets = new Map(); // url -> Promise<any>
const getCache = new Map();     // url -> { data, exp, isStatic }
let apiMutationSeq = 0;

const perfStats = {
    totalRequests: 0,
    networkFetches: 0,
    dedupHits: 0,
    cacheHits: 0,
    invalidations: 0,
};

function cloneData(val) {
    if (val == null || typeof val !== 'object') return val;
    try {
        if (typeof structuredClone === 'function') return structuredClone(val);
    } catch { /* fallback */ }
    try {
        return JSON.parse(JSON.stringify(val));
    } catch {
        return val;
    }
}

function getCachePolicy(url, options) {
    if (options?.noCache || options?.force) return { ttl: 0, isStatic: false };
    if (typeof options?.cacheTtlMs === 'number') {
        return { ttl: Math.max(0, options.cacheTtlMs), isStatic: Boolean(options.staticCache) };
    }
    if (url.startsWith('/api/chat')
        || url.startsWith('/api/auth/')
        || url.startsWith('/api/campaign/idle-battle')
        || url.startsWith('/api/guide')) {
        return { ttl: 0, isStatic: false };
    }
    if (url.startsWith('/api/original-heroes/source/')
        || url.startsWith('/api/client-config')) {
        return { ttl: STATIC_GET_TTL_MS, isStatic: true };
    }
    return { ttl: DEFAULT_GET_TTL_MS, isStatic: false };
}

export function getApiMutationSeq() {
    return apiMutationSeq;
}

export function invalidateApiCache(prefix = null, { includeStatic = false } = {}) {
    apiMutationSeq += 1;
    perfStats.invalidations += 1;
    for (const [key, entry] of getCache.entries()) {
        if (!includeStatic && entry.isStatic) continue;
        if (!prefix || key.startsWith(prefix)) {
            getCache.delete(key);
        }
    }
    if (!prefix) {
        inFlightGets.clear();
    } else {
        for (const key of inFlightGets.keys()) {
            if (key.startsWith(prefix)) inFlightGets.delete(key);
        }
    }
}

export function peekApiCache(url) {
    const entry = getCache.get(url);
    if (!entry) return null;
    return cloneData(entry.data);
}

function writeCache(url, data, ttl, isStatic) {
    if (ttl <= 0) return;
    if (getCache.size >= MAX_CACHE_ENTRIES) {
        const oldestKey = getCache.keys().next().value;
        if (oldestKey !== undefined) getCache.delete(oldestKey);
    }
    getCache.set(url, { data: cloneData(data), exp: Date.now() + ttl, isStatic });
}

if (typeof document !== 'undefined') {
    document.addEventListener('classic:auth-changed', () => {
        invalidateApiCache(null, { includeStatic: false });
    });
}

if (typeof window !== 'undefined') {
    window.__hvbvPerf = {
        getStats: () => ({ ...perfStats, cacheSize: getCache.size, inFlight: inFlightGets.size, mutationSeq: apiMutationSeq }),
        clearCache: () => invalidateApiCache(null, { includeStatic: true }),
    };
}

async function rawFetchJson(url, options = {}, retriedCsrf = false) {
    const method = (options.method || 'GET').toUpperCase();
    const isMutating = method !== 'GET' && method !== 'HEAD';
    const extraHeaders = {};
    if (isMutating) {
        let csrf = getCookie('XSRF-TOKEN');
        if (!csrf) {
            await fetch('/api/auth/session', { credentials: 'same-origin' }); // chỉ để lấy cookie CSRF; khác /me ở chỗ không tạo Khách
            csrf = getCookie('XSRF-TOKEN');
        }
        if (csrf) {
            extraHeaders['X-XSRF-TOKEN'] = csrf;
        }
    }
    perfStats.networkFetches += 1;
    const fetchOpts = { ...options };
    delete fetchOpts.noCache;
    delete fetchOpts.force;
    delete fetchOpts.cacheTtlMs;
    delete fetchOpts.staticCache;
    delete fetchOpts.__retried409;

    const res = await fetch(url, {
        credentials: 'same-origin',
        headers: { 'Content-Type': 'application/json', ...extraHeaders, ...(fetchOpts.headers || {}) },
        ...fetchOpts,
    });
    if (res.status === 403 && isMutating && !retriedCsrf) {
        await fetch('/api/auth/session', { credentials: 'same-origin' }); // chỉ để lấy cookie CSRF; khác /me ở chỗ không tạo Khách
        return rawFetchJson(url, options, true);
    }
    // GET song song lần đầu trong ngày có thể đụng khoá lạc quan (HTTP 409) khi server tạo/reset bản ghi ngày → thử lại 1 lần
    if (res.status === 409 && !isMutating && !options.__retried409) {
        await new Promise(r => setTimeout(r, 150));
        return rawFetchJson(url, { ...options, __retried409: true }, retriedCsrf);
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
        const err = new Error(msg);
        err.status = res.status;
        throw err;
    }
    return data;
}

async function requestJson(url, options = {}) {
    perfStats.totalRequests += 1;
    const method = (options.method || 'GET').toUpperCase();
    const isMutating = method !== 'GET' && method !== 'HEAD';

    if (isMutating) {
        try {
            const data = await rawFetchJson(url, options, false);
            invalidateApiCache();
            if (typeof document !== 'undefined') document.dispatchEvent(new CustomEvent('classic:api-write', { detail: { url } }));
            return data;
        } catch (err) {
            // Dù lỗi vẫn tăng seq nhẹ nếu server có thể đã thay đổi trạng thái một phần
            throw err;
        }
    }

    const { ttl, isStatic } = getCachePolicy(url, options);
    const now = Date.now();
    if (ttl > 0) {
        const cached = getCache.get(url);
        if (cached && cached.exp > now) {
            perfStats.cacheHits += 1;
            return cloneData(cached.data);
        }
    }

    if (inFlightGets.has(url)) {
        perfStats.dedupHits += 1;
        return inFlightGets.get(url).then(cloneData);
    }

    const startSeq = apiMutationSeq;
    const p = rawFetchJson(url, options, false)
        .then((data) => {
            if (ttl > 0 && (isStatic || apiMutationSeq === startSeq)) {
                writeCache(url, data, ttl, isStatic);
            }
            return data;
        })
        .finally(() => {
            if (inFlightGets.get(url) === p) {
                inFlightGets.delete(url);
            }
        });

    inFlightGets.set(url, p);
    return p.then(cloneData);
}

export const GameApi = {
    getState: (opts) => requestJson('/api/state', opts),
    getStateSummary: (opts) => requestJson('/api/state/summary', opts),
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
    sweepOriginalInstance: (type, all = false, difficulty = null) => {
        const qs = new URLSearchParams({ all: String(Boolean(all)) });
        if (difficulty != null && !all) qs.set('difficulty', String(difficulty));
        return requestJson(`/api/original/instances/${type}/sweep?${qs.toString()}`, { method: 'POST' });
    },
    // Cung Hades gốc (TAB_PurgatoryTower)
    getOriginalPurgatory: () => requestJson('/api/original/purgatory'),
    challengeOriginalPurgatory: (layer) => requestJson(`/api/original/purgatory/challenge/${layer}`, { method: 'POST' }),
    sweepOriginalPurgatory: () => requestJson('/api/original/purgatory/sweep', { method: 'POST' }),
    buyOriginalPurgatory: () => requestJson('/api/original/purgatory/buy', { method: 'POST' }),
    claimOriginalPurgatoryStar: (type, index) => requestJson(`/api/original/purgatory/star-reward/${type}/${index}`, { method: 'POST' }),
    getOriginalPurgatoryRank: () => requestJson('/api/original/purgatory/rank'),
    getOriginalHeroCollection: () => requestJson('/api/original-heroes/collection'),
    getOriginalHeroFormation: (lineupType) => requestJson(
        lineupType && Number(lineupType) !== 1
            ? `/api/original-heroes/formation/types/${encodeURIComponent(lineupType)}`
            : '/api/original-heroes/formation'
    ),
    listOriginalHeroFormations: () => requestJson('/api/original-heroes/formation/all'),
    /** Lực chiến xem trước của đội đang bày — cùng công thức với lực chiến màn hình chính. */
    previewOriginalFormationPower: (payload) => requestJson('/api/original-heroes/formation/preview-power', {
        method: 'POST',
        body: JSON.stringify(payload),
    }),
    updateOriginalHeroFormation: (payload, lineupType) => requestJson(
        lineupType && Number(lineupType) !== 1
            ? `/api/original-heroes/formation/types/${encodeURIComponent(lineupType)}`
            : '/api/original-heroes/formation',
        {
            method: 'PUT',
            body: JSON.stringify(payload)
        }
    ),
    grantOriginalHeroTutorialFirstSummon: () => requestJson('/api/original-heroes/tutorial-first-summon', { method: 'POST' }),
    getOriginalHeroSummonCatalog: () => requestJson('/api/original-heroes/summon/catalog'),
    getOriginalHeroSummonState: () => requestJson('/api/original-heroes/summon/state'),
    pullOriginalHeroSummon: (banner = 'PREMIUM', count = 1, storage = getSummonStorageMode()) => requestJson(
        `/api/original-heroes/summon/pull?banner=${encodeURIComponent(banner)}&count=${count}&storage=${storage}`,
        { method: 'POST' }
    ),
    redeemOriginalHeroSummonLucky: (storage = getSummonStorageMode()) => requestJson(`/api/original-heroes/summon/lucky-redeem?storage=${storage}`, { method: 'POST' }),
    getOriginalFactionSummon: () => requestJson('/api/original-heroes/faction-summon'),
    pullOriginalFactionSummon: (crystalId = 1, count = 1, storage = getSummonStorageMode()) => requestJson(
        `/api/original-heroes/faction-summon/pull?crystalId=${crystalId}&count=${count}&storage=${storage}`,
        { method: 'POST' }
    ),
    transmuteOriginalHero: (instanceId) => requestJson(
        `/api/original-heroes/faction-summon/transmute/${instanceId}`,
        { method: 'POST' }
    ),
    buyOriginalFactionShopHero: (originalHeroId, count = 1) => requestJson(
        `/api/original-heroes/faction-summon/shop/${originalHeroId}?count=${Math.max(1, Math.min(99, Math.trunc(Number(count) || 1)))}`,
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
    // GĐ 6.1 / F20: Tháp Cộng Hưởng (UIResonance*, Luật 21 & 108)
    getResonance: () => requestJson('/api/resonance'),
    assignResonanceSlot: (slotIndex, instanceId) => requestJson(
        `/api/resonance/slots/${slotIndex}/assign?instanceId=${instanceId}`, { method: 'POST' }
    ),
    previewRemoveResonanceSlot: (slotIndex) => requestJson(`/api/resonance/slots/${slotIndex}/remove-preview`),
    removeResonanceSlot: (slotIndex) => requestJson(
        `/api/resonance/slots/${slotIndex}`, { method: 'DELETE' }
    ),
    cleanResonanceSlotCd: (slotIndex) => requestJson(
        `/api/resonance/slots/${slotIndex}/clean-cd`, { method: 'POST' }
    ),
    unlockResonanceSlot: () => requestJson('/api/resonance/slots/unlock', { method: 'POST' }),
    activateResonanceBoost: () => requestJson('/api/resonance/amplify', { method: 'POST' }),
    upgradeResonanceBoost: () => requestJson('/api/resonance/level-up', { method: 'POST' }),
    getResonanceBoostHistory: () => requestJson('/api/resonance/history'),
    getResonanceInherit: () => requestJson('/api/resonance/equip'),
    assignResonanceInheritParent: (position, instanceId) => requestJson(
        `/api/resonance/equip/groups/${position}/parent?instanceId=${instanceId}`, { method: 'POST' }
    ),
    removeResonanceInheritParent: (position) => requestJson(
        `/api/resonance/equip/groups/${position}/parent`, { method: 'DELETE' }
    ),
    unlockResonanceInheritChild: (position, childIndex) => requestJson(
        `/api/resonance/equip/groups/${position}/children/${childIndex}/unlock`, { method: 'POST' }
    ),
    checkResonanceInheritLineups: (position, instanceId) => requestJson(
        `/api/resonance/equip/groups/${position}/lineup-check?instanceId=${instanceId}`),
    assignResonanceInheritChild: (position, childIndex, instanceId, unload = false) => requestJson(
        `/api/resonance/equip/groups/${position}/children/${childIndex}?instanceId=${instanceId}&unload=${unload}`, { method: 'POST' }
    ),
    removeResonanceInheritChild: (position, childIndex) => requestJson(
        `/api/resonance/equip/groups/${position}/children/${childIndex}`, { method: 'DELETE' }
    ),
    /** kind: RUNE | TALENT | TREASURE; slot từ 1; own = dùng đồ của bản thân. */
    toggleResonanceInheritSlot: (position, childIndex, kind, slot, own) => requestJson(
        `/api/resonance/equip/groups/${position}/children/${childIndex}/toggle?kind=${kind}&slot=${slot}&own=${own}`, { method: 'PUT' }
    ),
    // GĐ 6.0c: Nhiệm vụ gốc (mission_pb: Daily / DailyActive / Achievement / MainTask)
    getOriginalMissions: () => requestJson('/api/original/missions'),
    claimOriginalDailyMission: (id) => requestJson(`/api/original/missions/daily/${id}/claim`, { method: 'POST' }),
    claimOriginalDailyActive: (id) => requestJson(`/api/original/missions/daily-active/${id}/claim`, { method: 'POST' }),
    claimOriginalAchievement: (id) => requestJson(`/api/original/missions/achievements/${id}/claim`, { method: 'POST' }),
    claimOriginalMainTask: (id) => requestJson(`/api/original/missions/main-tasks/${id}/claim`, { method: 'POST' }),
    // GĐ 6.0d: Túi đồ gốc (item_pb: mở rương / hộp tự chọn / ghép mảnh / bán)
    getOriginalBag: () => requestJson('/api/original/bag'),
    getOriginalBagItemDetail: (itemId) => requestJson(`/api/original/bag/item/${itemId}`),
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
    openAllOriginalBagChests: () => requestJson('/api/original/bag/open-all', { method: 'POST' }),
    composeAllOriginalHeroShards: () => requestJson('/api/original/bag/compose-all', { method: 'POST' }),
    sellOriginalBagEquipment: (equipmentId) => requestJson(
        `/api/original/bag/equipments/${equipmentId}/sell`, { method: 'POST' }
    ),
    sellOriginalBagEquipmentsBulk: (maxQuality = 2) => requestJson(
        `/api/original/bag/equipments/sell-bulk?maxQuality=${maxQuality}`, { method: 'POST' }
    ),
    // GĐ 6.0f: Cửa hàng gốc (TAB_Shop/Goods), Mua Vàng (TAB_Gold) & Quà Online (TAB_HangupTime)
    getOriginalShop: (shopId = 1) => requestJson(`/api/original/shop/${shopId}`),
    refreshOriginalShop: (shopId = 1) => requestJson(`/api/original/shop/${shopId}/refresh`, { method: 'POST' }),
    buyOriginalShopGoods: (shopId, goodsId, count = 1) => requestJson(
        `/api/original/shop/${shopId}/buy/${goodsId}?count=${Math.max(1, Math.min(99, Math.trunc(Number(count) || 1)))}`,
        { method: 'POST' }
    ),
    // Shop Đặc Biệt (Topmenu sảnh: 9 danh mục hộp tự chọn & Ấn Ký Vàng ngẫu nhiên)
    // Trận Chiến Chén Thánh, Kho Báu Đế Vương, Cửa Hàng Bảo Khí
    getTemple: () => requestJson('/api/original/temple'),
    getTempleBoss: (pos) => requestJson(`/api/original/temple/${pos}`),
    challengeTemple: (pos, evolve) => requestJson(`/api/original/temple/${pos}/challenge?evolve=${evolve}`, { method: 'POST' }),
    getTrial: () => requestJson('/api/original/trial'),
    getDuelKing: () => requestJson('/api/original/duelking'),
    duelKingLineup: (index, team) => requestJson(`/api/original/duelking/lineup?index=${index}`, { method: 'POST', body: JSON.stringify(team) }),
    duelKingFight: (floor, level) => requestJson(`/api/original/duelking/fight?floor=${floor}&level=${level}`, { method: 'POST' }),
    duelKingCard: (floor, index) => requestJson(`/api/original/duelking/card?floor=${floor}&index=${index}`, { method: 'POST' }),
    duelKingReset: (floor) => requestJson(`/api/original/duelking/reset?floor=${floor}`, { method: 'POST' }),
    duelKingHelpers: (floor) => requestJson(`/api/original/duelking/helpers?floor=${floor}`),
    duelKingHelper: (floor, heroId) => requestJson(`/api/original/duelking/helper?floor=${floor}&heroId=${heroId}`, { method: 'POST' }),
    duelKingAuto: () => requestJson('/api/original/duelking/auto', { method: 'POST' }),
    duelKingFloorRank: (floor) => requestJson(`/api/original/duelking/floor-rank?floor=${floor}`),
    duelKingRewards: () => requestJson('/api/original/duelking/rewards'),
    getNational: () => requestJson('/api/original/national'),
    nationalLineup: (index, team) => requestJson(`/api/original/national/lineup?index=${index}`, { method: 'POST', body: JSON.stringify(team) }),
    nationalMatch: () => requestJson('/api/original/national/match', { method: 'POST' }),
    nationalFight: () => requestJson('/api/original/national/fight', { method: 'POST' }),
    nationalBuy: () => requestJson('/api/original/national/buy', { method: 'POST' }),
    nationalBox: (tier) => requestJson(`/api/original/national/box?tier=${tier}`, { method: 'POST' }),
    nationalTask: (index) => requestJson(`/api/original/national/task?index=${index}`, { method: 'POST' }),
    nationalLogs: () => requestJson('/api/original/national/logs'),
    nationalReplay: (id, bout) => requestJson(`/api/original/national/replay?id=${id}&bout=${bout}`),
    nationalPeople: (tier) => requestJson(`/api/original/national/people?tier=${tier}`),
    nationalRewards: () => requestJson('/api/original/national/rewards'),
    nationalHeroes: () => requestJson('/api/original/national/heroes'),
    nationalHero: (id) => requestJson(`/api/original/national/hero?id=${id}`),
    getExped: () => requestJson('/api/original/exped'),
    expedBoxes: (level) => requestJson(`/api/original/exped/boxes?level=${level}`),
    expedEnter: (level) => requestJson(`/api/original/exped/enter?level=${level}`, { method: 'POST' }),
    expedRetreat: () => requestJson('/api/original/exped/retreat', { method: 'POST' }),
    expedGo: (block) => requestJson(`/api/original/exped/go?block=${block}`, { method: 'POST' }),
    expedUse: (block) => requestJson(`/api/original/exped/use?block=${block}`, { method: 'POST' }),
    expedStage: (block) => requestJson(`/api/original/exped/stage?block=${block}`),
    expedLineup: (lineup) => requestJson('/api/original/exped/lineup', { method: 'POST', body: JSON.stringify(lineup) }),
    expedFight: (block) => requestJson(`/api/original/exped/fight?block=${block}`, { method: 'POST' }),
    expedLoot: (block) => requestJson(`/api/original/exped/loot?block=${block}`),
    expedPick: (block, buff) => requestJson(`/api/original/exped/pick?block=${block}&buff=${buff}`, { method: 'POST' }),
    expedOffers: (block) => requestJson(`/api/original/exped/offers?block=${block}`, { method: 'POST' }),
    expedHire: (block, index) => requestJson(`/api/original/exped/hire?block=${block}&index=${index}`, { method: 'POST' }),
    getEvents: () => requestJson('/api/original/events'),
    eventPlay: (path = '', args = null) => requestJson(`/api/original/events/play/${path}${args ? `?${new URLSearchParams(args)}` : ''}`, args ? { method: 'POST' } : undefined),
    getEventGoals: () => requestJson('/api/original/events/goals', { method: 'POST' }),
    claimEventGoal: (event, index) => requestJson(`/api/original/events/goals/claim?event=${event}&index=${index}`, { method: 'POST' }),
    getEventStore: () => requestJson('/api/original/events/store'),
    buyEventProduct: (id) => requestJson(`/api/original/events/store/buy?id=${id}`, { method: 'POST' }),
    claimEventProduct: (id) => requestJson(`/api/original/events/store/claim?id=${id}`, { method: 'POST' }),
    getEventGifts: () => requestJson('/api/original/events/gifts'),
    buyEventGift: (type) => requestJson(`/api/original/events/gifts/buy?type=${type}`, { method: 'POST' }),
    getTraining: () => requestJson('/api/original/events/training'),
    trainingFight: () => requestJson('/api/original/events/training/fight', { method: 'POST' }),
    trainingNext: () => requestJson('/api/original/events/training/next', { method: 'POST' }),
    getThousand: () => requestJson('/api/original/events/thousand'),
    thousandDraw: (slot) => requestJson(`/api/original/events/thousand/draw?slot=${slot}`, { method: 'POST' }),
    thousandClaim: (slot) => requestJson(`/api/original/events/thousand/claim?slot=${slot}`, { method: 'POST' }),
    getHunter: () => requestJson('/api/original/hunter'),
    hunterFight: () => requestJson('/api/original/hunter/fight', { method: 'POST' }),
    hunterSweep: () => requestJson('/api/original/hunter/sweep', { method: 'POST' }),
    getAntMan: () => requestJson('/api/original/antman'),
    antManLineup: (index, lineup) => requestJson(`/api/original/antman/lineup?index=${index}`, { method: 'POST', body: JSON.stringify(lineup) }),
    antManSwap: (index) => requestJson(`/api/original/antman/swap?index=${index}`, { method: 'POST' }),
    antManFight: () => requestJson('/api/original/antman/fight', { method: 'POST' }),
    getOcean: () => requestJson('/api/original/ocean'),
    oceanStage: (module, road, level) => requestJson(`/api/original/ocean/stage?module=${module}&road=${road}&level=${level}`),
    oceanBoss: (module) => requestJson(`/api/original/ocean/boss?module=${module}`),
    oceanRewards: () => requestJson('/api/original/ocean/rewards'),
    oceanLineup: (boss, lineup) => requestJson(`/api/original/ocean/lineup?boss=${boss}`, { method: 'POST', body: JSON.stringify(lineup) }),
    oceanFight: (module, road, level) => requestJson(`/api/original/ocean/fight?module=${module}&road=${road}&level=${level}`, { method: 'POST' }),
    oceanFightBoss: (module, buffs) => requestJson(`/api/original/ocean/fight-boss?module=${module}${buffs.length ? `&buffs=${buffs.join(',')}` : ''}`, { method: 'POST' }),
    getReborn: () => requestJson('/api/original/reborn'),
    rebornRank: (slot) => requestJson(`/api/original/reborn/rank?slot=${slot}`),
    rebornFight: (slot) => requestJson(`/api/original/reborn/fight?slot=${slot}`, { method: 'POST' }),
    getChess: () => requestJson('/api/original/chess'),
    chessMove: () => requestJson('/api/original/chess/move', { method: 'POST' }),
    chessChallenge: () => requestJson('/api/original/chess/challenge', { method: 'POST' }),
    chessNext: () => requestJson('/api/original/chess/next', { method: 'POST' }),
    chessBuy: (count) => requestJson(`/api/original/chess/buy?count=${count}`, { method: 'POST' }),
    chessExclusives: () => requestJson('/api/original/chess/exclusives'),
    chessActivate: (heroId) => requestJson(`/api/original/chess/activate?heroId=${heroId}`, { method: 'POST' }),
    chessRankRewards: () => requestJson('/api/original/chess/rank-rewards'),
    getMaze: () => requestJson('/api/original/maze'),
    startMaze: (heroIds) => requestJson('/api/original/maze/start', { method: 'POST', body: JSON.stringify(heroIds) }),
    mazeSelect: (heroId) => requestJson(`/api/original/maze/select?heroId=${heroId}`, { method: 'POST' }),
    mazeFight: (guard, skip = false) => requestJson(`/api/original/maze/fight?guard=${guard}&skip=${skip}`, { method: 'POST' }),
    mazeAnswer: (pos, choice) => requestJson(`/api/original/maze/answer?pos=${pos}&choice=${choice}`, { method: 'POST' }),
    mazeDivine: (pos, card) => requestJson(`/api/original/maze/divine?pos=${pos}&card=${card}`, { method: 'POST' }),
    mazeKey: (pos) => requestJson(`/api/original/maze/key?pos=${pos}`, { method: 'POST' }),
    mazeBox: (pos) => requestJson(`/api/original/maze/box?pos=${pos}`, { method: 'POST' }),
    mazePotion: (heroId) => requestJson(`/api/original/maze/potion?heroId=${heroId}`, { method: 'POST' }),
    mazePoison: (guard) => requestJson(`/api/original/maze/poison?guard=${guard}`, { method: 'POST' }),
    mazeSummon: () => requestJson('/api/original/maze/summon', { method: 'POST' }),
    mazeBuy: (index) => requestJson(`/api/original/maze/buy?index=${index}`, { method: 'POST' }),
    mazeSweep: () => requestJson('/api/original/maze/sweep', { method: 'POST' }),
    mazeGoal: () => requestJson('/api/original/maze/goal', { method: 'POST' }),
    mazeNext: () => requestJson('/api/original/maze/next', { method: 'POST' }),
    getConquer: () => requestJson('/api/original/conquer'),
    saveConquerLineup: (team) => requestJson('/api/original/conquer/lineup', { method: 'POST', body: JSON.stringify(team) }),
    conquerChallenge: (cell) => requestJson(`/api/original/conquer/challenge?cell=${cell}`, { method: 'POST' }),
    conquerChip: (cell, id) => requestJson(`/api/original/conquer/chip?cell=${cell}&id=${id}`, { method: 'POST' }),
    conquerHire: (cell, id) => requestJson(`/api/original/conquer/hire?cell=${cell}&id=${id}`, { method: 'POST' }),
    conquerFountain: (cell) => requestJson(`/api/original/conquer/fountain?cell=${cell}`, { method: 'POST' }),
    conquerRevive: (cell) => requestJson(`/api/original/conquer/revive?cell=${cell}`, { method: 'POST' }),
    conquerBuy: (cell, position) => requestJson(`/api/original/conquer/buy?cell=${cell}&position=${position}`, { method: 'POST' }),
    conquerLeaveShop: (cell) => requestJson(`/api/original/conquer/leave-shop?cell=${cell}`, { method: 'POST' }),
    conquerBox: () => requestJson('/api/original/conquer/box', { method: 'POST' }),
    conquerNext: () => requestJson('/api/original/conquer/next', { method: 'POST' }),
    conquerStone: () => requestJson('/api/original/conquer/stone', { method: 'POST' }),
    conquerSweep: () => requestJson('/api/original/conquer/sweep', { method: 'POST' }),
    startTrial: (team, leaseSlot) => requestJson(`/api/original/trial/start${leaseSlot >= 0 ? `?leaseSlot=${leaseSlot}` : ''}`, { method: 'POST', body: JSON.stringify(team) }),
    chooseTrialBuff: (id) => requestJson(`/api/original/trial/buff?id=${id}`, { method: 'POST' }),
    challengeTrial: () => requestJson('/api/original/trial/challenge', { method: 'POST' }),
    quitTrial: () => requestJson('/api/original/trial/quit', { method: 'POST' }),
    claimTrialFirst: () => requestJson('/api/original/trial/first-reward', { method: 'POST' }),
    getTrialFirstRewards: () => requestJson('/api/original/trial/first-rewards'),
    getTrialRankRewards: () => requestJson('/api/original/trial/rank-rewards'),
    getTrialDaily: () => requestJson('/api/original/trial/daily-rewards'),
    getTrialLease: () => requestJson('/api/original/trial/lease'),
    lendTrialHero: (heroId) => requestJson(`/api/original/trial/lease/lend?heroId=${heroId}`, { method: 'POST' }),
    borrowTrialHero: (friendId) => requestJson(`/api/original/trial/lease/borrow${friendId ? `?friendId=${friendId}` : ''}`, { method: 'POST' }),
    getChaos: () => requestJson('/api/original/chaos'),
    challengeChaos: (race, level) => requestJson(`/api/original/chaos/${race}/${level}/challenge`, { method: 'POST' }),
    sweepChaos: (race, level, count) => requestJson(`/api/original/chaos/${race}/${level}/sweep?count=${count}`, { method: 'POST' }),
    fastChaos: (race) => requestJson(`/api/original/chaos/${race}/fast`, { method: 'POST' }),
    buyChaos: (count) => requestJson(`/api/original/chaos/buy?count=${count}`, { method: 'POST' }),
    getChaosRankRewards: () => requestJson('/api/original/chaos/rank-rewards'),
    getGrailWar: () => requestJson('/api/original/grail/war'),
    challengeGrailWar: (stage, level) => requestJson(`/api/original/grail/war/${stage}/${level}/challenge`, { method: 'POST' }),
    sweepGrailWar: (stage, level) => requestJson(`/api/original/grail/war/${stage}/${level}/sweep`, { method: 'POST' }),
    buyGrailFight: () => requestJson('/api/original/grail/war/buy', { method: 'POST' }),
    claimGrailStarBox: (stage, pos) => requestJson(`/api/original/grail/war/${stage}/box/${pos}`, { method: 'POST' }),
    getGrailFete: () => requestJson('/api/original/grail/fete'),
    drawGrailFete: (count) => requestJson(`/api/original/grail/fete/draw?count=${count}`, { method: 'POST' }),
    claimGrailFeteBox: (pos) => requestJson(`/api/original/grail/fete/box/${pos}`, { method: 'POST' }),
    getGrailShop: (suit) => requestJson(`/api/original/grail/shop/${suit}`),
    buyGrailGoods: (goodsId, count) => requestJson(`/api/original/grail/shop/goods/${goodsId}/buy?count=${count}`, { method: 'POST' }),
    getSpecialShop: () => requestJson('/api/original/special-shop'),
    buySpecialShop: ({ categoryId, choiceId = null, quantity = 1 }) => requestJson('/api/original/special-shop/buy', {
        method: 'POST',
        body: JSON.stringify({
            categoryId,
            choiceId,
            quantity: Math.max(1, Math.min(99, Math.trunc(Number(quantity) || 1))),
        }),
    }),
    getOriginalGoldBuy: () => requestJson('/api/original/gold'),
    buyOriginalGold: (tierId) => requestJson(`/api/original/gold/buy/${tierId}`, { method: 'POST' }),
    getOriginalOnline: () => requestJson('/api/original/online'),
    claimOriginalOnline: (id) => requestJson(`/api/original/online/${id}/claim`, { method: 'POST' }),
    getOriginalSignin: () => requestJson('/api/original/signin'),
    claimOriginalSignin: () => requestJson('/api/original/signin/claim', { method: 'POST' }),
    claimOriginalSigninSum: (day) => requestJson(`/api/original/signin/sum/${day}/claim`, { method: 'POST' }),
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
    // C2: Săn Boss gốc (Tấn Công Thứ Nguyên / boss_pb / TAB_BossLevel / TAB_BossLevelReward)
    getOriginalBoss: () => requestJson('/api/original/boss'),
    challengeOriginalBoss: () => requestJson('/api/original/boss/challenge', { method: 'POST' }),
    buyOriginalBossAttempt: () => requestJson('/api/original/boss/buy', { method: 'POST' }),
    claimOriginalBossMilestone: (threshold) => requestJson(`/api/original/boss/milestones/${threshold}/claim`, { method: 'POST' }),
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
    upgradeOriginalTalent: (instanceId, slotIndex) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/talents/${slotIndex}/upgrade`, { method: 'POST' }
    ),
    forgetOriginalTalent: (instanceId, slotIndex) => requestJson(
        `/api/original-heroes/loadout/${instanceId}/talents/${slotIndex}/forget`, { method: 'POST' }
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
    reforgeSigil: (sigilId, lucky = false, locks = {}) => {
        const qs = new URLSearchParams({
            lucky: lucky ? 'true' : 'false',
            lockBase: locks?.lockBase ? 'true' : 'false',
            lockSkill1: locks?.lockSkill1 ? 'true' : 'false',
            lockSkill2: locks?.lockSkill2 ? 'true' : 'false',
        });
        return requestJson(`/api/sigils/${sigilId}/reforge?${qs.toString()}`, { method: 'POST' });
    },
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
    devGrantHero: (code) => requestJson(`/api/dev/grant-hero/${code}`, { method: 'POST' }),
    // BL-64: Chiến Lệnh
    getBattlePass: () => requestJson('/api/battle-pass'),
    claimPass: (level, premium) => requestJson(`/api/battle-pass/claim/${level}?premium=${premium ? 'true' : 'false'}`, { method: 'POST' }),
    claimAllPass: () => requestJson('/api/battle-pass/claim-all', { method: 'POST' }),
    unlockPassPremium: () => requestJson('/api/battle-pass/unlock-premium', { method: 'POST' }),
    buyPassLevel: () => requestJson('/api/battle-pass/buy-level', { method: 'POST' }),
    // Nhóm 3: Bạn bè, Chat, thành viên Bang hội, thẻ người chơi khác
    getPlayerView: (id) => requestJson(`/api/original/players/${id}/view`),
    getPlayerHeroView: (id, heroId) => requestJson(`/api/original/players/${id}/heroes/${heroId}`),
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
    friendClaimGiftFrom: (id) => requestJson(`/api/friends/${id}/gifts/claim`, { method: 'POST' }),
    friendSpar: (id) => requestJson(`/api/friends/${id}/spar`, { method: 'POST' }),
    getGuildMembers: () => requestJson('/api/guild/members'),
    getRanks: () => requestJson('/api/ranks'),
    getFollowerRank: () => requestJson('/api/original/follower-rank'),
    getRankBoard: (type) => requestJson(`/api/ranks/${encodeURIComponent(type)}`),
    getRankRewards: (type) => requestJson(`/api/ranks/${encodeURIComponent(type)}/rewards`),
    claimRankReward: (type, rewardId) => requestJson(`/api/ranks/${encodeURIComponent(type)}/rewards/${rewardId}/claim`, { method: 'POST' }),
    getChat: (channel, afterId = 0) => requestJson(`/api/chat?channel=${channel}&afterId=${afterId}`),
    getChatUnread: (world, guild) => requestJson(`/api/chat/unread?world=${world}&guild=${guild}`),
    getPrivateInbox: () => requestJson('/api/chat/private'),
    getPrivateChat: (playerId) => requestJson(`/api/chat/private/${playerId}`),
    sendPrivateChat: (playerId, content) => requestJson(`/api/chat/private/${playerId}`, { method: 'POST', body: JSON.stringify({ channel: 'PRIVATE', content }) }),
    deletePrivateChat: (playerId) => requestJson(`/api/chat/private/${playerId}`, { method: 'DELETE' }),
    getChatBlocks: () => requestJson('/api/chat/blocks'),
    addChatBlock: (playerId) => requestJson(`/api/chat/blocks/${playerId}`, { method: 'POST' }),
    removeChatBlock: (playerId) => requestJson(`/api/chat/blocks/${playerId}`, { method: 'DELETE' }),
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
    resetGuildTech: () => requestJson('/api/guild/tech/reset', { method: 'POST' }),
    updateGuildNotice: (notice) => requestJson('/api/guild/notice', {
        method: 'PUT',
        body: JSON.stringify({ notice })
    }),
    renameGuild: (name) => requestJson('/api/guild/rename', {
        method: 'PUT',
        body: JSON.stringify({ name })
    }),
    refreshGuildShop: () => requestJson('/api/guild/shop/refresh', { method: 'POST' }),
    buyGuildShopOffer: (offerCode) => requestJson(`/api/guild/shop/buy/${offerCode}`, { method: 'POST' }),

    // Epic 9: Quests, Welfare, VIP, Giftcode & Auth
    getAuthMe: () => requestJson('/api/auth/me'),
    /** {authenticated, username, hasGuest} — không tạo hồ sơ Khách như /me. */
    getAuthSession: () => requestJson('/api/auth/session'),
    issueLoginToken: () => requestJson('/api/auth/token', { method: 'POST' }),
    loginWithToken: (token) => requestJson('/api/auth/token/login', { method: 'POST', body: JSON.stringify({ token }) }),
    revokeLoginToken: (token) => requestJson('/api/auth/token/revoke', { method: 'POST', body: JSON.stringify({ token }) }),
    registerAccount: (username, password, displayName, keepGuestProgress = false) => requestJson('/api/auth/register', {
        method: 'POST',
        body: JSON.stringify({ username, password, displayName, keepGuestProgress })
    }),
    loginAccount: (username, password) => requestJson('/api/auth/login', {
        method: 'POST',
        body: JSON.stringify({ username, password })
    }),
    logoutAccount: () => requestJson('/api/auth/logout', { method: 'POST' }),
    changeAccountPassword: (currentPassword, newPassword) => requestJson('/api/auth/change-password', {
        method: 'POST',
        body: JSON.stringify({ currentPassword, newPassword }),
    }),
    renameProfile: (newName) => requestJson('/api/profile-card/rename', {
        method: 'POST',
        body: JSON.stringify({ newName }),
    }),
    setProfileAvatar: (modelId) => requestJson('/api/profile-card/avatar', {
        method: 'POST',
        body: JSON.stringify({ modelId }),
    }),
    setProfileFrame: (frameId) => requestJson(`/api/profile-card/frame/${frameId}`, { method: 'POST' }),
    setProfileModel: (modelId) => requestJson('/api/profile-card/model', {
        method: 'POST',
        body: JSON.stringify({ modelId }),
    }),

    getQuestsOverview: () => requestJson('/api/quests/overview'),
    claimQuest: (code) => requestJson(`/api/quests/claim/${code}`, { method: 'POST' }),

    getWelfareOverview: () => requestJson('/api/welfare/overview'),
    welfareCheckIn: () => requestJson('/api/welfare/check-in', { method: 'POST' }),
    claimVipGift: (vipLevel) => requestJson(`/api/welfare/vip/claim/${vipLevel}`, { method: 'POST' }),
    redeemGiftcode: (code) => requestJson('/api/welfare/giftcode/redeem', {
        method: 'POST',
        body: JSON.stringify({ code })
    }),

    // GĐ 6.1: Điều Trả hàng loạt (UIResearch), Cổng Xuyên Không (UIBackOff) & Điện Anh Linh (UIHeroUpload)
    previewBatchDismantleOriginalHeroes: (instanceIds) => requestJson('/api/original-hero-progression/instances/batch-dismantle-preview', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    batchDismantleOriginalHeroes: (instanceIds) => requestJson('/api/original-hero-progression/instances/batch-dismantle', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    getOriginalBackOffState: () => requestJson('/api/original-heroes/backoff/state'),
    buyOriginalBackOffStone: (itemId, count = 10) => requestJson(`/api/original-heroes/backoff/buy-stone?itemId=${itemId}&count=${count}`, { method: 'POST' }),
    previewOriginalBackOffReturn: (instanceId) => requestJson(`/api/original-heroes/backoff/return-preview/${instanceId}`),
    executeOriginalBackOffReturn: (instanceId) => requestJson(`/api/original-heroes/backoff/return/${instanceId}`, { method: 'POST' }),
    convertOriginalBackOffHero: (sourceInstanceId, costInstanceIds) => requestJson('/api/original-heroes/backoff/convert', {
        method: 'POST',
        body: JSON.stringify({ sourceInstanceId, costInstanceIds })
    }),
    rollOriginalFactionTransmute: (instanceId) => requestJson(`/api/original-heroes/faction-summon/transmute/${instanceId}/roll`, { method: 'POST' }),
    saveOriginalFactionTransmute: () => requestJson('/api/original-heroes/faction-summon/transmute/save', { method: 'POST' }),
    cancelOriginalFactionTransmute: () => requestJson('/api/original-heroes/faction-summon/transmute/cancel', { method: 'POST' }),
    unloadOriginalFactionHero: (instanceId) => requestJson(`/api/original-heroes/faction-summon/unload/${instanceId}`, { method: 'POST' }),
    summonOriginalFactionCard: (cardId, storage = getSummonStorageMode()) => requestJson(`/api/original-heroes/faction-summon/card-summon?cardId=${cardId}&storage=${storage}`, { method: 'POST' }),
    getHeroUploadOverview: () => requestJson('/api/original/hero-upload'),
    uploadHeroSouls: (instanceIds) => requestJson('/api/original/hero-upload/upload', {
        method: 'POST',
        body: JSON.stringify({ instanceIds })
    }),
    rebornHeroSoul: (index, opts = null) => requestJson(`/api/original/hero-upload/reborn/${index}`, {
        method: 'POST',
        ...(opts ? { body: JSON.stringify(opts) } : {}),
    }),
    claimHeroUploadDailyGift: () => requestJson('/api/original/hero-upload/daily-gift', { method: 'POST' }),
    claimHeroUploadAchievement: (tierId) => requestJson(`/api/original/hero-upload/achievement/${tierId}`, { method: 'POST' }),

    // C5: Tháp Hệ gốc (TAB_RaceTowerOpen, TAB_ClimbTower Type 2..6, TAB_MonsterEX, TAB_StageClear Type 12..16)
    getOriginalRaceTowers: () => requestJson('/api/original/race-towers'),
    getOriginalRaceTowerDetail: (raceType) => requestJson(`/api/original/race-towers/${raceType}`),
    challengeOriginalRaceTower: (raceType) => requestJson(`/api/original/race-towers/${raceType}/challenge`, { method: 'POST' }),
    claimOriginalRaceTowerStageClear: (raceType) => requestJson(`/api/original/race-towers/${raceType}/stage-clear/claim`, { method: 'POST' }),
    getOriginalRaceTowerRank: (raceType) => requestJson(`/api/original/race-towers/${raceType}/rank`),

    // E4: Duel Disk + Thẻ Quyết Đấu gốc (dueldisk_pb + card_pb)
    getOriginalDuelDisk: () => requestJson('/api/original/duel-disk'),
    levelUpOriginalDuelDisk: (times = 1) => requestJson(`/api/original/duel-disk/level-up?times=${times}`, { method: 'POST' }),
    breakthroughOriginalDuelDisk: () => requestJson('/api/original/duel-disk/breakthrough', { method: 'POST' }),
    equipOriginalDuelCard: (holeIndex, cardConfigId = 0) => requestJson(`/api/original/duel-disk/slots/${holeIndex}?cardConfigId=${cardConfigId}`, { method: 'POST' }),
    saveOriginalDuelSlotsBatch: (slots) => requestJson('/api/original/duel-disk/slots/batch', {
        method: 'POST',
        body: JSON.stringify({ slots })
    }),
    reorderOriginalDuelSlots: (order) => requestJson('/api/original/duel-disk/slots/reorder', {
        method: 'POST',
        body: JSON.stringify({ order })
    }),
    identifyOriginalDuelPack: (seatIndex, packItemId) => requestJson(`/api/original/duel-disk/identify?seatIndex=${seatIndex}&packItemId=${packItemId}`, { method: 'POST' }),
    starUpOriginalDuelCard: (cardConfigId) => requestJson(`/api/original/duel-disk/cards/${cardConfigId}/star-up`, { method: 'POST' }),
    evolveOriginalDuelCard: (cardConfigId) => requestJson(`/api/original/duel-disk/cards/${cardConfigId}/evolve`, { method: 'POST' }),
    resolveOriginalDuelCard: (cardConfigId, count = 1) => requestJson(`/api/original/duel-disk/cards/${cardConfigId}/resolve?count=${count}`, { method: 'POST' }),
    toggleLockOriginalDuelCard: (cardConfigId) => requestJson(`/api/original/duel-disk/cards/${cardConfigId}/lock`, { method: 'POST' }),
    buyOriginalDuelRelicPack: (count = 1) => requestJson(`/api/original/duel-disk/packs/buy-relic?count=${count}`, { method: 'POST' }),
    resolveOriginalDuelCardsBulk: (qualities) => requestJson('/api/original/duel-disk/cards/resolve-bulk', {
        method: 'POST',
        body: JSON.stringify({ qualities }),
    }),

    // G5: Hệ thống Tiếp Ứng gốc (hearten_pb / UISupport 12 màn CSB)
    getOriginalSupport: () => requestJson('/api/original/support'),
    freeDateOriginalSupport: (oneKey = false) => requestJson(`/api/original/support/free-date?oneKey=${oneKey ? 'true' : 'false'}`, { method: 'POST' }),
    unlockOriginalSupport: (heartenId) => requestJson(`/api/original/support/${heartenId}/unlock`, { method: 'POST' }),
    unlockAllOriginalSupports: () => requestJson('/api/original/support/unlock-all', { method: 'POST' }),
    dateOriginalSupport: (heartenId, auto = false) => requestJson(`/api/original/support/${heartenId}/date?auto=${auto ? 'true' : 'false'}`, { method: 'POST' }),
    giftOriginalSupport: (heartenId, count = 1) => requestJson(`/api/original/support/${heartenId}/gift?count=${count}`, { method: 'POST' }),
    skillUpOriginalSupport: (heartenId) => requestJson(`/api/original/support/${heartenId}/skill-up`, { method: 'POST' }),
    resetSkillOriginalSupport: (heartenId) => requestJson(`/api/original/support/${heartenId}/skill-reset`, { method: 'POST' }),
    refineOriginalSupport: (heartenId) => requestJson(`/api/original/support/${heartenId}/refine`, { method: 'POST' }),
    upgradeOriginalSupportEquip: (pos) => requestJson(`/api/original/support/equips/${pos}/upgrade`, { method: 'POST' }),
    claimOriginalSupportDailyBox: () => requestJson('/api/original/support/equips/daily-reward', { method: 'POST' }),
    deployOriginalSupport: (heartenId) => requestJson(`/api/original/support/deploy/${heartenId}`, { method: 'POST' }),

    // C6 / F22: Hệ thống Thần Khí gốc (artifact_pb / TAB_Artifact* / Chúc Phúc / Giải Phong Ấn / Ain Grande)
    getOriginalArtifacts: () => requestJson('/api/original/artifacts'),
    unlockOriginalArtifact: (id) => requestJson(`/api/original/artifacts/${id}/unlock`, { method: 'POST' }),
    claimArtifactOpenTask: (id, taskId) => requestJson(`/api/original/artifacts/${id}/tasks/${taskId}/claim`, { method: 'POST' }),
    // Thần Khí Ảo Hóa (UIMagicMagically)
    getArtifactSkins: () => requestJson('/api/original/artifacts/skins'),
    activateArtifactSkin: (type) => requestJson(`/api/original/artifacts/skins/${type}/activate`, { method: 'POST' }),
    trialArtifactSkin: (type) => requestJson(`/api/original/artifacts/skins/${type}/trial`, { method: 'POST' }),
    levelUpArtifactSkin: (type, cost) => requestJson(`/api/original/artifacts/skins/${type}/level-up?cost=${cost}`, { method: 'POST' }),
    wearArtifactSkin: (id, type) => requestJson(`/api/original/artifacts/${id}/skin?type=${type}`, { method: 'POST' }),
    equipOriginalArtifact: (id) => requestJson(`/api/original/artifacts/${id}/equip`, { method: 'POST' }),
    levelUpOriginalArtifact: (id, oneKey = false) => requestJson(`/api/original/artifacts/${id}/level-up?oneKey=${oneKey ? 'true' : 'false'}`, { method: 'POST' }),
    skillUpOriginalArtifact: (id) => requestJson(`/api/original/artifacts/${id}/skill-up`, { method: 'POST' }),
    refineOriginalArtifact: (id) => requestJson(`/api/original/artifacts/${id}/refine`, { method: 'POST' }),
    sealOriginalArtifact: (id, count = 1) => requestJson(`/api/original/artifacts/${id}/seal?count=${count}`, { method: 'POST' }),
    recastOriginalArtifact: (id) => requestJson(`/api/original/artifacts/${id}/recast`, { method: 'POST' }),
    getOriginalArtifactWish: () => requestJson('/api/original/artifacts/wish'),
    reopenOriginalArtifact: () => requestJson('/api/original/artifacts/reopen', { method: 'POST' }),
    blessOriginalArtifact: () => requestJson('/api/original/artifacts/blessing', { method: 'POST' }),
    smeltOriginalArtifact: (itemId, count = 1) => requestJson(`/api/original/artifacts/smelt?itemId=${itemId}&count=${count}`, { method: 'POST' }),
    getOriginalAincrad: () => requestJson('/api/original/artifacts/aincrad'),
    challengeOriginalAincrad: () => requestJson('/api/original/artifacts/aincrad/challenge', { method: 'POST' }),
    claimOriginalAincradBox: (boxIndex) => requestJson(`/api/original/artifacts/aincrad/box/${boxIndex}`, { method: 'POST' }),

    // C8: Thám Hiểm / Phái Cử gốc (adventure_pb / TAB_AdventureMission + TAB_AdventureType)
    getOriginalRisks: () => requestJson('/api/original/risks'),
    refreshOriginalRisks: () => requestJson('/api/original/risks/refresh', { method: 'POST' }),
    dispatchOriginalRisks: (slotId, heroInstanceIds) => requestJson(`/api/original/risks/${slotId}/dispatch`, {
        method: 'POST',
        body: JSON.stringify({ heroInstanceIds })
    }),
    speedUpOriginalRisks: (slotId) => requestJson(`/api/original/risks/${slotId}/speed-up`, { method: 'POST' }),
    claimOriginalRisks: (slotId) => requestJson(`/api/original/risks/${slotId}/claim`, { method: 'POST' }),
    claimAllOriginalRisks: () => requestJson('/api/original/risks/claim-all', { method: 'POST' }),

    // C7: Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox + TAB_Drop)
    getOriginalLucky: () => requestJson('/api/original/lucky'),
    spinOriginalLucky: (type = 1, multi = false) => requestJson(`/api/original/lucky/spin?type=${type}&multi=${multi ? 'true' : 'false'}`, { method: 'POST' }),
    refreshOriginalLucky: (type = 1) => requestJson(`/api/original/lucky/refresh?type=${type}`, { method: 'POST' }),
    claimOriginalLuckyMilestone: (type, index) => requestJson(`/api/original/lucky/milestone/${index}/claim?type=${type}`, { method: 'POST' }),

    // E2: Thánh Đường / Thánh Văn gốc (hallow_pb / TAB_Hallows* / UIMyHeroSacristy)
    getOriginalHallows: () => requestJson('/api/original/hallows'),
    levelUpOriginalHallow: (race) => requestJson(`/api/original/hallows/${race}/level-up`, { method: 'POST' }),
    advanceOriginalHallow: (race) => requestJson(`/api/original/hallows/${race}/advance`, { method: 'POST' }),
    resetAdvanceOriginalHallow: (race) => requestJson(`/api/original/hallows/${race}/reset-advance`, { method: 'POST' }),
    strengthenOriginalHallow: (race) => requestJson(`/api/original/hallows/${race}/strengthen`, { method: 'POST' }),
    claimOriginalHallowMission: (missionId) => requestJson(`/api/original/hallows/missions/${missionId}/claim`, { method: 'POST' }),

    // C1: Đấu Trường gốc (arena_pb / TAB_QualifyingReward + TAB_Thumbsup + TAB_SimpleShop[1007])
    getOriginalArena: () => requestJson('/api/original/arena'),
    // Giải Vô Địch Chiến Đấu mỗi ngày (UIArenaHigh)
    getChampion: () => requestJson('/api/original/arena/champion', { noCache: true }),
    getChampionBracket: () => requestJson('/api/original/arena/champion/bracket', { noCache: true }),
    getChampionMatch: (id) => requestJson(`/api/original/arena/champion/matches/${id}`, { noCache: true }),
    getChampionReplay: (id) => requestJson(`/api/original/arena/champion/matches/${id}/replay`),
    getChampionRank: () => requestJson('/api/original/arena/champion/rank', { noCache: true }),
    getChampionRewards: () => requestJson('/api/original/arena/champion/rewards'),
    getChampionLogs: () => requestJson('/api/original/arena/champion/logs', { noCache: true }),
    getChampionGuesses: () => requestJson('/api/original/arena/champion/guesses', { noCache: true }),
    guessChampion: (matchId, atk, amount) => requestJson(`/api/original/arena/champion/guess?matchId=${matchId}&atk=${atk}&amount=${amount}`, { method: 'POST' }),
    praiseChampion: (key) => requestJson(`/api/original/arena/champion/praise/${encodeURIComponent(key)}`, { method: 'POST' }),
    getChampionBullets: (after = 0) => requestJson(`/api/original/arena/champion/bullets?after=${after}`, { noCache: true }),
    sendChampionBullet: (text) => requestJson('/api/original/arena/champion/bullets', { method: 'POST', body: JSON.stringify({ text }) }),
    refreshOriginalArena: () => requestJson('/api/original/arena/refresh', { method: 'POST' }),
    inspectOriginalArenaRival: (rivalKey) => requestJson(`/api/original/arena/rivals/${encodeURIComponent(rivalKey)}`),
    buyOriginalArenaTickets: (count = 1) => requestJson(`/api/original/arena/tickets/buy?count=${count}`, { method: 'POST' }),
    challengeOriginalArena: (rivalKey, skip = false) => requestJson(
        `/api/original/arena/challenge/${encodeURIComponent(rivalKey)}?skip=${skip ? 'true' : 'false'}`,
        { method: 'POST' }
    ),
    claimOriginalArenaSeasonChest: (index) => requestJson(`/api/original/arena/season-chests/${index}/claim`, { method: 'POST' }),
    claimOriginalArenaDailyReward: () => requestJson('/api/original/arena/daily-reward/claim', { method: 'POST' }),
    claimOriginalArenaSeasonReward: () => requestJson('/api/original/arena/season-reward/claim', { method: 'POST' }),
    praiseOriginalArena: (targetKey) => requestJson(`/api/original/arena/praise/${encodeURIComponent(targetKey)}`, { method: 'POST' }),
    updateOriginalArenaDefense: (formationPattern, slotHeroIds, reliefHeroId = null) => requestJson('/api/original/arena/defense', {
        method: 'PUT',
        body: JSON.stringify({ formationPattern, slotHeroIds, reliefHeroId })
    }),

    // A13: Phụ Linh / Đúc Hồn gốc (UIEquipSoul, TAB_ForgeOpen + TAB_ForgeLevel)
    getOriginalHeroSoul: (instanceId) => requestJson(`/api/original-heroes/soul/${instanceId}`),
    openOriginalHeroSoul: (instanceId, position, fodderHeroId = null, fodderItemId = null) => requestJson(
        `/api/original-heroes/soul/${instanceId}/open`,
        { method: 'POST', body: JSON.stringify({ position, fodderHeroId, fodderItemId }) }
    ),
    upgradeOriginalHeroSoul: (instanceId, position) => requestJson(
        `/api/original-heroes/soul/${instanceId}/upgrade`,
        { method: 'POST', body: JSON.stringify({ position }) }
    ),
    recastOriginalHeroSoul: (instanceId, position) => requestJson(
        `/api/original-heroes/soul/${instanceId}/recast`,
        { method: 'POST', body: JSON.stringify({ position }) }
    ),

    // C9: Bang Hội gốc (faction_pb / TAB_GuildBuild + TAB_GuildActive + TAB_GuildMembersLv + TAB_GuildRedEnvelope + TAB_GuildLevel + TAB_GuildBossLevel/Reward)
    getOriginalGuild: () => requestJson('/api/original/guild'),
    buildOriginalGuild: (tier) => requestJson(`/api/original/guild/build/${tier}`, { method: 'POST' }),
    claimOriginalGuildActiveMission: (missionId) => requestJson(`/api/original/guild/active/missions/${missionId}/claim`, { method: 'POST' }),
    claimOriginalGuildActiveLevel: () => requestJson('/api/original/guild/active/level-reward/claim', { method: 'POST' }),
    sendOriginalGuildRed: (typeId) => requestJson(`/api/original/guild/red/send/${typeId}`, { method: 'POST' }),
    claimOriginalGuildRed: (envelopeId) => requestJson(`/api/original/guild/red/claim/${encodeURIComponent(envelopeId)}`, { method: 'POST' }),
    boostOriginalGuildCopyBuff: () => requestJson('/api/original/guild/copies/buff', { method: 'POST' }),
    challengeOriginalGuildCopy: () => requestJson('/api/original/guild/copies/challenge', { method: 'POST' }),
    sweepOriginalGuildCopy: () => requestJson('/api/original/guild/copies/sweep', { method: 'POST' }),
    buyOriginalGuildCopyAttempt: () => requestJson('/api/original/guild/copies/buy', { method: 'POST' }),
    challengeOriginalGuildBoss: () => requestJson('/api/original/guild/boss/challenge', { method: 'POST' }),
    claimOriginalGuildBossReward: (index) => requestJson(`/api/original/guild/boss/rewards/${index}/claim`, { method: 'POST' }),

    // Hệ thống Hướng Dẫn Người Chơi (1 lần mỗi chức năng, bật/tắt theo server & người chơi)
    getGuideState: () => requestJson('/api/guide'),
    setGuideEnabled: (enabled) => requestJson('/api/guide/enabled', {
        method: 'PUT',
        body: JSON.stringify({ enabled: Boolean(enabled) }),
    }),
    completeGuide: (featureKey) => requestJson(`/api/guide/complete/${encodeURIComponent(featureKey)}`, {
        method: 'POST',
    }),
    resetGuide: () => requestJson('/api/guide/reset', { method: 'POST' }),

    // C13 & C11: Huy Hiệu Thợ Săn (UIActivityHunter), Quà 8 Ngày (UIActivityEight) & Chiến Lệnh (UIActivityFund)
    getOriginalActivity: () => requestJson('/api/original/activity'),
    claimOriginalHunterMission: (missionId) => requestJson(`/api/original/activity/hunter/missions/${missionId}/claim`, { method: 'POST' }),
    levelUpOriginalHunter: () => requestJson('/api/original/activity/hunter/level-up', { method: 'POST' }),
    claimOriginalEightDay: (day) => requestJson(`/api/original/activity/eight-days/${day}/claim`, { method: 'POST' }),
    unlockOriginalWarPassElite: () => requestJson('/api/original/activity/war-pass/unlock-elite', { method: 'POST' }),
    buyOriginalWarPassLevel: () => requestJson('/api/original/activity/war-pass/buy-level', { method: 'POST' }),
    claimOriginalWarPassTier: (level, track = 'free') => requestJson(`/api/original/activity/war-pass/claim/${level}?track=${encodeURIComponent(track)}`, { method: 'POST' }),
    claimAllOriginalWarPass: () => requestJson('/api/original/activity/war-pass/claim-all', { method: 'POST' }),
    unlockOriginalFundElite: (code) => requestJson(`/api/original/activity/funds/${encodeURIComponent(code)}/unlock-elite`, { method: 'POST' }),
    claimOriginalFundMilestone: (code, index, track = 'free') => requestJson(`/api/original/activity/funds/${encodeURIComponent(code)}/claim/${index}?track=${encodeURIComponent(track)}`, { method: 'POST' }),
    claimAllOriginalFund: (code) => requestJson(`/api/original/activity/funds/${encodeURIComponent(code)}/claim-all`, { method: 'POST' }),

    // E1: Giải Phóng chuẩn APK 13★ → 23★ (TAB_ElevateStar + UIMyHeroNextRasie/UIMyHeroNextUp)
    getOriginalHeroNextStar: (instanceId) => requestJson(`/api/original-heroes/liberation/${instanceId}/next`),
    advanceOriginalNextStarStep: (instanceId, fodderIds = [], fodderItemIds = []) => requestJson(
        `/api/original-heroes/liberation/${instanceId}/next/step`,
        { method: 'POST', body: JSON.stringify({ fodderIds, fodderItemIds }) }
    ),
    breakthroughOriginalNextStar: (instanceId) => requestJson(
        `/api/original-heroes/liberation/${instanceId}/next/breakthrough`,
        { method: 'POST' }
    ),
    selectOriginalNextStarShape: (instanceId, shapeId) => requestJson(
        `/api/original-heroes/liberation/${instanceId}/next/shape?shapeId=${shapeId}`,
        { method: 'POST' }
    ),

    // C10: Tinh luyện Ấn Ký (TAB_RuneRefine), Tẩy luyện Bảo Khí (TAB_TreasureRandomAtt) & Catalog C10 gốc
    getOriginalC10Catalog: () => requestJson('/api/original-heroes/loadout/c10-catalog'),
    getOriginalRuneRefinePreview: (sigilId) => requestJson(
        `/api/original-heroes/loadout/runes/${sigilId}/refine-preview`
    ),
    refineOriginalRune: (sigilId) => requestJson(
        `/api/original-heroes/loadout/runes/${sigilId}/refine`,
        { method: 'POST' }
    ),
    getOriginalRelic: (relicId, inheritorId = null) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}${inheritorId ? `?inheritorId=${inheritorId}` : ''}`),
    getOriginalRelicExchangeTargets: (relicId) => requestJson(`/api/original-heroes/loadout/relics/${relicId}/exchange-targets`),
    washOriginalRelic: (relicId, lockedLines = []) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}/wash${lockedLines.length ? `?lock=${lockedLines.join(',')}` : ''}`,
        { method: 'POST' }
    ),
    replaceOriginalRelic: (relicId) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}/replace`,
        { method: 'POST' }
    ),
    synthesizeOriginalRelic: (relicId, fodders, keep) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}/synthesize?fodders=${fodders.join(',')}&keep=${encodeURIComponent(keep.join(','))}`,
        { method: 'POST' }
    ),
    exchangeOriginalRelic: (relicId, targetConfigId) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}/exchange?targetConfigId=${targetConfigId}`,
        { method: 'POST' }
    ),
    sellOriginalRelic: (relicId) => requestJson(
        `/api/original-heroes/loadout/relics/${relicId}/sell`,
        { method: 'POST' }
    ),

    // G12 / F18: Ghép trang bị 3→1 (TAB_EquipComp), Xem trước Ghép nhanh, Nung chảy & Lịch sử (UIEquipRecord)
    getOriginalEquipRecipes: () => requestJson('/api/original-heroes/loadout/equipment/recipes'),
    synthesizeOriginalEquipment: (targetConfigId, times = 1) => requestJson(
        `/api/original-heroes/loadout/equipment/synthesize?targetConfigId=${targetConfigId}&times=${times}`,
        { method: 'POST' }
    ),
    previewSynthesizeAllOriginalEquipments: (itemType = 0) => requestJson(
        `/api/original-heroes/loadout/equipment/synthesize-all/preview?itemType=${itemType}`
    ),
    synthesizeAllOriginalEquipments: (itemType = 0) => requestJson(
        `/api/original-heroes/loadout/equipment/synthesize-all?itemType=${itemType}`,
        { method: 'POST' }
    ),
    smeltOriginalEquipments: (maxQuality = 2) => requestJson(
        `/api/original-heroes/loadout/equipment/smelt?maxQuality=${maxQuality}`,
        { method: 'POST' }
    ),
    getOriginalEquipComposeLog: () => requestJson('/api/original-heroes/loadout/equipment/compose-log'),

    // G11: Hảo Cảm Anh Hùng gốc (favour_pb / UIMyHeroFavor / UIMyHeroFavorGift)
    getOriginalFavor: () => requestJson('/api/original/favor'),
    giveOriginalFavorGift: (originalHeroId, itemId, count = 1, buyIfMissing = false) => requestJson(
        `/api/original/favor/${originalHeroId}/gift`,
        { method: 'POST', body: JSON.stringify({ itemId, count, buyIfMissing }) }
    ),
    claimOriginalFavorMilestone: (originalHeroId, level) => requestJson(
        `/api/original/favor/${originalHeroId}/claim-milestone/${level}`,
        { method: 'POST' }
    ),
    buyOriginalFavorGift: (itemId, count = 1) => requestJson(
        `/api/original/favor/buy-gift?itemId=${itemId}&count=${count}`,
        { method: 'POST' }
    ),
    // F30: Chiến Xa / Thần Giáp Cơ (SUPPORTVEHICLE_INFO / STRENG / REFORM, TAB_SupportUpgrade + TAB_SupportReform, Luật 100)
    getOriginalSupportVehicle: () => requestJson('/api/original/support-vehicle'),
    strengthenOriginalSupportVehicle: (times = 1) => requestJson(
        `/api/original/support-vehicle/strengthen?times=${Math.max(1, Math.min(10, Math.trunc(Number(times) || 1)))}`,
        { method: 'POST' }
    ),
    getReliefUnlock: () => requestJson('/api/original/support-vehicle/relief-unlock'),
    claimReliefTask: (id) => requestJson(`/api/original/support-vehicle/relief-unlock/${id}/claim`, { method: 'POST' }),
    reformOriginalSupportVehicle: () => requestJson('/api/original/support-vehicle/reform', { method: 'POST' }),

    // E7/E6/E5/E3: 6 hệ thống mở rộng trên màn tướng UIMyHero (Vũ Khí Độc Quyền, Bổ Hoàn, Tùy Tùng, Stand, Máy Dẫn Lực, Totem)
    getOriginalHeroExpansions: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}`),
    activateHeroExclusive: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/exclusive/activate`, { method: 'POST' }),
    levelUpHeroExclusive: (heroInstanceId, times = 1) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/exclusive/level-up?times=${times}`, { method: 'POST' }),
    gradeUpHeroExclusive: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/exclusive/grade-up`, { method: 'POST' }),
    resetHeroExclusive: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/exclusive/reset`, { method: 'POST' }),
    selectHeroAidTree: (heroInstanceId, tree) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/aid/tree?tree=${tree}`, { method: 'POST' }),
    activateHeroAidNode: (heroInstanceId, heroIds = []) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/aid/activate${heroIds.length ? `?heroIds=${heroIds.join(',')}` : ''}`, { method: 'POST' }),
    selectHeroAidSkill: (heroInstanceId, starId, index) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/aid/skill?starId=${starId}&index=${index}`, { method: 'POST' }),
    upgradeHeroFollower: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/follower/upgrade`, { method: 'POST' }),
    rollHeroFollower: (heroInstanceId, lockedSlots = []) => requestJson(
        `/api/original-heroes/expansions/${heroInstanceId}/follower/roll`,
        { method: 'POST', body: JSON.stringify({ lockedSlots }) }
    ),
    saveHeroFollower: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/follower/save`, { method: 'POST' }),
    recycleHeroFollower: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/follower/recycle`, { method: 'POST' }),
    activateHeroStand: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/stand/activate`, { method: 'POST' }),
    trainHeroStand: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/stand/train`, { method: 'POST' }),
    gradeUpHeroStand: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/stand/grade-up`, { method: 'POST' }),
    equipHeroOrbment: (heroInstanceId, orbmentId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/orbment/equip?orbmentId=${orbmentId}`, { method: 'POST' }),
    starUpHeroOrbment: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/orbment/star-up`, { method: 'POST' }),
    socketHeroOrbmentGem: (heroInstanceId, hole, gemId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/orbment/socket?hole=${hole}&gemId=${gemId}`, { method: 'POST' }),
    composeHeroOrbmentGem: (heroInstanceId, gemId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/orbment/compose-gem?gemId=${gemId}`, { method: 'POST' }),
    equipHeroTotem: (heroInstanceId, totemId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/totem/equip?totemId=${totemId}`, { method: 'POST' }),
    levelUpHeroTotem: (heroInstanceId, times = 1) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/totem/level-up?times=${times}`, { method: 'POST' }),
    gradeUpHeroTotem: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/totem/grade-up`, { method: 'POST' }),
    resetHeroTotem: (heroInstanceId) => requestJson(`/api/original-heroes/expansions/${heroInstanceId}/totem/reset`, { method: 'POST' }),

    // G7 / F37: Video phát lại trận đấu (UIVideo / UIVideoRecords / UIVideoCollect / TAB_ReVideo)
    getOriginalVideos: (tab = 'ALL', nearLevel = false) => requestJson(`/api/original/videos?tab=${encodeURIComponent(tab)}${nearLevel ? '&nearLevel=true' : ''}`),
    getOriginalPersonalVideos: () => requestJson('/api/original/videos/personal'),
    getOriginalCollectedVideos: () => requestJson('/api/original/videos/collected'),
    watchOriginalVideoReplay: (videoId) => requestJson(`/api/original/videos/${videoId}/replay`),
    likeOriginalVideo: (videoId) => requestJson(`/api/original/videos/${videoId}/like`, { method: 'POST' }),
    toggleCollectOriginalVideo: (videoId) => requestJson(`/api/original/videos/${videoId}/collect`, { method: 'POST' }),
    shareOriginalVideo: (videoId, channel = 'WORLD') => requestJson(`/api/original/videos/${videoId}/share`, {
        method: 'POST',
        body: JSON.stringify({ channel }),
    }),

    // G8: Mạnh Hơn (UIStronger / UIStrongerRefer) & Cấp Thế Giới (UIWorldLv)
    getOriginalStronger: () => requestJson('/api/original/stronger'),
    getOriginalWorldLevel: () => requestJson('/api/original/world-level'),
};
