// Classic — C8 Thám Hiểm / Phái Cử gốc (UIRisks + UIRisksDispatch CSB gốc 100%, adventure_pb).
import { itemCell, openHvbvScreen, qualityFrame, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';

import { openPrivileges } from './events.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ICON_DRAW = '/classic-game/res/icon/HeroDraw/herodraw_';

const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    6: 'common_32.png',
    7: 'common_382.png',
};

// Tên hệ chuẩn TAB_Describe[225..229] + Hỗn Loạn (7)
const RACE_NAMES = {
    1: 'Khoa Học',
    2: 'Ma Pháp',
    3: 'Chiến Đấu',
    4: 'Thần Minh',
    5: 'Ác Ma',
    7: 'Hỗn Loạn',
};

// Phẩm chất nhiệm vụ chuẩn UIRisks.lua (Quality 0..5 → TAB_Describe[1824..1829])
const QUALITY_DES = {
    0: 'Thường',
    1: 'Tinh Xảo',
    2: 'Hiếm',
    3: 'Sử Thi',
    4: 'Truyền Thuyết',
    5: 'Bất hủ',
};

// Quy tắc Lịch Luyện chuẩn TAB_Rule[14] → TAB_Describe[869]
const RISKS_RULE_SECTIONS = [
    {
        heading: 'Quy tắc Lịch Luyện',
        lines: [
            '1. Làm mới có thể xuất hiện Nhiệm vụ Lịch Luyện phẩm cao, phẩm nhiệm vụ càng cao thưởng càng nhiều.',
            '2. Mỗi ngày có 2 lần làm mới miễn phí, cũng có thể dùng Vé Làm Mới hoặc Kim Cương (30 KC) để làm mới.',
            '3. Trong giao diện điều phái, biểu tượng ngôi sao biểu thị cấp sao anh hùng cần đáp ứng, còn lại là điều kiện hệ mà anh hùng cần đáp ứng (hệ Hỗn Loạn bù được cho mọi hệ còn thiếu).',
            '4. Khi anh hùng đủ điều kiện điều phái, có thể dùng Điểm Lịch Luyện để nhận nhiệm vụ tương ứng.',
            '5. Sau khi nhận nhiệm vụ cần tiến hành trong một thời gian, trong lúc đó anh hùng đã điều phái không thể làm nhiệm vụ khác.',
            '6. Khi Điểm Lịch Luyện đạt giới hạn theo cấp nhân vật, treo máy sẽ không tích lũy thêm Điểm Lịch Luyện nữa.',
        ],
    },
];

// Văn bản Đặc quyền chuẩn TAB_Describe[774] & [776]
const PRIV_DESC_1 = '#C(#8B6914)Mỗi ngày #C(#00962B)lần đầu#C(#8B6914) dùng Kim Cương, Vé Làm Mới làm mới sẽ nhận được nhiệm vụ Tím.';
const PRIV_DESC_2 = '#C(#8B6914)Mỗi ngày #C(#00962B)lần thứ 3#C(#8B6914) dùng Kim Cương, Vé Làm Mới làm mới sẽ nhận được nhiệm vụ Cam.';

// Toạ độ chân tướng Spine trên 4 bệ Panel_hero_1..4 trong UIRisksDispatch.json (hệ toạ độ 720×1280)
const DISPATCH_HERO_FEET = {
    1: [358.7, 698],
    2: [509.9, 789],
    3: [167.9, 764],
    4: [293.6, 840],
};

const ONEKEY_STORAGE_KEY = 'hvbv_risks_onekey_v1';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function fmtTimerFull(sec) {
    const s = Math.max(0, Math.floor(Number(sec || 0)));
    const h = Math.floor(s / 3600);
    const m = Math.floor((s % 3600) / 60);
    const r = s % 60;
    const pad = (v) => String(v).padStart(2, '0');
    return `${pad(h)}:${pad(m)}:${pad(r)}`;
}

/** Phí tăng tốc động chuẩn OriginalRisksService.computeSpeedUpGemCost / TAB_AdventureMission.u_SpeedUp. */
function computeSpeedUpGemCost(remainingSec) {
    const s = Math.max(0, Math.floor(Number(remainingSec || 0)));
    if (s <= 0) return 0;
    const remUnits = Math.floor((s - 1) / 60);
    if (remUnits <= 0) return 0;
    if (remUnits === 1) return 20;
    if (remUnits === 2) return 30;
    if (remUnits === 3) return 40;
    return 50;
}

function escapeHtml(str) {
    return String(str ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;');
}

/** Chuyển thẻ màu gốc #C(#RRGGBB) sang HTML span an toàn, không bao giờ để sót thẻ #C(. */
function parseRichColor(raw) {
    const str = String(raw || '');
    const re = /#C\((#[0-9a-fA-F]{6})\)/g;
    let html = '';
    let last = 0;
    let curColor = null;
    let m;
    while ((m = re.exec(str)) !== null) {
        const chunk = str.slice(last, m.index);
        if (chunk) {
            html += curColor
                ? `<span style="color:${curColor}">${escapeHtml(chunk)}</span>`
                : escapeHtml(chunk);
        }
        curColor = m[1];
        last = re.lastIndex;
    }
    const tail = str.slice(last);
    if (tail) {
        html += curColor
            ? `<span style="color:${curColor}">${escapeHtml(tail)}</span>`
            : escapeHtml(tail);
    }
    return html;
}

/** Cập nhật texture cho node CSB bất kể là ImageView thường hay 9-slice (.hvu-s9). */
function setNodeTex(el, url) {
    if (!el) return;
    const s9 = el.querySelector(':scope > .hvu-s9');
    if (s9) {
        s9.style.borderImageSource = url ? `url('${url}')` : 'none';
    } else {
        el.style.backgroundImage = url ? `url('${url}')` : '';
    }
}

function qualityBannerUrl(quality) {
    const idx = Math.min(6, Math.max(1, (Number(quality) || 0) + 1));
    return uiTex(`ui_risk_${idx}.png`);
}

function starToQuality(stars) {
    const s = Number(stars || 1);
    if (s >= 10) return 5;
    if (s >= 6) return 4;
    if (s >= 5) return 3;
    if (s >= 4) return 2;
    if (s >= 3) return 1;
    return 0;
}

function ensureRedDot(el, show) {
    if (!el) return;
    let dot = el.querySelector(':scope > .cl-risks-reddot');
    if (!show) {
        if (dot) dot.remove();
        return;
    }
    if (!dot) {
        dot = document.createElement('div');
        dot.className = 'cl-risks-reddot';
        dot.style.cssText = 'position:absolute;right:4px;top:4px;width:16px;height:16px;border-radius:50%;'
            + 'background:radial-gradient(circle at 35% 30%,#ff6b6b,#e01e2b 70%,#9b0b16);'
            + 'border:2px solid #fff3d6;box-shadow:0 2px 5px rgba(0,0,0,.55);pointer-events:none;z-index:10;';
        el.appendChild(dot);
    }
}

let activeUi = null;
let overview = null;
let tickerId = null;
let refreshingTick = false;

export function closeRisks() {
    if (tickerId) {
        clearInterval(tickerId);
        tickerId = null;
    }
    if (activeUi) {
        const ui = activeUi;
        activeUi = null;
        ui.close();
    }
}

function centerNode(ui, name) {
    const el = ui.el(name);
    if (el) {
        el.style.left = '0px';
        el.style.bottom = '0px';
    }
}

/**
 * Đánh giá điều kiện phái cử chuẩn BE (hỗ trợ multiset needStars & needRaces + Hỗn Loạn race=7 bù 1-1).
 * Trả về cờ đạt cho từng icon sao và từng icon hệ để bật sáng / làm xám đúng từng Panel_type.
 */
function evaluateMissionConditions(mission, pickedHeroes) {
    const needHero = Math.max(1, Number(mission.needHero || 2));
    const countOk = pickedHeroes.length === needHero;

    const reqStars = (mission.needStars || []).map(Number).filter(v => v > 0);
    const sortedPickedStars = pickedHeroes.map(h => Number(h.stars || 0)).sort((a, b) => b - a);
    // Đánh giá theo thứ tự giảm dần (với 1 mốc sao tương đương anyMatch, nhiều mốc sao đòi hỏi tướng riêng biệt)
    const starPairs = reqStars.map((req, idx) => ({ req, idx })).sort((a, b) => b.req - a.req);
    const starFlags = reqStars.map(() => false);
    let missingStar = null;
    for (let i = 0; i < starPairs.length; i++) {
        const { req, idx } = starPairs[i];
        const ok = i < sortedPickedStars.length && sortedPickedStars[i] >= req;
        starFlags[idx] = ok;
        if (!ok && missingStar == null) missingStar = req;
    }
    const starsOk = starFlags.every(Boolean);

    const reqRaces = (mission.needRaces || []).map(Number).filter(v => v > 0);
    const raceCounts = new Map();
    let chaosLeft = 0;
    for (const h of pickedHeroes) {
        const r = Number(h.race || 0);
        if (r === 7) chaosLeft++;
        else if (r > 0) raceCounts.set(r, (raceCounts.get(r) || 0) + 1);
    }
    const raceFlags = reqRaces.map(() => false);
    // Ưu tiên khớp đúng hệ trước, sau đó mới dùng Hỗn Loạn bù các hệ còn thiếu
    for (let i = 0; i < reqRaces.length; i++) {
        const req = reqRaces[i];
        const have = raceCounts.get(req) || 0;
        if (have > 0) {
            raceCounts.set(req, have - 1);
            raceFlags[i] = true;
        }
    }
    let missingRace = null;
    for (let i = 0; i < reqRaces.length; i++) {
        if (raceFlags[i]) continue;
        if (chaosLeft > 0) {
            chaosLeft--;
            raceFlags[i] = true;
        } else if (missingRace == null) {
            missingRace = reqRaces[i];
        }
    }
    const racesOk = raceFlags.every(Boolean);

    return {
        ok: countOk && starsOk && racesOk,
        countOk,
        starsOk,
        racesOk,
        starFlags,
        raceFlags,
        missingStar,
        missingRace,
        needHero,
    };
}

/** Tự chọn đội hình hợp lệ (ưu tiên giữ lại tướng sao cao cho nhiệm vụ khó như UIRisksDispatch.lua:648-695). */
function autoPickHeroes(mission, heroes, busySet) {
    const needHero = Math.min(4, Math.max(1, Number(mission.needHero || 2)));
    const reqStars = (mission.needStars || []).map(Number).filter(v => v > 0).sort((a, b) => b - a);
    const reqRaces = (mission.needRaces || []).map(Number).filter(v => v > 0);
    const available = heroes.filter(h => !busySet.has(h.instanceId));
    if (available.length < needHero) return null;

    const tryBuild = (pool) => {
        const picked = [];
        const used = new Set();
        const raceNeed = [...reqRaces];

        const take = (pred) => {
            const h = pool.find(x => !used.has(x.instanceId) && pred(x));
            if (!h) return null;
            picked.push(h);
            used.add(h.instanceId);
            // Trừ 1 yêu cầu hệ tương ứng nếu khớp
            const ri = raceNeed.indexOf(h.race);
            if (ri >= 0) raceNeed.splice(ri, 1);
            return h;
        };

        // 1. Ưu tiên chọn tướng đạt yêu cầu sao VÀ trùng luôn hệ cần
        for (const reqStar of reqStars) {
            if (picked.length >= needHero) break;
            if (!take(h => h.stars >= reqStar && (raceNeed.includes(h.race) || (raceNeed.length > 0 && h.race === 7)))) {
                take(h => h.stars >= reqStar);
            }
        }
        // 2. Chọn đủ các hệ còn thiếu (đúng hệ trước, Hỗn Loạn sau)
        while (raceNeed.length > 0 && picked.length < needHero) {
            const target = raceNeed[0];
            if (!take(h => h.race === target)) {
                if (take(h => h.race === 7)) {
                    raceNeed.shift();
                } else {
                    break;
                }
            }
        }
        // 3. Bổ sung cho đủ needHero slot
        for (const h of pool) {
            if (picked.length >= needHero) break;
            if (!used.has(h.instanceId)) {
                picked.push(h);
                used.add(h.instanceId);
            }
        }
        return evaluateMissionConditions(mission, picked).ok ? picked.map(h => h.instanceId) : null;
    };

    const lowFirst = [...available].sort((a, b) =>
        a.stars - b.stars || a.power - b.power || a.level - b.level || a.instanceId - b.instanceId
    );
    const resLow = tryBuild(lowFirst);
    if (resLow) return resLow;

    const highFirst = [...available].sort((a, b) =>
        b.stars - a.stars || b.power - a.power || b.level - a.level || a.instanceId - b.instanceId
    );
    return tryBuild(highFirst);
}

async function loadOwnedCanonicalHeroes() {
    const col = await GameApi.getOriginalHeroCollection();
    const deployedSet = new Set();
    for (const s of (state?.lineup?.slots || [])) {
        const id = Number(s?.heroInstanceId ?? s?.instanceId ?? 0);
        if (id > 0) deployedSet.add(id);
    }
    const out = [];
    for (const entry of (col?.heroes || [])) {
        const src = entry?.source || {};
        const race = Number(src.race || 0);
        const defModel = String(src.modelId || '112021');
        for (const inst of (entry?.instances || [])) {
            const instanceId = Number(inst.instanceId ?? inst.id);
            const stars = Number(inst.stars || src.initialStar || 5);
            out.push({
                instanceId,
                originalHeroId: Number(src.id || inst.originalHeroId || 0),
                name: src.originalName || src.name || 'Anh Hùng',
                race,
                stars,
                quality: Number(inst.quality ?? src.quality ?? starToQuality(stars)),
                level: Number(inst.level || 1),
                power: Number(inst.power || inst.combatPower || 0),
                modelId: String(inst.selectedModelId || defModel || '112021'),
                deployed: Boolean(inst.deployed || inst.inLineup || deployedSet.has(instanceId)),
                resonating: Boolean(inst.resonating || Number(inst.resonanceLevel || 0) > 0),
            });
        }
    }
    return out;
}

// =====================================================================
// Popup Phái Cử (UIRisksDispatch.json — 100% node CSB gốc + SpineStage)
// =====================================================================
async function openDispatchModal(mission) {
    let heroes = [];
    try {
        heroes = await loadOwnedCanonicalHeroes();
    } catch (e) {
        showToast('Không tải được danh sách anh hùng: ' + e.message, true);
        return;
    }

    const slotCount = Math.min(4, Math.max(1, Number(mission.needHero || 2)));
    const busySet = new Set((overview?.busyHeroInstanceIds || []).map(Number));
    const selectedIds = [];
    let raceFilter = 6; // 6 = Tất cả (Button_type_6 chuẩn UIRisksDispatch.lua:54)
    let oneKeyChecked = false;
    try {
        oneKeyChecked = localStorage.getItem(ONEKEY_STORAGE_KEY) === 'true';
    } catch {
        oneKeyChecked = false;
    }

    const ui = await openHvbvScreen('UIRisksDispatch', { touchClose: true });

    // Ẩn các node mẫu / ngoài khung trong CSB gốc
    for (const n of ['Panel_hero_show', 'Panel_type', 'Button_challenge', 'ListView_use_hero']) {
        ui.hide(n);
    }
    // Bấm thanh dưới "Chạm khoảng trống để đóng" cũng đóng popup
    ui.click('Image_2', () => ui.close());

    // Tạm ẩn thanh "Nhấp vào chỗ trống để đóng" của UIRisks phía sau để tránh hiện đè 2 dòng
    const parentCloseHint = activeUi?.el('Image_111');
    if (parentCloseHint) parentCloseHint.classList.add('hvu-hide');

    // Dựng SpineStage 3.5 cho 4 bệ tướng Panel_hero_1..4 (chuẩn UIRisksDispatch.lua:491-500)
    let dispatchStage = null;
    let spineRenderToken = 0;
    const actionEl = ui.el('Panel_action');
    if (actionEl) {
        const canvas = document.createElement('canvas');
        canvas.className = 'hvu';
        canvas.width = 720;
        canvas.height = 1280;
        canvas.style.cssText = 'left:0px;bottom:0px;width:720px;height:1280px;pointer-events:none;z-index:6;';
        actionEl.appendChild(canvas);
        try {
            dispatchStage = new SpineStage(canvas, 720, 1280);
        } catch {
            dispatchStage = null;
            canvas.remove();
        }
    }

    const origClose = ui.close;
    let closed = false;
    ui.close = () => {
        if (closed) return;
        closed = true;
        spineRenderToken++;
        if (dispatchStage) {
            try { dispatchStage.dispose(); } catch {}
            dispatchStage = null;
        }
        if (parentCloseHint) parentCloseHint.classList.remove('hvu-hide');
        origClose();
    };

    // Chi phí Điểm Lịch Luyện (owned/cost) & Thời lượng (HH:MM:SS)
    const riskOwned = Number(overview?.riskValue || 0);
    const riskCost = Number(mission.costAmount || 0);
    const costTextEl = ui.el('Text_risk_value_num');
    if (costTextEl) {
        costTextEl.textContent = `${fmtCompact(riskOwned)}/${fmt(riskCost)}`;
        costTextEl.style.width = '140px';
        costTextEl.style.whiteSpace = 'nowrap';
        costTextEl.style.color = riskOwned >= riskCost ? '#ffffff' : '#ff6060';
    }
    const timeTextEl = ui.el('Text_time_num');
    if (timeTextEl) {
        timeTextEl.textContent = fmtTimerFull(mission.durationSeconds || Number(mission.lastHours || 2) * 60);
        timeTextEl.style.width = '136px';
        timeTextEl.style.whiteSpace = 'nowrap';
    }

    // Dựng hàng điều kiện chuẩn từ bản sao Panel_type trong ListView_hero_type (UIRisksDispatch.lua:194-228)
    const typeList = ui.el('ListView_hero_type');
    const typeTpl = ui.el('Panel_type');
    const starConditionNodes = [];
    const raceConditionNodes = [];
    if (typeList && typeTpl) {
        typeList.innerHTML = '';
        typeList.style.display = 'flex';
        typeList.style.flexDirection = 'row';
        typeList.style.flexWrap = 'nowrap';
        typeList.style.alignItems = 'center';
        typeList.style.gap = '6px';
        typeList.style.overflow = 'visible';

        for (const reqStar of (mission.needStars || [])) {
            const node = typeTpl.cloneNode(true);
            node.classList.remove('hvu-hide');
            node.classList.add('hvu-clickable');
            node.removeAttribute('data-n');
            node.style.position = 'relative';
            node.style.left = '0px';
            node.style.bottom = '0px';
            node.style.flex = '0 0 auto';
            const img = node.querySelector('[data-n="Image_type"]');
            const txt = node.querySelector('[data-n="Text_star_num"]');
            if (img) {
                setNodeTex(img, uiTex('star_1.png'));
                img.style.filter = 'grayscale(1) brightness(0.65)';
            }
            if (txt) {
                txt.classList.remove('hvu-hide');
                txt.textContent = String(reqStar);
                txt.style.width = '40px';
                txt.style.left = '10px';
                txt.style.justifyContent = 'center';
            }
            node.onclick = (ev) => {
                ev.stopPropagation();
                showToast(`Cần 1 Anh Hùng ${reqStar} sao`);
            };
            typeList.appendChild(node);
            starConditionNodes.push(img);
        }

        for (const reqRace of (mission.needRaces || [])) {
            const node = typeTpl.cloneNode(true);
            node.classList.remove('hvu-hide');
            node.classList.add('hvu-clickable');
            node.removeAttribute('data-n');
            node.style.position = 'relative';
            node.style.left = '0px';
            node.style.bottom = '0px';
            node.style.flex = '0 0 auto';
            const img = node.querySelector('[data-n="Image_type"]');
            const txt = node.querySelector('[data-n="Text_star_num"]');
            if (img) {
                setNodeTex(img, uiTex(RACE_ICONS[reqRace] || 'common_33.png'));
                img.style.filter = 'grayscale(1) brightness(0.65)';
            }
            if (txt) txt.classList.add('hvu-hide');
            node.onclick = (ev) => {
                ev.stopPropagation();
                showToast(`Cần 1 Anh Hùng hệ ${RACE_NAMES[reqRace] || reqRace}`);
            };
            typeList.appendChild(node);
            raceConditionNodes.push(img);
        }
    }

    const termsEl = ui.el('Text_terms');
    if (termsEl) {
        termsEl.textContent = 'Đạt điều kiện';
        termsEl.style.width = '180px';
        termsEl.style.left = `${311.9 - 180}px`;
        termsEl.style.justifyContent = 'flex-end';
        termsEl.style.whiteSpace = 'nowrap';
    }

    const pickedHeroes = () => selectedIds.map(id => heroes.find(h => h.instanceId === id)).filter(Boolean);

    // Cập nhật ánh sáng điều kiện & màu chữ Text_terms (UIRisksDispatch.lua:510-540, 614-620)
    const renderConditions = () => {
        const res = evaluateMissionConditions(mission, pickedHeroes());
        starConditionNodes.forEach((img, idx) => {
            if (!img) return;
            img.style.filter = res.starFlags[idx] ? 'none' : 'grayscale(1) brightness(0.6)';
        });
        raceConditionNodes.forEach((img, idx) => {
            if (!img) return;
            img.style.filter = res.raceFlags[idx] ? 'none' : 'grayscale(1) brightness(0.6)';
        });
        if (termsEl) {
            termsEl.style.color = res.ok ? '#FFFFFF' : '#FF3B3B';
        }
    };

    // Vẽ 4 bệ tướng Panel_hero_1..4 + Spine animation (UIRisksDispatch.lua:459-504)
    const renderSlots = () => {
        const picked = pickedHeroes();
        const myToken = ++spineRenderToken;
        if (dispatchStage) {
            dispatchStage.actors.length = 0;
        }

        for (let i = 1; i <= 4; i++) {
            const slotEl = ui.el(`Panel_hero_${i}`);
            if (!slotEl) continue;
            if (i > slotCount) {
                slotEl.classList.add('hvu-hide');
                continue;
            }
            slotEl.classList.remove('hvu-hide');
            slotEl.classList.add('hvu-clickable');
            slotEl.style.zIndex = String(10 - i); // Hàng trước đứng trên hàng sau

            const h = picked[i - 1] || null;
            const noHero = slotEl.querySelector('[data-n="Image_no_hero"]');
            const heroHolder = slotEl.querySelector('[data-n="Panel_hero"]');
            const infoBg = slotEl.querySelector('[data-n="Image_hero_info_bg"]');
            const raceImg = slotEl.querySelector('[data-n="Image_race_type"]');
            const lvTxt = slotEl.querySelector('[data-n="Text_lv"]');
            const starLow = slotEl.querySelector('[data-n="Panel_star"]');
            const starHigh = slotEl.querySelector('[data-n="Panel_star_high"]');

            if (heroHolder) heroHolder.innerHTML = '';

            if (!h) {
                if (noHero) {
                    noHero.classList.remove('hvu-hide');
                    noHero.style.opacity = '0.45';
                }
                if (infoBg) infoBg.classList.add('hvu-hide');
                if (raceImg) raceImg.classList.add('hvu-hide');
                if (lvTxt) lvTxt.classList.add('hvu-hide');
                if (starLow) starLow.classList.add('hvu-hide');
                if (starHigh) starHigh.classList.add('hvu-hide');
                slotEl.onclick = null;
                continue;
            }

            if (noHero) noHero.classList.add('hvu-hide');
            if (infoBg) infoBg.classList.remove('hvu-hide');
            if (raceImg) {
                raceImg.classList.remove('hvu-hide');
                setNodeTex(raceImg, uiTex(RACE_ICONS[h.race] || 'common_33.png'));
            }
            if (lvTxt) {
                lvTxt.classList.remove('hvu-hide');
                lvTxt.textContent = String(h.level || 1);
                lvTxt.style.width = '56px';
                lvTxt.style.whiteSpace = 'nowrap';
                lvTxt.style.color = h.resonating ? '#4fc3ff' : '#ffffff';
            }
            setOriginalStars(starLow, starHigh, h.stars);

            // Gắn Spine động holdon trên bệ; fallback sang chân dung nếu model không có Spine
            const mountFallbackDraw = () => {
                if (!heroHolder || myToken !== spineRenderToken) return;
                const img = document.createElement('img');
                img.src = `${ICON_DRAW}${h.modelId}.png`;
                img.alt = h.name;
                img.style.cssText = 'position:absolute;left:50%;bottom:8px;transform:translateX(-50%);'
                    + 'width:128px;height:140px;object-fit:contain;pointer-events:none;';
                img.onerror = () => {
                    img.onerror = null;
                    img.src = `${ICON_HEAD}${h.modelId}.png`;
                    img.style.width = '88px';
                    img.style.height = '88px';
                    img.style.borderRadius = '10px';
                };
                heroHolder.appendChild(img);
            };

            if (dispatchStage && h.modelId && h.modelId !== '0') {
                const [fx, fy] = DISPATCH_HERO_FEET[i] || [360, 740];
                dispatchStage.loadData(`sanim_${h.modelId}`).then((data) => {
                    if (closed || !dispatchStage || myToken !== spineRenderToken) return;
                    const actor = dispatchStage.addActor(data, fx, fy, false);
                    actor.scale = 0.28;
                    if (data.findAnimation('holdon')) {
                        actor.st.setAnimation(0, 'holdon', true);
                    }
                }).catch(mountFallbackDraw);
            } else {
                mountFallbackDraw();
            }

            slotEl.onclick = (ev) => {
                ev.stopPropagation();
                const idx = selectedIds.indexOf(h.instanceId);
                if (idx >= 0) {
                    selectedIds.splice(idx, 1);
                    renderAll();
                }
            };
        }
    };

    // Dựng lưới chọn anh hùng chuẩn 100% từ bản sao CSB Panel_hero_show (UIRisksDispatch.lua:230-397)
    const heroListEl = ui.el('ListView_hero');
    const heroCardTpl = ui.el('Panel_hero_show');
    if (heroListEl) {
        heroListEl.style.display = 'grid';
        heroListEl.style.gridTemplateColumns = 'repeat(6, 110px)';
        heroListEl.style.gridAutoRows = '110px';
        heroListEl.style.gap = '12px 14px';
        heroListEl.style.alignContent = 'start';
        heroListEl.style.justifyContent = 'start';
        heroListEl.style.padding = '8px 6px';
        heroListEl.style.boxSizing = 'border-box';
        heroListEl.style.overflowY = 'auto';
        heroListEl.style.overflowX = 'hidden';
    }

    const renderHeroGrid = () => {
        if (!heroListEl || !heroCardTpl) return;
        heroListEl.innerHTML = '';

        const filtered = heroes.filter(h => raceFilter === 6 || h.race === raceFilter);
        // Rảnh trước, bận sau; trong mỗi nhóm xếp Sao giảm → Lực chiến giảm → Cấp giảm (UIRisksDispatch.lua:253-274)
        filtered.sort((a, b) => {
            const ba = busySet.has(a.instanceId) ? 1 : 0;
            const bb = busySet.has(b.instanceId) ? 1 : 0;
            if (ba !== bb) return ba - bb;
            return b.stars - a.stars || b.power - a.power || b.level - a.level || a.instanceId - b.instanceId;
        });

        if (filtered.length === 0) {
            const empty = document.createElement('div');
            empty.style.cssText = "grid-column:1 / -1;padding:44px 12px;text-align:center;color:#d6c9a8;font:700 24px 'HVBV-UTM',sans-serif;";
            empty.textContent = 'Không có anh hùng thuộc hệ này.';
            heroListEl.appendChild(empty);
            return;
        }

        for (const h of filtered) {
            const isBusy = busySet.has(h.instanceId);
            const isPicked = selectedIds.includes(h.instanceId);

            const card = heroCardTpl.cloneNode(true);
            card.classList.remove('hvu-hide');
            card.classList.add('hvu-clickable');
            card.removeAttribute('data-n');
            card.style.position = 'relative';
            card.style.left = '0px';
            card.style.bottom = '0px';
            card.style.backgroundColor = 'transparent';
            card.title = `${h.name} (${RACE_NAMES[h.race] || 'Khác'} • ${h.stars}★ • Lv.${h.level})`;

            const outerBg = card.querySelector('[data-n="Image_hero_show_bg"]');
            if (outerBg) outerBg.classList.add('hvu-hide');

            const bg = card.querySelector('[data-n="Image_bg"]');
            const icon = card.querySelector('[data-n="Image_icon"]');
            const raceImg = card.querySelector('[data-n="Image_race_type"]');
            const lvTxt = card.querySelector('[data-n="Text_lv"]');
            const starLow = card.querySelector('[data-n="Panel_star"]');
            const starHigh = card.querySelector('[data-n="Panel_star_high"]');
            const lineTag = card.querySelector('[data-n="Image_line"]');
            const selOverlay = card.querySelector('[data-n="Image_selected"]');
            const busyOverlay = card.querySelector('[data-n="Image_77"]');
            const busyTxt = card.querySelector('[data-n="Text_37"]');

            if (bg) setNodeTex(bg, qualityFrame(h.quality));
            if (icon) {
                icon.style.backgroundImage = `url('${ICON_HEAD}${h.modelId}.png')`;
                icon.style.backgroundSize = '100% 100%';
            }
            if (raceImg) setNodeTex(raceImg, uiTex(RACE_ICONS[h.race] || 'common_33.png'));
            if (lvTxt) {
                lvTxt.textContent = String(h.level || 1);
                lvTxt.style.width = '48px';
                lvTxt.style.left = '56px';
                lvTxt.style.justifyContent = 'flex-end';
                lvTxt.style.color = h.resonating ? '#4fc3ff' : '#ffffff';
            }
            setOriginalStars(starLow, starHigh, h.stars);

            if (lineTag) lineTag.classList.toggle('hvu-hide', !h.deployed);
            if (selOverlay) selOverlay.classList.toggle('hvu-hide', !isPicked);
            if (busyOverlay) busyOverlay.classList.toggle('hvu-hide', !isBusy);
            if (busyTxt) {
                busyTxt.textContent = 'Đang làm';
                busyTxt.style.width = '104px';
                busyTxt.style.left = '3px';
                busyTxt.style.justifyContent = 'center';
                busyTxt.style.whiteSpace = 'nowrap';
            }

            card.onclick = (ev) => {
                ev.stopPropagation();
                if (isBusy) {
                    showToast('Anh hùng này đang thực hiện một nhiệm vụ Lịch Luyện khác.', true);
                    return;
                }
                const idx = selectedIds.indexOf(h.instanceId);
                if (idx >= 0) {
                    selectedIds.splice(idx, 1);
                } else {
                    if (selectedIds.length >= slotCount) {
                        showToast(`Nhiệm vụ này chỉ cần ${slotCount} anh hùng.`, true);
                        return;
                    }
                    selectedIds.push(h.instanceId);
                }
                renderAll();
            };

            heroListEl.appendChild(card);
        }
    };

    const renderRaceButtons = () => {
        for (const r of [6, 1, 2, 3, 4, 5, 7]) {
            const btn = ui.el(`Button_type_${r}`);
            if (!btn) continue;
            const sel = btn.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', raceFilter !== r);
        }
    };

    const renderAll = () => {
        renderRaceButtons();
        renderSlots();
        renderConditions();
        renderHeroGrid();
    };

    for (const r of [6, 1, 2, 3, 4, 5, 7]) {
        ui.click(`Button_type_${r}`, () => {
            if (raceFilter === r) return;
            raceFilter = r;
            renderRaceButtons();
            renderHeroGrid();
        });
    }

    // CheckBox_onekey ("Phái nhanh") chuẩn UIRisksDispatch.lua:175-192
    const chk = ui.el('CheckBox_onekey');
    const lblOneKey = chk?.querySelector('[data-n="Text_challenge"]');
    if (lblOneKey) {
        lblOneKey.textContent = 'Phái nhanh';
        lblOneKey.style.width = '120px';
        lblOneKey.style.whiteSpace = 'nowrap';
        lblOneKey.style.justifyContent = 'flex-start';
    }
    const syncOneKeyVisual = () => {
        const cr = chk?.querySelector(':scope > .hvu-cross');
        if (cr) cr.style.display = oneKeyChecked ? '' : 'none';
    };
    const runAutoPick = (silentIfMissing = false) => {
        const auto = autoPickHeroes(mission, heroes, busySet);
        if (!auto) {
            if (!silentIfMissing) {
                showToast('Anh Hùng điều phái không đủ điều kiện nhiệm vụ này.', true);
            }
            return false;
        }
        selectedIds.length = 0;
        selectedIds.push(...auto);
        renderAll();
        return true;
    };

    syncOneKeyVisual();
    if (chk) {
        chk.style.overflow = 'visible';
        chk.onclick = (ev) => {
            ev.stopPropagation();
            oneKeyChecked = !oneKeyChecked;
            try { localStorage.setItem(ONEKEY_STORAGE_KEY, oneKeyChecked ? 'true' : 'false'); } catch {}
            syncOneKeyVisual();
            if (oneKeyChecked) {
                runAutoPick(false);
            }
        };
    }

    // Nút Phái đi (Button_battle — chuẩn UIRisksDispatch.lua:763-811)
    const battleTxt = ui.el('Button_battle')?.querySelector('[data-n="Text_battle"]');
    if (battleTxt) {
        battleTxt.textContent = 'Phái đi';
        battleTxt.style.width = '150px';
        battleTxt.style.left = '6px';
        battleTxt.style.justifyContent = 'center';
        battleTxt.style.whiteSpace = 'nowrap';
    }

    ui.click('Button_battle', () => withActionLock(async () => {
        try {
            if (selectedIds.length === 0) {
                showToast('Vui lòng chọn Anh Hùng cần phái đi', true);
                return;
            }
            const chkRes = evaluateMissionConditions(mission, pickedHeroes());
            if (!chkRes.starsOk && chkRes.missingStar != null) {
                showToast(`Cần 1 Anh Hùng ${chkRes.missingStar} sao`, true);
                return;
            }
            if (!chkRes.racesOk && chkRes.missingRace != null) {
                showToast(`Cần 1 Anh Hùng hệ ${RACE_NAMES[chkRes.missingRace] || chkRes.missingRace}`, true);
                return;
            }
            if (!chkRes.countOk) {
                showToast(`Vui lòng chọn đúng ${chkRes.needHero} Anh Hùng để phái cử`, true);
                return;
            }
            if (Number(overview?.riskValue || 0) < Number(mission.costAmount || 0)) {
                showToast('Điểm Lịch Luyện không đủ', true);
                return;
            }
            const res = await GameApi.dispatchOriginalRisks(mission.slotId, [...selectedIds]);
            overview = res.overview;
            showToast('Phái thành công');
            ui.close();
            renderRisks();
            refreshState().catch(() => {});
            window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
        } catch (err) {
            showToast(err?.message || 'Phái cử thất bại', true);
        }
    }));

    // Nếu người chơi đã bật "Phái nhanh" trước đó → tự chọn ngay khi mở (UIRisksDispatch.lua:175-181)
    if (oneKeyChecked) {
        runAutoPick(true);
    }
    renderAll();
}

// =====================================================================
// Màn chính Phái Cử / Lịch Luyện (UIRisks.json — 100% node CSB gốc)
// =====================================================================
function renderRisks() {
    const ui = activeUi;
    if (!ui || !overview) return;

    // 1. Thanh Điểm Lịch Luyện phía trên (UIRisks.lua:295-301)
    const riskVal = Number(overview.riskValue || 0);
    const riskMax = Math.max(1, Number(overview.riskValueMax || 6000));
    const rvTxt = ui.el('Text_risk_value_num');
    if (rvTxt) {
        rvTxt.textContent = riskVal >= 100000
            ? `${fmtCompact(riskVal)}/${fmtCompact(riskMax)}`
            : `${fmt(riskVal)}/${fmt(riskMax)}`;
        rvTxt.style.width = '166px';
        rvTxt.style.left = '20px';
        rvTxt.style.justifyContent = 'center';
        rvTxt.style.whiteSpace = 'nowrap';
        rvTxt.style.fontSize = '20px';
    }
    const bar = ui.el('LoadingBar_risk_value')?.querySelector('.hvu-bar');
    if (bar) {
        bar.style.width = `${Math.max(0, Math.min(100, (riskVal / riskMax) * 100))}%`;
    }

    // 2. Thanh dưới: Tài nguyên làm mới + Nút Làm mới + Nút Nhận nhanh (UIRisks.lua:655-676, 79-85)
    const freeLeft = Number(overview.freeRefreshLeft || 0);
    const tickets = Number(overview.refreshTicketCount || 0);
    const ticketItemId = Number(overview.refreshTicketItemId || 1006);
    const refreshGemCost = Number(overview.refreshGemCost || 30);
    const gems = Number(overview.gems || 0);
    const claimable = Number(overview.claimableCount || 0);

    const coinIcon = ui.el('Image_cost_coin');
    const coinTxt = ui.el('Text_cost_coin');
    const refIcon = ui.el('Image_refresh_icon');
    const refNum = ui.el('Text_refresh_num');
    const refLbl = ui.el('Text_refresh');
    const freeLbl = ui.el('Text_free_refresh');
    const oneclickLbl = ui.el('Text_oneclick');

    if (freeLbl) {
        freeLbl.textContent = freeLeft > 0 ? `Quét miễn phí (${freeLeft})` : 'Quét miễn phí';
        freeLbl.style.width = '172px';
        freeLbl.style.left = '4px';
        freeLbl.style.justifyContent = 'center';
        freeLbl.style.whiteSpace = 'nowrap';
        freeLbl.style.fontSize = '19px';
    }
    if (refLbl) {
        refLbl.textContent = 'Làm mới';
        refLbl.style.width = '88px';
        refLbl.style.left = '80px';
        refLbl.style.justifyContent = 'center';
        refLbl.style.whiteSpace = 'nowrap';
    }
    if (refNum) {
        refNum.style.width = '36px';
        refNum.style.left = '46px';
        refNum.style.justifyContent = 'center';
        refNum.style.whiteSpace = 'nowrap';
    }
    if (oneclickLbl) {
        oneclickLbl.textContent = 'Nhận nhanh';
        oneclickLbl.style.width = '168px';
        oneclickLbl.style.left = '6px';
        oneclickLbl.style.justifyContent = 'center';
        oneclickLbl.style.whiteSpace = 'nowrap';
    }

    if (freeLeft > 0) {
        ui.show('Button_refresh', true);
        ui.show('Button_refresh_cost', false);
        if (coinIcon) setNodeTex(coinIcon, `${ICON_ITEM}${ticketItemId}.png`);
        if (coinTxt) coinTxt.textContent = fmtCompact(tickets);
    } else {
        ui.show('Button_refresh', false);
        ui.show('Button_refresh_cost', true);
        if (tickets > 0) {
            if (refIcon) setNodeTex(refIcon, `${ICON_ITEM}${ticketItemId}.png`);
            if (refNum) refNum.textContent = '1';
            if (coinIcon) setNodeTex(coinIcon, `${ICON_ITEM}${ticketItemId}.png`);
            if (coinTxt) coinTxt.textContent = fmtCompact(tickets);
        } else {
            if (refIcon) setNodeTex(refIcon, `${ICON_ITEM}8002.png`);
            if (refNum) refNum.textContent = String(refreshGemCost);
            if (coinIcon) setNodeTex(coinIcon, `${ICON_ITEM}8002.png`);
            if (coinTxt) coinTxt.textContent = fmtCompact(gems);
        }
    }

    if (coinTxt) {
        coinTxt.style.width = '106px';
        coinTxt.style.left = '42px';
        coinTxt.style.justifyContent = 'center';
        coinTxt.style.whiteSpace = 'nowrap';
    }

    ui.show('Button_oneclick', claimable > 0);
    ensureRedDot(ui.el('Button_oneclick'), claimable > 0);

    // 3. Đặc quyền Lịch Luyện (Panel_privilege_tips — giữ đúng nền CSB common_121.png, không vẽ CSS hộp giả)
    const priv1Active = Boolean(overview.privilegePurpleActive);
    const priv2Active = Boolean(overview.privilegeOrangeActive);
    ui.show('Text_activate_1', priv1Active);
    ui.show('Text_not_active_1', !priv1Active);
    ui.show('Text_activate_2', priv2Active);
    ui.show('Text_not_active_2', !priv2Active);

    // 4. Danh sách nhiệm vụ (ListView_chapter_reward + bản sao Panel_get_item)
    const list = ui.el('ListView_chapter_reward');
    const tpl = ui.el('Panel_get_item');
    const missions = overview.missions || [];
    ui.show('Image_no_list', missions.length === 0);
    if (!list || !tpl) return;

    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '6px';
    list.style.overflowY = 'auto';
    list.style.overflowX = 'hidden';

    for (const m of missions) {
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.removeAttribute('data-n');
        row.style.position = 'relative';
        row.style.left = '0px';
        row.style.bottom = '0px';
        row.style.flex = '0 0 auto';
        row.dataset.slotId = String(m.slotId);
        row.dataset.finishAt = String(m.finishAtEpochMs || 0);
        row.dataset.durationSec = String(m.durationSeconds || Number(m.lastHours || 2) * 60);
        row.dataset.status = m.status;

        const q = Number(m.quality ?? 1);
        const qName = QUALITY_DES[q] || 'Tinh Xảo';

        // Dải băng phẩm chất ui_risk_1..6.png (9-slice .hvu-s9)
        const bannerEl = row.querySelector('[data-n="Image_mission"]');
        setNodeTex(bannerEl, qualityBannerUrl(q));

        // Tên nhiệm vụ chuẩn UIRisks.lua:451: "<Tên>【<Phẩm>】"
        const nameEl = row.querySelector('[data-n="Text_mission_name"]');
        if (nameEl) {
            nameEl.textContent = `${m.name}【${qName}】`;
            nameEl.style.color = '#ffffff';
            nameEl.style.width = '380px';
            nameEl.style.whiteSpace = 'nowrap';
            nameEl.style.overflow = 'hidden';
            nameEl.style.textOverflow = 'ellipsis';
            nameEl.style.justifyContent = 'flex-start';
        }

        // Phần thưởng (itemCell chuẩn CSB)
        const rwList = row.querySelector('[data-n="ListView_reward"]');
        if (rwList) {
            rwList.innerHTML = '';
            rwList.style.display = 'flex';
            rwList.style.flexDirection = 'row';
            rwList.style.flexWrap = 'nowrap';
            rwList.style.alignItems = 'center';
            rwList.style.gap = '8px';
            rwList.style.overflowX = 'auto';
            rwList.style.overflowY = 'hidden';
            for (const r of (m.rewards || [])) {
                const cell = itemCell({
                    icon: `${ICON_ITEM}${r.icon || r.itemId}.png`,
                    quality: r.quality || 2,
                    count: fmtCompact(r.count),
                    size: 100,
                });
                cell.style.position = 'relative';
                cell.style.flex = '0 0 auto';
                cell.style.cursor = 'pointer';
                cell.title = `${r.name} ×${fmt(r.count)}`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    showToast(`${r.name} ×${fmt(r.count)}`);
                };
                rwList.appendChild(cell);
            }
        }

        // Khu vực chi phí Điểm Lịch Luyện (hiện chỉ khi IDLE)
        const costPanel = row.querySelector('[data-n="Panel_risks_cost"]');
        const costDes = row.querySelector('[data-n="Text_risks_des"]');
        const costIcon = row.querySelector('[data-n="Image_risks_icon"]');
        const costNum = row.querySelector('[data-n="Text_risks_cost_num"]');
        if (costDes) {
            costDes.textContent = 'Tiêu hao:';
            costDes.style.width = '88px';
            costDes.style.whiteSpace = 'nowrap';
        }
        if (costIcon) setNodeTex(costIcon, `${ICON_ITEM}${m.costItemId || 8003}.png`);
        if (costNum) {
            costNum.textContent = fmt(m.costAmount || 0);
            costNum.style.width = '78px';
            costNum.style.left = '116px';
            costNum.style.whiteSpace = 'nowrap';
            costNum.style.color = riskVal >= Number(m.costAmount || 0) ? '#ffffff' : '#ff6060';
        }

        // Thanh tiến trình & đếm ngược (hiện chỉ khi IN_PROGRESS)
        const offBg = row.querySelector('[data-n="Image_offline_bg"]');
        const offBar = offBg?.querySelector('.hvu-bar');
        const offTxt = row.querySelector('[data-n="Text_offline_time"]');
        if (offTxt) {
            offTxt.style.width = '150px';
            offTxt.style.left = '2px';
            offTxt.style.justifyContent = 'center';
            offTxt.style.whiteSpace = 'nowrap';
            offTxt.style.fontSize = '18px';
        }

        // 3 nút hành động theo trạng thái chuẩn UIRisks.lua:399-447
        const btnTake = row.querySelector('[data-n="Button_takeover"]');
        const btnSpeed = row.querySelector('[data-n="Button_speed"]');
        const btnGet = row.querySelector('[data-n="Button_get"]');
        const speedCostTxt = btnSpeed?.querySelector('[data-n="Text_cost_num"]');
        const speedLbl = btnSpeed?.querySelector('[data-n="Text_speed"]');
        const speedIcon = btnSpeed?.querySelector('[data-n="Image_cost_icon"]');
        const takeLbl = btnTake?.querySelector('[data-n="Text_takeover"]');
        const getLbl = btnGet?.querySelector('[data-n="Text_get"]');

        if (takeLbl) {
            takeLbl.textContent = 'Nhận';
            takeLbl.style.width = '184px';
            takeLbl.style.left = '8px';
            takeLbl.style.justifyContent = 'center';
            takeLbl.style.whiteSpace = 'nowrap';
        }
        if (getLbl) {
            getLbl.textContent = 'Hoàn thành';
            getLbl.style.width = '184px';
            getLbl.style.left = '8px';
            getLbl.style.justifyContent = 'center';
            getLbl.style.whiteSpace = 'nowrap';
        }
        if (speedLbl) {
            speedLbl.textContent = 'Tăng tốc';
            speedLbl.style.width = '106px';
            speedLbl.style.left = '86px';
            speedLbl.style.justifyContent = 'center';
            speedLbl.style.whiteSpace = 'nowrap';
        }
        if (speedIcon) setNodeTex(speedIcon, `${ICON_ITEM}8002.png`);
        if (speedCostTxt) {
            speedCostTxt.style.width = '40px';
            speedCostTxt.style.left = '46px';
            speedCostTxt.style.justifyContent = 'center';
            speedCostTxt.style.whiteSpace = 'nowrap';
        }

        const isIdle = m.status === 'IDLE';
        const isProg = m.status === 'IN_PROGRESS';
        const isDone = m.status === 'COMPLETED';

        if (costPanel) costPanel.classList.toggle('hvu-hide', !isIdle);
        if (offBg) offBg.classList.toggle('hvu-hide', !isProg);
        if (btnTake) btnTake.classList.toggle('hvu-hide', !isIdle);
        if (btnSpeed) btnSpeed.classList.toggle('hvu-hide', !isProg);
        if (btnGet) {
            btnGet.classList.toggle('hvu-hide', !isDone);
            ensureRedDot(btnGet, isDone);
        }

        if (isProg) {
            const rem = Math.max(0, Math.ceil((Number(m.finishAtEpochMs || 0) - Date.now()) / 1000));
            const total = Math.max(1, Number(m.durationSeconds || Number(m.lastHours || 2) * 60));
            const pct = Math.max(0, Math.min(100, ((total - rem) / total) * 100));
            if (offBar) offBar.style.width = `${pct}%`;
            if (offTxt) offTxt.textContent = fmtTimerFull(rem);
            const dynCost = computeSpeedUpGemCost(rem);
            if (speedCostTxt) speedCostTxt.textContent = String(dynCost);
        }

        if (btnTake) {
            btnTake.onclick = (ev) => {
                ev.stopPropagation();
                if (riskVal < Number(m.costAmount || 0)) {
                    showToast('Điểm Lịch Luyện không đủ', true);
                    return;
                }
                openDispatchModal(m);
            };
        }

        if (btnSpeed) {
            btnSpeed.onclick = (ev) => {
                ev.stopPropagation();
                const remNow = Math.max(0, Math.ceil((Number(m.finishAtEpochMs || 0) - Date.now()) / 1000));
                const dynCost = computeSpeedUpGemCost(remNow);
                withActionLock(async () => {
                    try {
                        if (dynCost > 0 && gems < dynCost) {
                            showToast(`Không đủ Kim Cương (cần ${dynCost} KC để tăng tốc).`, true);
                            return;
                        }
                        const ok = await openComicConfirmModal({
                            title: 'Tăng Tốc Lịch Luyện',
                            desc: dynCost > 0
                                ? `Dùng ${fmt(dynCost)} Kim Cương để hoàn thành ngay nhiệm vụ "${m.name}"?`
                                : `Hoàn thành miễn phí nhiệm vụ "${m.name}" ngay bây giờ?`,
                            confirmLabel: 'Tăng tốc',
                            cancelLabel: 'Hủy',
                        });
                        if (!ok) return;
                        const res = await GameApi.speedUpOriginalRisks(m.slotId);
                        overview = res.overview;
                        showToast(res.message || 'Đã tăng tốc hoàn thành!');
                        renderRisks();
                        refreshState().catch(() => {});
                        window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                    } catch (err) {
                        showToast(err?.message || 'Tăng tốc thất bại', true);
                    }
                });
            };
        }

        if (btnGet) {
            btnGet.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        const res = await GameApi.claimOriginalRisks(m.slotId);
                        overview = res.overview;
                        renderRisks();
                        refreshState().catch(() => {});
                        window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
                        window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                        if (res.rewards && res.rewards.length > 0) {
                            await openRewardModal({
                                title: 'NHẬN THƯỞNG',
                                subtitle: m.name,
                                items: res.rewards.map(r => ({
                                    icon: `${ICON_ITEM}${r.icon || r.itemId}.png`,
                                    quality: r.quality || 2,
                                    count: fmtCompact(r.count),
                                    name: r.name,
                                })),
                            });
                        } else {
                            showToast(res.message || 'Đã nhận thưởng!');
                        }
                    } catch (err) {
                        showToast(err?.message || 'Nhận thưởng thất bại', true);
                    }
                });
            };
        }

        list.appendChild(row);
    }
}

function tickCountdowns() {
    if (!activeUi || !overview) return;
    const list = activeUi.el('ListView_chapter_reward');
    if (!list) return;
    let needsSync = false;
    const now = Date.now();
    for (const row of list.children) {
        if (row.dataset.status !== 'IN_PROGRESS') continue;
        const finishAt = Number(row.dataset.finishAt || 0);
        const total = Math.max(1, Number(row.dataset.durationSec || 120));
        const rem = Math.max(0, Math.ceil((finishAt - now) / 1000));
        const pct = Math.max(0, Math.min(100, ((total - rem) / total) * 100));
        const bar = row.querySelector('[data-n="Image_offline_bg"] .hvu-bar');
        const txt = row.querySelector('[data-n="Text_offline_time"]');
        const costEl = row.querySelector('[data-n="Button_speed"] [data-n="Text_cost_num"]');
        if (bar) bar.style.width = `${pct}%`;
        if (txt) txt.textContent = fmtTimerFull(rem);
        if (costEl) costEl.textContent = String(computeSpeedUpGemCost(rem));
        if (rem <= 0) needsSync = true;
    }
    if (needsSync && !refreshingTick) {
        refreshingTick = true;
        GameApi.getOriginalRisks().then((data) => {
            overview = data;
            renderRisks();
        }).catch(() => {}).finally(() => {
            refreshingTick = false;
        });
    }
}

/** Ô nhiệm vụ đầu tiên mà Anh Hùng hiện có đủ điều kiện phái đi (dùng cho dẫn đường tân thủ); 0 = chưa có ô nào. */
export async function findDispatchableSlot() {
    const [ov, heroes] = await Promise.all([GameApi.getOriginalRisks(), loadOwnedCanonicalHeroes()]);
    const busy = new Set((ov.busyHeroInstanceIds || []).map(Number));
    const hit = (ov.missions || []).find(m => m.status === 'IDLE' && autoPickHeroes(m, heroes, busy));
    return Number(hit?.slotId || 0);
}

export async function openRisks() {
    closeRisks();

    let data;
    try {
        data = await GameApi.getOriginalRisks();
    } catch (e) {
        showToast('Không tải được Phái Cử: ' + e.message, true);
        return;
    }
    overview = data;

    const ui = await openHvbvScreen('UIRisks', {
        touchClose: true,
        onClose: () => {
            if (tickerId) {
                clearInterval(tickerId);
                tickerId = null;
            }
            if (activeUi === ui) activeUi = null;
        },
    });
    activeUi = ui;
    centerNode(ui, 'Panel_aciton');

    // Ẩn & làm sạch text Hán mặc định trên template ngoài màn hình
    const tplRow = ui.el('Panel_get_item');
    if (tplRow) {
        tplRow.classList.add('hvu-hide');
        const tplName = tplRow.querySelector('[data-n="Text_mission_name"]');
        if (tplName) tplName.textContent = '';
    }
    ui.hide('Panel_goods');

    // Chỉnh nhãn nút Đặc quyền (tránh cắt chữ)
    const privBtnTxt = ui.el('Text_privilege');
    if (privBtnTxt) {
        privBtnTxt.textContent = 'Đặc quyền';
        privBtnTxt.style.width = '104px';
        privBtnTxt.style.left = '-10px';
        privBtnTxt.style.justifyContent = 'center';
        privBtnTxt.style.whiteSpace = 'nowrap';
        privBtnTxt.style.fontSize = '16px';
    }

    // Chỉnh Panel_privilege_tips (sửa lỗi chiều cao 128000 trong CSB & parse màu #C(...) sạch sẽ)
    const privPanel = ui.el('Panel_privilege_tips');
    if (privPanel) {
        privPanel.classList.add('hvu-hide');
        privPanel.style.height = '1280px';
        privPanel.style.zIndex = '45';
        const t1 = ui.el('Text_privilege_title_1');
        const t2 = ui.el('Text_privilege_title_2');
        const d1 = ui.el('Text_privilege_des_1');
        const d2 = ui.el('Text_privilege_des_2');
        if (t1) {
            t1.textContent = 'Hiệu ứng Lịch Luyện Cao Cấp';
            t1.style.width = '230px';
            t1.style.whiteSpace = 'nowrap';
            t1.style.justifyContent = 'flex-start';
        }
        if (t2) {
            t2.textContent = 'Hiệu ứng Lịch Luyện Hào Hoa';
            t2.style.width = '230px';
            t2.style.whiteSpace = 'nowrap';
            t2.style.justifyContent = 'flex-start';
        }
        if (d1) {
            d1.innerHTML = parseRichColor(PRIV_DESC_1);
            d1.style.display = 'block';
            d1.style.width = '332px';
            d1.style.fontSize = '15px';
            d1.style.whiteSpace = 'normal';
            d1.style.lineHeight = '1.25';
            d1.style.textAlign = 'left';
            d1.style.textShadow = 'none';
        }
        if (d2) {
            d2.innerHTML = parseRichColor(PRIV_DESC_2);
            d2.style.display = 'block';
            d2.style.width = '332px';
            d2.style.fontSize = '15px';
            d2.style.whiteSpace = 'normal';
            d2.style.lineHeight = '1.25';
            d2.style.textAlign = 'left';
            d2.style.textShadow = 'none';
        }
        for (const id of ['Text_activate_1', 'Text_not_active_1', 'Text_activate_2', 'Text_not_active_2']) {
            const el = ui.el(id);
            if (el) {
                el.style.width = '120px';
                el.style.left = `${475 - 120}px`;
                el.style.justifyContent = 'flex-end';
                el.style.whiteSpace = 'nowrap';
                el.style.textShadow = 'none';
            }
        }
        privPanel.onclick = (ev) => {
            ev.stopPropagation();
            privPanel.classList.add('hvu-hide');
        };
    }

    // Chỉnh nhãn "Chạm chỗ trống để đóng" & vùng đóng chuẩn CSB
    ui.click('Panel_guide_close', () => closeRisks());
    ui.click('Image_111', () => closeRisks());

    ['Text_not_active_1', 'Text_not_active_2'].forEach((n) => {
        const el = ui.el(n);
        if (!el) return;
        el.textContent = 'Kích hoạt';
        el.style.color = '#c2410c';
        el.style.textDecoration = 'underline';
        ui.click(el, () => openPrivileges(() => GameApi.getOriginalRisks().then((d) => { overview = d; if (activeUi) renderRisks(); }).catch(() => {})));
    });

    ui.click('Button_privilege', () => {
        if (!privPanel) return;
        privPanel.classList.toggle('hvu-hide');
    });

    ui.click('Button_tips', () => {
        openRuleModal({
            title: 'Lịch Luyện',
            sections: RISKS_RULE_SECTIONS,
        }).catch(err => showToast(err.message || 'Không mở được Quy tắc', true));
    });

    const doRefresh = () => withActionLock(async () => {
        try {
            const freeLeft = Number(overview?.freeRefreshLeft || 0);
            const tickets = Number(overview?.refreshTicketCount || 0);
            const gemCost = Number(overview?.refreshGemCost || 30);
            const gems = Number(overview?.gems || 0);

            // Cảnh báo nếu đang có nhiệm vụ Tím (Quality >= 3) chưa nhận chuẩn UIRisks.lua:577-599
            const hasHighIdle = (overview?.missions || []).some(
                m => m.status === 'IDLE' && Number(m.quality || 0) >= 3
            );
            if (hasHighIdle) {
                const ok = await openComicConfirmModal({
                    title: 'Xác Nhận Làm Mới',
                    desc: 'Chưa nhận nhiệm vụ Lịch Luyện Tím trở lên, xác nhận tiếp tục làm mới?',
                    confirmLabel: 'Làm mới',
                    cancelLabel: 'Hủy',
                });
                if (!ok) return;
            } else if (freeLeft <= 0 && tickets <= 0) {
                if (gems < gemCost) {
                    showToast(`Không đủ Kim Cương (cần ${gemCost} KC để làm mới).`, true);
                    return;
                }
                const ok = await openComicConfirmModal({
                    title: 'Làm Mới Nhiệm Vụ',
                    desc: `Dùng ${fmt(gemCost)} Kim Cương để làm mới các nhiệm vụ chưa phái cử?`,
                    confirmLabel: 'Làm mới',
                    cancelLabel: 'Hủy',
                });
                if (!ok) return;
            }

            const res = await GameApi.refreshOriginalRisks();
            overview = res.overview;
            showToast(res.message || 'Đã làm mới nhiệm vụ Lịch Luyện!');
            renderRisks();
            refreshState().catch(() => {});
            window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
        } catch (err) {
            showToast(err?.message || 'Làm mới thất bại', true);
        }
    });

    ui.click('Button_refresh', doRefresh);
    ui.click('Button_refresh_cost', doRefresh);

    ui.click('Button_oneclick', () => withActionLock(async () => {
        try {
            if (Number(overview?.claimableCount || 0) <= 0) {
                showToast('Hiện không có thưởng để nhận', true);
                return;
            }
            const res = await GameApi.claimAllOriginalRisks();
            overview = res.overview;
            renderRisks();
            refreshState().catch(() => {});
            window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
            window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
            if (res.rewards && res.rewards.length > 0) {
                await openRewardModal({
                    title: 'NHẬN THƯỞNG',
                    subtitle: res.message || 'Nhận nhanh Lịch Luyện',
                    items: res.rewards.map(r => ({
                        icon: `${ICON_ITEM}${r.icon || r.itemId}.png`,
                        quality: r.quality || 2,
                        count: fmtCompact(r.count),
                        name: r.name,
                    })),
                });
            } else {
                showToast(res.message || 'Đã nhận nhanh nhiệm vụ!');
            }
        } catch (err) {
            showToast(err?.message || 'Nhận nhanh thất bại', true);
        }
    }));

    renderRisks();
    tickerId = setInterval(tickCountdowns, 1000);
}
