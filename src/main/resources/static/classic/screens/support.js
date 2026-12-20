// Classic — Hệ thống Tiếp Ứng gốc (G5: hearten_pb + 12 bố cục CSB gốc APK)
// Bao gồm:
//  1. UISupport          — Màn chính 4 tab (Kết duyên / Sổ Tay / Linh Thú / Xem) + UIRule[34]
//  2. UISupportMain      — Màn tương tác Tiếp Ứng (Spine uieffect sống động + thoại + 5 nút bồi dưỡng)
//  3. UISupportDate      — Hẹn hò (tăng cấp hẹn, Hẹn / Hẹn nhanh)
//  4. UISupportGift      — Tặng quà (Dây Chuyền Vỏ Sò 1037 + thanh chọn số lượng)
//  5. UISupportSkill     — Kỹ năng Tiếp Ứng (tăng cấp + Cài lại 300 KC)
//  6. UISupportGood      — Du lịch (tăng cấp du lịch + thuộc tính hiện tại/kế tiếp)
//  7. UISupportElf       — Linh Sủng (kỹ năng theo mốc sao Duyên phận Tứ Đại Linh Thú)
//  8. UITipsSupportEquip — Chi tiết, kích hoạt & tăng bậc từng Linh Thú + 9 mốc Duyên phận
//  9. UISupportEquipList — Sổ Tay Tứ Đại Linh Thú
// 10. UISupportOneKey    — Kết quả Hẹn ngẫu nhiên / Hẹn nhanh
// 11. UISupportLvUp      — Thông báo tăng cấp Hẹn hò
// 12. UISupportLine      — Chọn Tiếp Ứng xuất chiến trong màn Bày Trận (UILine)
/* global spine */

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { SpineStage } from '../engine/spine-stage.js';
import { playLevelUpSfx, playSupportVoice, stopVoice } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshHeader, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { openNativeSkillTips } from './original-hero-popups.js';

const ICON_SUP = '/classic-game/res/icon/Support/';
const ICON_ITEM = '/classic-game/res/icon/Item/';
const ICON_SKILL = '/classic-game/res/icon/Skill/';
const IMG_DIR = '/classic-game/res/images/';
const UI_EFFECT_DIR = '/classic-game/res/uieffect/';

// Mapping EffcetId gốc trong TAB_Hearten (101..110 → uieffect_*.json/.atlas/.png)
const HEARTEN_EFFECT_ID = {
    101: 91,
    102: 130,
    103: 182,
    104: 205,
    105: 217,
    106: 233,
    107: 249,
    108: 262,
    109: 270,
    110: 272,
};

// Quy tắc gốc TAB_Rule[34] (TAB_Describe[1252] + TAB_Describe[1547])
const SUPPORT_RULE_34 = [
    {
        heading: 'Quy tắc',
        lines: [
            '1. Sau khi mở khóa tiếp ứng, có thể hẹn, tặng quà, tăng cấp kỹ năng, du lịch, có thể thêm thuộc tính cho toàn anh hùng.',
            '2. Thuộc tính thêm cho toàn anh hùng tiếp ứng đều cộng dồn.',
            '3. Có thể hẹn ngẫu nhiên, mỗi lần tốn 1 điểm tâm trạng, giới hạn tâm trạng liên quan với cấp VIP, cấp càng cao, giới hạn càng cao.',
            '4. Tâm trạng có thể tự động phục hồi qua thời gian, cứ 3 tiếng tự động phục hồi 1 điểm tâm trạng, khi tâm trạng đạt giới hạn, không tự phục hồi nữa.',
            '5. Tiếp ứng có thể xuất chiến, trong chiến đấu được thi triển kỹ năng tiếp ứng, sau 1 lượt kỹ năng tiếp ứng trong chiến đấu, thi triển bằng tay, cứ 4 lượt thi triển 1 lần.',
            '6. Linh thú có thể tăng buff thuộc tính tiếp ứng và kích hoạt linh sủng tiếp ứng, sau khi linh thú kích hoạt hoặc tăng bậc có thể sinh hiệu lực.',
            '7. Linh thú ra trận theo tiếp ứng, tăng cấp linh thú kích hoạt Duyên phận có thể tăng cấp kỹ năng linh sủng.',
        ],
    },
];

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const supIcon = (name) => `${ICON_SUP}${name}`;
const itemIcon = (icon) => `${ICON_ITEM}item_${icon}.png`;
const skillIcon = (icon) => `${ICON_SKILL}skill_${icon}.png`;
const attrTex = (icon) => uiTex(`icon_uiattribute_attribute_${icon || 2}.png`);

/** Làm sạch dấu ngoặc thô `{Miglud}` & dấu câu lỗi `-………` từ bảng chữ APK gốc. */
function sanitizeSupportText(raw) {
    return String(raw ?? '')
        .replace(/\{([^{}]+)\}/g, '$1')
        .replace(/-+[…\.]+-*/g, '...')
        .replace(/[…\.]+-+[…\.]*/g, '...')
        .replace(/…,/g, '...,')
        .replace(/…+/g, '...')
        .replace(/\s{2,}/g, ' ')
        .trim();
}

/** Khử đường kẻ 1px do CSS border-image 9-slice trên các bảng/khung phẳng giãn lớn. */
function stripS9Seam(el, bgUrl) {
    if (!el) return;
    el.querySelectorAll(':scope > .hvu-s9').forEach(x => x.remove());
    if (bgUrl) {
        el.style.backgroundImage = `url('${bgUrl}')`;
        el.style.backgroundSize = '100% 100%';
        el.style.backgroundRepeat = 'no-repeat';
        el.style.backgroundPosition = 'center';
    }
}

function fmtAttrValue(attr) {
    const val = Number(attr?.value || 0);
    if (Number(attr?.percent || 0) > 0) {
        const pct = (val / 100);
        return `+${Number.isInteger(pct) ? pct : pct.toFixed(1)}%`;
    }
    return `+${fmt(val)}`;
}

function fmtAttrPlain(attr) {
    const val = Number(attr?.value || 0);
    if (Number(attr?.percent || 0) > 0) {
        const pct = (val / 100);
        return `${Number.isInteger(pct) ? pct : pct.toFixed(1)}%`;
    }
    return fmt(val);
}

function fmtHms(totalSec) {
    const s = Math.max(0, Math.floor(Number(totalSec || 0)));
    const hh = String(Math.floor(s / 3600)).padStart(2, '0');
    const mm = String(Math.floor((s % 3600) / 60)).padStart(2, '0');
    const ss = String(s % 60).padStart(2, '0');
    return `${hh}:${mm}:${ss}`;
}

function formatCostRatio(owned, required) {
    return `${fmtCompact(owned)}/${fmtCompact(required)}`;
}

function renderCostPair(ui, costs) {
    const list = Array.isArray(costs) ? costs : [];
    const c0 = list[0] || null;
    const c1 = list[1] || null;
    const flowerBg = ui.el('Image_flower_bg');
    const coinBg = ui.el('Image_coin_bg');
    const styleNum = (numEl, c) => {
        if (!numEl) return;
        numEl.textContent = formatCostRatio(c.owned, c.required);
        const ok = Number(c.owned) >= Number(c.required);
        numEl.style.color = ok ? '#5dff65' : '#ff5a5a';
        numEl.style.fontWeight = '800';
        numEl.style.textShadow = '0 1px 2px rgba(0,0,0,.95), 0 0 2px rgba(0,0,0,.9)';
    };
    if (flowerBg) {
        ui.show(flowerBg, !!c0);
        if (c0) {
            setBg(flowerBg.querySelector('[data-n="Image_flower"]'), itemIcon(c0.icon || c0.itemId));
            styleNum(flowerBg.querySelector('[data-n="Text_num"]'), c0);
        }
    }
    if (coinBg) {
        ui.show(coinBg, !!c1);
        if (c1) {
            setBg(coinBg.querySelector('[data-n="Image_coin"]'), itemIcon(c1.icon || c1.itemId));
            styleNum(coinBg.querySelector('[data-n="Text_num"]'), c1);
        }
    }
}

function renderAttrGrid(ui, listEl, templateName, attrs, cols = 2, itemW = 266, itemH = 46) {
    if (!listEl) return;
    listEl.innerHTML = '';
    listEl.style.display = 'grid';
    listEl.style.gridTemplateColumns = `repeat(${cols}, 1fr)`;
    listEl.style.alignContent = 'start';
    listEl.style.gap = '2px 4px';
    listEl.style.overflowY = 'auto';
    listEl.style.overflowX = 'hidden';

    const list = Array.isArray(attrs) ? attrs : [];
    if (!list.length) {
        const empty = document.createElement('div');
        empty.style.cssText = 'grid-column:1/-1;text-align:center;color:#7a5e44;font:600 20px system-ui;padding:8px 0';
        empty.textContent = 'Chưa có thuộc tính';
        listEl.appendChild(empty);
        return;
    }
    for (const a of list) {
        const row = ui.clone(templateName);
        if (!row) continue;
        row.root.classList.remove('hvu-hide');
        row.root.style.cssText = `position:relative;left:auto;top:auto;bottom:auto;right:auto;width:${itemW}px;height:${itemH}px;overflow:visible`;
        setBg(row.el('Image_attribute'), attrTex(a.icon));
        const nameEl = row.el('Text_attribute');
        if (nameEl) {
            nameEl.textContent = `${a.name}:`;
            nameEl.style.width = 'auto';
            nameEl.style.whiteSpace = 'nowrap';
        }
        const numEl = row.el('Text_attribute_num');
        if (numEl) {
            numEl.textContent = fmtAttrValue(a);
            numEl.style.width = 'auto';
            numEl.style.whiteSpace = 'nowrap';
            numEl.style.color = '#1e7e34';
        }
        listEl.appendChild(row.root);
    }
}

function ensureSupportCss() {
    if (document.getElementById('hv-support-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-support-css';
    st.textContent = `
.hvu-overlay[data-screen="UISupport"] .hvu-list,
.hvu-overlay[data-screen="UISupportMain"] .hvu-list,
.hvu-overlay[data-screen="UISupportDate"] .hvu-list,
.hvu-overlay[data-screen="UISupportGift"] .hvu-list,
.hvu-overlay[data-screen="UISupportSkill"] .hvu-list,
.hvu-overlay[data-screen="UISupportGood"] .hvu-list,
.hvu-overlay[data-screen="UISupportElf"] .hvu-list,
.hvu-overlay[data-screen="UITipsSupportEquip"] .hvu-list,
.hvu-overlay[data-screen="UISupportEquipList"] .hvu-list,
.hvu-overlay[data-screen="UISupportOneKey"] .hvu-list,
.hvu-overlay[data-screen="UISupportLine"] .hvu-list { pointer-events: auto !important; }
.hv-sup-badge {
    position: absolute;
    padding: 3px 10px;
    border-radius: 10px;
    font: 700 16px/1.2 system-ui;
    color: #fff;
    background: linear-gradient(180deg, #ff9d2e, #d95b00);
    border: 1.5px solid #fff0b8;
    box-shadow: 0 2px 6px rgba(0,0,0,.45);
    pointer-events: none;
    z-index: 12;
}
.hv-sup-unlock-btn {
    position: absolute;
    padding: 6px 14px;
    border-radius: 12px;
    font: 700 17px/1.15 system-ui;
    color: #fff9df;
    background: linear-gradient(180deg, #ffb838, #d96b08);
    border: 2px solid #fff2b2;
    box-shadow: 0 3px 8px rgba(0,0,0,.45);
    cursor: pointer;
    pointer-events: auto !important;
    z-index: 15;
    text-shadow: 0 1px 2px #522000;
}
.hv-sup-reddot {
    position: absolute;
    width: 18px;
    height: 18px;
    border-radius: 50%;
    background: #ff2b2b;
    border: 2px solid #fff;
    box-shadow: 0 0 6px rgba(255,43,43,.8);
    pointer-events: none;
    z-index: 20;
}
`;
    document.head.appendChild(st);
}

// ------------------------------------------------------------------ trạng thái module
let mainSupportUi = null;
let currentOverview = null;
let currentTab = 'made'; // 'made' | 'group' | 'equip' | 'overview'
let oneKeyChecked = false;
let regenTimer = null;
let regenRemaining = 0;
let equipPanSpine = null;
let dishAnimRaf = null;
let dishAngle = 0;
let dishPaused = false;
let dishLastTs = 0;

function stopEquipEffects() {
    if (dishAnimRaf) {
        cancelAnimationFrame(dishAnimRaf);
        dishAnimRaf = null;
    }
    dishLastTs = 0;
    if (equipPanSpine) {
        try { equipPanSpine.dispose(); } catch { /* noop */ }
        equipPanSpine = null;
    }
    const panHost = mainSupportUi?.el('Panel_pan_effect');
    if (panHost) panHost.innerHTML = '';
}

function pauseDishRotation() {
    dishPaused = true;
}

function resumeDishRotation() {
    dishPaused = false;
    dishLastTs = 0;
}

async function ensureEquipEffects(ui) {
    if (!ui || currentTab !== 'equip') return;

    // 1. Hiệu ứng vòng sáng Spine gốc uieffect_229 trong Panel_pan_effect (UISupport.lua:138-142)
    const panHost = ui.el('Panel_pan_effect');
    if (panHost && !equipPanSpine && typeof spine !== 'undefined') {
        panHost.innerHTML = '';
        panHost.style.pointerEvents = 'none';
        const canvas = document.createElement('canvas');
        const dpr = Math.min(2, window.devicePixelRatio || 1);
        canvas.width = Math.round(720 * dpr * 0.75);
        canvas.height = Math.round(720 * dpr * 0.75);
        // uieffect_229 là bệ sáng đặt dưới nút Sổ Tay Linh Thú (Panel_pan_effect ở y=225), không che Chu Tước
        canvas.style.cssText = 'position:absolute;left:-335px;bottom:-355px;width:720px;height:720px;pointer-events:none;z-index:0';
        panHost.appendChild(canvas);
        try {
            const stage = new SpineStage(canvas);
            const data = await stage.loadData('uieffect_229', UI_EFFECT_DIR);
            if (!mainSupportUi || currentTab !== 'equip') {
                stage.dispose();
                return;
            }
            const animName = data.findAnimation('animation') ? 'animation' : data.animations[0]?.name;
            if (animName) {
                stage.addEffect(data, animName, 360, 360, { scale: 0.85, loop: true });
                equipPanSpine = stage;
            } else {
                stage.dispose();
            }
        } catch {
            panHost.innerHTML = '';
        }
    }

    // 2. Xoay mâm Image_dish (+5°/s) & xoay ngược 4 nút Linh Thú (-5°/s) (UISupport.lua:149-174)
    if (!dishAnimRaf) {
        const dishEl = ui.el('Image_dish');
        const equipBtns = [1, 2, 3, 4].map(i => ui.el(`Button_equip_${i}`)).filter(Boolean);
        dishLastTs = 0;
        const step = (ts) => {
            if (!mainSupportUi || currentTab !== 'equip') {
                dishAnimRaf = null;
                return;
            }
            if (!dishPaused && dishEl) {
                if (dishLastTs > 0) {
                    const dt = Math.min(0.1, (ts - dishLastTs) / 1000);
                    dishAngle = (dishAngle + dt * 5) % 360;
                }
                dishLastTs = ts;
                dishEl.style.transform = `scale(1.0) rotate(${dishAngle.toFixed(2)}deg)`;
                dishEl.style.transformOrigin = '50% 50%';
                for (const b of equipBtns) {
                    b.style.transform = `rotate(${(-dishAngle).toFixed(2)}deg)`;
                    b.style.transformOrigin = '50% 50%';
                }
            }
            dishAnimRaf = requestAnimationFrame(step);
        };
        dishAnimRaf = requestAnimationFrame(step);
    }
}

function getHearten(id) {
    return (currentOverview?.heartens || []).find(h => Number(h.id) === Number(id)) || null;
}

function getEquip(pos) {
    return (currentOverview?.equips || []).find(e => Number(e.pos) === Number(pos)) || null;
}

function applyOverview(ov) {
    if (!ov) return;
    currentOverview = ov;
    regenRemaining = Number(ov.nextFreeRegenSeconds || 0);
    renderMainSupport();
}

async function reloadOverview() {
    const ov = await GameApi.getOriginalSupport();
    applyOverview(ov);
    return ov;
}

function stopRegenTimer() {
    if (regenTimer) {
        clearInterval(regenTimer);
        regenTimer = null;
    }
}

function startRegenTimer() {
    stopRegenTimer();
    regenTimer = setInterval(() => {
        if (!mainSupportUi || !currentOverview) return;
        if (currentOverview.freeCount < currentOverview.freeCap) {
            if (regenRemaining > 0) regenRemaining -= 1;
            mainSupportUi.text('Text_countdown', `Hồi tâm tình sau: ${fmtHms(regenRemaining)}`);
            if (regenRemaining === 0) {
                reloadOverview().catch(() => {});
            }
        } else {
            mainSupportUi.text('Text_countdown', 'Tâm tình đã đầy');
        }
    }, 1000);
}

// =====================================================================
// 1. UISupport — Màn chính 4 tab
// =====================================================================
export async function openSupport() {
    ensureSupportCss();
    closeSupport();
    const ui = await openHvbvScreen('UISupport', { touchClose: false });
    mainSupportUi = ui;
    currentTab = 'made';

    // Ẩn mẫu clone & nút/panel Đội (UISupport.lua:22-28 ẩn Button_team và dịch 4 tab khít nhau)
    ['Panel_beauty', 'Panel_attribute', 'Panel_stay', 'Panel_team', 'Button_team',
        'Panel_star_effect', 'Image_tai'].forEach(n => ui.hide(n));
    for (let i = 1; i <= 5; i++) {
        ui.all(`Image_star_${i}`).forEach(el => ui.hide(el));
    }

    // Dịch 4 nút tab theo đúng UISupport.lua:24-28 (width = Button_team.width / 2 = 62px)
    const shiftX = (name, dx) => {
        const el = ui.el(name);
        if (!el) return;
        const cur = parseFloat(el.style.left || '0');
        el.style.left = `${cur + dx}px`;
    };
    shiftX('Button_made_friends', 62);
    shiftX('Button_group', 62);
    shiftX('Button_equip', -62);
    shiftX('Button_overview', -62);

    ui.text('Text_made_friends', 'Kết duyên');
    ui.text('Text_group', 'Sổ Tay');
    ui.text('Text_equip', 'Linh Thú');
    ui.text('Text_overview', 'Xem');
    ui.text('Text_free', 'Hẹn');
    ui.text('Text_date', 'Hẹn nhanh');
    ui.text('Text_handbook', 'Sổ Tay Linh Thú');
    ui.text('Text_box', 'Rương ngày');

    // Chỉnh bố cục chống đè khung giữa các tab & nút quay lại
    const backBtn = ui.el('Button_back');
    if (backBtn) {
        backBtn.style.left = '24px';
        backBtn.style.bottom = '76px';
        backBtn.style.zIndex = '25';
    }
    // Nhóm Checkbox "Hẹn nhanh" sát nhãn Text_date (không hở ngang xa)
    const cbEl = ui.el('CheckBox_choice');
    if (cbEl) {
        cbEl.style.left = '510px';
        cbEl.style.bottom = '158px';
        cbEl.style.width = '42px';
        cbEl.style.height = '42px';
    }
    const tdEl = ui.el('Text_date');
    if (tdEl) {
        tdEl.style.left = '558px';
        tdEl.style.bottom = '164px';
        tdEl.style.width = '140px';
        tdEl.style.justifyContent = 'flex-start';
        tdEl.style.textAlign = 'left';
        tdEl.style.cursor = 'pointer';
        tdEl.style.pointerEvents = 'auto';
    }
    const cdEl = ui.el('Text_countdown');
    if (cdEl) cdEl.style.bottom = '126px';

    // Tab 3 (Linh Thú): thu gọn nhẹ cụm đĩa & đặt lớp bệ uieffect_229 dưới nút Sổ Tay để không che Chu Tước
    const panEffEl = ui.el('Panel_pan_effect');
    if (panEffEl) {
        panEffEl.style.bottom = '150px';
        panEffEl.style.zIndex = '1';
    }
    const panelDish = ui.el('Panel_dish');
    if (panelDish) {
        panelDish.style.bottom = '368px';
        panelDish.style.transform = 'scale(0.88)';
        panelDish.style.transformOrigin = '50% 50%';
        panelDish.style.zIndex = '5';
    }
    const handbookBtn = ui.el('Button_handbook');
    if (handbookBtn) {
        handbookBtn.style.bottom = '112px';
        handbookBtn.style.zIndex = '12';
    }
    const hbTxt = ui.el('Text_handbook');
    if (hbTxt) {
        hbTxt.style.width = '160px';
        hbTxt.style.left = '-10px';
        hbTxt.style.whiteSpace = 'nowrap';
        hbTxt.style.fontSize = '19px';
    }
    const boxTxt = ui.el('Text_box');
    if (boxTxt) {
        boxTxt.style.width = '130px';
        boxTxt.style.left = '-4px';
        boxTxt.style.whiteSpace = 'nowrap';
    }
    // Giữ 4 nút tab nằm trên lớp ảnh nhân vật Tab 4 (Xem) & làm sạch dấu câu thoại
    ['Button_made_friends', 'Button_group', 'Button_equip', 'Button_overview'].forEach(n => {
        const b = ui.el(n);
        if (b) b.style.zIndex = '20';
    });
    const ovTip = ui.el('Text_tip');
    if (ovTip) {
        ovTip.textContent = 'Hi, baby, hẹn hò với chúng ta sẽ được tặng quà..., có thể tăng thuộc tính cho tất cả thành viên, trong chiến đấu cũng có thể chọn viện trợ!';
        ovTip.style.fontSize = '18.5px';
        ovTip.style.lineHeight = '1.26';
    }

    const selectTab = (tab) => {
        if (currentTab === tab) return;
        currentTab = tab;
        renderMainSupport();
    };
    ui.click('Button_made_friends', () => selectTab('made'));
    ui.click('Button_group', () => selectTab('group'));
    ui.click('Button_equip', () => selectTab('equip'));
    ui.click('Button_overview', () => selectTab('overview'));

    ui.click('Button_details', () => {
        openRuleModal({ title: 'Quy tắc Tiếp Ứng', sections: SUPPORT_RULE_34 });
    });

    ui.click('Button_back', () => {
        closeSupport();
        document.dispatchEvent(new Event('classic:city-visible'));
    });

    // Checkbox Hẹn nhanh (hiển thị dấu tick bên trong khung hộp thay vì thay nền hộp)
    const syncCheckBox = () => {
        const cb = ui.el('CheckBox_choice');
        if (!cb) return;
        setBg(cb, uiTex('common_43.png'));
        const cross = cb.querySelector('.hvu-cross');
        if (cross) cross.style.display = oneKeyChecked ? 'block' : 'none';
        ui.text('Text_free', oneKeyChecked ? 'Hẹn nhanh' : 'Hẹn');
    };
    syncCheckBox();
    ui.click('CheckBox_choice', () => {
        oneKeyChecked = !oneKeyChecked;
        syncCheckBox();
    });
    ui.click('Text_date', () => {
        oneKeyChecked = !oneKeyChecked;
        syncCheckBox();
    });

    // Nút Hẹn (ngẫu nhiên / hẹn nhanh)
    ui.click('Button_date', () => withActionLock(async () => {
        try {
            const res = await GameApi.freeDateOriginalSupport(oneKeyChecked);
            applyOverview(res.overview);
            await refreshHeader();
            if (Array.isArray(res.freeResults) && res.freeResults.length > 0) {
                await openSupportOneKey(res.freeResults);
            } else {
                showToast(res.message || 'Hẹn ngẫu nhiên hoàn tất!');
            }
        } catch (e) {
            showToast(e.message || 'Không thể hẹn ngẫu nhiên.', true);
        }
    }));

    // Tab 3: Linh Thú — 4 nút thú + Sổ Tay Linh Thú + Rương ngày
    for (let pos = 1; pos <= 4; pos++) {
        ui.click(`Button_equip_${pos}`, () => openSupportEquipTips(pos));
    }
    ui.click('Button_handbook', () => openSupportEquipList());
    ui.click('Button_box', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimOriginalSupportDailyBox();
            applyOverview(res.overview);
            await refreshHeader();
            if (Array.isArray(res.rewards) && res.rewards.length > 0) {
                openRewardModal({
                    title: 'Rương Linh Thú Hàng Ngày',
                    items: res.rewards.map(r => ({
                        ...r,
                        icon: itemIcon(r.icon || r.itemId),
                    })),
                });
            } else {
                showToast(res.message || 'Đã nhận Rương Linh Thú!');
            }
        } catch (e) {
            showToast(e.message || 'Không thể nhận Rương Linh Thú.', true);
        }
    }));

    try {
        await reloadOverview();
        startRegenTimer();
    } catch (e) {
        showToast('Không tải được hệ thống Tiếp Ứng: ' + e.message, true);
    }
    return ui;
}

export function closeSupport() {
    stopRegenTimer();
    stopEquipEffects();
    if (mainSupportUi) {
        mainSupportUi.close();
        mainSupportUi = null;
    }
}

function buildBeautyCard(ui, hearten, { isHandbook = false } = {}) {
    const card = ui.clone('Panel_beauty');
    if (!card) return null;
    card.root.classList.remove('hvu-hide');
    card.root.classList.add('hvu-clickable');
    card.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:720px;height:230px;flex:0 0 230px;cursor:pointer;pointer-events:auto';

    // Ảnh gốc APK cho trạng thái đã kết duyên / chưa kết duyên (UISupport.lua:444-452)
    const lockedArt = isHandbook && !hearten.unlocked;
    setBg(card.el('Image_bg'), supIcon(lockedArt ? 'support_show_mask.png' : 'support_show_bg.png'));
    setBg(card.el('Image_stay'), supIcon(lockedArt
        ? `support_residual_mask_${hearten.icon}.png`
        : `support_residual_${hearten.icon}.png`));
    setBg(card.el('Image_character'), supIcon(lockedArt
        ? `support_${hearten.icon}.png`
        : `support_light_${hearten.icon}.png`));
    setBg(card.el('Image_beauty_name'), supIcon(`support_nameshow_${hearten.icon}.png`));
    setBg(card.el('Image_nature'), supIcon(`support_type_${hearten.icon}.png`));

    // Ẩn nhãn tiếng Trung đè lên ảnh nameplate & icon hệ gốc
    card.hide('Text_name');
    card.hide('Text_nature');

    // Chạm icon kỹ năng trên thẻ → mở UITipsSkill gốc
    const natureEl = card.el('Image_nature');
    if (natureEl) {
        natureEl.style.pointerEvents = 'auto';
        natureEl.style.cursor = 'pointer';
        natureEl.onclick = (ev) => {
            ev.stopPropagation();
            openNativeSkillTips(
                { name: hearten.skillName, description: hearten.skillDesc, icon: hearten.skillIcon },
                hearten.skillLv || 1,
                null
            );
        };
    }

    if (isHandbook) {
        card.hide('Panel_att');
        card.show('Panel_lock');
        const accessEl = card.el('Text_access');
        if (accessEl) {
            accessEl.textContent = hearten.unlocked
                ? 'Đã kết duyên'
                : `Cách mở khóa: ${hearten.openDesc || 'Chiêu mộ đặc biệt'}`;
            accessEl.style.color = hearten.unlocked ? '#167a29' : '#a81408';
            accessEl.style.fontSize = '15.5px';
            accessEl.style.fontWeight = '700';
            accessEl.style.lineHeight = '1.15';
            accessEl.style.bottom = '112px';
            accessEl.style.height = '38px';
            accessEl.style.textShadow = 'none';
        }
        const introEl = card.el('Text_introduce');
        if (introEl) {
            introEl.textContent = sanitizeSupportText(hearten.description || '');
            introEl.style.fontSize = '13.4px';
            introEl.style.lineHeight = '1.18';
            introEl.style.height = 'auto';
            introEl.style.position = 'relative';
            introEl.style.top = '0';
            introEl.style.bottom = 'auto';
            introEl.style.padding = '1px 2px 6px 0';
            introEl.style.color = '#5c2f2b';
        }
        const slideList = card.el('ListView_slide');
        if (slideList) {
            slideList.style.overflowY = 'auto';
            slideList.style.overflowX = 'hidden';
            slideList.style.bottom = '2px';
            slideList.style.height = '112px';
        }
        if (!hearten.unlocked) {
            const unlockBtn = document.createElement('button');
            unlockBtn.type = 'button';
            unlockBtn.className = 'hv-sup-unlock-btn';
            unlockBtn.style.cssText = 'left:48px;bottom:14px;';
            unlockBtn.textContent = `Mở khóa (${fmt(hearten.unlockGemCost)} KC)`;
            unlockBtn.onclick = async (ev) => {
                ev.stopPropagation();
                const ok = await openComicConfirmModal({
                    title: 'Mở khóa Tiếp Ứng',
                    desc: `Dùng ${fmt(hearten.unlockGemCost)} Kim Cương để kết duyên với ${hearten.name}?`,
                    confirmLabel: 'Mở khóa',
                });
                if (!ok) return;
                await withActionLock(async () => {
                    try {
                        const res = await GameApi.unlockOriginalSupport(hearten.id);
                        applyOverview(res.overview);
                        await refreshHeader();
                        showToast(res.message || `Đã mở khóa ${hearten.name}!`);
                    } catch (e) {
                        showToast(e.message || 'Không thể mở khóa Tiếp Ứng.', true);
                    }
                });
            };
            card.root.appendChild(unlockBtn);
        }
    } else {
        card.show('Panel_att');
        card.hide('Panel_lock');
        card.text('Text_date_lv', `Lv.${hearten.lv}`);
        card.text('Text_gift_lv', `${hearten.sealCount}`);
        card.text('Text_skill_lv', `Lv.${hearten.skillLv}`);
        card.text('Text_favour_lv', `Lv.${hearten.refineLv}`);
        if (hearten.deployed) {
            const badge = document.createElement('div');
            badge.className = 'hv-sup-badge';
            badge.style.cssText = 'left:38px;top:16px;';
            badge.textContent = '★ Đang ra trận';
            card.root.appendChild(badge);
        }
    }

    card.root.onclick = () => openSupportMain(hearten.id, isHandbook && !hearten.unlocked);
    return card.root;
}

function renderMainSupport() {
    if (!mainSupportUi || !currentOverview) return;
    const ui = mainSupportUi;
    const ov = currentOverview;

    // Trạng thái 4 tab đúng chuẩn APK gốc (UISupport.lua:105-113: đổi ảnh tab sáng vàng + màu chữ #71310b / #f2e2b0)
    const tabs = [
        { key: 'made', btn: 'Button_made_friends', txt: 'Text_made_friends', panel: 'Panel_made', on: 'common_334.png', off: 'common_333.png' },
        { key: 'group', btn: 'Button_group', txt: 'Text_group', panel: 'Panel_group', on: 'common_336.png', off: 'common_335.png' },
        { key: 'equip', btn: 'Button_equip', txt: 'Text_equip', panel: 'Panel_equip', on: 'common_336.png', off: 'common_335.png' },
        { key: 'overview', btn: 'Button_overview', txt: 'Text_overview', panel: 'Panel_overview', on: 'common_338.png', off: 'common_337.png' },
    ];
    for (const t of tabs) {
        const active = currentTab === t.key;
        ui.show(t.panel, active);
        const btn = ui.el(t.btn);
        if (btn) {
            setBg(btn, uiTex(active ? t.on : t.off));
            btn.style.filter = '';
        }
        const txt = ui.el(t.txt);
        if (txt) {
            txt.style.color = active ? '#71310b' : '#f2e2b0';
            txt.style.textShadow = active ? '0 1px 0 rgba(255,244,195,.65)' : '0 1px 2px rgba(0,0,0,.75)';
            txt.style.fontWeight = '700';
        }
    }

    if (currentTab !== 'equip') {
        stopEquipEffects();
    }

    // Tab 1: Kết duyên
    if (currentTab === 'made') {
        const list = ui.el('ListView_list_made');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '6px';
            list.style.overflowY = 'auto';
            list.style.overflowX = 'hidden';
            const owned = (ov.heartens || []).filter(h => h.unlocked);
            for (const h of owned) {
                const node = buildBeautyCard(ui, h, { isHandbook: false });
                if (node) list.appendChild(node);
            }
        }
        ui.text('Text_energy', `Tâm tình: ${ov.freeCount}/${ov.freeCap}`);
        ui.text('Text_countdown', ov.freeCount >= ov.freeCap
            ? 'Tâm tình đã đầy'
            : `Hồi tâm tình sau: ${fmtHms(regenRemaining)}`);
    }

    // Tab 2: Sổ Tay (10 Tiếp Ứng + thẻ Panel_stay "Vui lòng chờ" chuẩn UISupport.lua:480-484)
    if (currentTab === 'group') {
        const list = ui.el('ListView_show_made');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '6px';
            list.style.overflowY = 'auto';
            list.style.overflowX = 'hidden';
            for (const h of (ov.heartens || [])) {
                const node = buildBeautyCard(ui, h, { isHandbook: true });
                if (node) list.appendChild(node);
            }
            const stayCard = ui.clone('Panel_stay');
            if (stayCard) {
                stayCard.root.classList.remove('hvu-hide');
                stayCard.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:720px;height:230px;flex:0 0 230px;cursor:pointer;pointer-events:auto';
                stayCard.root.onclick = () => showToast('Tiếp Ứng mới đang được cập nhật, vui lòng chờ!');
                list.appendChild(stayCard.root);
            }
        }
    }

    // Tab 3: Tứ Đại Linh Thú (Spine uieffect_229 + xoay đĩa + ẩn nhãn bậc khi chưa mở chuẩn UISupport.lua:206-241)
    if (currentTab === 'equip') {
        for (const eq of (ov.equips || [])) {
            const btn = ui.el(`Button_equip_${eq.pos}`);
            if (!btn) continue;
            const img = btn.querySelector('[data-n="Image_equip"]');
            setBg(img, supIcon(`support_equip_${eq.pos}.png`));
            if (img) img.style.filter = eq.star > 0 ? '' : 'grayscale(.92) brightness(.68)';

            const nameBg = btn.querySelector('[data-n="Image_name_bg"]');
            if (nameBg) {
                nameBg.style.width = '204px';
                nameBg.style.left = '18px';
                nameBg.style.transform = 'scale(0.95)';
            }
            const nameEl = btn.querySelector('[data-n="Text_name"]');
            if (nameEl) {
                nameEl.textContent = eq.name;
                nameEl.style.width = '194px';
                nameEl.style.left = '23px';
                nameEl.style.fontSize = '17.5px';
                nameEl.style.whiteSpace = 'nowrap';
            }
            // Bản gốc UISupport.lua:206-219: ẩn hoàn toàn Image_star_bg khi star === 0
            const starBg = btn.querySelector('[data-n="Image_star_bg"]');
            const duanEl = btn.querySelector('[data-n="Text_duan"]');
            if (starBg) {
                starBg.classList.toggle('hvu-hide', !(eq.star > 0));
            }
            if (duanEl && eq.star > 0) {
                duanEl.textContent = `Bậc ${eq.star}`;
                duanEl.style.width = '64px';
                duanEl.style.left = '2px';
                duanEl.style.fontSize = '18px';
                duanEl.style.whiteSpace = 'nowrap';
            }
        }
        const boxBtn = ui.el('Button_box');
        if (boxBtn) {
            // UISupport.lua:237-241: ẩn Rương Linh Thú khi đã nhận trong ngày
            ui.show(boxBtn, !!ov.canClaimDailyBox);
            boxBtn.querySelectorAll('.hv-sup-reddot').forEach(d => d.remove());
            if (ov.canClaimDailyBox) {
                const dot = document.createElement('div');
                dot.className = 'hv-sup-reddot';
                dot.style.cssText = 'right:6px;top:6px;';
                boxBtn.appendChild(dot);
            }
            const tBox = boxBtn.querySelector('[data-n="Text_box"]');
            if (tBox) tBox.textContent = 'Rương ngày';
        }
        ensureEquipEffects(ui);
    }

    // Tab 4: Xem (Tổng thuộc tính)
    if (currentTab === 'overview') {
        renderAttrGrid(ui, ui.el('ListView_base'), 'Panel_attribute', ov.totalBaseAttrs, 3, 196, 44);
        renderAttrGrid(ui, ui.el('ListView_likability'), 'Panel_attribute', ov.totalRefineAttrs, 3, 196, 44);
        renderAttrGrid(ui, ui.el('ListView_equip'), 'Panel_attribute', ov.totalEquipAttrs, 3, 196, 44);
    }
}

// =====================================================================
// 2. UISupportMain — Màn chi tiết Tiếp Ứng (Live Spine uieffect)
// =====================================================================
async function openSupportMain(heartenId, lookMode = false) {
    let h = getHearten(heartenId);
    if (!h) return;

    const ui = await openHvbvScreen('UISupportMain', { touchClose: false });
    let spineStage = null;
    let petBtnSpine = null;
    let petBtnSpineId = 0;
    let voiceIdx = 0;

    setBg(ui.el('Image_big_bg'), `${IMG_DIR}support_main_${h.icon}.png`);
    setBg(ui.el('Image_name'), supIcon(`support_name_${h.icon}.png`));
    ui.hide('Text_name'); // đã có ảnh tên tiếng Việt trong support_name_*.png

    // Kéo dải nền tối Image_16 phủ kín tới đáy màn hình (hết dải xám thừa ở đáy)
    const bottomBg = ui.el('Image_16');
    if (bottomBg) {
        bottomBg.style.bottom = '0px';
        bottomBg.style.height = '356px';
    }
    // Nâng nhẹ khung chỉ số 4 ô & đặt nút Quay lại ở góc dưới-trái bên dưới khung (không đè Cấp kỹ năng)
    const statsBg = ui.el('Image_1');
    if (statsBg) statsBg.style.bottom = '112px';
    const statsPanel = ui.el('Panel_att');
    if (statsPanel) statsPanel.style.bottom = '126px';
    const mainBackBtn = ui.el('Button_back');
    if (mainBackBtn) {
        mainBackBtn.style.left = '20px';
        mainBackBtn.style.bottom = '26px';
        mainBackBtn.style.zIndex = '30';
    }

    const mountPetBtnEffect = async (effId) => {
        if (petBtnSpineId === effId && petBtnSpine) return;
        const host = ui.el('Panel_petbtn_effect');
        if (!host || typeof spine === 'undefined') return;
        if (petBtnSpine) {
            try { petBtnSpine.dispose(); } catch { /* noop */ }
            petBtnSpine = null;
        }
        petBtnSpineId = effId;
        host.innerHTML = '';
        host.style.pointerEvents = 'none';
        const canvas = document.createElement('canvas');
        const dpr = Math.min(2, window.devicePixelRatio || 1);
        canvas.width = Math.round(180 * dpr);
        canvas.height = Math.round(180 * dpr);
        canvas.style.cssText = 'position:absolute;left:-40px;bottom:-40px;width:180px;height:180px;pointer-events:none';
        host.appendChild(canvas);
        try {
            const st = new SpineStage(canvas);
            const data = await st.loadData(`uieffect_${effId}`, UI_EFFECT_DIR);
            const animName = data.findAnimation('animation') ? 'animation' : data.animations[0]?.name;
            if (animName) {
                st.addEffect(data, animName, 90, 90, { scale: 0.9, loop: true });
                petBtnSpine = st;
            } else {
                st.dispose();
            }
        } catch {
            host.innerHTML = '';
        }
    };

    // Dựng nhân vật Spine sống động gốc trong Panel_beauty (fallback ảnh tĩnh nếu WebGL lỗi)
    const beautyHost = ui.el('Panel_beauty');
    if (beautyHost) {
        beautyHost.innerHTML = '';
        beautyHost.style.pointerEvents = 'auto';
        beautyHost.style.cursor = 'pointer';
        const effectId = HEARTEN_EFFECT_ID[h.id];
        let mountedSpine = false;
        if (effectId && typeof spine !== 'undefined') {
            const canvas = document.createElement('canvas');
            const dpr = Math.min(2, window.devicePixelRatio || 1);
            canvas.width = Math.round(720 * dpr * 0.75);
            canvas.height = Math.round(1280 * dpr * 0.75);
            canvas.style.cssText = 'position:absolute;left:0;bottom:0;width:720px;height:1280px;pointer-events:none';
            beautyHost.appendChild(canvas);
            try {
                spineStage = new SpineStage(canvas);
                const data = await spineStage.loadData(`uieffect_${effectId}`, UI_EFFECT_DIR);
                const sk = new spine.Skeleton(data);
                const st = new spine.AnimationState(new spine.AnimationStateData(data));
                const animName = data.findAnimation('animation') ? 'animation' : data.animations[0]?.name;
                if (animName) {
                    st.setAnimation(0, animName, true);
                    sk.setToSetupPose();
                    st.apply(sk);
                    sk.updateWorldTransform();
                    const off = new spine.Vector2();
                    const size = new spine.Vector2();
                    sk.getBounds(off, size);
                    const targetH = 820;
                    const scale = size.y > 100 ? Math.min(0.62, Math.max(0.28, targetH / size.y)) : 0.45;
                    const anchorY = Math.max(180, 310 - off.y * scale);
                    spineStage.addEffect(data, animName, 360, anchorY, { scale, loop: true });
                    mountedSpine = true;
                }
            } catch {
                if (spineStage) { spineStage.dispose(); spineStage = null; }
                beautyHost.innerHTML = '';
            }
        }
        if (!mountedSpine) {
            const img = document.createElement('div');
            img.style.cssText = `position:absolute;left:110px;bottom:290px;width:500px;height:700px;`
                + `background:url('${supIcon(`support_show_${h.icon}.png`)}') center/contain no-repeat;`
                + 'filter:drop-shadow(0 8px 20px rgba(0,0,0,.55));pointer-events:none';
            beautyHost.appendChild(img);
        }
    }

    const syncMain = () => {
        h = getHearten(heartenId) || h;
        const voices = Array.isArray(h.voices) && h.voices.length ? h.voices : [h.description || 'Xin chào!'];
        ui.text('Text_chat', sanitizeSupportText(voices[voiceIdx % voices.length]));
        const chatEl = ui.el('Text_chat');
        if (chatEl) {
            chatEl.style.fontSize = '16.5px';
            chatEl.style.lineHeight = '1.26';
            chatEl.style.padding = '4px 6px';
        }

        const introEl = ui.el('Text_introduce');
        if (introEl) {
            introEl.textContent = sanitizeSupportText(h.description || '');
            introEl.style.position = 'relative';
            introEl.style.top = '0';
            introEl.style.bottom = 'auto';
            introEl.style.fontSize = '16.5px';
            introEl.style.lineHeight = '1.26';
            introEl.style.height = 'auto';
            introEl.style.padding = '3px 0 6px';
        }
        const introList = ui.el('ListView_1');
        if (introList) {
            introList.style.bottom = '14px';
            introList.style.height = '76px';
            introList.style.overflowY = 'auto';
            introList.style.overflowX = 'hidden';
        }

        ui.text('Text_date_lv', `Cấp hẹn: Lv.${h.lv}`);
        ui.text('Text_gift_lv', `Số lượng quà: ${h.sealCount}`);
        ui.text('Text_skill_lv', `Cấp kỹ năng: Lv.${h.skillLv}`);
        ui.text('Text_favour_lv', `Cấp du lịch: Lv.${h.refineLv}`);

        // Linh Sủng nút góc phải: theo đúng UISupportMain.lua:44-50, 90-119
        const sprite = h.sprite;
        const activeStar = Number(sprite?.activeStar || 0);
        const petImg = ui.el('Image_pet');
        setBg(petImg, supIcon(`support_pet_${sprite?.icon || h.icon}.png`));
        if (petImg) {
            petImg.style.filter = (activeStar > 0 || lookMode) ? '' : 'grayscale(.92) brightness(.72)';
        }
        const petTxt = ui.el('Text_pet');
        if (petTxt) {
            petTxt.textContent = activeStar > 0
                ? `${sprite?.name || 'Linh Sủng'} Lv.${activeStar}`
                : (lookMode ? `${sprite?.name || 'Linh Sủng'} Lv.${sprite?.maxStar || 3}` : 'Chưa kích hoạt');
            petTxt.style.fontSize = '17.5px';
            petTxt.style.lineHeight = '1.15';
        }
        mountPetBtnEffect((activeStar > 0 || lookMode) ? 226 : 53);

        // Nếu đang xem Tiếp Ứng chưa mở khóa: hiển thị nút Mở khóa ngay trên màn
        ui.root.querySelectorAll('.hv-sup-main-unlock').forEach(el => el.remove());
        if (!h.unlocked) {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'hv-sup-unlock-btn hv-sup-main-unlock';
            btn.style.cssText = 'left:242px;bottom:366px;padding:10px 22px;font-size:21px;';
            btn.textContent = `Mở khóa (${fmt(h.unlockGemCost)} KC)`;
            btn.onclick = async () => {
                const ok = await openComicConfirmModal({
                    title: 'Mở khóa Tiếp Ứng',
                    desc: `Dùng ${fmt(h.unlockGemCost)} Kim Cương để kết duyên với ${h.name}?`,
                    confirmLabel: 'Mở khóa',
                });
                if (!ok) return;
                await withActionLock(async () => {
                    try {
                        const res = await GameApi.unlockOriginalSupport(h.id);
                        applyOverview(res.overview);
                        await refreshHeader();
                        showToast(res.message || `Đã mở khóa ${h.name}!`);
                        lookMode = false;
                        syncMain();
                    } catch (e) {
                        showToast(e.message || 'Không thể mở khóa.', true);
                    }
                });
            };
            ui.root.appendChild(btn);
        }
    };

    const closeMain = () => {
        stopVoice();
        if (spineStage) { spineStage.dispose(); spineStage = null; }
        if (petBtnSpine) { petBtnSpine.dispose(); petBtnSpine = null; }
        ui.close();
    };

    if (beautyHost) {
        beautyHost.onclick = () => {
            voiceIdx += 1;
            syncMain();
            playSupportVoice(heartenId, 1, voiceIdx);
        };
    }

    ['Panel_date', 'Panel_gift', 'Panel_skill', 'Panel_favour'].forEach(n => {
        const el = ui.el(n);
        if (el) { el.style.pointerEvents = 'auto'; el.style.cursor = 'pointer'; }
    });
    ui.click('Panel_date', () => openSupportDate(heartenId, () => syncMain()));
    ui.click('Panel_gift', () => openSupportGift(heartenId, () => syncMain()));
    ui.click('Panel_skill', () => openSupportSkill(heartenId, () => syncMain()));
    ui.click('Panel_favour', () => openSupportGood(heartenId, () => syncMain()));
    ui.click('Button_pet', () => openSupportElf(heartenId, {
        onJumpToEquip: () => {
            closeMain();
            currentTab = 'equip';
            renderMainSupport();
        },
    }));
    ui.click('Button_back', () => closeMain());

    syncMain();
    playSupportVoice(heartenId, 1, 0);
}

// =====================================================================
// 3. UISupportDate — Hẹn hò
// =====================================================================
async function openSupportDate(heartenId, onChanged) {
    const ui = await openHvbvScreen('UISupportDate', { touchClose: true });
    ui.hide('Panel_attribute');

    // Tách nhẹ nhãn Lv. khỏi thanh tiến độ & hạ gợi ý đóng dưới mép giấy nghiêng
    const lvEl = ui.el('Text_lv');
    if (lvEl) {
        lvEl.style.left = '92px';
        lvEl.style.width = '52px';
        lvEl.style.fontWeight = '700';
    }
    const closeHint = ui.el('Image_close');
    if (closeHint) closeHint.style.bottom = '296px';

    const render = () => {
        const h = getHearten(heartenId);
        if (!h) return;
        ui.text('Text_title', 'Hẹn hò');
        ui.text('Text_des_1', 'Thuộc tính buff');
        ui.text('Text_des_2', 'Cấp hiện tại');
        ui.text('Text_lv', `Lv.${h.lv}`);

        const maxed = h.lv >= h.maxLv;
        const expNeed = Math.max(1, Number(h.expNeed || 1));
        const pct = maxed ? 100 : Math.min(100, Math.round((Number(h.exp || 0) * 100) / expNeed));
        ui.bar('LoadingBar_lv', pct);
        ui.text('Text_exp', maxed ? 'MAX' : `${fmt(h.exp)}/${fmt(h.expNeed)}`);

        renderAttrGrid(ui, ui.el('ListView_att'), 'Panel_attribute', h.dateAttrs, 2, 265, 46);
        renderCostPair(ui, h.dateCost);

        ui.show('Panel_go', h.unlocked && !maxed);
        ui.show('Text_max', !h.unlocked || maxed);
        if (!h.unlocked) {
            ui.text('Text_max', 'Cần mở khóa Tiếp Ứng để hẹn hò');
        } else if (maxed) {
            ui.text('Text_max', 'Đã đạt cấp tối đa!');
        }
    };

    const doDate = (auto) => withActionLock(async () => {
        try {
            const res = await GameApi.dateOriginalSupport(heartenId, auto);
            applyOverview(res.overview);
            await refreshHeader();
            render();
            if (onChanged) onChanged();
            playSupportVoice(heartenId, 4);
            showToast(res.message || 'Hẹn hò thành công!');
            if (res.leveledUp) {
                await openSupportLvUp(heartenId);
            }
        } catch (e) {
            showToast(e.message || 'Không thể hẹn hò.', true);
        }
    });

    ui.click('Button_date', () => doDate(false));
    ui.click('Button_onekey', () => doDate(true));
    ui.click('Image_close', () => ui.close());
    render();
}

// =====================================================================
// 4. UISupportGift — Tặng quà (Dây Chuyền Vỏ Sò 1037)
// =====================================================================
async function openSupportGift(heartenId, onChanged) {
    const ui = await openHvbvScreen('UISupportGift', { touchClose: true });
    ui.hide('Panel_attribute');

    const closeHint = ui.el('Image_close');
    if (closeHint) closeHint.style.bottom = '296px';

    const getLimit = (h) => {
        const remainCap = Math.max(0, Number(h.maxSealForLv || 0) - Number(h.sealCount || 0));
        const owned = Math.max(0, Number(h.holySealOwned || 0));
        return Math.min(remainCap, owned);
    };

    const initH = getHearten(heartenId);
    let qty = initH ? getLimit(initH) : 0; // UISupportGift.lua:55 mặc định chọn tối đa có thể tặng

    const render = () => {
        const h = getHearten(heartenId);
        if (!h) return;
        ui.text('Text_title', 'Tặng quà');
        ui.text('Text_des_1', 'Thuộc tính buff');
        renderAttrGrid(ui, ui.el('ListView_att'), 'Panel_attribute', h.giftAttrs, 2, 265, 46);

        const maxGive = getLimit(h);
        if (maxGive <= 0) qty = 0;
        else qty = Math.max(1, Math.min(qty || maxGive, maxGive));

        const giftHost = ui.el('Panel_gift');
        if (giftHost) {
            mountItem(giftHost, itemCell({
                icon: itemIcon(h.holySealItemId || 1037),
                quality: 4,
                count: maxGive > 0 ? `${qty}/${fmt(h.holySealOwned)}` : `${fmt(h.holySealOwned)}`,
                size: 108,
            }));
        }

        const pct = maxGive > 0 ? Math.round((qty * 100) / maxGive) : 0;
        ui.bar('LoadingBar_slippage', pct);
        const knob = ui.el('Button_slippage');
        if (knob) {
            knob.style.left = `${107 + Math.round((pct / 100) * 208)}px`;
            knob.style.cursor = maxGive > 1 ? 'grab' : 'default';
        }

        // Làm xám nút biên theo chuẩn UISupportGift.lua:208-219
        const btnMinus = ui.el('Button_minus');
        const btnAdd = ui.el('Button_add');
        const btnMax = ui.el('Button_max');
        if (btnMinus) btnMinus.style.filter = qty <= 1 ? 'grayscale(1) opacity(.65)' : '';
        if (btnAdd) btnAdd.style.filter = qty >= maxGive ? 'grayscale(1) opacity(.65)' : '';
        if (btnMax) btnMax.style.filter = qty >= maxGive ? 'grayscale(1) opacity(.65)' : '';

        const atCap = Number(h.sealCount || 0) >= Number(h.maxSealForLv || 0);
        const atTotalMax = Number(h.sealCount || 0) >= Number(h.maxSealTotal || 0);
        const awardEl = ui.el('Text_awarded');
        if (awardEl) {
            awardEl.textContent = `Quà đã tặng: ${h.sealCount}/${h.maxSealForLv} (Chọn: ${qty})`;
            awardEl.style.color = '#643308';
            awardEl.style.fontWeight = '700';
            awardEl.style.textShadow = 'none';
            awardEl.style.bottom = '432px';
            awardEl.style.width = '460px';
            awardEl.style.left = '130px';
        }

        const canGift = h.unlocked && !atCap;
        ui.show('Button_onekey', canGift);
        ui.show('Text_max', !canGift);
        if (!h.unlocked) {
            ui.text('Text_max', 'Cần mở khóa Tiếp Ứng để tặng quà');
        } else if (atTotalMax) {
            ui.text('Text_max', 'Đã đạt giới hạn quà tối đa!');
        } else if (atCap) {
            ui.text('Text_max', 'Tăng cấp Hẹn hò để tặng thêm quà!');
        }
    };

    // Hỗ trợ kéo/bấm trực tiếp trên thanh trượt chọn số lượng quà (UISupportGift.lua:142-170)
    const slipTrack = ui.el('Panel_slippage');
    const slipKnob = ui.el('Button_slippage');
    const applySlipClientX = (clientX) => {
        const h = getHearten(heartenId);
        const maxGive = h ? getLimit(h) : 0;
        if (maxGive <= 0 || !slipTrack) return;
        const rect = slipTrack.getBoundingClientRect();
        if (!rect.width) return;
        const ratio = Math.max(0, Math.min(1, (clientX - rect.left) / rect.width));
        qty = Math.max(1, Math.min(maxGive, Math.round(ratio * maxGive)));
        render();
    };
    if (slipTrack) {
        slipTrack.style.pointerEvents = 'auto';
        slipTrack.style.cursor = 'pointer';
        slipTrack.addEventListener('pointerdown', (ev) => applySlipClientX(ev.clientX));
    }
    if (slipKnob) {
        let dragging = false;
        slipKnob.addEventListener('pointerdown', (ev) => {
            dragging = true;
            slipKnob.setPointerCapture?.(ev.pointerId);
            applySlipClientX(ev.clientX);
        });
        slipKnob.addEventListener('pointermove', (ev) => {
            if (dragging) applySlipClientX(ev.clientX);
        });
        const stopDrag = () => { dragging = false; };
        slipKnob.addEventListener('pointerup', stopDrag);
        slipKnob.addEventListener('pointercancel', stopDrag);
    }

    ui.click('Button_minus', () => {
        const h = getHearten(heartenId);
        const maxGive = h ? getLimit(h) : 0;
        qty = maxGive > 0 ? Math.max(1, qty - 1) : 0;
        render();
    });
    ui.click('Button_add', () => {
        const h = getHearten(heartenId);
        const maxGive = h ? getLimit(h) : 0;
        qty = maxGive > 0 ? Math.min(maxGive, qty + 1) : 0;
        render();
    });
    ui.click('Button_max', () => {
        const h = getHearten(heartenId);
        qty = h ? getLimit(h) : 0;
        render();
    });
    ui.click('Button_onekey', () => withActionLock(async () => {
        if (qty <= 0) {
            showToast('Không đủ Dây Chuyền Vỏ Sò để tặng.', true);
            return;
        }
        try {
            const res = await GameApi.giftOriginalSupport(heartenId, qty);
            applyOverview(res.overview);
            await refreshHeader();
            const nh = getHearten(heartenId);
            qty = nh ? getLimit(nh) : 0;
            render();
            if (onChanged) onChanged();
            playSupportVoice(heartenId, 5);
            showToast(res.message || 'Tặng quà thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể tặng quà.', true);
        }
    }));
    ui.click('Image_close', () => ui.close());
    render();
}

// =====================================================================
// 5. UISupportSkill — Kỹ năng Tiếp Ứng
// =====================================================================
async function openSupportSkill(heartenId, onChanged) {
    const ui = await openHvbvScreen('UISupportSkill', { touchClose: true });

    // Khử vạch kẻ lưới 9-slice trên nền bảng kỹ năng & hạ dòng đóng dưới mép giấy
    stripS9Seam(ui.el('Image_3'), uiTex('icon_support_support_plank_1.png'));
    const closeHint = ui.el('Image_close');
    if (closeHint) closeHint.style.bottom = '296px';

    // Đồng bộ 2 cột nhãn "Kỹ năng hiện tại:" / "Kỹ năng cấp sau:" & mô tả không dính sát nhau
    ['Text_des_1', 'Text_des_2', 'Text_des_max'].forEach(n => {
        const el = ui.el(n);
        if (!el) return;
        el.style.left = '8px';
        el.style.width = '144px';
        el.style.fontSize = '17px';
        el.style.fontWeight = '700';
        el.style.whiteSpace = 'nowrap';
    });
    ['Text_skill_des_1', 'Text_skill_des_2'].forEach(n => {
        const el = ui.el(n);
        if (!el) return;
        el.style.left = '158px';
        el.style.width = '382px';
        el.style.fontSize = '17px';
        el.style.lineHeight = '1.28';
    });
    const maxDesEl = ui.el('Text_skill_des_max');
    if (maxDesEl) {
        maxDesEl.style.left = '158px';
        maxDesEl.style.width = '382px';
        maxDesEl.style.fontSize = '17.5px';
        maxDesEl.style.lineHeight = '1.3';
    }

    const render = () => {
        const h = getHearten(heartenId);
        if (!h) return;
        ui.text('Text_title', 'Kỹ năng');
        // Chuẩn UISupportSkill.lua:76 — dùng icon kỹ năng thật skill_<Icon>.png
        setBg(ui.el('Image_head'), h.skillIcon ? skillIcon(h.skillIcon) : supIcon(`support_head_${h.icon}.png`));
        ui.text('Text_type', h.skillName || 'Kỹ năng Tiếp Ứng');
        ui.text('Text_now_lv', `Cấp hiện tại: Lv.${h.skillLv}`);

        const atMaxTotal = h.skillLv >= h.maxSkillTotal;
        const gatedByDate = !atMaxTotal && h.skillLv >= h.maxSkillForLv;

        ui.show('Panel_skill_up', !atMaxTotal);
        ui.show('Panel_skill_max', atMaxTotal);

        if (atMaxTotal) {
            ui.text('Text_des_max', 'Kỹ năng hiện tại:');
            ui.text('Text_skill_des_max', sanitizeSupportText(h.skillDesc || ''));
        } else {
            ui.text('Text_des_1', 'Kỹ năng hiện tại:');
            ui.text('Text_des_2', 'Kỹ năng cấp sau:');
            ui.text('Text_skill_des_1', sanitizeSupportText(h.skillDesc || ''));
            ui.text('Text_skill_des_2', sanitizeSupportText(h.nextSkillDesc || h.skillDesc || ''));
        }

        renderCostPair(ui, h.skillCost);
        // Chuẩn UISupportSkill.lua:85-103: giữ Panel_go hiển thị khi bị khóa cấp Hẹn, chỉ làm xám Button_date
        ui.show('Panel_go', h.unlocked && !atMaxTotal);
        const upBtn = ui.el('Button_date');
        if (upBtn) {
            upBtn.style.filter = gatedByDate ? 'grayscale(1) brightness(.85)' : '';
        }

        ui.show('Text_max', !h.unlocked || atMaxTotal);
        if (!h.unlocked) ui.text('Text_max', 'Cần mở khóa Tiếp Ứng');
        else if (atMaxTotal) ui.text('Text_max', 'Kỹ năng đã đạt cấp tối đa!');

        ui.show('Text_des', h.unlocked && gatedByDate);
        if (gatedByDate) {
            ui.text('Text_des', `Cấp hẹn đạt Lv.${h.nextSkillUnlockLv} để tăng tiếp kỹ năng`);
        }

        ui.show('Button_reset', h.unlocked && h.skillLv > 1);
    };

    ui.click('Button_date', () => withActionLock(async () => {
        const h = getHearten(heartenId);
        if (h && h.skillLv >= h.maxSkillForLv && h.skillLv < h.maxSkillTotal) {
            showToast(`Cần tăng Cấp hẹn lên Lv.${h.nextSkillUnlockLv} để tăng tiếp kỹ năng!`, true);
            return;
        }
        try {
            const res = await GameApi.skillUpOriginalSupport(heartenId);
            applyOverview(res.overview);
            await refreshHeader();
            render();
            if (onChanged) onChanged();
            playSupportVoice(heartenId, 3);
            showToast(res.message || 'Tăng cấp kỹ năng thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể tăng cấp kỹ năng.', true);
        }
    }));

    ui.click('Button_reset', async () => {
        const gemCost = Number(currentOverview?.resetSkillGemCost || 300);
        const ok = await openComicConfirmModal({
            title: 'Cài lại kỹ năng',
            desc: `Tốn ${fmt(gemCost)} Kim Cương để đặt lại kỹ năng về Lv.1 và hoàn trả 100% Ngự Thủ đã dùng?`,
            confirmLabel: 'Cài lại',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.resetSkillOriginalSupport(heartenId);
                applyOverview(res.overview);
                await refreshHeader();
                render();
                if (onChanged) onChanged();
                showToast(res.message || 'Đã cài lại kỹ năng!');
                await showRewardPopup(res, { title: 'HOÀN TRẢ KỸ NĂNG', subtitle: res.message || '' });
            } catch (e) {
                showToast(e.message || 'Không thể cài lại kỹ năng.', true);
            }
        });
    });

    ui.click('Image_close', () => ui.close());
    render();
}

// =====================================================================
// 6. UISupportGood — Du lịch (Tinh luyện Tiếp Ứng)
// =====================================================================
async function openSupportGood(heartenId, onChanged) {
    const ui = await openHvbvScreen('UISupportGood', { touchClose: true });
    ui.hide('Panel_attribute');

    // Khử đường kẻ lưới # 9-slice trên 2 khung bảng Du lịch & hạ dòng đóng dưới mép giấy
    stripS9Seam(ui.el('Image_15'), uiTex('icon_support_support_plank_2.png'));
    stripS9Seam(ui.el('Image_15_0'), uiTex('icon_support_support_plank_2.png'));
    stripS9Seam(ui.el('Image_15_1'), uiTex('icon_support_support_plank_1.png'));
    const closeHint = ui.el('Image_close');
    if (closeHint) closeHint.style.bottom = '204px';

    const render = () => {
        const h = getHearten(heartenId);
        if (!h) return;
        ui.text('Text_title', 'Du lịch');

        const atMaxTotal = h.refineLv >= h.maxRefineTotal;
        const gatedByDate = !atMaxTotal && h.refineLv >= h.maxRefineForLv;

        ui.show('Panel_lvup', !atMaxTotal);
        ui.show('Panel_lvup_max', atMaxTotal);

        if (atMaxTotal) {
            ui.text('Text_lv_max', `Cấp du lịch: Lv.${h.refineLv} (Tối đa)`);
            renderAttrGrid(ui, ui.el('ListView_att_max'), 'Panel_attribute', h.refineMaxAttrs || h.refineAttrs, 2, 265, 44);
        } else {
            ui.text('Text_lv', `Cấp du lịch: Lv.${h.refineLv}`);
            ui.text('Text_lv_next', `Cấp du lịch: Lv.${h.refineLv + 1}`);
            renderAttrGrid(ui, ui.el('ListView_att'), 'Panel_attribute', h.refineAttrs, 2, 265, 42);
            renderAttrGrid(ui, ui.el('ListView_att_next'), 'Panel_attribute', h.refineNextAttrs, 2, 265, 42);
        }

        renderCostPair(ui, h.refineCost);
        // Chuẩn UISupportGood.lua:60-72: giữ Panel_go hiển thị khi bị khóa cấp Hẹn, làm xám Button_onekey
        ui.show('Panel_go', h.unlocked && !atMaxTotal);
        const goBtn = ui.el('Button_onekey');
        if (goBtn) goBtn.style.filter = gatedByDate ? 'grayscale(1) brightness(.85)' : '';

        ui.show('Text_max', !h.unlocked || atMaxTotal);
        if (!h.unlocked) ui.text('Text_max', 'Cần mở khóa Tiếp Ứng');
        else if (atMaxTotal) ui.text('Text_max', 'Đã đạt cấp Du lịch tối đa!');

        ui.show('Text_des', h.unlocked && gatedByDate);
        if (gatedByDate) {
            ui.text('Text_des', `Tăng cấp hẹn vượt Lv.${h.lv} để tiếp tục du lịch`);
        }
    };

    ui.click('Button_onekey', () => withActionLock(async () => {
        const h = getHearten(heartenId);
        if (h && h.refineLv >= h.maxRefineForLv && h.refineLv < h.maxRefineTotal) {
            showToast(`Cần tăng Cấp hẹn vượt Lv.${h.lv} để tiếp tục du lịch!`, true);
            return;
        }
        try {
            const res = await GameApi.refineOriginalSupport(heartenId);
            applyOverview(res.overview);
            await refreshHeader();
            render();
            if (onChanged) onChanged();
            playSupportVoice(heartenId, 2);
            showToast(res.message || 'Du lịch thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể du lịch.', true);
        }
    }));

    ui.click('Image_close', () => ui.close());
    render();
}

// =====================================================================
// 7. UISupportElf — Linh Sủng
// =====================================================================
async function openSupportElf(heartenId, { onJumpToEquip } = {}) {
    const h = getHearten(heartenId);
    if (!h) return;
    const ui = await openHvbvScreen('UISupportElf', { touchClose: true });

    // Tăng nền tối phủ phía sau để không bị rối chữ của UISupportMain
    const touchBg = ui.el('Panel_touch');
    if (touchBg) touchBg.style.backgroundColor = 'rgba(0,0,0,0.8)';

    // Sửa lệch tâm CSB gốc (Panel_aciton có x=-180 thay vì 0)
    const panelAction = ui.el('Panel_aciton');
    if (panelAction) {
        panelAction.style.left = '0px';
        panelAction.style.bottom = '0px';
    }
    // Hạ dòng đóng dưới đáy hộp thoại (giữ nguyên viền 9-slice sắc nét của Image_4 / Image_4_0)
    const backHint = ui.el('Image_back');
    if (backHint) backHint.style.bottom = '206px';

    const sp = h.sprite || {};
    setBg(ui.el('Image_pet'), supIcon(`support_big_pet_${sp.draw || h.icon}.png`));
    ui.text('Text_name', sp.name || 'Linh Sủng');

    const activeStar = Number(sp.activeStar || 0);
    const maxStar = Number(sp.maxStar || 3);
    const nextStar = Number(sp.nextStar || 0);
    const isMax = activeStar >= maxStar;

    ui.text('Text_level_num', activeStar > 0 ? `Lv.${activeStar}` : 'Chưa kích hoạt');
    ui.text('Text_next_level_num', nextStar > 0 ? `Lv.${nextStar}` : 'Tối đa');
    ui.text('Text_skill_des', sanitizeSupportText(sp.curSkillDesc || 'Chưa kích hoạt'));
    ui.text('Text_skill_des_0', sanitizeSupportText(sp.nextSkillDesc || 'Đã đạt cấp tối đa.'));

    // Tăng tương phản chữ trên thanh tiêu đề cam (Cấp hiện tại / Cấp sau)
    ['Text_level', 'Text_level_num', 'Text_skill'].forEach(n => {
        const el = ui.el(n);
        if (el) { el.style.color = '#5c1e06'; el.style.fontWeight = '700'; }
    });
    ['Text_next_level', 'Text_next_level_num', 'Text_skill_0'].forEach(n => {
        const el = ui.el(n);
        if (el) { el.style.color = '#4e423b'; el.style.fontWeight = '700'; }
    });

    // Căn giữa dọc ListView_cut / ListView_cut_0 thẳng hàng với nhãn "Hiệu quả kỹ năng:"
    ['Text_skill_des', 'Text_skill_des_0'].forEach(n => {
        const el = ui.el(n);
        if (el) {
            el.style.position = 'relative';
            el.style.top = 'auto';
            el.style.bottom = 'auto';
            el.style.height = 'auto';
            el.style.fontSize = '17.5px';
            el.style.lineHeight = '1.28';
            el.style.color = n === 'Text_skill_des' ? '#5c1e06' : '#4a433e';
        }
    });
    ['ListView_cut', 'ListView_cut_0'].forEach(n => {
        const el = ui.el(n);
        if (el) {
            el.style.display = 'flex';
            el.style.flexDirection = 'column';
            el.style.flexWrap = 'nowrap';
            el.style.justifyContent = 'center';
            el.style.alignItems = 'flex-start';
            el.style.overflowY = 'auto';
            el.style.overflowX = 'hidden';
        }
    });

    ui.text('Text_tips', isMax
        ? 'Linh Sủng đã đạt cấp tối đa!'
        : `Kích hoạt Duyên phận Linh Thú (mốc Linh Sủng Lv.${nextStar}) để nâng cấp`);
    const tipEl = ui.el('Text_tips');
    if (tipEl) {
        tipEl.style.left = '72px';
        tipEl.style.width = '560px';
        tipEl.style.fontSize = '17.5px';
        tipEl.style.fontWeight = '700';
        tipEl.style.color = '#8a2b16';
        tipEl.style.textAlign = 'center';
        tipEl.style.whiteSpace = 'normal';
    }
    ui.show('Button_up', !isMax);
    ui.show('Text_max', isMax);

    ui.click('Button_up', () => {
        ui.close();
        if (onJumpToEquip) onJumpToEquip();
    });
    ui.click('Image_back', () => ui.close());
}

// =====================================================================
// 8. UITipsSupportEquip — Chi tiết, kích hoạt & tăng bậc Linh Thú
// =====================================================================
async function openSupportEquipTips(pos) {
    pauseDishRotation();
    const ui = await openHvbvScreen('UITipsSupportEquip', {
        touchClose: true,
        onClose: () => resumeDishRotation(),
    });
    // Ẩn các node lệch khung / mẫu clone / chuỗi joke tiếng Trung của CSB gốc
    ['Panel_star', 'ListView_list', 'Panel_basic_att', 'Panel_single_att', 'Text_1']
        .forEach(n => ui.all(n).forEach(el => ui.hide(el)));

    // Xóa nền xanh debug Cocos Studio & căn thẳng cột "Cấp: Chưa kích hoạt" với "Loại: Linh Thú"
    ['Panel_item', 'Panel_item_1', 'Panel_item_2'].forEach(n => {
        ui.all(n).forEach(el => { el.style.backgroundColor = 'transparent'; });
    });
    const duanVal = ui.el('Text_duan_0');
    if (duanVal) {
        duanVal.style.left = '125.5px';
        duanVal.style.width = '240px';
    }
    const backHint = ui.el('Image_back');
    if (backHint) backHint.style.bottom = '72px';

    const render = () => {
        const eq = getEquip(pos);
        const ov = currentOverview;
        if (!eq || !ov) return;

        const isMax = eq.star >= eq.maxStar;
        ui.text('Text_name', eq.name);
        ui.text('Text_type_name', eq.typeDesc || 'Linh Thú');
        ui.text('Text_duan_0', eq.star > 0 ? `Bậc ${eq.star}/${eq.maxStar}` : 'Chưa kích hoạt');
        ui.show('Image_black', eq.star === 0);
        ui.show('Text_jihuo', eq.star === 0);

        const iconHost = ui.el('Panel_item');
        if (iconHost) {
            mountItem(iconHost, itemCell({
                icon: supIcon(`support_equip_${eq.pos}.png`),
                quality: 5,
                lv: eq.star > 0 ? `B${eq.star}` : '',
                size: 108,
            }));
        }

        // Thuộc tính cơ bản (hiện tại → bậc kế tiếp)
        const basicList = ui.el('ListView_basic');
        if (basicList) {
            basicList.innerHTML = '';
            basicList.style.display = 'flex';
            basicList.style.flexDirection = 'column';
            basicList.style.flexWrap = 'nowrap';
            basicList.style.gap = '2px';
            basicList.style.overflowY = 'auto';
            const curMap = new Map((eq.curAttrs || []).map(a => [a.attrId, a]));
            const baseList = (eq.nextAttrs && eq.nextAttrs.length) ? eq.nextAttrs : (eq.curAttrs || []);
            for (const a of baseList) {
                const row = ui.clone('Panel_basic_att');
                if (!row) continue;
                row.root.classList.remove('hvu-hide');
                row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:600px;height:40px';
                setBg(row.el('Image_att_type'), attrTex(a.icon));
                const nameEl = row.el('Text_basic_name');
                if (nameEl) { nameEl.textContent = `${a.name}:`; nameEl.style.width = 'auto'; }
                const curA = curMap.get(a.attrId);
                const zeroStr = Number(a.percent || 0) > 0 ? '0%' : '0';
                row.text('Text_basic_num', curA ? fmtAttrPlain(curA) : zeroStr);
                row.show('Image_go', !isMax);
                row.show('Text_basic_num_0', !isMax);
                if (!isMax) {
                    const nextEl = row.el('Text_basic_num_0');
                    if (nextEl) {
                        nextEl.textContent = fmtAttrPlain(a);
                        nextEl.style.color = '#1e7e34';
                        nextEl.style.fontWeight = '700';
                    }
                }
                basicList.appendChild(row.root);
            }
        }

        // 9 mốc Duyên phận Linh Thú
        const suitsList = ui.el('ListView_suits');
        if (suitsList) {
            suitsList.innerHTML = '';
            suitsList.style.display = 'flex';
            suitsList.style.flexDirection = 'column';
            suitsList.style.flexWrap = 'nowrap';
            suitsList.style.gap = '4px';
            suitsList.style.overflowY = 'auto';
            suitsList.style.overflowX = 'hidden';
            for (const s of (ov.equipSuites || [])) {
                const row = ui.clone('Panel_single_att');
                if (!row) continue;
                row.root.classList.remove('hvu-hide');
                row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:600px;min-height:44px;height:auto;flex:0 0 auto;padding:2px 0';
                const sBg = row.el('Image_single_bg');
                if (sBg) { sBg.style.height = '100%'; sBg.style.bottom = '0px'; sBg.style.top = '0px'; }
                row.show('Image_light', !!s.active);
                row.show('Image_no_light', !s.active);
                const txt = row.el('Text_suits_name');
                if (txt) {
                    const fmtBp = (bp) => {
                        const pct = Number(bp || 0) / 100;
                        return Number.isInteger(pct) ? pct : pct.toFixed(1);
                    };
                    const extra = `Hẹn +${fmtBp(s.appointmentPct)}% • Quà +${fmtBp(s.giftPct)}%`
                        + (s.spriteStar > 0 ? ` • Linh Sủng Lv.${s.spriteStar}` : '');
                    const cleaned = sanitizeSupportText(String(s.description || extra).replace(/^<[^>]+>\s*/, ''));
                    txt.textContent = `Bậc ${s.stage}: ${cleaned}`;
                    txt.style.position = 'relative';
                    txt.style.left = '42px';
                    txt.style.top = 'auto';
                    txt.style.bottom = 'auto';
                    txt.style.width = '546px';
                    txt.style.height = 'auto';
                    txt.style.padding = '4px 0';
                    txt.style.color = s.active ? '#1d7a2f' : '#5e4c3d';
                    txt.style.fontSize = '15.5px';
                    txt.style.lineHeight = '1.24';
                    txt.style.whiteSpace = 'normal';
                }
                suitsList.appendChild(row.root);
            }
        }

        // Vùng tiêu hao & nút Kích hoạt / Tăng bậc
        const putPanel = ui.el('Panel_put_btn');
        if (putPanel) {
            const p1 = putPanel.querySelector('[data-n="Panel_item_1"]');
            const p2 = putPanel.querySelector('[data-n="Panel_item_2"]');
            const pSingle = putPanel.querySelector('[data-n="Panel_item"]');
            const costs = eq.upgradeCost || [];

            const mountCostSlot = (slotEl, c) => {
                if (!slotEl) return;
                ui.show(slotEl, !!c && !isMax);
                if (!c || isMax) return;
                slotEl.style.backgroundColor = 'transparent';
                slotEl.style.bottom = '86px';
                // Giữ lại Text_num, chỉ mount cell icon vào wrapper
                const numEl = slotEl.querySelector('[data-n="Text_num"]');
                slotEl.querySelectorAll('.hv-cost-cell').forEach(x => x.remove());
                const cell = itemCell({
                    icon: itemIcon(c.icon || c.itemId),
                    quality: Math.max(2, Math.min(6, Number(c.quality || 4))),
                    size: 100,
                });
                cell.classList.add('hv-cost-cell');
                cell.style.left = '5px';
                cell.style.top = '5px';
                slotEl.insertBefore(cell, slotEl.firstChild);
                if (numEl) {
                    const ok = Number(c.owned) >= Number(c.required);
                    numEl.textContent = `(${fmtCompact(c.owned)}/${fmtCompact(c.required)})`;
                    numEl.style.color = ok ? '#157a28' : '#cc241d';
                    numEl.style.fontWeight = '800';
                    numEl.style.textShadow = 'none';
                    numEl.style.bottom = '-32px';
                    numEl.style.whiteSpace = 'nowrap';
                }
            };

            if (costs.length <= 1) {
                ui.hide(p1);
                ui.hide(p2);
                mountCostSlot(pSingle, costs[0]);
            } else {
                ui.hide(pSingle);
                mountCostSlot(p1, costs[0]);
                mountCostSlot(p2, costs[1]);
            }

            ui.show('Text_cost', !isMax);
            ui.show('Button_put', !isMax);
            ui.show('Text_max', isMax);
            ui.text('Text_put', eq.star === 0 ? 'Kích hoạt' : 'Tăng bậc');
            if (isMax) ui.text('Text_max', 'Đã đạt bậc tối đa!');
        }
    };

    ui.click('Button_put', () => withActionLock(async () => {
        try {
            const res = await GameApi.upgradeOriginalSupportEquip(pos);
            applyOverview(res.overview);
            await refreshHeader();
            render();
            showToast(res.message || 'Nâng bậc Linh Thú thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể nâng bậc Linh Thú.', true);
        }
    }));

    ui.click('Image_back', () => ui.close());
    render();
}

// =====================================================================
// 9. UISupportEquipList — Sổ Tay Tứ Đại Linh Thú
// =====================================================================
async function openSupportEquipList() {
    if (!currentOverview) return;
    const ui = await openHvbvScreen('UISupportEquipList', { touchClose: true });
    ui.hide('Panel_activate_att');

    // Sửa thông số 9-slice lệch trái (left=251 -> 24) của common_bg_26 để giữ sắc nét viền trên/dưới mà hết đường kẻ dọc
    const sureBg = ui.el('Image_Sure_Gg');
    const sureS9 = sureBg?.querySelector(':scope > .hvu-s9');
    if (sureS9) {
        sureS9.style.borderWidth = '70px 23px 80px 24px';
        sureS9.style.borderImage = `url('${uiTex('common_bg_common_bg_26.png')}') 70 23 80 24 fill stretch`;
    }

    const list = ui.el('ListView_activate_att');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '8px';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';

        for (const hb of (currentOverview.equipHandbook || [])) {
            const row = ui.clone('Panel_activate_att');
            if (!row) continue;
            row.root.classList.remove('hvu-hide');
            row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:618px;height:180px;flex:0 0 180px';
            setBg(row.el('Image_lucency'), supIcon(`support_equip_list_${hb.pos}.png`));

            // Gỡ transform scale(0.7) & nền xanh debug Cocos trên Panel_item để icon sắc nét
            const itemHost = row.el('Panel_item');
            if (itemHost) {
                itemHost.style.backgroundColor = 'transparent';
                itemHost.style.transform = 'none';
                itemHost.style.left = '18px';
                itemHost.style.bottom = '62px';
                itemHost.style.width = '88px';
                itemHost.style.height = '88px';
                mountItem(itemHost, itemCell({
                    icon: supIcon(`support_equip_${hb.pos}.png`),
                    quality: 5,
                    lv: hb.star > 0 ? `B${hb.star}` : '',
                    size: 86,
                }));
            }
            const nameEl = row.el('Text_name');
            if (nameEl) {
                nameEl.textContent = hb.name;
                nameEl.style.left = '6px';
                nameEl.style.bottom = '12px';
                nameEl.style.width = '112px';
                nameEl.style.height = '44px';
                nameEl.style.fontSize = '15.5px';
                nameEl.style.fontWeight = '700';
                nameEl.style.lineHeight = '1.18';
                nameEl.style.whiteSpace = 'normal';
                nameEl.style.textAlign = 'center';
                nameEl.style.justifyContent = 'center';
                nameEl.style.alignItems = 'center';
                nameEl.style.color = '#6d2900';
            }
            const desEl = row.el('Text_equip_des');
            if (desEl) {
                desEl.textContent = sanitizeSupportText(hb.description || '');
                desEl.style.position = 'relative';
                desEl.style.top = '0';
                desEl.style.bottom = 'auto';
                desEl.style.height = 'auto';
                desEl.style.fontSize = '15.5px';
                desEl.style.lineHeight = '1.24';
            }
            const cut = row.el('ListView_cut');
            if (cut) {
                cut.style.left = '126px';
                cut.style.bottom = '74px';
                cut.style.width = '454px';
                cut.style.height = '84px';
                cut.style.overflowY = 'auto';
                cut.style.overflowX = 'hidden';
            }

            row.text('Text_get', 'Cách nhận:');
            const getLbl = row.el('Text_get');
            if (getLbl) { getLbl.style.left = '126px'; getLbl.style.bottom = '46px'; }
            const getDes = row.el('Text_get_des');
            if (getDes) {
                getDes.textContent = sanitizeSupportText(hb.source || 'Sự kiện Tiếp Ứng');
                getDes.style.left = '126px';
                getDes.style.bottom = '20px';
                getDes.style.width = '454px';
                getDes.style.fontSize = '15.5px';
            }
            list.appendChild(row.root);
        }
    }

    ui.click('Image_28', () => ui.close());
}

// =====================================================================
// 10. UISupportOneKey — Kết quả Hẹn ngẫu nhiên / Hẹn nhanh
// =====================================================================
async function openSupportOneKey(results) {
    const ui = await openHvbvScreen('UISupportOneKey', { touchClose: true });
    ui.hide('Panel_character');
    ui.text('Text_title', results.length > 1 ? 'Kết quả Hẹn nhanh' : 'Kết quả Hẹn hò');

    const list = ui.el('ListView_show');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'grid';
        list.style.gridTemplateColumns = 'repeat(3, 172px)';
        list.style.alignContent = 'start';
        list.style.justifyContent = 'center';
        list.style.gap = '4px 0px';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';

        for (const r of results) {
            const card = ui.clone('Panel_character');
            if (!card) continue;
            card.root.classList.remove('hvu-hide');
            card.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:172px;height:248px';
            setBg(card.el('Image_character'), supIcon(`support_show_${r.icon}.png`));
            card.text('Text_name', r.name);
            const upTag = Number(r.newLv) > Number(r.oldLv) ? ` (Lv.${r.newLv}!)` : '';
            card.text('Text_ex', `EXP +${fmt(r.addExp)}${upTag}`);
            list.appendChild(card.root);
        }
    }

    ui.click('Image_close', () => ui.close());
}

// =====================================================================
// 11. UISupportLvUp — Thông báo tăng cấp Hẹn hò
// =====================================================================
async function openSupportLvUp(heartenId) {
    const h = getHearten(heartenId);
    if (!h) return;
    const ui = await openHvbvScreen('UISupportLvUp', { touchClose: true });
    playLevelUpSfx(true);
    playSupportVoice(heartenId, 2);
    setBg(ui.el('Image_stay'), supIcon(`support_residual_${h.icon}.png`));
    setBg(ui.el('Image_character'), supIcon(`support_light_${h.icon}.png`));
    setBg(ui.el('Image_beauty_name'), supIcon(`support_nameshow_${h.icon}.png`));
    setBg(ui.el('Image_nature'), supIcon(`support_type_${h.icon}.png`));
    ui.hide('Text_name');
    ui.hide('Text_nature');
    ui.text('Text_date_lv', `Lv.${h.lv}`);
    ui.text('Text_gift_lv', `${h.sealCount}`);
    ui.text('Text_skill_lv', `Lv.${h.skillLv}`);
    ui.text('Text_favour_lv', `Lv.${h.refineLv}`);
    ui.click('Panel_beauty', () => ui.close());
}

// =====================================================================
// 12. UISupportLine — Chọn Tiếp Ứng xuất chiến (mở từ UILine)
// =====================================================================
export async function openSupportLinePopup({ onChanged, initialOverview } = {}) {
    ensureSupportCss();
    if (initialOverview) {
        currentOverview = initialOverview;
    } else if (!currentOverview) {
        currentOverview = await GameApi.getOriginalSupport();
    }
    const ui = await openHvbvScreen('UISupportLine', { touchClose: true });
    ui.hide('Panel_show');
    ui.text('Text_title', 'Đổi tiếp ứng');
    const titleEl = ui.el('Text_title');
    if (titleEl) {
        titleEl.style.left = '56px';
        titleEl.style.width = '222px';
        titleEl.style.justifyContent = 'center';
        titleEl.style.whiteSpace = 'nowrap';
    }

    const renderList = () => {
        const list = ui.el('ListView_show');
        if (!list || !currentOverview) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';

        const ordered = [...(currentOverview.heartens || [])].sort((a, b) => {
            if (a.deployed !== b.deployed) return a.deployed ? -1 : 1;
            if (a.unlocked !== b.unlocked) return a.unlocked ? -1 : 1;
            return a.id - b.id;
        });

        for (const h of ordered) {
            const row = ui.clone('Panel_show');
            if (!row) continue;
            row.root.classList.remove('hvu-hide');
            row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:584px;height:154px;flex:0 0 154px';
            setBg(row.el('Image_head'), supIcon(`support_head_${h.icon}.png`));
            const typeEl = row.el('Text_type');
            if (typeEl) {
                typeEl.textContent = `${h.skillName || h.name} Lv.${h.skillLv}`;
                typeEl.style.width = '368px';
                typeEl.style.whiteSpace = 'nowrap';
                typeEl.style.overflow = 'hidden';
                typeEl.style.textOverflow = 'ellipsis';
            }
            const desEl = row.el('Text_skill_des_max');
            if (desEl) {
                desEl.textContent = sanitizeSupportText(h.skillDesc || '');
                desEl.style.fontSize = '16px';
                desEl.style.lineHeight = '1.22';
                desEl.style.overflow = 'hidden';
            }

            // Chuẩn UISupportLine.lua:50-73: chỉ hiện Panel_pet khi Tiếp Ứng đã mở khóa & có Linh Sủng kích hoạt (giữ nguyên tọa độ/tỉ lệ 0.4 CSB)
            const petStar = Number(h.sprite?.activeStar || 0);
            row.show('Panel_pet', h.unlocked && petStar > 0);
            setBg(row.el('Image_pet'), supIcon(`support_pet_${h.sprite?.icon || h.icon}.png`));
            const petLvEl = row.el('Text_pet_level');
            if (petLvEl) {
                petLvEl.textContent = `Lv.${petStar}`;
                petLvEl.style.whiteSpace = 'nowrap';
            }

            const isDeployed = !!h.deployed;
            // Cho phép mở khóa trực tiếp ngay trong Đổi Tiếp Ứng (UISupportLine) thay vì hiện chữ "Chưa mở" chết
            row.show('Button_date', !isDeployed);
            row.show('Button_cancel_help', h.unlocked && isDeployed);
            row.show('Text_max', false);
            row.show('Image_line_num', false);

            const btnChoose = row.el('Button_date');
            if (btnChoose) {
                const tDate = row.el('Text_date');
                if (tDate) {
                    tDate.textContent = h.unlocked ? 'Đến chọn' : `Mở (${fmt(h.unlockGemCost || 1000)})`;
                    tDate.style.left = '8px';
                    tDate.style.width = '146px';
                    tDate.style.justifyContent = 'center';
                    tDate.style.whiteSpace = 'nowrap';
                    tDate.style.fontSize = h.unlocked ? '22px' : '19px';
                }
                btnChoose.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!h.unlocked) {
                        withActionLock(async () => {
                            try {
                                const ok = await openComicConfirmModal({
                                    title: 'Mở khóa Tiếp Ứng',
                                    desc: `Dùng ${fmt(h.unlockGemCost || 1000)} Kim Cương để kết duyên & mở khóa ${h.name}?`,
                                    confirmLabel: 'Mở khóa',
                                });
                                if (!ok) return;
                                const res = await GameApi.unlockOriginalSupport(h.id);
                                currentOverview = res.overview;
                                await refreshHeader();
                                renderList();
                                if (onChanged) onChanged(currentOverview);
                                showToast(res.message || `Đã mở khóa ${h.name}!`);
                            } catch (e) {
                                showToast(e.message || 'Không thể mở khóa Tiếp Ứng.', true);
                            }
                        });
                        return;
                    }
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.deployOriginalSupport(h.id);
                            currentOverview = res.overview;
                            if (onChanged) onChanged(currentOverview);
                            showToast(res.message || `Đã chọn ${h.name} ra trận!`);
                            ui.close(); // UISupportLine.lua:155 — chọn xong tự đóng popup
                            refreshHeader().catch(() => {});
                        } catch (e) {
                            showToast(e.message || 'Không thể chọn Tiếp Ứng.', true);
                        }
                    });
                };
            }
            const btnCancel = row.el('Button_cancel_help');
            if (btnCancel) {
                const tHelp = row.el('Text_help');
                if (tHelp) {
                    tHelp.textContent = 'Hủy tiếp ứng';
                    tHelp.style.left = '8px';
                    tHelp.style.width = '146px';
                    tHelp.style.justifyContent = 'center';
                    tHelp.style.whiteSpace = 'nowrap';
                }
                btnCancel.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.deployOriginalSupport(0);
                            currentOverview = res.overview;
                            renderList();
                            if (onChanged) onChanged(currentOverview);
                            showToast(res.message || 'Đã hủy Tiếp Ứng xuất chiến.');
                            refreshHeader().catch(() => {});
                        } catch (e) {
                            showToast(e.message || 'Không thể hủy Tiếp Ứng.', true);
                        }
                    });
                };
            }

            list.appendChild(row.root);
        }
    };

    ui.click('Image_close', () => ui.close());
    renderList();
    return ui;
}
