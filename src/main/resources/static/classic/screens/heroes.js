// Classic — Anh Hùng: danh sách tướng (UIMyHeroBag) + màn tướng gốc (UIMyHero) với các trang
// Dưỡng (cấp, chỉ số, kỹ năng), Trang Bị (4 trang bị + 2 Ấn Ký, mặc nhanh), Thiên Phú (3 ô).
// Chọn trang bị: UIMyHeroEquip. Thiên Phú / Ấn Ký dùng các popup gốc đã tái hiện (talent.js, sigil.js).

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen, qualityFrame, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { modelFor } from '../core/hero-map.js';
import { GameApi } from '../core/api.js';
import { findHero, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openHvbvLearnTalent, openHvbvTalentSkillUp, talentSkillIconUrl, talentQuality } from './talent.js';
import { openHvbvRuneList, sigilQuality } from './sigil.js';
import { openHvbvRuneTips } from './bag.js';
import { openOriginalCodex } from './original-codex-skin.js';
import { bindOriginalHeroLock, clearOriginalCanonicalTab, renderOriginalCanonicalTab } from './original-hero-tabs.js';
import { openNativeAdvancePopup, openNativeRebirthPopup, openNativeSkillTips, openNativeSkinPopup } from './original-hero-popups.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { openLine } from './line.js';

const ICON = '/classic-game/res/icon/';
const EQUIP_QUALITY = { GREEN: 1, BLUE: 2, PURPLE: 3, RED: 5, GOLD: 6 };
const RARITY_QUALITY = { R: 2, SR: 3, SSR: 4, UR: 5 };
// Panel_equip_1..4 gốc: kiếm, mũ, áo, giày
const EQUIP_SLOTS = ['WEAPON', 'ACCESSORY', 'ARMOR', 'BOOTS'];
const FACTION_RACE = { SCIENCE: 'common_33.png', MAGIC: 'common_34.png', COMBAT: 'common_35.png', DIVINE: 'common_36.png', DEMON: 'common_37.png', CHAOS: 'common_382.png' };
// Trong UIMyHeroBag.csb: Button_type_4 = Thần Minh/Quang (common_36, HeroRace=4), Button_type_5 = Ác Ma/Ám (common_37, HeroRace=5), Button_type_6 = Tất cả (common_32), Button_type_7 = Hỗn Loạn (common_382)
const RACE_BTN = { Button_type_1: 1, Button_type_2: 2, Button_type_3: 3, Button_type_4: 4, Button_type_5: 5, Button_type_6: 6, Button_type_7: 7 };
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const ORIGINAL_APK_FORMATIONS = [
    { id: 'APK_RING_WIND', sourceId: 1, name: 'Nhẫn Phong', needLevel: 0, icon: 1, background: 7, cells: [1, 3, 5, 6, 8] },
    { id: 'APK_LINH_DU', sourceId: 2, name: 'Linh Du', needLevel: 20, icon: 2, background: 8, cells: [0, 2, 3, 5, 7] },
    { id: 'APK_LUU_TINH', sourceId: 3, name: 'Lưu Tinh', needLevel: 30, icon: 3, background: 9, cells: [0, 1, 2, 4, 7] },
    { id: 'APK_GAI', sourceId: 4, name: 'Gai', needLevel: 40, icon: 4, background: 10, cells: [1, 4, 6, 7, 8] },
    { id: 'APK_THAN_DAO', sourceId: 5, name: 'Thần Đạo', needLevel: 50, icon: 5, background: 11, cells: [0, 2, 4, 6, 8] },
    { id: 'APK_THIEN_KHAI', sourceId: 6, name: 'Thiên Khải', needLevel: 60, icon: 6, background: 12, cells: [1, 3, 4, 5, 7] }
];
const TABS = [
    { btn: 'Button_cultrue', key: 'culture' },
    { btn: 'Button_equip', key: 'equip' },
    { btn: 'Button_star', key: 'star' },
    { btn: 'Button_gift', key: 'gift' },
    { btn: 'Button_treasure', key: 'treasure' },
    { btn: 'Button_next', key: 'next' },
];
const CSS = `
#clHeroes{z-index:3}
#clHeroes .hvu,.hvu-overlay[data-screen="UIMyHero"] .hvu{pointer-events:none}
#clHeroes .hvu-btn,#clHeroes .hvu-list,#clHeroes .hv-cell,#clHeroes .hv-codex-badge,
.hvu-overlay[data-screen="UIMyHero"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHero"] .hvu-list,
.hvu-overlay[data-screen="UIMyHero"] .hv-click,
.hvu-overlay[data-screen="UIMyHero"] .oht-box,
.hvu-overlay[data-screen="UIMyHero"] .oht-box *{pointer-events:auto}
.hv-cell,.hv-click{cursor:pointer}
.hv-cell.hv-locked{filter:grayscale(.82) brightness(.74)}
.hv-codex-badge{position:absolute;left:50%;bottom:2px;transform:translateX(-50%);z-index:5;padding:1px 6px;border-radius:999px;
  border:1px solid #fff0a8;background:linear-gradient(#f5c84c,#b57414);color:#2b1502;font:900 11px/1.25 'HVBV-UTM',sans-serif;
  white-space:nowrap;cursor:pointer;box-shadow:0 2px 6px rgba(0,0,0,.55)}
.hv-codex-claimed{position:absolute;right:4px;bottom:4px;z-index:4;padding:1px 5px;border-radius:6px;
  background:rgba(20,90,45,.88);border:1px solid #6ee7b7;color:#d1fae5;font:800 10px/1.2 'HVBV-UTM',sans-serif}
.hv-tab-on{filter:brightness(1.25) drop-shadow(0 0 8px #ffd36b)}
.hv-stat{font-weight:700}`;

function ensureCss() {
    if (document.getElementById('hv-heroes-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-heroes-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const modelId = (h) => h.modelId || modelFor(h.templateCode, h.role).replace('sanim_', '');
const heroIdOf = (h) => Math.floor(Number(modelId(h)) / 10);
export const heroHeadUrl = (h) => `${ICON}HeroHead/herohead_${modelId(h)}.png`;
const heroDrawUrl = (h) => `${ICON}HeroDraw/herodraw_${modelId(h)}.png`;
const skillIconUrl = (h, k) => `${ICON}Skill/skill_${heroIdOf(h)}${k}1.png`;
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };

function sortedHeroes() {
    return [...(state.data?.heroes || [])].sort((a, b) => (b.deployedInFormation - a.deployedInFormation)
        || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0)));
}

function setStars(ui, panel, n, prefix = 'Image_star_') {
    if (!panel) return;
    for (let i = 1; i <= 5; i++) {
        const s = panel.querySelector(`[data-n="${prefix}${i}"]`);
        if (s) s.classList.toggle('hvu-hide', i > Math.min(5, n));
    }
}

// ------------------------------------------------------------------ danh sách tướng (UIMyHeroBag)
let bag = null;
let originalHeroes = null;
let originalCatalogPromise = null;
let originalCodex = null;
let originalDetail = null;
let originalFormation = null;
let formationScreen = null;

async function loadOriginalHeroCatalog(force = false) {
    if (force) {
        originalHeroes = null;
        originalCatalogPromise = null;
    }
    if (originalHeroes) return originalHeroes;
    if (!originalCatalogPromise) {
        originalCatalogPromise = Promise.all([
            GameApi.getOriginalHeroCollection(),
            GameApi.getOriginalHeroFormation()
        ]).then(([data, formation]) => {
            originalFormation = formation;
            const deployedIds = new Set((formation.slots || []).map(slot => Number(slot.originalHeroInstanceId)).filter(Number.isSafeInteger));
                if (!Array.isArray(data.heroes) || data.totalHeroes !== 97) throw new Error('Danh sách sở hữu tướng gốc không hợp lệ');
                // Collection API trả về nguồn catalog + trạng thái sở hữu theo originalHeroId.
                // Không đọc/mapping templateCode của 19 tướng prototype.
                originalHeroes = data.heroes.map(entry => {
                    const instances = (entry.instances || [])
                        .map(instance => {
                            const instanceId = Number(instance.instanceId ?? instance.id);
                            return {
                                instanceId,
                                level: Number(instance.level || 1),
                                stars: Number(instance.stars || entry.source?.initialStar || 1),
                                breakthroughLevel: Number(instance.breakthroughLevel || 0),
                                selectedModelId: instance.selectedModelId || null,
                                deployedInFormation: deployedIds.has(instanceId),
                            };
                        })
                        .filter(instance => Number.isSafeInteger(instance.instanceId) && instance.instanceId > 0);
                    return {
                        ...entry.source,
                        originalHeroId: entry.originalHeroId,
                        owned: entry.owned || instances.length > 0,
                        instances,
                        deployedInFormation: instances.some(instance => instance.deployedInFormation)
                    };
                });
                return originalHeroes;
            })
            .catch(error => { originalCatalogPromise = null; throw error; });
    }
    return originalCatalogPromise;
}

document.addEventListener('classic:original-heroes-changed', () => {
    originalHeroes = null;
    originalCatalogPromise = null;
    if (bag && bag.host.style.display !== 'none') {
        loadOriginalHeroCatalog(true).then(() => renderBag()).catch(() => {});
    }
});

function getOwnedBagInstances(filterRace = 6) {
    const playableHeroes = (originalHeroes || []).filter(h => h.playable === true);
    const items = [];
    for (const h of playableHeroes) {
        if (!h.owned || !Array.isArray(h.instances) || !h.instances.length) continue;
        for (const inst of h.instances) {
            items.push({
                ...h,
                instanceId: inst.instanceId,
                level: inst.level,
                stars: inst.stars,
                breakthroughLevel: inst.breakthroughLevel,
                selectedModelId: inst.selectedModelId,
                deployedInFormation: inst.deployedInFormation,
            });
        }
    }
    items.sort((a, b) =>
        (Number(b.deployedInFormation) - Number(a.deployedInFormation))
        || (Number(b.stars || 0) - Number(a.stars || 0))
        || (Number(b.level || 0) - Number(a.level || 0))
        || (Number(b.breakthroughLevel || 0) - Number(a.breakthroughLevel || 0))
        || (Number(a.sequence || 0) - Number(b.sequence || 0))
        || (Number(a.id) - Number(b.id))
        || (Number(a.instanceId) - Number(b.instanceId))
    );
    return filterRace === 6 ? items : items.filter(h => Number(h.race) === filterRace);
}

export async function openHeroBag() {
    ensureCss();
    try { await loadOriginalHeroCatalog(true); }
    catch (e) { showToast(e.message || 'Không tải được danh sách tướng gốc', true); return; }
    if (!bag) {
        const host = document.createElement('div');
        host.id = 'clHeroes';
        host.className = 'cl-layer';
        document.getElementById('classicRoot').appendChild(host);
        const ui = await mountHvbvScreen('UIMyHeroBag', host);
        bag = { host, ui, page: 'heroes', filter: 6 };
        ['Panel_sacristy', 'ListView_page2', 'Image_back5', 'Button_fashion', 'Button_library', 'Button_refer', 'Button_favor', 'Button_diamond_add',
            'Panel_help', 'Panel_dueldisk_unlock', 'Panel_dueldisk', 'Button_main', 'Button_add', 'Button_left_0', 'Button_right_0',
            'Button_chip', 'Button_help', 'Button_other', 'Button_explain'].forEach(n => ui.hide(n));
        ui.all('Image_diamond').forEach(el => ui.hide(el));
        ui.all('Text_rank').forEach(el => { el.textContent = ''; ui.hide(el); });
        const diamBg = ui.el('Image_diamond_bg');
        if (diamBg) { diamBg.style.width = '240px'; diamBg.style.left = '24px'; }
        const diamTxt = ui.el('Text_diamond_num');
        if (diamTxt) { diamTxt.style.left = '12px'; diamTxt.style.width = '220px'; diamTxt.style.justifyContent = 'center'; diamTxt.style.fontSize = '20px'; }
        ui.show('Button_form');
        ui.click('Button_form', () => {
            if (bag.page === 'library') {
                openOriginalCodex().then(() => {
                    GameApi.getOriginalHeroCodex().then(c => { originalCodex = c; if (bag.page === 'library') renderBag(); }).catch(() => {});
                }).catch(error => showToast(error.message || 'Không mở được Thư Viện', true));
                return;
            }
            openLine({
                onSaved: async () => {
                    originalHeroes = null;
                    originalCatalogPromise = null;
                    await loadOriginalHeroCatalog();
                    renderBag();
                }
            }).catch(error => showToast(error.message || 'Không mở được Bày Trận', true));
        });
        // 2 thẻ gốc trên ListView_wide của UIMyHeroBag: Button_equip (Anh Hùng) & Button_item (Thư Viện / Đồ Giám)
        const syncTopTabs = () => {
            const heroTab = ui.el('Button_equip');
            const libTab = ui.el('Button_item');
            if (heroTab) {
                const on = bag.page === 'heroes';
                heroTab.style.backgroundImage = `url('${uiTex(on ? 'common_39.png' : 'common_40.png')}')`;
                const t = heroTab.querySelector('[data-n="Text_equip"]') || heroTab.querySelector('.hvu-text');
                if (t) { t.textContent = 'Anh Hùng'; t.style.color = on ? '#ffe873' : '#e5dec8'; t.style.whiteSpace = 'nowrap'; t.style.width = 'auto'; }
            }
            if (libTab) {
                ui.show('Button_item');
                const on = bag.page === 'library';
                libTab.style.backgroundImage = `url('${uiTex(on ? 'common_39.png' : 'common_40.png')}')`;
                const t = libTab.querySelector('[data-n="Text_item"]') || libTab.querySelector('.hvu-text');
                if (t) { t.textContent = 'Thư Viện'; t.style.color = on ? '#ffe873' : '#e5dec8'; t.style.whiteSpace = 'nowrap'; t.style.width = 'auto'; }
            }
        };
        bag.syncTopTabs = syncTopTabs;
        ui.click('Button_equip', () => {
            if (bag.page === 'heroes') return;
            bag.page = 'heroes';
            syncTopTabs();
            renderBag();
        });
        ui.click('Button_item', async () => {
            bag.page = 'library';
            syncTopTabs();
            try { originalCodex = await GameApi.getOriginalHeroCodex(); } catch { /* dùng dữ liệu catalog làm nền */ }
            renderBag();
        });
        syncTopTabs();
        // lọc theo 7 hệ HeroRace trong TAB_Hero gốc
        bag.filter = 6; // Button_type_6 trong game gốc là Tất cả
        Object.entries(RACE_BTN).forEach(([btn, race]) => ui.click(btn, () => { bag.filter = race; renderBag(); }));
        ui.show('Button_type_7');
        document.addEventListener('classic:state', () => { if (bag && bag.host.style.display !== 'none') renderBag(); });
    }
    bag.host.style.display = '';
    if (bag.syncTopTabs) bag.syncTopTabs();
    renderBag();
}

export function closeHeroBag() {
    if (originalDetail) originalDetail.close();
    if (bag) bag.host.style.display = 'none';
}

function heroCell(ui, h) {
    const row = ui.clone('Panel_heroitem');
    if (!row) return null;
    const el = row.root;
    el.classList.remove('hvu-hide');
    el.classList.add('hv-cell');
    setBg(row.el('Image_bg'), qualityFrame(RARITY_QUALITY[h.rarity] ?? 3));
    setBg(row.el('Image_icon'), heroHeadUrl(h));
    setBg(row.el('Image_race_type'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    row.text('Text_lv', String(h.level));
    row.hide('Image_rank');
    row.hide('Panel_star_high');
    setStars(row, row.el('Panel_star'), h.stars);
    row.show('Image_line', !!h.deployedInFormation);
    el.title = `${h.name} • Lv.${h.level} • ${h.stars}★ • Lực chiến ${fmt(h.stats?.combatPower)}`;
    return el;
}

function renderBag() {
    const { ui } = bag;
    const list = ui.el('ListView_page1');
    if (!list) return;
    const keep = list.scrollTop;
    list.innerHTML = '';
    // Catalog có 97 entry nguồn, nhưng chỉ 95 entry là tướng người chơi có thể sở hữu.
    // Placeholder (12408) và NPC Boss Guild (52512) không được xuất hiện như tướng có thể chọn.
    const playableHeroes = (originalHeroes || []).filter(h => h.playable === true);
    const isLibrary = bag.page === 'library';
    const codexById = new Map((originalCodex?.entries || []).map(e => [Number(e.originalHeroId), e]));
    const allOwnedInstances = isLibrary ? [] : getOwnedBagInstances(6);
    const heroes = isLibrary
        ? [...playableHeroes].sort((a, b) => {
            const ca = codexById.get(Number(a.id));
            const cb = codexById.get(Number(b.id));
            const claimA = (ca?.unlocked && !ca?.claimed) ? 0 : (a.owned ? 1 : 2);
            const claimB = (cb?.unlocked && !cb?.claimed) ? 0 : (b.owned ? 1 : 2);
            if (claimA !== claimB) return claimA - claimB;
            return (Number(a.sequence || 0) - Number(b.sequence || 0)) || (a.id - b.id);
        }).filter(h => bag.filter === 6 || Number(h.race) === bag.filter)
        : (bag.filter === 6 ? allOwnedInstances : allOwnedInstances.filter(h => Number(h.race) === bag.filter));

    Object.entries(RACE_BTN).forEach(([btn, race]) => {
        const b = ui.el(btn);
        if (b) b.style.filter = bag.filter && bag.filter !== race ? 'grayscale(1) brightness(.7)' : '';
    });

    heroes.forEach(h => {
        const el = originalHeroCell(ui, h, isLibrary);
        if (!el) return;
        if (isLibrary) {
            const entry = codexById.get(Number(h.id));
            const unlocked = entry ? !!entry.unlocked : !!h.owned;
            el.classList.toggle('hv-locked', !unlocked);
            if (entry?.unlocked && !entry?.claimed) {
                const badge = document.createElement('button');
                badge.type = 'button';
                badge.className = 'hv-codex-badge';
                badge.textContent = `+${entry.rewardGems}💎`;
                badge.title = `Nhận thưởng Đồ Giám +${entry.rewardGems} Kim Cương`;
                badge.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const r = await GameApi.claimOriginalHeroCodex(h.id);
                            showToast(`Thư Viện [${r.heroName}]: +${r.gemsAwarded} Kim Cương!`);
                            originalCodex = await GameApi.getOriginalHeroCodex();
                            await refreshState();
                            renderBag();
                        } catch (err) {
                            showToast(err.message || 'Không nhận được thưởng Thư Viện', true);
                        }
                    });
                };
                el.appendChild(badge);
            } else if (entry?.claimed) {
                const ok = document.createElement('span');
                ok.className = 'hv-codex-claimed';
                ok.textContent = '✓';
                el.appendChild(ok);
            }
        }
        el.onclick = (ev) => {
            ev.stopPropagation();
            openOriginalHeroDetail(h, isLibrary ? null : h.instanceId)
                .catch(error => showToast(error.message || 'Không mở được hồ sơ tướng', true));
        };
        list.appendChild(el);
    });
    list.scrollTop = keep;
    const ownedTotal = playableHeroes.filter(h => h.owned).length;
    if (isLibrary) {
        const unlockedCount = originalCodex?.unlockedCount ?? ownedTotal;
        const claimable = originalCodex?.claimableGems ?? 0;
        ui.text('Text_diamond_num', `Thư viện ${unlockedCount}/${playableHeroes.length}` + (claimable > 0 ? ` • +${claimable}💎` : ''));
    } else {
        ui.text('Text_diamond_num', bag.filter === 6
            ? `Túi: ${allOwnedInstances.length}/500`
            : `Túi: ${heroes.length}/${allOwnedInstances.length}`);
    }
}

async function openOriginalFormationSelector(selectedPattern, playerLevel, onChoose) {
    const picker = await openHvbvScreen('UILineArray', { touchClose: false });
    const list = picker.el('ListView_array');
    if (!list) {
        picker.close();
        throw new Error('Bố cục UILineArray gốc thiếu ListView_array');
    }
    picker.hide('Panel_array');
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'column';
    list.style.gap = '8px';
    let selected = ORIGINAL_APK_FORMATIONS.find(item => item.id === selectedPattern) || ORIGINAL_APK_FORMATIONS[0];
    const refreshSelection = () => {
        list.querySelectorAll('[data-original-formation]').forEach(node => {
            const active = node.dataset.originalFormation === selected.id;
            const select = node.querySelector('[data-n="Image_select"]');
            const current = node.querySelector('[data-n="Image_now_select"]');
            if (select) select.classList.toggle('hvu-hide', !active);
            if (current) current.classList.toggle('hvu-hide', !active);
        });
    };
    ORIGINAL_APK_FORMATIONS.forEach(item => {
        const row = picker.clone('Panel_array');
        if (!row) return;
        row.root.classList.remove('hvu-hide');
        row.root.dataset.originalFormation = item.id;
        row.root.style.position = 'relative';
        row.root.style.left = 'auto';
        row.root.style.right = 'auto';
        row.root.style.top = 'auto';
        row.root.style.bottom = 'auto';
        row.root.style.flex = '0 0 auto';
        row.root.style.width = '100%';
        row.root.style.cursor = 'pointer';
        setBg(row.el('Image_array_show'), uiTex(`ui_linearray_${item.icon}.png`));
        setBg(row.el('Image_array_bg'), uiTex(`ui_linearray_${item.background}.png`));
        row.text('Text_line_name', item.name);
        row.show('Image_select', item.id === selected.id);
        row.show('Image_now_select', item.id === selected.id);
        row.show('Image_lock', playerLevel < item.needLevel);
        row.text('Text_lock', item.needLevel > 0 ? `Mở ở cấp ${item.needLevel}` : '');
        row.root.title = item.needLevel > 0 ? `${item.name} • mở ở cấp ${item.needLevel}` : item.name;
        row.root.onclick = () => {
            if (playerLevel < item.needLevel) {
                showToast(`Trận pháp ${item.name} mở ở cấp ${item.needLevel}.`, true);
                return;
            }
            selected = item;
            refreshSelection();
        };
        list.appendChild(row.root);
    });
    picker.click('Button_Sure', () => {
        if (playerLevel < selected.needLevel) {
            showToast(`Trận pháp ${selected.name} mở ở cấp ${selected.needLevel}.`, true);
            return;
        }
        picker.close();
        onChoose(selected);
    });
    picker.click('Panel_touch', () => picker.close());
}

async function openOriginalFormation() {
    if (formationScreen) formationScreen.close();
    const owned = (originalHeroes || []).filter(hero => hero.playable === true && hero.owned)
        .flatMap(hero => (hero.instances || []).map(instance => ({ hero, instanceId: instance.instanceId })));
    if (!owned.length) {
        showToast('Chưa có tướng gốc sở hữu. Hãy nhận phần thưởng hướng dẫn đầu tiên.', true);
        return;
    }

    const ui = await openHvbvScreen('UILine', { touchClose: false });
    formationScreen = ui;
    const formation = await GameApi.getOriginalHeroFormation();
    let pattern = formation.pattern || 'APK_RING_WIND';
    let activeFormation = ORIGINAL_APK_FORMATIONS.find(item => item.id === pattern) || ORIGINAL_APK_FORMATIONS[0];
    pattern = activeFormation.id;
    const slots = Array(5).fill(null);
    (formation.slots || []).forEach(slot => {
        if (slot.slotIndex >= 0 && slot.slotIndex < slots.length) slots[slot.slotIndex] = slot.originalHeroInstanceId || null;
    });
    let activeSlot = slots.findIndex(value => value == null);
    if (activeSlot < 0) activeSlot = 0;
    let activeCells = activeFormation.cells;

    ['Button_skip', 'Button_buff', 'Button_battle', 'Button_one', 'Button_more',
        'Panel_sort', 'Panel_change', 'Panel_enemy_support_duel'].forEach(name => ui.hide(name));
    ui.show('Button_formation');
    ui.click('Button_formation', () => openOriginalFormationSelector(pattern, formation.playerLevel || 1, selected => {
        activeFormation = selected;
        pattern = selected.id;
        activeCells = selected.cells;
        ui.text('Text_formation', selected.name);
        setBg(ui.el('Image_formation'), uiTex(`ui_linearray_${selected.icon}.png`));
        setBg(ui.el('Image_formation_1'), uiTex(`ui_linearray_${selected.icon}.png`));
        setBg(ui.el('Button_formation'), uiTex(`ui_lineshow_${selected.background}.png`));
        renderSlots();
    }));
    ui.text('Text_challenge', 'Lưu đội hình');
    ui.show('Button_challenge');
    ui.click('Button_back', () => { ui.close(); if (formationScreen === ui) formationScreen = null; });

    const list = ui.el('ListView_hero');
    if (!list) throw new Error('Bố cục UILine gốc thiếu ListView_hero');
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexWrap = 'wrap';
    list.style.alignContent = 'flex-start';
    list.style.gap = '8px';

    const renderSlots = () => {
        for (let cell = 0; cell < 9; cell++) {
            const panel = ui.el(`Panel_hero_${cell + 1}`);
            if (!panel) continue;
            const slotIndex = activeCells.indexOf(cell);
            panel.style.opacity = slotIndex < 0 ? '.28' : '1';
            panel.style.outline = slotIndex === activeSlot ? '3px solid #ffe873' : '';
            panel.style.cursor = slotIndex < 0 ? 'default' : 'pointer';
            let layer = panel.querySelector(':scope > .original-formation-hero');
            if (!layer) {
                layer = document.createElement('div');
                layer.className = 'original-formation-hero';
                layer.style.cssText = 'position:absolute;inset:4px;background-size:contain;background-position:center;background-repeat:no-repeat;pointer-events:none;display:flex;align-items:end;justify-content:center;';
                panel.appendChild(layer);
            }
            const instanceId = slotIndex >= 0 ? slots[slotIndex] : null;
            const entry = owned.find(item => item.instanceId === instanceId);
            layer.style.backgroundImage = entry ? `url('${heroHeadUrl(entry.hero)}')` : 'none';
            layer.textContent = entry ? '' : (slotIndex >= 0 ? '＋' : '');
            layer.style.color = '#ffe873';
            panel.onclick = () => { if (slotIndex >= 0) { activeSlot = slotIndex; renderSlots(); } };
            panel.title = slotIndex < 0 ? 'Ô không thuộc trận pháp này' : entry ? entry.hero.name : `Chọn tướng cho vị trí ${slotIndex + 1}`;
        }
    };
    const renderOwned = () => {
        list.innerHTML = '';
        owned.forEach(({ hero, instanceId }) => {
            const card = document.createElement('button');
            card.type = 'button';
            card.className = 'hvu';
            card.style.cssText = 'position:relative!important;left:auto!important;bottom:auto!important;width:108px;height:132px;flex:0 0 108px;border:1px solid #b78c42;border-radius:6px;background:linear-gradient(180deg,#40301d,#171018);color:#fff;cursor:pointer;padding:4px;font-family:inherit;';
            const icon = document.createElement('div');
            icon.style.cssText = `height:88px;background:url('${heroHeadUrl(hero)}') center/contain no-repeat;`;
            const label = document.createElement('div');
            label.textContent = hero.originalName || hero.name || `#${hero.id}`;
            label.style.cssText = 'font-size:14px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;';
            card.append(icon, label);
            card.title = `${label.textContent} • instance #${instanceId}`;
            card.onclick = () => {
                slots[activeSlot] = instanceId;
                activeSlot = (activeSlot + 1) % 5;
                renderSlots();
            };
            list.appendChild(card);
        });
    };
    const save = async () => {
        if (!slots.some(value => value != null)) {
            showToast('Đội hình phải có ít nhất một tướng.', true);
            return;
        }
        try {
            const saved = await GameApi.updateOriginalHeroFormation({
                pattern,
                slots: slots.map((originalHeroInstanceId, slotIndex) => ({ slotIndex, originalHeroInstanceId }))
            });
            originalFormation = saved;
            originalCatalogPromise = null;
            originalHeroes = null;
            await loadOriginalHeroCatalog();
            renderBag();
            showToast('Đã lưu đội hình tướng gốc.');
            ui.close();
            if (formationScreen === ui) formationScreen = null;
        } catch (error) {
            showToast(error.message || 'Không lưu được đội hình', true);
        }
    };
    ui.click('Button_challenge', save);
    renderSlots();
    renderOwned();
}

function originalHeroCell(ui, h, isLibrary = false) {
    // Dùng đúng Panel_heroitem được dựng từ CSB UIMyHeroBag; không tự tạo card HTML/CSS.
    const row = ui.clone('Panel_heroitem');
    if (!row) return null;
    const el = row.root;
    el.classList.remove('hvu-hide');
    el.classList.add('hv-cell');
    const isInstance = !isLibrary && Number.isSafeInteger(h.instanceId) && h.instanceId > 0;
    const stars = isInstance ? Number(h.stars || h.initialStar || 1) : Number(h.initialStar || 1);
    const quality = stars >= 10 ? 6 : stars >= 6 ? 5 : Math.max(2, Math.min(6, Math.ceil(Number(h.quality || stars * 2) / 2)));
    setBg(row.el('Image_bg'), qualityFrame(quality));
    const headSrc = (isInstance && h.selectedModelId)
        ? `${ICON}HeroHead/herohead_${h.selectedModelId}.png`
        : (h.headAvailable ? heroHeadUrl(h) : (h.drawAvailable ? heroDrawUrl(h) : ''));
    setBg(row.el('Image_icon'), headSrc);
    setBg(row.el('Image_race_type'), uiTex(RACE_ICONS[h.race] || 'common_33.png'));
    row.hide('Image_rank');
    row.show('Image_line', !!h.deployedInFormation);
    if (isInstance) {
        row.show('Text_lv', true);
        row.text('Text_lv', String(h.level || 1));
    } else {
        row.hide('Text_lv');
    }
    const lock = row.el('Image_lock_0');
    if (lock) lock.classList.toggle('hvu-hide', !!h.owned);
    starPanels(row, 'Panel_star', 'Panel_star_high', stars);
    el.title = isInstance
        ? `${h.originalName || h.name || 'Tướng'} • Lv.${h.level || 1} • ${stars}★ • ${h.raceName || ''} • #${h.instanceId}`
        : `${h.originalName || h.name || 'Tướng'} • ${h.owned ? 'Đã sở hữu' : 'Chưa sở hữu'} • ${h.raceName || ''} • ${h.typeName || ''} • ID ${h.id}`;
    return el;
}

const ORIGINAL_PANELS = {
    culture: 'Panel_use_1', equip: 'Panel_use_2', gift: 'Panel_use_3',
    star: 'Panel_use_4', treasure: 'Panel_treasure', next: 'Panel_next',
};
const ORIGINAL_BOTTOM = {
    culture: ['Panel_money', 'Button_lv_up'],
    equip: ['Button_equip_up'],
    gift: ['Button_previewing', 'Button_skillshop'],
    star: ['Panel_star_money', 'Button_star_lv_up'],
    treasure: ['Button_tre_list', 'Button_tre_get'],
    next: ['Panel_next_btn'],
};
const ORIGINAL_ALL_BOTTOM = ['Panel_money', 'Button_lv_up', 'Button_equip_up', 'Button_previewing',
    'Button_skillshop', 'Panel_star_money', 'Button_star_lv_up', 'Button_star_lv_cost',
    'Button_goto_star', 'Image_level_over', 'Button_tre_list', 'Button_tre_get', 'Button_tre_shop', 'Panel_next_btn'];


function setOriginalTab(ui, tab) {
    Object.entries(ORIGINAL_PANELS).forEach(([key, name]) =>
        ui.all(name).forEach(panel => ui.show(panel, key === tab)));
    ORIGINAL_ALL_BOTTOM.forEach(name =>
        ui.all(name).forEach(el => ui.show(el, (ORIGINAL_BOTTOM[tab] || []).includes(name))));
    TABS.forEach(({ btn, key }) => {
        const button = ui.el(btn);
        if (button) button.classList.toggle('hv-tab-on', key === tab);
    });
}

function showOriginalTabMessage(_ui, message) {
    const current = originalDetail;
    if (!current || !message || current.lastTabMessage === message) return;
    current.lastTabMessage = message;
    showToast(message);
}

function resolveOriginalSkillText(skill, sourceData, skillLevel) {
    const groups = [...(sourceData?.skills || []), ...(sourceData?.extraSkills || [])];
    const group = groups.find(item => Number(item.groupId) === Number(skill.groupId));
    const row = group?.levels?.find(item => Number(item.values?.[4]) === Number(skillLevel))
        || group?.levels?.[0];
    return {
        name: row?.values?.[18] || skill.name || 'Kỹ năng',
        description: row?.values?.[14] || skill.description || 'Chưa có mô tả'
    };
}

let heroExpTablePromise = null;
function loadHeroExpTable() {
    if (!heroExpTablePromise) {
        heroExpTablePromise = fetch('/classic/data/original-hero-progression.json')
            .then(r => r.ok ? r.json() : null)
            .then(d => {
                const map = new Map();
                (d?.heroExpLevels || []).forEach(row => {
                    const v = row?.values;
                    if (Array.isArray(v) && v.length >= 3) {
                        const gold = (v[2] || []).filter(c => Array.isArray(c) && Number(c[0]) === 8001).reduce((s, c) => s + Number(c[1] || 0), 0);
                        map.set(Number(v[0]), { exp: Number(v[1] || 0), gold });
                    }
                });
                return map;
            })
            .catch(() => new Map());
    }
    return heroExpTablePromise;
}

function renderOriginalCulture(ui, hero, progression, owned, loading = false, progressionError = null, sourceData = null, expTable = null) {
    // Chỉ dùng tiến trình APK trả về theo originalHeroId/instanceId.
    const maxLevel = progression?.maxLevel ?? hero.maxLevel ?? '—';
    const level = progression?.currentLevel;
    const currentBreakthrough = progression?.currentBreakthrough;
    const cs = progression?.computedStats;
    const attributes = progression?.attributes || {};
    const initAttrs = new Map((sourceData?.source?.u_InitialAttribute || []).filter(p => Array.isArray(p) && p.length >= 2).map(p => [Number(p[0]), Number(p[1])]));
    ui.text('Text_culture_power', cs?.combatPower != null ? fmt(cs.combatPower) : '—');
    ui.text('Text_culture_level', progression
        ? `Cấp: ${level}/${maxLevel}`
        : !owned ? 'Thư Viện (Chưa sở hữu)'
            : loading ? 'Đang tải tiến trình gốc…'
                : progressionError ? 'Chưa có dữ liệu tiến trình APK'
                    : 'Chưa có dữ liệu tiến trình');
    const hpVal = cs?.hp ?? attributes['HP'] ?? initAttrs.get(2);
    const atkVal = cs?.atk ?? attributes['Công'] ?? initAttrs.get(3);
    const defVal = cs?.def ?? attributes['Thủ'] ?? initAttrs.get(4);
    const spdVal = cs?.spd ?? attributes['Tốc Độ'] ?? initAttrs.get(5);
    ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', hpVal == null ? '—' : fmt(hpVal));
    ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', atkVal == null ? '—' : fmt(atkVal));
    ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', defVal == null ? '—' : fmt(defVal));
    ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', spdVal == null ? '—' : fmt(spdVal));
    ui.text('Text_advanced_des', 'Bậc:');
    for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= Number(currentBreakthrough || 0));

    const skills = [...(hero.skills || []), ...(hero.extraSkills || [])].slice(0, 4);
    for (let i = 1; i <= 4; i++) {
        const box = ui.el(`Image_skill_bg_${i}`);
        const skill = skills[i - 1];
        if (!box) continue;
        if (!skill) { box.classList.add('hvu-hide'); continue; }
        box.classList.remove('hvu-hide');
        box.classList.add('hv-click');
        const icon = box.querySelector('[data-n="Image_skill_icon"]');
        if (icon) setBg(icon, skill.iconAvailable && skill.icon ? `${ICON}Skill/skill_${skill.icon}.png` : '');
        const levelEl = box.querySelector('[data-n="Text_skill_lv"]');
        const skillLevel = skill.groupId != null ? (progression?.skillLevels?.[skill.groupId] ?? 1) : 1;
        const skillText = resolveOriginalSkillText(skill, sourceData, skillLevel);
        const groups = [...(sourceData?.skills || []), ...(sourceData?.extraSkills || [])];
        const grp = groups.find(item => Number(item.groupId) === Number(skill.groupId));
        const skillRow = grp?.levels?.find(item => Number(item.values?.[4]) === Number(skillLevel)) || grp?.levels?.[0] || null;
        if (levelEl) levelEl.textContent = progression ? String(skillLevel) : '';
        box.title = `${skillText.name}${skillText.description ? ' — ' + skillText.description : ''}`;
        box.onclick = (ev) => { ev.stopPropagation(); openNativeSkillTips(skill, skillLevel, skillRow); };
    }
    // Chi phí gốc trên Panel_money + nút Tăng cấp / Đột phá chuẩn UIMyHero
    const canLevelUp = owned && !!progression && Number(level) < Number(maxLevel);
    const starLevelCap = Number(progression?.starModel?.maxLevel || 0);
    const canBreakthrough = owned && !!progression
        && Number(level) >= Number(maxLevel)
        && Number(level) < starLevelCap
        && Number(progression.availableBreakthroughLevels || 0) > Number(currentBreakthrough || 0) + 1;
    const showAction = canLevelUp || canBreakthrough;
    ui.show('Button_lv_up', showAction);
    ui.show('Panel_money', showAction);
    ui.show('Image_lv_max', owned && !!progression && !showAction);
    if (showAction) {
        const p = state.data?.profile || {};
        const icE = ui.el('Image_heroexp');
        const icG = ui.el('Image_coins');
        if (icG) { icG.style.backgroundImage = ''; icG.innerHTML = packIcon('cur:GOLD', 60) || ''; }
        if (canBreakthrough && !canLevelUp) {
            const req = progression?.currentBreakthroughData?.requiredItems || [];
            const stones = req.filter(x => Array.isArray(x) && Number(x[0]) === 1001).reduce((s, x) => s + Number(x[1] || 0), 0);
            const gold = req.filter(x => Array.isArray(x) && Number(x[0]) === 8001).reduce((s, x) => s + Number(x[1] || 0), 0);
            if (icE) { icE.style.backgroundImage = ''; icE.innerHTML = packIcon('cur:STONES', 60) || ''; }
            ui.text('Text_heroexp_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(stones)}`);
            ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(gold)}`);
            ui.text('Text_lv_up', 'Đột phá');
        } else {
            const row = expTable?.get(Number(level || 1)) || { exp: 0, gold: 0 };
            if (icE) { icE.style.backgroundImage = ''; icE.innerHTML = packIcon('cur:EXP', 60) || ''; }
            ui.text('Text_heroexp_num', `${fmtCompact(p.heroExp)}/${fmtCompact(row.exp)}`);
            ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(row.gold)}`);
            ui.text('Text_lv_up', 'Lên cấp');
        }
    }
}

function hideOriginalHeroActions(ui, keepLevelUp = false) {
    ['Button_equip_up', 'Button_previewing', 'Button_skillshop',
        'Button_star_lv_up', 'Button_tre_list', 'Button_tre_get', 'Panel_money', 'Panel_star_money']
        .forEach(name => ui.hide(name));
    if (!keepLevelUp) ui.hide('Button_lv_up');
}

function renderOriginalCatalogCulture(ui, hero) {
    hideOriginalHeroActions(ui);
    ui.text('Text_culture_power', '—');
    ui.text('Text_culture_level', hero.owned ? 'Đang tải bản thể…' : 'Chưa sở hữu');
    ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', '—');
    ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', '—');
    ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', '—');
    ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', '—');
    const skills = [...(hero.skills || []), ...(hero.extraSkills || [])].slice(0, 4);
    for (let i = 1; i <= 4; i++) {
        const box = ui.el(`Image_skill_bg_${i}`);
        const skill = skills[i - 1];
        if (!box) continue;
        if (!skill) { box.classList.add('hvu-hide'); continue; }
        box.classList.remove('hvu-hide');
        const icon = box.querySelector('[data-n="Image_skill_icon"]');
        if (icon) setBg(icon, skill.iconAvailable && skill.icon ? `${ICON}Skill/skill_${skill.icon}.png` : '');
        const level = box.querySelector('[data-n="Text_skill_lv"]');
        if (level) level.textContent = skill.groupId != null ? '1' : '';
        box.title = `${skill.name || 'Kỹ năng'}${skill.description ? ' — ' + skill.description : ''}`;
        box.onclick = (ev) => { ev.stopPropagation(); showToast(`${skill.name || 'Kỹ năng'}: ${skill.description || 'Chưa có mô tả'}`); };
    }
}


function renderOriginalDetail() {
    const current = originalDetail;
    if (!current || current.closed) return;
    const { ui, hero, tab } = current;
    setOriginalTab(ui, tab);

    const instanceId = current.instanceId;
    const owned = Number.isSafeInteger(instanceId) && instanceId > 0;
    bindOriginalHeroLock(ui, instanceId);
    const curStars = current.progression?.currentStars || hero.initialStar || 1;
    starPanels(ui, 'Panel_main_star', 'Panel_main_star_high', curStars);

    if (tab === 'culture') {
        clearOriginalCanonicalTab(ui);
        renderOriginalCulture(ui, hero, current.progression, owned,
            current.progressionLoading, current.progressionError, current.sourceData, current.expTable);
        return;
    }

    if (!owned) {
        hideOriginalHeroActions(ui);
        clearOriginalCanonicalTab(ui);
        showOriginalTabMessage(ui, 'Tướng chưa có bản thể sở hữu. Chức năng phát triển chỉ mở sau khi nhận tướng.');
        return;
    }
    renderOriginalCanonicalTab({
        ui,
        tab,
        instanceId,
        hero,
        progression: current.progression,
        onHeroChanged: async () => {
            try {
                current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId);
                starPanels(ui, 'Panel_main_star', 'Panel_main_star_high', current.progression?.currentStars || hero.initialStar || 1);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
            } catch { /* bỏ qua */ }
        },
        onHeroDeleted: async () => {
            originalHeroes = null;
            originalCatalogPromise = null;
            current.close();
            await loadOriginalHeroCatalog(true);
            renderBag();
        }
    });
}

async function openOriginalHeroDetail(hero, preferredInstanceId = null) {
    if (originalDetail) originalDetail.close();
    const ui = await openHvbvScreen('UIMyHero', {
        touchClose: false,
        onClose: () => { if (originalDetail) originalDetail.closed = true; originalDetail = null; }
    });
    let closed = false;
    const close = () => {
        if (closed) return;
        closed = true;
        if (originalDetail) originalDetail.closed = true;
        ui.close();
    };
    const explicitId = Number(preferredInstanceId);
    const instanceRef = (Number.isSafeInteger(explicitId) && explicitId > 0)
        ? ((hero.instances || []).find(x => x && Number(x.instanceId ?? x.id) === explicitId) || { instanceId: explicitId })
        : (hero.instances || []).find(x => x && (x.instanceId != null || x.id != null));
    const instanceId = Number(instanceRef?.instanceId ?? instanceRef?.id);
    const current = {
        ui, hero, close, tab: 'culture', closed: false,
        instanceId: Number.isSafeInteger(instanceId) && instanceId > 0 ? instanceId : null,
        progression: null,
        progressionLoading: Number.isSafeInteger(instanceId) && instanceId > 0,
        progressionError: null,
        sourceData: null
    };
    originalDetail = current;
    ensureCss();

    ['Panel_resonance', 'Panel_resonance_hero', 'Panel_resonance_equip',
        'Image_all_show', 'Button_follow', 'Panel_hero_unique', 'Panel_rare_effect',
        'Button_all', 'Text_no_up', 'Button_aidproject', 'Panel_card', 'Panel_stand', 'Panel_force', 'Panel_aid',
        'Image_culture_attribute', 'Text_cul_attribute_des', 'Image_aptitude', 'Text_aptitude_des',
        'Image_next_puls_bg', 'Button_culture_mark', 'Button_gift_mark', 'Image_lv_max']
        .forEach(name => ui.all(name).forEach(el => ui.hide(el)));

    // Đưa mũi tên chuyển tướng lên 2 bên dải tên trên cùng (bottom: 1095px) để không đè bất kỳ tab/ô nào
    ui.all('Button_left').forEach(b => { b.style.bottom = '1086px'; b.style.left = '14px'; b.style.transform = 'scale(.72)'; });
    ui.all('Button_right').forEach(b => { b.style.bottom = '1086px'; b.style.left = '646px'; b.style.transform = 'scale(-.72,.72)'; });
    // Xóa sạch chuỗi mẫu "%s星解锁" trên các ô Ấn Ký / Thiên Phú trước khi tải dữ liệu
    ['Text_sp_open', 'Text_stand_open', 'Text_force_open', 'Text_aid_name_des', 'Text_gift_name_des'].forEach(n => {
        ui.all(n).forEach(el => { if (/%s|星解锁/.test(el.textContent || '')) el.textContent = ''; });
    });
    // Chỉnh dịch nhẹ số lực chiến tránh chạm icon LỰC CHIẾN
    ['Text_culture_power', 'Text_star_power', 'Text_next_zhanli_num'].forEach(n => {
        const e = ui.el(n);
        if (e) e.style.left = `${(parseFloat(e.style.left || '80') || 80) + 26}px`;
    });
    // Dọn chữ Hoa trên các nút phụ (Skin / Tái sinh / Giải tán)
    const setBtnShortLabel = (btnName, text) => {
        const btn = ui.el(btnName);
        if (!btn) return;
        btn.querySelectorAll('.hvu-text').forEach(t => { t.textContent = text; t.style.fontSize = '17px'; });
    };
    setBtnShortLabel('Button_skin_btn', 'Skin');
    setBtnShortLabel('Button_rebirth', 'Tái sinh');
    setBtnShortLabel('Button_soul', 'Giải tán');

    // Nút Tái Sinh (Button_rebirth) & Điều Trả (Button_soul) nguyên bản của UIMyHero
    const rbBtn = ui.el('Button_rebirth');
    const slBtn = ui.el('Button_soul');
    ui.show('Button_rebirth', Boolean(current.instanceId));
    ui.show('Button_soul', Boolean(current.instanceId));
    if (slBtn) slBtn.style.left = `${parseFloat(slBtn.style.left || '636') - 68}px`;
    if (rbBtn && current.instanceId) {
        rbBtn.title = 'Tái Sinh (Hoàn 100% Vàng, EXP, Đá Tiến Bậc về Lv.1)';
        ui.click('Button_rebirth', () => openNativeRebirthPopup(current.instanceId, hero, current.progression, async () => {
            current.progression = await GameApi.getOriginalHeroInstanceProgression(current.instanceId);
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            renderOriginalDetail();
        }));
    }
    if (slBtn && current.instanceId) {
        slBtn.title = 'Điều Trả (Giải tán tướng, nhận Xu Linh Hồn + hoàn 100% tài nguyên)';
        ui.click('Button_soul', () => withActionLock(async () => {
            const heroLabel = hero.originalName || hero.name || 'tướng';
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Điều Trả', ribbonAccent: heroLabel,
                title: `Xác nhận điều trả ${heroLabel}?`,
                desc: 'Tướng sẽ bị giải tán, hoàn trả 100% tài nguyên nâng cấp + Xu Linh Hồn theo bảng TAB_ElevateStar.',
                confirmLabel: 'Điều Trả', confirmTone: 'red'
            });
            if (!ok) return;
            try {
                const res = await GameApi.dismantleOriginalHero(current.instanceId);
                showToast(res.message);
                await refreshState();
                originalHeroes = null;
                originalCatalogPromise = null;
                current.close();
                await loadOriginalHeroCatalog();
                renderBag();
            } catch (err) { showToast(err.message || 'Không thể điều trả', true); }
        }));
    }

    const initialModelId = hero.selectedModelId || instanceRef?.selectedModelId || null;
    setBg(ui.el('Image_draw'), initialModelId
        ? `${ICON}HeroDraw/herodraw_${initialModelId}.png`
        : (hero.drawAvailable ? heroDrawUrl(hero) : ''));
    const hasAltSkins = current.instanceId && Array.isArray(hero.models) && hero.models.length > 1;
    ui.show('Button_skin_btn', Boolean(hasAltSkins));
    if (hasAltSkins) {
        ui.click('Button_skin_btn', () => openNativeSkinPopup(current.instanceId, (equippedModelId) => {
            if (equippedModelId) {
                setBg(ui.el('Image_draw'), `${ICON}HeroDraw/herodraw_${equippedModelId}.png`);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
            }
        }).catch(err => showToast(err.message || 'Không mở được Skin', true)));
    }
    ui.text('Text_heroname', hero.originalName || hero.name || `Hero #${hero.id}`);
    setBg(ui.el('Image_camp'), uiTex(RACE_ICONS[hero.race] || 'common_33.png'));
    ui.hide('Panel_main_star_high');
    setStars(ui, ui.el('Panel_main_star'), hero.initialStar || 1);

    const skills = [...(hero.skills || []), ...(hero.extraSkills || [])].slice(0, 4);
    for (let i = 1; i <= 4; i++) {
        const box = ui.el(`Image_skill_bg_${i}`);
        const skill = skills[i - 1];
        if (!box || !skill) { if (box) box.classList.add('hvu-hide'); continue; }
        box.classList.remove('hvu-hide');
        const icon = box.querySelector('[data-n="Image_skill_icon"]');
        if (icon) setBg(icon, skill.iconAvailable && skill.icon ? `${ICON}Skill/skill_${skill.icon}.png` : '');
        box.title = `${skill.name || 'Kỹ năng'}${skill.description ? ' — ' + skill.description : ''}`;
        box.onclick = (ev) => { ev.stopPropagation(); showToast(`${skill.name || 'Kỹ năng'}: ${skill.description || 'Chưa có mô tả'}`); };
    }

    ui.click('Button_lv_up', () => withActionLock(async () => {
        const active = originalDetail;
        if (!active || active.ui !== ui || !active.instanceId) return;
        try {
            active.progressionLoading = true;
            active.progressionError = null;
            renderOriginalDetail();
            const current = active.progression;
            const atLevelCap = Number(current.currentLevel) >= Number(current.maxLevel);
            let updated;
            if (atLevelCap) {
                const nextExists = Number(current.availableBreakthroughLevels || 0)
                    > Number(current.currentBreakthrough || 0) + 1;
                if (!nextExists) throw new Error('Tướng đã đạt giới hạn đột phá theo dữ liệu APK.');
                active.progressionLoading = false;
                renderOriginalDetail();
                await openNativeAdvancePopup(active.instanceId, hero, current, async (newProg) => {
                    if (originalDetail !== active || active.closed) return;
                    active.progression = newProg;
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    renderOriginalDetail();
                });
                return;
            } else {
                updated = await GameApi.levelUpOriginalHeroInstance(active.instanceId, 1);
            }
            if (originalDetail !== active || active.closed) return;
            active.progression = updated;
            active.progressionLoading = false;
            await refreshState();
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            renderOriginalDetail();
        } catch (error) {
            if (originalDetail === active && !active.closed) {
                active.progressionLoading = false;
                active.progressionError = error;
                renderOriginalDetail();
            }
            showToast(error.message || 'Không thể tăng cấp tướng gốc', true);
        }
    }));
    ui.all('Button_back').forEach(button => ui.click(button, close));
    const moveHero = (delta) => {
        const isLib = bag && bag.page === 'library';
        if (!isLib && current.instanceId) {
            const ordered = getOwnedBagInstances(bag ? bag.filter : 6);
            const idx = ordered.findIndex(item => Number(item.instanceId) === Number(current.instanceId));
            if (idx < 0 || !ordered.length) return;
            const next = ordered[(idx + delta + ordered.length) % ordered.length];
            close();
            openOriginalHeroDetail(next, next.instanceId)
                .catch(error => showToast(error.message || 'Không chuyển được tướng', true));
            return;
        }
        const ordered = (originalHeroes || []).filter(item => item.playable === true).sort((a, b) =>
            (Number(a.sequence || 0) - Number(b.sequence || 0)) || (Number(a.id) - Number(b.id)));
        const currentIndex = ordered.findIndex(item => Number(item.id) === Number(hero.id));
        if (currentIndex < 0 || !ordered.length) return;
        close();
        openOriginalHeroDetail(ordered[(currentIndex + delta + ordered.length) % ordered.length])
            .catch(error => showToast(error.message || 'Không chuyển được tướng', true));
    };
    ui.all('Button_left').forEach(button => ui.click(button, () => moveHero(-1)));
    ui.all('Button_right').forEach(button => ui.click(button, () => moveHero(1)));
    TABS.forEach(({ btn, key }) => ui.click(btn, () => {
        if (!originalDetail || originalDetail.ui !== ui) return;
        originalDetail.tab = key;
        originalDetail.lastTabMessage = null;
        renderOriginalDetail();
    }));
    const onState = () => {
        if (originalDetail && originalDetail.ui === ui && originalDetail.tab === 'culture') {
            renderOriginalDetail();
        }
    };
    document.addEventListener('classic:state', onState);
    const closeUi = ui.close;
    ui.close = () => { document.removeEventListener('classic:state', onState); closeUi(); };
    renderOriginalDetail();
    loadHeroExpTable().then(tbl => {
        if (originalDetail !== current || current.closed) return;
        current.expTable = tbl;
        if (current.tab === 'culture') renderOriginalDetail();
    });
    GameApi.getOriginalHeroSourceData(hero.id)
        .then(sourceData => {
            if (originalDetail !== current || current.closed) return;
            current.sourceData = sourceData;
            renderOriginalDetail();
        })
        .catch(error => {
            if (originalDetail !== current || current.closed) return;
            current.sourceDataError = error;
        });
    if (current.instanceId) {
        GameApi.getOriginalHeroInstanceProgression(current.instanceId)
            .then(progression => {
                if (originalDetail !== current || current.closed) return;
                current.progression = progression;
                current.progressionLoading = false;
                renderOriginalDetail();
            })
            .catch(error => {
                if (originalDetail !== current || current.closed) return;
                current.progressionError = error;
                current.progressionLoading = false;
                renderOriginalDetail();
            });
    }
}

// ------------------------------------------------------------------ màn tướng (UIMyHero)
let detail = null;

export async function openHeroDetail(heroId, order = null, tab = 'culture') {
    ensureCss();
    if (detail) detail.ui.close();
    const ui = await openHvbvScreen('UIMyHero', { touchClose: false, onClose: () => { detail = null; } });
    detail = { ui, heroId, order: order || sortedHeroes().map(h => h.id), tab };
    ['Button_all', 'Button_skin_btn', 'Button_follow', 'Panel_hero_unique', 'Image_all_show', 'Panel_rare_effect',
        'Button_rebirth', 'Button_soul', 'Button_aidproject', 'Text_no_up', 'Panel_resonance', 'Panel_resonance_hero',
        'Panel_resonance_equip', 'Panel_next_btn', 'Panel_card', 'Panel_stand', 'Panel_force', 'Panel_aid',
        'Image_culture_attribute', 'Text_cul_attribute_des', 'Image_aptitude', 'Text_aptitude_des', 'Image_next_puls_bg',
        'Button_culture_mark', 'Button_gift_mark', 'Image_lv_max'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.all('Button_left').forEach(b => ui.click(b, () => step(-1)));
    ui.all('Button_right').forEach(b => ui.click(b, () => step(1)));
    TABS.forEach(t => ui.click(t.btn, () => { detail.tab = t.key; renderDetail(); }));
    const onState = () => { if (detail && detail.ui === ui) renderDetail(); };
    document.addEventListener('classic:state', onState);
    const close0 = ui.close;
    ui.close = () => { document.removeEventListener('classic:state', onState); close0(); };
    renderDetail();
}

function step(d) {
    const ids = detail.order;
    const i = ids.indexOf(detail.heroId);
    detail.heroId = ids[(i + d + ids.length) % ids.length];
    renderDetail();
}

const PANELS = { culture: 'Panel_use_1', equip: 'Panel_use_2', gift: 'Panel_use_3', star: 'Panel_use_4', treasure: 'Panel_treasure', next: 'Panel_next' };
const BOTTOM = {
    culture: ['Panel_money', 'Button_lv_up'],
    equip: ['Button_equip_up'],
    gift: ['Button_previewing', 'Button_skillshop'],
    star: ['Panel_star_money', 'Button_star_lv_up'],
    treasure: ['Button_tre_list', 'Button_tre_get'],
    next: [],
};
const ALL_BOTTOM = ['Panel_money', 'Button_lv_up', 'Button_equip_up', 'Button_previewing', 'Button_skillshop', 'Panel_star_money',
    'Button_star_lv_up', 'Button_star_lv_cost', 'Button_goto_star', 'Image_level_over', 'Button_tre_list', 'Button_tre_get', 'Button_tre_shop'];

function renderDetail() {
    if (!detail) return;
    const { ui } = detail;
    const h = findHero(detail.heroId);
    if (!h) { ui.close(); return; }
    // phần chung
    setBg(ui.el('Image_draw'), heroDrawUrl(h));
    ui.text('Text_heroname', h.name);
    setBg(ui.el('Image_camp'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    ui.hide('Panel_main_star_high');
    setStars(ui, ui.el('Panel_main_star'), h.stars);
    // trang chưa làm → báo
    if (detail.tab === 'next') {
        showToast('Giải phóng gốc chưa có trong backend.');
        detail.tab = 'culture';
    }
    TABS.forEach(t => { const b = ui.el(t.btn); if (b) b.classList.toggle('hv-tab-on', t.key === detail.tab); });
    Object.entries(PANELS).forEach(([k, p]) => ui.all(p).forEach(e => ui.show(e, k === detail.tab)));
    ALL_BOTTOM.forEach(n => ui.all(n).forEach(e => ui.show(e, (BOTTOM[detail.tab] || []).includes(n))));
    if (detail.tab === 'culture') renderCulture(ui, h);
    if (detail.tab === 'equip') renderEquip(ui, h);
    if (detail.tab === 'gift') renderGift(ui, h);
    if (detail.tab === 'star') renderStar(ui, h);
    if (detail.tab === 'treasure') renderTreasure(ui, h);
}

// ------------------------------------------------------------------ Dưỡng
function renderCulture(ui, h) {
    const st = h.stats || {};
    ui.text('Text_culture_power', fmt(st.combatPower));
    ui.text('Text_culture_level', `Cấp: ${h.level}/${h.maxLevelForTier}`);
    ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', fmt(st.hp));
    ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', fmt(st.atk));
    ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', fmt(st.def));
    ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', fmt(st.spd));
    ui.text('Text_advanced_des', 'Bậc:');
    for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= (h.tier || 0) - 1);
    // kỹ năng: đánh thường, kỹ năng, tuyệt kỹ, nội tại (icon gốc của tướng được ghép)
    const skills = [
        [h.normalSkillName, 'Đánh thường'],
        [h.activeSkill1?.name, h.activeSkill1?.description],
        [h.ultimateSkill?.name, h.ultimateSkill?.description],
        [h.passiveName, h.passiveDesc],
    ];
    skills.forEach(([name, desc], i) => {
        const box = ui.el(`Image_skill_bg_${i + 1}`);
        if (!box) return;
        box.style.backgroundImage = `url('${qualityFrame(i === 2 ? 5 : 3)}')`;
        setBg(box.querySelector('[data-n="Image_skill_icon"]'), skillIconUrl(h, i + 1));
        const lv = box.querySelector('[data-n="Text_skill_lv"]');
        if (lv) lv.textContent = String(h.skillLevel || 1);
        box.title = `${name || ''}${desc ? ' — ' + desc : ''}`;
        box.style.pointerEvents = 'auto';
        box.onclick = (ev) => { ev.stopPropagation(); showToast(`${name || ''}: ${desc || ''}`); };
    });
    // chi phí lên cấp
    const p = state.data?.profile || {};
    const icE = ui.el('Image_heroexp'); if (icE) { icE.style.backgroundImage = ''; icE.innerHTML = packIcon('cur:EXP', 60) || ''; }
    const icG = ui.el('Image_coins'); if (icG) { icG.style.backgroundImage = ''; icG.innerHTML = packIcon('cur:GOLD', 60) || ''; }
    const needBreak = h.level >= h.maxLevelForTier;
    if (needBreak) {
        ui.text('Text_heroexp_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(h.breakthroughStoneCost)}`);
        if (icE) icE.innerHTML = packIcon('cur:STONES', 60) || '';
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.breakthroughGoldCost)}`);
        ui.text('Text_lv_up', 'Đột phá');
    } else {
        ui.text('Text_heroexp_num', `${fmtCompact(p.heroExp)}/${fmtCompact(h.nextLevelExpCost)}`);
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.nextLevelGoldCost)}`);
        ui.text('Text_lv_up', 'Lên cấp');
    }
    ui.click('Button_lv_up', () => withActionLock(async () => {
        try {
            if (needBreak) await GameApi.breakthroughHero(h.id);
            else await GameApi.levelUpHero(h.id, 1);
            await refreshState();
        } catch (e) {
            showToast(e.message || 'Không thực hiện được', true);
        }
    }));
}

// ------------------------------------------------------------------ Trang Bị + Ấn Ký
const equipCell = (eq) => itemCell({
    iconHtml: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 100),
    quality: EQUIP_QUALITY[eq.grade] || 0,
    lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
});
const equipScore = (eq) => Math.round((eq.hpBonus || 0) / 5 + (eq.atkBonus || 0) * 2 + (eq.defBonus || 0) * 2 + (eq.spdBonus || 0) * 4 + (eq.critBonus || 0) * 2000);

function renderEquip(ui, h) {
    const mine = (state.data?.equipments || []).filter(e => e.equippedHeroId === h.id);
    const free = (state.data?.equipments || []).filter(e => !e.equippedHeroId);
    EQUIP_SLOTS.forEach((slot, i) => {
        const p = ui.el(`Panel_equip_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Panel_equ_star', 'Image_equ_icon'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const eq = mine.find(e => e.slotType === slot);
        const holder = q('Panel_item');
        const add = q('Button_equ_add');
        if (eq) {
            mountItem(holder, equipCell(eq));
            if (holder) holder.style.transform = 'scale(.87)';
            if (add) { add.style.opacity = '0'; }
        } else {
            if (holder) holder.innerHTML = '';
            if (add) add.style.opacity = '1';
            // còn trang bị trống cùng loại → chấm đỏ
            if (add) add.style.filter = free.some(e => e.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
        }
        if (add) add.onclick = (ev) => { ev.stopPropagation(); openEquipSelect(h, slot); };
    });
    // Ấn Ký: Panel_equip_sp_1/2
    (h.sigils || []).forEach((sl, i) => {
        const p = ui.el(`Panel_equip_sp_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Image_sp_icon', 'Text_sp_lv'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_sp_mask');
        if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const open = q('Text_sp_open');
        if (open) open.textContent = `${sl.requiredStars}★ mở`;
        const btn = q('Button_sp_add');
        let cellHost = p.querySelector('.hv-sp-cell');
        if (!cellHost) { cellHost = document.createElement('div'); cellHost.className = 'hvu hv-sp-cell'; cellHost.style.cssText = 'left:-7px;bottom:-7px;width:110px;height:110px;transform:scale(.87)'; p.insertBefore(cellHost, btn); }
        cellHost.innerHTML = '';
        if (sl.equipped && sl.sigil) {
            const c = itemCell({ iconHtml: renderSigilIcon(sl.sigil.sigilType, sl.sigil.grade, 100), quality: sigilQuality(sl.sigil.grade) });
            c.style.left = '0px'; c.style.top = '0px';
            cellHost.appendChild(c);
            if (btn) btn.style.opacity = '0';
        } else if (btn) {
            btn.style.opacity = '1';
        }
        if (btn) {
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) { showToast(`Ấn Ký ${i + 1} mở ở ${sl.requiredStars}★`); return; }
                if (sl.equipped && sl.sigil) openHvbvRuneTips(sl.sigil.id, { hero: h, slotIndex: sl.slotIndex });
                else openHvbvRuneList(h, sl.slotIndex, {});
            };
        }
    });
    ui.text('Text_equip_up', 'Mặc nhanh');
    ui.click('Button_equip_up', () => quickEquip(h));
}

/** Mặc nhanh: mỗi ô chọn trang bị trống điểm cao nhất nếu hơn món đang mặc. */
async function quickEquip(h) {
    await withActionLock(async () => {
        const all = state.data?.equipments || [];
        let n = 0;
        try {
            for (const slot of EQUIP_SLOTS) {
                const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
                const best = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => equipScore(b) - equipScore(a))[0];
                if (best && (!cur || equipScore(best) > equipScore(cur))) { await GameApi.equipGear(best.id, h.id); n++; }
            }
            await refreshState();
            showToast(n ? `Đã mặc ${n} trang bị` : 'Không có trang bị tốt hơn');
        } catch (e) {
            showToast(e.message || 'Không mặc được', true);
            await refreshState();
        }
    });
}

function equipAttrs(eq) {
    return [
        ['HP', eq.hpBonus, 'icon_uiattribute_attribute_1.png'],
        ['Công', eq.atkBonus, 'icon_uiattribute_attribute_2.png'],
        ['Thủ', eq.defBonus, 'icon_uiattribute_attribute_3.png'],
        ['Tốc', eq.spdBonus, 'icon_uiattribute_attribute_4.png'],
        ['Bạo kích', eq.critBonus ? `${Math.round(eq.critBonus * 1000) / 10}%` : 0, 'icon_uiattribute_attribute_5.png'],
    ].filter(([, v]) => v);
}

const RELIC_QUALITY = { COMMON: 1, RARE: 2, EPIC: 3, LEGENDARY: 5, PERFECT: 6 };
// Panel_treasure_1..4 gốc
const RELIC_SLOTS = ['CROWN', 'PENDANT', 'TOME', 'CHALICE'];
const relicCell = (r) => itemCell({
    iconHtml: renderRelicIcon(r.slotType, r.setType, r.grade, 100),
    quality: RELIC_QUALITY[r.grade] || 0,
    lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
    count: '★'.repeat(Math.max(1, r.stars || 1)),
});

/** Mô tả chung cho trang bị / Bảo Khí trong popup chọn (UIMyHeroEquip). */
const GEAR = {
    equip: {
        list: () => state.data?.equipments || [],
        cell: equipCell,
        name: (e) => `${e.slotName} ${e.gradeName}${e.enhanceLevel ? ' +' + e.enhanceLevel : ''}`,
        full: (e) => `${e.setName} • ${e.slotName} [${e.gradeName}]`,
        color: (e) => e.gradeColor,
        score: equipScore,
        attrs: (e) => equipAttrs(e).map(([k, v, ic]) => [`${k}: +${typeof v === 'number' ? fmt(v) : v}`, ic]),
        on: (e, h) => GameApi.equipGear(e.id, h.id),
        off: (e) => GameApi.unequipGear(e.id),
        up: (e) => (e.enhanceLevel >= e.maxEnhanceLevel
            ? (e.canForge ? { label: 'Rèn', cost: e.forgeGoldCost, run: () => GameApi.forgeGear(e.id) } : null)
            : { label: 'Cường hoá', cost: e.enhanceGoldCost, run: () => GameApi.enhanceGear(e.id, 1) }),
        empty: 'Túi không có trang bị loại này',
    },
    relic: {
        list: () => state.data?.relics || [],
        cell: relicCell,
        name: (r) => `${r.slotName} ${r.gradeName}${r.enhanceLevel ? ' +' + r.enhanceLevel : ''}`,
        full: (r) => `${r.setName} • ${r.slotName} [${r.gradeName}] ${r.stars}★`,
        color: (r) => r.gradeColor,
        score: (r) => r.powerScore || 0,
        attrs: (r) => String(r.statSummary || '').split('•').map(t => [t.trim(), 'icon_uiattribute_attribute_1.png']).filter(([t]) => t),
        on: (r, h) => GameApi.equipRelic(h.id, r.id),
        off: (r) => GameApi.unequipRelic(r.id),
        up: (r) => (r.canEnhance ? { label: 'Cường hoá', cost: r.enhanceGoldCost, run: () => GameApi.enhanceRelic(r.id) }
            : (r.canStarUp ? { label: 'Thăng sao', cost: r.starUpGoldCost, run: () => GameApi.starUpRelic(r.id) } : null)),
        empty: 'Túi không có Bảo Khí loại này',
    },
};

async function openEquipSelect(h, slot, kind = 'equip') {
    const G = GEAR[kind];
    const ui = await openHvbvScreen('UIMyHeroEquip');
    const tpl = ui.el('Panel_equip');
    const attrTpl = ui.el('Panel_attr');
    const run = (fn) => withActionLock(async () => {
        try { await fn(); ui.close(); await refreshState(); } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
    });
    const fill = (row, it, worn) => {
        const r = (n) => row.querySelector(`[data-n="${n}"]`);
        mountItem(r('Panel_equip_item'), G.cell(it));
        const name = r('Text_equip_name');
        if (name) { name.textContent = G.name(it); name.style.color = G.color(it) || '#fff'; }
        row.title = G.full(it);
        const sc = r('Text_score'); if (sc) sc.textContent = `Điểm: ${fmt(G.score(it))}`;
        const al = r('ListView_attrs');
        if (al && attrTpl) {
            al.innerHTML = '';
            G.attrs(it).forEach(([text, ic]) => {
                const a = attrTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_attribute"]'); if (img) img.style.backgroundImage = `url('${uiTex(ic)}')`;
                const t = a.querySelector('[data-n="Text_attribute"]'); if (t) t.textContent = text;
                al.appendChild(a);
            });
        }
        const on = r('Button_puton'); const off = r('Button_putoff');
        const tOn = r('Text_puton'); if (tOn) tOn.textContent = 'Mặc';
        const tOff = r('Text_putoff'); if (tOff) tOff.textContent = 'Tháo';
        if (on) on.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        if (on) on.onclick = (ev) => { ev.stopPropagation(); run(() => G.on(it, h)); };
        if (off) off.onclick = (ev) => { ev.stopPropagation(); run(() => G.off(it)); };
        // món đang mặc: thêm nút Cường hoá / Rèn / Thăng sao (giữ popup mở để bấm liên tục)
        const up = worn ? G.up(it) : null;
        if (up && off) {
            off.style.transform = 'scale(.82)';
            off.style.bottom = '62px';
            const b = off.cloneNode(true);
            b.removeAttribute('data-n');
            b.style.backgroundImage = `url('${uiTex('common_16.png')}')`;
            b.style.bottom = '4px';
            const t = b.querySelector('.hvu-text'); if (t) t.textContent = up.label;
            b.title = `${up.label}: ${fmt(up.cost)} vàng`;
            b.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        await up.run();
                        await refreshState();
                        const fresh = G.list().find(x => x.id === it.id);
                        if (fresh) { row.querySelectorAll('[data-up]').forEach(x => x.remove()); off.style.transform = ''; off.style.bottom = ''; fill(row, fresh, true); }
                        showToast(`${up.label} thành công`);
                    } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
                });
            };
            b.dataset.up = '1';
            off.parentElement.appendChild(b);
            const cost = document.createElement('div');
            cost.dataset.up = '1';
            cost.className = 'hvu hvu-text';
            cost.style.cssText = `left:${parseFloat(off.style.left) - 120}px;bottom:14px;width:120px;height:30px;justify-content:flex-end;font-size:20px;color:#ffe873;text-shadow:0 0 3px #000`;
            cost.innerHTML = `${packIcon('cur:GOLD', 26) || ''}&nbsp;${fmtCompact(up.cost)}`;
            off.parentElement.appendChild(cost);
        }
    };
    const all = G.list();
    const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (cur && tpl) {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '0px'; row.style.bottom = '0px';
            fill(row, cur, true);
            nowBox.appendChild(row);
        }
    }
    const list = ui.el('ListView_equip');
    const cands = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => G.score(b) - G.score(a));
    if (list && tpl) {
        list.innerHTML = '';
        if (cur) list.style.height = '520px';
        cands.forEach(it => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.marginBottom = '8px';
            fill(row, it, false);
            list.appendChild(row);
        });
    }
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');
    ui.show('Image_no_list', !cands.length);
    ui.text('Text_no_list_des', G.empty);
    ui.hide('Text_title');
}

// ------------------------------------------------------------------ Bảo Khí (Panel_treasure)
function renderTreasure(ui, h) {
    ['Image_suitlight_1', 'Image_suitlight_2', 'Image_suitlight_3', 'Image_suitlight_4', 'Image_suit_light', 'Image_suit_bg',
        'Panel_suit_effect', 'Button_rule', 'Button_tre_preview', 'Image_tre_suit', 'Button_tre_shop'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    const mine = (state.data?.relics || []).filter(r => r.equippedHeroId === h.id);
    const free = (state.data?.relics || []).filter(r => !r.equippedHeroId);
    RELIC_SLOTS.forEach((slot, i) => {
        const p = ui.el(`Panel_treasure_${i + 1}`);
        if (!p) return;
        const q = (n) => p.querySelector(`[data-n="${n}"]`);
        ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const r = mine.find(x => x.slotType === slot);
        const holder = q('Panel_item');
        if (r) { mountItem(holder, relicCell(r)); if (holder) holder.style.transform = 'scale(.76)'; } else if (holder) holder.innerHTML = '';
        p.style.pointerEvents = 'auto';
        p.style.cursor = 'pointer';
        p.style.filter = !r && free.some(x => x.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
        p.title = r ? `${r.setName} • ${r.slotName} [${r.gradeName}] ${r.stars}★ — ${r.statSummary}` : 'Chạm để mặc Bảo Khí';
        p.onclick = (ev) => { ev.stopPropagation(); openEquipSelect(h, slot, 'relic'); };
    });
    // hiệu ứng bộ đang kích hoạt
    let info = ui.root.querySelector('.hv-relic-set');
    const host = ui.el('Panel_tre_info');
    if (!info && host) {
        info = document.createElement('div');
        info.className = 'hvu hv-relic-set';
        info.style.cssText = 'left:285px;bottom:560px;width:280px;height:150px;color:#fff;font:600 19px system-ui;line-height:1.35;text-shadow:0 0 3px #000,0 0 3px #000;white-space:normal';
        host.appendChild(info);
    }
    if (info) {
        const sets = h.activeRelicSetBonuses || [];
        info.innerHTML = sets.length
            ? sets.map(b => `<div style="color:${b.colorHex || '#ffe873'}">${b.setName} (${b.equippedCount}/4)</div>`
                + `<div style="opacity:${b.twoPieceActive ? 1 : 0.5}">2 món: ${b.twoPieceDesc}</div>`
                + `<div style="opacity:${b.fourPieceActive ? 1 : 0.5}">4 món: ${b.fourPieceDesc}</div>`).join('')
            : '<div style="opacity:.75">Mặc đủ 2/4 món cùng bộ để kích hoạt hiệu ứng bộ</div>';
    }
    const txt = (btn, t) => { const b = ui.el(btn); const e = b && b.querySelector('.hvu-text'); if (e) e.textContent = t; };
    txt('Button_tre_list', 'Tháo hết');
    txt('Button_tre_get', 'Mặc nhanh');
    ui.click('Button_tre_list', () => withActionLock(async () => {
        try { await GameApi.unequipAllRelics(h.id); await refreshState(); } catch (e) { showToast(e.message || 'Không tháo được', true); }
    }));
    ui.click('Button_tre_get', () => withActionLock(async () => {
        try { await GameApi.quickEquipRelics(h.id); await refreshState(); showToast('Đã mặc nhanh Bảo Khí'); } catch (e) { showToast(e.message || 'Không mặc được', true); }
    }));
}

// ------------------------------------------------------------------ Thiên Phú
function renderGift(ui, h) {
    (h.talents || []).forEach((sl, i) => {
        const p = ui.el(`Panel_gift_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_gift_mask'); if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const icon = q('Image_gift_icon');
        const bg = q('Image_gift_bg');
        const lv = q('Text_gift_lv');
        const name = q('Text_gift_name_des');
        const add = q('Button_gift_add');
        if (sl.equipped) {
            setBg(icon, talentSkillIconUrl(sl.talentCode, sl.grade));
            if (icon) icon.classList.remove('hvu-hide');
            setBg(bg, qualityFrame(talentQuality(sl.grade)));
            if (lv) { lv.textContent = String(sl.grade); lv.classList.remove('hvu-hide'); }
            if (name) name.textContent = sl.name;
            if (add) add.style.opacity = '0';
        } else {
            if (icon) icon.classList.add('hvu-hide');
            setBg(bg, qualityFrame(0));
            if (lv) lv.classList.add('hvu-hide');
            if (name) name.textContent = sl.unlocked ? 'Lĩnh hội' : `${sl.requiredStars}★ mở`;
            if (add) add.style.opacity = sl.unlocked ? '1' : '0';
        }
        const tap = (ev) => {
            ev.stopPropagation();
            if (!sl.unlocked) { showToast(`Thiên Phú ${i + 1} mở ở ${sl.requiredStars}★`); return; }
            if (sl.equipped) openHvbvTalentSkillUp(h, sl, {});
            else openHvbvLearnTalent(h, sl.slotIndex);
        };
        if (add) { add.onclick = tap; add.style.pointerEvents = 'auto'; }
        p.style.pointerEvents = 'auto';
        p.onclick = tap;
    });
    ui.text('Text_previewing', 'Đồ giám');
    ui.text('Text_skillshop', 'Tiệm kỹ năng');
    ui.click('Button_previewing', () => showToast('Đồ giám Thiên Phú gốc sẽ làm ở bước sau.'));
    ui.click('Button_skillshop', async () => {
        const { openHvbvSkillShop } = await import('./bag.js');
        openHvbvSkillShop(() => refreshState());
    });
}

// ------------------------------------------------------------------ Thức Tỉnh (Panel_star_up)
function starPanels(ui, normal, high, n) {
    // g_setStar gốc: 6–9★ sao tím, 10★+ sao đỏ (xem setOriginalStars)
    setOriginalStars(ui.el(normal), ui.el(high), n);
}

/** Tự chọn phôi Thức Tỉnh như backend yêu cầu: bản thể chính, tướng chỉ định, phôi cùng hệ (tướng hoặc mảnh). */
function awakenPick(h) {
    const aw = h.awakening;
    const all = state.data?.heroes || [];
    const free = (x) => x.id !== h.id && !x.deployedInFormation;
    const asc = (a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id);
    const self = all.filter(x => free(x) && x.templateCode === h.templateCode).sort(asc).slice(0, aw.selfCopiesNeeded).map(x => x.id);
    const selfHave = Math.min(aw.selfCopiesNeeded, self.length + Math.floor((h.shards || 0) / 50));
    let partnerHero = null;
    let partnerOk = !aw.partnerTemplateCode;
    if (aw.partnerTemplateCode) {
        partnerHero = all.filter(x => free(x) && x.templateCode === aw.partnerTemplateCode).sort(asc)[0] || null;
        partnerOk = !!partnerHero || aw.partnerShardsHave >= aw.partnerShardsNeeded;
    }
    const reserved = new Set([...self, ...(partnerHero ? [partnerHero.id] : [])]);
    const fodders = all.filter(x => free(x) && x.faction === h.faction && !reserved.has(x.id)).sort(asc).slice(0, aw.factionFoddersNeeded).map(x => x.id);
    const shards = [];
    if (fodders.length < aw.factionFoddersNeeded) {
        all.filter(x => x.id !== h.id && x.faction === h.faction && !reserved.has(x.id) && !fodders.includes(x.id) && (x.shards || 0) >= (aw.factionShardsPerFodder || 30))
            .slice(0, aw.factionFoddersNeeded - fodders.length).forEach(x => shards.push(x.id));
    }
    return {
        self, selfHave, partnerHero, partnerOk, fodders, shards,
        factionHave: fodders.length + shards.length,
        payload: {
            selfFodderHeroIds: self,
            partnerFodderHeroId: partnerHero ? partnerHero.id : null,
            usePartnerHeroAsFodder: !!partnerHero,
            factionFodderHeroIds: fodders,
            factionShardHeroIds: shards,
        },
    };
}

function renderStar(ui, h) {
    const aw = h.awakening;
    const p = state.data?.profile || {};
    ui.text('Text_star_power', fmt(h.stats?.combatPower));
    ['Panel_expends_high', 'Text_star_go', 'Panel_star_skill', 'Button_star_lv_cost', 'Button_goto_star'].forEach(n => ui.hide(n));
    if (!aw || !aw.canAwakenFurther) {
        ui.hide('Button_star_lv_up');
        ui.hide('Panel_star_money');
        ui.show('Image_level_over');
        ui.text('Text_level_over', 'Đã Thức Tỉnh tối đa');
        starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', h.stars);
        ['Panel_star_next', 'Panel_star_next_high', 'Image_arrow', 'Panel_expends'].forEach(n => ui.hide(n));
        return;
    }
    ['Image_arrow', 'Panel_expends'].forEach(n => ui.show(n));
    starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', aw.currentStars);
    starPanels(ui, 'Panel_star_next', 'Panel_star_next_high', aw.nextStars);
    ui.text('Text_level_des', 'Cấp tối đa:'); ui.text('Text_level_now', String(aw.currentMaxLevel)); ui.text('Text_level_next', String(aw.nextMaxLevel));
    ui.text('Text_skill_des', 'Cấp kỹ năng:'); ui.text('Text_skilllv_now', String(aw.currentSkillLevel)); ui.text('Text_skilllv_next', String(aw.nextSkillLevel));
    ui.text('Text_skill_att', `Công/HP tăng ${aw.atkBonusPct}%/${aw.hpBonusPct}%`);
    ui.text('Text_star_res', 'Tướng phôi được hoàn 100% vàng, EXP, đá tiến bậc; trang bị / thiên phú tự tháo về túi.');
    ui.text('Text_expends_des', 'Tiêu hao');
    const pick = awakenPick(h);
    const codex = (code) => (state.data?.codex || []).find(c => c.templateCode === code);
    const cells = [
        { head: heroHeadUrl(h), name: aw.selfName, have: pick.selfHave, need: aw.selfCopiesNeeded, stars: h.stars },
        aw.partnerTemplateCode ? {
            head: heroHeadUrl({ templateCode: aw.partnerTemplateCode, role: codex(aw.partnerTemplateCode)?.role }),
            name: aw.partnerName, have: pick.partnerOk ? 1 : 0, need: 1, stars: codex(aw.partnerTemplateCode)?.baseStars || 5,
        } : null,
        { race: FACTION_RACE[h.faction], name: `Cùng hệ`, have: pick.factionHave, need: aw.factionFoddersNeeded, stars: 0 },
    ];
    for (let k = 1; k <= 3; k++) {
        const box = [...ui.all(`Panel_usehero_${k}`)].find(e => e.closest('[data-n="Panel_expends"]'));
        if (!box) continue;
        const c = cells[k - 1];
        box.classList.toggle('hvu-hide', !c);
        if (!c) continue;
        const q = (n) => box.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_expends_icon'), c.head || uiTex(c.race || 'common_33.png'));
        setBg(q('Image_expends_bg'), qualityFrame(c.race ? 0 : 4));
        const sp = q('Image_expends_special_lv'); if (sp) sp.classList.add('hvu-hide');
        const num = q('Text_expends_num');
        if (num) { num.textContent = `${c.have}/${c.need}`; num.style.color = c.have >= c.need ? '#7dff6a' : '#ff6a5a'; }
        const nm = q('Text_usehero_name'); if (nm) nm.textContent = c.name || '';
        const st = q('Panel_expends_star'); if (st) { st.classList.toggle('hvu-hide', !c.stars || c.stars > 5); setStars(ui, st, c.stars); }
        const sh = q('Panel_expends_star_high'); if (sh) sh.classList.add('hvu-hide');
    }
    const ic = ui.el('Image_star_itemexp');
    if (ic) { ic.style.backgroundImage = ''; ic.innerHTML = packIcon('cur:GOLD', 60) || ''; }
    ui.text('Text_star_itemexp_num', `${fmtCompact(p.gold)}/${fmtCompact(aw.goldCost)}${aw.stoneCost ? ` • đá ${fmtCompact(p.breakthroughStones)}/${fmtCompact(aw.stoneCost)}` : ''}`);
    ui.hide('Image_level_over');
    ui.text('Text_star_lv_up', 'Thức tỉnh');
    ui.click('Button_star_lv_up', () => withActionLock(async () => {
        const miss = [];
        if (pick.selfHave < aw.selfCopiesNeeded) miss.push(`bản thể ${aw.selfName} ${pick.selfHave}/${aw.selfCopiesNeeded}`);
        if (!pick.partnerOk) miss.push(`tướng ${aw.partnerName} (hoặc ${aw.partnerShardsNeeded} mảnh)`);
        if (pick.factionHave < aw.factionFoddersNeeded) miss.push(`phôi cùng hệ ${pick.factionHave}/${aw.factionFoddersNeeded}`);
        if ((p.gold || 0) < aw.goldCost) miss.push(`vàng ${fmt(aw.goldCost)}`);
        if ((p.breakthroughStones || 0) < (aw.stoneCost || 0)) miss.push(`đá tiến bậc ${fmt(aw.stoneCost)}`);
        if (miss.length) { showToast('Chưa đủ: ' + miss.join(' • '), true); return; }
        const used = [...pick.self, ...(pick.partnerHero ? [pick.partnerHero.id] : []), ...pick.fodders].map(id => findHero(id)?.name).filter(Boolean);
        const { openComicConfirmModal } = await import('../core/confirm.js');
        const ok = await openComicConfirmModal({
            title: `${h.name}: ${aw.currentStarLabel} ➜ ${aw.nextStarLabel}`,
            desc: `Cấp tối đa ${aw.currentMaxLevel} ➜ ${aw.nextMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel} ➜ ${aw.nextSkillLevel}`,
            sub: used.length ? `Tiêu hao tướng: ${used.join(', ')}` : 'Tiêu hao mảnh tướng',
            confirmLabel: 'Thức tỉnh',
            cancelLabel: 'Huỷ',
        });
        if (!ok) return;
        try {
            await GameApi.awakenHero(h.id, pick.payload);
            showToast(`Thức tỉnh thành công ${h.name} lên ${aw.nextStarLabel}!`);
            await refreshState();
        } catch (e) {
            showToast(e.message || 'Không thức tỉnh được', true);
        }
    }));
}
