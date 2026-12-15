// Classic — màn chính tái hiện bản gốc HVBV: Thành Chính (UICity) + thanh chức năng (UIMainHome)
// + thông tin người chơi (UIMainHomeTitle). Dữ liệu từ backend Spring; tên/cấp mở nút từ TAB_OpenShow gốc.
// Chưa tái hiện màn nào thì báo; KHÔNG dùng giao diện cũ.

import { hasHvbvUi, mountHvbvScreen, uiTex } from './engine/csb-ui.js';
import './engine/icon-pack.js';
import { fmtCompact, refreshState, showToast, state } from './core/state.js';
import { openHvbvSkillShop, renderHvbvBag } from './screens/bag.js';
import { openHvbvRuneCompose } from './screens/sigil.js';
import { closeHook, openHook } from './screens/hook.js';
import { closeHeroBag, openHeroBag } from './screens/heroes.js';
import { openSummon } from './screens/summon.js';
import { openMail, openShop, openTasks, openWelfare } from './screens/misc.js';
import { openArena } from './screens/arena.js';
import { closeTower, openTower } from './screens/tower.js';
import { closeMagic, openMagic } from './screens/magic.js';
import { closeAdventure, openAdventure } from './screens/adventure.js';
import { closeTreasure, openTreasure } from './screens/treasure.js';
import { closeFactionSummon, openFactionSummon } from './screens/faction-summon.js';
import { closeGuild, openGuild } from './screens/guild.js';

const msgEl = document.getElementById('clMsg');
const bagModal = document.getElementById('inventoryModal');
let functions = [];
let cityUi = null;
let hudUi = null;
let titleUi = null;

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
    bagModal.style.display = 'block';
    closeHook();
    closeHeroBag();
    closeTower();
    closeMagic();
    closeAdventure();
    closeTreasure(); closeFactionSummon(); closeGuild();
    await refreshState();
    await renderHvbvBag(bagHooks);
    setActive('Button_btn_func8');
}

// ------------------------------------------------------------------ Ra Trận (UIHook): treo máy + khiêu chiến ải
async function openBattle() {
    bagModal.style.display = 'none';
    closeHeroBag();
    closeTower();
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
    bagModal.style.display = 'none';
    closeHook();
    closeTower();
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
    closeHook(); closeHeroBag(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon();
    try { await refreshState(); await openTower(); }
    catch (e) { showToast('Không mở được Tháp Vô Tận: ' + e.message, true); }
}

async function openAdventureScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeMagic(); closeTreasure(); closeFactionSummon();
    try { await refreshState(); await openAdventure(); }
    catch (e) { showToast('Không mở được Mạo Hiểm: ' + e.message, true); }
}
async function openTreasureScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeMagic(); closeAdventure(); closeFactionSummon();
    try { await refreshState(); await openTreasure(); }
    catch (e) { showToast('Không mở được Tầm Bảo: ' + e.message, true); }
}

async function openFactionSummonScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeMagic(); closeAdventure(); closeTreasure();
    try { await openFactionSummon(); }
    catch (e) { showToast('Không mở được Triệu Hồi Hệ: ' + e.message, true); }
}
async function openMagicScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeAdventure(); closeTreasure(); closeFactionSummon();
    try { await refreshState(); await openMagic(); }
    catch (e) { showToast('Không mở được Thần Khí: ' + e.message, true); }
}
function closeOverlays() {
    bagModal.style.display = 'none';
    closeHook();
    closeHeroBag();
    closeTower();
    closeMagic();
    closeAdventure();
    closeTreasure(); closeFactionSummon(); closeGuild();
    setActive('Button_btn_func6');
}

async function openGuildScreen() {
    bagModal.style.display = 'none';
    closeHook(); closeHeroBag(); closeTower(); closeMagic(); closeAdventure(); closeTreasure(); closeFactionSummon(); closeGuild();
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
    Button_arena: () => openArena(),                               // Đấu trường
    Button_task: () => openTasks(),                                // Nhiệm vụ
    Button_equip: () => openHvbvRuneCompose(),                      // Đúc (tạm: Hợp Thành Ấn Ký)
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
            const act = ACTIONS[f.btn] || (f.ui === 'UITower' ? openTowerScreen : f.ui === 'UIMagic' ? openMagicScreen : f.ui === 'UIAdventure' ? openAdventureScreen : f.ui === 'UILucky' ? openTreasureScreen : f.ui === 'UIHighCall' ? openFactionSummonScreen : (f.ui === 'UIGuildHall' || f.ui === 'UIGuildHome') ? openGuildScreen : null);
            if (f.ui !== 'UIGuildHall' && f.ui !== 'UIGuildHome') closeGuild();
            if (act) { act(); setActive(f.btn); }
            else showToast(`${f.name} (${f.ui}) chưa được tái hiện.`);
        });
    });
}

/** Nút tròn cạnh phải dưới thanh tiêu đề (kiểu nút chức năng phụ của UIMainHome gốc). */
function addSideButton(label, y, fn) {
    if (!titleUi) return;
    const b = document.createElement('div');
    b.className = 'hvu hvu-btn';
    b.style.cssText = `left:632px;bottom:${y}px;width:76px;height:76px;background:url('${uiTex('icon_uimain_circle_bg.png')}') center/100% 100% no-repeat;`;
    const t = document.createElement('div');
    t.className = 'hvu hvu-text';
    t.style.cssText = 'left:-12px;bottom:-18px;width:100px;height:26px;justify-content:center;font-size:19px;color:#fff;'
        + 'text-shadow:-1px 0 #3a1d00,1px 0 #3a1d00,0 -1px #3a1d00,0 1px #3a1d00';
    t.textContent = label;
    const ic = document.createElement('div');
    ic.className = 'hvu hvu-text';
    ic.style.cssText = 'left:0;bottom:8px;width:76px;height:60px;justify-content:center;font:900 30px system-ui;color:#ffe873;text-shadow:0 0 4px #000';
    ic.textContent = { 'Thư': '✉', 'Phúc lợi': '🎁' }[label] || '✔';
    b.append(ic, t);
    b.onclick = (ev) => { ev.stopPropagation(); fn(); };
    titleUi.root.appendChild(b);
}

// ------------------------------------------------------------------ thông tin người chơi (UIMainHomeTitle)
function renderTitle() {
    if (!titleUi || !state.data) return;
    const p = state.data.profile || {};
    const set = (name, value) => { const el = titleUi.el(name); if (el) titleUi.text(el, value); };
    set('Text_name', p.username || '');
    set('Text_level_num', `Lv.${p.playerLevel || 1}`);
    set('Text_coins_num', fmtCompact(p.gold));
    set('Text_diamond_num', fmtCompact(p.gems));
    set('Text_vip_num', `V${p.vipLevel || 0}`);
    const power = (state.data.heroes || []).reduce((s, h) => s + (h.stats?.combatPower || 0), 0);
    set('Text_power_num', fmtCompact(p.combatPower || power));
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
    // nhiệm vụ chính ở Thành Chính (Button_task) + nút cạnh phải: Nhiệm vụ / Thư (TAB_OpenShow loại 1)
    if (cityUi && cityUi.el('Button_task')) cityUi.click('Button_task', () => openTasks());
    addSideButton('Nhiệm vụ', 1040, () => openTasks());
    addSideButton('Thư', 940, () => openMail());
    addSideButton('Phúc lợi', 840, () => openWelfare());
    renderTitle();
    setActive('Button_btn_func6');
    document.addEventListener('classic:state', renderTitle);
    setMsg('');
})();
