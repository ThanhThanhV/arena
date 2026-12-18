// Classic — Đúc Trang Bị (UIEquip CSB gốc + G12 Ghép 3→1 TAB_EquipComp / Ghép nhanh / Nung chảy UIEquipSmelReward).
import { itemCell, mountItem, openHvbvScreen } from '../engine/csb-ui.js';
import { renderEquipIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { openHvbvRuneCompose } from './sigil.js';

const SLOT_TABS = [
    { btn: 'Button_equip_1', itemType: 4001, slotType: 'WEAPON', label: 'Vũ Khí', epic: false },
    { btn: 'Button_equip_2', itemType: 4003, slotType: 'ARMOR', label: 'Giáp', epic: false },
    { btn: 'Button_equip_3', itemType: 4002, slotType: 'ACCESSORY', label: 'Phụ Kiện', epic: false },
    { btn: 'Button_equip_4', itemType: 4004, slotType: 'BOOTS', label: 'Giày', epic: false },
    { btn: 'Button_equip_5', itemType: 0, slotType: 'WEAPON', label: 'Thần Trang', epic: true },
];

const equipFrameQ = (q) => Math.max(1, Math.min(6, Number(q || 0) + 1));

let catalogPromise = null;
function loadEquipCatalog() {
    if (!catalogPromise) {
        catalogPromise = fetch('/classic/data/original-equipment-catalog.json', { cache: 'no-cache' })
            .then(r => (r.ok ? r.json() : null))
            .then(d => (Array.isArray(d?.items) ? d.items : []))
            .catch(() => []);
    }
    return catalogPromise;
}

function qualityToGrade(q) {
    if (q >= 6) return 'GOLD';
    if (q >= 5) return 'RED';
    if (q >= 4) return 'PURPLE';
    if (q >= 3) return 'BLUE';
    return 'GREEN';
}

function craftCostOf(it) {
    return Math.max(1000, Number(it?.sellPrice || 250) * 4);
}

async function openSmeltRewardPopup(res) {
    const ui = await openHvbvScreen('UIEquipSmelReward', { touchClose: true });
    ui.text('Text_tips', `Nung chảy ${res.smeltedCount} trang bị → +${fmtCompact(res.goldGained)} Vàng & +${fmtCompact(res.forgePointsGained)} Điểm Đúc!`);
    const tips = ui.el('Text_tips');
    if (tips) { tips.style.width = '560px'; tips.style.fontSize = '21px'; }
    mountItem(ui.el('Panel_rune'), itemCell({
        icon: '/classic-game/res/icon/Item/item_8021.png',
        quality: 4,
        count: `+${fmtCompact(res.forgePointsGained)}`,
    }));
    ui.text('Text_sure', 'Xác nhận');
    ui.click('Button_Sure', () => ui.close());
}

export async function openForge() {
    const allItems = await loadEquipCatalog();
    let recipes = [];
    const loadRecipes = async () => {
        try { recipes = await GameApi.getOriginalEquipRecipes(); } catch { recipes = []; }
    };
    await loadRecipes();

    const ui = await openHvbvScreen('UIEquip', { touchClose: false });

    ['Panel_three', 'Panel_treasure', 'Panel_runes', 'Panel_item_epic',
        'Panel_equip_item', 'Image_equip_bg_1', 'Panel_shards_num']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.show('Panel_two');
    ui.show('Panel_equip');
    ui.show('Button_equip_5');
    ui.show('Button_onebond');
    ui.show('Button_records');

    const two = ui.el('Panel_two');
    const eqTabBtn = two?.querySelector('[data-n="Button_equip"]');
    const runeTabBtn = two?.querySelector('[data-n="Button_runes"]');
    if (eqTabBtn) {
        eqTabBtn.style.filter = 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)';
        const t = eqTabBtn.querySelector('[data-n="Text_name"]');
        if (t) { t.textContent = 'Đúc Trang Bị'; t.style.color = '#ffe873'; }
    }
    if (runeTabBtn) {
        runeTabBtn.style.filter = 'brightness(.82)';
        const t = runeTabBtn.querySelector('[data-n="Text_name"]');
        if (t) { t.textContent = 'Đúc Ấn Ký'; t.style.color = '#f2e8cf'; }
        ui.click(runeTabBtn, () => {
            ui.close();
            openHvbvRuneCompose();
        });
    }

    // Nút Ghép nhanh (Button_onebond) & Nung chảy trang bị thừa (Button_records)
    const oneBondBtn = ui.el('Button_onebond');
    if (oneBondBtn) {
        const t = oneBondBtn.querySelector('.hvu-text');
        if (t) { t.textContent = 'Ghép nhanh'; t.style.fontSize = '21px'; }
    }
    const recBtn = ui.el('Button_records');
    if (recBtn) {
        recBtn.title = 'Nung chảy trang bị phẩm thấp chưa mặc lấy Vàng & Điểm Đúc (8021)';
        recBtn.querySelectorAll('.hvu-text').forEach(t => t.classList.add('hvu-hide'));
        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'left:-14px;bottom:-4px;width:112px;height:24px;border-radius:10px;background:rgba(15,12,28,.9);border:1px solid #d4af5a;justify-content:center;font-size:14px;color:#ffe873;text-shadow:0 1px 2px #000';
        lbl.textContent = 'Nung chảy';
        recBtn.appendChild(lbl);
    }

    let activeSlotIdx = 0;
    let selectedConfigId = null;
    let craftQty = 1;

    const icCoin = ui.el('Image_coin');
    if (icCoin) { icCoin.style.backgroundImage = ''; icCoin.innerHTML = packIcon('cur:GOLD', 48) || ''; }

    let nameBanner = ui.root.querySelector('.cl-forge-name');
    if (!nameBanner) {
        nameBanner = document.createElement('div');
        nameBanner.className = 'hvu hvu-text cl-forge-name';
        nameBanner.style.cssText = 'left:90px;bottom:1066px;width:490px;height:36px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.86);border:1px solid #d4af5a;font-size:18px;color:#ffe873;z-index:10';
        ui.root.appendChild(nameBanner);
    }

    const recipeFor = (cfgId) => recipes.find(r => Number(r.targetConfigId) === Number(cfgId)) || null;

    function draw() {
        const slot = SLOT_TABS[activeSlotIdx] || SLOT_TABS[0];
        // Chuẩn UIEquip.lua: chỉ hiển thị trang bị có công thức ghép TAB_EquipComp (tab 1..4: Type=1 theo ô; tab 5: Type=2 Thần Trang 6★)
        const tabRecipes = recipes
            .filter(r => slot.epic
                ? Number(r.recipeType || 1) === 2
                : (Number(r.recipeType || 1) === 1 && Number(r.itemType) === slot.itemType))
            .sort((a, b) => (Number(a.targetQuality || 0) - Number(b.targetQuality || 0))
                || (Number(a.targetStar || 0) - Number(b.targetStar || 0))
                || (Number(a.itemType || 0) - Number(b.itemType || 0)));

        SLOT_TABS.forEach((st, idx) => {
            const b = ui.el(st.btn);
            if (!b) return;
            const on = idx === activeSlotIdx;
            b.style.filter = on ? 'brightness(1.22) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) {
                t.textContent = st.label;
                t.style.color = on ? '#ffe873' : '#f2e8cf';
                t.style.textShadow = '0 1px 3px #000';
                if (st.epic) t.style.fontSize = '15px';
            }
        });

        let selected = tabRecipes.find(r => Number(r.targetConfigId) === Number(selectedConfigId)) || tabRecipes[0] || null;
        if (selected) selectedConfigId = selected.targetConfigId;

        const list = ui.el('ListView_equip');
        if (list) {
            list.innerHTML = '';
            list.style.gap = '12px';
            list.style.padding = '10px 14px';
            tabRecipes.forEach((rec) => {
                const wrap = document.createElement('div');
                wrap.className = 'hvu hvu-clickable';
                wrap.style.cssText = 'position:relative;width:110px;height:110px;cursor:pointer';
                const q = equipFrameQ(rec.targetQuality);
                const iconId = Number(rec.targetIcon || rec.targetConfigId || 0);
                const cell = itemCell({
                    icon: iconId ? `/classic-game/res/icon/Item/item_${iconId}.png` : undefined,
                    iconHtml: iconId ? undefined : renderEquipIcon(slot.slotType, 'VALOR', qualityToGrade(q), 100),
                    quality: q,
                    stars: Math.max(1, Math.min(6, Number(rec.targetStar || 1))),
                    count: rec.maxSynthesizable > 0 ? `×${rec.maxSynthesizable}` : '',
                });
                if (selected && Number(rec.targetConfigId) === Number(selected.targetConfigId)) {
                    cell.style.outline = '4px solid #ffe873';
                    cell.style.boxShadow = '0 0 14px #ffd36b';
                }
                mountItem(wrap, cell);
                wrap.title = `${rec.targetName} (${rec.targetStar}★) • Ghép ${rec.needNum}× ${rec.needName} (có ${rec.ownedFodder}) + ${fmtCompact(rec.goldCost)} Vàng`;
                wrap.onclick = (ev) => {
                    ev.stopPropagation();
                    selectedConfigId = rec.targetConfigId;
                    craftQty = 1;
                    draw();
                };
                list.appendChild(wrap);
            });
        }

        const lowBox = ui.el('Panel_item_low')?.querySelector('[data-n="Panel_item"]');
        const highBox = ui.el('Panel_item_high');
        if (selected) {
            const needPerOne = Math.max(1, Number(selected.needNum || 3));
            const maxByMat = Math.floor(Number(selected.ownedFodder || 0) / needPerOne);
            const totalNeedMat = needPerOne * craftQty;
            const hasEnoughMat = Number(selected.ownedFodder || 0) >= totalNeedMat;
            const totalCost = Number(selected.goldCost || 0) * craftQty;
            const myGold = Number(state.data?.profile?.gold || 0);
            const canSynth = hasEnoughMat && myGold >= totalCost;

            const lowQ = equipFrameQ(selected.needQuality);
            const lowIconId = Number(selected.needIcon || selected.needConfigId || 0);
            mountItem(lowBox, itemCell({
                icon: `/classic-game/res/icon/Item/item_${lowIconId}.png`,
                quality: lowQ,
                stars: Math.max(1, Math.min(6, Number(selected.needStar || 1))),
                count: `${selected.ownedFodder}/${totalNeedMat}`,
            }));
            const highQ = equipFrameQ(selected.targetQuality);
            const highIconId = Number(selected.targetIcon || selected.targetConfigId || 0);
            mountItem(highBox, itemCell({
                icon: `/classic-game/res/icon/Item/item_${highIconId}.png`,
                quality: highQ,
                stars: Math.max(1, Math.min(6, Number(selected.targetStar || 1))),
            }));

            nameBanner.textContent = hasEnoughMat
                ? `${selected.targetName} (${selected.targetStar}★) • Ghép ${needPerOne}→1`
                : `${selected.targetName} (${selected.targetStar}★) • Cần ${totalNeedMat}× ${selected.needName}`;
            ui.text('Text_compos_num', String(craftQty));
            ui.text('Text_compose', 'Ghép');
            const cn = ui.text('Text_coin_num', `${fmtCompact(totalCost)}`);
            if (cn) cn.style.color = myGold >= totalCost ? '#ffe873' : '#ff7b7b';
            ui.enable('Button_compose', canSynth);
            ui.enable('Button_add', craftQty < Math.max(1, Math.min(50, maxByMat)));
        } else {
            nameBanner.textContent = 'Chưa có công thức ghép cho mục này';
            ui.text('Text_compos_num', '0');
            ui.text('Text_coin_num', '0');
            ui.enable('Button_compose', false);
        }

        const totalSynthAvail = recipes.reduce((s, r) => s + Number(r.maxSynthesizable || 0), 0);
        ui.enable('Button_onebond', totalSynthAvail > 0);
    }

    SLOT_TABS.forEach((st, idx) => {
        ui.click(st.btn, () => { activeSlotIdx = idx; selectedConfigId = null; craftQty = 1; draw(); });
    });
    ui.click('Button_minus', () => { craftQty = Math.max(1, craftQty - 1); draw(); });
    ui.click('Button_add', () => {
        const rec = recipeFor(selectedConfigId);
        const cap = rec ? Math.max(1, Math.min(50, Math.floor(Number(rec.ownedFodder || 0) / Math.max(1, Number(rec.needNum || 3))))) : 1;
        craftQty = Math.min(cap, craftQty + 1);
        draw();
    });

    ui.click('Button_compose', () => withActionLock(async () => {
        if (!selectedConfigId) return;
        const rec = recipeFor(selectedConfigId);
        if (!rec) return;
        const totalNeed = Math.max(1, Number(rec.needNum || 3)) * craftQty;
        if (Number(rec.ownedFodder || 0) < totalNeed) {
            showToast(`Cần ${totalNeed}× ${rec.needName} (hiện có ${rec.ownedFodder}) để ghép!`, true);
            return;
        }
        try {
            const res = await GameApi.synthesizeOriginalEquipment(selectedConfigId, craftQty);
            showToast(res.message || 'Ghép trang bị thành công!');
            await refreshState();
            await loadRecipes();
            craftQty = 1;
            draw();
        } catch (err) {
            showToast(err.message || 'Không ghép được trang bị', true);
        }
    }));

    ui.click('Button_onebond', () => withActionLock(async () => {
        try {
            const res = await GameApi.synthesizeAllOriginalEquipments();
            showToast(res.message || `Đã ghép nhanh ${res.synthesizedCount} trang bị!`);
            await refreshState();
            await loadRecipes();
            draw();
        } catch (err) {
            showToast(err.message || 'Chưa đủ trang bị cùng bậc để ghép nhanh', true);
        }
    }));

    ui.click('Button_records', async () => {
        const ok = await openComicConfirmModal({
            title: 'Nung chảy trang bị thừa',
            desc: 'Nung chảy toàn bộ trang bị chưa mặc có phẩm ≤ Lam (≤2) để nhận lại Vàng & Điểm Đúc (8021)?',
            confirmLabel: 'Nung chảy',
            cancelLabel: 'Hủy',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.smeltOriginalEquipments(2);
                await refreshState();
                await loadRecipes();
                draw();
                await openSmeltRewardPopup(res);
            } catch (err) {
                showToast(err.message || 'Không có trang bị thừa để nung chảy', true);
            }
        });
    });

    ui.click('Button_back', () => ui.close());
    draw();
}
