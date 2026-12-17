// Classic — màn chính tái hiện bản gốc HVBV: Thành Chính (UICity) + thanh chức năng (UIMainHome)
// + thông tin người chơi (UIMainHomeTitle). Dữ liệu từ backend Spring; tên/cấp mở nút từ TAB_OpenShow gốc.
// Chưa tái hiện màn nào thì báo; KHÔNG dùng giao diện cũ.

import { hasHvbvUi, mountHvbvScreen, uiTex } from './engine/csb-ui.js';
import './engine/icon-pack.js';
import { GameApi } from './core/api.js';
import { fmtCompact, refreshState, showToast, state } from './core/state.js';
import { openHvbvSkillShop, renderHvbvBag } from './screens/bag.js';
import { openHvbvRuneCompose } from './screens/sigil.js';
import { openForge } from './screens/forge.js';
import { closeHook, openHook } from './screens/hook.js';
import { closeHeroBag, openHeroBag } from './screens/heroes.js';
import { openSummon } from './screens/summon.js';
import { openGoldBuy, openMail, openShop, openShopCentre, openTasks, openWelfare } from './screens/misc.js';
import { openArena } from './screens/arena.js';
import { openFriends } from './screens/friends.js';
import { openRank } from './screens/rank.js';
import { closeTower } from './screens/tower.js';
import { closePurgatory, closeTowerChoice, openTowerChoice } from './screens/purgatory.js';
import { closeMagic, openMagic } from './screens/magic.js';
import { closeAdventure, openAdventure } from './screens/adventure.js';
import { closeTreasure, openTreasure } from './screens/treasure.js';
import { closeFactionSummon, openFactionSummon } from './screens/faction-summon.js';
import { closeGuild, openGuild } from './screens/guild.js';
import { openResonance } from './screens/resonance.js';
import { openBackOff, openResearchChoice } from './screens/research.js';
import { openHeroUpload } from './screens/hero-upload.js';

const msgEl = document.getElementById('clMsg');
const bagModal = document.getElementById('inventoryModal');
let functions = [];
let cityUi = null;
let hudUi = null;
let titleUi = null;
let sideBtnsWrap = null;
let sideBtnsVisible = true;

function setCityMode(onCity) {
    if (sideBtnsWrap) {
        sideBtnsWrap.style.display = (onCity && sideBtnsVisible) ? '' : 'none';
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
        state.inventoryTab = tab;
        renderHvbvBag(bagHooks);
    },
    openQuickMerge() {
        showToast('Ghép Nhanh gốc chưa được tái hiện.', true);
    },
    openSkillShop() {
        openHvbvSkillShop(() => renderHvbvBag(bagHooks));
    },
    openCraftSigil() {
        showToast('Đúc Ấn Ký gốc chưa được tái hiện.', true);
    },
    rerender() {
        renderHvbvBag(bagHooks);
    },
};

async function openBag() {
    setCityMode(false);
    bagModal.style.display = 'block';
    closeHook();
    closeHeroBag();
    closeTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure();
    closeTreasure(); closeFactionSummon(); closeGuild();
    await refreshState();
    await renderHvbvBag(bagHooks);
    setActive('Button_btn_func8');
}

// ------------------------------------------------------------------ Ra Trận (UIHook): treo máy + khiêu chiến ải
async function openBattle() {
    setCityMode(false);
    bagModal.style.display = 'none';
    closeHeroBag();
    closeTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
    try {
        await refreshState();
        await openHook();
        setActive('Button_btn_func9');
    } catch (e) {
        showToast('Không mở được màn Ra Trận: ' + e.message, true);
    }
}

// ------------------------------------------------------------------ Anh Hùng (UIMyHeroBag → UIMyHero)
async function openHeroes() {
    setCityMode(false);
    bagModal.style.display = 'none';
    closeHook();
    closeTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
    try {
        await refreshState();
        await openHeroBag();
        setActive('Button_btn_func7');
    } catch (e) {
        showToast('Không mở được Anh Hùng: ' + e.message, true);
    }
}

async function openTowerScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    try { await refreshState(); await openTowerChoice(); }
    catch (e) { showToast('Không mở được Chọn Tháp: ' + e.message, true); }
}

async function openAdventureScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeTreasure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    try { await refreshState(); await openAdventure(); }
    catch (e) { showToast('Không mở được Mạo Hiểm: ' + e.message, true); }
}
async function openTreasureScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    try { await refreshState(); await openTreasure(); }
    catch (e) { showToast('Không mở được Tầm Bảo: ' + e.message, true); }
}

async function openFactionSummonScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeGuild();
    setCityMode(true);
    try { await openFactionSummon(); }
    catch (e) { showToast('Không mở được Triệu Hồi Hệ: ' + e.message, true); }
}
async function openMagicScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    try { await refreshState(); await openMagic(); }
    catch (e) { showToast('Không mở được Thần Khí: ' + e.message, true); }
}
function closeOverlays() {
    bagModal.style.display = 'none';
    closeHook();
    closeHeroBag();
    closeTower();
    closePurgatory();
    closeTowerChoice();
    closeMagic();
    closeAdventure();
    closeTreasure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    setActive('Button_btn_func6');
}

async function openGuildScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closePurgatory(); closeTowerChoice(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
    setCityMode(true);
    try { await refreshState(); await openGuild(); }
    catch (e) { showToast('Không mở được Bang Hội: ' + e.message, true); }
}

// ------------------------------------------------------------------ chức năng theo TAB_OpenShow
const ACTIONS = {
    Button_btn_func6: () => closeOverlays(),                       // Thành Chính
    Button_btn_func7: () => openHeroes(),                          // Anh Hùng
    Button_btn_func8: () => openBag(),                             // Túi
    Button_btn_func9: () => openBattle(),                          // Ra Trận
    Button_call: () => openSummon(),                               // Triệu Hồi
    Button_shop: () => openShop(),                                 // Tiệm
    Button_mall: () => openShopCentre(),                           // Cửa Hàng (UIShopCentre)
    Button_arena: () => openArena(),                               // Đấu trường
    Button_task: () => openTasks(),                                // Nhiệm vụ
    Button_equip: () => openForge(),                               // Đúc Trang Bị + Ấn Ký (UIEquip gốc)
    Button_resonance: () => openResonance(),                       // Tháp Cộng Hưởng (UIResonance gốc)
    Button_research: () => openResearchChoice(),                   // Nghiên Cứu (UIResearchChoice / UIResearch gốc)
    Button_back: () => openBackOff(),                              // Xuyên Không (UIBackOff gốc)
    Button_treasure: () => openHeroUpload(),                       // Điện Anh Linh (UIHeroUpload gốc)
};

function setActive(btnName) {
    if (!hudUi) return;
    ['Button_btn_func6', 'Button_btn_func7', 'Button_btn_func8', 'Button_btn_func9', 'Button_btn_func10', 'Button_btn_func11', 'Button_btn_func12']
        .forEach(n => { const b = hudUi.el(n); if (b) b.style.filter = n === btnName ? 'brightness(1.25)' : ''; });
}

function labelAndWire(ui) {
    if (!ui) return;
    functions.filter(f => f.btn).forEach(f => {
        const btn = ui.el(f.btn);
        if (!btn) return;
        const suffix = f.btn.replace(/^Button_/, '');
        const nameEl = btn.querySelector('[data-n="Text_func_name"]') || btn.querySelector(`[data-n="Text_${suffix}"]`);
        if (nameEl) ui.text(nameEl, f.name);
        const locked = playerLevel() < (f.openLv || 1);
        btn.querySelectorAll('[data-n="Text_openlv"]').forEach(t => {
            if (locked) {
                ui.text(t, `Lv.${f.openLv} mở`);
                t.classList.add('cl-lock-tag');
                ui.show(t);
            } else {
                ui.hide(t);
            }
        });
        btn.querySelectorAll('[data-n="Image_lock"]').forEach(img => {
            img.style.filter = locked ? 'grayscale(1) brightness(.7)' : '';
        });
        ui.click(btn, () => {
            if (locked) { showToast(`${f.name}: mở ở cấp ${f.openLv}.`, true); return; }
            const act = ACTIONS[f.btn] || (f.ui === 'UITower' ? openTowerScreen : f.ui === 'UIMagic' ? openMagicScreen : f.ui === 'UIAdventure' ? openAdventureScreen : f.ui === 'UILucky' ? openTreasureScreen : f.ui === 'UIHighCall' ? openFactionSummonScreen : f.ui === 'UIResonance' ? openResonance : f.ui === 'UIResearchChoice' ? openResearchChoice : f.ui === 'UIBackOff' ? openBackOff : f.ui === 'UIHeroUpload' ? openHeroUpload : (f.ui === 'UIGuildHall' || f.ui === 'UIGuildHome') ? openGuildScreen : f.ui === 'UIFriend' ? openFriends : f.ui === 'UIRank' ? openRank : f.ui === 'UIShopCentre' ? openShopCentre : null);
            if (f.ui !== 'UIGuildHall' && f.ui !== 'UIGuildHome') closeGuild();
            if (act) { act(); setActive(f.btn); }
            else showToast(`${f.name} (${f.ui}) chưa được tái hiện.`);
        });
    });
}

/** Nút tròn cạnh phải dưới thanh tiêu đề (chỉ hiện ở Thành Chính để không đè UIBag/UIMyHeroBag). */
function addSideButton(label, iconFile, y, fn) {
    if (!titleUi) return;
    if (!sideBtnsWrap) {
        sideBtnsWrap = document.createElement('div');
        sideBtnsWrap.className = 'hvu';
        sideBtnsWrap.style.cssText = 'left:0;bottom:0;width:720px;height:1280px;pointer-events:none';
        titleUi.root.appendChild(sideBtnsWrap);
    }
    const b = document.createElement('div');
    b.className = 'hvu hvu-btn';
    b.title = label;
    b.style.cssText = `left:634px;bottom:${y}px;width:72px;height:72px;background:url('${uiTex('icon_uimain_circle_bg.png')}') center/100% 100% no-repeat;`;
    const ic = document.createElement('div');
    ic.className = 'hvu';
    if (iconFile) {
        ic.style.cssText = `left:4px;bottom:6px;width:64px;height:64px;background:url('${uiTex(iconFile)}') center/contain no-repeat;pointer-events:none`;
    } else {
        ic.className = 'hvu hvu-text';
        ic.style.cssText = 'left:0;bottom:10px;width:72px;height:52px;justify-content:center;font:900 28px HVBV-UTM,sans-serif;color:#ffe873;text-shadow:0 0 4px #000';
        ic.textContent = '★';
    }
    const t = document.createElement('div');
    t.className = 'hvu hvu-text';
    t.style.cssText = 'left:-10px;bottom:-10px;width:92px;height:24px;justify-content:center;font-size:16px;color:#fff;'
        + 'background:rgba(16,12,26,.82);border:1px solid rgba(255,214,120,.45);border-radius:10px;'
        + 'text-shadow:-1px 0 #2a1200,1px 0 #2a1200,0 -1px #2a1200,0 1px #2a1200';
    t.textContent = label;
    // Icon common_237..241 đã có chữ Việt in sẵn; không vẽ nhãn DOM trùng lên ảnh.
    if (iconFile) {
        t.style.display = 'none';
        b.setAttribute('aria-label', label);
    } else {
        t.style.fontSize = '15px';
        t.style.background = 'rgba(16,12,26,.92)';
    }
    b.append(ic, t);
    b.onclick = (ev) => { ev.stopPropagation(); fn(); };
    sideBtnsWrap.appendChild(b);
}

// ------------------------------------------------------------------ thông tin người chơi (UIMainHomeTitle)
let titleHeadLoading = false;
async function syncTitleAvatar() {
    if (!titleUi || titleHeadLoading) return;
    titleHeadLoading = true;
    try {
        const [col, form] = await Promise.all([
            GameApi.getOriginalHeroCollection().catch(() => null),
            GameApi.getOriginalHeroFormation().catch(() => null),
        ]);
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
        const modelId = leadModel || fallbackModel;
        if (modelId && titleUi) {
            titleUi.img('Image_head', `/classic-game/res/icon/HeroHead/herohead_${modelId}.png`);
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
    const power = Number(state.data.totalTeamPower || 0) || (state.data.heroes || []).reduce((s, h) => s + (h.stats?.combatPower || 0), 0);
    set('Text_power_num', String(Math.round(power || p.combatPower || 0)));
    const curExp = Number(p.playerExp ?? p.exp ?? 0);
    const maxExp = Number(p.nextLevelExp ?? p.maxExp ?? 0);
    const expPct = maxExp > 0 ? Math.min(100, Math.round((curExp * 100) / maxExp)) : ((p.playerLevel || 1) >= 200 ? 100 : 0);
    titleUi.bar('LoadingBar_exp', expPct);
}

(async () => {
    if (!hasHvbvUi()) {
        setMsg('Chưa có gói giao diện gốc (static/assets/hvbv-pack/ui). Chạy art-src/tools/csb_export.py.');
        return;
    }
    try {
        const res = await fetch('/assets/hvbv-pack/classic/openshow.json', { cache: 'no-cache' });
        functions = res.ok ? (await res.json()).functions || [] : [];
    } catch {
        functions = [];
    }
    try {
        await refreshState();
    } catch (e) {
        setMsg('Không kết nối được backend: ' + e.message);
        return;
    }
    cityUi = await mountHvbvScreen('UICity', document.getElementById('clCity'));
    hudUi = await mountHvbvScreen('UIMainHome', document.getElementById('clHud'));
    titleUi = await mountHvbvScreen('UIMainHomeTitle', document.getElementById('clTitle'));
    labelAndWire(cityUi);
    labelAndWire(hudUi);
    // Dọn chữ Hoa / nút ngoài khung trên Thành Chính (UICity) & chỉnh nút Cửa Hàng (Button_mall) vào vùng bấm được
    if (cityUi) {
        cityUi.root.querySelectorAll('[data-n="Text_openlv"]').forEach(t => {
            if (/%s|级开启/.test(t.textContent || '')) t.classList.add('hvu-hide');
        });
        cityUi.root.querySelectorAll('[data-n="Button_treasure"]').forEach(b => {
            if (parseFloat(b.style.left || '0') > 2500) b.classList.add('hvu-hide');
        });
        const mallBtn = cityUi.el('Button_mall');
        if (mallBtn) {
            mallBtn.style.left = `${(parseFloat(mallBtn.style.left || '0') || 0) + 190}px`;
            cityUi.click(mallBtn, () => openShopCentre());
        }
        // Đưa nút Xuyên Không (Button_back nằm ngoài khung bản đồ ở x=3051px) về vùng kéo được trong Thành Chính
        const backOffBtn = cityUi.el('Button_back');
        if (backOffBtn && parseFloat(backOffBtn.style.left || '0') > 2000) {
            backOffBtn.style.left = '1120px';
            backOffBtn.style.bottom = '680px';
        }
        const forceBtn = cityUi.el('Button_force');
        if (forceBtn) {
            forceBtn.querySelectorAll('.hvu-text').forEach(el => {
                el.style.whiteSpace = 'nowrap';
                el.style.width = '220px';
                el.style.fontSize = '20px';
            });
        }
        // Bật kéo ngang bản đồ Thành Chính (giống bản gốc 2726px) để chạm được Tầm Bảo, Nghiên Cứu, Điện Anh Linh...
        const cityHost = document.getElementById('clCity');
        const parallaxLayers = [1, 2, 3, 4, 5, 6].map(i => cityUi.el(`Panel_layer_${i}`)).filter(Boolean);
        let panX = 0;
        const applyPan = (x) => {
            panX = Math.max(-520, Math.min(480, x));
            parallaxLayers.forEach((l, idx) => {
                const factor = 0.72 + idx * 0.055;
                l.style.translate = `${Math.round(panX * factor)}px 0`;
            });
        };
        if (cityHost && parallaxLayers.length) {
            let dragStartX = null;
            let startPan = 0;
            let moved = false;
            cityHost.style.touchAction = 'pan-y';
            cityHost.addEventListener('pointerdown', (ev) => {
                dragStartX = ev.clientX;
                startPan = panX;
                moved = false;
            });
            window.addEventListener('pointermove', (ev) => {
                if (dragStartX == null) return;
                const dx = (ev.clientX - dragStartX) * 1.4;
                if (Math.abs(dx) > 6) moved = true;
                if (moved) applyPan(startPan + dx);
            });
            window.addEventListener('pointerup', () => { dragStartX = null; });
            cityHost.addEventListener('wheel', (ev) => {
                if (Math.abs(ev.deltaX) + Math.abs(ev.deltaY) > 0) {
                    applyPan(panX - (ev.deltaX || ev.deltaY) * 0.6);
                }
            }, { passive: true });
        }
        const keepBtn = cityUi.el('Button_keep');
        if (keepBtn) {
            cityUi.click(keepBtn, () => {
                sideBtnsVisible = !sideBtnsVisible;
                setCityMode(true);
                const img = keepBtn.querySelector('[data-n="Image_keep"]');
                if (img) img.style.transform = sideBtnsVisible ? '' : 'scaleX(-1)';
            });
        }
    }
    // Chỉnh vị trí V0 (không chạm viền avatar), gắn nút Mua Vàng (UIGold), Quà VIP (+KC) & Avatar (UIMainHomeTitle.lua)
    if (titleUi) {
        const vipNum = titleUi.el('Text_vip_num');
        if (vipNum) vipNum.style.left = '14px';
        ['Button_coins_add', 'Button_gold_add', 'Image_coins_bg'].forEach(n => {
            const el = titleUi.el(n);
            if (el) titleUi.click(el, () => openGoldBuy());
        });
        const diaAdd = titleUi.el('Button_diamond_add');
        if (diaAdd) titleUi.click(diaAdd, () => openWelfare('vip'));
        const headImg = titleUi.el('Image_head');
        if (headImg) titleUi.click(headImg, () => openHeroes());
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
            // Thêm biểu tượng kiếm rực sáng vào Panel_fight_effect (bản gốc chạy hiệu ứng Spine tại node này trên nền thoi xám ui_mainhome_8)
            const fxSlot = fightBtn.querySelector('[data-n="Panel_fight_effect"]');
            if (fxSlot && !fxSlot.querySelector('.cl-fight-emblem')) {
                const em = document.createElement('div');
                em.className = 'cl-fight-emblem';
                em.style.cssText = 'position:absolute;left:18px;bottom:-32px;width:70px;height:70px;border-radius:50%;'
                    + 'display:flex;align-items:center;justify-content:center;font-size:38px;color:#fff7c2;'
                    + 'background:radial-gradient(circle,#ff9d2e 0%,#d9381e 65%,rgba(140,20,10,0) 100%);'
                    + 'text-shadow:0 2px 6px #450a0a;pointer-events:none';
                em.textContent = '⚔';
                fxSlot.appendChild(em);
            }
            fightBtn.querySelectorAll('[data-n*="red"],[data-n*="point"],[data-n*="icon"]').forEach(n => {
                if (n !== fightBtn) n.classList.add('hvu-hide');
            });
        }
    }
    // nhiệm vụ chính ở Thành Chính (Button_task) + nút cạnh phải dùng icon gốc (TAB_OpenShow loại 1)
    if (cityUi && cityUi.el('Button_task')) cityUi.click('Button_task', () => openTasks());
    addSideButton('Nhiệm vụ', 'common_241.png', 1044, () => openTasks());
    addSideButton('Thư', 'common_238.png', 948, () => openMail());
    addSideButton('Bạn bè', 'common_239.png', 852, () => openFriends());
    addSideButton('Xếp hạng', 'common_237.png', 756, () => openRank());
    addSideButton('Phúc lợi', null, 660, () => openWelfare());
    addSideButton('Cửa Hàng', 'common_195.png', 564, () => openShopCentre());
    addSideButton('Tầm Bảo', 'common_55.png', 468, () => openTreasureScreen());
    setCityMode(true);
    renderTitle();
    setActive('Button_btn_func6');
    document.addEventListener('classic:state', renderTitle);
    setMsg('');
})();
