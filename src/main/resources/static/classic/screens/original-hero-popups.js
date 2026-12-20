// Classic — Bộ popup CSB gốc 100% của màn Chi Tiết Tướng (UIMyHero):
// UITipsSkill, UIMyHeroAdvance, UIMyHeroRebirth, UIMyHeroUp (Chọn tiêu hao), UIMyHeroStarUP,
// UIMyHeroSkillUp, UIMyHeroSkill (Đồ giám Thiên Phú), UIMyHeroTreasureList, UITipsTreasure,
// UIMyHeroTreasureAdd, UIMyHeroSkin.

import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, qualityFrame, uiTex, wrapUi } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { renderItemIcon, renderRelicIcon, renderTalentIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { talentQuality, talentSkillIconUrl } from './talent.js';
import { openSummon } from './summon.js';
import { openFactionSummon } from './faction-summon.js';
import { openRisks } from './risks.js';
import { hasSkillVoice, playHeroVoice, playLevelUpSfx, playSkillVoice } from '../engine/audio.js';

const ICON = '/classic-game/res/icon/';
// UIMyHero.raceImgs gốc: 1..5 hệ, 6 = bất kỳ, 7 = Hỗn Loạn
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const drawUrl = (modelId) => modelId ? `${ICON}HeroDraw/herodraw_${modelId}.png` : '';
const RELIC_QUALITY = { COMMON: 1, RARE: 2, EPIC: 3, LEGENDARY: 5, PERFECT: 6 };
const RELIC_SLOT_LABEL = { CROWN: 'Vương Miện', PENDANT: 'Mặt Dây', TOME: 'Thư Cổ', CHALICE: 'Chén Thánh' };
const ROMAN = ['', 'I', 'II', 'III', 'IV'];

const POPUP_CSS = `
.hvu-overlay[data-screen="UIMyHeroUp"] .hvu,
.hvu-overlay[data-screen="UIMyHeroStarUP"] .hvu,
.hvu-overlay[data-screen="UIMyHeroAdvance"] .hvu,
.hvu-overlay[data-screen="UIMyHeroRebirth"] .hvu,
.hvu-overlay[data-screen="UIMyHeroSkillUp"] .hvu,
.hvu-overlay[data-screen="UIMyHeroSkill"] .hvu,
.hvu-overlay[data-screen="UIMyHeroTreasureList"] .hvu,
.hvu-overlay[data-screen="UIMyHeroTreasureAdd"] .hvu,
.hvu-overlay[data-screen="UITipsTreasure"] .hvu,
.hvu-overlay[data-screen="UITipsSkill"] .hvu,
.hvu-overlay[data-screen="UIMyHeroSkin"] .hvu,
.hvu-overlay[data-screen="UIMyHeroGift"] .hvu,
.hvu-overlay[data-screen="UIMyHeroRune"] .hvu,
.hvu-overlay[data-screen="UIMyHeroEquip"] .hvu,
.hvu-overlay[data-screen="UIGetAway"] .hvu { pointer-events: none; }
.hvu-overlay [data-n="Panel_touch"],
.hvu-overlay .hvu-btn,
.hvu-overlay .hvu-list,
.hvu-overlay .hv-click { pointer-events: auto !important; }
`;

function ensurePopupCss() {
    if (document.getElementById('hv-orig-popups-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-orig-popups-css';
    st.textContent = POPUP_CSS;
    document.head.appendChild(st);
}

function relicCell(r) {
    const iconUrl = r?.originalIconId ? `${ICON}Item/item_${r.originalIconId}.png` : '';
    return itemCell({
        icon: iconUrl || undefined,
        iconHtml: iconUrl ? undefined : renderRelicIcon(r.slotType, r.setType, r.grade, 100),
        quality: RELIC_QUALITY[r.grade] || 1,
        lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
        count: '★'.repeat(Math.max(1, r.stars || 1)),
    });
}

// =====================================================================
// 1. UITipsSkill — Xem chi tiết kỹ năng gốc chuẩn UITipsSkill.lua (+ TAB_EffectShow)
// =====================================================================
let effectShowCachePromise = null;
function loadOriginalEffectShow() {
    if (!effectShowCachePromise) {
        effectShowCachePromise = fetch('/classic/data/original-effect-show.json', { cache: 'no-cache' })
            .then(r => (r.ok ? r.json() : { byId: {}, byName: {} }))
            .catch(() => ({ byId: {}, byName: {} }));
    }
    return effectShowCachePromise;
}

export async function openNativeSkillTips(skill, skillLevel, skillRow) {
    ensurePopupCss();
    const [ui, effectShowData] = await Promise.all([
        openHvbvScreen('UITipsSkill'),
        loadOriginalEffectShow(),
    ]);
    // Ẩn toàn bộ khối template thừa ngoài màn hình (tránh rò rỉ text mẫu tiếng Trung)
    [
        'Text_reson', 'Image_seal', 'Panel_account_0_0', 'Panel_wish_des',
        'Panel_seal_des', 'Panel_suits', 'Panel_suits_1', 'Panel_suits_att', 'Text_account',
    ].forEach(n => ui.all(n).forEach(el => ui.hide(el)));

    const vals = skillRow?.values || [];
    const name = vals[18] || skill?.name || 'Kỹ năng';
    const desc = vals[14] || skill?.description || 'Chưa có mô tả.';
    const rawType = Number(vals[5] ?? (skill?.skillType === 'PASSIVE' || skill?.type === 3 ? 3 : 2));
    const isPassive = rawType === 3;
    const hasRoundInfo = vals.length > 10 || skill?.startRound != null || skill?.cooldown != null;
    const startRound = Number(vals[9] ?? skill?.startRound ?? 1);
    const cooldown = Number(vals[10] ?? skill?.cooldown ?? 0);

    const fullTitle = `${name} Lv.${skillLevel || 1}`;
    const nameEl = ui.text('Text_equip_name', fullTitle);
    if (nameEl) {
        nameEl.style.width = '276px';
        nameEl.style.fontSize = fullTitle.length > 24 ? '18px' : '23px';
        nameEl.style.lineHeight = '1.15';
        nameEl.style.whiteSpace = 'normal';
        nameEl.style.wordBreak = 'break-word';
        nameEl.style.color = '#fff4c2';
        nameEl.style.textShadow = '-1.5px 0 #3a1a04,1.5px 0 #3a1a04,0 -1.5px #3a1a04,0 1.5px #3a1a04';
    }
    const typeLbl = ui.text('Text_equip_type', 'Loại:');
    if (typeLbl) {
        typeLbl.style.left = '132px';
        typeLbl.style.width = '64px';
        typeLbl.style.fontSize = '20px';
        typeLbl.style.color = '#5e3c1e';
        typeLbl.style.textShadow = 'none';
    }
    const typeVal = ui.text('Text_type_show', isPassive ? 'Kỹ năng Bị động' : 'Kỹ năng Chủ động');
    if (typeVal) {
        typeVal.style.left = '196px';
        typeVal.style.width = '224px';
        typeVal.style.fontSize = '20px';
        typeVal.style.fontWeight = '700';
        typeVal.style.color = isPassive ? '#1d4ed8' : '#b91c1c';
        typeVal.style.textShadow = 'none';
    }
    const iconUrl = skill?.iconUrl || ((skill?.iconAvailable !== false && skill?.icon) ? `${ICON}Skill/skill_${skill.icon}.png` : '');
    setBg(ui.el('Image_icon'), iconUrl);

    // Tra cứu toàn bộ hiệu ứng trạng thái (TAB_EffectShow) từ u_EffectShow & các từ khóa 【...】 trong mô tả
    const byId = effectShowData?.byId || {};
    const byName = effectShowData?.byName || {};
    const effectEntries = [];
    const seenEffectIds = new Set();
    const pushEffectId = (eid) => {
        const key = String(Number(eid) || 0);
        if (!key || key === '0' || seenEffectIds.has(key)) return;
        const entry = byId[key];
        if (entry) {
            seenEffectIds.add(key);
            effectEntries.push(entry);
        }
    };
    const rawEffectIds = Array.isArray(vals[15]) ? vals[15] : (Array.isArray(skill?.effectShow) ? skill.effectShow : []);
    rawEffectIds.forEach(pushEffectId);
    for (const m of String(desc).matchAll(/[【\[{]([^】\]}]+)[】\]}]/g)) {
        const term = m[1].trim().toLowerCase();
        if (byName[term]) pushEffectId(byName[term]);
    }

    const list = ui.el('ListView_1');
    if (list) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px 16px';
        list.style.overflowY = 'auto';

        const cdBar = document.createElement('div');
        cdBar.className = 'hvu';
        cdBar.style.cssText = 'position:relative;width:368px;padding:7px 12px;border-radius:8px;'
            + 'background:rgba(154,91,19,.12);border:1px solid rgba(154,91,19,.28);'
            + 'font:700 18px/1.3 HVBV-UTM,sans-serif;color:#8a3b00;text-shadow:none;';
        cdBar.textContent = isPassive
            ? 'Kỹ năng Bị động • Tự động kích hoạt (không hồi chiêu)'
            : (hasRoundInfo
                ? `Ra chiêu đầu: Hiệp ${Math.max(1, startRound)} • Hồi chiêu: ${Math.max(0, cooldown)} hiệp`
                : 'Kỹ năng Chủ động • Kích hoạt theo chu kỳ chiến đấu');
        list.appendChild(cdBar);

        const skillVoiceId = Number(vals[0] || skill?.skillId || skill?.id || 0);
        if (skillVoiceId > 0) {
            hasSkillVoice(skillVoiceId).then((ok) => {
                if (!ok || !list.isConnected) return;
                const btn = document.createElement('button');
                btn.type = 'button';
                btn.className = 'hvu hvu-btn';
                btn.style.cssText = 'position:relative;align-self:flex-start;padding:6px 14px;border-radius:8px;cursor:pointer;pointer-events:auto;'
                    + 'background:linear-gradient(180deg,#fff3cc,#f4c76b);border:1.5px solid #9a5b13;'
                    + 'font:700 17px/1.2 HVBV-UTM,sans-serif;color:#5a2800;text-shadow:none;box-shadow:0 2px 4px rgba(0,0,0,.18);';
                btn.textContent = 'Nghe thoại tung chiêu';
                btn.addEventListener('click', (ev) => {
                    ev.stopPropagation();
                    playSkillVoice(skillVoiceId);
                });
                cdBar.insertAdjacentElement('afterend', btn);
            });
        }

        const descBox = document.createElement('div');
        descBox.className = 'hvu';
        descBox.style.cssText = 'position:relative;width:368px;padding:4px 8px 6px;'
            + 'font:600 20px/1.42 HVBV-UTM,sans-serif;color:#3b220b;text-shadow:none;white-space:pre-wrap;word-break:break-word;';
        // Tô nổi bật các từ khóa hiệu ứng 【...】 / {...} đúng phong cách UITipsSkill bản gốc
        const safeHtml = escapeHtml(desc).replace(/[【\[{]([^】\]}]+)[】\]}]/g, '<strong style="color:#b45309">【$1】</strong>');
        descBox.innerHTML = safeHtml;
        list.appendChild(descBox);

        if (effectEntries.length) {
            const divider = document.createElement('div');
            divider.className = 'hvu';
            divider.style.cssText = 'position:relative;width:368px;height:1px;background:rgba(130,86,42,.28);margin:2px 0;';
            list.appendChild(divider);

            effectEntries.forEach(ef => {
                const card = document.createElement('div');
                card.className = 'hvu';
                const isControl = /khống chế/i.test(ef.type || '');
                const isDot = /rơi hp/i.test(ef.type || '');
                const accent = isControl ? '#dc2626' : isDot ? '#ea580c' : '#2563eb';
                card.style.cssText = 'position:relative;width:368px;padding:8px 10px;border-radius:8px;'
                    + 'background:rgba(255,248,232,.86);border:1px solid rgba(146,102,52,.32);'
                    + 'border-left:4px solid ' + accent + ';text-shadow:none;';
                card.innerHTML = `<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:3px">`
                    + `<strong style="font:800 18px HVBV-UTM,sans-serif;color:${accent}">【${escapeHtml(ef.name)}】</strong>`
                    + (ef.type ? `<span style="font:700 13px HVBV-UTM,sans-serif;padding:2px 7px;border-radius:6px;background:rgba(0,0,0,.08);color:#5c4028">${escapeHtml(ef.type)}</span>` : '')
                    + `</div>`
                    + `<div style="font:600 17px/1.35 HVBV-UTM,sans-serif;color:#4a3320;white-space:pre-wrap">${escapeHtml(ef.desc)}</div>`;
                list.appendChild(card);
            });
        }
    }
}

// =====================================================================
// 2. UIMyHeroAdvance — Popup Đột phá gốc (Tab Dưỡng)
// =====================================================================
export async function openNativeAdvancePopup(instanceId, hero, progression, onAdvanced) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroAdvance');
    const p = state.data?.profile || {};
    const curBrk = Number(progression?.currentBreakthrough || 0);
    const curMaxLv = Number(progression?.maxLevel || 30);
    const req = progression?.currentBreakthroughData?.requiredItems || [];
    const stones = req.filter(x => Array.isArray(x) && Number(x[0]) === 1001).reduce((s, x) => s + Number(x[1] || 0), 0);
    const gold = req.filter(x => Array.isArray(x) && Number(x[0]) === 8001).reduce((s, x) => s + Number(x[1] || 0), 0);
    const cs = progression?.computedStats;

    const list = ui.el('ListView_att');
    const tpl = ui.el('Panel_attribute');
    if (list && tpl) {
        list.innerHTML = '';
        const rows = [
            ['Giới hạn cấp:', curMaxLv, Math.min(Number(progression?.starModel?.maxLevel || 250), curMaxLv + 20), 2],
            ['Bậc đột phá:', curBrk, curBrk + 1, 3],
            ...(cs ? [['HP hiện tại:', fmt(cs.hp), 'Tăng mạnh', 2], ['Công hiện tại:', fmt(cs.atk), 'Tăng mạnh', 3]] : []),
        ];
        rows.forEach(([label, nowV, nextV, ic]) => {
            const r = tpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.left = ''; r.style.bottom = '';
            const q = (n) => r.querySelector(`[data-n="${n}"]`);
            setBg(q('Image_attribute_icon'), uiTex(`icon_uiattribute_attribute_${ic}.png`));
            if (q('Text_attribute_name')) q('Text_attribute_name').textContent = label;
            if (q('Text_attribute_num_now')) q('Text_attribute_num_now').textContent = String(nowV);
            if (q('Text_attribute_num_next')) q('Text_attribute_num_next').textContent = String(nextV);
            list.appendChild(r);
        });
        tpl.classList.add('hvu-hide');
    }

    ui.hide('Panel_lock_skill');
    ui.hide('Panel_line');
    ui.text('Text_no_lock', 'Tăng giới hạn cấp & hệ số HP/Công theo bậc đột phá');
    const icG = ui.el('Image_coin'); if (icG) { icG.style.backgroundImage = ''; icG.innerHTML = packIcon('cur:GOLD', 52) || ''; }
    const icS = ui.el('Image_item'); if (icS) { icS.style.backgroundImage = ''; icS.innerHTML = packIcon('cur:STONES', 52) || ''; }
    ui.text('Text_coin_num', `${fmtCompact(p.gold)}/${fmtCompact(gold)}`);
    ui.text('Text_item_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(stones)}`);
    ui.text('Text_advance', 'Đột phá');

    ui.click('Button_advance', () => withActionLock(async () => {
        try {
            const updated = await GameApi.breakthroughOriginalHeroInstance(instanceId);
            playLevelUpSfx(true);
            playHeroVoice(hero);
            showToast(`Đột phá ${hero.originalName || hero.name} lên bậc ${updated.currentBreakthrough} thành công!`);
            ui.close();
            await refreshState();
            if (onAdvanced) await onAdvanced(updated);
        } catch (err) {
            showToast(err.message || 'Không đủ tài nguyên để đột phá', true);
        }
    }));
}

// =====================================================================
// 3. UIMyHeroRebirth — Popup Tái Sinh gốc
// =====================================================================
export async function openNativeRebirthPopup(instanceId, hero, progression, onReset) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroRebirth');
    ui.hide('Panel_line');
    const heroName = hero.originalName || hero.name || 'Tướng';
    const desEl = ui.text('Text_des', `Tái sinh ${heroName} về Cấp 1 — hoàn trả 100% Vàng, EXP Tướng và Đá Tiến Bậc; tự động tháo trang bị về túi.`);
    if (desEl) { desEl.style.color = '#4a280a'; desEl.style.textShadow = 'none'; }
    const remEl = ui.text('Text_remain', `Cấp hiện tại: Lv.${progression?.currentLevel || 1} • Bậc ${progression?.currentBreakthrough || 0}`);
    if (remEl) { remEl.style.color = '#6e3a10'; remEl.style.textShadow = 'none'; remEl.style.left = '240px'; }
    ui.text('Text_cost', 'Chi phí tái sinh:');
    ui.text('Text_frequency', 'Miễn phí');
    ui.text('Text_rebirth', 'Tái sinh');

    const list = ui.el('ListView_hero');
    const tpl = ui.el('Panel_shards');
    if (list) {
        list.innerHTML = '';
        list.style.gap = '14px';
        list.style.justifyContent = 'center';
        [['cur:GOLD', '100% Vàng'], ['cur:EXP', '100% EXP'], ['cur:STONES', '100% Đá']].forEach(([key, lbl]) => {
            const c = itemCell({ iconHtml: packIcon(key, 86), quality: 4, count: '' });
            c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
            c.title = lbl;
            list.appendChild(c);
        });
    }
    if (tpl) tpl.classList.add('hvu-hide');

    ui.click('Button_rebirth', () => withActionLock(async () => {
        try {
            const res = await GameApi.resetOriginalHero(instanceId);
            showToast(res.message);
            ui.close();
            await refreshState();
            if (onReset) await onReset();
            await showRewardPopup(res, { title: 'HOÀN TRẢ TÁI SINH', subtitle: res.message || '' });
        } catch (err) {
            showToast(err.message || 'Không thể tái sinh tướng này', true);
        }
    }));
}

// =====================================================================
// 4. UIMyHeroUp — Popup "Chọn tiêu hao" gốc (Thức Tỉnh)
// =====================================================================
export async function openNativeFodderPicker(req, eligible, pickedSet, onConfirm, opts = {}) {
    // Bám UIMyHeroUp (initDatas / touchHero / checkHeroLockSelect / oneKeyCall / sure) của Học Viện Bá Vương.
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroUp');
    const heroLayout = await loadLayout('ItemHero').catch(() => null);
    const local = new Set(pickedSet);
    const list = ui.el('ListView_hero');
    const tpl = ui.el('Panel_shards');
    if (tpl) tpl.classList.add('hvu-hide');
    const raceSlot = req.matchKind === 'SAME_RACE' || req.matchKind === 'ANY_RACE';
    const unloadConfirmed = new Set();

    const desEl = ui.text('Text_des', 'Anh Hùng bị tiêu hao, hoàn trả 100% Vàng, Exp, Đá Tăng Bậc đã đầu tư');
    if (desEl) {
        desEl.classList.add('hvu-wrap');
        desEl.style.left = '66px';
        desEl.style.width = '588px';
        desEl.style.height = 'auto';
        desEl.style.fontSize = '16px';
        desEl.style.justifyContent = 'center';
        desEl.style.textAlign = 'center';
        desEl.style.lineHeight = '1.25';
    }
    ui.text('Text_choose', 'Chọn');
    ui.text('Text_onekey', 'Chọn thông minh');
    const des0El = ui.text('Text_des_0', 'Chọn thông minh sẽ giữ lại tối đa 3 Anh Hùng cùng tên');
    if (des0El) {
        des0El.classList.add('hvu-wrap');
        des0El.style.left = '66px';
        des0El.style.width = '588px';
        des0El.style.height = 'auto';
        des0El.style.fontSize = '15px';
        des0El.style.justifyContent = 'center';
        des0El.style.textAlign = 'center';
    }

    // Chọn thông minh chỉ mở cho ô cùng hệ 4★ khi có ≥ 17 tướng 4★ hệ đó (TAB_GlobleValue 10157..10161)
    const all = opts.allCandidates || [];
    const race4 = all.filter(c => Number(c.race) === Number(req.targetValue) && c.stars === 4).length + 0;
    const oneKeyOn = req.requiredStars === 4 && req.matchKind === 'SAME_RACE' && race4 >= 17;
    ui.show('Button_one_key', oneKeyOn);
    ui.show('Text_des_0', oneKeyOn);
    // Chuẩn UIMyHeroUp.lua:43-48: ẩn Chọn thông minh thì căn giữa nút Chọn vào tâm 360px
    const chooseBtn = ui.el('Button_choose');
    if (chooseBtn && !oneKeyOn) {
        const bw = parseFloat(chooseBtn.style.width) || 190;
        chooseBtn.style.left = `${Math.round(360 - bw / 2)}px`;
    }

    const selectOrToggle = (c) => {
        if (local.has(c.instanceId)) { local.delete(c.instanceId); redraw(); return; }
        if (local.size >= req.count) { showToast('Đã chọn đủ'); return; }
        local.add(c.instanceId);
        redraw();
    };

    const onTap = async (c) => {
        if (c.locked) { showToast('Anh Hùng này đã khóa', true); return; }
        const selecting = !local.has(c.instanceId);
        if (selecting && raceSlot && c.coreHero) {
            const ok = await openComicConfirmModal({
                title: 'Xác nhận', desc: 'Xác nhận dùng Anh Hùng Trung Tâm làm vật liệu dưỡng?',
                confirmLabel: 'Xác nhận', confirmTone: 'yellow',
            });
            if (!ok) return;
        }
        if (selecting && (c.deployed || c.inResonance) && !unloadConfirmed.has(c.instanceId)) {
            const where = c.deployed ? 'đang ra trận trong đội hình' : 'đang ở ô Cộng Hưởng';
            const ok = await openComicConfirmModal({
                title: 'Gỡ Anh Hùng',
                desc: `${c.name} ${where}. Gỡ xuống để làm vật liệu Thức Tỉnh?`,
                confirmLabel: 'Gỡ xuống', confirmTone: 'yellow',
            });
            if (!ok) return;
            unloadConfirmed.add(c.instanceId);
        }
        selectOrToggle(c);
    };

    const redraw = () => {
        ui.text('Text_select_num', `Đã chọn: ${local.size}/${req.count}`);
        if (!list || !tpl) return;
        list.innerHTML = '';
        list.style.gap = '12px';
        list.style.padding = '8px';
        if (!eligible.length) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:100%;height:100px;justify-content:center;font-size:22px;color:#7a6242';
            empty.textContent = 'Chưa có Anh Hùng phù hợp';
            list.appendChild(empty);
        }
        eligible.forEach(c => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.classList.add('hv-click');
            row.style.position = 'relative';
            row.style.left = ''; row.style.bottom = '';
            const holder = row.querySelector('[data-n="Panel_heroitem"]');
            const addBg = row.querySelector('[data-n="Image_addbg"]');
            if (addBg) addBg.classList.add('hvu-hide');
            const nm = row.querySelector('[data-n="Text_heroname"]');
            if (nm) {
                nm.textContent = c.name;
                nm.style.display = 'block';
                nm.style.left = '0px';
                nm.style.width = '96px';
                nm.style.textAlign = 'center';
                nm.style.fontSize = '14px';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
                nm.style.whiteSpace = 'nowrap';
            }
            const on = local.has(c.instanceId);
            // ItemHero gốc: truyền đúng size 96 vừa khít Panel_shards (96×124), không tràn che tên
            const cell = heroLayout
                ? heroItemCell(heroLayout, {
                    size: 96,
                    icon: c.icon || headUrl(c.modelId),
                    quality: c.quality ?? (c.stars >= 6 ? 5 : 4),
                    raceTex: c.isItem ? (RACE_TEX[c.race] || null) : RACE_TEX[c.race],
                    level: c.isItem ? null : c.level,
                    stars: c.stars,
                    locked: !c.isItem && (c.locked || c.deployed || c.inResonance),
                    selected: on,
                })
                : itemCell({ size: 96, icon: c.icon || headUrl(c.modelId), quality: c.quality ?? 4, lv: c.level || undefined, count: `${c.stars}★` });
            if (c.inResonance) {
                const lvEl = cell.querySelector('[data-n="Text_lv"]');
                if (lvEl) lvEl.style.color = '#38bdf8';
            }
            cell.style.left = '0px'; cell.style.top = '0px';
            mountItem(holder, cell);
            row.onclick = (ev) => { ev.stopPropagation(); onTap(c); };
            list.appendChild(row);
        });

        // UIMyHeroUp._type=2: ô dấu cộng cuối danh sách mở UIGetAway theo configid của bản thể.
        const sourceRow = tpl.cloneNode(true);
        sourceRow.classList.remove('hvu-hide');
        sourceRow.style.position = 'relative';
        sourceRow.style.left = ''; sourceRow.style.bottom = '';
        const sourceBg = sourceRow.querySelector('[data-n="Image_addbg"]');
        if (sourceBg) sourceBg.classList.remove('hvu-hide');
        const sourceName = sourceRow.querySelector('[data-n="Text_heroname"]');
        if (sourceName) sourceName.textContent = 'Nguồn nhận';
        const sourceButton = sourceRow.querySelector('[data-n="Button_add"]');
        if (sourceButton) {
            sourceButton.classList.remove('hvu-hide');
            sourceButton.addEventListener('click', event => {
                event.stopPropagation();
                openNativeHeroAcquisitionSources(opts.sourceHeroId || req.targetValue);
            });
        }
        sourceRow.onclick = event => {
            event.stopPropagation();
            openNativeHeroAcquisitionSources(opts.sourceHeroId || req.targetValue);
        };
        list.appendChild(sourceRow);
    };

    // oneKeyCall: giữ lại 3 tướng cùng tên (TAB_GlobleValue 10129), bỏ qua tướng ra trận / cộng hưởng / khóa
    ui.click('Button_one_key', () => {
        const keep = new Map();
        for (const c of eligible) {
            if (local.size >= req.count) break;
            if (c.isItem || local.has(c.instanceId) || c.locked) continue;
            const n = keep.get(c.originalHeroId) || 0;
            if (n < 3) { keep.set(c.originalHeroId, n + 1); continue; }
            if (c.deployed || c.inResonance) continue;
            local.add(c.instanceId);
        }
        if (local.size < req.count) showToast('Chọn thông minh sẽ giữ lại tối đa 3 Anh Hùng cùng tên, hãy chọn Anh Hùng để đặt vào');
        redraw();
    });

    ui.click('Button_choose', () => {
        pickedSet.clear();
        local.forEach(id => pickedSet.add(id));
        ui.close();
        if (onConfirm) onConfirm();
    });

    redraw();
}

// UIGetAway: nguồn nhận vật phẩm dùng 100% bố cục CSB gốc UIGetAway.json và mapping u_SourceID từ TAB_Item/TAB_Source.
export async function openNativeHeroAcquisitionSources(originalHeroId) {
    let catalog;
    try {
        const response = await fetch('/classic/data/original-hero-getaway.json', { credentials: 'same-origin' });
        if (!response.ok) throw new Error(`Không tải được dữ liệu nguồn nhận tướng (${response.status})`);
        catalog = await response.json();
    } catch (error) {
        showToast(error.message || 'Không tải được nguồn nhận tướng', true);
        return;
    }
    const hero = (catalog.heroes || []).find(row => Number(row.originalHeroId) === Number(originalHeroId));
    const sources = new Map((catalog.sources || []).map(row => [Number(row.id), row]));
    const entries = (hero?.sourceIds || []).map(id => sources.get(Number(id))).filter(Boolean);
    if (!entries.length) {
        showToast('Anh Hùng này chưa có dữ liệu nguồn nhận trong TAB_Item', true);
        return;
    }

    let ownedCount = 0;
    let modelId = hero?.modelId || `${originalHeroId}1`;
    try {
        const col = await GameApi.getOriginalHeroCollection();
        const found = (col?.heroes || []).find(e => Number(e.originalHeroId) === Number(originalHeroId));
        if (found) {
            ownedCount = (found.instances || []).length;
            if (found.source?.modelId) modelId = found.source.modelId;
        }
    } catch { /* ignore */ }

    ensurePopupCss();
    const ui = await openHvbvScreen('UIGetAway');
    ui.text('Text_title', 'Cách nhận');
    const nm = ui.el('Text_goods_name');
    if (nm) {
        nm.textContent = hero.name || hero.originalName || `Anh Hùng #${originalHeroId}`;
        nm.style.width = '344px';
        nm.style.whiteSpace = 'nowrap';
        nm.style.overflow = 'hidden';
        nm.style.textOverflow = 'ellipsis';
        nm.style.color = '#fff4d2';
    }
    const have = ui.el('Text_have_num');
    if (have) {
        have.textContent = `Có: ${ownedCount}`;
        have.style.left = '122px';
        have.style.width = '140px';
        have.style.justifyContent = 'center';
    }
    mountItem(ui.el('Panel_item'), itemCell({
        icon: headUrl(modelId),
        quality: 5,
        stars: 5,
    }));

    ui.hide('Text_goods_des');
    const desList = ui.el('ListView_des');
    if (desList) {
        desList.innerHTML = '';
        const p = document.createElement('div');
        p.className = 'hvu';
        p.style.cssText = 'position:relative;width:338px;padding:4px 2px;color:#2a406b;'
            + "font:700 18px/1.35 'HVBV-UTM',system-ui,sans-serif;white-space:pre-wrap;text-shadow:none;";
        p.textContent = `Các kênh triệu hồi và quy đổi chính thức của ${hero.name || hero.originalName || 'Anh Hùng'}.`;
        desList.appendChild(p);
    }

    const rowTpl = ui.el('Panel_away_item');
    if (rowTpl) rowTpl.classList.add('hvu-hide');
    const list = ui.el('ListView_get_away');
    if (list && rowTpl) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';
        list.style.padding = '4px 0';

        entries.forEach((source) => {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '0px';
            row.style.bottom = '0px';
            row.style.width = '472px';
            row.style.height = '100px';
            const q = (n) => row.querySelector(`[data-n="${n}"]`);
            setBg(q('Image_func_icon'), source.icon ? `${ICON}UIOpenSystem/open_system_icon_${source.icon}.png` : '');
            const rName = q('Text_name');
            if (rName) {
                rName.textContent = source.name || '';
                rName.style.width = '226px';
                rName.style.whiteSpace = 'nowrap';
                rName.style.overflow = 'hidden';
                rName.style.textOverflow = 'ellipsis';
                rName.style.textShadow = 'none';
            }
            const rDes = q('Text_des');
            if (rDes) {
                rDes.textContent = source.description || '';
                rDes.style.width = '226px';
                rDes.style.whiteSpace = 'pre-wrap';
                rDes.style.fontSize = '16px';
                rDes.style.lineHeight = '1.2';
                rDes.style.textShadow = 'none';
            }
            const rec = q('Image_2');
            if (rec) rec.classList.toggle('hvu-hide', Number(source.recommend || 0) !== 1);

            const goBtn = q('Button_go');
            const goTxt = q('Text_go');
            if (goTxt) {
                goTxt.textContent = 'Đi tới';
                goTxt.style.left = '4px';
                goTxt.style.bottom = '0px';
                goTxt.style.width = '98px';
                goTxt.style.height = '62px';
                goTxt.style.justifyContent = 'center';
                goTxt.style.alignItems = 'center';
                goTxt.style.fontSize = '22px';
            }
            if (goBtn) {
                goBtn.classList.add('hv-click');
                goBtn.onclick = async (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    if (Number(source.id) === 6) await openSummon();
                    else if (Number(source.id) === 7) await openFactionSummon('call');
                    else if (Number(source.id) === 148) await openFactionSummon('exchange');
                    else await openRisks();
                };
            }
            list.appendChild(row);
        });
    }
    ui.click('Image_1', () => ui.close());
}

// =====================================================================
// 5. UIMyHeroStarUP — Popup Chúc mừng Thức Tỉnh thành công gốc
// =====================================================================
export async function openNativeStarUpResult(hero, beforeStars, afterStars, beforeProg, afterProg, skillUps = []) {
    // Bám UIMyHeroStarUP.lua: Spine uieffect_10, 2 ô ItemHero (96×96), lực chiến, 4 thuộc tính TAB_Attribute 18–21, kỹ năng tăng.
    ensurePopupCss();
    let fxOverlay = null;
    const ui = await openHvbvScreen('UIMyHeroStarUP', {
        onClose: () => { if (fxOverlay) { fxOverlay.dispose(); fxOverlay = null; } },
    });
    playLevelUpSfx(true);
    playHeroVoice(hero);
    // Chuẩn UIMyHeroStarUP.lua:11-15: hiệu ứng Spine tiêu đề uieffect_10 trên Panel_starup_effect
    const fxHost = ui.el('Panel_starup_effect');
    if (fxHost) {
        try {
            fxOverlay = createUiSpineOverlay(ui.root, 20);
            fxOverlay?.play(10, 360, 875, { anim: 'animation', scale: 1.0, loop: false });
        } catch { /* fallback */ }
    }
    const heroLayout = await loadLayout('ItemHero').catch(() => null);
    const mk = (prog, stars) => {
        const sm = prog?.starModel;
        const icon = headUrl(hero.selectedModelId || (sm?.iconId ? String(sm.iconId) : hero.modelId));
        return heroLayout
            ? heroItemCell(heroLayout, { size: 96, icon, quality: sm?.quality ?? (stars >= 6 ? 5 : 4), raceTex: RACE_TEX[hero.race], level: prog?.currentLevel, stars })
            : itemCell({ size: 96, icon, quality: sm?.quality ?? 4, count: `${stars}★` });
    };
    mountItem(ui.el('Panel_hero_now'), mk(beforeProg, beforeStars));
    mountItem(ui.el('Panel_hero_next'), mk(afterProg, afterStars));

    const bStats = beforeProg?.computedStats;
    const aStats = afterProg?.computedStats;
    ui.text('Text_fight_name', 'Lực chiến:');
    ui.text('Text_fight_now', fmt(bStats?.combatPower || 0));
    ui.text('Text_fight_next', fmt(aStats?.combatPower || 0));

    const list = ui.el('ListView_att');
    const tpl = ui.el('Panel_att');
    if (list && tpl) {
        list.innerHTML = '';
        list.style.height = '156px';
        list.style.overflow = 'visible';
        // attTypes {18,19,20,21}: HP / Công / Thủ / Tốc Độ (TAB_Attribute.Icon 2..5)
        const rows = [
            ['HP', bStats?.hp, aStats?.hp, 2],
            ['Công', bStats?.atk, aStats?.atk, 3],
            ['Thủ', bStats?.def, aStats?.def, 4],
            ['Tốc Độ', bStats?.spd, aStats?.spd, 5],
        ];
        rows.forEach(([label, nowV, nextV, ic]) => {
            const r = tpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.position = 'relative';
            r.style.left = ''; r.style.bottom = '';
            r.style.height = '36px';
            r.style.flex = '0 0 36px';
            const q = (n) => r.querySelector(`[data-n="${n}"]`);
            setBg(q('Image_att_icon'), uiTex(`icon_uiattribute_attribute_${ic}.png`));
            if (q('Text_att')) q('Text_att').textContent = label;
            if (q('Text_att_now')) q('Text_att_now').textContent = fmt(nowV || 0);
            if (q('Text_att_next')) q('Text_att_next').textContent = fmt(nextV || 0);
            list.appendChild(r);
        });
        tpl.classList.add('hvu-hide');
    }

    // Kỹ năng: 0 → "Kỹ năng không đổi"; 4 → Panel_skill_allup (cấp mới); 1 → Panel_skill now → next
    const skills = [...(hero.skills || []), ...(hero.extraSkills || [])];
    const tplSkill = ui.el('Panel_skill_item');
    if (tplSkill) tplSkill.classList.add('hvu-hide');
    const skillCell = (up, lv) => {
        const sk = skills.find(s => Number(s.groupId) === Number(up.skillGroupId)) || skills[up.skillIndex - 1];
        const c = tplSkill ? tplSkill.cloneNode(true) : document.createElement('div');
        c.classList.remove('hvu-hide');
        c.classList.add('hv-click');
        c.style.left = '0px'; c.style.bottom = '0px';
        c.style.pointerEvents = 'auto';
        const q = (n) => c.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_icon'), sk?.icon ? `${ICON}Skill/skill_${sk.icon}.png` : '');
        if (sk?.quality != null) setBg(q('Image_bg'), qualityFrame(sk.quality));
        if (q('Text_lv')) q('Text_lv').textContent = String(lv);
        c.title = sk?.name || '';
        c.onclick = (ev) => {
            ev.stopPropagation();
            if (sk) {
                const row = (sk.levels || []).find(r => Number(r.values?.[4]) === Number(lv)) || (sk.levels || [])[0];
                openNativeSkillTips({
                    name: row?.values?.[18] || sk.name || 'Kỹ năng',
                    level: lv,
                    icon: sk.icon,
                    quality: sk.quality,
                    description: row?.values?.[14] || sk.description || '',
                    active: Number(sk.type || row?.values?.[6] || 1) !== 2,
                });
            }
        };
        return c;
    };
    const ups = skillUps || [];
    ui.hide('Panel_skill'); ui.hide('Panel_skill_allup');
    if (ups.length === 0) {
        ui.show('Text_no_change'); ui.hide('Text_des_2');
        ui.text('Text_no_change', 'Kỹ năng không đổi');
    } else if (ups.length === 4) {
        ui.hide('Text_no_change'); ui.show('Text_des_2'); ui.text('Text_des_2', 'Kỹ năng tăng');
        ui.show('Panel_skill_allup');
        for (let i = 0; i < 4; i++) {
            const p = ui.el(`Panel_skill_up_${i + 1}`);
            if (!p) continue;
            const up = ups[i];
            p.classList.toggle('hvu-hide', !up);
            if (up) { p.innerHTML = ''; p.appendChild(skillCell(up, up.next)); }
        }
    } else {
        ui.hide('Text_no_change'); ui.show('Text_des_2'); ui.text('Text_des_2', 'Kỹ năng tăng');
        ui.show('Panel_skill');
        const pn = ui.el('Panel_skill_now'); const px = ui.el('Panel_skill_next');
        if (pn) { pn.innerHTML = ''; pn.appendChild(skillCell(ups[0], ups[0].now)); }
        if (px) { px.innerHTML = ''; px.appendChild(skillCell(ups[0], ups[0].next)); }
    }
}

// =====================================================================
// 6. UIMyHeroSkillUp — Popup Chi tiết, Thăng Cấp (HERO_LEARN_UP) & Quên (HERO_LEARN_FORGET) chuẩn APK
// =====================================================================
export async function openNativeTalentSkillUp(instanceId, slotState, onDone) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroSkillUp');
    const shardTpl = ui.el('Panel_shards');
    if (shardTpl) shardTpl.classList.add('hvu-hide');
    const sureBtn = ui.el('Button_Sure');
    const closeBtn = ui.el('Button_Close');
    const closeBtnOrigLeft = closeBtn ? closeBtn.style.left : '';

    ui.text('Text_cost_0', 'Kỹ năng thăng cấp');
    ui.text('Text_cost', 'Tiêu hao thăng cấp');
    ui.text('Text_close', 'Quên Kỹ Năng');
    ui.text('Text_sure', 'Thăng Cấp');
    ui.text('Text_skill_full', 'Đã đạt cấp tối đa');
    ui.text('Text_no_item', 'Không');

    let curSlot = slotState;

    const fillSkillPanel = (panelName, code, grade, name, desc) => {
        const box = ui.el(panelName);
        if (!box) return;
        const q = (n) => box.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_skill_bg'), qualityFrame(talentQuality(grade)));
        setBg(q('Image_skill'), talentSkillIconUrl(code, grade));
        const nm = q('Text_skill_name_select');
        if (nm) {
            nm.textContent = `${name || code} ${ROMAN[grade] || ''}`;
            nm.style.color = '#7c2d12';
            nm.style.textShadow = 'none';
            nm.style.fontWeight = '800';
        }
        const ds = q('Text_describe');
        if (ds) {
            ds.textContent = desc || '';
            ds.style.color = '#3b2410';
            ds.style.textShadow = 'none';
            ds.style.whiteSpace = 'normal';
            ds.style.lineHeight = '1.28';
            ds.style.alignItems = 'flex-start';
        }
    };

    const draw = () => {
        if (!curSlot || curSlot.equippedItemId == null) { ui.close(); return; }
        const grade = Number(curSlot.grade || 1);
        const maxGrade = Number(curSlot.maxGrade || 4);
        const isMax = grade >= maxGrade;
        const catEntry = (state.data?.talentCatalog || []).find(c => c.code === curSlot.talentCode);
        const curDesc = curSlot.description
            || (catEntry?.gradeDescriptions || [])[grade - 1]
            || catEntry?.summary
            || '';
        const nextDesc = curSlot.nextGradeDescription
            || (catEntry?.gradeDescriptions || [])[grade]
            || '';

        fillSkillPanel('Panel_now_skill', curSlot.talentCode, grade, curSlot.talentName, curDesc);

        const costList = ui.el('ListView_cost');
        if (costList) {
            costList.innerHTML = '';
            costList.style.display = 'flex';
            costList.style.flexDirection = 'row';
            costList.style.alignItems = 'center';
            costList.style.gap = '24px';
        }

        if (isMax) {
            ui.hide('Panel_next_skill');
            ui.show('Panel_full_skill');
            ui.hide('ListView_cost');
            ui.show('Text_no_item');
            if (sureBtn) ui.hide(sureBtn);
            if (closeBtn) closeBtn.style.left = `${(parseFloat(closeBtnOrigLeft) || 115) + 163}px`;
        } else {
            ui.show('Panel_next_skill');
            ui.hide('Panel_full_skill');
            ui.show('ListView_cost');
            ui.hide('Text_no_item');
            if (sureBtn) ui.show(sureBtn);
            if (closeBtn) closeBtn.style.left = closeBtnOrigLeft;

            fillSkillPanel('Panel_next_skill', curSlot.talentCode, grade + 1, curSlot.talentName, nextDesc);

            // Chuẩn TAB_LearnSkill.u_NeedItem: Chip bậc I (3/5/10) + Mảnh Ấn Ký 8028 (10K/20K) hoặc Đá Tinh Luyện 1057 (100)
            const needChips = Number(curSlot.nextUpgradeChipNeed || (grade === 1 ? 3 : grade === 2 ? 5 : 10));
            const haveChips = Number(curSlot.availableBaseChips ?? 0);
            const matId = Number(curSlot.nextUpgradeMatItemId || (grade === 3 ? 1057 : 8028));
            const matName = curSlot.nextUpgradeMatName || (matId === 1057 ? 'Đá Tinh Luyện' : 'Mảnh Ấn Ký');
            const matNeed = Number(curSlot.nextUpgradeMatNeed || (grade === 1 ? 10000 : grade === 2 ? 20000 : 100));
            const matOwned = Number(curSlot.nextUpgradeMatOwned ?? (matId === 8028 ? (state.data?.profile?.sigilShards || 0) : 0));
            const canUp = Boolean(curSlot.canLearnUpgrade);

            const rows = [
                {
                    cell: itemCell({ iconHtml: renderTalentIcon(curSlot.talentCode, 1, 100), quality: talentQuality(1) }),
                    name: `${curSlot.talentName} I`,
                    num: `${haveChips}/${needChips}`,
                    ok: haveChips >= needChips,
                },
                ...(matNeed > 0 ? [{
                    cell: itemCell({
                        icon: `${ICON}Item/item_${matId}.png`,
                        iconHtml: matId === 8028 ? renderItemIcon('SIGIL_SHARD', 100) : undefined,
                        quality: matId === 1057 ? 5 : 4,
                    }),
                    name: matName,
                    num: `${fmtCompact(matOwned)}/${fmtCompact(matNeed)}`,
                    ok: matOwned >= matNeed,
                }] : []),
            ];

            if (costList && shardTpl) {
                rows.forEach(r => {
                    const sh = shardTpl.cloneNode(true);
                    sh.classList.remove('hvu-hide');
                    sh.style.position = 'relative';
                    sh.style.left = '';
                    sh.style.bottom = '';
                    sh.style.flex = '0 0 248px';
                    mountItem(sh.querySelector('[data-n="Panel_item"]'), r.cell);
                    const nm = sh.querySelector('[data-n="Text_item_name"]');
                    if (nm) {
                        nm.textContent = r.name;
                        nm.style.color = '#4a280a';
                        nm.style.textShadow = 'none';
                        nm.style.width = '146px';
                        nm.style.whiteSpace = 'nowrap';
                        nm.style.overflow = 'hidden';
                        nm.style.textOverflow = 'ellipsis';
                    }
                    const num = sh.querySelector('[data-n="Text_item_num"]');
                    if (num) {
                        num.textContent = r.num;
                        num.style.color = r.ok ? '#15803d' : '#dc2626';
                        num.style.textShadow = 'none';
                        num.style.width = '146px';
                        num.style.whiteSpace = 'nowrap';
                    }
                    costList.appendChild(sh);
                });
            }

            if (sureBtn) {
                ui.text('Text_sure', 'Thăng Cấp');
                ui.enable(sureBtn, canUp);
                ui.click(sureBtn, () => {
                    if (!canUp) {
                        showToast(haveChips < needChips
                            ? `Cần thêm ${needChips - haveChips} chip [${curSlot.talentName} I] trong túi để thăng cấp.`
                            : `Cần ${fmt(matNeed)} ${matName} để thăng cấp (hiện có ${fmt(matOwned)}).`, true);
                        return;
                    }
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.upgradeOriginalTalent(instanceId, curSlot.slotIndex);
                            showToast(res.message || 'Thăng cấp Thiên Phú thành công!');
                            await refreshState({ force: true });
                            const freshLoadout = res.loadout || await GameApi.getOriginalHeroLoadout(instanceId);
                            curSlot = (freshLoadout.talentSlots || []).find(s => s.slotIndex === curSlot.slotIndex) || curSlot;
                            if (onDone) await onDone();
                            draw();
                        } catch (err) {
                            showToast(err.message || 'Không thăng cấp được Thiên Phú', true);
                        }
                    });
                });
            }
        }

        // UIMyHeroSkillUp.lua + TAB_Describe[802]: Quên kỹ năng tốn 50 Kim Cương, hoàn trả toàn bộ vật liệu dưỡng (8028)
        ui.click('Button_Close', async () => {
            const forgetCost = Number(curSlot.forgetCostAmount || 50);
            const forgetRefund = Number(curSlot.forgetRefundAmount || (grade === 1 ? 1250 : grade === 2 ? 11000 : grade === 3 ? 32250 : 84000));
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Quên',
                ribbonAccent: 'Thiên Phú',
                title: `Quên [${curSlot.talentName} ${ROMAN[grade] || ''}]?`,
                desc: `Tiêu hao ${fmt(forgetCost)} Kim Cương để xóa kỹ năng khỏi ô Thiên Phú và hoàn trả +${fmt(forgetRefund)} Mảnh Ấn Ký (toàn bộ vật liệu dưỡng).`,
                confirmLabel: `Quên (${fmt(forgetCost)} KC)`,
                cancelLabel: 'Hủy',
                confirmTone: 'red',
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    const res = await GameApi.forgetOriginalTalent(instanceId, curSlot.slotIndex);
                    showToast(res.message || `Đã quên ${curSlot.talentName} và hoàn +${fmt(forgetRefund)} Mảnh Ấn Ký!`);
                    await refreshState({ force: true });
                    ui.close();
                    if (onDone) await onDone();
                    await showRewardPopup(res, {
                        title: 'HOÀN TRẢ THIÊN PHÚ',
                        subtitle: curSlot.talentName || '',
                        fallbackItems: forgetRefund > 0 ? [{ itemId: 8028, name: 'Mảnh Ấn Ký', icon: 8028, quality: 4, count: forgetRefund }] : [],
                    });
                } catch (err) {
                    showToast(err.message || 'Không thể quên Thiên Phú này', true);
                }
            });
        });
    };

    draw();
}

// =====================================================================
// 7. UIMyHeroSkill — Popup Đồ giám Thiên Phú 4 bậc gốc (Button_previewing + TAB_Rule[45])
// =====================================================================
const TALENT_CODEX_RULE_45_SECTIONS = [
    {
        heading: 'Kỹ Năng Thiên Phú (TAB_Rule 45)',
        lines: [
            '1. Danh sách liệt kê mọi loại kỹ năng Thiên Phú, có thể nhận thông qua Lĩnh hội Thiên Phú và Ấn Ký.',
            '2. Hiệu quả kỹ năng Thiên Phú cùng loại không thể cộng dồn, chỉ hiệu lực ở cấp cao nhất.',
            '3. Kỹ năng Thiên Phú chuyên thuộc chỉ có thể nhận qua Lĩnh hội Thiên Phú, không thể nhận qua Ấn Ký.',
            '4. Chắc chắn nhận kỹ năng hiếm khi Đúc Lại Ấn Ký May Mắn đạt mốc bảo hiểm.',
            '5. Liên kích, truy kích, bạo truy trong 1 lượt chỉ phát động tối đa 2 cái (mỗi cái 1 lần), cùng điều kiện ưu tiên phát động liên kích.',
        ],
    },
];

export async function openNativeTalentCodex() {
    ensurePopupCss();
    if (!state.data?.talentCatalog?.length) {
        await refreshState().catch(() => {});
    }
    const ui = await openHvbvScreen('UIMyHeroSkill');
    const labels = ['Bậc I (Sơ)', 'Bậc II (Trung)', 'Bậc III (Cao)', 'Bậc IV (Siêu)'];
    let grade = 1;
    let catalog = state.data?.talentCatalog || [];
    if (!catalog.length) {
        const map = new Map();
        (state.data?.talentItems || []).forEach(t => { if (!map.has(t.talentCode)) map.set(t.talentCode, { code: t.talentCode, name: t.name, summary: t.description }); });
        catalog = [...map.values()];
    }

    const list = ui.el('ListView_skill_show');
    const tpl = ui.el('Panel_skill_show');
    if (tpl) tpl.classList.add('hvu-hide');
    // UIMyHeroSkill.lua: Button_tips -> UIRule {45}
    ui.show('Button_tips');
    ui.click('Button_tips', () => openRuleModal({
        title: 'Quy Tắc Kỹ Năng Thiên Phú',
        sections: TALENT_CODEX_RULE_45_SECTIONS,
    }));

    const renderGrade = () => {
        for (let i = 1; i <= 4; i++) {
            const b = ui.el(`Button_skill_${i}`);
            if (!b) continue;
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) t.textContent = labels[i - 1];
            b.style.filter = i === grade ? 'brightness(1.2) drop-shadow(0 0 6px #ffd84d)' : 'brightness(.8)';
        }
        if (!list || !tpl) return;
        list.innerHTML = '';
        const box = tpl.cloneNode(true);
        box.classList.remove('hvu-hide');
        box.style.position = 'relative'; box.style.left = ''; box.style.bottom = '';
        box.style.width = '600px'; box.style.height = '640px';
        const title = box.querySelector('[data-n="Text_25"]');
        if (title) { title.textContent = `Đồ giám Thiên Phú • ${labels[grade - 1]}`; title.style.bottom = '596px'; }
        const hdrBg = box.querySelector('[data-n="Image_18"]');
        if (hdrBg) hdrBg.style.bottom = '588px';
        const grid = box.querySelector('[data-n="ListView_13"]');
        const iconTpl = box.querySelector('[data-n="Panel_skill_icon"]');
        if (grid && iconTpl) {
            grid.innerHTML = '';
            grid.style.bottom = '8px';
            grid.style.height = '572px';
            grid.style.gap = '10px';
            grid.style.justifyContent = 'flex-start';
            catalog.forEach(item => {
                const cell = iconTpl.cloneNode(true);
                cell.classList.remove('hvu-hide');
                cell.classList.add('hv-click', 'hvu-clickable');
                cell.style.position = 'relative'; cell.style.left = ''; cell.style.bottom = '';
                const code = item.code || item.talentCode;
                const name = item.name || item.talentName || code;
                setBg(cell.querySelector('[data-n="Image_skill_icon"]'), talentSkillIconUrl(code, grade));
                const nm = cell.querySelector('[data-n="Text_sklii_name"]');
                if (nm) { nm.textContent = name; nm.style.color = '#3f220a'; nm.style.textShadow = 'none'; }
                const specEl = cell.querySelector('[data-n="Image_special_lv"]');
                if (specEl) {
                    if (item.exclusive) {
                        specEl.classList.remove('hvu-hide');
                        setBg(specEl, uiTex('common_135.png'));
                    } else {
                        specEl.classList.add('hvu-hide');
                    }
                }
                ['Image_rare', 'Image_type_skill'].forEach(n => {
                    const x = cell.querySelector(`[data-n="${n}"]`); if (x) x.classList.add('hvu-hide');
                });
                const gradeDesc = Array.isArray(item.gradeDescriptions) ? item.gradeDescriptions[grade - 1] : null;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    const fullDesc = `${gradeDesc || item.summary || item.description || 'Kỹ năng bị động Thiên Phú'}`
                        + (item.exclusive ? '\n\n(Kỹ năng Thiên Phú chuyên thuộc — chỉ nhận qua Lĩnh Hội Thiên Phú, không xuất hiện trên Ấn Ký)' : '');
                    openNativeSkillTips({
                        name: `${name} ${ROMAN[grade] || ''}`.trim(),
                        skillType: 'PASSIVE',
                        description: fullDesc,
                        iconUrl: talentSkillIconUrl(code, grade),
                    }, grade, null);
                };
                grid.appendChild(cell);
            });
            iconTpl.classList.add('hvu-hide');
        }
        list.appendChild(box);
    };

    for (let i = 1; i <= 4; i++) {
        ui.click(`Button_skill_${i}`, () => { grade = i; renderGrade(); });
    }
    renderGrade();
}

// =====================================================================
// 8. UIMyHeroTreasureList — Popup Danh sách Bảo Khí gốc
// =====================================================================
export async function openNativeTreasureList(instanceId, slot, equippedRelic, candidates, onDone) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroTreasureList');
    const tpl = ui.el('Panel_rune');
    const attrTpl = ui.el('Panel_skill');
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');

    const fill = (rowRoot, r, worn) => {
        const row = wrapUi(rowRoot);
        mountItem(row.el('Panel_treasure_item'), relicCell(r));
        const dispName = r.originalName || `${r.slotName} • ${r.setName}`;
        row.text('Text_name', `${dispName}${r.enhanceLevel ? ' +' + r.enhanceLevel : ''}`);
        row.text('Text_project', `${r.originalSetName || r.setName} • ${r.gradeName} • ${r.stars}★`);
        row.text('Text_base', 'Cơ bản:');
        row.text('Text_random', 'Tẩy luyện:');
        row.hide('Image_light');
        row.hide('Text_nodata');

        const fillAtt = (listEl, label, val, ic) => {
            if (!listEl || !attrTpl) return;
            listEl.innerHTML = '';
            const a = attrTpl.cloneNode(true);
            a.classList.remove('hvu-hide');
            a.style.position = 'relative'; a.style.left = ''; a.style.bottom = '';
            a.style.width = '240px';
            setBg(a.querySelector('[data-n="Image_attribute"]'), uiTex(`icon_uiattribute_attribute_${ic}.png`));
            const h = a.querySelector('[data-n="Text_data_head"]');
            if (h) {
                h.textContent = label;
                h.style.color = '#4a280a';
                h.style.textShadow = 'none';
                h.style.width = val ? '145px' : '196px';
                h.style.whiteSpace = 'nowrap';
                h.style.overflow = 'hidden';
                h.style.textOverflow = 'ellipsis';
            }
            const v = a.querySelector('[data-n="Text_data"]');
            if (v) {
                v.textContent = val || '';
                v.style.color = '#8a3b00';
                v.style.textShadow = 'none';
                v.style.left = '178px';
                v.style.width = '64px';
                v.style.whiteSpace = 'nowrap';
            }
            listEl.appendChild(a);
        };
        fillAtt(row.el('ListView_base'), r.baseStatText || `${r.stars}★`, r.enhanceLevel ? `+${r.enhanceLevel}` : '', 2);
        fillAtt(row.el('ListView_random'), r.subStatText || 'Chưa tẩy luyện', '', 3);
        ['Text_name', 'Text_project', 'Text_base', 'Text_random'].forEach(n => {
            const e = row.el(n); if (e) { e.style.color = '#4a280a'; e.style.textShadow = 'none'; }
        });

        const dress = row.el('Button_dress');
        const off = row.el('Button_off');
        row.text('Text_dress', 'Mặc');
        row.text('Text_off', 'Tháo');
        if (dress) dress.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        if (dress) dress.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    await GameApi.equipOriginalRelic(instanceId, r.id);
                    showToast(`Đã trang bị ${dispName}!`);
                    ui.close();
                    if (onDone) await onDone();
                } catch (err) { showToast(err.message || 'Không trang bị được Bảo Khí', true); }
            });
        };
        if (off) off.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    await GameApi.unequipOriginalRelic(instanceId, r.id);
                    showToast(`Đã tháo ${dispName}`);
                    ui.close();
                    if (onDone) await onDone();
                } catch (err) { showToast(err.message || 'Không tháo được Bảo Khí', true); }
            });
        };
    };

    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (equippedRelic && tpl) {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.style.left = '0px'; c.style.bottom = '0px';
            fill(c, equippedRelic, true);
            nowBox.appendChild(c);
        }
    }

    const list = ui.el('ListView_equip');
    if (list && tpl) {
        list.innerHTML = '';
        if (equippedRelic) list.style.height = '500px';
        candidates.forEach(r => {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.style.marginBottom = '8px';
            fill(c, r, false);
            list.appendChild(c);
        });
    }
    ui.show('Image_no_list', !candidates.length);
    const slotLabel = RELIC_SLOT_LABEL[slot] || slot;
    ui.text('Text_no_list_des', `Túi chưa có Bảo Khí ô ${slotLabel} rảnh`);
}

// =====================================================================
// 9. UITipsTreasure — Popup Chi tiết Bảo Khí gốc (xem / Tẩy luyện + Lưu / Hợp thành 3→1 / Hoán đổi bộ / Thay / Tháo / Phân giải)
// =====================================================================
const TREASURE_WASH_RULE_74_SECTIONS = [
    {
        heading: 'Tẩy Luyện & Chế Tác Bảo Khí (TAB_Rule 74)',
        lines: [
            '1. Tẩy Thường (50 KC) hoặc Tẩy Cao Cấp (200 KC, tỉ lệ chỉ số cao hơn) roll bản xem trước thuộc tính phụ theo TAB_TreasureRandomAtt.',
            '2. Thuộc tính cũ vẫn được giữ nguyên cho đến khi bấm [Lưu] (TREASURE_REPLACE) để thay thế.',
            '3. Hợp Thành 3→1 (TREASURE_SYNTHESIS): ghép 1 Bảo Khí chính + 2 Bảo Khí chưa mặc cùng bộ, cùng ô, cùng phẩm & sao để tăng +1★ (tối đa 4★).',
            '4. Hoán Đổi Bộ (TREASURE_EXCHANGE): Bảo Khí phẩm Truyền Thuyết / Hoàn Mỹ tốn 100 KC để đổi sang bộ Bảo Khí khác cùng ô & sao.',
        ],
    },
];

const RELIC_EXCHANGE_SETS = [
    { code: 'CRIMSON_FLAME', label: 'Hỏa Diệm (Liệt Diễm)' },
    { code: 'VOID_AEGIS', label: 'Mộ Quang (Hư Không)' },
    { code: 'STORM_TEMPEST', label: 'Song Nhẫn (Cuồng Phong)' },
    { code: 'CELESTIAL_GRACE', label: 'Thánh Đường (Thiên Giới)' },
];

export async function openNativeTreasureTips(instanceId, relic, activeBonuses, onSwap, onDone) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UITipsTreasure');
    ['Panel_four_button', 'Panel_five_button', 'Panel_two_button', 'Panel_reson', 'Panel_random', 'Panel_skill_1', 'Panel_describe'].forEach(n => ui.hide(n));
    const qBtn = ui.el('Button_question');
    if (qBtn) {
        qBtn.classList.remove('hvu-hide');
        ui.click(qBtn, () => openRuleModal({ title: 'Quy tắc Bảo Khí', sections: TREASURE_WASH_RULE_74_SECTIONS }));
    }
    const isEquippedMode = instanceId != null;
    let curRelic = { ...relic };

    const tipsBox = ui.el('Panel_tips_show');
    const mkBarBtn = (label, bg, border, onClick, disabled = false) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'hv-click hvu-clickable';
        b.textContent = label;
        b.disabled = disabled;
        b.style.cssText = `flex:1 1 0;min-width:0;height:40px;padding:0 6px;border-radius:10px;border:1.5px solid ${border};`
            + `background:${bg};color:#fff;font:800 14px/1 HVBV-UTM,sans-serif;text-shadow:0 1px 2px rgba(0,0,0,.75);`
            + `cursor:${disabled ? 'not-allowed' : 'pointer'};opacity:${disabled ? '.5' : '1'};white-space:nowrap;overflow:hidden;text-overflow:ellipsis;pointer-events:auto`;
        b.onclick = (ev) => { ev.stopPropagation(); if (!disabled) onClick(); };
        return b;
    };

    let actionWrap = tipsBox?.querySelector('.hv-tre-actions');
    if (tipsBox && !actionWrap) {
        actionWrap = document.createElement('div');
        actionWrap.className = 'hv-tre-actions';
        actionWrap.style.cssText = 'position:absolute;left:14px;bottom:10px;width:400px;display:flex;flex-direction:column;gap:6px;z-index:12;pointer-events:auto';
        tipsBox.appendChild(actionWrap);
    }

    const redrawTips = () => {
        mountItem(ui.el('Panel_item'), relicCell(curRelic));
        const dispName = curRelic.originalName || `${curRelic.slotName} • ${curRelic.setName}`;
        const nameEl = ui.text('Text_equip_name', `${dispName}${curRelic.enhanceLevel ? ' +' + curRelic.enhanceLevel : ''}`);
        if (nameEl) {
            nameEl.style.width = '276px';
            nameEl.style.fontSize = '19px';
            nameEl.style.whiteSpace = 'normal';
            nameEl.style.lineHeight = '1.2';
        }
        ui.text('Text_equip_type', 'Loại:');
        ui.text('Text_type_show', `${curRelic.originalSlotName || curRelic.slotName} (${curRelic.gradeName})`);
        ui.text('Text_suit_name', curRelic.originalSetName || curRelic.setName);

        const list = ui.el('ListView_2');
        const attTpl = ui.el('Panel_basic_att');
        ['Panel_basic', 'Panel_suits', 'Panel_basic_att', 'Panel_suits_att_1', 'Panel_suits_att_2'].forEach(n => ui.hide(n));
        if (list && attTpl) {
            list.innerHTML = '';
            list.style.height = '312px';
            list.style.bottom = '112px';
            list.style.gap = '4px';
            const lines = [
                ['Cơ bản:', curRelic.baseStatText || curRelic.statSummary || `${curRelic.gradeName} ${curRelic.stars}★`, 2],
                ['Tẩy luyện:', curRelic.subStatText || 'Chưa tẩy luyện (50 KC / 200 KC)', 3],
                ...(curRelic.pendingSubStatText ? [['Chờ lưu:', `${curRelic.pendingSubStatText} (bấm Lưu để thay)`, 106]] : []),
                ['Cường hóa:', `${curRelic.stars}★ • +${curRelic.enhanceLevel || 0}${curRelic.washCount ? ` • Đã tẩy ${curRelic.washCount} lần` : ''}`, 4],
                ...(activeBonuses || []).map(b => ['Bộ:', b, 102]),
            ];
            lines.forEach(([k, v, ic]) => {
                const r = document.createElement('div');
                r.className = 'hvu';
                r.style.cssText = 'position:relative;left:0;bottom:auto;transform:none;width:396px;min-height:38px;height:auto;display:flex;align-items:flex-start;gap:10px;padding:6px 8px;box-sizing:border-box;border-bottom:1px solid rgba(110,72,24,.15);';
                const img = document.createElement('div');
                img.style.cssText = `flex:0 0 26px;width:26px;height:26px;background-image:url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}');background-size:contain;background-repeat:no-repeat;background-position:center;margin-top:1px;`;
                const nm = document.createElement('div');
                nm.textContent = k;
                nm.style.cssText = 'flex:0 0 96px;width:96px;font:700 17px/1.3 HVBV-UTM,sans-serif;color:#4a280a;text-shadow:none;white-space:nowrap;';
                const val = document.createElement('div');
                val.textContent = v;
                val.style.cssText = `flex:1 1 auto;font:700 17px/1.3 HVBV-UTM,sans-serif;color:${k === 'Chờ lưu:' ? '#15803d' : '#8a3b00'};text-shadow:none;white-space:normal;word-break:break-word;`;
                r.append(img, nm, val);
                list.appendChild(r);
            });
        }

        if (actionWrap) {
            actionWrap.innerHTML = '';
            const row1 = document.createElement('div');
            row1.style.cssText = 'display:flex;gap:6px;width:100%';
            const doWash = (highMode) => withActionLock(async () => {
                try {
                    const res = await GameApi.washOriginalRelic(curRelic.id, highMode, true);
                    if (res?.relic) curRelic = { ...curRelic, ...res.relic };
                    await refreshState({ force: true });
                    redrawTips();
                    showToast(res.message || 'Tẩy luyện Bảo Khí thành công!');
                    if (onDone) await onDone();
                } catch (err) { showToast(err.message || 'Không tẩy luyện được Bảo Khí', true); }
            });
            row1.appendChild(mkBarBtn('Tẩy (50 KC)', 'linear-gradient(180deg,#3b82f6,#1d4ed8)', '#93c5fd', () => doWash(false)));
            row1.appendChild(mkBarBtn('Tẩy Cao (200 KC)', 'linear-gradient(180deg,#a855f7,#7e22ce)', '#e9d5ff', () => doWash(true)));
            if (curRelic.pendingSubStatText) {
                row1.appendChild(mkBarBtn('Lưu Tẩy', 'linear-gradient(180deg,#22c55e,#15803d)', '#86efac', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.replaceOriginalRelic(curRelic.id);
                        if (res?.relic) curRelic = { ...curRelic, ...res.relic };
                        await refreshState({ force: true });
                        redrawTips();
                        showToast(res.message || 'Đã lưu thuộc tính Tẩy Luyện!');
                        if (onDone) await onDone();
                    } catch (err) { showToast(err.message || 'Không lưu được Tẩy Luyện', true); }
                })));
            }
            actionWrap.appendChild(row1);

            const row2 = document.createElement('div');
            row2.style.cssText = 'display:flex;gap:6px;width:100%';
            if (Number(curRelic.stars || 1) < 4) {
                row2.appendChild(mkBarBtn('Hợp Thành 3→1', 'linear-gradient(180deg,#f59e0b,#b45309)', '#fde68a', () => withActionLock(async () => {
                    try {
                        const res = await GameApi.synthesizeOriginalRelic(curRelic.id);
                        if (res?.relic) curRelic = { ...curRelic, ...res.relic };
                        await refreshState({ force: true });
                        redrawTips();
                        showToast(res.message || 'Hợp thành Bảo Khí thành công!');
                        if (onDone) await onDone();
                        await showRewardPopup(res, { title: 'HỢP THÀNH BẢO KHÍ', subtitle: res.message || '' });
                    } catch (err) { showToast(err.message || 'Chưa đủ 2 Bảo Khí cùng loại để hợp thành 3→1', true); }
                })));
            }
            if (curRelic.grade === 'LEGENDARY' || curRelic.grade === 'PERFECT') {
                row2.appendChild(mkBarBtn('Đổi Bộ (100 KC)', 'linear-gradient(180deg,#0ea5e9,#0369a1)', '#7dd3fc', async () => {
                    const others = RELIC_EXCHANGE_SETS.filter(s => s.code !== curRelic.setType);
                    const nextSet = others[0];
                    if (!nextSet) return;
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Hoán Đổi',
                        ribbonAccent: 'Bảo Khí',
                        title: `Đổi sang bộ ${nextSet.label}?`,
                        desc: `Tiêu hao 100 Kim Cương để chuyển [${dispName}] sang cùng vị trí & sao của bộ ${nextSet.label}.`,
                        confirmLabel: 'Hoán Đổi (100 KC)',
                        cancelLabel: 'Hủy',
                        confirmTone: 'amber',
                    });
                    if (!ok) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.exchangeOriginalRelic(curRelic.id, nextSet.code);
                            if (res?.relic) curRelic = { ...curRelic, ...res.relic };
                            await refreshState({ force: true });
                            redrawTips();
                            showToast(res.message || 'Hoán đổi Bảo Khí thành công!');
                            if (onDone) await onDone();
                            await showRewardPopup(res, { title: 'HOÁN ĐỔI BẢO KHÍ', subtitle: res.message || '' });
                        } catch (err) { showToast(err.message || 'Không hoán đổi được Bảo Khí', true); }
                    });
                }));
            }
            if (isEquippedMode) {
                row2.appendChild(mkBarBtn('Tháo', 'linear-gradient(180deg,#ef4444,#b91c1c)', '#fca5a5', () => withActionLock(async () => {
                    try {
                        await GameApi.unequipOriginalRelic(instanceId, curRelic.id);
                        showToast(`Đã tháo ${dispName}`);
                        ui.close();
                        if (onDone) await onDone();
                    } catch (err) { showToast(err.message || 'Không tháo được Bảo Khí', true); }
                })));
                if (onSwap) {
                    row2.appendChild(mkBarBtn('Đổi', 'linear-gradient(180deg,#d97706,#92400e)', '#fcd34d', () => {
                        ui.close();
                        onSwap();
                    }));
                }
            } else {
                row2.appendChild(mkBarBtn('Phân Giải', 'linear-gradient(180deg,#ef4444,#991b1b)', '#fca5a5', async () => {
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Phân Giải',
                        ribbonAccent: 'Bảo Khí',
                        title: `Phân giải ${dispName}?`,
                        desc: 'Bảo Khí chưa mặc sẽ bị xóa và hoàn trả Vàng + Tinh Hoa Bảo Khí (1059) vào Túi đồ.',
                        confirmLabel: 'Phân Giải',
                        cancelLabel: 'Hủy',
                        confirmTone: 'red',
                    });
                    if (!ok) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.sellOriginalRelic(curRelic.id);
                            showToast(res.message || 'Đã phân giải Bảo Khí!');
                            await refreshState({ force: true });
                            ui.close();
                            if (onDone) await onDone();
                            await showRewardPopup(res, { title: 'PHÂN GIẢI BẢO KHÍ', subtitle: dispName });
                        } catch (err) { showToast(err.message || 'Không phân giải được Bảo Khí', true); }
                    });
                }));
            }
            actionWrap.appendChild(row2);
        }
    };
    redrawTips();
}

// =====================================================================
// 10. UIMyHeroTreasureAdd — Popup Tổng cộng dồn Bảo Khí gốc
// =====================================================================
export async function openNativeTreasureAdd(equippedRelics, activeBonuses) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroTreasureAdd');
    ui.text('Text_choose', 'Tổng cộng dồn Bảo Khí');
    ui.text('Text_17', `Đang mặc: ${(equippedRelics || []).length}/4 món`);
    const list = ui.el('ListView_plan');
    const attTpl = ui.el('Panel_atts');
    ['Panel_atts', 'Panel_skill', 'Panel_7', 'Panel_att', 'Panel_special'].forEach(n => ui.hide(n));
    if (list && attTpl) {
        list.innerHTML = '';
        const rows = [
            ...(equippedRelics || []).map(r => [
                r.originalName || `${r.slotName} (${r.setName})`,
                `${r.baseStatText || `${r.gradeName} ${r.stars}★`}${r.subStatText ? ` • ${r.subStatText}` : ''}`,
                2
            ]),
            ...(activeBonuses || []).map(b => ['Hiệu ứng bộ', b, 102]),
        ];
        if (!rows.length) rows.push(['Trạng thái', 'Chưa mặc Bảo Khí nào', 2]);
        rows.forEach(([k, v, ic]) => {
            const r = attTpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.cssText = 'position:relative;display:flex;align-items:flex-start;gap:8px;width:468px;min-height:40px;height:auto;padding:5px 8px;box-sizing:border-box;border-bottom:1px solid rgba(110,72,24,.18);';
            const img = r.querySelector('[data-n="Image_att_type"]');
            setBg(img, uiTex(`icon_uiattribute_attribute_${ic}.png`));
            if (img) {
                img.style.cssText = `position:relative;flex:0 0 28px;width:28px;height:28px;background-image:url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}');background-size:contain;background-repeat:no-repeat;background-position:center;`;
            }
            const nm = r.querySelector('[data-n="Text_name"]');
            if (nm) {
                nm.textContent = k;
                nm.style.cssText = 'position:relative;flex:0 0 185px;width:185px;height:auto;font:700 18px/1.35 HVBV-UTM,sans-serif;color:#4a280a;text-shadow:none;white-space:normal;word-break:break-word;';
            }
            const val = r.querySelector('[data-n="Text_num"]');
            if (val) {
                val.textContent = v;
                val.style.cssText = 'position:relative;flex:1 1 auto;width:auto;height:auto;font:700 17px/1.35 HVBV-UTM,sans-serif;color:#8a3b00;text-shadow:none;white-space:normal;word-break:break-word;text-align:right;justify-content:flex-end;';
            }
            list.appendChild(r);
        });
    }
}

// =====================================================================
// 11. UIMyHeroSkin — Popup Ngoại hình / Skin gốc
// =====================================================================
export async function openNativeSkinPopup(instanceId, onEquipped) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroSkin');
    let data = await GameApi.getOriginalHeroSkins(instanceId);
    let selectedModelId = data.equippedModelId || data.defaultModelId;

    ['Button_chake', 'Button_dec_center', 'Button_lv_up', 'Button_change', 'Button_decom',
        'Image_fragment_bg', 'CheckBox_noshow', 'Image_attr_bg_1', 'Image_attr_bg_2', 'Image_attr_bg_3', 'Image_attr_bg_4',
        'Text_attribute', 'Text_skin_lv'].forEach(n => ui.hide(n));

    const tpl = ui.el('Panel_show');
    if (tpl) tpl.classList.add('hvu-hide');

    const redraw = () => {
        const skins = data.skins || [];
        const sel = skins.find(s => s.modelId === selectedModelId) || skins[0];
        if (!sel) return;
        selectedModelId = sel.modelId;
        const idx = skins.indexOf(sel);
        ui.text('Text_skin_name', sel.isDefault ? `${data.heroName} (Mặc định)` : `${data.heroName} • Skin #${idx}`);
        ui.text('Text_time', 'Hiệu lực:');
        ui.text('Text_time_sec', 'Vĩnh viễn');
        ui.text('Text_no', sel.available ? `Ngoại hình khả dụng • Kim Cương: ${fmt(data.playerGems)}` : 'Ngoại hình này đang cập nhật');

        const stage = ui.el('Panel_skin');
        if (stage) {
            stage.style.backgroundImage = 'none';
            let pic = stage.querySelector('.cl-skin-art');
            if (!pic) {
                pic = document.createElement('img');
                pic.className = 'cl-skin-art';
                pic.alt = '';
                pic.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:contain;object-position:center;pointer-events:none';
                stage.appendChild(pic);
            }
            pic.onerror = () => { pic.onerror = null; pic.src = headUrl(sel.modelId); };
            pic.src = drawUrl(sel.modelId);
        }

        const list = ui.el('ListView_skin');
        if (list && tpl) {
            list.innerHTML = '';
            list.style.gap = '10px';
            skins.forEach((s, i) => {
                const c = tpl.cloneNode(true);
                c.classList.remove('hvu-hide');
                c.classList.add('hv-click');
                c.style.position = 'relative'; c.style.left = ''; c.style.bottom = '';
                mountItem(c.querySelector('[data-n="Panel_item"]'), itemCell({
                    icon: headUrl(s.modelId),
                    quality: s.isDefault ? 3 : 5,
                    count: s.equipped ? 'Đang mặc' : (s.owned ? 'Có' : `${s.gemCost}💎`),
                }));
                const eff = c.querySelector('[data-n="Panel_choice_effect"]');
                if (eff) eff.classList.toggle('hvu-hide', s.modelId !== selectedModelId);
                c.onclick = (ev) => { ev.stopPropagation(); selectedModelId = s.modelId; redraw(); };
                c.title = s.isDefault ? 'Mặc định' : `Skin #${i}`;
                list.appendChild(c);
            });
        }

        ui.show('Button_get', !sel.owned && sel.available);
        ui.show('Button_use_center', sel.owned && !sel.equipped);
        ui.show('Button_change_center', sel.equipped);
        ui.text('Text_get', `Mở (${sel.gemCost} KC)`);
        ui.text('Text_use_c', 'Trang bị');
        ui.text('Text_chg_c', 'Đang mặc');
        ui.enable('Button_change_center', false);

        ui.click('Button_use_center', () => withActionLock(async () => {
            try {
                data = await GameApi.equipOriginalHeroSkin(instanceId, sel.modelId);
                showToast(`Đã đổi sang ngoại hình ${sel.modelId}!`);
                if (onEquipped) onEquipped(data.equippedModelId);
                redraw();
            } catch (err) { showToast(err.message || 'Không trang bị được skin', true); }
        }));

        ui.click('Button_get', async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Mở Khóa', ribbonAccent: 'Skin',
                title: `Mở khóa skin ${sel.modelId} cho ${data.heroName}?`,
                desc: `Chi phí: ${sel.gemCost} Kim Cương (mở vĩnh viễn cho tài khoản và dùng được trong trận chiến Spine).`,
                confirmLabel: 'Mở khóa', confirmTone: 'yellow',
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    data = await GameApi.unlockOriginalHeroSkin(instanceId, sel.modelId);
                    showToast(`Đã mở khóa skin ${sel.modelId}!`);
                    await refreshState();
                    redraw();
                } catch (err) { showToast(err.message || 'Không mở khóa được skin', true); }
            });
        });
    };

    redraw();
}

// =====================================================================
// 12. UIMyHeroAttribute — Popup Thuộc tính chi tiết gốc (Button_culture_mark)
// =====================================================================
export async function openNativeAttributePopup(hero, progression, sourceData) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroAttribute');
    const cs = progression?.computedStats || {};
    const attrs = progression?.attributes || {};
    const initAttrs = new Map(
        (sourceData?.source?.u_InitialAttribute || [])
            .filter(p => Array.isArray(p) && p.length >= 2)
            .map(p => [Number(p[0]), Number(p[1])])
    );
    const pct = (v) => `${(Number(v || 0) * 100).toFixed(1).replace(/\.0$/, '')}%`;
    const num = (v) => v == null ? '0' : fmt(Math.round(Number(v)));

    const fillRow = (panelName, iconId, label, val) => {
        const row = ui.el(panelName);
        if (!row) return;
        row.classList.remove('hvu-hide');
        const ic = row.querySelector('[data-n="Image_att_icon"]');
        if (ic) setBg(ic, uiTex(`icon_uiattribute_attribute_${iconId}.png`));
        const nm = row.querySelector('[data-n="Text_att_name"]') || row.querySelector('[data-n^="Panel_att_name"]');
        if (nm) {
            nm.textContent = label;
            nm.style.color = '#fff4d6';
            nm.style.fontSize = '18px';
        }
        const vl = row.querySelector('[data-n="Text_att_num"]');
        if (vl) {
            vl.textContent = val;
            vl.style.color = '#fff4c2';
            vl.style.textShadow = '0 1px 3px #000';
            vl.style.fontSize = '18px';
        }
    };

    // Ẩn toàn bộ dòng mẫu & khu PVP/Addon chưa dùng (trừ Panel_att_name* bên trong dòng), đồng thời thu gọn khung nền
    ui.root.querySelectorAll('[data-n^="Panel_att_"],[data-n^="Panel_addon_"]').forEach(el => {
        if (!/^Panel_att_name/.test(el.dataset.n || '')) el.classList.add('hvu-hide');
    });
    ['Text_addon_0', 'Text_addon', 'Image_2_0', 'Image_2_2', 'Image_28'].forEach(n => ui.hide(n));

    const bgCard = ui.el('Image_Sure_Gg');
    if (bgCard) {
        // Thu gọn chiều cao khung từ 897px → 496px vừa đúng 2 phần Cơ bản + Đặc biệt, nền kem đặc tránh xuyên thấu
        const topEdge = (parseFloat(bgCard.style.bottom) || 230.8) + (parseFloat(bgCard.style.height) || 897);
        const newH = 496;
        bgCard.style.height = `${newH}px`;
        bgCard.style.bottom = `${topEdge - newH}px`;
        bgCard.style.backgroundColor = '#f4f1df';
        bgCard.style.borderRadius = '6px';
        bgCard.style.boxShadow = '0 10px 32px rgba(0,0,0,.65)';
    }
    const p21 = ui.el('Panel_att_21');
    if (p21) p21.style.bottom = '979px'; // Căn ngang hàng với Panel_att_20 (Thủ)

    // Nút Đóng (×) gọn bên trái nút ? để người chơi có thể bấm đóng rõ ràng ngoài chạm vùng trống
    const actionRoot = ui.el('Panel_action') || ui.root;
    const explainBtn = ui.el('Button_explain');
    if (explainBtn) {
        explainBtn.style.left = '518px';
        explainBtn.style.bottom = '1062px';
        explainBtn.style.width = '46px';
        explainBtn.style.height = '46px';
    }
    const closeBtn = document.createElement('button');
    closeBtn.type = 'button';
    closeBtn.className = 'hvu hvu-btn hv-click';
    closeBtn.textContent = '✕';
    closeBtn.title = 'Đóng';
    closeBtn.style.cssText = 'left:572px;bottom:1062px;width:46px;height:46px;border-radius:50%;border:2px solid #2b1804;'
        + 'background:linear-gradient(#f87171,#b91c1c);color:#fff;font:900 22px/1 HVBV-UTM,sans-serif;display:flex;'
        + 'align-items:center;justify-content:center;cursor:pointer;z-index:20;box-shadow:0 2px 6px rgba(0,0,0,.45)';
    closeBtn.onclick = (ev) => { ev.stopPropagation(); ui.close(); };
    actionRoot.appendChild(closeBtn);

    const hp = cs.hp ?? attrs['HP'] ?? initAttrs.get(2) ?? 0;
    const atk = cs.atk ?? attrs['Công'] ?? initAttrs.get(3) ?? 0;
    const def = cs.def ?? attrs['Thủ'] ?? initAttrs.get(4) ?? 0;
    const spd = cs.spd ?? attrs['Tốc Độ'] ?? initAttrs.get(5) ?? 0;

    fillRow('Panel_att_18', 2, 'HP', num(hp));
    fillRow('Panel_att_19', 3, 'Công', num(atk));
    fillRow('Panel_att_20', 4, 'Thủ', num(def));
    fillRow('Panel_att_21', 5, 'Tốc Độ', num(spd));

    fillRow('Panel_att_102', 102, 'Bạo kích', pct(cs.critRate));
    fillRow('Panel_att_103', 103, 'Kháng bạo', pct(cs.critResist));
    fillRow('Panel_att_106', 106, 'ST Bạo kích', pct(cs.critDamage ?? 1.5));
    fillRow('Panel_att_120', 103, 'Kháng ST Bạo', pct(cs.critDamageResist));
    fillRow('Panel_att_109', 109, 'Tăng ST', pct(cs.damageBonus));
    fillRow('Panel_att_110', 110, 'Miễn thương', pct(cs.damageReduction));
    fillRow('Panel_att_107', 108, 'Khống chế', pct(cs.controlRate));
    fillRow('Panel_att_108', 108, 'Kháng KC', pct(cs.controlResist));
    fillRow('Panel_att_105', 105, 'Chính xác', pct(cs.accuracy ?? 1.0));
    fillRow('Panel_att_104', 104, 'Né tránh', pct(cs.dodgeRate));
    fillRow('Panel_att_111', 111, 'Hiệu ứng trị liệu', pct(cs.healingBonus));
    fillRow('Panel_att_112', 111, 'Được trị liệu', pct(cs.healingReceivedBonus));

    ui.click('Button_explain', () => showToast(`${hero?.originalName || hero?.name || 'Anh Hùng'}: Thuộc tính tổng hợp từ cấp, sao, trang bị, ấn ký, thiên phú và bảo khí.`));
}
