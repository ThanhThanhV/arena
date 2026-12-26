// Classic — Anh Hùng: danh sách tướng (UIMyHeroBag) + màn tướng gốc (UIMyHero) với các trang
// Dưỡng (cấp, chỉ số, kỹ năng), Trang Bị (4 trang bị + 2 Ấn Ký, mặc nhanh), Thiên Phú (3 ô).
// Chọn trang bị: UIMyHeroEquip. Thiên Phú / Ấn Ký dùng các popup gốc đã tái hiện (talent.js, sigil.js).

import { getOpenHvbvScreenNames, heroItemCell, itemCell, loadLayout, mountHvbvScreen, mountItem, openHvbvScreen, qualityFrame, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playHeroVoice, playLevelUpSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { bindOriginalHeroLock, clearOriginalCanonicalTab, renderOriginalCanonicalTab } from './original-hero-tabs.js';
import { openNativeAdvancePopup, openNativeAttributePopup, openNativeRebirthPopup, openNativeSkillTips, openNativeSkinPopup } from './original-hero-popups.js';
import { openOriginalCodex } from './original-codex-skin.js';
import { hideDuelDiskInHeroBag, mountDuelDiskInHeroBag } from './dueldisk.js';
import { hideHallowsInHeroBag, mountHallowsInHeroBag } from './hallows.js';
import { openHeroFavor } from './favor.js';
import { openSupportVehicleModal } from './support-vehicle.js';
import { openStrongerRefer } from './stronger.js';
import { bindOriginalHeroExpansions } from './hero-expansions.js';
import { syncHeroShapeBadge } from './liberation-next.js';
import { followerRankLabel } from './follower-rank.js';
import { fitText } from './rank.js';
import { openComicConfirmModal, showRewardPopup } from '../core/confirm.js';
import { triggerFeatureGuide } from '../core/guide.js';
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
// Khớp UIMyHero.lua:196-201 (HeroType 1..4)
const HERO_TYPE_ICONS = { 1: 'common_28.png', 2: 'common_29.png', 3: 'common_30.png', 4: 'common_31.png' };
const HERO_TYPE_NAMES = { 1: 'Đỡ đòn', 2: 'Chiến sĩ', 3: 'Pháp sư', 4: 'Hỗ trợ' };

const TABS = [
    // tex = [đang tắt, đang chọn] — ảnh Normal / Disabled (setBright(false)) của từng nút trong UIMyHero.csb
    { btn: 'Button_cultrue', key: 'culture', tex: ['ui_myhero_8.png', 'ui_myhero_9.png'] },
    { btn: 'Button_equip', key: 'equip', tex: ['ui_myhero_10.png', 'ui_myhero_11.png'] },
    { btn: 'Button_star', key: 'star', tex: ['ui_myhero_12.png', 'ui_myhero_13.png'] },
    { btn: 'Button_gift', key: 'gift', tex: ['ui_myhero_17.png', 'ui_myhero_18.png'] },
    { btn: 'Button_treasure', key: 'treasure', tex: ['ui_myhero_26.png', 'ui_myhero_27.png'] },
    { btn: 'Button_next', key: 'next', tex: ['ui_myhero_201.png', 'ui_myhero_200.png'] },
];
const CSS = `
#clHeroes{z-index:3}
/* g_createListViewItemNew: 5 cột trải hết bề ngang, khoảng cách (640 - 5*116) / 4 = 15 */
#clHeroes [data-n="ListView_page1"]{display:grid;grid-template-columns:repeat(5,116px);justify-content:space-between;align-content:start}
/* updateHeroBookType: 4 ô lớn mỗi hàng, mỗi nhóm độ hiếm một dải tiêu đề */
#clHeroes [data-n="ListView_page1"].hv-book{grid-template-columns:repeat(4,156px)}
#clHeroes .hv-book>[data-n="Panel_race_typeshow"]{grid-column:1/-1}
#clHeroes .hv-book .hv-codex-badge{top:52px;right:8px}
#clHeroes .hv-unowned [data-n="Image_icon"],#clHeroes .hv-unowned [data-n="Image_race_type"]{filter:grayscale(1)}
#clHeroes .hvu,.hvu-overlay[data-screen="UIMyHero"] .hvu{pointer-events:none}
#clHeroes .hvu-btn,#clHeroes .hvu-clickable,#clHeroes .hvu-list,#clHeroes .hv-cell,#clHeroes .hv-codex-badge,
.hvu-overlay[data-screen="UIMyHero"] .hvu-btn,
.hvu-overlay[data-screen="UIMyHero"] .hvu-list,
.hvu-overlay[data-screen="UIMyHero"] .hv-click,
.hvu-overlay[data-screen="UIMyHero"] .oht-box,
.hvu-overlay[data-screen="UIMyHero"] .oht-box *{pointer-events:auto}
.hv-cell,.hv-click{cursor:pointer}
.hv-codex-badge{position:absolute;right:4px;top:4px;z-index:6;padding:2px 6px;border-radius:999px;
  border:1px solid #fff0a8;background:linear-gradient(#f5c84c,#b57414);color:#2b1502;font:900 11px/1.2 'HVBV-UTM',sans-serif;
  white-space:nowrap;cursor:pointer;box-shadow:0 2px 6px rgba(0,0,0,.6)}
/* UIMyHero nằm dưới thanh chức năng như bản gốc (popup con vẫn nổi trên cùng) */
body.cl-hero-detail #clHud{z-index:12}
.hvu-overlay[data-screen="UIMyHero"] .hv-tab-slide{animation:hvTabSlide .17s linear both}
@keyframes hvTabSlide{from{transform:translateX(-360px)}to{transform:none}}
.hv-stat{font-weight:700}
.hv-hero-breathe{animation:hvHeroBreathe 3.4s ease-in-out infinite}
@keyframes hvHeroBreathe{0%,100%{transform:scale(1) translateY(0)}50%{transform:scale(1.015) translateY(-4px)}}
.hv-stat-delta{position:absolute;left:50%;bottom:660px;transform:translateX(-50%);padding:6px 18px;border-radius:14px;
  background:rgba(12,18,34,.86);border:1.5px solid #ffd36b;color:#7ef7a0;font:900 20px/1.35 'HVBV-UTM',sans-serif;
  text-align:center;text-shadow:0 2px 4px #000;white-space:nowrap;pointer-events:none;z-index:30;animation:hvDeltaUp 1.45s ease-out forwards}
@keyframes hvDeltaUp{0%{transform:translate(-50%,16px) scale(.82);opacity:0}18%{transform:translate(-50%,0) scale(1.04);opacity:1}80%{transform:translate(-50%,-42px) scale(1);opacity:1}100%{transform:translate(-50%,-68px) scale(.96);opacity:0}}`;

function ensureCss() {
    if (document.getElementById('hv-heroes-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-heroes-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const modelId = (h) => (typeof h === 'number' || typeof h === 'string') ? (String(h) || '112021') : (h?.selectedModelId || h?.modelId || '112021');
const heroIdOf = (h) => Math.floor(Number(modelId(h)) / 10);
export const heroHeadUrl = (h) => `${ICON}HeroHead/herohead_${modelId(h)}.png`;
const heroDrawUrl = (h) => `${ICON}HeroDraw/herodraw_${modelId(h)}.png`;
const skillIconUrl = (h, k) => `${ICON}Skill/skill_${heroIdOf(h)}${k}1.png`;
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };

function setStars(ui, panel, n, prefix = 'Image_star_') {
    if (!panel) return;
    for (let i = 1; i <= 5; i++) {
        const s = panel.querySelector(`[data-n="${prefix}${i}"]`);
        if (s) s.classList.toggle('hvu-hide', i > Math.min(5, n));
    }
}

function starPanels(ui, normal, high, n) {
    setOriginalStars(ui.el(normal), ui.el(high), n);
}

// ------------------------------------------------------------------ danh sách tướng (UIMyHeroBag)
let bag = null;
let originalHeroes = null;
let originalCatalogPromise = null;
let originalCodex = null;
let followerRanks = new Map(); // instanceId → hạng Grand của tướng mình
let originalDetail = null;

async function loadOriginalHeroCatalog(force = false) {
    if (force) {
        originalCatalogPromise = null;
    } else if (originalHeroes) {
        return originalHeroes;
    }
    if (!originalCatalogPromise) {
        originalCatalogPromise = Promise.all([
            GameApi.getOriginalHeroCollection(),
            GameApi.getOriginalHeroFormation()
        ]).then(([data, formation]) => {
            const deployedIds = new Set((formation.slots || []).map(slot => Number(slot.originalHeroInstanceId)).filter(Number.isSafeInteger));
                if (!Array.isArray(data.heroes) || data.heroes.length === 0 || data.totalHeroes !== data.heroes.length) throw new Error('Danh sách sở hữu tướng gốc không hợp lệ');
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

export async function openHeroBag(initialPage = null) {
    ensureCss();
    const targetPage = ['heroes', 'library', 'dueldisk', 'hallows'].includes(initialPage) ? initialPage : null;
    const hasWarm = Boolean(bag && originalHeroes);
    if (hasWarm) {
        if (targetPage) bag.page = targetPage;
        bag.host.style.display = '';
        if (bag.syncTopTabs) bag.syncTopTabs();
        renderBag();
        loadOriginalHeroCatalog(true)
            .then(() => {
                if (bag && bag.host.style.display !== 'none' && (bag.page === 'heroes' || bag.page === 'library')) {
                    renderBag();
                }
            })
            .catch(() => {});
        return;
    }
    try { await loadOriginalHeroCatalog(true); }
    catch (e) { showToast(e.message || 'Không tải được danh sách tướng gốc', true); return; }
    if (!bag) {
        const host = document.createElement('div');
        host.id = 'clHeroes';
        host.className = 'cl-layer';
        document.getElementById('classicRoot').appendChild(host);
        const ui = await mountHvbvScreen('UIMyHeroBag', host);
        bag = { host, ui, page: targetPage || 'heroes', filter: 6 };
        ['Panel_sacristy', 'ListView_page2', 'Image_back5', 'Button_fashion', 'Button_library',
            'Panel_help', 'Panel_dueldisk_unlock', 'Panel_dueldisk', 'Button_main', 'Button_add', 'Button_left_0', 'Button_right_0',
            'Button_other', 'Button_explain', 'Button_back'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
        ui.show('Button_chip');
        ui.show('Button_help');
        ui.all('Image_diamond').forEach(el => ui.hide(el));
        ui.all('Text_rank').forEach(el => { el.textContent = ''; ui.hide(el); });

        // Giữ 100% bố cục CSB gốc UIMyHeroBag.csb cho hàng đáy:
        // 1) Panel_hero_num (Image_diamond_bg common_320.png + Text_diamond_num + Button_diamond_add common_321.png)
        // 2) Button_favor (ui_myherobag_32.png — "Duyên phận anh hùng")
        // 3) Button_refer (ui_myherobag_31.png — "Đội hình tiến cử")
        const heroNumPanel = ui.el('Panel_hero_num');
        if (heroNumPanel) {
            ui.show(heroNumPanel);
            heroNumPanel.style.zIndex = '16';
            heroNumPanel.style.pointerEvents = 'auto';
        }
        const diamTxt = ui.el('Text_diamond_num');
        if (diamTxt) {
            diamTxt.style.left = '14px';
            diamTxt.style.width = '122px';
            diamTxt.style.justifyContent = 'center';
            diamTxt.style.fontSize = '19px';
            diamTxt.style.color = '#ffffff';
            diamTxt.style.whiteSpace = 'nowrap';
        }
        const diamAdd = ui.el('Button_diamond_add');
        if (diamAdd) {
            ui.show(diamAdd);
            diamAdd.style.zIndex = '18';
            diamAdd.title = 'Mở rộng sức chứa Túi Anh Hùng';
            ui.click(diamAdd, () => {
                const ownedCnt = getOwnedBagInstances(6).length;
                openComicConfirmModal({
                    title: 'Túi Anh Hùng',
                    desc: `Hiện tại: ${ownedCnt}/500 anh hùng.\nSức chứa Túi Anh Hùng đã được mở sẵn tối đa 500 ô miễn phí (bản gốc: 350 ô khởi đầu + tối đa 30 lần mở × 5 ô).`,
                    confirmLabel: 'Đã hiểu',
                    hideCancel: true,
                });
            });
        }
        const favorBtn = ui.el('Button_favor');
        if (favorBtn) {
            ui.show(favorBtn);
            favorBtn.style.zIndex = '16';
            favorBtn.title = 'Duyên phận anh hùng (Hảo Cảm)';
            ui.click(favorBtn, () => {
                openHeroFavor(async () => {
                    originalHeroes = null;
                    originalCatalogPromise = null;
                    await loadOriginalHeroCatalog(true);
                    renderBag();
                    syncFavorReddot();
                }).catch(err => showToast(err.message || 'Không mở được Duyên phận anh hùng', true));
            });
        }
        const referBtn = ui.el('Button_refer');
        if (referBtn) {
            ui.show(referBtn);
            referBtn.style.zIndex = '16';
            referBtn.title = 'Đội hình tiến cử';
            ui.click(referBtn, () => {
                openStrongerRefer().catch(err => showToast(err.message || 'Không mở được Đội hình tiến cử', true));
            });
        }
        // UIMyHeroBag.lua:89 — chỉ hiện khi đủ cấp 130 và đã mở khóa Viện Quân
        let vehicleOpen = false;
        GameApi.getOriginalSupportVehicle().then((v) => {
            vehicleOpen = v.reliefUnlocked && v.playerLevel >= v.strengthenNeedLevel;
            ui.show('Button_support_vehicle', vehicleOpen && bag.page === 'heroes');
        }).catch(() => null);
        // F30: Nút Chiến Xa (UIMyHeroHelpUp / UIMyHeroHelpExchange — đặt dưới Panel_hero_num, dùng nút HVBV chuẩn)
        const vehicleBtn = document.createElement('button');
        vehicleBtn.type = 'button';
        vehicleBtn.dataset.n = 'Button_support_vehicle';
        vehicleBtn.className = 'hvu hvu-btn hvu-clickable';
        vehicleBtn.title = 'Chiến Xa / Thần Giáp Cơ (Luật 100)';
        vehicleBtn.style.cssText = `position:absolute;left:46px;bottom:112px;width:178px;height:48px;border:none;`
            + `background:url('${uiTex('common_10.png')}') center/100% 100% no-repeat;color:#fff;`
            + 'font:900 18px/1 HVBV-UTM,sans-serif;text-shadow:-1.5px 0 #3a1904,1.5px 0 #3a1904,0 -1.5px #3a1904,0 1.5px #3a1904;z-index:18;cursor:pointer';
        vehicleBtn.textContent = 'Chiến Xa';
        vehicleBtn.onclick = (ev) => {
            ev.stopPropagation();
            openSupportVehicleModal(async () => {
                originalHeroes = null;
                originalCatalogPromise = null;
                await loadOriginalHeroCatalog(true);
                renderBag();
            }).catch(err => showToast(err.message || 'Không mở được Chiến Xa', true));
        };
        ui.root.appendChild(vehicleBtn);
        const syncFavorReddot = () => {
            if (!favorBtn) return;
            GameApi.getOriginalFavor().then((fav) => {
                const hasRed = (fav?.heroes || []).some(h => h.hasClaimableMilestone);
                let dot = favorBtn.querySelector('.hv-favor-dot');
                if (hasRed && !dot) {
                    dot = document.createElement('span');
                    dot.className = 'hv-favor-dot';
                    dot.style.cssText = 'position:absolute;right:12px;top:14px;width:18px;height:18px;border-radius:50%;background:#ff2b2b;border:2px solid #fff;box-shadow:0 0 8px rgba(255,43,43,.85);pointer-events:none;z-index:20';
                    favorBtn.appendChild(dot);
                } else if (!hasRed && dot) {
                    dot.remove();
                }
            }).catch(() => {});
        };
        bag.syncFavorReddot = syncFavorReddot;
        syncFavorReddot();
        ui.show('Button_form');
        // Căn cân đối dải 7 hệ + Bày trận đều 2 mép trái/phải trong khung 690px
        const typeCenters = {
            Button_type_6: 66, Button_type_1: 138, Button_type_2: 210,
            Button_type_3: 282, Button_type_4: 354, Button_type_5: 426,
            Button_type_7: 498,
        };
        Object.entries(typeCenters).forEach(([name, center]) => {
            const button = ui.el(name);
            if (button) button.style.left = `${center - 30}px`;
        });
        const formButton = ui.el('Button_form');
        if (formButton) {
            formButton.style.left = '554px';
            formButton.style.width = '122px';
            formButton.style.height = '64px';
            formButton.style.bottom = '11.8px';
        }
        // Bày trận phải dùng cùng một màn UILine từ cả tab Anh Hùng và Thư Viện.
        ui.click('Button_form', () => withActionLock(async () => {
            try {
                await openLine({
                    onSaved: async () => {
                        originalHeroes = null;
                        originalCatalogPromise = null;
                        await loadOriginalHeroCatalog();
                        renderBag();
                    }
                });
            } catch (error) {
                showToast(error.message || 'Không mở được Bày Trận', true);
            }
        }));
        // 4 thẻ gốc trên ListView_wide của UIMyHeroBag: Button_equip (Anh Hùng), Button_item (Thư Viện), Button_chip (Duel Disk), Button_help (Thánh Đường)
        const heroBagWidgets = ['ListView_page1', 'Panel_hero_num', 'Image_diamond_bg', 'Text_diamond_num', 'Button_form',
            'Button_type_1', 'Button_type_2', 'Button_type_3', 'Button_type_4', 'Button_type_5', 'Button_type_6', 'Button_type_7', 'Image_type_bg', 'Image_back_bg'];
        const syncTopTabs = () => {
            const heroTab = ui.el('Button_equip');
            const libTab = ui.el('Button_item');
            const diskTab = ui.el('Button_chip');
            const hallowsTab = ui.el('Button_help');
            const paintTab = (btn, textName, label, on) => {
                if (!btn) return;
                ui.show(btn, true);
                btn.style.backgroundImage = `url('${uiTex(on ? 'common_39.png' : 'common_40.png')}')`;
                const t = btn.querySelector(`[data-n="${textName}"]`) || btn.querySelector('.hvu-text');
                if (t) {
                    t.textContent = label;
                    t.style.color = on ? '#ffe873' : '#e5dec8';
                    t.style.whiteSpace = 'nowrap';
                    // Text_* neo giữa nút 168px trong CSB
                    t.style.left = '0';
                    t.style.width = '100%';
                    t.style.justifyContent = 'center';
                    t.style.textAlign = 'center';
                    if (label.length >= 10) t.style.fontSize = '21px';
                }
            };
            paintTab(heroTab, 'Text_equip', 'Anh Hùng', bag.page === 'heroes');
            paintTab(libTab, 'Text_item', 'Thư Viện', bag.page === 'library');
            if (libTab) {
                let libDot = libTab.querySelector('.cl-lib-dot');
                if (!libDot) {
                    libDot = document.createElement('span');
                    libDot.className = 'cl-lib-dot';
                    libDot.style.cssText = 'display:none;position:absolute;right:4px;top:4px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);pointer-events:none;z-index:8';
                    libTab.appendChild(libDot);
                }
                libDot.style.display = Number(originalCodex?.claimableGems || 0) > 0 ? 'block' : 'none';
            }
            paintTab(diskTab, 'Text_chip', 'Duel Disk', bag.page === 'dueldisk');
            paintTab(hallowsTab, 'Text_help', 'Thánh Đường', bag.page === 'hallows');
            const onSpecial = bag.page === 'dueldisk' || bag.page === 'hallows';
            const onHeroesOnly = bag.page === 'heroes';
            heroBagWidgets.forEach(n => ui.all(n).forEach(el => ui.show(el, !onSpecial)));
            // Chuẩn UIMyHeroBag.lua:1610-1715: Button_favor, Button_refer, Button_support_vehicle & Button_diamond_add chỉ hiện trên tab Anh Hùng
            ui.show('Button_favor', onHeroesOnly);
            ui.show('Button_support_vehicle', onHeroesOnly && vehicleOpen);
            ui.show('Button_refer', onHeroesOnly);
            ui.show('Button_diamond_add', onHeroesOnly);
            if (bag.page !== 'dueldisk') hideDuelDiskInHeroBag(ui);
            if (bag.page !== 'hallows') hideHallowsInHeroBag(ui);
        };
        bag.syncTopTabs = syncTopTabs;
        ui.click('Button_equip', () => {
            if (bag.page === 'heroes') return;
            bag.page = 'heroes';
            syncTopTabs();
            renderBag();
        });
        ui.click('Button_item', async () => {
            if (bag.page === 'library') return;
            bag.page = 'library';
            syncTopTabs();
            if (originalCodex) renderBag();
            try { originalCodex = await GameApi.getOriginalHeroCodex(); } catch { /* dùng dữ liệu catalog làm nền */ }
            if (bag.page === 'library') renderBag();
        });
        ui.click('Button_chip', async () => {
            if (bag.page === 'dueldisk') return;
            bag.page = 'dueldisk';
            syncTopTabs();
            await mountDuelDiskInHeroBag(ui);
        });
        ui.click('Button_help', async () => {
            if (bag.page === 'hallows') return;
            bag.page = 'hallows';
            syncTopTabs();
            await mountHallowsInHeroBag(ui);
        });
        syncTopTabs();
        // lọc theo 7 hệ HeroRace trong TAB_Hero gốc
        bag.filter = 6; // Button_type_6 trong game gốc là Tất cả
        Object.entries(RACE_BTN).forEach(([btn, race]) => ui.click(btn, () => {
            if (bag.filter === race) return;
            bag.filter = race;
            renderBag();
        }));
        ui.show('Button_type_7');
        document.addEventListener('classic:follower-rank', loadFollowerRanks);
        document.addEventListener('classic:state', () => {
            if (bag && bag.host.style.display !== 'none' && (bag.page === 'heroes' || bag.page === 'library')) {
                renderBag();
            }
        });
    }
    bag.host.style.display = '';
    if (bag.syncTopTabs) bag.syncTopTabs();
    renderBag();
    loadFollowerRanks();
    GameApi.getOriginalHeroCodex().then(cx => {
        originalCodex = cx;
        if (bag?.syncTopTabs) bag.syncTopTabs();
        if (bag?.page === 'library') renderBag();
    }).catch(() => {});
}

/** RankCache.getFollowerRankbyHeroid: nhãn "Hạng x Toàn SV" dưới ô tướng. */
function loadFollowerRanks() {
    GameApi.getFollowerRank().then(({ entries }) => {
        const next = new Map((entries || []).filter(e => e.mine).map(e => [e.heroInstanceId, e.rank]));
        const changed = next.size !== followerRanks.size || [...next].some(([id, rank]) => followerRanks.get(id) !== rank);
        followerRanks = next;
        if (changed && bag?.page === 'heroes') renderBag();
    }).catch(() => { /* chưa tải được thì tạm không có nhãn */ });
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
    if (bag?.page === 'dueldisk') {
        mountDuelDiskInHeroBag(bag.ui);
        return;
    }
    const { ui } = bag;
    const list = ui.el('ListView_page1');
    if (!list) return;
    const keep = list.scrollTop;
    list.innerHTML = '';
    // Catalog có 98 entry nguồn, nhưng chỉ 96 entry là tướng người chơi có thể sở hữu.
    // Placeholder (12408) và NPC Boss Guild (52512) không được xuất hiện như tướng có thể chọn.
    const playableHeroes = (originalHeroes || []).filter(h => h.playable === true);
    const isLibrary = bag.page === 'library';
    const codexById = new Map((originalCodex?.entries || []).map(e => [Number(e.originalHeroId), e]));
    const allOwnedInstances = isLibrary ? [] : getOwnedBagInstances(6);
    const heroes = isLibrary
        ? [...playableHeroes].sort((a, b) => (bookLevel(b) - bookLevel(a))
            || (Number(b.handbook?.order || 0) - Number(a.handbook?.order || 0)) || (a.id - b.id)).filter(h => bag.filter === 6 || Number(h.race) === bag.filter)
        : (bag.filter === 6 ? allOwnedInstances : allOwnedInstances.filter(h => Number(h.race) === bag.filter));

    Object.entries(RACE_BTN).forEach(([btn, race]) => {
        const b = ui.el(btn);
        if (b) b.style.filter = bag.filter && bag.filter !== race ? 'grayscale(1) brightness(.7)' : '';
    });

    // nhãn hạng Grand thò xuống dưới ô: giãn hàng để không che ô bên dưới
    list.style.rowGap = !isLibrary && heroes.some(h => followerRankLabel(followerRanks.get(h.instanceId))) ? '18px' : '';
    list.classList.toggle('hv-book', isLibrary);
    let bookGroup = 0;
    heroes.forEach(h => {
        if (isLibrary && bookLevel(h) !== bookGroup) {
            bookGroup = bookLevel(h);
            const head = ui.clone('Panel_race_typeshow');
            if (head) {
                head.img('Image_race_typeshow', `${ICON}HeroQuality/herorace_${bookGroup}.png`);
                list.appendChild(head.root);
            }
        }
        const el = isLibrary ? bookHeroCell(ui, h) : originalHeroCell(ui, h);
        if (!el) return;
        if (isLibrary) {
            const entry = codexById.get(Number(h.id));
            const unlocked = entry ? !!entry.unlocked : !!h.owned;
            el.classList.toggle('hv-unowned', !unlocked);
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
                            if (bag?.syncTopTabs) bag.syncTopTabs();
                            await refreshState();
                            renderBag();
                            await showRewardPopup(r, {
                                title: 'THƯỞNG THƯ VIỆN',
                                subtitle: r.heroName || '',
                                fallbackItems: [{ itemId: 8002, name: 'Kim Cương', icon: 8002, quality: 5, count: r.gemsAwarded || entry.rewardGems }],
                            });
                        } catch (err) {
                            showToast(err.message || 'Không nhận được thưởng Thư Viện', true);
                        }
                    });
                };
                el.appendChild(badge);
            }
        }
        el.onclick = (ev) => {
            ev.stopPropagation();
            if (isLibrary) {
                openOriginalCodex(h.id, async () => {
                    originalCodex = await GameApi.getOriginalHeroCodex().catch(() => originalCodex);
                    if (bag?.syncTopTabs) bag.syncTopTabs();
                    renderBag();
                }).catch(error => showToast(error.message || 'Không mở được Đồ Giám tướng', true));
            } else {
                openOriginalHeroDetail(h, h.instanceId)
                    .catch(error => showToast(error.message || 'Không mở được hồ sơ tướng', true));
            }
        };
        list.appendChild(el);
    });
    list.scrollTop = keep;
    const ownedTotal = playableHeroes.filter(h => h.owned).length;
    if (isLibrary) {
        const unlockedCount = originalCodex?.unlockedCount ?? ownedTotal;
        const bagSummary = ui.el('Text_diamond_num');
        if (bagSummary) bagSummary.textContent = `${unlockedCount}/${playableHeroes.length}`;
    } else {
        const bagSummary = ui.el('Text_diamond_num');
        if (bagSummary) {
            bagSummary.textContent = bag.filter === 6
                ? `${allOwnedInstances.length}/500`
                : `${heroes.length}/${allOwnedInstances.length}`;
        }
    }
}


/** UIMyHeroBag.lua:getQualityLevel — nhóm độ hiếm trong Thư Viện, 6 = Hỗn Loạn. */
function bookLevel(h) {
    const q = Number(h.quality || 0);
    if (q <= 8) return 1;
    if (q <= 12) return 2;
    if (q <= 16) return 3;
    if (q <= 17) return 4;
    return Number(h.race) === 7 ? 6 : 5;
}

/** UIMyHeroBag.lua:getSpriteFrame — khung viền ô lớn. */
function bookFrame(h) {
    const star = Number(h.initialStar || 1);
    const q = Number(h.quality || 0);
    if (star < 5) return star - 1;
    if (q <= 16) return 4;
    if (q <= 17) return 5;
    return Number(h.race) === 7 ? 7 : 6;
}

/** UIMyHeroBag.lua:updateHeroBook — ô lớn của Thư Viện (Panel_heroitem_big). */
function bookHeroCell(ui, h) {
    const row = ui.clone('Panel_heroitem_big');
    if (!row) return null;
    const el = row.root;
    el.classList.remove('hvu-hide');
    el.classList.add('hv-cell');
    const book = h.handbook || {};
    row.img('Image_bg', `${ICON}HeroQuality/quality_${Number(book.quality || 1)}.png`);
    row.img('Image_icon', `${ICON}HeroRewardHead/herorewardhead_${h.modelId}.png`);
    row.img('Image_quality_frame', `${ICON}HeroQuality/quality_frame_${bookFrame(h)}.png`);
    row.img('Image_race_type', uiTex(RACE_ICONS[h.race] || 'common_33.png'));
    row.hide('Image_line');
    row.text('Text_lv', String(book.level || 1));
    starPanels(row, 'Panel_star', 'Panel_star_high', Number(book.star || h.initialStar || 1));
    row.img('Image_aptitude', `${ICON}UIAttribute/attribute_${Number(h.isCoreHero) === 1 ? '1001' : '1000'}.png`);
    // Chữ neo giữa, biểu tượng bám mép trái của chữ như Cocos; chỉ thay phần chữ để giữ biểu tượng con
    const apt = row.el('Text_aptitude');
    if (apt) {
        const icon = row.el('Image_aptitude');
        apt.textContent = `Tư chất:${h.showQuality || h.quality || ''}`; // TAB_Describe[2918]
        if (icon) apt.appendChild(icon);
        apt.style.left = '91px';
        apt.style.width = 'auto';
        apt.style.whiteSpace = 'nowrap';
        apt.style.transform = 'translateX(-50%)';
    }
    el.title = `${h.originalName || h.name || 'Tướng'} • ${h.owned ? 'Đã sở hữu' : 'Chưa sở hữu'} • ${h.raceName || ''} • ${h.typeName || ''} • ID ${h.id}`;
    return el;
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
    const rankLabel = isInstance ? followerRankLabel(followerRanks.get(h.instanceId)) : '';
    row.show('Image_rank', Boolean(rankLabel));
    if (rankLabel) {
        row.show('Text_rank', true);
        fitText(row, 'Text_rank', rankLabel, 108);
    }
    const lineTag = row.el('Image_line');
    if (lineTag) {
        lineTag.classList.toggle('hvu-hide', isLibrary || !h.deployedInFormation);
    }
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
    star: [],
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
    ui.hide('Panel_resonance'); // renderOriginalCulture hiện lại khi tướng ở trong ô Cộng Hưởng
    // Trùng sinh chỉ ở trang Dưỡng, từ Lv.2 (UIMyHero.lua showBaseinfo / showEquip / showGift...)
    const lvNow = Number(originalDetail?.progression?.currentLevel || 1);
    ui.show('Button_rebirth', tab === 'culture' && Boolean(originalDetail?.instanceId) && lvNow > 1);
    TABS.forEach(({ btn, key, tex }) => ui.img(btn, uiTex(tex[key === tab ? 1 : 0])));
}

/**
 * UIMyHero.drawBtns: trang nào hiện và nút nằm ở đâu.
 * Thức Tỉnh ẩn từ 13★ (chuyển sang Giải Phóng) → Thiên Phú, Bảo Khí, Giải Phóng dồn lên. Thiên Phú / Bảo Khí từ 6★.
 */
function layoutOriginalTabs(ui, stars, maxStar) {
    const home = {};
    TABS.forEach(({ btn }) => {
        const el = ui.el(btn);
        if (!el) return;
        if (!el.dataset.homeBottom) el.dataset.homeBottom = el.style.bottom;
        home[btn] = el.dataset.homeBottom;
    });
    const starOn = stars < 13 && stars < maxStar;
    const visible = {
        culture: true, equip: true, star: starOn,
        gift: stars >= 6, treasure: stars >= 6, next: stars >= 13 && stars < 23,
    };
    TABS.forEach(({ btn, key }) => ui.show(btn, visible[key]));
    const place = (btn, at) => { const el = ui.el(btn); if (el && home[at]) el.style.bottom = home[at]; };
    place('Button_gift', starOn ? 'Button_gift' : 'Button_star');
    place('Button_treasure', starOn ? 'Button_treasure' : 'Button_gift');
    place('Button_next', starOn ? 'Button_next' : 'Button_treasure');
    return visible;
}

/**
 * Dấu "Thẻ Trung Tâm" (uieffect_107). UIMyHero.lua:1141 chỉ hiện dưới Lv.150 vì sau đó chỗ này là huy hiệu Tùy Tùng;
 * chủ dự án muốn luôn thấy, nên khi có huy hiệu thì dời xuống ngay dưới nó.
 */
function placeCoreMark(current) {
    const fx = current.fxOverlay;
    if (!fx) return;
    fx.clearTag('rare');
    if (!current.isCoreHero) return;
    const badge = current.ui.el('Button_follow');
    const y = badge && !badge.classList.contains('hvu-hide') ? 985 : 1098;
    fx.play(107, 142, y, { anim: 'holdon', loop: true, scale: 0.64, z: 2, tag: 'rare' });
}

/** windows_action_0..5: bảng bên trái trượt vào trong 10 khung hình. */
function slideOriginalPanel(ui, tab) {
    const names = { culture: ['Panel_culture'], equip: ['Panel_equip'], gift: ['Panel_aid', 'Panel_gift'], star: ['Panel_star_up'], treasure: ['Panel_tre_info'], next: ['Panel_next_info'] }[tab] || [];
    names.forEach(n => {
        const el = ui.el(n);
        if (!el) return;
        el.classList.remove('hv-tab-slide');
        void el.offsetWidth;
        el.classList.add('hv-tab-slide');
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
    const heroType = Number(sourceData?.source?.HeroType || hero.heroType || 2);
    const typeTex = HERO_TYPE_ICONS[heroType] || 'common_29.png';
    const typeInfo = sourceData?.source?.s_HeroTypeInfo || hero.roleName || HERO_TYPE_NAMES[heroType] || 'Chiến sĩ';
    ui.img('Image_culture_attribute', uiTex(typeTex));
    ui.text('Text_cul_attribute_des', typeInfo);
    const showQual = sourceData?.source?.s_ShowQuality || hero.showQuality || sourceData?.source?.Quality || '';
    // UIMyHero.lua:1142: chỉ xét IsCoreHero, 5 sao hay tư chất cao chưa chắc là thẻ trung tâm
    const isCoreHero = Number(sourceData?.source?.IsCoreHero ?? hero.isCoreHero ?? 0) === 1;
    ui.show('Image_aptitude', Boolean(showQual));
    if (showQual) {
        ui.img('Image_aptitude', `${ICON}UIAttribute/attribute_${isCoreHero ? '1001' : '1000'}.png`);
    }
    ui.show('Text_aptitude_des', Boolean(showQual));
    if (showQual) ui.text('Text_aptitude_des', `Tư chất:${showQual}`); // TAB_Describe[2918]
    if (originalDetail?.ui === ui) {
        originalDetail.isCoreHero = isCoreHero;
        placeCoreMark(originalDetail);
    }
    ui.show('Button_culture_mark', true);
    ui.click('Button_culture_mark', () => openNativeAttributePopup(hero, progression, sourceData));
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
    ui.text('Text_lifenumber', hpVal == null ? '—' : fmt(hpVal));
    ui.text('Text_cul_attacknumber', atkVal == null ? '—' : fmt(atkVal));
    ui.text('Text_defensenumber', defVal == null ? '—' : fmt(defVal));
    ui.text('Text_speednumber', spdVal == null ? '—' : fmt(spdVal));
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
    // UIMyHero.setResonateState: tướng trong ô Cộng Hưởng không tăng cấp, không quay lại
    const resonating = Boolean(progression?.inResonance);
    ui.show('Panel_resonance', resonating);
    if (resonating) ui.hide('Button_rebirth');
    ui.show('Button_lv_up', showAction && !resonating);
    ui.show('Panel_money', canLevelUp && !resonating); // UIMyHero.drawBaseInfo: chạm trần bậc thì ẩn chi phí, UIMyHeroAdvance mới hiện
    ui.show('Image_lv_max', owned && !!progression && !canLevelUp);
    // Chạm trần sao: nút dẫn sang trang Thức Tỉnh
    const starTabOn = ui.el('Button_star') && !ui.el('Button_star').classList.contains('hvu-hide');
    const goStar = owned && !!progression && !showAction && starTabOn;
    ui.show('Button_goto_star', goStar);
    if (goStar) ui.click('Button_goto_star', () => ui.el('Button_star').click());
    if (showAction) {
        const p = state.data?.profile || {};
        if (canBreakthrough && !canLevelUp) {
            ui.text('Text_lv_up', 'Tiến bậc'); // TAB_Describe[133]
        } else {
            const plan = planOriginalLevelUp(level, maxLevel, expTable, p.heroExp, p.gold);
            ui.text('Text_heroexp_num', `${fmtCompact(p.heroExp)}/${fmtCompact(plan.exp)}`);
            ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(plan.gold)}`);
            // UIMyHero: đủ → xanh (49,218,104), thiếu → đỏ (255,96,96)
            const expEl = ui.el('Text_heroexp_num');
            const goldEl = ui.el('Text_coins_num');
            if (expEl) expEl.style.color = Number(p.heroExp || 0) < plan.exp ? 'rgb(255,96,96)' : 'rgb(49,218,104)';
            if (goldEl) goldEl.style.color = Number(p.gold || 0) < plan.gold ? 'rgb(255,96,96)' : 'rgb(49,218,104)';
            // TAB_Describe[132] "Tăng cấp" / [22] "Tăng %s cấp"
            ui.text('Text_lv_up', plan.n > 1 ? `Tăng ${plan.n} cấp` : 'Tăng cấp');
        }
    }
}

/**
 * UIMyHero:getHeroCanLvUp — một lần bấm "Tăng cấp" lên tối đa 5 cấp, chỉ tính những cấp đủ EXP Tướng + Vàng
 * và không vượt trần min(sao, bậc). Không đủ cấp nào thì trả về chi phí của 1 cấp kế tiếp (n = 0).
 */
function planOriginalLevelUp(level, maxLevel, expTable, haveExp, haveGold) {
    let lv = Number(level || 1);
    const cap = Number(maxLevel || lv);
    let n = 0, exp = 0, gold = 0;
    haveExp = Number(haveExp || 0);
    haveGold = Number(haveGold || 0);
    while (n < 5 && lv < cap) {
        const row = expTable?.get(lv) || { exp: 0, gold: 0 };
        const needExp = Number(row.exp || 0), needGold = Number(row.gold || 0);
        if (haveExp - exp < needExp || haveGold - gold < needGold) {
            if (n === 0) { exp = needExp; gold = needGold; }
            break;
        }
        exp += needExp; gold += needGold; n++; lv++;
    }
    return { n, exp, gold };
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
    ui.text('Text_lifenumber', '—');
    ui.text('Text_cul_attacknumber', '—');
    ui.text('Text_defensenumber', '—');
    ui.text('Text_speednumber', '—');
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
        box.classList.add('hv-click');
        box.onclick = (ev) => { ev.stopPropagation(); openNativeSkillTips(skill, 1, null); };
    }
}


function renderOriginalDetail() {
    const current = originalDetail;
    if (!current || current.closed) return;
    const { ui, hero } = current;
    const curStars = Number(current.progression?.currentStars || current.stars || hero.stars || hero.initialStar || 1);
    const tabVisible = layoutOriginalTabs(ui, curStars, Number(current.progression?.availableStarLevels || 23));
    if (!tabVisible[current.tab]) current.tab = 'culture'; // showStar / showGift / showTreasure: trang đã ẩn thì về Dưỡng
    const { tab } = current;
    setOriginalTab(ui, tab);
    if (current.slidTab !== tab) { current.slidTab = tab; slideOriginalPanel(ui, tab); }

    const instanceId = current.instanceId;
    const owned = Number.isSafeInteger(instanceId) && instanceId > 0;
    if (ui.overlay) ui.overlay.dataset.instanceId = owned ? String(instanceId) : ''; // cho dẫn đường tân thủ biết đang xem tướng nào
    bindOriginalHeroLock(ui, instanceId);
    // UIMyHero.lua:1404-1432 — tướng từ 18★ trở lên hiện biểu tượng Hình thái (Vạn Giải / Quy Nhận) ngay trong tab Bồi Dưỡng
    if (owned && curStars >= 18) {
        if (current.nextStarStatus && Number(current.nextStarStatus.currentStars) === curStars) {
            syncHeroShapeBadge(ui, {
                instanceId,
                status: current.nextStarStatus,
                onChanged: async (updated) => {
                    current.nextStarStatus = updated;
                    current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId).catch(() => current.progression);
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    renderOriginalDetail();
                },
            });
        } else if (!current.nextStarLoading) {
            current.nextStarLoading = true;
            GameApi.getOriginalHeroNextStar(instanceId).then((st) => {
                if (originalDetail !== current || current.closed) return;
                current.nextStarStatus = st;
                syncHeroShapeBadge(ui, {
                    instanceId,
                    status: st,
                    onChanged: async (updated) => {
                        current.nextStarStatus = updated;
                        current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId).catch(() => current.progression);
                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        renderOriginalDetail();
                    },
                });
            }).catch(() => {}).finally(() => { current.nextStarLoading = false; });
        }
    } else {
        ui.hide('Image_next_puls_bg');
    }
    const refreshAfterExpansion = async () => {
        try {
            if (owned) current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId);
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            renderOriginalDetail();
        } catch { /* bỏ qua */ }
    };
    bindOriginalHeroExpansions(ui, owned ? instanceId : null, tab, refreshAfterExpansion, {
        fxOverlay: current.fxOverlay, quality: Number(hero.quality || 0), race: Number(hero.race || 0),
        modelId: current.modelId || hero.modelId, baseModelId: hero.modelId,
        showStar: () => ui.el('Button_star')?.click(), // nút Thức Tỉnh trong màn Vũ Khí Độc Quyền
    }).then(() => { if (originalDetail === current && current.tab === 'culture') placeCoreMark(current); });
    bindResonanceChain(ui, owned ? instanceId : null, hero);
    starPanels(ui, 'Panel_main_star', 'Panel_main_star_high', curStars);

    if (tab === 'culture') {
        ui.hide('Button_soul');
        current.fxOverlay?.clearPrefix('tab:');
        clearOriginalCanonicalTab(ui);
        renderOriginalCulture(ui, hero, current.progression, owned,
            current.progressionLoading, current.progressionError, current.sourceData, current.expTable);
        return;
    }

    if (!owned) {
        ui.hide('Button_soul');
        current.fxOverlay?.clearPrefix('tab:');
        hideOriginalHeroActions(ui);
        clearOriginalCanonicalTab(ui);
        showOriginalTabMessage(ui, 'Tướng chưa có bản thể sở hữu. Chức năng phát triển chỉ mở sau khi nhận tướng.');
        return;
    }
    if (tab !== 'equip') ui.hide('Button_soul');
    if (tab !== 'gift') ui.hide('Button_gift_mark');
    if (tab !== 'culture') current.fxOverlay?.clearTag('rare');
    if (tab !== 'next') current.fxOverlay?.clearPrefix('tab:lib:');
    renderOriginalCanonicalTab({
        ui,
        tab,
        instanceId,
        hero,
        progression: current.progression,
        fxOverlay: current.fxOverlay,
        onHeroChanged: async () => {
            try {
                current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId);
                const newStars = current.progression?.currentStars || hero.initialStar || 1;
                hero.stars = newStars;
                starPanels(ui, 'Panel_main_star', 'Panel_main_star_high', newStars);
                const smIcon = current.progression?.starModel?.iconId;
                if (smIcon && !hero.selectedModelId) {
                    const drawEl = ui.el('Image_draw');
                    if (drawEl) setBg(drawEl, `${ICON}HeroDraw/herodraw_${smIcon}.png`);
                }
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

/**
 * UIMyHero.drawBaseInfo: tướng tham gia Kế Thừa Trang Bị của Tháp Cộng Hưởng.
 * Tướng gốc → ảnh nhỏ giữa hai mắt xích (Panel_resonance_hero); tướng thừa kế → cặp gốc – con (Panel_resonance_equip).
 */
async function bindResonanceChain(ui, instanceId, hero) {
    const current = originalDetail;
    let group = null;
    let child = null;
    if (instanceId) {
        try {
            const groups = (await GameApi.getResonanceInherit())?.groups || [];
            group = groups.find(g => Number(g.parentHero?.instanceId) === instanceId) || null;
            if (!group) {
                group = groups.find(g => (g.children || []).some(c => Number(c.childHero?.instanceId) === instanceId)) || null;
                child = group?.children.find(c => Number(c.childHero?.instanceId) === instanceId)?.childHero || null;
            }
            if (group && !current.heroLayout) current.heroLayout = await loadLayout('ItemHero');
        } catch { group = null; }
    }
    if (originalDetail !== current || current.closed) return;
    ui.show('Panel_resonance_hero', Boolean(group && !child));
    ui.show('Panel_resonance_equip', Boolean(group && child));
    if (!group) return;
    const put = (panelName, slot, h) => {
        const host = ui.el(panelName)?.querySelector(`[data-n="${slot}"]`);
        if (!host || !h) return;
        host.innerHTML = '';
        host.appendChild(heroItemCell(current.heroLayout, {
            icon: heroHeadUrl(h.modelId), quality: 5, raceTex: RACE_ICONS[h.race], level: h.level, stars: h.stars,
        }));
        host.style.pointerEvents = 'auto';
        host.style.cursor = 'pointer';
        host.onclick = async (ev) => {
            ev.stopPropagation();
            // UIMyHero.openBaseHero / openSunHero: tướng gốc và tướng thừa kế mở hai dạng khác nhau của UIResonanceShow
            (await import('./resonance.js')).openResonanceShow(group, slot === 'Panel_children' ? child.instanceId : null, {
                fromHeroId: instanceId,
                openHero: openHeroByInstance,
                onChanged: async () => {
                    if (originalDetail !== current || current.closed) return;
                    current.progression = await GameApi.getOriginalHeroInstanceProgression(instanceId);
                    renderOriginalDetail();
                },
            });
        };
    };
    if (child) {
        put('Panel_resonance_equip', 'Panel_parent', group.parentHero);
        put('Panel_resonance_equip', 'Panel_children', child);
    } else put('Panel_resonance_hero', 'Panel_parent', group.parentHero);
}

/** Mở hồ sơ một bản thể tướng đang sở hữu từ màn khác (Tháp Cộng Hưởng, Cài kế thừa). */
export async function openHeroByInstance(instanceId) {
    await loadOriginalHeroCatalog();
    const hero = getOwnedBagInstances().find(h => Number(h.instanceId) === Number(instanceId));
    if (!hero) { showToast('Không tìm thấy tướng này', true); return; }
    await openOriginalHeroDetail(hero, hero.instanceId);
}

async function openOriginalHeroDetail(hero, preferredInstanceId = null) {
    if (originalDetail) originalDetail.close();
    const closeByNav = (ev) => { if (ev.target.closest?.('.hvu-btn,.hvu-clickable')) close(); };
    const ui = await openHvbvScreen('UIMyHero', {
        touchClose: false,
        onClose: () => {
            if (originalDetail?.fxOverlay) { originalDetail.fxOverlay.dispose(); originalDetail.fxOverlay = null; }
            if (originalDetail) originalDetail.closed = true;
            originalDetail = null;
            document.body.classList.remove('cl-hero-detail');
            document.getElementById('clHud')?.removeEventListener('click', closeByNav, true);
        }
    });
    // DlgManager._ui: màn tướng nằm trên màn nền nhưng dưới thanh chức năng UIMainHome
    if (getOpenHvbvScreenNames().length === 1) {
        ui.overlay.style.zIndex = '11';
        document.body.classList.add('cl-hero-detail');
        document.getElementById('clHud')?.addEventListener('click', closeByNav, true);
    }
    const fxOverlay = createUiSpineOverlay(ui.root, 18);
    let closed = false;
    const close = () => {
        if (closed) return;
        closed = true;
        if (fxOverlay) fxOverlay.dispose();
        if (originalDetail) { originalDetail.fxOverlay = null; originalDetail.closed = true; }
        ui.close();
    };
    const explicitId = Number(preferredInstanceId);
    const instanceRef = (Number.isSafeInteger(explicitId) && explicitId > 0)
        ? ((hero.instances || []).find(x => x && Number(x.instanceId ?? x.id) === explicitId) || { instanceId: explicitId })
        : (hero.instances || []).find(x => x && (x.instanceId != null || x.id != null));
    const instanceId = Number(instanceRef?.instanceId ?? instanceRef?.id);
    const current = {
        ui, hero, close, fxOverlay, tab: 'culture', closed: false,
        stars: Number(instanceRef?.stars || hero.stars || 0),
        modelId: hero.selectedModelId || instanceRef?.selectedModelId || null,
        instanceId: Number.isSafeInteger(instanceId) && instanceId > 0 ? instanceId : null,
        progression: null,
        progressionLoading: Number.isSafeInteger(instanceId) && instanceId > 0,
        progressionError: null,
        sourceData: null
    };
    originalDetail = current;
    ensureCss();

    // Tọa độ, cỡ chữ, vị trí nút: giữ nguyên UIMyHero.csb. Ở đây chỉ ẩn những phần Lua gốc ẩn cho tới khi có dữ liệu.
    ['Panel_resonance', 'Panel_resonance_hero', 'Panel_resonance_equip',
        'Button_follow', 'Panel_hero_unique',
        'Text_no_up', 'Button_aidproject', 'Panel_card', 'Panel_stand', 'Panel_force', 'Panel_aid',
        'Image_next_puls_bg', 'Image_lv_max', 'Image_all_show', 'Button_comment', 'Button_share',
        'Panel_expends', 'Panel_expends_high', 'Panel_star_now_high', 'Panel_star_next_high',
        'Panel_star_skill', 'Panel_skill_all_add', 'Text_star_go', 'Button_goto_star', 'Image_level_over']
        .forEach(name => ui.all(name).forEach(el => ui.hide(el)));
    // UIMyHero.showSetting: nút Cài đặt mở / đóng hộp có ổ khóa tướng
    ui.click('Button_all', () => ui.el('Image_all_show')?.classList.toggle('hvu-hide'));
    ui.show('Button_all', Boolean(current.instanceId));
    const settingBox = ui.el('Image_all_show');
    if (settingBox) settingBox.style.zIndex = '25'; // nổi trên ô Vũ Khí Độc Quyền
    // Xóa sạch chuỗi mẫu "%s星解锁" & placeholder Thức Tỉnh trước khi tải dữ liệu
    ['Text_sp_open', 'Text_stand_open', 'Text_force_open', 'Text_aid_name_des', 'Text_gift_name_des', 'Text_skill_att'].forEach(n => {
        ui.all(n).forEach(el => { el.textContent = ''; });
    });
    // Điều Trả đúng vị trí gốc: UIResearchChoice → Điều Trả Hàng Loạt (có thể chọn 1 tướng).
    const rbBtn = ui.el('Button_rebirth');
    ui.hide('Button_soul');
    if (rbBtn && current.instanceId) {
        rbBtn.title = 'Trùng Sinh (Hoàn 100% Vàng, EXP, Đá Tiến Bậc về Lv.1)';
        ui.click('Button_rebirth', () => openNativeRebirthPopup(current.instanceId, hero, current.progression, async () => {
            current.progression = await GameApi.getOriginalHeroInstanceProgression(current.instanceId);
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            renderOriginalDetail();
        }));
    }

    const initialModelId = hero.selectedModelId || instanceRef?.selectedModelId || null;
    const drawEl = ui.el('Image_draw');
    setBg(drawEl, initialModelId
        ? `${ICON}HeroDraw/herodraw_${initialModelId}.png`
        : (hero.drawAvailable ? heroDrawUrl(hero) : ''));
    // Phát thoại tướng chuẩn UIMyHero.lua:240 khi mở chi tiết hoặc chạm trực tiếp vào hình tướng
    playHeroVoice(hero);
    if (drawEl) {
        drawEl.classList.add('hv-hero-breathe');
        drawEl.style.pointerEvents = 'auto';
        drawEl.style.cursor = 'pointer';
        drawEl.onclick = (ev) => {
            ev.stopPropagation();
            playHeroVoice(hero, { debounceMs: 80 });
        };
    }
    const hasAltSkins = current.instanceId && Array.isArray(hero.models) && hero.models.length > 1;
    ui.show('Button_skin_btn', Boolean(hasAltSkins));
    if (hasAltSkins) {
        ui.click('Button_skin_btn', () => openNativeSkinPopup(current.instanceId, (equippedModelId) => {
            if (equippedModelId) {
                current.modelId = equippedModelId;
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
        box.classList.add('hv-click');
        box.onclick = (ev) => { ev.stopPropagation(); openNativeSkillTips(skill, 1, null); };
    }

    const showStatDelta = (beforeProg, afterProg) => {
        const b = beforeProg?.computedStats;
        const a = afterProg?.computedStats;
        if (!b || !a || !ui?.root) return;
        const parts = [];
        const dPwr = Math.round((a.combatPower || 0) - (b.combatPower || 0));
        const dHp = Math.round((a.hp || 0) - (b.hp || 0));
        const dAtk = Math.round((a.atk || 0) - (b.atk || 0));
        const dDef = Math.round((a.def || 0) - (b.def || 0));
        if (dPwr > 0) parts.push(`Lực chiến +${fmt(dPwr)}`);
        if (dHp > 0) parts.push(`HP +${fmt(dHp)}`);
        if (dAtk > 0) parts.push(`Công +${fmt(dAtk)}`);
        if (dDef > 0) parts.push(`Thủ +${fmt(dDef)}`);
        if (!parts.length) return;
        const pop = document.createElement('div');
        pop.className = 'hv-stat-delta';
        pop.textContent = parts.join('  •  ');
        ui.root.appendChild(pop);
        setTimeout(() => pop.remove(), 1500);
    };

    // Một bước "Tăng cấp" (tối đa 5 cấp theo UIMyHero:getHeroCanLvUp). Trả về false nếu phải dừng (hết tài nguyên / chạm trần).
    const levelUpStep = async (active) => {
        const current = active.progression;
        const p = state.data?.profile || {};
        const plan = planOriginalLevelUp(current.currentLevel, current.maxLevel, active.expTable, p.heroExp, p.gold);
        const updated = await GameApi.levelUpOriginalHeroInstance(active.instanceId, Math.max(1, plan.n));
        playLevelUpSfx(false);
        // Hiệu ứng tăng cấp gốc UIMyHero.lua:3731 (uieffect_20 tại Panel_effect_levelup) + bật chỉ số tăng
        active.fxOverlay?.play(20, 358, 648, { anim: 'animation', scale: 0.95, z: 8 });
        showStatDelta(current, updated);
        if (originalDetail !== active || active.closed) return false;
        active.progression = updated;
        await refreshState();
        document.dispatchEvent(new Event('classic:original-heroes-changed'));
        renderOriginalDetail();
        return Number(updated.currentLevel) < Number(updated.maxLevel);
    };

    // UIMyHero.lua:986 — tướng từ cấp 100 trở lên: giữ nút Tăng cấp để tự bấm lặp mỗi 0.3 giây
    let lvHold = null;
    const stopLvHold = () => {
        if (!lvHold) return;
        clearTimeout(lvHold.timer);
        lvHold.stopped = true;
        lvHold = null;
    };
    const lvBtn = ui.el('Button_lv_up');
    if (lvBtn) {
        lvBtn.addEventListener('pointerdown', () => {
            const active = originalDetail;
            const prog = active?.progression;
            if (!active || active.ui !== ui || !prog || state.actionBusy) return;
            if (Number(prog.currentLevel) < 100 || Number(prog.currentLevel) >= Number(prog.maxLevel)) return;
            stopLvHold();
            const hold = { fired: false, stopped: false, timer: null };
            lvHold = hold;
            const tick = async () => {
                if (hold.stopped) return;
                hold.fired = true;
                let keepGoing = false;
                await withActionLock(async () => {
                    try {
                        keepGoing = await levelUpStep(active);
                    } catch (error) {
                        showToast(error.message || 'Không thể tăng cấp tướng gốc', true);
                    }
                });
                if (!hold.stopped && keepGoing) hold.timer = setTimeout(tick, 300);
                else if (lvHold === hold) lvHold = null;
            };
            hold.timer = setTimeout(tick, 300);
            lvBtn._lvHold = hold;
        });
        ['pointerup', 'pointercancel', 'pointerleave'].forEach(type => lvBtn.addEventListener(type, stopLvHold));
    }

    ui.click('Button_lv_up', () => withActionLock(async () => {
        // Đã tự tăng cấp lặp do giữ nút → bỏ cú click khi thả tay
        if (lvBtn?._lvHold?.fired) { lvBtn._lvHold = null; return; }
        if (lvBtn) lvBtn._lvHold = null;
        const active = originalDetail;
        if (!active || active.ui !== ui || !active.instanceId) return;
        try {
            active.progressionLoading = true;
            active.progressionError = null;
            renderOriginalDetail();
            const current = active.progression;
            const atLevelCap = Number(current.currentLevel) >= Number(current.maxLevel);
            if (atLevelCap) {
                const nextExists = Number(current.availableBreakthroughLevels || 0)
                    > Number(current.currentBreakthrough || 0) + 1;
                if (!nextExists) throw new Error('Tướng đã đạt giới hạn đột phá theo dữ liệu APK.');
                active.progressionLoading = false;
                renderOriginalDetail();
                await openNativeAdvancePopup(active.instanceId, hero, current, async (newProg) => {
                    if (originalDetail !== active || active.closed) return;
                    active.fxOverlay?.play(20, 358, 648, { anim: 'animation', scale: 1.0, z: 8 });
                    showStatDelta(current, newProg);
                    active.progression = newProg;
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    renderOriginalDetail();
                });
                return;
            }
            active.progressionLoading = false;
            await levelUpStep(active);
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
    triggerFeatureGuide('hero_detail', { root: ui.root, delayMs: 280 });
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
