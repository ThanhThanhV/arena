// Classic — Bộ popup CSB gốc 100% của màn Chi Tiết Tướng (UIMyHero):
// UITipsSkill, UIMyHeroAdvance, UIMyHeroRebirth, UIMyHeroUp (Chọn tiêu hao), UIMyHeroStarUP,
// UIMyHeroSkillUp, UIMyHeroSkill (Đồ giám Thiên Phú), UIMyHeroTreasureList, UITipsTreasure,
// UIMyHeroTreasureAdd, UIMyHeroSkin.

import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, qualityFrame, uiTex, wrapUi } from '../engine/csb-ui.js';
import { renderRelicIcon, renderTalentIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { talentQuality, talentSkillIconUrl } from './talent.js';
import { openSummon } from './summon.js';
import { openFactionSummon } from './faction-summon.js';
import { openRisks } from './risks.js';
import { playHeroVoice, playLevelUpSfx } from '../engine/audio.js';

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

    const nameEl = ui.text('Text_equip_name', `${name} Lv.${skillLevel || 1}`);
    if (nameEl) {
        nameEl.style.width = '270px';
        nameEl.style.fontSize = '23px';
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
    const iconUrl = (skill?.iconAvailable !== false && skill?.icon) ? `${ICON}Skill/skill_${skill.icon}.png` : '';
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

    ui.text('Text_des', 'Anh Hùng bị tiêu hao, hoàn trả 100% Vàng, Exp, Đá Tăng Bậc tốn khi tăng cấp, tăng bậc anh hùng');
    ui.text('Text_choose', 'Chọn');
    ui.text('Text_onekey', 'Chọn thông minh');
    ui.text('Text_des_0', 'Chọn thông minh sẽ giữ lại tối đa 3 Anh Hùng cùng tên, hãy chọn Anh Hùng để đặt vào');

    // Chọn thông minh chỉ mở cho ô cùng hệ 4★ khi có ≥ 17 tướng 4★ hệ đó (TAB_GlobleValue 10157..10161)
    const all = opts.allCandidates || [];
    const race4 = all.filter(c => Number(c.race) === Number(req.targetValue) && c.stars === 4).length + 0;
    const oneKeyOn = req.requiredStars === 4 && req.matchKind === 'SAME_RACE' && race4 >= 17;
    ui.show('Button_one_key', oneKeyOn);
    ui.show('Text_des_0', oneKeyOn);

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
            if (nm) nm.textContent = c.name;
            const on = local.has(c.instanceId);
            // ItemHero gốc: khung Quality, sao g_setStar, Image_lock_0 (khóa / ra trận / cộng hưởng), Image_selected
            const cell = heroLayout
                ? heroItemCell(heroLayout, {
                    icon: c.icon || headUrl(c.modelId),
                    quality: c.quality ?? (c.stars >= 6 ? 5 : 4),
                    raceTex: c.isItem ? (RACE_TEX[c.race] || null) : RACE_TEX[c.race],
                    level: c.isItem ? null : c.level,
                    stars: c.stars,
                    locked: !c.isItem && (c.locked || c.deployed || c.inResonance),
                    selected: on,
                })
                : itemCell({ icon: c.icon || headUrl(c.modelId), quality: c.quality ?? 4, lv: c.level || undefined, count: `${c.stars}★` });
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
    // Bám UIMyHeroStarUP.lua: 2 ô ItemHero (trước/sau), lực chiến, 4 thuộc tính TAB_Attribute 18–21, kỹ năng tăng.
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroStarUP');
    playLevelUpSfx(true);
    playHeroVoice(hero);
    const heroLayout = await loadLayout('ItemHero').catch(() => null);
    const mk = (prog, stars) => {
        const sm = prog?.starModel;
        const icon = headUrl(hero.selectedModelId || (sm?.iconId ? String(sm.iconId) : hero.modelId));
        return heroLayout
            ? heroItemCell(heroLayout, { icon, quality: sm?.quality ?? (stars >= 6 ? 5 : 4), raceTex: RACE_TEX[hero.race], level: prog?.currentLevel, stars })
            : itemCell({ icon, quality: sm?.quality ?? 4, count: `${stars}★` });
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
        c.style.left = '0px'; c.style.bottom = '0px';
        const q = (n) => c.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_icon'), sk?.icon ? `${ICON}Skill/skill_${sk.icon}.png` : '');
        if (sk?.quality != null) setBg(q('Image_bg'), qualityFrame(sk.quality));
        if (q('Text_lv')) q('Text_lv').textContent = String(lv);
        c.title = sk?.name || '';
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
        ups.forEach((up, i) => {
            const p = ui.el(`Panel_skill_up_${i + 1}`);
            if (p) { p.innerHTML = ''; p.appendChild(skillCell(up, up.next)); }
        });
    } else {
        ui.hide('Text_no_change'); ui.show('Text_des_2'); ui.text('Text_des_2', 'Kỹ năng tăng');
        ui.show('Panel_skill');
        const pn = ui.el('Panel_skill_now'); const px = ui.el('Panel_skill_next');
        if (pn) { pn.innerHTML = ''; pn.appendChild(skillCell(ups[0], ups[0].now)); }
        if (px) { px.innerHTML = ''; px.appendChild(skillCell(ups[0], ups[0].next)); }
    }
}

// =====================================================================
// 6. UIMyHeroSkillUp — Popup Chi tiết / Tháo Thiên Phú đang mặc gốc
//    (tuân thủ yêu cầu #19: chỉ cho xem & tháo, không ghép/nâng ở màn này)
// =====================================================================
export async function openNativeTalentSkillUp(instanceId, slotState, onDone) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroSkillUp');
    const nowBox = ui.el('Panel_now_skill');
    if (nowBox) {
        const q = (n) => nowBox.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_skill_bg'), qualityFrame(talentQuality(slotState.grade)));
        setBg(q('Image_skill'), talentSkillIconUrl(slotState.talentCode, slotState.grade));
        if (q('Text_skill_name_select')) q('Text_skill_name_select').textContent = `${slotState.talentName} ${ROMAN[slotState.grade] || ''}`;
        if (q('Text_describe')) q('Text_describe').textContent = `Đang trang bị ở Ô Thiên Phú ${slotState.slotIndex + 1} (Bậc ${slotState.grade}). Bấm Tháo để đưa chip về túi (ghép/nâng bậc thực hiện tại Túi Đồ).`;
    }
    ['Panel_next_skill', 'Panel_full_skill', 'ListView_cost', 'Panel_shards', 'Text_cost', 'Text_no_item', 'Button_Sure'].forEach(n => ui.hide(n));
    ui.text('Text_cost_0', 'Chi tiết Thiên Phú');
    ui.text('Text_close', 'Tháo Thiên Phú');
    const closeBtn = ui.el('Button_Close');
    if (closeBtn) closeBtn.style.left = '250px';

    ui.click('Button_Close', () => withActionLock(async () => {
        try {
            await GameApi.unequipOriginalTalent(instanceId, slotState.slotIndex);
            showToast(`Đã tháo Thiên Phú ${slotState.talentName}`);
            ui.close();
            if (onDone) await onDone();
        } catch (err) {
            showToast(err.message || 'Không tháo được Thiên Phú', true);
        }
    }));
}

// =====================================================================
// 7. UIMyHeroSkill — Popup Đồ giám Thiên Phú 4 bậc gốc (Button_previewing)
// =====================================================================
export async function openNativeTalentCodex() {
    ensurePopupCss();
    const ui = await openHvbvScreen('UIMyHeroSkill');
    const labels = ['Bậc I (Sơ)', 'Bậc II (Trung)', 'Bậc III (Cao)', 'Bậc IV (Siêu)'];
    let grade = 1;
    let catalog = [];
    try {
        const bag = await GameApi.getInventory();
        catalog = bag?.talentCatalog || state.data?.talentCatalog || [];
    } catch {
        catalog = state.data?.talentCatalog || [];
    }
    // Lấy danh sách code duy nhất từ talentShop / talentBag nếu catalog rỗng
    if (!catalog.length) {
        const map = new Map();
        (state.data?.talentBag || []).forEach(t => { if (!map.has(t.talentCode)) map.set(t.talentCode, { code: t.talentCode, name: t.name, desc: t.description }); });
        catalog = [...map.values()];
    }

    const list = ui.el('ListView_skill_show');
    const tpl = ui.el('Panel_skill_show');
    if (tpl) tpl.classList.add('hvu-hide');
    ui.hide('Button_tips');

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
                ['Image_special_lv', 'Image_rare', 'Image_type_skill'].forEach(n => {
                    const x = cell.querySelector(`[data-n="${n}"]`); if (x) x.classList.add('hvu-hide');
                });
                const gradeDesc = Array.isArray(item.gradeDescriptions) ? item.gradeDescriptions[grade - 1] : null;
                cell.onclick = (ev) => { ev.stopPropagation(); showToast(`${name} ${ROMAN[grade]}: ${gradeDesc || item.summary || item.description || 'Kỹ năng bị động Thiên Phú'}`); };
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
            setBg(a.querySelector('[data-n="Image_attribute"]'), uiTex(`icon_uiattribute_attribute_${ic}.png`));
            const h = a.querySelector('[data-n="Text_data_head"]'); if (h) { h.textContent = label; h.style.color = '#4a280a'; h.style.textShadow = 'none'; }
            const v = a.querySelector('[data-n="Text_data"]'); if (v) { v.textContent = val; v.style.color = '#8a3b00'; v.style.textShadow = 'none'; }
            listEl.appendChild(a);
        };
        fillAtt(row.el('ListView_base'), r.baseStatText || `${r.stars}★`, `+${r.enhanceLevel || 0}`, 2);
        fillAtt(row.el('ListView_random'), r.subStatText || 'Chưa tẩy luyện', r.originalSlotName || r.slotName, 3);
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
                    showToast(`Đã trang bị ${r.slotName} (${r.setName})!`);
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
                    showToast(`Đã tháo ${r.slotName}`);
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
// 9. UITipsTreasure — Popup Chi tiết Bảo Khí gốc (xem / Thay / Tháo)
// =====================================================================
export async function openNativeTreasureTips(instanceId, relic, activeBonuses, onSwap, onDone) {
    ensurePopupCss();
    const ui = await openHvbvScreen('UITipsTreasure');
    ['Panel_four_button', 'Panel_five_button', 'Panel_reson', 'Panel_random', 'Panel_skill_1', 'Panel_describe', 'Button_question'].forEach(n => ui.hide(n));
    let curRelic = { ...relic };
    const redrawTips = () => {
        mountItem(ui.el('Panel_item'), relicCell(curRelic));
        ui.text('Text_equip_name', `${curRelic.originalName || `${curRelic.slotName} • ${curRelic.setName}`}${curRelic.enhanceLevel ? ' +' + curRelic.enhanceLevel : ''}`);
        ui.text('Text_equip_type', 'Loại:');
        ui.text('Text_type_show', `${curRelic.originalSlotName || curRelic.slotName} (${curRelic.gradeName})`);
        ui.text('Text_suit_name', curRelic.originalSetName || curRelic.setName);

        const list = ui.el('ListView_2');
        const attTpl = ui.el('Panel_basic_att');
        ['Panel_basic', 'Panel_suits', 'Panel_basic_att', 'Panel_suits_att_1', 'Panel_suits_att_2'].forEach(n => ui.hide(n));
        if (list && attTpl) {
            list.innerHTML = '';
            list.style.height = '344px';
            list.style.bottom = '86px';
            list.style.gap = '6px';
            const lines = [
                ['Cơ bản:', curRelic.baseStatText || `${curRelic.gradeName} ${curRelic.stars}★`, 2],
                ['Tẩy luyện:', curRelic.subStatText || 'Chưa tẩy luyện (50 KC)', 3],
                ['Cường hóa:', `${curRelic.stars}★ • +${curRelic.enhanceLevel || 0}`, 4],
                ...(activeBonuses || []).map(b => ['Bộ:', b, 102]),
            ];
            lines.forEach(([k, v, ic]) => {
                const r = document.createElement('div');
                r.className = 'hvu';
                r.style.cssText = 'position:relative;left:0;bottom:auto;transform:none;width:396px;min-height:42px;height:auto;display:flex;align-items:flex-start;gap:10px;padding:7px 8px;box-sizing:border-box;border-bottom:1px solid rgba(110,72,24,.15);';
                const img = document.createElement('div');
                img.style.cssText = `flex:0 0 28px;width:28px;height:28px;background-image:url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}');background-size:contain;background-repeat:no-repeat;background-position:center;margin-top:1px;`;
                const nm = document.createElement('div');
                nm.textContent = k;
                nm.style.cssText = 'flex:0 0 100px;width:100px;font:700 18px/1.35 HVBV-UTM,sans-serif;color:#4a280a;text-shadow:none;white-space:nowrap;';
                const val = document.createElement('div');
                val.textContent = v;
                val.style.cssText = 'flex:1 1 auto;font:700 18px/1.35 HVBV-UTM,sans-serif;color:#8a3b00;text-shadow:none;white-space:normal;word-break:break-word;';
                r.append(img, nm, val);
                list.appendChild(r);
            });
        }
    };
    redrawTips();

    const two = ui.el('Panel_two_button');
    const tipsBox = ui.el('Panel_tips_show');
    if (two) {
        // Panel_two_button trong CSB nằm ngoài khung (x=-754.5) làm template — gắn trực tiếp vào đáy Panel_tips_show
        if (tipsBox && two.parentElement !== tipsBox) tipsBox.appendChild(two);
        two.classList.remove('hvu-hide');
        two.style.left = '14px';
        two.style.bottom = '14px';
        two.style.width = '400px';
        two.style.height = '64px';
        two.style.pointerEvents = 'auto';
        ['Button_sell', 'Button_add', 'Button_dress'].forEach(n => {
            const x = two.querySelector(`[data-n="${n}"]`); if (x) x.classList.add('hvu-hide');
        });
        const off = two.querySelector('[data-n="Button_off"]');
        const wash = two.querySelector('[data-n="Button_wash"]');
        const chg = two.querySelector('[data-n="Button_change"]');
        const styleActBtn = (b, leftPx, widthPx, labelText, textSelector) => {
            if (!b) return;
            b.classList.remove('hvu-hide');
            b.classList.add('hv-click', 'hvu-clickable');
            b.style.left = `${leftPx}px`;
            b.style.bottom = '6px';
            b.style.width = `${widthPx}px`;
            b.style.height = '52px';
            b.style.pointerEvents = 'auto';
            const t = (textSelector && b.querySelector(textSelector)) || b.querySelector('.hvu-text');
            if (t) {
                t.textContent = labelText;
                t.style.left = '0px';
                t.style.width = `${widthPx}px`;
                t.style.justifyContent = 'center';
                t.style.fontSize = '19px';
            }
        };
        if (off) {
            styleActBtn(off, 4, 118, 'Tháo', '[data-n="Text_off"]');
            off.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        await GameApi.unequipOriginalRelic(instanceId, curRelic.id);
                        showToast(`Đã tháo ${curRelic.originalSlotName || curRelic.slotName}`);
                        ui.close();
                        if (onDone) await onDone();
                    } catch (err) { showToast(err.message || 'Không tháo được Bảo Khí', true); }
                });
            };
        }
        if (wash) {
            styleActBtn(wash, 130, 140, 'Tẩy (50💎)', '[data-n="Text_wash"]');
            wash.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        const res = await GameApi.washOriginalRelic(curRelic.id, false);
                        if (res?.relic) curRelic = { ...curRelic, ...res.relic };
                        redrawTips();
                        showToast(res.message || 'Tẩy luyện Bảo Khí thành công!');
                        if (onDone) await onDone();
                    } catch (err) { showToast(err.message || 'Không tẩy luyện được Bảo Khí', true); }
                });
            };
        }
        if (chg) {
            styleActBtn(chg, 278, 118, 'Đổi', '[data-n="Text_change"]');
            chg.onclick = (ev) => {
                ev.stopPropagation();
                ui.close();
                if (onSwap) onSwap();
            };
        }
    }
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
