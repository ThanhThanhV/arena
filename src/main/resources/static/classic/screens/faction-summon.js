// Classic — Triệu Hồi Hệ (UIHighCall CSB gốc + UIHighCallCard + UICallShowTips):
// Tab 1: Triệu Hồi 4 Pha Lê Hệ gốc (Panel_card_1..4 + Panel_btn_1..4 xem tỉ lệ + UIHighCallCard)
// Tab 2: Chuyển Đổi 2 bước chuẩn UIHighCall.lua (Rút ứng viên → Lưu / Hủy trên Panel_operation)
// Tab 3: Tiệm Hệ 64 tướng 5★ gốc (Panel_hero 4 cột + UIShopBuy)
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playHeroVoice, playUiSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRewardModal, openRuleModal, openShopBuyModal } from '../core/confirm.js';
import { fmtCompact, refreshHeader, showToast, withActionLock } from '../core/state.js';
import { openShopCentre } from './misc.js';
import { mountSummonStorageToggle } from '../core/summon-storage.js';

const ICON_BASE = '/classic-game/res/icon/';
const IMG_BASE = '/classic-game/res/images/UIHighCall/';
const HEAD = `${ICON_BASE}HeroHead/herohead_`;
const DRAW = `${ICON_BASE}HeroDraw/herodraw_`;
const REWARD_HEAD = `${ICON_BASE}HeroRewardHead/herorewardhead_`;
const ITEM_IC = `${ICON_BASE}Item/item_`;
const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    7: 'common_382.png',
};
const RACE_NAMES = {
    1: 'Khoa Học',
    2: 'Ma Pháp',
    3: 'Chiến Đấu',
    4: 'Thần Minh',
    5: 'Ác Ma',
    7: 'Hỗn Loạn',
};
const CRYSTAL_META = [
    { id: 1, name: 'Khoa Học', color: '#38bdf8', rate: '5★: 15% • 4★: 85%', ensure: 10 },
    { id: 2, name: 'Ma Pháp', color: '#4ade80', rate: '5★: 15% • 4★: 85%', ensure: 10 },
    { id: 3, name: 'Chiến Đấu', color: '#f87171', rate: '5★: 15% • 4★: 85%', ensure: 10 },
    { id: 4, name: 'Thần / Ma', color: '#facc15', rate: '5★: 7% • 4★: 93%', ensure: 20 },
];
const CRYSTAL_FX_POS = { 1: [112, 425], 2: [273, 425], 3: [446, 425], 4: [594, 425] };

let activeUi = null;
let fxOverlay = null;
let spineHeroActors = { left: null, right: null };
let spineHeroReqSeq = { left: 0, right: 0 };
let itemHeroLayout = null;
let data = null;
let tab = 'call'; // 'call' | 'change' | 'exchange'
let crystalId = 1;
let changeFilter = 0; // 0 = all, 1, 2, 3
let shopRace = 0; // 0 = all, 1,2,3,4,5,7
let selectedInstanceId = null;
let busy = false;

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function scrubChinese(root) {
    root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|%s|^99999$|^Tên anh hùng$/.test((el.textContent || '').trim())) {
            el.textContent = '';
        }
    });
}

function clearSpineHero(side) {
    spineHeroReqSeq[side] += 1;
    if (spineHeroActors[side]) {
        spineHeroActors[side].done = true;
        spineHeroActors[side] = null;
    }
}

function mountHeroPortrait(el, modelId, side = null, x = 202, y = 636) {
    if (!el) return;
    el.style.backgroundImage = 'none';
    el.innerHTML = '';
    if (side) clearSpineHero(side);
    if (!modelId) return;

    const mountStaticFallback = () => {
        el.innerHTML = '';
        const img = document.createElement('img');
        img.src = `${DRAW}${modelId}.png`;
        img.alt = '';
        img.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:contain;object-position:center bottom;pointer-events:none;filter:drop-shadow(0 6px 14px rgba(0,0,0,.55))';
        img.onerror = () => { img.onerror = null; img.src = `${HEAD}${modelId}.png`; };
        el.appendChild(img);
    };

    // Chuẩn UIHighCall.lua:690-696,755-763: dựng mô hình Spine sống (holdon) trên bệ trái/phải; fallback tranh tĩnh nếu không tải được
    if (side && fxOverlay?.stage?.running) {
        const req = ++spineHeroReqSeq[side];
        fxOverlay.stage.loadData(`sanim_${modelId}`).then((skelData) => {
            if (!fxOverlay?.stage?.running || spineHeroReqSeq[side] !== req || tab !== 'change') return;
            const actor = fxOverlay.stage.addActor(skelData, x, y, side === 'right');
            if (actor) {
                actor.scale = 0.44;
                actor.z = 8;
                spineHeroActors[side] = actor;
            } else {
                mountStaticFallback();
            }
        }).catch(() => {
            if (spineHeroReqSeq[side] === req && tab === 'change') mountStaticFallback();
        });
        return;
    }
    mountStaticFallback();
}

async function openHeroQuickPreview(originalHeroId, heroName, stars = 5) {
    try {
        const src = await GameApi.getOriginalHeroSourceData(originalHeroId);
        const skills = [...(src?.skills || []), ...(src?.extraSkills || [])].slice(0, 4);
        const sections = skills.map((sk) => {
            const row = sk.levels?.[0];
            const nm = row?.values?.[18] || sk.name || 'Kỹ năng';
            const desc = row?.values?.[14] || sk.description || 'Kỹ năng đặc trưng của Anh Hùng.';
            return { heading: nm, body: desc };
        });
        if (!sections.length) {
            sections.push({ heading: `${heroName} (${stars}★)`, body: src?.biography || 'Anh Hùng 5★ chuẩn nguyên bản Học Viện Bá Vương.' });
        }
        await openRuleModal({ title: `${heroName} • ${stars}★`, sections });
    } catch {
        showToast(`${heroName} (${stars}★)`);
    }
}

function updateTopCurrencies(ui) {
    const coins = [ui.el('Image_coin_1'), ui.el('Image_coin_2'), ui.el('Image_coin_3')];
    const items = [
        { itemId: 1008, count: data?.magicCrystals ?? 0, tip: 'Bảo Thạch Ma Lực (dùng cho Triệu Hồi Hệ)' },
        { itemId: 1009, count: data?.transmuteOrders ?? 0, tip: 'Lệnh Xuyên Không (dùng cho Chuyển Đổi tướng 4–5★)' },
        { itemId: 8020, count: data?.heroCards ?? 0, tip: 'Thẻ Anh Hùng (dùng đổi tướng 5★ tại Tiệm Hệ)' },
    ];
    if (tab === 'exchange') {
        // Chuẩn UIHighCall.lua:166-177 — Tab Tiệm Hệ chỉ hiện 1 ô Thẻ Anh Hùng (8020) ở Image_coin_1, đặt gọn phía trên Image_banner
        coins.forEach((c, idx) => {
            if (!c) return;
            ui.show(c, idx === 0);
            if (idx === 0) {
                c.style.zIndex = '12';
                c.style.bottom = '1086px';
                const ic = c.querySelector('[data-n="Image_coin_icon"]');
                const num = c.querySelector('[data-n="Image_coin_icon_num"]');
                if (ic) ui.img(ic, `${ITEM_IC}8020.png`);
                if (num) num.textContent = fmtCompact(items[2].count);
                c.title = items[2].tip;
            }
        });
    } else {
        coins.forEach((c, idx) => {
            if (!c) return;
            ui.show(c, true);
            if (idx === 0) c.style.bottom = '1041px';
            const it = items[idx];
            const ic = c.querySelector('[data-n="Image_coin_icon"]');
            const num = c.querySelector('[data-n="Image_coin_icon_num"]');
            if (ic) ui.img(ic, `${ITEM_IC}${it.itemId}.png`);
            if (num) num.textContent = fmtCompact(it.count);
            c.title = it.tip;
        });
    }
}

/** Popup xem tỉ lệ & danh sách tướng của từng pha lê (UICallShowTips.csb — chuẩn UIHighCall.lua:310-315). */
async function openCrystalInfoPopup(cId) {
    const crystal = (data?.crystals || []).find(c => c.crystalId === cId);
    const meta = CRYSTAL_META.find(m => m.id === cId) || CRYSTAL_META[0];
    const ui = await openHvbvScreen('UICallShowTips', { touchClose: true });
    ui.overlay.style.zIndex = '1440';
    scrubChinese(ui.root);
    ['ListView_1', 'Panel_hero_0', 'Panel_title', 'Panel_hero_show'].forEach(n => ui.hide(n));

    const listEl = ui.el('ListView_hero');
    if (listEl) {
        listEl.innerHTML = '';
        listEl.style.display = 'flex';
        listEl.style.flexDirection = 'column';
        listEl.style.flexWrap = 'nowrap';
        listEl.style.gap = '12px';
        listEl.style.padding = '8px 6px';
        listEl.style.overflowY = 'auto';

        const addSection = (title, heroes) => {
            if (!heroes || !heroes.length) return;
            const sec = document.createElement('div');
            sec.style.cssText = 'width:100%;display:flex;flex-direction:column;gap:8px;flex:0 0 auto';
            const hd = document.createElement('div');
            hd.style.cssText = 'padding:5px 10px;border-radius:8px;background:rgba(120,76,28,.16);color:#5c3310;font:700 18px HVBV-UTM,sans-serif';
            hd.textContent = title;
            const grid = document.createElement('div');
            grid.style.cssText = 'display:grid;grid-template-columns:repeat(4,1fr);gap:10px;justify-items:center';
            heroes.forEach(h => {
                const box = document.createElement('div');
                box.className = 'hvu-clickable';
                box.style.cssText = 'width:100px;display:flex;flex-direction:column;align-items:center;gap:3px;cursor:pointer';
                const cell = heroItemCell(itemHeroLayout, {
                    size: 94,
                    quality: h.stars >= 5 ? 4 : 3,
                    icon: `${HEAD}${h.modelId}.png`,
                    raceTex: RACE_ICONS[h.race] || 'common_33.png',
                    stars: h.stars,
                });
                cell.style.position = 'relative'; cell.style.left = ''; cell.style.top = '';
                const nm = document.createElement('div');
                nm.style.cssText = 'width:100px;text-align:center;color:#5c3310;font:700 13px HVBV-UTM,sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
                nm.textContent = h.name;
                box.onclick = (ev) => {
                    ev.stopPropagation();
                    openHeroQuickPreview(h.originalHeroId, h.name, h.stars);
                };
                box.append(cell, nm);
                grid.appendChild(box);
            });
            sec.append(hd, grid);
            listEl.appendChild(sec);
        };

        const rate5 = cId === 4 ? '7%' : '15%';
        const rate4 = cId === 4 ? '93%' : '85%';
        const ensureN = crystal?.ensurePulls || meta.ensure || 10;
        const remPity = crystal?.remainingToPity ?? ensureN;
        // Chuẩn UICallShowTips.lua: hiện rõ bảo hiểm tích lũy + danh sách 5★ & 4★ (bấm vào từng tướng để xem kỹ năng)
        addSection(`${meta.name} — Anh Hùng 5★ (${rate5} • Còn ${remPity}/${ensureN} lượt bảo hiểm)`, crystal?.fiveStarHeroes || []);
        addSection(`${meta.name} — Anh Hùng 4★ (${rate4})`, crystal?.fourStarHeroes || []);
    }
    return ui;
}

/** Popup Triệu Hồi Thẻ Hệ 5★ chuẩn CSB gốc UIHighCallCard.csb (UIHighCallCard.lua). */
async function openHighCallCard() {
    const ui = await openHvbvScreen('UIHighCallCard', { touchClose: true });
    ui.overlay.style.zIndex = '1430';
    scrubChinese(ui.root);
    const linePanel = ui.root.querySelector('[data-n="Panel_line"]');
    if (linePanel) linePanel.classList.add('hvu-hide');

    const cardTips = ui.text('Text_tips', 'Dùng EXP Anh Hùng để triệu hồi Thẻ Hệ chắc chắn nhận Anh Hùng 5★ thuộc hệ đã chọn!');
    if (cardTips) {
        cardTips.classList.add('hvu-wrap');
        cardTips.style.left = '66px';
        cardTips.style.width = '588px';
        cardTips.style.height = '54px';
        cardTips.style.bottom = '918px';
        cardTips.style.fontSize = '17px';
        cardTips.style.lineHeight = '1.25';
        cardTips.style.textAlign = 'center';
        cardTips.style.justifyContent = 'center';
    }
    ui.text('Text_call', 'Triệu Hồi');
    const moneyIc = ui.el('Image_money');
    if (moneyIc) ui.img(moneyIc, `${ITEM_IC}8005.png`);

    let selectedCard = 1;
    const costs = [0, 1000, 1000, 1000, 2000, 2000];
    const cardNames = ['', 'Khoa Học 5★', 'Ma Pháp 5★', 'Chiến Đấu 5★', 'Thần Minh 5★', 'Ác Ma 5★'];

    const syncCards = () => {
        const expOwned = Number(data?.heroExp ?? 0);
        const costNow = costs[selectedCard] || 1000;
        const costNumEl = ui.text('Text_cost_num', fmtCompact(expOwned));
        if (costNumEl) costNumEl.style.color = expOwned >= costNow ? '#fff' : '#ff8a8a';
        for (let i = 1; i <= 5; i++) {
            const p = ui.el(`Panel_card_${i}`);
            if (!p) continue;
            p.classList.add('hvu-clickable');
            p.title = `${cardNames[i]} (${costs[i]} EXP)`;
            const sel = p.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', i !== selectedCard);
            const ic = p.querySelector('[data-n="Image_cost_icon"]');
            if (ic) ui.img(ic, `${ITEM_IC}8005.png`);
            const num = p.querySelector('[data-n="Text_cost_icon_num"]');
            if (num) {
                num.textContent = String(costs[i]);
                num.style.color = expOwned >= costs[i] ? '#fff' : '#ff8a8a';
            }
        }
    };
    for (let i = 1; i <= 5; i++) {
        const p = ui.el(`Panel_card_${i}`);
        if (p) ui.click(p, () => { selectedCard = i; syncCards(); });
    }
    syncCards();

    // Chuẩn UIHighCallCard.lua:56-71: giữ nguyên popup sau khi triệu hồi và cập nhật ngay EXP còn lại
    ui.click('Button_call', () => {
        runAction(async () => {
            const res = await GameApi.summonOriginalFactionCard(selectedCard);
            return res;
        }, 'Triệu hồi Thẻ Hệ 5★ thành công!', true, false, () => syncCards());
    });
    return ui;
}

function renderHighCall() {
    if (!activeUi || !data) return;
    const ui = activeUi;

    // 3 tab gốc trên Panel_three_btn (chuẩn UIHighCall.lua:784-794)
    const tabMap = [
        ['Button_call', 'call', 'Triệu Hồi Hệ', 1],
        ['Button_change', 'change', 'Chuyển Đổi', 2],
        ['Button_exchange', 'exchange', 'Tiệm Hệ', 3],
    ];
    let pageIdx = 1;
    tabMap.forEach(([btnName, key, label, idx]) => {
        if (tab === key) pageIdx = idx;
        const b = ui.el('Panel_three_btn')?.querySelector(`[data-n="${btnName}"]`);
        if (!b) return;
        b.style.filter = tab === key ? 'brightness(1.28) drop-shadow(0 0 6px rgba(255,216,102,.55))' : 'brightness(.72)';
        const t = b.querySelector('[data-n="Text_name"]');
        if (t) {
            t.textContent = label;
            t.style.color = tab === key ? '#ffe873' : '#d6d3d1';
            t.style.textShadow = '-1.5px 0 #1c0d04,1.5px 0 #1c0d04,0 -1.5px #1c0d04,0 1.5px #1c0d04';
            t.style.fontSize = '21px';
        }
    });

    // Đổi nền theo đúng tab (UIHighCall.lua:183, 187, 275, 433)
    const bgBack = ui.el('Image_highback');
    if (bgBack) ui.img(bgBack, `${IMG_BASE}call_high_${pageIdx}.png`);
    ui.show('Image_highfront', tab === 'call');

    ui.show('Panel_call', tab === 'call');
    ui.show('Panel_change', tab === 'change');
    ui.show('Panel_exchange', tab === 'exchange');
    ui.show('Button_gift', tab !== 'exchange');
    ui.show('Button_gift_1', tab === 'exchange');

    const cardShortcut = ui.el('Button_item');
    if (cardShortcut) ui.show(cardShortcut, tab === 'call');

    updateTopCurrencies(ui);

    if (tab !== 'call') fxOverlay?.clearPrefix('call:');
    if (tab !== 'change') {
        fxOverlay?.clearPrefix('change:');
        clearSpineHero('left');
        clearSpineHero('right');
    }

    if (tab === 'call') renderCallTab(ui);
    else if (tab === 'change') renderChangeTab(ui);
    else renderExchangeTab(ui);
}

function renderCallTab(ui) {
    const host = ui.el('Panel_call');
    if (!host) return;

    const crystals = data.crystals || [];
    const active = crystals.find(c => c.crystalId === crystalId) || crystals[0];
    if (active) crystalId = active.crystalId;
    const meta = CRYSTAL_META.find(m => m.id === crystalId) || CRYSTAL_META[0];

    // Chuẩn UIHighCall.lua:93-96,325-330: Spine nền uieffect_119 (holdon, đặt y=350 scale 0.84 để khuôn mặt nằm gọn dưới thanh 3 tab trên cùng) + pha lê đang chọn uieffect_89
    if (fxOverlay?.stage?.running) {
        if (!fxOverlay._callBgActive) {
            fxOverlay._callBgActive = true;
            fxOverlay.play(119, 360, 350, { anim: 'holdon', loop: true, scale: 0.84, z: 1, tag: 'call:bg' });
        }
        const [fxX, fxY] = CRYSTAL_FX_POS[crystalId] || [112, 425];
        fxOverlay.play(89, fxX, fxY, { anim: `animation_${crystalId}`, loop: true, scale: 1.0, z: 4, tag: 'call:crystal' });
    }

    // Gắn tương tác lên đúng 4 pha lê CSB gốc (Panel_card_1..4 + Image_card_1..4 + Panel_btn_1..4)
    CRYSTAL_META.forEach((cm) => {
        const i = cm.id;
        const card = ui.el(`Panel_card_${i}`);
        const img = ui.el(`Image_card_${i}`);
        const infoBtn = ui.el(`Panel_btn_${i}`);
        const isSel = i === crystalId;

        if (img) {
            img.style.transition = 'transform .18s ease, filter .18s ease';
            img.style.transform = isSel ? 'scale(1.08) translateY(-8px)' : 'scale(.96)';
            img.style.filter = isSel
                ? `brightness(1.22) drop-shadow(0 0 18px ${cm.color}) drop-shadow(0 0 8px #fff)`
                : 'brightness(.78)';
        }
        if (card) {
            card.classList.add('hvu-clickable');
            card.style.zIndex = '6';
            card.title = `${cm.name} — ${cm.rate}`;
            card.onclick = (ev) => {
                ev.stopPropagation();
                crystalId = i;
                renderCallTab(ui);
            };
        }
        if (infoBtn) {
            ui.show(infoBtn, true);
            infoBtn.classList.add('hvu-clickable');
            infoBtn.style.zIndex = '7';
            infoBtn.title = `Xem danh sách & tỉ lệ ${cm.name}`;
            let pill = infoBtn.querySelector('.cl-hc-cname');
            if (!pill) {
                pill = document.createElement('div');
                pill.className = 'cl-hc-cname';
                pill.style.cssText = 'position:absolute;left:50%;bottom:-14px;transform:translateX(-50%);padding:3px 10px;border-radius:12px;'
                    + 'font:700 14px HVBV-UTM,sans-serif;white-space:nowrap;pointer-events:none;transition:all .15s ease';
                infoBtn.appendChild(pill);
            }
            pill.textContent = `${cm.name} ⓘ`;
            pill.style.background = isSel ? 'rgba(68,42,10,.92)' : 'rgba(14,12,28,.82)';
            pill.style.border = `1px solid ${isSel ? '#ffe36b' : 'rgba(216,184,116,.55)'}`;
            pill.style.color = isSel ? '#ffe873' : '#f2e8cf';
            infoBtn.onclick = (ev) => {
                ev.stopPropagation();
                openCrystalInfoPopup(i);
            };
        }
    });

    // Mô tả tỉ lệ + bộ đếm bảo hiểm tích lũy ngay phía trên nút Triệu Hồi (node Text_tips gốc của Panel_call)
    const tipEl = ui.el('Text_tips');
    if (tipEl) {
        ui.show(tipEl, true);
        const ensureN = active?.ensurePulls || meta.ensure || 10;
        const remPity = active?.remainingToPity ?? ensureN;
        const ordersPer = data.ordersPerSummon ?? 30;
        tipEl.textContent = `${meta.name}: ${meta.rate} • Còn ${remPity}/${ensureN} lượt chắc chắn 5★ • +${data.cardsPerSummon} Thẻ & +${ordersPer} Lệnh/lượt`;
        tipEl.style.left = '24px';
        tipEl.style.width = '672px';
        tipEl.style.justifyContent = 'center';
        tipEl.style.fontSize = '16px';
        tipEl.style.color = '#fff4cc';
        tipEl.style.textShadow = '-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
    }

    // Nút Triệu Hồi ×1 gốc (Button_call_hero) + nút ×10 cạnh bên
    const triggerPull = (count) => {
        if (fxOverlay?.stage?.running) {
            fxOverlay.play(119, 360, 350, { anim: 'StartDraw', loop: false, scale: 0.84, z: 12, tag: 'call:burst' });
        }
        runAction(() => GameApi.pullOriginalFactionSummon(crystalId, count), `Triệu hồi ×${count} thành công!`, true);
    };
    const callBtn = ui.el('Button_call_hero');
    if (callBtn) {
        callBtn.style.left = '112px';
        callBtn.style.zIndex = '8';
        callBtn.classList.toggle('hvu-disabled', busy || data.magicCrystals < 1);
        const origLbl = callBtn.querySelector('[data-n="Text_call_hero"]');
        if (origLbl) {
            origLbl.textContent = 'Triệu Hồi ×1';
            origLbl.style.left = '0px'; origLbl.style.bottom = '0px';
            origLbl.style.width = '238px'; origLbl.style.height = '92px';
            origLbl.style.justifyContent = 'center'; origLbl.style.fontSize = '23px';
        }
        ui.click(callBtn, () => triggerPull(1));
    }

    let tenBtn = host.querySelector('.cl-hc-ten');
    if (!tenBtn) {
        tenBtn = document.createElement('div');
        tenBtn.className = 'hvu hvu-btn cl-hc-ten';
        tenBtn.style.cssText = `left:372px;bottom:185px;width:238px;height:92px;background:url('${uiTex('common_318.png')}') center/100% 100% no-repeat;z-index:8`;
        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'left:0;bottom:0;width:238px;height:92px;display:flex;align-items:center;justify-content:center;font-size:23px;color:#ffe873;text-shadow:-1.5px 0 #2a1200,1.5px 0 #2a1200,0 -1.5px #2a1200,0 1.5px #2a1200';
        lbl.textContent = 'Triệu Hồi ×10';
        tenBtn.appendChild(lbl);
        host.appendChild(tenBtn);
    }
    tenBtn.classList.toggle('hvu-disabled', busy || data.magicCrystals < 10);
    tenBtn.onclick = (ev) => {
        ev.stopPropagation();
        if (!busy && data.magicCrystals >= 10) {
            triggerPull(10);
        } else if (data.magicCrystals < 10) {
            showToast(`Cần 10 Bảo Thạch Ma Lực để Triệu Hồi ×10 (đang có ${data.magicCrystals}).`, true);
        }
    };
}

function renderChangeTab(ui) {
    const pChange = ui.el('Panel_change');
    if (!pChange) return;
    if (fxOverlay) fxOverlay._callBgActive = false;
    const allList = data.transmutableHeroes || [];
    const pending = data.pendingTransmute || null;

    if (pending) {
        selectedInstanceId = pending.instanceId;
    }

    const filtered = changeFilter === 0 ? allList : allList.filter(h => Number(h.race) === changeFilter);
    // Chuẩn UIHighCall.lua:432-442: không ép chọn sẵn tướng đầu nếu người chơi chưa chọn (chỉ giữ tướng đã chọn hoặc pending)
    const selected = selectedInstanceId != null
        ? (allList.find(h => Number(h.instanceId) === Number(selectedInstanceId)) || null)
        : null;
    if (!selected && !pending) selectedInstanceId = null;

    // Chuẩn UIHighCall.lua:666-669,706-710: uieffect_87 bệ trái (chưa chọn) / bệ phải (đã chọn nhưng chưa roll)
    if (fxOverlay?.stage?.running) {
        if (!selected) {
            fxOverlay.play(87, 204, 652, { anim: 'animation', loop: true, scale: 1.0, z: 3, tag: 'change:leftFx' });
            fxOverlay.clearTag('change:rightFx');
        } else if (!pending) {
            fxOverlay.clearTag('change:leftFx');
            fxOverlay.play(87, 502, 652, { anim: 'animation', loop: true, scale: 1.0, z: 3, tag: 'change:rightFx' });
        } else {
            fxOverlay.clearTag('change:leftFx');
            fxOverlay.clearTag('change:rightFx');
        }
    }

    const blackPanel = ui.el('Panel_show_black');
    if (blackPanel) ui.show(blackPanel, !pending);

    if (!pending) {
        [['Button_type_all', 0], ['Button_type_1', 1], ['Button_type_2', 2], ['Button_type_3', 3]].forEach(([btnName, race]) => {
            const b = pChange.querySelector(`[data-n="${btnName}"]`);
            if (!b) return;
            const sel = b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', changeFilter !== race);
            ui.click(b, () => {
                changeFilter = race;
                renderChangeTab(ui);
            });
        });

        const list = ui.el('ListView_hero');
        if (list) {
            list.innerHTML = '';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '10px';
            list.style.overflowX = 'auto';
            list.style.overflowY = 'hidden';
            if (!filtered.length) {
                const em = document.createElement('div');
                em.style.cssText = 'width:100%;padding:28px 16px;text-align:center;color:#5c3310;font:700 18px HVBV-UTM,sans-serif';
                em.textContent = 'Không có Anh Hùng 4★–5★ (Khoa Học / Ma Pháp / Chiến Đấu) để Chuyển Đổi.';
                list.appendChild(em);
            } else {
                filtered.forEach((h) => {
                    const isSel = selected && Number(h.instanceId) === Number(selected.instanceId);
                    const isBlocked = Boolean(h.locked || h.deployed);
                    const cell = heroItemCell(itemHeroLayout, {
                        size: 104,
                        quality: h.stars >= 5 ? 4 : 3,
                        icon: `${HEAD}${h.modelId}.png`,
                        raceTex: RACE_ICONS[h.race] || 'common_33.png',
                        level: h.level,
                        stars: h.stars,
                        locked: isBlocked,
                        selected: isSel,
                    });
                    cell.classList.add('hvu-clickable');
                    cell.style.position = 'relative'; cell.style.left = ''; cell.style.top = '';
                    if (h.deployed) {
                        const tag = document.createElement('div');
                        tag.style.cssText = 'position:absolute;top:2px;right:2px;padding:1px 5px;border-radius:5px;background:rgba(180,83,9,.92);border:1px solid #fde047;color:#fef08a;font:700 11px/1.2 HVBV-UTM,sans-serif;pointer-events:none;z-index:6';
                        tag.textContent = 'Trận';
                        cell.appendChild(tag);
                    }
                    cell.title = `${h.name} • ${h.raceName} • ${h.stars}★ Lv.${h.level}${h.locked ? ' (Đã khóa)' : h.deployed ? ' (Đang ra trận)' : ''}`;
                    cell.onclick = async (ev) => {
                        ev.stopPropagation();
                        if (h.locked) {
                            showToast('Anh Hùng này đã khóa, hãy mở khóa trong màn Chi tiết tướng trước khi Chuyển Đổi.', true);
                            return;
                        }
                        if (h.deployed) {
                            const ok = await openComicConfirmModal({
                                title: 'Gỡ khỏi đội hình',
                                desc: `${h.name} đang ra trận trong đội hình. Gỡ xuống để chọn Chuyển Đổi ngay?`,
                                confirmLabel: 'Gỡ xuống',
                                confirmTone: 'yellow',
                            });
                            if (!ok) return;
                            await runAction(
                                () => GameApi.unloadOriginalFactionHero(h.instanceId),
                                `Đã gỡ ${h.name} khỏi đội hình!`,
                                false,
                                false,
                                () => { selectedInstanceId = h.instanceId; }
                            );
                            return;
                        }
                        // Chuẩn UIHighCall.lua:584-591: bấm lại tướng đang chọn để bỏ chọn
                        selectedInstanceId = isSel ? null : h.instanceId;
                        renderChangeTab(ui);
                    };
                    list.appendChild(cell);
                });
            }
        }
    }

    const styleHeroLabel = (panel, heroName, level) => {
        const nm = panel.querySelector('[data-n="Text_hero_name"]');
        if (nm) {
            nm.textContent = heroName;
            nm.style.left = '68px';
            nm.style.width = '148px';
            nm.style.justifyContent = 'flex-start';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.fontSize = '18px';
        }
        const lv = panel.querySelector('[data-n="Text_lv"]');
        if (lv) {
            // Chuẩn UIHighCall.lua:699: hiển thị số cấp trần vừa gọn khung 20px CSB
            lv.textContent = String(level);
            lv.style.width = '40px';
            lv.style.justifyContent = 'center';
        }
    };

    // Bên trái: Anh Hùng hiện tại (Panel_my_hero)
    const myPanel = ui.el('Panel_my_hero');
    const chPanel = ui.el('Panel_change_hero');
    if (myPanel) {
        ui.show(myPanel, !!selected);
        if (selected) {
            styleHeroLabel(myPanel, selected.name, selected.level);
            const rc = myPanel.querySelector('[data-n="Image_race_type"]');
            if (rc) ui.img(rc, uiTex(RACE_ICONS[selected.race] || 'common_33.png'));
            const en = myPanel.querySelector('[data-n="Image_enigma"]');
            if (en) ui.hide(en);
            setOriginalStars(myPanel.querySelector('[data-n="Panel_star"]'), null, selected.stars);
            const md = myPanel.querySelector('[data-n="Panel_hero_model"]');
            if (md) mountHeroPortrait(md, selected.modelId, 'left', 202, 636);
        } else {
            clearSpineHero('left');
        }
    }

    // Bên phải: Ứng viên chuyển đổi (Panel_change_hero)
    if (chPanel) {
        ui.show(chPanel, !!selected);
        if (selected) {
            const rc = chPanel.querySelector('[data-n="Image_race_type"]');
            const en = chPanel.querySelector('[data-n="Image_enigma"]');
            const md = chPanel.querySelector('[data-n="Panel_hero_model"]');
            if (rc) ui.img(rc, uiTex(RACE_ICONS[selected.race] || 'common_33.png'));
            setOriginalStars(chPanel.querySelector('[data-n="Panel_star"]'), null, selected.stars);
            if (pending) {
                styleHeroLabel(chPanel, pending.candidateName, pending.level);
                if (en) ui.hide(en);
                if (md) {
                    mountHeroPortrait(md, pending.candidateModelId, 'right', 498, 636);
                    md.classList.add('hvu-clickable');
                    md.style.pointerEvents = 'auto';
                    md.title = `Chạm xem kỹ năng ${pending.candidateName}`;
                    md.onclick = (ev) => {
                        ev.stopPropagation();
                        openHeroQuickPreview(pending.candidateHeroId, pending.candidateName, pending.stars);
                    };
                }
            } else {
                styleHeroLabel(chPanel, '???', selected.level);
                if (en) ui.show(en, true);
                clearSpineHero('right');
                if (md) { md.style.backgroundImage = ''; md.innerHTML = ''; md.onclick = null; }
            }
        } else {
            clearSpineHero('right');
        }
    }

    // Khớp UIHighCall.lua:752-772: có ứng viên → ẩn Button_change_hero & Panel_show_black, hiện Panel_operation (Hủy / Lưu)
    const chBtn = ui.el('Button_change_hero');
    const opPanel = ui.el('Panel_operation');
    if (opPanel) ui.show(opPanel, !!pending);

    if (chBtn) {
        ui.show(chBtn, !pending && !!selected);
        if (!pending && selected) {
            const cost = selected.costOrders || 20;
            chBtn.classList.toggle('hvu-disabled', busy || data.transmuteOrders < cost);
            const ic98 = chBtn.querySelector('[data-n="Image_98"]');
            if (ic98) { ui.img(ic98, `${ITEM_IC}1009.png`); ic98.style.left = '20px'; }
            const costTxt = chBtn.querySelector('[data-n="Text_change_hero_0"]');
            if (costTxt) {
                ui.show(costTxt, true);
                costTxt.textContent = String(cost);
                costTxt.style.left = '56px';
                costTxt.style.width = '46px';
                costTxt.style.justifyContent = 'flex-start';
                costTxt.style.color = data.transmuteOrders >= cost ? '#fff' : '#ff8a8a';
            }
            const lbl = chBtn.querySelector('[data-n="Text_change_hero"]');
            if (lbl) {
                lbl.textContent = 'Chuyển đổi';
                lbl.style.left = '104px';
                lbl.style.width = '112px';
                lbl.style.justifyContent = 'center';
                lbl.style.whiteSpace = 'nowrap';
            }
            ui.click(chBtn, () => {
                if (data.transmuteOrders < cost) {
                    showToast(`Cần ${cost} Lệnh Xuyên Không (đang có ${data.transmuteOrders}).`, true);
                    return;
                }
                if (fxOverlay?.stage?.running) {
                    fxOverlay.play(51, 502, 678, { anim: 'animation', loop: false, scale: 1.0, z: 12, tag: 'change:arrowFx' });
                }
                runAction(() => GameApi.rollOriginalFactionTransmute(selected.instanceId), 'Đã rút ứng viên chuyển đổi!', false);
            });
        }
    }

    if (opPanel && pending) {
        const cancelBtn = opPanel.querySelector('[data-n="Button_cancels"]');
        const saveBtn = opPanel.querySelector('[data-n="Button_save"]');
        if (cancelBtn) {
            const t = cancelBtn.querySelector('.hvu-text');
            if (t) t.textContent = 'Hủy';
            ui.click(cancelBtn, () => runAction(() => GameApi.cancelOriginalFactionTransmute(), 'Đã hủy chuyển đổi.', false));
        }
        if (saveBtn) {
            const t = saveBtn.querySelector('.hvu-text');
            if (t) t.textContent = 'Lưu';
            ui.click(saveBtn, () => runAction(() => GameApi.saveOriginalFactionTransmute(), 'Đã lưu Anh Hùng mới!', false));
        }
    }
}

function renderExchangeTab(ui) {
    const campMap = [['Button_1', 0], ['Button_2', 1], ['Button_3', 2], ['Button_4', 3], ['Button_5', 4], ['Button_6', 5]];
    const campHost = ui.el('Panel_camp_btn');
    campMap.forEach(([name, r]) => {
        const b = campHost?.querySelector(`[data-n="${name}"]`);
        if (!b) return;
        const be = b.querySelector('[data-n="Image_be"]');
        if (be) be.classList.toggle('hvu-hide', shopRace !== r);
        ui.click(b, () => { shopRace = r; renderExchangeTab(ui); });
    });
    if (campHost && !campHost.querySelector('.cl-hc-chaos')) {
        const cb = document.createElement('div');
        cb.className = 'hvu hvu-btn cl-hc-chaos';
        cb.style.cssText = `left:560px;bottom:10px;width:60px;height:60px;background:url('${uiTex('common_382.png')}') center/contain no-repeat`;
        cb.title = 'Hệ Hỗn Loạn';
        cb.onclick = (ev) => { ev.stopPropagation(); shopRace = 7; renderExchangeTab(ui); };
        campHost.appendChild(cb);
    }
    const chaosBtn = campHost?.querySelector('.cl-hc-chaos');
    if (chaosBtn) chaosBtn.style.filter = shopRace === 7 ? 'brightness(1.25) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.8)';

    const allShop = data.shop || [];
    const entries = shopRace === 0 ? allShop : allShop.filter(e => Number(e.race) === shopRace);
    const list = ui.el('ListView_heros');
    const tpl = ui.el('Panel_hero');
    if (!list || !tpl) return;

    list.innerHTML = '';
    list.style.gap = '8px';
    list.style.padding = '6px 8px';
    list.style.justifyContent = 'flex-start';

    entries.forEach((x) => {
        const wrap = document.createElement('div');
        wrap.style.cssText = 'position:relative;width:156px;height:282px;flex:0 0 156px;overflow:visible';
        const card = tpl.cloneNode(true);
        card.classList.remove('hvu-hide');
        card.classList.add('hvu-clickable');
        card.style.position = 'absolute';
        card.style.left = '0px';
        card.style.top = '0px';
        card.style.bottom = '';
        card.style.width = '170px';
        card.style.height = '306px';
        card.style.transformOrigin = '0 0';
        card.style.transform = 'scale(0.917)';
        card.style.cursor = 'pointer';

        const q = (n) => card.querySelector(`[data-n="${n}"]`);
        const bg = q('Image_bg');
        if (bg) bg.style.backgroundImage = `url('${ICON_BASE}HeroQuality/quality_exc_bg_5.png')`;
        const frame = q('Image_frame');
        if (frame) frame.style.backgroundImage = `url('${ICON_BASE}HeroQuality/quality_exc_5.png')`;
        const img = q('Image_hero') || q('Panel_cut');
        if (img) {
            img.style.backgroundImage = `url('${REWARD_HEAD}${x.modelId}.png'), url('${DRAW}${x.modelId}.png'), url('${HEAD}${x.modelId}.png')`;
            img.style.backgroundSize = 'cover';
            img.style.backgroundPosition = 'center top';
        }
        const camp = q('Image_camp');
        if (camp) camp.style.backgroundImage = `url('${uiTex(RACE_ICONS[x.race] || 'common_33.png')}')`;
        const nm = q('Text_name');
        if (nm) {
            nm.textContent = x.name;
            nm.style.display = 'block';
            nm.style.left = '2px';
            nm.style.width = '112px';
            nm.style.textAlign = 'center';
            nm.style.fontSize = '14px';
            nm.style.color = '#fff';
            nm.style.textShadow = '0 1px 3px #000';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
        }
        // Chuẩn UIHighCall.lua:256-257: Text_qua hiển thị Tư chất gốc
        const qua = q('Text_qua');
        if (qua) { qua.textContent = `Tư chất: ${x.quality || 15}`; qua.style.fontSize = '14px'; }
        const itemIc = q('Image_item');
        if (itemIc) itemIc.style.backgroundImage = `url('${ITEM_IC}8020.png')`;
        const num = q('Text_num');
        if (num) {
            num.textContent = fmt(x.costCards);
            num.style.color = data.heroCards >= x.costCards ? '#ffe873' : '#ff7b7b';
        }
        const starHost = q('Panel_star');
        if (starHost) setOriginalStars(starHost, null, 5);

        card.onclick = async (ev) => {
            ev.stopPropagation();
            const affordable = x.costCards > 0 ? Math.floor((data.heroCards || 0) / x.costCards) : 99;
            const qty = await openShopBuyModal({
                name: `${x.name} (5★)`,
                itemCellOpts: { icon: `${HEAD}${x.modelId}.png`, quality: 5 },
                unitPrice: x.costCards,
                balance: data.heroCards,
                currencyIcon: `${ITEM_IC}8020.png`,
                currencyName: 'Thẻ Anh Hùng',
                minQty: 0,
                maxQty: 99,
                initialQty: affordable >= 1 ? 1 : 0,
                confirmLabel: 'Đổi ngay',
            });
            if (!qty) return;
            await runAction(
                () => GameApi.buyOriginalFactionShopHero(x.originalHeroId, qty),
                `Đã đổi ${x.name} 5★${qty > 1 ? ` ×${qty}` : ''}!`,
                true,
                true
            );
        };
        wrap.appendChild(card);
        list.appendChild(wrap);
    });
}

async function load() {
    try {
        data = await GameApi.getOriginalFactionSummon();
        renderHighCall();
    } catch (e) {
        showToast(e.message || 'Không tải được Triệu Hồi Hệ', true);
    }
}

async function runAction(fn, fallbackMsg, showReward = false, groupRewards = false, afterHook = null) {
    if (busy) return;
    busy = true;
    renderHighCall();
    try {
        await withActionLock(async () => {
            const res = await fn();
            data = res.state || await GameApi.getOriginalFactionSummon();
            if (typeof afterHook === 'function') afterHook(res);
            const pulls = res.pulls || [];
            renderHighCall();
            refreshHeader({ force: true });
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            if (showReward && pulls.length) {
                playUiSfx('highfirst');
                const featured = [...pulls].sort((a, b) => (Number(b?.stars || 0) - Number(a?.stars || 0)))[0];
                if (featured) setTimeout(() => playHeroVoice(featured.originalHeroId || featured.modelId), 260);
                let items;
                if (groupRewards) {
                    const grouped = new Map();
                    for (const p of pulls) {
                        const key = `${p.originalHeroId}:${p.stars}:${p.storedAsShards ? 's' : 'h'}`;
                        const add = p.storedAsShards ? Number(p.shardCount || 0) : 1;
                        const existing = grouped.get(key);
                        if (existing) {
                            existing.count += add;
                        } else {
                            grouped.set(key, {
                                name: (p.storedAsShards ? 'Mảnh ' : '') + (p.originalName || p.name || `#${p.originalHeroId}`),
                                icon: `${HEAD}${p.modelId}.png`,
                                quality: p.stars >= 5 ? 5 : 4,
                                stars: p.stars || 5,
                                count: add,
                            });
                        }
                    }
                    items = [...grouped.values()];
                } else {
                    // Chế độ Lưu Kho: hiện "Mảnh <tên>" × số mảnh nhận được
                    items = pulls.map(p => ({
                        name: (p.storedAsShards ? 'Mảnh ' : '') + (p.originalName || p.name || `#${p.originalHeroId}`),
                        icon: `${HEAD}${p.modelId}.png`,
                        quality: p.stars >= 5 ? 5 : 4,
                        stars: p.stars || 4,
                        count: p.storedAsShards ? Number(p.shardCount || 0) : 1,
                    }));
                }
                await openRewardModal({
                    title: groupRewards ? 'ĐỔI THÀNH CÔNG' : 'NHẬN THƯỞNG',
                    subtitle: res.message || fallbackMsg,
                    items,
                });
            } else {
                showToast(res.message || fallbackMsg);
            }
        });
    } catch (e) {
        showToast(e.message || 'Thao tác Triệu Hồi Hệ thất bại', true);
    } finally {
        busy = false;
        renderHighCall();
    }
}

export async function openFactionSummon(initialTab = 'call') {
    closeFactionSummon();
    itemHeroLayout = itemHeroLayout || await loadLayout('ItemHero');
    const ui = await openHvbvScreen('UIHighCall', {
        touchClose: false,
        onClose: () => {
            if (fxOverlay) { fxOverlay.dispose(); fxOverlay = null; }
            spineHeroActors = { left: null, right: null };
        },
    });
    activeUi = ui;
    fxOverlay = createUiSpineOverlay(ui.root, 4);
    // Đảm bảo thanh 3 tab trên cùng, tiền tệ, nút Tiệm Triệu Hồi & các panel tương tác luôn nổi trên lớp Spine nền
    ['Panel_three_btn', 'Image_coin_1', 'Image_coin_2', 'Image_coin_3', 'Button_gift', 'Button_gift_1',
        'Button_item', 'Panel_call', 'Panel_change', 'Panel_exchange', 'Button_back'].forEach(n => {
        ui.all(n).forEach(el => { el.style.zIndex = '12'; });
    });
    selectedInstanceId = null;
    // Nút chuyển chế độ nhận tướng (chỉ trong tab Triệu Hồi — nằm trong Panel_call nên tự ẩn ở tab khác)
    const callPanel = ui.el('Panel_call');
    if (callPanel) mountSummonStorageToggle(callPanel, { left: 33, bottom: 905, width: 196, toast: showToast });
    playUiSfx('highcallcharacter');
    tab = ['call', 'change', 'exchange'].includes(initialTab) ? initialTab : 'call';
    scrubChinese(ui.root);

    ['Panel_two_btn', 'Button_shop', 'Panel_hero_item_show', 'Panel_hero']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    // Đặt nút Thẻ Hệ (Button_item → UIHighCallCard) ngay dưới nút Tiệm Triệu Hồi bên phải (Tab 1), dùng đúng icon EXP 8005
    const cardBtn = ui.el('Button_item');
    if (cardBtn) {
        cardBtn.style.left = '618px';
        cardBtn.style.bottom = '918px';
        cardBtn.style.zIndex = '10';
        cardBtn.title = 'Triệu Hồi Thẻ Hệ 5★ (dùng EXP Anh Hùng)';
        const ic = cardBtn.querySelector('[data-n="Image_item_icon"]');
        if (ic) ui.img(ic, `${ITEM_IC}8005.png`);
        const bg = cardBtn.querySelector('[data-n="Image_item_bg"]');
        if (bg) bg.classList.add('hvu-hide');
        if (!cardBtn.querySelector('.cl-hc-card-lbl')) {
            const lbl = document.createElement('div');
            lbl.className = 'hvu hvu-text cl-hc-card-lbl';
            lbl.style.cssText = 'left:-14px;bottom:-18px;width:98px;height:24px;justify-content:center;font-size:17px;color:#fff6d6;text-shadow:-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
            lbl.textContent = 'Thẻ Hệ';
            cardBtn.appendChild(lbl);
        }
        ui.click(cardBtn, () => openHighCallCard());
    }

    const three = ui.el('Panel_three_btn');
    if (three) {
        const wire = (btnName, key) => {
            const b = three.querySelector(`[data-n="${btnName}"]`);
            if (b) ui.click(b, () => { tab = key; renderHighCall(); });
        };
        wire('Button_call', 'call');
        wire('Button_change', 'change');
        wire('Button_exchange', 'exchange');
    }

    // Chuẩn UIHighCall.lua:109-122: mở thẳng Tiệm Triệu Hồi (Shop 19, dùng 1009 Lệnh Xuyên Không)
    ui.click('Button_gift', () => { closeFactionSummon(); openShopCentre('summon'); });
    ui.click('Button_gift_1', () => { closeFactionSummon(); openShopCentre('summon'); });
    ui.click('Button_mark', () => openRuleModal({
        title: 'Quy tắc Triệu Hồi Hệ',
        sections: [
            {
                heading: '1. Pha Lê 4 Nhóm Hệ & Bảo Hiểm Tích Lũy',
                lines: ['Chọn 1 trong 4 Pha Lê (Khoa Học, Ma Pháp, Chiến Đấu, Thần / Ma) rồi bấm Triệu Hồi ×1 hoặc ×10 bằng Bảo Thạch Ma Lực (1008). Bảo hiểm tích lũy chắc chắn nhận Anh Hùng 5★ sau 10 lượt (3 hệ thường) hoặc 20 lượt (Thần / Ma).'],
            },
            {
                heading: '2. Quà Tặng Kèm & Tiệm Hệ',
                lines: ['Mỗi lượt triệu hồi tặng kèm +10 Thẻ Anh Hùng (8020) để đổi trực tiếp Anh Hùng 5★ ở tab Tiệm Hệ và +30 Lệnh Xuyên Không (1009) dùng cho Chuyển Đổi hoặc mua đồ tại Tiệm Triệu Hồi.'],
            },
        ],
    }));
    ui.click('Button_mark_1', () => openRuleModal({
        title: 'Quy tắc Chuyển Đổi Anh Hùng',
        sections: [
            {
                heading: 'Chuyển Đổi 2 bước (Lưu / Hủy)',
                lines: ['Chỉ áp dụng cho Anh Hùng 4★ hoặc 5★ thuộc 3 hệ cơ bản (Khoa Học, Ma Pháp, Chiến Đấu), tốn 20 / 100 Lệnh Xuyên Không (1009) để rút ngẫu nhiên tướng khác cùng hệ & sao. Chạm ứng viên bên phải để xem kỹ năng, chọn Lưu để thay thế (giữ nguyên cấp, đột phá, trang bị) hoặc Hủy để giữ tướng cũ!'],
            },
        ],
    }));
    ui.all('Button_back').forEach(b => ui.click(b, () => {
        closeFactionSummon();
        document.dispatchEvent(new Event('classic:city-visible'));
    }));

    refreshHeader();
    await load();
    return ui;
}

export function closeFactionSummon() {
    if (fxOverlay) {
        fxOverlay.dispose();
        fxOverlay = null;
    }
    spineHeroActors = { left: null, right: null };
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
