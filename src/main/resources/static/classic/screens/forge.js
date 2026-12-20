// Classic — Đúc Trang Bị (UIEquip CSB gốc + G12 Ghép 3→1 TAB_EquipComp / Ghép nhanh / Nung chảy UIEquipSmelReward).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { renderEquipIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openItemDetailModal, openRewardModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { openHvbvRuneCompose } from './sigil.js';

const FORGE_RULE_SECTIONS = [
    {
        heading: 'Quy tắc Ghép & Nung Chảy Trang Bị',
        lines: [
            '1. Dùng 3 trang bị cùng bậc chưa mặc + Vàng để ghép lên 1 trang bị bậc cao hơn theo bảng TAB_EquipComp (4 ô Vũ Khí / Giáp / Phụ Kiện / Giày và tab Thần Trang).',
            '2. Bấm "Ghép nhanh" để xem trước toàn bộ trang bị ghép tầng liên tiếp và tổng chi phí Vàng trước khi xác nhận.',
            '3. Nung chảy giúp phân giải toàn bộ trang bị thừa chưa mặc (phẩm ≤ Lam) nhận lại Vàng và Điểm Đúc (8021).',
            '4. Toàn bộ lịch sử ghép, ghép nhanh và nung chảy được lưu tối đa 50 lần gần nhất trong mục Lịch sử.',
        ],
    },
    {
        heading: 'Ghép Bảo Khí (Luật 75) & Chọn Thuộc Tính (Luật 77)',
        lines: [
            '1. Bảo Khí cùng loại, phẩm, cấp sao và vị trí có thể ghép 3→1 lên cấp sao cao hơn (mở đến 4 sao) và kế thừa lượt tẩy luyện.',
            '2. Khi ghép Bảo Khí có thể giữ thuộc tính ngẫu nhiên hiện có (Ưu Tú 1 dòng, Hoàn Mỹ 2 dòng; cùng 1 thuộc tính chỉ chọn 1, giá trị cố định và tỉ lệ được tính khác loại).',
            '3. Khi bán Bảo Khí, vật liệu tẩy luyện được hoàn trả theo lượt đã tẩy.',
        ],
    },
    {
        heading: 'Tôi Luyện Ấn Ký (Luật 79)',
        lines: [
            '1. Ấn Ký V (Đỏ/Vàng) có thể tiến bậc bằng cách tôi luyện, tăng mạnh chỉ số cố định và cộng thêm cấp kỹ năng Ấn Ký (+1).',
            '2. Quá trình tôi luyện bảo toàn chỉ số và mở khóa thêm dòng tỉ lệ thuộc tính khi đạt bậc cao hơn.',
        ],
    },
];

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
    const runeHost = ui.el('Panel_rune');
    mountItem(runeHost, itemCell({
        icon: '/classic-game/res/icon/Item/item_8021.png',
        quality: 4,
        count: `+${fmtCompact(res.forgePointsGained)}`,
    }));
    if (runeHost) {
        runeHost.style.cursor = 'pointer';
        runeHost.style.pointerEvents = 'auto';
        runeHost.onclick = (ev) => {
            ev.stopPropagation();
            openItemDetailModal({ itemId: 8021, name: 'Điểm Đúc', icon: '/classic-game/res/icon/Item/item_8021.png', quality: 4, count: fmtCompact(res.forgePointsGained) });
        };
    }
    ui.text('Text_sure', 'Xác nhận');
    ui.click('Button_Sure', () => ui.close());
}

function fmtLogTime(isoStr) {
    if (!isoStr) return '';
    try {
        const d = new Date(isoStr);
        if (Number.isNaN(d.getTime())) return String(isoStr).slice(0, 19);
        const pad = (v) => String(v).padStart(2, '0');
        return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
    } catch {
        return String(isoStr).slice(0, 19);
    }
}

async function openAutoComposePreviewPopup(itemType, onComposed) {
    let preview;
    try {
        preview = await GameApi.previewSynthesizeAllOriginalEquipments(itemType);
    } catch (err) {
        showToast(err?.message || 'Không thể xem trước ghép nhanh', true);
        return;
    }
    if (!preview || !preview.items || !preview.items.length) {
        showToast('Chưa đủ bộ 3 trang bị cùng bậc để ghép nhanh.', true);
        return;
    }

    const ui = await openHvbvScreen('UIEquipSynthesizes', { touchClose: true });
    ui.hide('Panel_equip_item');
    ui.hide('Panel_line');
    ui.click('Panel_touch', () => ui.close());
    ui.click('Button_close', () => ui.close());
    const titleImg = ui.el('Image_show_bg')?.querySelector('[data-n="Image_2"]:last-of-type') || ui.all('Image_2').pop();
    if (titleImg) titleImg.style.backgroundImage = `url('/classic-game/res/icon/UITitle/title_4.png')`;

    ui.text('Text_close', 'Hủy');
    ui.text('Text_sure', 'Xác nhận');
    const tips = ui.el('Text_tips');
    if (tips) {
        tips.textContent = `Tiêu hao ${fmtCompact(preview.goldCost)} Vàng để ghép nhanh ${preview.totalCount} trang bị bậc cao:`;
        tips.style.width = '580px';
        tips.style.fontSize = '21px';
        tips.style.color = preview.enoughGold ? '#5c2f0c' : '#b91c1c';
        tips.style.textShadow = 'none';
    }

    const list = ui.el('ListView_equip');
    const tpl = ui.el('Panel_equip_item');
    if (list && tpl) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'nowrap';
        list.style.alignItems = 'center';
        list.style.justifyContent = preview.items.length <= 4 ? 'center' : 'flex-start';
        list.style.gap = '10px';
        list.style.overflowX = 'auto';
        list.style.overflowY = 'hidden';

        preview.items.forEach((it) => {
            const card = tpl.cloneNode(true);
            card.classList.remove('hvu-hide');
            card.style.position = 'relative';
            card.style.left = '';
            card.style.bottom = '';
            card.style.flex = '0 0 110px';
            const slot = card.querySelector('[data-n="Panel_equip"]');
            const nm = card.querySelector('[data-n="Text_equip_name"]');
            if (slot) {
                mountItem(slot, itemCell({
                    icon: `/classic-game/res/icon/Item/item_${Number(it.icon || it.configId || 0)}.png`,
                    quality: equipFrameQ(it.quality),
                    stars: Math.max(1, Math.min(6, Number(it.star || 1))),
                    count: `×${it.count}`,
                    size: 98,
                }));
            }
            if (nm) {
                nm.textContent = it.name || `#${it.configId}`;
                nm.style.width = '108px';
                nm.style.left = '1px';
                nm.style.fontSize = '13px';
                nm.style.color = '#5c2f0c';
                nm.style.textShadow = 'none';
                nm.style.whiteSpace = 'nowrap';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
                nm.style.display = 'block';
                nm.style.textAlign = 'center';
            }
            list.appendChild(card);
        });
    }

    ui.enable('Button_Sure', Boolean(preview.enoughGold));
    ui.click('Button_Sure', () => withActionLock(async () => {
        if (!preview.enoughGold) {
            showToast(`Không đủ Vàng (cần ${fmtCompact(preview.goldCost)} Vàng).`, true);
            return;
        }
        try {
            const res = await GameApi.synthesizeAllOriginalEquipments(itemType);
            ui.close();
            if (typeof onComposed === 'function') await onComposed(res);
            if (preview.items.length) {
                await openRewardModal({
                    title: 'GHÉP NHANH THÀNH CÔNG',
                    subtitle: res.message || `Đã ghép ${res.synthesizedCount} trang bị`,
                    items: preview.items.map((it) => ({
                        icon: `/classic-game/res/icon/Item/item_${Number(it.icon || it.configId || 0)}.png`,
                        quality: equipFrameQ(it.quality),
                        count: `×${it.count}`,
                        name: it.name,
                    })),
                });
            }
        } catch (err) {
            showToast(err?.message || 'Ghép nhanh thất bại', true);
        }
    }));
}

async function openEquipRecordPopup() {
    const ui = await openHvbvScreen('UIEquipRecord', { touchClose: true });
    ui.hide('Panel_equip');
    ui.hide('Panel_equip_item');
    ui.click('Panel_touch', () => ui.close());
    ui.img('Image_title', '/classic-game/res/icon/UITitle/title_23.png');

    const list = ui.el('ListView_equip_show');
    const rowTpl = ui.el('Panel_equip');
    const itemTpl = ui.el('Panel_equip_item');
    ui.show('Image_no_list', false);
    ui.text('Text_no_list_des', 'Chưa có lịch sử đúc trang bị');

    let logs = [];
    try {
        logs = await GameApi.getOriginalEquipComposeLog();
    } catch (err) {
        showToast(err?.message || 'Không tải được lịch sử đúc', true);
        logs = [];
    }

    if (!Array.isArray(logs) || !logs.length) {
        ui.show('Image_no_list', true);
        return;
    }

    if (list && rowTpl) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '6px 0';

        logs.forEach((log) => {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 166px';
            const q = (n) => row.querySelector(`[data-n="${n}"]`);

            const isSmelt = log.actionType === 'SMELT';
            const typeLabel = isSmelt ? 'Nung chảy' : (log.actionType === 'AUTO_COMPOSE' ? 'Ghép nhanh' : 'Ghép trang bị');
            const tm = q('Text_times');
            if (tm) {
                tm.textContent = `${fmtLogTime(log.createdAt)} • ${typeLabel}`;
                tm.style.width = '380px';
                tm.style.justifyContent = 'flex-start';
                tm.style.fontSize = '16px';
            }
            const compDes = q('Text_composite_des');
            if (compDes) {
                compDes.textContent = isSmelt ? 'Nhận:' : 'Thành phẩm:';
                compDes.style.width = '128px';
                compDes.style.justifyContent = 'flex-start';
                compDes.style.fontSize = '17px';
            }
            const costDes = q('Text_cost_des');
            if (costDes) {
                costDes.textContent = isSmelt ? 'Nhận Vàng:' : 'Tiêu hao:';
                costDes.style.width = '104px';
                costDes.style.justifyContent = 'flex-start';
                costDes.style.fontSize = '17px';
            }
            const costIcon = q('Image_cost_icon');
            if (costIcon) costIcon.style.backgroundImage = `url('/classic-game/res/icon/Item/item_8001.png')`;
            const costNum = q('Text_cost_num');
            if (costNum) {
                costNum.textContent = fmtCompact(log.goldAmount || 0);
                costNum.style.left = '166px';
                costNum.style.width = '140px';
                costNum.style.justifyContent = 'flex-start';
                costNum.style.fontSize = '18px';
            }

            const compList = q('ListView_composite');
            if (compList) {
                compList.innerHTML = '';
                compList.style.width = '460px';
                compList.style.display = 'flex';
                compList.style.flexDirection = 'row';
                compList.style.flexWrap = 'nowrap';
                compList.style.alignItems = 'center';
                compList.style.gap = '8px';
                compList.style.overflowX = 'auto';
                compList.style.overflowY = 'hidden';

                (log.items || []).forEach((it) => {
                    const holder = itemTpl ? itemTpl.cloneNode(true) : document.createElement('div');
                    holder.classList.remove('hvu-hide');
                    holder.style.position = 'relative';
                    holder.style.left = '';
                    holder.style.bottom = '';
                    holder.style.width = '88px';
                    holder.style.height = '88px';
                    holder.style.flex = '0 0 88px';
                    mountItem(holder, itemCell({
                        icon: `/classic-game/res/icon/Item/item_${Number(it.icon || it.configId || 0)}.png`,
                        quality: equipFrameQ(it.quality),
                        stars: isSmelt ? 0 : Math.max(1, Math.min(6, Number(it.star || 1))),
                        count: fmtCompact(it.count || 1),
                        size: 86,
                    }));
                    holder.title = `${it.name || `#${it.configId}`} ×${fmtCompact(it.count || 1)}`;
                    compList.appendChild(holder);
                });
            }
            list.appendChild(row);
        });
    }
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

    // Nút Ghép nhanh (Button_onebond), Lịch sử ghép gốc (Button_records → UIEquipRecord), Nung chảy & Quy tắc (? Luật 75/77/79)
    const oneBondBtn = ui.el('Button_onebond');
    if (oneBondBtn) {
        const t = oneBondBtn.querySelector('.hvu-text');
        if (t) { t.textContent = 'Ghép nhanh'; t.style.fontSize = '21px'; }
    }
    const recBtn = ui.el('Button_records');
    if (recBtn) {
        recBtn.title = 'Xem lịch sử ghép / ghép nhanh / nung chảy trang bị';
        const rt = recBtn.querySelector('[data-n="Text_records"]');
        if (rt) {
            rt.textContent = 'Lịch sử';
            rt.style.width = '92px';
            rt.style.left = '-4px';
            rt.style.justifyContent = 'center';
            rt.style.fontSize = '16px';
        }
    }

    // Nút Nung chảy chuyên biệt góc trái trên (cân xứng với Button_records góc phải trên)
    const smeltBtn = document.createElement('button');
    smeltBtn.type = 'button';
    smeltBtn.className = 'hvu hvu-btn hvu-clickable cl-forge-smelt-btn';
    smeltBtn.style.cssText = 'left:22px;bottom:1022px;width:96px;height:40px;border-radius:12px;'
        + 'background:linear-gradient(180deg,#d97706,#92400e);border:2px solid #fde68a;'
        + 'font:800 16px HVBV-UTM,sans-serif;color:#fff7dc;text-shadow:0 1px 3px #000;z-index:14;cursor:pointer';
    smeltBtn.textContent = 'Nung chảy';
    smeltBtn.title = 'Nung chảy trang bị thừa phẩm ≤ Lam lấy Vàng & Điểm Đúc (8021)';
    ui.root.appendChild(smeltBtn);

    // Nút Quy tắc (?) Luật 75, 77, 79
    const ruleBtn = document.createElement('button');
    ruleBtn.type = 'button';
    ruleBtn.className = 'hvu hvu-btn hvu-clickable cl-forge-rule-btn';
    ruleBtn.style.cssText = 'left:646px;bottom:1118px;width:46px;height:46px;border-radius:50%;'
        + 'background:radial-gradient(circle at 35% 30%,#fff2a6,#e8a618 70%,#a86504);border:2px solid #fff6cf;'
        + 'font:900 26px/1 HVBV-UTM,sans-serif;color:#2b1600;text-shadow:0 1px 0 #fff4b8;'
        + 'box-shadow:0 3px 8px rgba(0,0,0,.55);display:flex;align-items:center;justify-content:center;z-index:16;cursor:pointer';
    ruleBtn.textContent = '?';
    ruleBtn.title = 'Quy tắc Đúc Trang Bị (Luật 75, 77, 79)';
    ruleBtn.onclick = (ev) => {
        ev.stopPropagation();
        openRuleModal({
            title: 'Quy Tắc Đúc & Ghép',
            sections: FORGE_RULE_SECTIONS,
        });
    };
    ui.root.appendChild(ruleBtn);

    let activeSlotIdx = 0;
    let selectedConfigId = null;
    let craftQty = 1;

    const icCoin = ui.el('Image_coin');
    if (icCoin) { icCoin.style.backgroundImage = ''; icCoin.innerHTML = packIcon('cur:GOLD', 48) || ''; }

    let nameBanner = ui.root.querySelector('.cl-forge-name');
    if (!nameBanner) {
        nameBanner = document.createElement('div');
        nameBanner.className = 'hvu hvu-text cl-forge-name';
        nameBanner.style.cssText = 'left:128px;bottom:1026px;width:464px;height:34px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.86);border:1px solid #d4af5a;font-size:17px;color:#ffe873;z-index:10';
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
        ui.enable('Button_onebond', true);
        if (oneBondBtn) oneBondBtn.style.opacity = totalSynthAvail > 0 ? '1' : '0.78';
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
            const craftedQty = craftQty;
            craftQty = 1;
            draw();
            window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
            await showRewardPopup(res, {
                title: 'GHÉP TRANG BỊ THÀNH CÔNG',
                fallbackItems: [{ itemId: rec.targetConfigId || selectedConfigId, name: rec.targetName || rec.name || 'Trang bị', icon: rec.targetIcon || rec.targetConfigId || selectedConfigId, quality: rec.targetQuality || 4, count: craftedQty }],
            });
        } catch (err) {
            showToast(err.message || 'Không ghép được trang bị', true);
        }
    }));

    ui.click('Button_onebond', () => {
        openAutoComposePreviewPopup(0, async () => {
            await refreshState();
            await loadRecipes();
            draw();
            window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
        });
    });

    ui.click('Button_records', () => openEquipRecordPopup());

    smeltBtn.onclick = async (ev) => {
        ev.stopPropagation();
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
    };

    ui.click('Button_back', () => ui.close());
    draw();
}
