// Classic — màn chính tái hiện bản gốc HVBV: Thành Chính (UICity) + thanh chức năng (UIMainHome)
// + thông tin người chơi (UIMainHomeTitle). Dữ liệu từ backend Spring; tên/cấp mở nút từ TAB_OpenShow gốc.
// Chưa tái hiện màn nào thì báo; KHÔNG dùng giao diện cũ.

import { closeAllHvbvScreens, hasHvbvUi, hasOpenHvbvScreen, mountHvbvScreen, preloadHvbvLayouts, uiTex } from './engine/csb-ui.js';
import { AudioEngine, openAudioSettings, playBgm, playButtonClick } from './engine/audio.js';
import './engine/icon-pack.js';
import { GameApi } from './core/api.js';
import { addDot } from './core/mode-ui.js';
import { initGuide, isGuideActive, triggerFeatureGuide } from './core/guide.js';
import { registerAllFeatureGuides } from './core/guide-catalog.js';
import { initJourney, isJourneyGuiding } from './core/journey.js';
import { crossServerSoon, fmtCompact, refreshHeader, refreshState, showToast, state } from './core/state.js';
import { openHvbvSkillShop, renderHvbvBag } from './screens/bag.js';
import { initGetAway, setGetAwayNavigator } from './screens/get-away.js';
import { openHvbvRuneCompose, openHvbvSigilCraft } from './screens/sigil.js';
import { openComicConfirmModal, openItemDetailModal } from './core/confirm.js';
import { openForge } from './screens/forge.js';
import { closeHook, openHook } from './screens/hook.js';
import { closeHeroBag, openHeroBag } from './screens/heroes.js';
import { openSummon } from './screens/summon.js';
import { openGoldBuy, openMail, openShop, openShopCentre, openTasks, openWelfare } from './screens/misc.js';
import { openSpecialShop } from './screens/special-shop.js';
import { openEightDays, openHunterLicense, openWarPass } from './screens/activity.js';
import { openArena } from './screens/arena.js';
import { openArenaMain, startChampionReminder } from './screens/arena-champion.js';
import { openFriends } from './screens/friends.js';
import { openRank } from './screens/rank.js';
import { closeTower } from './screens/tower.js';
import { closeRaceTower } from './screens/race-tower.js';
import { closePurgatory, closeTowerChoice, openPurgatory, openTowerChoice } from './screens/purgatory.js';
import { closeMagic, openAincradPopup, openMagic } from './screens/magic.js';
import { closeAdventure, openAdventure } from './screens/adventure.js';
import { adventureHasWork } from './screens/adventure-hub.js';
import { openChaos } from './screens/chaos.js';
import { openTemple } from './screens/temple.js';
import { openChess } from './screens/chess.js';
import { openMaze } from './screens/maze.js';
import { openTrial } from './screens/trial.js';
import { openXeno } from './screens/xeno.js';
import { openIsland } from './screens/island.js';
import { openDuelKing } from './screens/duelking.js';
import { openAntMan } from './screens/antman.js';
import { openEventGifts, openEvents } from './screens/events.js';
import { openExped } from './screens/exped.js';
import { openHunter } from './screens/hunter.js';
import { maybePrologue } from './screens/story.js';
import { initLevelUp } from './screens/growth.js';
import { openNational } from './screens/national.js';
import { openOcean } from './screens/ocean.js';
import { openReborn } from './screens/reborn.js';
import { openRelicShop, openTreasureFete, openWar } from './screens/grail.js';
import { closeTreasure, openTreasure } from './screens/treasure.js';
import { closeFactionSummon, openFactionSummon } from './screens/faction-summon.js';
import { closeGuild, openGuild } from './screens/guild.js';
import { openResonance } from './screens/resonance.js';
import { openBackOff, openResearchChoice } from './screens/research.js';
import { openHeroUpload } from './screens/hero-upload.js';
import { closeForceMain, openForceMain } from './screens/force.js';
import { closeSupport, openSupport } from './screens/support.js';
import { closeRisks, openRisks } from './screens/risks.js';
import { closeChat, openChat } from './screens/chat.js';
import { closeVideo, openVideo } from './screens/video.js';
import { closeStronger, openStronger, openStrongerRefer, openWorldLv, setStrongerNavigator } from './screens/stronger.js';
import { setBattleNavigator } from './screens/battle.js';
import { mountFpsMeter } from './engine/perf.js';
import { initReadableText } from './engine/readable-text.js';
import { openLoginModal, openSpaceProfile } from './screens/account.js';
import { preloadBattleLoading } from './screens/battle-loading.js';
import { warmTeam } from './screens/battle-preload.js';
import { runLoginGate } from './screens/login.js';

mountFpsMeter();
initReadableText();

const msgEl = document.getElementById('clMsg');
const bagModal = document.getElementById('inventoryModal');
const cityActHost = document.getElementById('clCityAct');
let functions = [];
let cityUi = null;
let cityActUi = null;
let hudUi = null;
let titleUi = null;
let lastCityDragAt = 0;
let activeView = 'city';
let openingView = null;
const pendingPopups = new Set();
let revealCityButton = () => {}; // kéo bản đồ Thành Chính tới một công trình

function isElVisible(id) {
    const el = typeof id === 'string' ? document.getElementById(id) : id;
    return Boolean(el && el.style.display !== 'none');
}

function isViewCurrentlyOpen(viewKey) {
    switch (viewKey) {
        case 'city':
            return !isElVisible('clHeroes') && !isElVisible('clHook') && !isElVisible(bagModal) && !hasOpenHvbvScreen();
        case 'heroes':
            return isElVisible('clHeroes');
        case 'battle':
            return isElVisible('clHook');
        case 'bag':
            return isElVisible(bagModal);
        case 'tower':
            return hasOpenHvbvScreen(['UITowerChoice', 'UITower', 'UITowerRace', 'UITowerPurgatory']);
        case 'adventure':
            return hasOpenHvbvScreen(['UIAdventure', 'UIAdventureDaily']);
        case 'treasure':
            return hasOpenHvbvScreen('UILucky');
        case 'faction_summon':
            return hasOpenHvbvScreen('UIHighCall');
        case 'magic':
            return hasOpenHvbvScreen('UIMagic');
        case 'support':
            return hasOpenHvbvScreen(['UISupport', 'UISupportMain']);
        case 'risks':
            return hasOpenHvbvScreen('UIRisks');
        case 'guild':
            return hasOpenHvbvScreen(['UIGuildCreate', 'UIGuildHall', 'UIGuildMain']);
        default:
            return false;
    }
}

/**
 * Chặn nạp lại khi bấm vào chính menu đang mở (hoặc bấm liên tiếp lúc màn đang mở).
 * Với các màn nền (city / heroes / battle / bag), nếu có popup đè trên thì chỉ đóng popup đó mà không tải lại màn nền.
 */
function skipIfSameView(viewKey, isBaseView = false) {
    if (openingView === viewKey) return true;
    if (activeView === viewKey && isViewCurrentlyOpen(viewKey)) {
        if (isBaseView && hasOpenHvbvScreen()) {
            closeAllHvbvScreens();
        }
        return true;
    }
    return false;
}

/** Chống mở chồng hoặc load lại cùng 1 popup khi bấm lặp lại vào nút của nó. */
async function guardPopup(key, screenNames, openFn) {
    if (pendingPopups.has(key)) return;
    if (screenNames && hasOpenHvbvScreen(screenNames)) return;
    pendingPopups.add(key);
    try {
        await openFn();
    } finally {
        pendingPopups.delete(key);
    }
}

function scheduleIdlePrefetch() {
    const run = () => {
        preloadHvbvLayouts(['UIHook', 'UIMyHeroBag', 'UIBag', 'UICall', 'UILine', 'UIArena', 'UISpace', 'UIFight']);
        preloadBattleLoading();
        setTimeout(warmTeam, 1500); // sau khi sảnh đã vẽ xong
        GameApi.getOriginalHeroCollection().catch(() => {});
        GameApi.getChapter().catch(() => {});
    };
    if (typeof window !== 'undefined' && typeof window.requestIdleCallback === 'function') {
        window.requestIdleCallback(run, { timeout: 2200 });
    } else {
        setTimeout(run, 1200);
    }
}

function setCityMode(onCity) {
    if (cityActHost) {
        cityActHost.style.display = onCity ? '' : 'none';
    }
    if (onCity && titleUi?.root) {
        titleUi.root.scrollLeft = 0;
        titleUi.root.scrollTop = 0;
    }
}

function setMsg(text) {
    msgEl.textContent = text || '';
    msgEl.hidden = !text;
}

const playerLevel = () => Number(state.data?.profile?.playerLevel || 1);

// ------------------------------------------------------------------ Túi Đồ (UIBag)
const bagHooks = {
    onSwitchTab(tab) {
        if (state.inventoryTab === tab) return;
        state.inventoryTab = tab;
        renderHvbvBag(bagHooks);
    },
    async openQuickMerge() {
        const ok = await openComicConfirmModal({
            title: 'Ghép Nhanh Thiên Phú',
            desc: 'Tự động ghép toàn bộ bộ 3 Thiên Phú cùng loại cùng cấp chưa trang bị trong túi lên bậc cao hơn?',
            confirmLabel: 'Ghép Nhanh',
        });
        if (!ok) return;
        try {
            const res = await GameApi.mergeAllTalents();
            await refreshState({ force: true });
            renderHvbvBag(bagHooks);
            showToast(res?.message || 'Ghép nhanh Thiên Phú thành công!');
        } catch (e) {
            showToast(e.message || 'Chưa có bộ 3 Thiên Phú cùng loại để ghép.', true);
        }
    },
    openSkillShop() {
        openHvbvSkillShop(() => renderHvbvBag(bagHooks));
    },
    openCraftSigil() {
        openHvbvSigilCraft(() => renderHvbvBag(bagHooks));
    },
    openDuelDisk() {
        openHeroes('dueldisk');
    },
    rerender() {
        renderHvbvBag(bagHooks);
    },
};

async function openBag() {
    if (skipIfSameView('bag', true)) return;
    openingView = 'bag';
    try {
        setCityMode(false);
        bagModal.style.display = 'block';
        closeHook();
        closeHeroBag();
        closeTower();
        closeRaceTower();
        closePurgatory();
        closeTowerChoice();
        closeMagic();
        closeAdventure();
        closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
        activeView = 'bag';
        setActive('Button_btn_func8');
        if (state.data) {
            await renderHvbvBag(bagHooks);
            refreshState().then(() => {
                if (activeView === 'bag' && isElVisible(bagModal)) renderHvbvBag(bagHooks);
            }).catch(() => {});
        } else {
            await refreshState();
            await renderHvbvBag(bagHooks);
        }
        triggerFeatureGuide('bag', { root: bagModal, delayMs: 280 });
    } finally {
        if (openingView === 'bag') openingView = null;
    }
}

// ------------------------------------------------------------------ Ra Trận (UIHook): treo máy + khiêu chiến ải
async function openBattle() {
    if (skipIfSameView('battle', true)) return;
    openingView = 'battle';
    setCityMode(false);
    bagModal.style.display = 'none';
    closeHeroBag();
    closeTower();
    closeRaceTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    try {
        activeView = 'battle';
        setActive('Button_btn_func9');
        void refreshHeader();
        await openHook();
        triggerFeatureGuide('battle_hook', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được màn Ra Trận: ' + e.message, true);
    } finally {
        if (openingView === 'battle') openingView = null;
    }
}

// ------------------------------------------------------------------ Anh Hùng (UIMyHeroBag → UIMyHero)
async function openHeroes(initialPage = null) {
    if (!initialPage && skipIfSameView('heroes', true)) return;
    openingView = 'heroes';
    setCityMode(false);
    bagModal.style.display = 'none';
    closeHook();
    closeTower();
    closeRaceTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    try {
        activeView = 'heroes';
        setActive('Button_btn_func7');
        void refreshHeader();
        await openHeroBag(initialPage);
        triggerFeatureGuide('heroes', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Anh Hùng: ' + e.message, true);
    } finally {
        if (openingView === 'heroes') openingView = null;
    }
}

async function openTowerScreen() {
    if (skipIfSameView('tower')) return;
    openingView = 'tower';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'tower';
        void refreshHeader();
        await openTowerChoice();
        triggerFeatureGuide('tower', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Chọn Tháp: ' + e.message, true);
    } finally {
        if (openingView === 'tower') openingView = null;
    }
}

async function openAdventureScreen(key = null) {
    if (skipIfSameView('adventure')) return;
    openingView = 'adventure';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'adventure';
        void refreshHeader();
        await openAdventure(key);
        triggerFeatureGuide('adventure', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Mạo Hiểm: ' + e.message, true);
    } finally {
        if (openingView === 'adventure') openingView = null;
    }
}
async function openTreasureScreen() {
    if (skipIfSameView('treasure')) return;
    openingView = 'treasure';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'treasure';
        void refreshHeader();
        await openTreasure();
        triggerFeatureGuide('treasure', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Tầm Bảo: ' + e.message, true);
    } finally {
        if (openingView === 'treasure') openingView = null;
    }
}

async function openFactionSummonScreen(tab = 'call') {
    if (skipIfSameView('faction_summon')) return;
    openingView = 'faction_summon';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'faction_summon';
        void refreshHeader();
        await openFactionSummon(tab);
        triggerFeatureGuide('faction_summon', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Triệu Hồi Hệ: ' + e.message, true);
    } finally {
        if (openingView === 'faction_summon') openingView = null;
    }
}
async function openMagicScreen() {
    if (skipIfSameView('magic')) return;
    openingView = 'magic';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'magic';
        void refreshHeader();
        await openMagic();
        triggerFeatureGuide('magic', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Thần Khí: ' + e.message, true);
    } finally {
        if (openingView === 'magic') openingView = null;
    }
}
async function openSupportScreen() {
    if (skipIfSameView('support')) return;
    openingView = 'support';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'support';
        void refreshHeader();
        await openSupport();
        triggerFeatureGuide('support', { delayMs: 320 });
    } catch (e) {
        showToast('Không mở được Tiếp Ứng: ' + e.message, true);
    } finally {
        if (openingView === 'support') openingView = null;
    }
}
async function openRisksScreen() {
    if (skipIfSameView('risks')) return;
    openingView = 'risks';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'risks';
        void refreshHeader();
        await openRisks();
    } catch (e) {
        showToast('Không mở được Thám Hiểm: ' + e.message, true);
    } finally {
        if (openingView === 'risks') openingView = null;
    }
}
async function openForceScreen() {
    if (skipIfSameView('force')) return;
    openingView = 'force';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'force';
        void refreshHeader();
        await openForceMain();
    } catch (e) {
        showToast('Không mở được Máy Dẫn Lực: ' + e.message, true);
    } finally {
        if (openingView === 'force') openingView = null;
    }
}
function closeOverlays() {
    if (activeView === 'city' && isViewCurrentlyOpen('city')) {
        return;
    }
    bagModal.style.display = 'none';
    closeHook();
    closeHeroBag();
    closeTower();
    closeRaceTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure();
    closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    closeAllHvbvScreens();
    activeView = 'city';
    setCityMode(true);
    setActive('Button_btn_func6');
    playBgm('pick');
}

async function openGuildScreen() {
    if (skipIfSameView('guild')) return;
    openingView = 'guild';
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeRaceTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild(); closeSupport(); closeRisks(); closeChat(); closeForceMain();
    setCityMode(false);
    try {
        activeView = 'guild';
        void refreshHeader();
        await openGuild();
        triggerFeatureGuide('guild', { delayMs: 350 });
    } catch (e) {
        showToast('Không mở được Bang Hội: ' + e.message, true);
    } finally {
        if (openingView === 'guild') openingView = null;
    }
}

const openSummonScreen = () => guardPopup('summon', 'UICall', async () => { await openSummon(); triggerFeatureGuide('summon', { delayMs: 280 }); });
const openArenaScreen = (page = 1) => guardPopup('arena', ['UIArena', 'UIArenaMain', 'UIArenaHigh'], () => openArenaMain({
    page,
    openQualifying: async () => { await openArena(); triggerFeatureGuide('arena', { delayMs: 280 }); },
}));
const openForgeScreen = () => guardPopup('forge', 'UIEquip', async () => { await openForge(); triggerFeatureGuide('forge', { delayMs: 280 }); });
const openResonanceScreen = () => guardPopup('resonance', 'UIResonance', async () => { await openResonance(); triggerFeatureGuide('resonance', { delayMs: 280 }); });
const openShopGuarded = () => guardPopup('shop', 'UIShop', openShop);
const openShopCentreGuarded = () => guardPopup('shop_centre', 'UIShopCentre', openShopCentre);
const openTasksGuarded = () => guardPopup('tasks', 'UIDaily', openTasks);
const openFriendsGuarded = () => guardPopup('friends', 'UIFriend', openFriends);
const openRankGuarded = () => guardPopup('rank', 'UIRank', openRank);
const openMailGuarded = () => guardPopup('mail', 'UIMail', openMail);
const openChatGuarded = (ch = 'WORLD') => guardPopup('chat', 'UIChat', () => openChat(ch));

// ------------------------------------------------------------------ chức năng theo TAB_OpenShow
const ACTIONS = {
    Button_btn_func6: () => closeOverlays(),                       // Thành Chính
    Button_btn_func7: () => openHeroes(),                          // Anh Hùng
    Button_btn_func8: () => openBag(),                             // Túi
    Button_btn_func9: () => openBattle(),                          // Ra Trận
    Button_call: () => openSummonScreen(),                         // Triệu Hồi
    Button_shop: () => openShopGuarded(),                          // Tiệm
    Button_mall: () => openShopCentreGuarded(),                    // Cửa Hàng (UIShopCentre)
    Button_arena: () => openArenaScreen(),                         // Đấu trường
    Button_task: () => openTasksGuarded(),                         // Nhiệm vụ
    Button_equip: () => openForgeScreen(),                         // Đúc Trang Bị + Ấn Ký (UIEquip gốc)
    Button_resonance: () => openResonanceScreen(),                 // Tháp Cộng Hưởng (UIResonance gốc)
    Button_research: () => guardPopup('research', 'UIResearchChoice', openResearchChoice),
    Button_back: () => guardPopup('backoff', 'UIBackOff', openBackOff),
    Button_treasure: () => guardPopup('hero_upload', 'UIHeroUpload', openHeroUpload),
    Button_force: () => openForceScreen(),                         // Máy Dẫn Lực (UIForceMain gốc — TAB_OpenShow[30])
    Button_trial: () => openSupportScreen(),                       // Tiếp Ứng (UISupport gốc)
    Button_violent: () => crossServerSoon('Võ Đạo'),               // Võ Đạo (UISeverFightMain gốc, liên server)
    Button_vestiges: () => guardPopup('island', 'UIIsland', openIsland), // Đảo Di Tích (UIIsland gốc)
};

function setActive(btnName) {
    if (!hudUi) return;
    ['Button_btn_func6', 'Button_btn_func7', 'Button_btn_func8', 'Button_btn_func9', 'Button_btn_func10', 'Button_btn_func11', 'Button_btn_func12']
        .forEach(n => { const b = hudUi.el(n); if (b) b.style.filter = n === btnName ? 'brightness(1.25)' : ''; });
}

function labelAndWire(ui, isCity = false) {
    if (!ui) return;
    functions.filter(f => f.btn).forEach(f => {
        const btn = ui.el(f.btn);
        if (!btn) return;
        const suffix = f.btn.replace(/^Button_/, '');
        const nameEl = btn.querySelector('[data-n="Text_func_name"]') || btn.querySelector(`[data-n="Text_${suffix}"]`);
        if (nameEl) ui.text(nameEl, f.name);
        // Khóa theo cấp phải vẽ lại khi lên cấp, nếu không người mới phải tải lại trang mới vào được chức năng vừa mở
        let drawnLock = null;
        const drawLock = () => {
            const locked = playerLevel() < (f.openLv || 1);
            if (locked === drawnLock) return;
            drawnLock = locked;
            btn.querySelectorAll('[data-n="Text_openlv"]').forEach(t => {
                if (locked) {
                    ui.text(t, `Lv.${f.openLv} mở`);
                    t.classList.add('cl-lock-tag');
                    ui.show(t);
                } else {
                    ui.hide(t);
                }
            });
            // Khớp UICity.lua:791-876 — Image_lock (ui_city_9.png nền xám khóa) phải ẨN khi đã mở để hiện biển trắng viền vàng ui_city_8.png
            btn.querySelectorAll('[data-n="Image_lock"]').forEach(img => {
                ui.show(img, locked);
            });
            if (isCity && nameEl) {
                nameEl.style.color = locked ? '#9c9c9c' : '#503132';
                nameEl.style.fontWeight = '700';
            }
        };
        drawLock();
        document.addEventListener('classic:state', drawLock);
        if (!isCity && f.ui === 'UIAdventure' && !btn.querySelector('.cl-adv-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-adv-dot';
            dot.style.cssText = 'display:none;position:absolute;right:8px;top:6px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            btn.appendChild(dot);
            const syncAdvDot = () => {
                adventureHasWork().then((on) => { dot.style.display = on ? 'block' : 'none'; }).catch(() => {});
            };
            syncAdvDot();
            window.addEventListener('hvbv:refresh-adventure-dot', syncAdvDot);
        }
        if (isCity && f.btn === 'Button_arena' && !btn.querySelector('.cl-arena-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-arena-dot';
            dot.style.cssText = 'display:none;position:absolute;right:12px;top:8px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            btn.appendChild(dot);
            const syncArenaDot = () => {
                if (playerLevel() < (f.openLv || 1)) { dot.style.display = 'none'; return; }
                GameApi.getOriginalArena().then(ov => {
                    const readyChest = (ov?.seasonChests || []).some(c => c.unlocked && !c.claimed);
                    const hasAction = Number(ov?.freeAttemptsLeft || 0) > 0 || readyChest || !ov?.dailyRewardClaimed;
                    dot.style.display = hasAction ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncArenaDot, 700);
            window.addEventListener('hvbv:refresh-arena-dot', syncArenaDot);
        }
        if (isCity && (f.btn === 'Button_treasure' || f.ui === 'UIHeroUpload') && !btn.querySelector('.cl-hero-upload-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-hero-upload-dot';
            dot.style.cssText = 'display:none;position:absolute;right:12px;top:8px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            btn.appendChild(dot);
            const syncHeroUploadDot = () => {
                if (playerLevel() < (f.openLv || 1)) { dot.style.display = 'none'; return; }
                GameApi.getHeroUploadOverview().then(ov => {
                    dot.style.display = ov?.hasRedDot ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncHeroUploadDot, 900);
            window.addEventListener('hvbv:refresh-hero-upload-dot', syncHeroUploadDot);
        }
        if (isCity && (f.btn === 'Button_resonance' || f.ui === 'UIResonance') && !btn.querySelector('.cl-resonance-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-resonance-dot';
            dot.style.cssText = 'display:none;position:absolute;right:12px;top:8px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            btn.appendChild(dot);
            const syncResonanceDot = () => {
                if (playerLevel() < (f.openLv || 1)) { dot.style.display = 'none'; return; }
                GameApi.getResonance().then(ov => {
                    dot.style.display = ov?.hasRedDot ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncResonanceDot, 950);
            window.addEventListener('hvbv:refresh-resonance-dot', syncResonanceDot);
        }
        if (isCity && (f.ui === 'UIGuildHall' || f.ui === 'UIGuildHome') && !btn.querySelector('.cl-guild-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-guild-dot';
            dot.style.cssText = 'display:none;position:absolute;right:12px;top:8px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            btn.appendChild(dot);
            const syncGuildDot = () => {
                if (playerLevel() < (f.openLv || 1)) { dot.style.display = 'none'; return; }
                GameApi.getOriginalGuild().then(ov => {
                    dot.style.display = ov?.hasRedDot ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncGuildDot, 950);
            window.addEventListener('hvbv:refresh-guild-dot', syncGuildDot);
        }
        ui.click(btn, () => {
            if (isCity && performance.now() - lastCityDragAt < 180) return;
            if (playerLevel() < (f.openLv || 1)) { showToast(`${f.name}: mở ở cấp ${f.openLv}.`, true); return; }
            const act = ACTIONS[f.btn] || (f.ui === 'UITower' ? openTowerScreen : f.ui === 'UIMagic' ? openMagicScreen : f.ui === 'UIAdventure' ? openAdventureScreen : f.ui === 'UIRisks' ? openRisksScreen : f.ui === 'UIChat' ? () => openChatGuarded() : f.ui === 'UIVideo' ? () => guardPopup('video', ['UIVideo', 'UIVideoRecords', 'UIVideoCollect'], openVideo) : f.ui === 'UIStronger' ? () => guardPopup('stronger', 'UIStronger', () => openStronger(2)) : f.ui === 'UIWorldLv' ? () => guardPopup('worldlv', 'UIWorldLv', openWorldLv) : f.ui === 'UILucky' ? openTreasureScreen : f.ui === 'UIHighCall' ? openFactionSummonScreen : f.ui === 'UISupport' ? openSupportScreen : f.ui === 'UIResonance' ? openResonanceScreen : f.ui === 'UIResearchChoice' ? () => guardPopup('research', 'UIResearchChoice', openResearchChoice) : f.ui === 'UIBackOff' ? () => guardPopup('backoff', 'UIBackOff', openBackOff) : f.ui === 'UIHeroUpload' ? () => guardPopup('hero_upload', 'UIHeroUpload', openHeroUpload) : f.ui === 'UIForceMain' ? openForceScreen : (f.ui === 'UIGuildHall' || f.ui === 'UIGuildHome') ? openGuildScreen : f.ui === 'UIFriend' ? openFriendsGuarded : f.ui === 'UIRank' ? openRankGuarded : f.ui === 'UIShopCentre' ? openShopCentreGuarded : null);
            if (f.ui !== 'UIGuildHall' && f.ui !== 'UIGuildHome') closeGuild();
            if (act) { act(); setActive(f.btn); }
            else showToast(`${f.name} (${f.ui}) chưa được tái hiện.`);
        });
    });
}

/** Sub-menu Thành Chính chuẩn bản gốc (UICity.lua: Button_keep + Panel_sys_1 / ListView_sys_1 + Button_system). */
function setupCitySubMenu(ui) {
    if (!ui) return;
    ui.hide('Button_system');
    ui.hide('Panel_sys_2');
    const panelSys1 = ui.el('Panel_sys_1');
    const listSys1 = ui.el('ListView_sys_1');
    const keepBtn = ui.el('Button_keep');
    const keepImg = keepBtn?.querySelector('[data-n="Image_keep"]');
    if (!panelSys1 || !listSys1) return;

    panelSys1.style.left = '24px';
    panelSys1.style.bottom = '148px';
    panelSys1.style.width = '578px';
    panelSys1.style.height = '88px';
    listSys1.style.paddingLeft = '4px';
    listSys1.innerHTML = '';

    const openVideoGuarded = () => guardPopup('video', ['UIVideo', 'UIVideoRecords', 'UIVideoCollect'], openVideo);
    const openStrongerGuarded = (tab = 2) => guardPopup('stronger', 'UIStronger', () => openStronger(tab));
    const navigateShortcut = (target) => {
        if (target === 'heroes') openHeroes();
        else if (target === 'summon') guardPopup('summon', 'UICall', openSummon);
        else if (target === 'forge') guardPopup('forge', 'UIEquip', openForge);
        else if (target === 'magic') openMagicScreen();
        else if (target === 'stronger') openStrongerGuarded(2);
        else if (target === 'sigil') guardPopup('sigil', 'UIRuneComp', openHvbvSigilCraft);
        else if (target === 'hallows') openHeroes('hallows');
        else if (target === 'force') openForceScreen();
        else if (target === 'guild') openGuildScreen();
        else if (target === 'hook') openBattle();
        else if (target === 'adventure') openAdventureScreen();
        else if (target === 'tasks') openTasksGuarded();
        else if (target === 'arena') openArenaScreen();
        else if (target === 'tower') openTowerScreen();
        else if (target === 'shop') openShopCentreGuarded();
        else if (target === 'welfare') guardPopup('welfare', 'UIWelfareTitleSign', openWelfare);
        else if (target === 'gold') guardPopup('gold', 'UIGold', openGoldBuy);
        else if (target === 'treasure') openTreasureScreen();
        else if (target === 'friends') openFriendsGuarded();
        else if (target === 'chat') openChatGuarded();
        else if (target === 'risks') openRisksScreen();
        else openCity();
    };
    setStrongerNavigator(navigateShortcut);
    // "Cách nhận" → Đi tới: về Thành Chính rồi mở đúng màn (UIGetAway.lua đóng các màn đang mở trước khi chuyển)
    const sourceScreens = {
        shop: tab => guardPopup('shop_centre', 'UIShopCentre', () => openShopCentre(tab)),
        faction: tab => openFactionSummonScreen(tab),
        adventure: key => openAdventureScreen(key),
        research: () => guardPopup('research', 'UIResearchChoice', openResearchChoice),
        skillShop: () => openHvbvSkillShop(),
        specialShop: () => openSpecialShop(),
        champion: () => openArenaScreen(2),
        purgatory: () => openPurgatory(),
        ain: async () => { await openMagicScreen(); await openAincradPopup(); },
        war: async () => { await openAdventureScreen(); await openWar(); },
        temple: async () => { await openAdventureScreen(); await openTemple(); },
        maze: async () => { await openAdventureScreen(); await openMaze(); },
        chess: async () => { await openAdventureScreen(); await openChess(); },
        ocean: () => openOcean(),
        exped: () => openExped(),
        eventGift: () => openEventGifts(),
        hunter: () => openHunter(),
        antman: () => openAntMan(),
        national: () => openNational(),
        reborn: () => openReborn(),
        duelKing: () => openDuelKing(),
        xeno: async () => { await openAdventureScreen(); await openXeno(); },
        trial: async () => { await openAdventureScreen(); await openTrial(); },
        chaos: async () => { await openAdventureScreen(); await openChaos(); },
        treasureFete: () => openTreasureFete(),
        relicShop: () => openRelicShop(),
    };
    initLevelUp();
    setGetAwayNavigator((target, arg) => {
        closeOverlays();
        (sourceScreens[target] || (() => navigateShortcut(target)))(arg);
    });
    initGetAway(openItemDetailModal);
    setBattleNavigator(navigateShortcut);

    const subActions = {
        UIRank: () => openRankGuarded(),
        UIMail: () => openMailGuarded(),
        UIFriend: () => openFriendsGuarded(),
        UIVideo: () => openVideoGuarded(),
        UIDaily: () => openTasksGuarded(),
        UIRisks: () => openRisksScreen(),
        UIStronger: () => openStrongerGuarded(2),
    };
    const type1Items = functions.filter(f => f.type === 1 && subActions[f.ui]);
    const items = type1Items.length ? [...type1Items] : [
        { name: 'Xếp hạng', ui: 'UIRank', icon: 'common_237' },
        { name: 'Thư', ui: 'UIMail', icon: 'common_238' },
        { name: 'Bạn bè', ui: 'UIFriend', icon: 'common_239' },
        { name: 'Video', ui: 'UIVideo', icon: 'common_240' },
        { name: 'Ngày', ui: 'UIDaily', icon: 'common_241' },
    ];
    if (!items.some(f => f.ui === 'UIVideo')) {
        items.push({ name: 'Video', ui: 'UIVideo', icon: 'common_240' });
    }
    if (!items.some(f => f.ui === 'UIRisks')) {
        items.push({ name: 'Phái Cử', ui: 'UIRisks', customIconUrl: '/classic-game/res/icon/Item/item_8003.png' });
    }

    for (const f of items) {
        const cloned = ui.clone('Button_system');
        if (!cloned) continue;
        const btnEl = cloned.root;
        btnEl.classList.add('hvu-btn', 'hvu-clickable', 'cl-sys-btn');
        btnEl.dataset.n = `Button_system_${f.ui}`;
        const label = f.ui === 'UIDaily' ? 'Nhiệm vụ' : f.name;
        btnEl.title = label;
        btnEl.setAttribute('aria-label', label);
        const imgSys = cloned.el('Image_system');
        if (imgSys && f.customIconUrl) {
            imgSys.style.backgroundImage = 'none';
            imgSys.innerHTML = `<div style="position:relative;width:100%;height:100%;border-radius:50%;background:radial-gradient(circle at 35% 30%,#4e5a78,#1f2638);border:3px solid #161822;box-shadow:inset 0 0 0 2px #d9c698;display:flex;align-items:center;justify-content:center;overflow:visible">`
                + `<img src="${f.customIconUrl}" alt="" style="width:68%;height:68%;object-fit:contain;margin-top:-6px;pointer-events:none;filter:drop-shadow(0 1px 2px #000)">`
                + `<span style="position:absolute;left:-8px;right:-8px;bottom:2px;text-align:center;font:800 15px/1 HVBV-UTM,sans-serif;color:#fff;text-shadow:-1.5px -1.5px 0 #000,1.5px -1.5px 0 #000,-1.5px 1.5px 0 #000,1.5px 1.5px 0 #000,0 2px 3px #000;white-space:nowrap">${label}</span>`
                + `</div>`;
        } else if (imgSys && f.icon) {
            cloned.img(imgSys, uiTex(`${f.icon}.png`));
        }
        if (f.ui === 'UIMail') {
            const dot = document.createElement('span');
            dot.className = 'cl-mail-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncMailDot = () => {
                GameApi.getOriginalMail().then(box => {
                    const has = Number(box?.unreadCount || 0) > 0 || Number(box?.unclaimedCount || 0) > 0;
                    dot.style.display = has ? 'block' : 'none';
                }).catch(() => {});
            };
            syncMailDot();
            window.addEventListener('hvbv:refresh-mail-dot', syncMailDot);
        }
        if (f.ui === 'UIDaily') {
            const dot = document.createElement('span');
            dot.className = 'cl-mission-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncMissionDot = () => {
                GameApi.getOriginalMissions().then(ov => {
                    const ready = Number(ov?.readyDaily || 0) + Number(ov?.readyAchievements || 0) + Number(ov?.readyMainTasks || 0);
                    dot.style.display = ready > 0 ? 'block' : 'none';
                }).catch(() => {});
            };
            syncMissionDot();
            window.addEventListener('hvbv:refresh-mission-dot', syncMissionDot);
        }
        if (f.ui === 'UIRisks') {
            const dot = document.createElement('span');
            dot.className = 'cl-risks-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncRisksDot = () => {
                GameApi.getOriginalRisks().then(ov => {
                    const claimable = Number(ov?.claimableCount || 0);
                    const hasIdle = (ov?.missions || []).some(m => m.status === 'IDLE');
                    const hasAction = claimable > 0 || (Number(ov?.freeRefreshLeft || 0) > 0 && hasIdle);
                    dot.style.display = hasAction ? 'block' : 'none';
                }).catch(() => {});
            };
            syncRisksDot();
            window.addEventListener('hvbv:refresh-risks-dot', syncRisksDot);
        }
        if (f.ui === 'UIFriend') {
            const dot = document.createElement('span');
            dot.className = 'cl-friend-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncFriendDot = () => {
                GameApi.getFriends().then(ov => {
                    dot.style.display = ov?.hasRedDot ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncFriendDot, 750);
            window.addEventListener('hvbv:refresh-friend-dot', syncFriendDot);
        }
        if (f.ui === 'UIRank') {
            const dot = document.createElement('span');
            dot.className = 'cl-rank-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncRankDot = () => {
                GameApi.getRanks().then(ov => {
                    dot.style.display = Number(ov?.totalClaimableRewards || 0) > 0 ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncRankDot, 1050);
            window.addEventListener('hvbv:refresh-rank-dot', syncRankDot);
        }
        if (f.ui === 'UIVideo') {
            const dot = document.createElement('span');
            dot.className = 'cl-video-dot';
            dot.style.cssText = 'display:none;position:absolute;right:4px;top:2px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            btnEl.appendChild(dot);
            const syncVideoDot = () => {
                GameApi.getOriginalVideos('ALL').then(ov => {
                    dot.style.display = ov?.hasRedDot ? 'block' : 'none';
                }).catch(() => {});
            };
            setTimeout(syncVideoDot, 900);
            window.addEventListener('hvbv:refresh-video-dot', syncVideoDot);
        }
        btnEl.onclick = (ev) => {
            ev.stopPropagation();
            playButtonClick();
            Promise.resolve(subActions[f.ui]()).finally(() => {
                if (f.ui === 'UIDaily') window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                if (f.ui === 'UIMail') window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
                if (f.ui === 'UIRisks') window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                if (f.ui === 'UIFriend') window.dispatchEvent(new Event('hvbv:refresh-friend-dot'));
                if (f.ui === 'UIRank') window.dispatchEvent(new Event('hvbv:refresh-rank-dot'));
                if (f.ui === 'UIVideo') window.dispatchEvent(new Event('hvbv:refresh-video-dot'));
            });
        };
        listSys1.appendChild(btnEl);
    }

    // Khớp UICity.lua:56-61 & 881-903: mặc định mở (action_ui_state = 1, mũi tên < để thu gọn)
    let subMenuOpen = true;
    try {
        const saved = localStorage.getItem('classic_city_submenu_open');
        if (saved === '0') subMenuOpen = false;
    } catch { /* bỏ qua */ }

    const syncSubMenu = () => {
        listSys1.classList.toggle('cl-sys-closed', !subMenuOpen);
        if (keepImg) keepImg.style.transform = subMenuOpen ? 'scaleX(1)' : 'scaleX(-1)';
    };
    syncSubMenu();

    if (keepBtn) {
        keepBtn.title = 'Thu gọn / Mở rộng menu';
        keepBtn.setAttribute('aria-label', 'Thu gọn / Mở rộng menu');
        ui.click(keepBtn, () => {
            subMenuOpen = !subMenuOpen;
            syncSubMenu();
            try { localStorage.setItem('classic_city_submenu_open', subMenuOpen ? '1' : '0'); } catch { /* bỏ qua */ }
        });
    }
}

/** Thanh hoạt động góc trên phải Thành Chính chuẩn UICityActivity.csb / UICityActivity.lua. */
const ACT_PER_ROW = 6;
function setupCityActivityBar(ui) {
    if (!ui) return;
    ['Panel_activity', 'Panel_limit', 'Panel_item', 'Panel_duelcard', 'Panel_equip', 'Panel_goldequip',
        'Panel_hero', 'Panel_shards', 'Panel_show', 'Panel_skill', 'Panel_imprint', 'ListView_sys']
        .forEach(n => ui.hide(n));

    const listAct = ui.el('ListView_activity');
    const listRech = ui.el('ListView_recharge');
    const btnIn = ui.el('Button_retract_in');
    const btnOut = ui.el('Button_retract_out');
    if (!listAct) return;

    // Đặt đúng toạ độ gốc UICityActivity.csb: ListView_activity (x=124..614) + ListView_recharge (x=625..715) ngay dưới UIMainHomeTitle
    listAct.style.left = '124px';
    listAct.style.bottom = '1082px';
    listAct.style.width = '490px';
    listAct.style.height = '90px';
    listAct.innerHTML = '';

    if (listRech) {
        ui.show(listRech, true);
        listRech.style.left = '624px';
        listRech.style.bottom = '1082px';
        listRech.style.width = '90px';
        listRech.style.height = '90px';
        listRech.innerHTML = '';
    }

    const buildActCell = (item) => {
        const cell = ui.clone('Panel_activity');
        if (!cell) return null;
        const wrap = cell.root;
        wrap.classList.add('cl-act-item');
        wrap.dataset.n = `Panel_activity_${item.id}`;
        wrap.title = item.label;
        wrap.setAttribute('aria-label', item.label);

        // Giữ nguyên kích thước CSB gốc 130×130 với scale(0.8) = 104×104 (không thu nhỏ 2 lần!)
        const actBtn = cell.el('Button_activity');
        if (actBtn) {
            actBtn.style.backgroundImage = `url('${item.icon}')`;
            actBtn.style.backgroundPosition = 'center';
            actBtn.style.backgroundSize = 'contain';
        }
        const nameEl = cell.el('Text_activity_name');
        if (nameEl) {
            cell.text(nameEl, item.label);
            nameEl.style.left = '0px';
            nameEl.style.bottom = '0px';
            nameEl.style.width = '120px';
            nameEl.style.height = '33px';
            nameEl.style.justifyContent = 'center';
            nameEl.style.textAlign = 'center';
            nameEl.style.fontSize = '24px';
            nameEl.style.color = '#fff6d6';
            nameEl.style.textShadow = '-2px 0 #1f0e04,2px 0 #1f0e04,0 -2px #1f0e04,0 2px #1f0e04';
        }
        const timeEl = cell.el('Text_activity_times');
        if (timeEl) {
            cell.text(timeEl, '');
            cell.hide(timeEl);
        }
        if (item.event || item.id === 'welfare' || item.id === 'online' || item.id === 'vip'
                || item.id === 'eightdays' || item.id === 'warpass' || item.id === 'hunter') {
            const dot = document.createElement('span');
            dot.className = `cl-act-dot cl-act-dot-${item.id}`;
            dot.style.cssText = 'display:none;position:absolute;right:12px;top:10px;width:18px;height:18px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:10';
            wrap.appendChild(dot);
        }
        wrap.onclick = (ev) => {
            ev.stopPropagation();
            playButtonClick();
            Promise.resolve(item.fn()).finally(() => {
                if (item.id === 'welfare' || item.id === 'online' || item.id === 'vip') {
                    window.dispatchEvent(new Event('hvbv:refresh-welfare-dot'));
                }
                if (item.id === 'eightdays' || item.id === 'warpass' || item.id === 'hunter') {
                    window.dispatchEvent(new Event('hvbv:refresh-activity-dot'));
                }
            });
        };
        return wrap;
    };

    const syncWelfareDots = () => {
        Promise.all([
            GameApi.getOriginalSignin().catch(() => null),
            GameApi.getOriginalOnline().catch(() => null),
            GameApi.getOriginalVip().catch(() => null),
        ]).then(([sg, on, vip]) => {
            const signReady = Boolean(sg?.canCheckInToday) || (sg?.sumMilestones || []).some(m => m.claimable);
            const onlineReady = (on?.milestones || []).some(m => m.claimable);
            const vipReady = (vip?.tiers || []).some(t => t.unlocked && !t.claimed && Number(t.costAmount || 0) === 0);
            const setDot = (id, show) => {
                const el = document.querySelector(`.cl-act-dot-${id}`);
                if (el) el.style.display = show ? 'block' : 'none';
            };
            setDot('welfare', signReady);
            setDot('online', onlineReady);
            setDot('vip', vipReady);
        }).catch(() => {});
    };
    window.addEventListener('hvbv:refresh-welfare-dot', syncWelfareDots);
    setTimeout(syncWelfareDots, 400);

    const syncActivityDots = () => {
        GameApi.getOriginalActivity().then((act) => {
            const setDot = (id, show) => {
                const el = document.querySelector(`.cl-act-dot-${id}`);
                if (el) el.style.display = show ? 'block' : 'none';
            };
            const eightReady = Number(act?.eightDays?.claimableCount || 0) > 0;
            const warPassReady = Number(act?.warPass?.claimableCount || 0) + Number(act?.fundClaimableCount || 0) > 0;
            const hunterReady = Number(act?.hunterClaimableCount || 0) > 0;
            setDot('eightdays', eightReady);
            setDot('warpass', warPassReady);
            setDot('hunter', hunterReady);
        }).catch(() => {});
    };
    window.addEventListener('hvbv:refresh-activity-dot', syncActivityDots);
    setTimeout(syncActivityDots, 500);

    // Cột phải cố định (ListView_recharge — vẫn hiện khi thu gọn giống UICityActivity.lua:1042-1052)
    if (listRech) {
        const vipNode = buildActCell({
            id: 'vip', label: 'Quà VIP',
            icon: '/classic-game/res/icon/UIActivity/activity_6.png',
            fn: () => openWelfare('vip'),
        });
        if (vipNode) listRech.appendChild(vipNode);
    }

    // Hàng ngang thu gọn được (ListView_activity — chảy từ phải sang trái giống UICityActivity.lua:580-591)
    listAct.style.left = '44px';
    listAct.style.width = '570px';
    const actEntries = [
        { id: 'specialshop', label: 'Shop Đặc Biệt', icon: '/classic-game/res/icon/UIActivity/activity_106.png', fn: () => openSpecialShop() },
        { id: 'welfare', label: 'Phúc Lợi', icon: '/classic-game/res/icon/UIActivity/activity_4.png', fn: () => openWelfare('sign') },
        { id: 'online', label: 'Quà Online', icon: '/classic-game/res/icon/UIActivity/activity_11.png', fn: () => openWelfare('online') },
        { id: 'eightdays', label: 'Quà 8 Ngày', icon: '/classic-game/res/icon/UIActivity/activity_10.png', fn: () => openEightDays() },
        { id: 'warpass', label: 'Chiến Lệnh', icon: '/classic-game/res/icon/UIActivity/activity_12.png', fn: () => openWarPass() },
        { id: 'national', label: 'Toàn Dân', icon: '/classic-game/res/icon/UIActivity/activity_187.png', fn: () => openNational() },
        { id: 'hunter', label: 'Thợ Săn', icon: '/classic-game/res/icon/UIActivity/activity_100.png', fn: () => openHunterLicense() },
        { id: 'events', label: 'Sự Kiện', icon: '/classic-game/res/icon/UIActivity/activity_2.png', fn: () => openEvents(), event: true },
    ];
    for (const item of actEntries) {
        const node = buildActCell(item);
        item.node = node;
        if (item.event) node.style.display = 'none'; // hiện khi server báo sự kiện đang mở
        if (node) listAct.appendChild(node);
    }

    const syncEvents = () => GameApi.getEvents().then((list) => {
        const { node } = actEntries.find(x => x.event);
        const live = list.filter(e => e.open);
        node.style.display = live.length ? '' : 'none';
        node.querySelector('.cl-act-dot').style.display = live.some(e => e.ready) ? 'block' : 'none';
        syncActBar();
    }).catch(() => {});
    document.addEventListener('classic:events-changed', syncEvents);

    let actExpanded = true;
    const syncActBar = () => {
        listAct.classList.toggle('cl-act-closed', !actExpanded);
        if (btnIn) {
            const shown = actEntries.filter(e => e.node && e.node.style.display !== 'none').length;
            const leftPos = Math.max(8, 614 - Math.min(ACT_PER_ROW, shown) * 96 - 32);
            btnIn.style.left = `${leftPos}px`;
            btnIn.style.bottom = '1097px';
            ui.show(btnIn, actExpanded);
        }
        if (btnOut) {
            btnOut.style.left = '578px';
            btnOut.style.bottom = '1097px';
            ui.show(btnOut, !actExpanded);
        }
    };
    syncActBar();
    void syncEvents();
    if (btnIn) {
        btnIn.title = 'Thu gọn hoạt động';
        ui.click(btnIn, () => { actExpanded = false; syncActBar(); });
    }
    if (btnOut) {
        btnOut.title = 'Mở rộng hoạt động';
        ui.click(btnOut, () => { actExpanded = true; syncActBar(); });
    }
}

// ------------------------------------------------------------------ thông tin người chơi (UIMainHomeTitle)
let titleHeadLoading = false;
async function syncTitleAvatar() {
    if (!titleUi || titleHeadLoading) return;
    titleHeadLoading = true;
    try {
        // Tuần tự để nick mới nhận tướng hướng dẫn (12516) trước khi đọc đội hình gốc, tránh race lần đầu.
        const profileCard = await GameApi.getProfileCard().catch(() => null);
        const col = await GameApi.getOriginalHeroCollection().catch(() => null);
        const form = await GameApi.getOriginalHeroFormation().catch(() => null);
        const byInst = new Map();
        let fallbackModel = null;
        for (const entry of (col?.heroes || [])) {
            const defModel = entry?.source?.modelId || null;
            for (const inst of (entry?.instances || [])) {
                const mid = inst?.selectedModelId || defModel;
                if (mid) {
                    byInst.set(Number(inst.instanceId ?? inst.id), mid);
                    if (!fallbackModel) fallbackModel = mid;
                }
            }
        }
        let leadModel = null;
        for (const s of (form?.slots || [])) {
            const mid = byInst.get(Number(s?.originalHeroInstanceId));
            if (mid) { leadModel = mid; break; }
        }
        const modelId = profileCard?.avatarModelId || leadModel || fallbackModel;
        if (modelId && titleUi) {
            titleUi.img('Image_head', `/classic-game/res/icon/HeroHead/herohead_${modelId}.png`);
        }
        if (!Number(state.data?.totalTeamPower || 0) && (form?.slots || []).some(s => s?.originalHeroInstanceId)) {
            refreshState({ force: true }).catch(() => {});
        }
    } finally {
        titleHeadLoading = false;
    }
}

function renderTitle() {
    if (!titleUi || !state.data) return;
    const p = state.data.profile || {};
    const set = (name, value) => { const el = titleUi.el(name); if (el) titleUi.text(el, value); };
    set('Text_name', p.username || '');
    set('Text_level_num', `Lv.${p.playerLevel || 1}`);
    set('Text_coins_num', fmtCompact(p.gold));
    set('Text_diamond_num', fmtCompact(p.gems));
    const vipLv = Number(p.vipLevel || 0);
    set('Text_vip_num', vipLv >= 19 ? `SV${vipLv - 18}` : `V${vipLv}`);
    const power = Number(state.data.totalTeamPower || 0);
    set('Text_power_num', String(Math.round(power || 0)));
    const curExp = Number(p.playerExp ?? p.exp ?? 0);
    const maxExp = Number(p.nextLevelExp ?? p.maxExp ?? 0);
    const expPct = maxExp > 0 ? Math.min(100, Math.round((curExp * 100) / maxExp)) : ((p.playerLevel || 1) >= 200 ? 100 : 0);
    titleUi.bar('LoadingBar_exp', expPct);
}

(async () => {
    window.__hvbvBootStarted = true;
    let gate = null; // màn đăng nhập, che tới khi Thành Chính dựng xong
    try {
        if (!hasHvbvUi()) {
            setMsg('Không tải được gói giao diện gốc (/assets/hvbv-pack/ui). Vui lòng kiểm tra kết nối và tải lại trang.');
            return;
        }
        const openShow = fetch('/assets/hvbv-pack/classic/openshow.json')
            .then(r => (r.ok ? r.json() : null))
            .catch(() => null);
        gate = await runLoginGate(document.getElementById('classicRoot')).catch((e) => {
            console.error('Không dựng được màn đăng nhập', e);
            return null;
        });
        setMsg('Đang kết nối máy chủ & tải cấu hình…');
        const [openShowResult] = await Promise.all([openShow, refreshState()]);
        functions = openShowResult?.functions || [];

        setMsg('Đang dựng Thành Chính…');
        const [cUi, caUi, hUi, tUi] = await Promise.all([
            mountHvbvScreen('UICity', document.getElementById('clCity')),
            cityActHost ? mountHvbvScreen('UICityActivity', cityActHost).catch(() => null) : Promise.resolve(null),
            mountHvbvScreen('UIMainHome', document.getElementById('clHud')),
            mountHvbvScreen('UIMainHomeTitle', document.getElementById('clTitle')),
        ]);
        cityUi = cUi;
        cityActUi = caUi;
        hudUi = hUi;
        titleUi = tUi;
    } catch (e) {
        gate?.close();
        setMsg('Không khởi tạo được game: ' + (e?.message || e) + ' — hãy bấm tải lại trang.');
        return;
    }
    labelAndWire(cityUi, true);
    labelAndWire(hudUi, false);
    // Dọn chữ Hoa ẩn / nút trùng ngoài khung trên Thành Chính (UICity) & kích hoạt parallax chuẩn TAB_CityMove[1]
    if (cityUi) {
        ['Panel_adv_buff', 'Panel_hunter', 'Panel_task'].forEach(n => {
            const p = cityUi.el(n);
            if (!p) return;
            cityUi.hide(p);
            p.querySelectorAll('.hvu-text').forEach(el => {
                if (/[\u4e00-\u9fff]|Text Label/.test(el.textContent || '')) el.textContent = '';
            });
        });
        cityUi.root.querySelectorAll('[data-n="Text_openlv"]').forEach(t => {
            if (/%s|级开启/.test(t.textContent || '')) t.classList.add('hvu-hide');
        });
        cityUi.root.querySelectorAll('[data-n="Button_treasure"]').forEach(b => {
            if (parseFloat(b.style.left || '0') > 2500) b.classList.add('hvu-hide');
        });
        // Đưa nút Xuyên Không (Button_back nằm ngoài khung bản đồ ở x=3051px) về vùng kéo được trong Thành Chính
        const backOffBtn = cityUi.el('Button_back');
        if (backOffBtn && parseFloat(backOffBtn.style.left || '0') > 2000) {
            backOffBtn.style.left = '1120px';
            backOffBtn.style.bottom = '680px';
            backOffBtn.style.width = '220px';
            const lk = backOffBtn.querySelector('[data-n="Image_lock"]');
            if (lk) lk.style.width = '217px';
            const tx = backOffBtn.querySelector('[data-n="Text_back"]');
            if (tx) { tx.style.left = '0px'; tx.style.width = '220px'; }
        }
        const forceBtn = cityUi.el('Button_force');
        if (forceBtn) {
            forceBtn.querySelectorAll('[data-n="Image_25"]').forEach(el => el.classList.add('hvu-hide'));
            const tx = forceBtn.querySelector('[data-n="Text_force"]');
            if (tx) {
                tx.classList.remove('hvu-wrap');
                tx.style.left = '0px';
                tx.style.width = '220px';
                tx.style.justifyContent = 'center';
                tx.style.textAlign = 'center';
                tx.style.whiteSpace = 'nowrap';
                tx.style.fontSize = '24px';
            }
        }
        // Kéo ngang 6 lớp parallax chuẩn TAB_CityMove[1] (Layer 1 tiền cảnh nhanh nhất → Layer 6 nền trời chậm nhất)
        const cityHost = document.getElementById('clCity');
        const parallaxLayers = [1, 2, 3, 4, 5, 6].map(i => cityUi.el(`Panel_layer_${i}`)).filter(Boolean);
        const CITY_MOVE_MAX = [-253.47, -178.57, -260.96, -409.27, -557.58, -713.30];
        const CITY_MOVE_MIN = [-1576.53, -1633.93, -1570.79, -1457.13, -1343.47, -1224.13];
        const CITY_BASE_X = -1002.5;
        const CITY_SPAN_X = CITY_MOVE_MAX[0] - CITY_MOVE_MIN[0]; // 1323.06px
        let panT = (CITY_BASE_X - CITY_MOVE_MIN[0]) / CITY_SPAN_X; // ~0.4342 (vị trí mặc định UICity.csb)
        const applyPanT = (t) => {
            panT = Math.max(0, Math.min(1, t));
            parallaxLayers.forEach((l, idx) => {
                const targetX = CITY_MOVE_MIN[idx] + panT * (CITY_MOVE_MAX[idx] - CITY_MOVE_MIN[idx]);
                l.style.translate = `${Math.round((targetX - CITY_BASE_X) * 10) / 10}px 0`;
            });
        };
        applyPanT(panT);
        revealCityButton = (el) => {
            const shell = document.querySelector('.phone-shell').getBoundingClientRect();
            const box = el.getBoundingClientRect();
            const dx = (shell.left + shell.width / 2 - box.left - box.width / 2) * (720 / shell.width);
            if (Math.abs(dx) > 40) applyPanT(panT + dx / CITY_SPAN_X);
        };
        if (cityHost && parallaxLayers.length === 6) {
            let dragStartX = null;
            let startPanT = panT;
            let moved = false;
            cityHost.style.touchAction = 'pan-y';
            cityHost.addEventListener('pointerdown', (ev) => {
                if (ev.target.closest('[data-n="Button_keep"],[data-n="Panel_sys_1"]')) return;
                dragStartX = ev.clientX;
                startPanT = panT;
                moved = false;
            });
            window.addEventListener('pointermove', (ev) => {
                if (dragStartX == null) return;
                const dxPx = (ev.clientX - dragStartX) * 1.45;
                if (Math.abs(dxPx) > 6) {
                    moved = true;
                    lastCityDragAt = performance.now();
                }
                if (moved) applyPanT(startPanT + dxPx / CITY_SPAN_X);
            });
            window.addEventListener('pointerup', () => { dragStartX = null; });
            window.addEventListener('pointercancel', () => { dragStartX = null; });
            cityHost.addEventListener('wheel', (ev) => {
                if (Math.abs(ev.deltaX) + Math.abs(ev.deltaY) > 0) {
                    applyPanT(panT - ((ev.deltaX || ev.deltaY) * 0.65) / CITY_SPAN_X);
                }
            }, { passive: true });
        }
        setupCitySubMenu(cityUi);
    }
    setupCityActivityBar(cityActUi);
    // Đồng bộ thanh tiêu đề UIMainHomeTitle chuẩn khung ảnh 720×118 gốc (không cắt viền trên của thanh Vàng/KC)
    if (titleUi) {
        const overview = titleUi.el('Image_overview');
        if (overview) {
            titleUi.img(overview, uiTex('ui_mainhometitle_2.png'));
            overview.style.width = '720px';
            overview.style.height = '118px';
            overview.style.bottom = '-5px';
            overview.style.backgroundSize = '100% 100%';
        }
        const moneyPanel = titleUi.el('Panel_money');
        if (moneyPanel) {
            moneyPanel.style.bottom = '1222px';
        }
        const vipNum = titleUi.el('Text_vip_num');
        if (vipNum) vipNum.style.left = '14px';
        ['Button_coins_add', 'Button_gold_add', 'Image_coins_bg'].forEach(n => {
            const el = titleUi.el(n);
            if (el) titleUi.click(el, () => openGoldBuy());
        });
        const diaAdd = titleUi.el('Button_diamond_add');
        if (diaAdd) titleUi.click(diaAdd, () => openWelfare('vip'));
        const headImg = titleUi.el('Image_head');
        if (headImg) {
            headImg.classList.add('hvu-btn', 'hvu-clickable');
            headImg.style.pointerEvents = 'auto';
            headImg.style.cursor = 'pointer';
            headImg.style.zIndex = '25';
            headImg.style.boxShadow = 'inset 0 0 0 2px #000';
            headImg.title = 'Hồ sơ cá nhân & Tài khoản';
            titleUi.click(headImg, () => guardPopup('space', 'UISpace', () => openSpaceProfile()));
        }
        // Nút mở nhanh Trò chuyện (UIChat) cạnh nút Tài khoản & Âm thanh
        if (!titleUi.root.querySelector('[data-n="Button_chat_quick"]')) {
            const chatBtn = document.createElement('button');
            chatBtn.type = 'button';
            chatBtn.dataset.n = 'Button_chat_quick';
            chatBtn.className = 'hvu hvu-btn hvu-clickable';
            chatBtn.style.cssText = 'left:564px;bottom:1174px;width:44px;height:44px;border-radius:50%;'
                + 'border:2px solid #ffd36b;background:rgba(18,14,32,.86);color:#ffe873;'
                + 'font:700 19px/1 system-ui;display:grid;place-items:center;z-index:20;box-shadow:0 2px 6px rgba(0,0,0,.55)';
            chatBtn.textContent = '💬';
            chatBtn.title = 'Trò chuyện (Thế giới / Bang hội / Hệ thống)';
            chatBtn.setAttribute('aria-label', 'Trò chuyện');
            chatBtn.onclick = (ev) => {
                ev.stopPropagation();
                playButtonClick();
                openChatGuarded('WORLD');
            };
            titleUi.root.appendChild(chatBtn);
            // chấm đỏ khi có tin riêng chưa đọc
            const paint = n => addDot(chatBtn, n > 0);
            const check = () => { if (!document.hidden) GameApi.getPrivateInbox().then(d => paint(d.unread)).catch(() => {}); };
            check();
            setInterval(check, 60000);
            window.addEventListener('hvbv:chat-unread', ev => paint(ev.detail));
        }
        // Nút mở nhanh Đăng nhập / Tài khoản (UILogin) cạnh nút Âm thanh
        if (!titleUi.root.querySelector('[data-n="Button_account_quick"]')) {
            const accBtn = document.createElement('button');
            accBtn.type = 'button';
            accBtn.dataset.n = 'Button_account_quick';
            accBtn.className = 'hvu hvu-btn hvu-clickable';
            accBtn.style.cssText = 'left:614px;bottom:1174px;width:44px;height:44px;border-radius:50%;'
                + 'border:2px solid #ffd36b;background:rgba(18,14,32,.86);color:#ffe873;'
                + 'font:700 18px/1 system-ui;display:grid;place-items:center;z-index:20;box-shadow:0 2px 6px rgba(0,0,0,.55)';
            const syncAccBtn = async () => {
                const me = await GameApi.getAuthMe().catch(() => null);
                accBtn.textContent = me?.authenticated ? '👤' : '🔑';
                const uname = me?.username || me?.accountUsername || me?.displayName || '';
                accBtn.title = me?.authenticated
                    ? `Tài khoản: ${uname} — bấm để xem hồ sơ`
                    : 'Đang chơi Khách — bấm để Đăng nhập / Đăng ký';
            };
            syncAccBtn();
            accBtn.onclick = (ev) => {
                ev.stopPropagation();
                playButtonClick();
                guardPopup('login', 'UILogin', () => openLoginModal({ onAuthChanged: syncAccBtn }));
            };
            document.addEventListener('classic:auth-changed', syncAccBtn);
            titleUi.root.appendChild(accBtn);
        }
        // Nút mở nhanh Cài Đặt Âm Thanh (UISpaceSetUp) ở góc phải thanh trên, đồng bộ trạng thái loa
        if (!titleUi.root.querySelector('[data-n="Button_audio_quick"]')) {
            const audioBtn = document.createElement('button');
            audioBtn.type = 'button';
            audioBtn.dataset.n = 'Button_audio_quick';
            audioBtn.className = 'hvu hvu-btn hvu-clickable';
            audioBtn.style.cssText = 'left:664px;bottom:1174px;width:44px;height:44px;border-radius:50%;'
                + 'border:2px solid #ffd36b;background:rgba(18,14,32,.86);color:#ffe873;'
                + 'font:700 20px/1 system-ui;display:grid;place-items:center;z-index:20;box-shadow:0 2px 6px rgba(0,0,0,.55)';
            const syncAudioQuick = () => {
                const muted = AudioEngine.isMutedAll();
                audioBtn.textContent = muted ? '🔇' : '🔊';
                audioBtn.title = muted ? 'Âm thanh đang tắt — bấm để cài đặt' : 'Cài đặt âm thanh (Nhạc / Hiệu ứng / Ngữ âm)';
            };
            syncAudioQuick();
            audioBtn.onclick = (ev) => {
                ev.stopPropagation();
                playButtonClick();
                openAudioSettings();
            };
            document.addEventListener('classic:audio-settings', syncAudioQuick);
            titleUi.root.appendChild(audioBtn);
        }
        syncTitleAvatar();
        document.addEventListener('classic:original-heroes-changed', () => { syncTitleAvatar(); });
    }
    if (hudUi) {
        const fightBtn = hudUi.el('Button_btn_func9');
        if (fightBtn) {
            fightBtn.style.opacity = '1';
            fightBtn.style.filter = 'none';
            fightBtn.style.backgroundImage = `url('${uiTex('ui_mainhome_8.png')}')`;
            fightBtn.style.backgroundPosition = 'center';
            fightBtn.style.backgroundSize = '100% 100%';
            // Biểu tượng song kiếm gốc từ uieffect_95.png trong Panel_fight_effect (giữ chữ Ra Trận Image_1 lên trên)
            const fxSlot = fightBtn.querySelector('[data-n="Panel_fight_effect"]');
            if (fxSlot && !fxSlot.querySelector('.cl-fight-emblem')) {
                const em = document.createElement('div');
                em.className = 'cl-fight-emblem';
                em.innerHTML = '<div class="cl-fight-glow"></div><div class="cl-fight-sword-1"></div><div class="cl-fight-sword-2"></div>';
                fxSlot.appendChild(em);
            }
            const fightBadge = fightBtn.querySelector('[data-n="Image_1"]');
            if (fightBadge) fightBadge.style.zIndex = '2';
            fightBtn.querySelectorAll('[data-n*="red"],[data-n*="point"],[data-n*="icon"]').forEach(n => {
                if (n !== fightBtn) n.classList.add('hvu-hide');
            });
        }
        const bagBtn = hudUi.el('Button_btn_func8');
        if (bagBtn && !bagBtn.querySelector('.cl-bag-dot')) {
            const dot = document.createElement('span');
            dot.className = 'cl-bag-dot';
            dot.style.cssText = 'display:none;position:absolute;right:8px;top:6px;width:16px;height:16px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:8';
            bagBtn.appendChild(dot);
            const syncBagDot = () => {
                GameApi.getOriginalBag().then(b => {
                    const has = Number(b?.composableShardCount || 0) > 0 || Number(b?.openableChestCount || 0) > 0;
                    dot.style.display = has ? 'block' : 'none';
                }).catch(() => {});
            };
            window.addEventListener('hvbv:refresh-bag-dot', syncBagDot);
            document.addEventListener('classic:original-heroes-changed', syncBagDot);
            setTimeout(syncBagDot, 500);
        }
    }
    setCityMode(true);
    renderTitle();
    setActive('Button_btn_func6');
    playBgm('pick');
    registerAllFeatureGuides();
    // Dẫn đường theo Nhiệm Vụ Chính trước; bài giới thiệu Thành Chính chỉ hiện khi không có gì để dẫn
    initGuide()
        .then(() => maybePrologue())
        .catch(() => {})
        .then(() => (cityUi ? initJourney({
            ui: cityUi,
            reveal: el => revealCityButton(el),
            isOpen: (btn) => {
                const f = functions.find(x => x.btn === btn || `Button_system_${x.ui}` === btn);
                return !f || playerLevel() >= (f.openLv || 1);
            },
        }) : null))
        .catch(() => {})
        .then(() => triggerFeatureGuide('city', { delayMs: 450 }));
    startChampionReminder({
        canShow: () => activeView === 'city' && !hasOpenHvbvScreen() && !document.querySelector('.cb-root') && !isGuideActive() && !isJourneyGuiding()
            && playerLevel() >= (functions.find(f => f.btn === 'Button_arena')?.openLv || 1),
        go: () => openArenaScreen(2),
    });
    document.addEventListener('classic:state', renderTitle);
    document.addEventListener('classic:city-visible', () => { activeView = 'city'; setCityMode(true); });
    document.addEventListener('classic:return-city', () => closeOverlays());
    document.addEventListener('classic:all-overlays-closed', () => {
        const heroesEl = document.getElementById('clHeroes');
        const hookEl = document.getElementById('clHook');
        const heroesOpen = Boolean(heroesEl && heroesEl.style.display !== 'none');
        const hookOpen = Boolean(hookEl && hookEl.style.display !== 'none');
        const bagOpen = Boolean(bagModal && bagModal.style.display !== 'none');
        if (!heroesOpen && !hookOpen && !bagOpen) {
            activeView = 'city';
            setCityMode(true);
            setActive('Button_btn_func6');
        }
    });
    setMsg('');
    gate?.close();
    scheduleIdlePrefetch();
})();
