// Classic — E2 Thánh Đường / Thánh Văn gốc (hallow_pb / TAB_Hallows* / UIMyHeroBag.Panel_sacristy + UIMyHeroSacristyStrong).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const HALLOWS_RULE_102_SECTIONS = [
    {
        heading: 'Quy tắc Cường hóa Thánh Văn (Luật 102)',
        lines: [
            '1. Cấp người chơi đạt 140, hơn nữa kích hoạt toàn bộ Thánh Văn sẽ mở Khắc ấn Thánh Văn.',
            '2. Khắc ấn Thánh Văn có thể tăng mạnh thuộc tính anh hùng phe này, và tăng hiệu quả khắc chế giữa các phe.',
            '3. Khắc ấn Thánh Văn đạt giai đoạn nhất định có thể kích hoạt Ánh Sáng Đa Sắc, giới hạn phe đột phá, tăng thuộc tính toàn bộ anh hùng.',
            '4. Đá Khắc Ấn Đa Sắc là vật liệu trung tâm của Ánh Sáng Đa Sắc.',
            '5. Khắc ấn phe Hỗn Độn không thể dưỡng, dựa vào cấp khắc ấn của Thánh Văn khác tiến hành bình quân, hơn nữa sẽ không buff lặp lại thuộc tính toàn thể anh hùng.',
        ],
    },
];

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_SAC = '/classic-game/res/icon/Sacristy/';

let hallowsData = null;
let selectedRace = 1;
let subTab = 'up'; // 'up' | 'advance' | 'achieve'
let wiredBagUi = null;

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function fmtAttrVal(a) {
    if (a.percent) {
        const pct = (Number(a.value || 0) / 100).toFixed(1).replace(/\.0$/, '');
        return `+${pct}%`;
    }
    return `+${fmt(a.value)}`;
}

function fmtAttrDelta(a) {
    if (!a.nextDelta) return '';
    if (a.percent) {
        const pct = (Number(a.nextDelta || 0) / 100).toFixed(1).replace(/\.0$/, '');
        return `(+${pct}%)`;
    }
    return `(+${fmt(a.nextDelta)})`;
}

function getCurrentHallow() {
    const list = hallowsData?.hallows || [];
    return list.find(h => h.race === selectedRace) || list[0] || null;
}

function cycleRace(dir) {
    const list = hallowsData?.hallows || [];
    if (!list.length) return;
    const idx = Math.max(0, list.findIndex(h => h.race === selectedRace));
    const next = (idx + dir + list.length) % list.length;
    selectedRace = list[next].race;
}

function renderCostSlots(panel, costs) {
    if (!panel) return;
    const slots = [
        panel.querySelector('[data-n="Panel_diamond"]'),
        panel.querySelector('[data-n="Panel_gold"]'),
        panel.querySelector('[data-n="Panel_item_1"]'),
        panel.querySelector('[data-n="Panel_item_2"]'),
        panel.querySelector('[data-n="Panel_item_3"]'),
    ].filter(Boolean);

    slots.forEach((slotEl, i) => {
        const c = (costs || [])[i];
        slotEl.classList.toggle('hvu-hide', !c);
        if (!c) return;
        const iconUrl = `${ICON_ITEM}${c.icon || c.itemId}.png`;
        slotEl.querySelectorAll('[data-n="Image_diamond"], [data-n="Image_icon"], [data-n="Image_item"]').forEach(el => {
            el.style.backgroundImage = `url('${iconUrl}')`;
            el.style.backgroundSize = 'contain';
            el.style.backgroundPosition = 'center';
            el.style.zIndex = '6';
            el.classList.remove('hvu-hide');
        });
        let iconBadge = slotEl.querySelector('.cl-hallow-cost-ic');
        if (!slotEl.querySelector('[data-n="Image_diamond"], [data-n="Image_icon"], [data-n="Image_item"]')) {
            if (!iconBadge) {
                iconBadge = document.createElement('img');
                iconBadge.className = 'hvu cl-hallow-cost-ic';
                iconBadge.style.cssText = 'left:-10px;bottom:-4px;width:44px;height:44px;object-fit:contain;z-index:8;pointer-events:none';
                slotEl.appendChild(iconBadge);
            }
            iconBadge.src = iconUrl;
            iconBadge.alt = c.name || '';
        }
        const inc = slotEl.querySelector('[data-n="Button_increase"]');
        if (inc) inc.classList.add('hvu-hide');
        const txt = slotEl.querySelector('[data-n="Text_deposit"]') || slotEl.querySelector('.hvu-text');
        if (txt) {
            const enough = Number(c.owned || 0) >= Number(c.required || 0);
            txt.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.required)}`;
            txt.style.left = '44px';
            txt.style.width = '144px';
            txt.style.justifyContent = 'center';
            txt.style.fontSize = '16px';
            txt.style.color = enough ? '#8effa6' : '#ff8c8c';
            txt.style.whiteSpace = 'nowrap';
        }
        slotEl.title = `${c.name}: có ${fmt(c.owned)} / cần ${fmt(c.required)}`;
    });
}

function renderAttrPills(container, attrs, emptyMsg = 'Chưa có thuộc tính.') {
    if (!container) return;
    container.innerHTML = '';
    container.style.display = 'flex';
    container.style.flexWrap = 'wrap';
    container.style.alignItems = 'center';
    container.style.alignContent = 'flex-start';
    container.style.gap = '8px';
    container.style.padding = '4px 8px';

    if (!attrs || !attrs.length) {
        const empty = document.createElement('div');
        empty.className = 'hvu hvu-text';
        empty.style.cssText = 'position:relative;width:100%;height:42px;justify-content:center;align-items:center;font-size:18px;color:#ead7b7';
        empty.textContent = emptyMsg;
        container.appendChild(empty);
        return;
    }

    for (const a of attrs) {
        const pill = document.createElement('div');
        pill.className = 'hvu';
        pill.style.cssText = 'position:relative;min-width:186px;height:38px;padding:0 12px;border-radius:10px;'
            + 'background:rgba(28,18,42,.82);border:1px solid rgba(255,211,107,.5);'
            + 'display:inline-flex;align-items:center;justify-content:space-between;gap:8px;font-size:16px;color:#fff6e0';
        const deltaHtml = a.nextDelta
            ? `<span style="color:#6bff95;font-size:14px;font-weight:700">${fmtAttrDelta(a)}</span>`
            : '';
        pill.innerHTML = `<span style="color:#ffd882;font-weight:700">${a.label}</span>`
            + `<span style="font-weight:800">${fmtAttrVal(a)} ${deltaHtml}</span>`;
        container.appendChild(pill);
    }
}

// =====================================================================
// Popup Cường Hóa Thánh Văn (UIMyHeroSacristyStrong.json)
// =====================================================================
async function openStrengthenModal(bagUi) {
    const ui = await openHvbvScreen('UIMyHeroSacristyStrong', { touchClose: false });
    const action = ui.el('Panel_action');
    if (action) {
        action.style.left = '0px';
        action.style.bottom = '0px';
    }
    ['Panel_att', 'Text_chaos', 'Image_2', 'Image_sacristy', 'Panel_sacristy_effect', 'Image_title'].forEach(n => ui.hide(n));
    const img3 = ui.el('Image_3');
    if (img3) {
        const titleTxt = document.createElement('div');
        titleTxt.className = 'hvu hvu-text';
        titleTxt.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;'
            + 'font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802';
        titleTxt.textContent = 'Cường Hóa Thánh Văn';
        img3.innerHTML = '';
        img3.appendChild(titleTxt);
    }

    const closeSelf = () => ui.close();
    const touch = ui.el('Panel_touch');
    if (touch) touch.onclick = (ev) => { if (ev.target === touch) closeSelf(); };

    // Nút quay lại góc dưới trái
    const backBtn = document.createElement('button');
    backBtn.type = 'button';
    backBtn.dataset.n = 'Button_strong_back';
    backBtn.className = 'hvu hvu-btn hvu-clickable';
    backBtn.title = 'Đóng';
    backBtn.style.cssText = `left:34px;bottom:146px;width:110px;height:62px;border:none;background:transparent url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:25`;
    backBtn.onclick = (ev) => { ev.stopPropagation(); closeSelf(); };
    ui.root.appendChild(backBtn);

    function renderStrong() {
        const h = getCurrentHallow();
        if (!h) return;

        const wing = ui.el('Image_sacristy_wing');
        if (wing) ui.img(wing, `${ICON_SAC}sacristy_bg_${h.icon || 1}.png`);
        const iconHolder = ui.el('Panel_effect');
        if (iconHolder) {
            iconHolder.innerHTML = `<img src="${ICON_SAC}sacristy_${h.icon || 1}.png" alt="${h.name}" style="position:absolute;left:-105px;bottom:-105px;width:260px;height:260px;object-fit:contain;pointer-events:none;filter:drop-shadow(0 6px 14px rgba(0,0,0,.65))">`;
        }

        ui.text('Text_title', `${h.name} +${h.strongLv}`);
        const tEl = ui.el('Text_title');
        if (tEl) { tEl.style.left = '0px'; tEl.style.width = '330px'; tEl.style.justifyContent = 'center'; tEl.style.fontSize = '22px'; }

        const isChaos = h.race === 7;
        ui.text('Text_att_1', `Thuộc tính phe (${h.name})`);
        ui.text('Text_att_2', 'Ánh Sáng Đa Sắc (Thuộc tính toàn anh hùng)');
        ui.hide('Text_no_1');
        ui.hide('Text_no_2');

        renderAttrPills(
            ui.el('ListView_att_1'),
            h.strongAttrs,
            isChaos
                ? 'Khắc ấn Hỗn Loạn tự động lấy bình quân cấp khắc ấn của 5 Thánh Văn còn lại.'
                : 'Chưa cường hóa — bấm Cường Hóa để tăng thuộc tính phe!'
        );

        const att2 = ui.el('ListView_att_2');
        if (att2) {
            if (isChaos) {
                att2.innerHTML = '';
                const note = document.createElement('div');
                note.className = 'hvu hvu-text';
                note.style.cssText = 'position:relative;width:100%;min-height:42px;padding:4px 8px;justify-content:center;align-items:center;text-align:center;font-size:16px;font-weight:700;text-shadow:none;color:#7a4512;white-space:normal;line-height:1.35';
                note.textContent = 'Luật 102 #5: Khắc ấn Hỗn Độn tự bình quân 5 hệ cơ bản và không buff lặp lại thuộc tính toàn thể anh hùng.';
                att2.appendChild(note);
            } else if ((h.strongTeamAttrs || []).length > 0) {
                renderAttrPills(att2, h.strongTeamAttrs, '');
            } else {
                att2.innerHTML = '';
                const req = document.createElement('div');
                req.className = 'hvu hvu-text';
                req.style.cssText = 'position:relative;width:100%;height:42px;justify-content:center;align-items:center;font-size:17px;font-weight:700;text-shadow:none;'
                    + `color:${h.lv >= h.strongNeedHallLv ? '#147a32' : '#b91c1c'}`;
                req.textContent = h.strongLv >= h.strongMaxLv
                    ? `Đã đạt cấp Cường Hóa tối đa (+${h.strongMaxLv})`
                    : (h.strongNeedHallLv > 0
                        ? `Yêu cầu Thánh Văn Lv.${h.strongNeedHallLv} (hiện Lv.${h.lv}) • Cấp tiếp theo: +${h.strongLv + 1}`
                        : `Đạt mốc Cường Hóa cao hơn để mở Ánh Sáng Đa Sắc (+${h.strongLv + 1}/${h.strongMaxLv})`);
                att2.appendChild(req);
            }
        }

        const costPanel = ui.el('Panel_cost');
        const chaosTxt = ui.el('Text_chaos');
        if (chaosTxt) {
            ui.show(chaosTxt, isChaos);
            if (isChaos) {
                chaosTxt.textContent = `Hỗn Loạn tự bình quân 5 hệ (+${h.strongLv}) — không cần tiêu hao`;
                chaosTxt.style.whiteSpace = 'normal';
                chaosTxt.style.textAlign = 'center';
            }
        }
        if (costPanel) ui.show(costPanel, !isChaos);
        ui.text('Text_cost', 'Tiêu hao:');
        const isMax = h.strongLv >= h.strongMaxLv;
        ui.show('Text_max', !isChaos && isMax);
        ui.text('Text_max', 'Đã tối đa');
        ui.show('Text_max_0', false);
        if (!isChaos) renderCostSlots(costPanel, h.strongCosts);

        const btn = ui.el('Button_cost');
        if (btn) {
            ui.show(btn, !isChaos && !isMax);
            btn.classList.toggle('hvu-disabled', isChaos || !h.canStrengthen);
            let lbl = btn.querySelector('.hvu-text');
            if (!lbl) {
                lbl = document.createElement('div');
                lbl.className = 'hvu hvu-text';
                lbl.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;font-size:22px;font-weight:700;text-shadow:0 2px 3px rgba(0,0,0,.65)';
                btn.appendChild(lbl);
            }
            lbl.textContent = 'Cường hóa';
        }
    }

    ui.click('Button_left', () => { cycleRace(-1); renderStrong(); renderHallowsPanel(bagUi); });
    ui.click('Button_right', () => { cycleRace(1); renderStrong(); renderHallowsPanel(bagUi); });
    ui.click('Button_ques', () => openRuleModal({
        title: 'Cường Hóa Thánh Văn',
        sections: HALLOWS_RULE_102_SECTIONS,
    }));
    ui.click('Button_cost', () => withActionLock(async () => {
        const h = getCurrentHallow();
        if (!h) return;
        try {
            const res = await GameApi.strengthenOriginalHallow(h.race);
            hallowsData = res.overview;
            await refreshState();
            renderStrong();
            renderHallowsPanel(bagUi);
            showToast(res.message || 'Cường hóa thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể cường hóa Thánh Văn.', true);
        }
    }));

    renderStrong();
}

// =====================================================================
// Giao diện chính trong UIMyHeroBag.Panel_sacristy
// =====================================================================
function renderHallowsPanel(bagUi) {
    if (!bagUi || !hallowsData) return;
    const panel = bagUi.el('Panel_sacristy');
    if (!panel) return;
    const q = (n) => panel.querySelector(`[data-n="${n}"]`);
    const h = getCurrentHallow();
    if (!h) return;

    // Ẩn các node template / trạng thái khóa
    ['Panel_lock', 'Text_chaos_noup', 'Panel_property', 'Panel_property_show', 'Image_locked', 'Panel_base', 'Panel_award_1']
        .forEach(n => { const el = q(n); if (el) el.classList.add('hvu-hide'); });

    // Hình Thánh Văn & nền hệ gốc (res/icon/Sacristy/)
    const bgEl = q('Image_badge');
    if (bgEl) bgEl.style.backgroundImage = `url('${ICON_SAC}sacristy_bg_${h.icon || 1}.png')`;
    const sacImg = q('Image_sacristy');
    if (sacImg) {
        sacImg.style.backgroundImage = `url('${ICON_SAC}sacristy_${h.icon || 1}.png')`;
        sacImg.style.backgroundSize = 'contain';
        sacImg.style.backgroundPosition = 'center';
    }

    const nameEl = q('Text_name');
    if (nameEl) {
        nameEl.textContent = h.name;
        nameEl.style.left = '192px';
        nameEl.style.width = '300px';
        nameEl.style.justifyContent = 'center';
        nameEl.style.fontSize = '23px';
        nameEl.style.color = '#ffe99e';
    }
    const markEl = q('Text_mark');
    if (markEl) {
        markEl.textContent = `Lv.${h.lv} • Bậc ${h.advStage} (${h.advStar}★) • +${h.strongLv}`;
        markEl.style.left = '152px';
        markEl.style.width = '380px';
        markEl.style.justifyContent = 'center';
        markEl.style.fontSize = '19px';
        markEl.style.color = '#fff4d4';
    }

    const strongTxt = q('Text_strong');
    if (strongTxt) { strongTxt.textContent = `Cường hóa +${h.strongLv}`; strongTxt.style.left = '0px'; strongTxt.style.width = '150px'; strongTxt.style.justifyContent = 'center'; strongTxt.style.fontSize = '16px'; }
    const lookTxt = q('Text_look');
    if (lookTxt) { lookTxt.textContent = 'Tổng quan'; lookTxt.style.left = '0px'; lookTxt.style.width = '100px'; lookTxt.style.justifyContent = 'center'; lookTxt.style.fontSize = '17px'; }

    // 3 sub-tab: Tăng cấp / Tiến bậc / Nhiệm vụ
    const btnUp = q('Button_up');
    const btnAdv = q('Button_advance ') || q('Button_advance');
    const btnAch = q('Button_achieve');
    const paintSub = (b, txtName, label, on) => {
        if (!b) return;
        b.style.filter = on ? 'brightness(1.22) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
        const t = b.querySelector(`[data-n="${txtName}"]`) || b.querySelector('.hvu-text');
        if (t) {
            t.textContent = label;
            t.style.left = '0px';
            t.style.width = '134px';
            t.style.justifyContent = 'center';
            t.style.fontSize = '19px';
            t.style.color = on ? '#ffe873' : '#f2e8d0';
        }
    };
    const claimableCount = (h.missions || []).filter(m => m.claimable).length;
    paintSub(btnUp, 'Text_up', 'Tăng cấp', subTab === 'up');
    paintSub(btnAdv, 'Text_advanced', 'Tiến bậc', subTab === 'advance');
    paintSub(btnAch, 'Text_achieve', claimableCount > 0 ? `Nhiệm vụ (${claimableCount})` : 'Nhiệm vụ', subTab === 'achieve');

    // Thuộc tính hiện tại của Thánh Văn (ListView_property)
    const propList = q('ListView_property');
    if (propList) {
        propList.style.left = '26px';
        propList.style.bottom = '248px';
        propList.style.width = '630px';
        propList.style.height = '90px';
        renderAttrPills(propList, h.totalAttrs, h.desc || 'Nâng cấp Thánh Văn để tăng thuộc tính toàn hệ!');
    }

    const pLv = q('Panel_lvup');
    const pAdv = q('Panel_advance');
    const pAch = q('Panel_achieve');
    const costPanel = q('Panel_cost');

    if (pLv) pLv.classList.toggle('hvu-hide', subTab !== 'up');
    if (pAdv) pAdv.classList.toggle('hvu-hide', subTab !== 'advance');
    if (pAch) pAch.classList.toggle('hvu-hide', subTab !== 'achieve');
    if (costPanel) costPanel.classList.toggle('hvu-hide', subTab === 'achieve');

    if (subTab === 'up' && pLv) {
        const d1 = pLv.querySelector('[data-n="Text_des_1"]');
        if (d1) { d1.textContent = 'Tổng LC cộng:'; d1.style.left = '14px'; d1.style.width = '160px'; d1.style.fontSize = '18px'; }
        const lvList = pLv.querySelector('[data-n="ListView_lv"]');
        if (lvList) {
            lvList.innerHTML = '';
            lvList.style.left = '178px';
            lvList.style.width = '430px';
            const badge = document.createElement('div');
            badge.className = 'hvu hvu-text';
            badge.style.cssText = 'position:relative;height:44px;align-items:center;font-size:19px;font-weight:800;color:#8a3b00;text-shadow:none';
            badge.textContent = `+${fmt(hallowsData.totalBonusPower)} Lực chiến Thánh Đường (cả 6 hệ)`;
            lvList.appendChild(badge);
        }
        const saLv = pLv.querySelector('[data-n="Text_sa_lv"]');
        if (saLv) { saLv.textContent = `Lv.${h.lv}/${h.maxLv}`; saLv.style.left = '14px'; saLv.style.width = '140px'; saLv.style.fontSize = '19px'; }
        const lvUpTxt = pLv.querySelector('[data-n="Text_lvup"]');
        if (lvUpTxt) {
            lvUpTxt.textContent = h.maxExp > 0 ? `${h.exp}/${h.maxExp}` : 'MAX';
            lvUpTxt.style.left = '174px';
            lvUpTxt.style.width = '440px';
            lvUpTxt.style.justifyContent = 'center';
            lvUpTxt.style.zIndex = '5';
            lvUpTxt.style.fontSize = '16px';
            lvUpTxt.style.fontWeight = '700';
            lvUpTxt.style.color = '#fff6d6';
            lvUpTxt.style.textShadow = '0 1px 2px #000';
        }
        const bar = pLv.querySelector('[data-n="LoadingBar_lv"]');
        if (bar) {
            const pct = h.maxExp > 0 ? Math.min(100, Math.round((h.exp * 100) / h.maxExp)) : 100;
            bar.style.clipPath = `inset(0 ${100 - pct}% 0 0)`;
        }
        const isMax = h.lv >= h.maxLv;
        const fullTxt = pLv.querySelector('[data-n="Text_lv_full"]');
        if (fullTxt) { fullTxt.classList.toggle('hvu-hide', !isMax); fullTxt.textContent = 'Đã đạt cấp tối đa'; }
        const upBtn = pLv.querySelector('[data-n="Button_up"]');
        if (upBtn) {
            upBtn.classList.toggle('hvu-hide', isMax);
            upBtn.classList.toggle('hvu-disabled', !h.canLevelUp);
            const ut = upBtn.querySelector('[data-n="Text_upgrade"]');
            if (ut) { ut.textContent = 'Tăng cấp'; ut.style.left = '0px'; ut.style.width = '162px'; ut.style.justifyContent = 'center'; }
        }
        const ct = costPanel?.querySelector('[data-n="Text_cost"]');
        if (ct) ct.textContent = 'Tiêu hao:';
        renderCostSlots(costPanel, h.levelUpCosts);
    }

    if (subTab === 'advance' && pAdv) {
        const d2 = pAdv.querySelector('[data-n="Text_des_2"]');
        if (d2) { d2.textContent = 'Yêu cầu:'; d2.style.left = '14px'; d2.style.width = '120px'; d2.style.fontSize = '18px'; }
        const advLvList = pAdv.querySelector('[data-n="ListView_advance_lv"]');
        if (advLvList) {
            advLvList.innerHTML = '';
            advLvList.style.left = '136px';
            advLvList.style.width = '470px';
            const reqEl = document.createElement('div');
            reqEl.className = 'hvu hvu-text';
            reqEl.style.cssText = `position:relative;height:44px;align-items:center;font-size:18px;font-weight:700;text-shadow:none;color:${h.lv >= h.advNeedHallLv ? '#147a32' : '#b91c1c'}`;
            reqEl.textContent = h.advIndex >= h.advMaxIndex
                ? 'Đã đạt Tiến Bậc tối đa!'
                : `Cần Thánh Văn Lv.${h.advNeedHallLv} (hiện Lv.${h.lv}) • Tăng HP% / Công% / Tốc`;
            advLvList.appendChild(reqEl);
        }
        const sa1 = pAdv.querySelector('[data-n="Text_sa_lv_1"]');
        if (sa1) { sa1.textContent = `Bậc ${h.advStage}`; sa1.style.left = '14px'; sa1.style.width = '110px'; sa1.style.fontSize = '19px'; }
        const aUp = pAdv.querySelector('[data-n="Text_advanceup"]');
        if (aUp) { aUp.textContent = `${h.advStar}/5★`; aUp.style.left = '100px'; aUp.style.width = '70px'; aUp.style.fontSize = '17px'; }
        for (let s = 1; s <= 5; s++) {
            const starBg = pAdv.querySelector(`[data-n="Image_advance_bg_${s}"]`);
            const light = starBg?.querySelector('[data-n="Image_advance_light"]');
            if (light) light.classList.toggle('hvu-hide', s > h.advStar);
        }
        const isMax = h.advIndex >= h.advMaxIndex;
        const fullTxt = pAdv.querySelector('[data-n="Text_advance_full"]');
        if (fullTxt) { fullTxt.classList.toggle('hvu-hide', !isMax); fullTxt.textContent = 'Đã đạt Tiến Bậc tối đa'; }
        const upgBtn = pAdv.querySelector('[data-n="Button_upgrade"]');
        if (upgBtn) {
            upgBtn.classList.toggle('hvu-hide', isMax);
            upgBtn.classList.toggle('hvu-disabled', !h.canAdvance);
            const ut = upgBtn.querySelector('[data-n="Text_upgrade"]');
            if (ut) { ut.textContent = 'Tiến bậc'; ut.style.left = '0px'; ut.style.width = '162px'; ut.style.justifyContent = 'center'; }
        }
        const rstBtn = pAdv.querySelector('[data-n="Button_reset"]');
        if (rstBtn) {
            rstBtn.classList.toggle('hvu-disabled', h.advIndex <= 0);
            const rt = rstBtn.querySelector('[data-n="Text_reset"]');
            if (rt) { rt.textContent = 'Cài lại'; rt.style.left = '0px'; rt.style.width = '84px'; rt.style.justifyContent = 'center'; rt.style.fontSize = '17px'; }
        }
        const ct = costPanel?.querySelector('[data-n="Text_cost"]');
        if (ct) ct.textContent = 'Tiêu hao:';
        renderCostSlots(costPanel, h.advanceCosts);
    }

    if (subTab === 'achieve' && pAch) {
        const tip = pAch.querySelector('[data-n="Text_Tips"]');
        if (tip) {
            tip.textContent = `Đạt mốc cấp ${h.name} để nhận thưởng Linh Hồn Thánh Văn & Vàng!`;
            tip.style.left = '24px';
            tip.style.width = '650px';
            tip.style.justifyContent = 'center';
            tip.style.fontSize = '18px';
        }
        const list = pAch.querySelector('[data-n="ListView_award"]');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'row';
            list.style.flexWrap = 'nowrap';
            list.style.overflowX = 'auto';
            list.style.overflowY = 'hidden';
            list.style.alignItems = 'center';
            list.style.gap = '12px';
            list.style.padding = '8px 14px';

            const msList = h.missions || [];
            if (!msList.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu hvu-text';
                empty.style.cssText = 'position:relative;width:100%;height:180px;justify-content:center;align-items:center;font-size:19px;color:#ead7b7';
                empty.textContent = 'Thánh Văn Hỗn Loạn không có mốc nhiệm vụ riêng.';
                list.appendChild(empty);
            } else {
                for (const m of msList) {
                    const card = document.createElement('div');
                    card.className = `hvu ${m.claimable ? 'hvu-clickable' : ''}`;
                    card.style.cssText = `position:relative;width:132px;height:194px;flex:0 0 132px;border-radius:14px;`
                        + `background:rgba(28,18,42,.88);border:2px solid ${m.claimable ? '#ffd36b' : (m.claimed ? '#4a5568' : '#7b5b3a')};`
                        + `display:flex;flex-direction:column;align-items:center;justify-content:space-between;padding:10px 6px;`
                        + `${m.claimable ? 'box-shadow:0 0 12px rgba(255,211,107,.75)' : ''}`;

                    const lvLbl = document.createElement('div');
                    lvLbl.style.cssText = 'font-size:16px;font-weight:800;color:#ffe694';
                    lvLbl.textContent = `Lv.${m.needLv}`;

                    const holder = document.createElement('div');
                    holder.style.cssText = 'position:relative;width:92px;height:92px';
                    mountItem(holder, itemCell({
                        icon: `${ICON_ITEM}${m.rewardIcon || m.rewardItemId}.png`,
                        quality: Math.max(2, Math.min(6, m.rewardQuality || 4)),
                        count: m.rewardCount,
                        size: 92,
                    }));

                    const statusBtn = document.createElement('div');
                    statusBtn.style.cssText = `width:112px;height:30px;border-radius:8px;display:grid;place-items:center;font-size:15px;font-weight:800;`
                        + (m.claimed
                            ? 'background:#3b3f4a;color:#a0aec0'
                            : m.claimable
                                ? 'background:linear-gradient(180deg,#ffd84d,#e08b00);color:#3a1700'
                                : 'background:#2b2338;color:#c9b89c');
                    statusBtn.textContent = m.claimed ? 'Đã nhận' : (m.claimable ? 'Nhận thưởng' : `Còn ${Math.max(0, m.needLv - h.lv)} Lv`);

                    card.appendChild(lvLbl);
                    card.appendChild(holder);
                    card.appendChild(statusBtn);
                    card.title = `Mốc Lv.${m.needLv}: ${m.rewardName} ×${fmt(m.rewardCount)}`;

                    if (m.claimable) {
                        card.onclick = (ev) => {
                            ev.stopPropagation();
                            withActionLock(async () => {
                                try {
                                    const res = await GameApi.claimOriginalHallowMission(m.id);
                                    hallowsData = res.overview;
                                    await refreshState();
                                    renderHallowsPanel(bagUi);
                                    showToast(res.message || 'Đã nhận thưởng mốc Thánh Văn!');
                                    if (Array.isArray(res.rewards) && res.rewards.length > 0) {
                                        await openRewardModal({
                                            title: 'THƯỞNG MỐC THÁNH VĂN',
                                            subtitle: `${h.name} · Mốc Lv.${m.needLv}`,
                                            items: res.rewards.map((it) => ({
                                                itemId: it.itemId,
                                                name: it.name,
                                                icon: it.icon,
                                                quality: it.quality,
                                                count: it.count,
                                            })),
                                        });
                                    }
                                } catch (e) {
                                    showToast(e.message || 'Không thể nhận thưởng mốc.', true);
                                }
                            });
                        };
                    }
                    list.appendChild(card);
                }
            }
        }
    }
}

function wireOnce(bagUi) {
    if (wiredBagUi === bagUi) return;
    wiredBagUi = bagUi;
    const panel = bagUi.el('Panel_sacristy');
    if (!panel) return;
    const q = (n) => panel.querySelector(`[data-n="${n}"]`);

    const onClick = (el, fn) => {
        if (!el) return;
        el.classList.add('hvu-btn', 'hvu-clickable');
        el.onclick = (ev) => { ev.stopPropagation(); fn(); };
    };

    onClick(q('Button_left'), () => { cycleRace(-1); renderHallowsPanel(bagUi); });
    onClick(q('Button_right'), () => { cycleRace(1); renderHallowsPanel(bagUi); });
    onClick(q('Button_up'), () => { subTab = 'up'; renderHallowsPanel(bagUi); });
    onClick(q('Button_advance ') || q('Button_advance'), () => { subTab = 'advance'; renderHallowsPanel(bagUi); });
    onClick(q('Button_achieve'), () => { subTab = 'achieve'; renderHallowsPanel(bagUi); });
    onClick(q('Button_strong'), () => openStrengthenModal(bagUi));

    const openSummary = () => {
        const list = hallowsData?.hallows || [];
        openRuleModal({
            title: 'Tổng Quan Thánh Đường (6 Hệ)',
            sections: [
                {
                    heading: `Tổng Lực Chiến Thánh Đường: +${fmt(hallowsData?.totalBonusPower || 0)}`,
                    lines: list.map(h => {
                        const statsTxt = (h.totalAttrs || []).map(a => `${a.label} ${fmtAttrVal(a)}`).join(', ') || 'Chưa nâng';
                        return `• ${h.name} (Lv.${h.lv} • Bậc ${h.advStage} • +${h.strongLv}): ${statsTxt}`;
                    }),
                },
            ],
        });
    };
    onClick(q('Button_look'), openSummary);
    onClick(q('Button_details'), openSummary);

    // Nút Tăng cấp trong Panel_lvup
    const lvUpBtn = q('Panel_lvup')?.querySelector('[data-n="Button_up"]');
    onClick(lvUpBtn, () => withActionLock(async () => {
        const h = getCurrentHallow();
        if (!h) return;
        try {
            const res = await GameApi.levelUpOriginalHallow(h.race);
            hallowsData = res.overview;
            await refreshState();
            renderHallowsPanel(bagUi);
            showToast(res.message || 'Nâng cấp Thánh Văn thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể nâng cấp Thánh Văn.', true);
        }
    }));

    // Nút Tiến bậc & Cài lại trong Panel_advance
    const advBtn = q('Panel_advance')?.querySelector('[data-n="Button_upgrade"]');
    onClick(advBtn, () => withActionLock(async () => {
        const h = getCurrentHallow();
        if (!h) return;
        try {
            const res = await GameApi.advanceOriginalHallow(h.race);
            hallowsData = res.overview;
            await refreshState();
            renderHallowsPanel(bagUi);
            showToast(res.message || 'Tiến bậc Thánh Văn thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể Tiến bậc Thánh Văn.', true);
        }
    }));

    const resetBtn = q('Panel_advance')?.querySelector('[data-n="Button_reset"]');
    onClick(resetBtn, () => withActionLock(async () => {
        const h = getCurrentHallow();
        if (!h || h.advIndex <= 0) {
            showToast('Thánh Văn này chưa Tiến bậc để cài lại.', true);
            return;
        }
        const ok = await openComicConfirmModal({
            title: 'Cài Lại Tiến Bậc',
            desc: `Tiêu hao ${h.resetAdvanceGems || 200} Kim Cương để cài lại Tiến Bậc ${h.name} và hoàn trả 100% Đá Tiến Bậc & Linh Hồn Thánh Văn?`,
            confirmLabel: 'Cài lại',
        });
        if (!ok) return;
        try {
            const res = await GameApi.resetAdvanceOriginalHallow(h.race);
            hallowsData = res.overview;
            await refreshState();
            renderHallowsPanel(bagUi);
            showToast(res.message || 'Đã cài lại Tiến bậc!');
            if (Array.isArray(res.rewards) && res.rewards.length > 0) {
                await openRewardModal({
                    title: 'HOÀN TRẢ TIẾN BẬC 100%',
                    subtitle: h.name,
                    items: res.rewards.map((it) => ({
                        itemId: it.itemId,
                        name: it.name,
                        icon: `/classic-game/res/icon/Item/item_${it.icon || it.itemId}.png`,
                        quality: it.quality,
                        count: it.count,
                    })),
                });
            }
        } catch (e) {
            showToast(e.message || 'Không thể cài lại Tiến bậc.', true);
        }
    }));
}

export async function mountHallowsInHeroBag(bagUi) {
    if (!bagUi) return;
    const panel = bagUi.el('Panel_sacristy');
    if (panel) panel.classList.remove('hvu-hide');
    wireOnce(bagUi);
    try {
        hallowsData = await GameApi.getOriginalHallows();
        renderHallowsPanel(bagUi);
    } catch (e) {
        showToast('Không tải được Thánh Đường: ' + e.message, true);
    }
}

export function hideHallowsInHeroBag(bagUi) {
    const panel = bagUi?.el('Panel_sacristy');
    if (panel) panel.classList.add('hvu-hide');
}
