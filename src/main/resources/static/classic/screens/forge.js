// Classic — Đúc Trang Bị (UIEquip CSB gốc): chế tạo 69 trang bị canonical TAB_Item (4001–4004) + chuyển nhanh sang Hợp Thành Ấn Ký.
import { itemCell, mountItem, openHvbvScreen } from '../engine/csb-ui.js';
import { renderEquipIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openHvbvRuneCompose } from './sigil.js';

const SLOT_TABS = [
    { btn: 'Button_equip_1', itemType: 4001, slotType: 'WEAPON', label: 'Vũ Khí' },
    { btn: 'Button_equip_2', itemType: 4003, slotType: 'ARMOR', label: 'Giáp' },
    { btn: 'Button_equip_3', itemType: 4002, slotType: 'ACCESSORY', label: 'Phụ Kiện' },
    { btn: 'Button_equip_4', itemType: 4004, slotType: 'BOOTS', label: 'Giày' },
];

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

export async function openForge() {
    const allItems = await loadEquipCatalog();
    const ui = await openHvbvScreen('UIEquip', { touchClose: false });

    // Chỉ dùng 2 tab gốc trên Panel_two: Đúc Trang Bị & Đúc Ấn Ký
    ['Panel_three', 'Panel_treasure', 'Panel_runes', 'Panel_item_epic', 'Button_equip_5',
        'Button_records', 'Panel_equip_item', 'Image_equip_bg_1', 'Panel_shards_num', 'Button_onebond']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.show('Panel_two');
    ui.show('Panel_equip');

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

    let activeSlotIdx = 0;
    let selectedConfigId = null;
    let craftQty = 1;

    const icCoin = ui.el('Image_coin');
    if (icCoin) { icCoin.style.backgroundImage = ''; icCoin.innerHTML = packIcon('cur:GOLD', 48) || ''; }
    ui.text('Text_compose', 'Chế tạo');
    const compBtn = ui.el('Button_compose');
    if (compBtn) compBtn.style.left = '255px';

    let nameBanner = ui.root.querySelector('.cl-forge-name');
    if (!nameBanner) {
        nameBanner = document.createElement('div');
        nameBanner.className = 'hvu hvu-text cl-forge-name';
        nameBanner.style.cssText = 'left:120px;bottom:1012px;width:480px;height:38px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.8);border:1px solid #d4af5a;font-size:20px;color:#ffe873;z-index:10';
        ui.root.appendChild(nameBanner);
    }

    function draw() {
        const slot = SLOT_TABS[activeSlotIdx] || SLOT_TABS[0];
        const items = allItems
            .filter(it => Number(it.itemType) === slot.itemType)
            .sort((a, b) => (Number(a.quality || 0) - Number(b.quality || 0)) || (Number(a.star || 0) - Number(b.star || 0)));

        SLOT_TABS.forEach((st, idx) => {
            const b = ui.el(st.btn);
            if (!b) return;
            const on = idx === activeSlotIdx;
            b.style.filter = on ? 'brightness(1.22) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) { t.textContent = st.label; t.style.color = on ? '#ffe873' : '#f2e8cf'; t.style.textShadow = '0 1px 3px #000'; }
        });

        let selected = items.find(it => Number(it.configId) === Number(selectedConfigId)) || items[0] || null;
        if (selected) selectedConfigId = selected.configId;

        // Lưới danh sách trang bị có thể chế tạo
        const list = ui.el('ListView_equip');
        if (list) {
            list.innerHTML = '';
            list.style.gap = '12px';
            list.style.padding = '10px 14px';
            items.forEach((it) => {
                const wrap = document.createElement('div');
                wrap.className = 'hvu hvu-clickable';
                wrap.style.cssText = 'position:relative;width:110px;height:110px;cursor:pointer';
                const q = Math.max(1, Math.min(6, Number(it.quality || 2)));
                const cell = itemCell({
                    iconHtml: renderEquipIcon(slot.slotType, 'VALOR', qualityToGrade(q), 100),
                    quality: q,
                    count: `${it.star || 1}★`,
                });
                if (selected && Number(it.configId) === Number(selected.configId)) {
                    cell.style.outline = '4px solid #ffe873';
                    cell.style.boxShadow = '0 0 14px #ffd36b';
                }
                mountItem(wrap, cell);
                wrap.title = `${it.name} • Phẩm ${it.quality} • ${it.star}★ • Đúc: ${fmtCompact(craftCostOf(it))} Vàng`;
                wrap.onclick = (ev) => {
                    ev.stopPropagation();
                    selectedConfigId = it.configId;
                    craftQty = 1;
                    draw();
                };
                list.appendChild(wrap);
            });
        }

        // Khung xem trước trái & phải
        const lowBox = ui.el('Panel_item_low')?.querySelector('[data-n="Panel_item"]');
        const highBox = ui.el('Panel_item_high');
        if (selected) {
            const q = Math.max(1, Math.min(6, Number(selected.quality || 2)));
            const makeCell = () => itemCell({
                iconHtml: renderEquipIcon(slot.slotType, 'VALOR', qualityToGrade(q), 100),
                quality: q,
                count: `${selected.star || 1}★`,
            });
            mountItem(lowBox, itemCell({ iconHtml: packIcon('cur:GOLD', 90) || '', quality: 4, count: fmtCompact(craftCostOf(selected) * craftQty) }));
            mountItem(highBox, makeCell());
            nameBanner.textContent = `${selected.name} • Phẩm ${selected.quality} • ${selected.star}★`;
            const totalCost = craftCostOf(selected) * craftQty;
            const myGold = Number(state.data?.profile?.gold || 0);
            ui.text('Text_compos_num', String(craftQty));
            const cn = ui.text('Text_coin_num', `${fmtCompact(totalCost)}`);
            if (cn) cn.style.color = myGold >= totalCost ? '#ffe873' : '#ff7b7b';
            ui.enable('Button_compose', myGold >= totalCost);
        } else {
            nameBanner.textContent = 'Chưa có mẫu trang bị cho ô này';
            ui.text('Text_compos_num', '0');
            ui.text('Text_coin_num', '0');
            ui.enable('Button_compose', false);
        }
    }

    SLOT_TABS.forEach((st, idx) => {
        ui.click(st.btn, () => { activeSlotIdx = idx; selectedConfigId = null; craftQty = 1; draw(); });
    });
    ui.click('Button_minus', () => { craftQty = Math.max(1, craftQty - 1); draw(); });
    ui.click('Button_add', () => { craftQty = Math.min(10, craftQty + 1); draw(); });
    ui.click('Button_compose', () => withActionLock(async () => {
        if (!selectedConfigId) return;
        try {
            let lastName = '';
            for (let i = 0; i < craftQty; i++) {
                const crafted = await GameApi.craftOriginalEquipment(selectedConfigId);
                lastName = crafted.name || lastName;
            }
            await refreshState();
            showToast(`Đã chế tạo ${craftQty}× ${lastName} vào kho Trang Bị!`);
            draw();
        } catch (e) {
            showToast(e.message || 'Không chế tạo được trang bị', true);
        }
    }));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    draw();
    return ui;
}
