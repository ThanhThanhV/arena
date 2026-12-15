// Classic — màn chính tái hiện bản gốc HVBV: Thành Chính (UICity) + thanh chức năng (UIMainHome)
// + thông tin người chơi (UIMainHomeTitle). Dữ liệu từ backend Spring; tên/cấp mở nút từ TAB_OpenShow gốc.
// Chưa tái hiện màn nào thì báo; KHÔNG dùng giao diện cũ.

import { hasHvbvUi, mountHvbvScreen } from './engine/csb-ui.js';
import './engine/icon-pack.js';
import { fmtCompact, refreshState, showToast, state } from './core/state.js';
import { openHvbvSkillShop, renderHvbvBag } from './screens/bag.js';
import { openHvbvRuneCompose } from './screens/sigil.js';
import { closeHook, openHook } from './screens/hook.js';
import { closeHeroBag, openHeroBag } from './screens/heroes.js';
import { openSummon } from './screens/summon.js';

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
    await refreshState();
    await renderHvbvBag(bagHooks);
    setActive('Button_btn_func8');
}

// ------------------------------------------------------------------ Ra Trận (UIHook): treo máy + khiêu chiến ải
async function openBattle() {
    bagModal.style.display = 'none';
    closeHeroBag();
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
    try {
        await refreshState();
        await openHeroBag();
        setActive('Button_btn_func7');
    } catch (e) {
        showToast('Không mở được Anh Hùng: ' + e.message, true);
    }
}

function closeOverlays() {
    bagModal.style.display = 'none';
    closeHook();
    closeHeroBag();
    setActive('Button_btn_func6');
}

// ------------------------------------------------------------------ chức năng theo TAB_OpenShow
const ACTIONS = {
    Button_btn_func6: () => closeOverlays(),                       // Thành Chính
    Button_btn_func7: () => openHeroes(),                          // Anh Hùng
    Button_btn_func8: () => openBag(),                             // Túi
    Button_btn_func9: () => openBattle(),                          // Ra Trận
    Button_call: () => openSummon(),                               // Triệu Hồi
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
            const act = ACTIONS[f.btn];
            if (act) act();
            else showToast(`${f.name} (${f.ui}) chưa được tái hiện.`);
        });
    });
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
    renderTitle();
    setActive('Button_btn_func6');
    document.addEventListener('classic:state', renderTitle);
    setMsg('');
})();
