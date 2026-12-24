// Classic — F22: Hệ thống Thần Khí gốc (UIMagic + UIMagicSeal + UIMagicWish + UIMagicWishFight + UIMagicSmelt)
// Đủ 5 Thần Khí gốc (60001..60005), 3 tab bồi dưỡng (Tăng cấp Lv1-70 / Kỹ năng Lv1-16 / Tinh Luyện Lv0-210),
// Thần Ấn (1024), Đúc lại, Chúc Phúc & Giải Phong Ấn (TAB_ArtifactBlessing/Reopen, Luật 116),
// Luyện Hóa (TAB_ArtifactSmelt) và Ain Grande / Aincrad 100 tầng (TAB_AinGrandeLevel, Luật 117).

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { addArtifactModel, openArtifactSkins, openMagicActivate } from './magic-skins.js';
import { jumpTo } from './stronger.js';

const ICON_ITEM = '/classic-game/res/icon/Item/';
const ICON_MAGIC = '/classic-game/res/icon/Magic/';
const ICON_SKILL = '/classic-game/res/icon/Skill/';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const itemIcon = (icon) => `${ICON_ITEM}item_${icon}.png`;
const attrTex = (icon) => uiTex(`icon_uiattribute_attribute_${icon || 2}.png`);

function fmtAttrVal(a) {
    const v = Number(a?.value || 0);
    if (Number(a?.percent || 0) === 2) { // TAB_Attribute.Percent: 1 = số phẳng, 2 = phần vạn
        const pct = v / 100;
        return `+${Number.isInteger(pct) ? pct : pct.toFixed(1)}%`;
    }
    return `+${fmt(v)}`;
}

// Nguyên văn APK TAB_Rule[6], TAB_Rule[116], TAB_Rule[117]
const ARTIFACT_RULE = [
    {
        heading: 'Hướng dẫn Thần Khí (Luật 6)',
        lines: [
            '1. Thuộc tính của TẤT CẢ Thần Khí đã mở khóa (Tăng cấp, Mốc Kỹ năng, Tinh Luyện, Thần Ấn, Chúc Phúc) đều cộng dồn cho toàn đội Anh Hùng trong chiến đấu.',
            '2. Dùng Mảnh Thần Khí (1012) tăng cấp Thần Khí (tối đa Lv.70), Nguồn Cội Thần Kỹ (1010) tăng cấp Kỹ năng (Lv.1–16), và Đá Tinh Luyện (1011/1013) tăng mạnh sát thương kỹ năng Thần Khí.',
            '3. Mỗi Thần Khí kèm 1 kỹ năng chủ động, thi triển ở lượt 3 và mỗi 3 lượt thi triển 1 lần.',
            '4. Đá Thần Ấn (1024) tăng trực tiếp thuộc tính (+500 HP, +50 Công/viên); số lượng tối đa phụ thuộc cấp Thần Khí. Đúc lại (200 KC) hoàn trả 100% nguyên liệu.',
        ],
    },
    {
        heading: 'Chúc Phúc & Giải Phong Ấn (Luật 116)',
        lines: [
            '1. Cấp nhân vật đạt Lv.90 mở tính năng Giải Phong Ấn và Chúc Phúc Thần Khí.',
            '2. Tăng cấp Chúc Phúc (Thạch Anh Thủy Tinh 1192 + Vàng) cộng Buff thuộc tính cho toàn thể anh hùng và tăng sát thương kỹ năng Thần Khí dựa trên % lực Công của anh hùng lực chiến thấp nhất trong đội ra trận.',
            '3. Giải Phong Ấn (Thủy Tinh Hồng Ngọc 1193) giúp kỹ năng Thần Khí có xác suất 15% → 100% tấn công thêm +1 mục tiêu địch.',
            '4. Cần Giải Phong Ấn lần đầu mới được Chúc Phúc; số lần Giải Phong Ấn quyết định giới hạn cấp Chúc Phúc tối đa (tối đa Lv.180).',
        ],
    },
    {
        heading: 'Ain Grande / Aincrad (Luật 117)',
        lines: [
            '1. Mở khóa ở Lv.90 gồm 100 tầng (mỗi tầng 10 ải) rơi Thạch Anh Thủy Tinh (1192) và Thủy Tinh Hồng Ngọc (1193).',
            '2. Khi khiêu chiến yêu cầu đội hình ra trận ≥ 5 anh hùng; kết thúc trận phải còn sống sót ≥ 5 anh hùng mới được tính vượt ải.',
            '3. Mỗi tầng có 3 rương tiến độ (ải 3, 6, 10); lần đầu nhận thưởng lớn, khiêu chiến lặp lại nhận thưởng thường.',
        ],
    },
];

const WISH_RULE_116 = [ARTIFACT_RULE[1]];
const AINCRAD_RULE_117 = [ARTIFACT_RULE[2]];

let activeUi = null;
let overview = null;
let selectedIdx = 0;
let subTab = 'level'; // 'level' | 'skill' | 'refine'
let modelFx = null;
let modelShown = '';
let modelActor = null;
/** Nút "Đến" của nhiệm vụ mở khóa, theo loại nhiệm vụ gốc. */
const TASK_TARGET = { 68: 'hook', 13: 'hook', 14: 'heroes', 67: 'summon', 3: 'arena', 9: 'risks', 4: 'hook', 57: 'shop', 79: 'treasure', 46: 'tower', 27: 'heroes', 18: 'heroes' };

/** Thần Khí đứng trên đài bằng Spine sanim_<hình dáng> (theo Ảo Hóa đang mang); chưa mở thì dùng dáng đen. */
async function showModel(ui, a) {
    const key = `${a.shape}:${a.unlocked}`;
    if (modelShown === key) return;
    modelShown = key;
    if (!modelFx) modelFx = createUiSpineOverlay(ui.root, 2, 1, { band: [740, 400] });
    const actor = await addArtifactModel(modelFx, a.shape, 364, 882, { scale: 1, locked: !a.unlocked });
    if (modelShown !== key) { if (actor) actor.done = true; return; }
    if (modelActor) modelActor.done = true;
    modelActor = actor;
}

function drawOpenTasks(ui, a) {
    const tasks = a.openTasks || [];
    const done = tasks.filter(t => t.claimed).length;
    ui.bar('LoadingBar_progress', tasks.length ? done / tasks.length * 100 : 0);
    ui.text('Text_progress_num', `${done}/${tasks.length}`);
    const list = ui.el('ListView_task');
    Object.assign(list.style, { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto' });
    list.replaceChildren(...tasks.map((t) => {
        const c = ui.clone('Panel_task');
        Object.assign(c.root.style, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
        const text = c.show('Panel_task_content');
        text.textContent = `${t.desc} (${fmtCompact(t.progress)}/${fmtCompact(t.target)})`;
        text.style.cssText += ';font:700 16px HVBV-UTM,sans-serif;color:#3b1e0a;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
        text.title = t.desc;
        const cell = itemCell({ icon: itemIcon(t.rewardItemId), quality: 5, count: fmtCompact(t.rewardCount), size: 74 });
        cell.style.cssText += ';position:absolute;left:24px;top:32px';
        c.el('Panel_item').replaceWith(cell);
        c.show('Button_go', !t.claimed && !t.claimable);
        c.show('Button_get', t.claimable);
        c.show('Image_get_over', t.claimed);
        c.click('Button_go', () => jumpTo(TASK_TARGET[t.type] || 'hook', closeMagic));
        c.click('Button_get', () => withActionLock(async () => {
            try {
                const res = await GameApi.claimArtifactOpenTask(a.id, t.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                if (res.leveledUp) {
                    const now = overview.artifacts.find(x => x.id === a.id);
                    openMagicActivate({ name: now.name, shape: now.shape, attrs: now.lvAttrs, skin: false });
                } else showToast(res.message);
            } catch (e) {
                showToast(e.message || 'Không nhận được thưởng.', true);
            }
        }));
        return c.root;
    }));
}

function renderCostSlots(ui, imgPrefix, numPrefix, costs) {
    const list = Array.isArray(costs) ? costs : [];
    for (let i = 1; i <= 2; i++) {
        const c = list[i - 1] || null;
        const imgEl = ui.el(`Image_${imgPrefix}_coin_${i}`);
        const numEl = ui.el(`Text_${numPrefix}_coin_num_${i}`);
        if (imgEl) {
            ui.show(imgEl, !!c);
            if (c) setBg(imgEl, itemIcon(c.icon || c.itemId));
        }
        if (numEl) {
            ui.show(numEl, !!c);
            if (c) {
                numEl.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.required)}`;
                numEl.style.color = Number(c.owned) >= Number(c.required) ? '#ffffff' : '#ff6b6b';
                numEl.style.width = '140px';
            }
        }
    }
}

async function openSealPopup(art) {
    const ui = await openHvbvScreen('UIMagicSeal', { touchClose: true });
    ui.hide('Panel_magic_ob_att');

    let qty = 1;
    const render = () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        const remain = Math.max(0, Number(cur.maxSealForLv || 0) - Number(cur.sealCount || 0));
        const owned = Math.max(0, Number(cur.holySealOwned || 0));
        const maxCan = Math.min(remain, owned);
        if (maxCan <= 0) qty = 0;
        else qty = Math.max(1, Math.min(qty || 1, maxCan));

        ui.text('Text_des', `Thuộc tính Thần Ấn (${cur.name})`);
        ui.text('Text_been_used', `Đã sử dụng: ${cur.sealCount}/${cur.maxSealForLv} (+500 HP, +50 Công/viên)`);
        ui.text('Text_source', `Đá Thần Ấn đang có: ${fmt(owned)}`);
        ui.text('Text_number', String(qty));
        ui.hide('TextField_number');

        const itemHost = ui.el('Panel_item');
        if (itemHost) {
            mountItem(itemHost, itemCell({
                icon: itemIcon(cur.holySealItemId || 1024),
                quality: 5,
                count: fmtCompact(owned),
                size: 112,
            }));
        }

        const list = ui.el('ListView_magic_ob_att');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.gap = '4px';
            for (const a of (cur.sealAttrs || [])) {
                const row = ui.clone('Panel_magic_ob_att');
                if (!row) continue;
                row.root.classList.remove('hvu-hide');
                row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:300px;height:56px';
                setBg(row.el('Image_magic_att_icon'), attrTex(a.icon));
                row.text('Text_magic_att', `${a.name}: ${fmtAttrVal(a)}`);
                list.appendChild(row.root);
            }
        }
        const useBtn = ui.el('Button_use');
        if (useBtn) useBtn.style.filter = maxCan <= 0 ? 'grayscale(1) brightness(.7)' : '';
    };

    ui.click('Button_minus', () => { if (qty > 1) { qty -= 1; render(); } });
    ui.click('Button_add', () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        const maxCan = Math.min(Math.max(0, cur.maxSealForLv - cur.sealCount), cur.holySealOwned);
        if (qty < maxCan) { qty += 1; render(); }
    });
    ui.click('Button_max', () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        qty = Math.min(Math.max(0, cur.maxSealForLv - cur.sealCount), cur.holySealOwned);
        render();
    });
    ui.click('Button_use', () => withActionLock(async () => {
        if (qty <= 0) {
            showToast('Không đủ Đá Thần Ấn hoặc đã đạt giới hạn cấp hiện tại.', true);
            return;
        }
        try {
            const res = await GameApi.sealOriginalArtifact(art.id, qty);
            overview = res.overview;
            await refreshState();
            qty = 1;
            render();
            renderMagic();
            showToast(res.message || 'Khảm Thần Ấn thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể khảm Thần Ấn.', true);
        }
    }));
    ui.click('Image_28', () => ui.close());
    render();
}

/** Popup Luyện Hóa Thần Khí (UIMagicSmelt.csb — TAB_ArtifactSmelt 10 công thức → 30× Huyễn Hồn Thần 1054) */
async function openSmeltPopup(wishData, onSmelted) {
    const ui = await openHvbvScreen('UIMagicSmelt', { touchClose: true });
    ui.click('Panel_touch', () => ui.close());
    ui.click('Image_9', () => ui.close());
    ui.hide('Panel_money');
    ui.text('Text_des_3', 'Luyện hóa lệnh bài Thần Khí dư nhận 30× Huyễn Hồn Thần (1054) mỗi viên');

    const recipes = wishData?.smeltRecipes || [];
    let idx = Math.max(0, recipes.findIndex(r => Number(r.owned || 0) > 0));
    if (idx < 0) idx = 0;

    const nowBox = ui.el('Panel_magic_now');
    const nextBox = ui.el('Panel_magic_next');
    const render = () => {
        const cur = recipes[idx];
        if (!cur) return;
        if (nowBox) {
            mountItem(nowBox, itemCell({
                icon: itemIcon(cur.smeltItemId),
                quality: 4,
                count: fmtCompact(cur.owned || 0),
                size: 108,
            }));
            nowBox.title = `${cur.smeltItemName} (đang có ${fmt(cur.owned)})`;
        }
        if (nextBox) {
            mountItem(nextBox, itemCell({
                icon: itemIcon(cur.targetItemId || 1054),
                quality: 5,
                count: `×${cur.targetCount}`,
                size: 108,
            }));
            nextBox.title = `${cur.targetItemName} ×${cur.targetCount}`;
        }
        const b1 = ui.el('Button_fast_get');
        if (b1) {
            const t = b1.querySelector('.hvu-text');
            if (t) t.textContent = `Đổi mẫu (${idx + 1}/${recipes.length})`;
        }
        const b2 = ui.el('Button_fast_to');
        if (b2) {
            const t = b2.querySelector('.hvu-text');
            if (t) t.textContent = 'Luyện Hóa ×1';
            b2.style.filter = Number(cur.owned || 0) > 0 ? '' : 'grayscale(0.8) brightness(0.8)';
        }
    };

    ui.click('Button_fast_get', () => {
        if (!recipes.length) return;
        idx = (idx + 1) % recipes.length;
        render();
    });
    ui.click('Button_fast_to', () => withActionLock(async () => {
        const cur = recipes[idx];
        if (!cur || Number(cur.owned || 0) <= 0) {
            showToast(`Chưa có ${cur?.smeltItemName || 'nguyên liệu'} để luyện hóa.`, true);
            return;
        }
        try {
            const fresh = await GameApi.smeltOriginalArtifact(cur.smeltItemId, 1);
            if (typeof onSmelted === 'function') await onSmelted(fresh);
            await refreshState();
            showToast(fresh.message || 'Luyện hóa thành công!');
            ui.close();
        } catch (e) {
            showToast(e.message || 'Không thể luyện hóa.', true);
        }
    }));
    render();
}

/** Màn Ain Grande / Aincrad (UIMagicWishFight.csb — TAB_AinGrandeLevel 100 tầng × 10 ải, Luật 117) */
export async function openAincradPopup(onUpdated) {
    let ain = null;
    try {
        ain = await GameApi.getOriginalAincrad();
    } catch (e) {
        showToast(e.message || 'Không tải được Ain Grande.', true);
        return;
    }

    const ui = await openHvbvScreen('UIMagicWishFight', { touchClose: false });
    ['Panel_touch', 'Panel_pass_show_root', 'Panel_pass_show_root_2', 'Panel_box',
        'Panel_listview', 'Button_shop', 'Panel_firework_effect_1', 'Panel_firework_effect_2',
        'Panel_firework_effect_3', 'Panel_yun_effect']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    ui.click('Button_back', () => ui.close());
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy Tắc Ain Grande', sections: AINCRAD_RULE_117 }));

    const board = document.createElement('div');
    board.className = 'hvu cl-aincrad-board';
    board.style.cssText = 'left:36px;bottom:296px;width:648px;height:690px;padding:16px;border-radius:16px;'
        + 'background:rgba(15,18,38,.9);border:2px solid #d4af5a;display:flex;flex-direction:column;gap:12px;z-index:16;box-sizing:border-box;overflow-y:auto';
    ui.root.appendChild(board);

    const renderAin = () => {
        if (!ain) return;
        const pDes = ui.el('Text_pass_des');
        if (pDes) {
            pDes.textContent = `Ain Grande • Tầng ${ain.currentFloor}/${ain.maxFloor} (Đã vượt ${ain.clearedStagesInFloor}/${ain.totalStagesInFloor} ải)`;
            pDes.style.width = '460px';
            pDes.style.left = '-40px';
            pDes.style.justifyContent = 'center';
            pDes.style.fontSize = '17px';
        }
        const tTime = ui.el('Text_time');
        if (tTime) {
            tTime.textContent = ain.unlocked
                ? `Thạch Anh (1192): ${fmtCompact(ain.stone1192Owned)} • Hồng Ngọc (1193): ${fmtCompact(ain.stone1193Owned)}`
                : `Mở khóa ở cấp nhân vật Lv.${ain.unlockRoleLv} (hiện Lv.${ain.playerLevel})`;
            tTime.style.width = '560px';
            tTime.style.left = '80px';
            tTime.style.justifyContent = 'center';
            tTime.style.fontSize = '16px';
            tTime.style.color = '#ffe873';
        }
        const fTxt = ui.el('Text_fight');
        if (fTxt) fTxt.textContent = ain.clearedStagesInFloor >= 10 ? 'Tầng Kế Tiếp' : `Đánh ${ain.nextStageName}`;

        board.innerHTML = '';
        const summary = document.createElement('div');
        summary.style.cssText = 'padding:12px 14px;border-radius:12px;background:rgba(30,41,59,.88);border:1px solid rgba(250,204,21,.45);color:#fff8dc;font:700 16px/1.45 HVBV-UTM,sans-serif';
        summary.innerHTML = `
            <div style="font-size:19px;color:#fde047">Tầng ${ain.currentFloor} • Kế tiếp: ${escapeHtml(ain.nextStageName)} (${ain.nextStageWaveCount} đợt địch)</div>
            <div style="margin-top:4px;font-size:15px;color:#cbd5e1">Lực chiến đề nghị: <b style="color:#7dd3fc">${fmt(ain.recommendFight)}</b> • Tầng cao nhất đã vượt: <b style="color:#86efac">${ain.highestClearedFloor}</b></div>
            <div style="margin-top:4px;font-size:14px;color:#fca5a5">Điều kiện Luật 117: Cấp ≥ ${ain.unlockRoleLv}, ra trận ≥ ${ain.minHeroRequired} anh hùng &amp; cuối trận sống sót ≥ ${ain.minHeroRequired} anh hùng.</div>
        `;
        board.appendChild(summary);

        // Tiến độ 10 ải trong tầng
        const stagesRow = document.createElement('div');
        stagesRow.style.cssText = 'display:grid;grid-template-columns:repeat(5,1fr);gap:8px';
        for (let i = 1; i <= 10; i++) {
            const done = i <= ain.clearedStagesInFloor;
            const cur = i === ain.clearedStagesInFloor + 1;
            const pill = document.createElement('div');
            pill.style.cssText = `padding:10px 6px;border-radius:10px;text-align:center;font:800 15px HVBV-UTM,sans-serif;`
                + `background:${done ? 'rgba(22,101,52,.85)' : cur ? 'rgba(180,83,9,.9)' : 'rgba(30,41,59,.7)'};`
                + `border:2px solid ${done ? '#4ade80' : cur ? '#fde047' : '#475569'};color:${done ? '#bbf7d0' : cur ? '#fffbeb' : '#94a3b8'}`;
            pill.textContent = done ? `Ải ${i} ✓` : `Ải ${i}`;
            stagesRow.appendChild(pill);
        }
        board.appendChild(stagesRow);

        // 3 Rương tiến độ mốc 3 / 6 / 10 (Luật 117 #6)
        const boxTitle = document.createElement('div');
        boxTitle.style.cssText = 'font:900 17px HVBV-UTM,sans-serif;color:#ffe873;margin-top:4px';
        boxTitle.textContent = 'Rương Tiến Độ Tầng (Thưởng 1192 Thạch Anh & 1193 Hồng Ngọc)';
        board.appendChild(boxTitle);

        const boxesWrap = document.createElement('div');
        boxesWrap.style.cssText = 'display:flex;gap:10px';
        (ain.boxes || []).forEach(b => {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'hvu-clickable';
            btn.style.cssText = `flex:1;padding:12px 8px;border-radius:12px;border:2px solid ${b.claimable ? '#fde047' : b.claimed ? '#4ade80' : '#475569'};`
                + `background:${b.claimable ? 'linear-gradient(180deg,#d97706,#92400e)' : b.claimed ? 'rgba(20,83,45,.75)' : 'rgba(30,41,59,.8)'};`
                + 'color:#fff;font:800 15px/1.35 HVBV-UTM,sans-serif;cursor:pointer';
            btn.innerHTML = `<div>Rương Ải ${b.requireStage}</div><div style="font-size:13px;color:${b.claimable ? '#fef08a' : '#cbd5e1'}">${b.claimed ? 'Đã nhận' : b.claimable ? (b.firstTime ? 'Nhận (Lần đầu)!' : 'Nhận ngay!') : 'Chưa đạt'}</div>`;
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (!b.claimable) {
                    showToast(b.claimed ? 'Rương này đã nhận.' : `Cần vượt ải ${b.requireStage} để nhận rương.`, true);
                    return;
                }
                withActionLock(async () => {
                    try {
                        ain = await GameApi.claimOriginalAincradBox(b.boxIndex);
                        renderAin();
                        if (typeof onUpdated === 'function') await onUpdated();
                        await refreshState();
                        showToast(ain.message || 'Đã nhận rương Ain Grande!');
                    } catch (err) {
                        showToast(err.message || 'Không nhận được rương.', true);
                    }
                });
            };
            boxesWrap.appendChild(btn);
        });
        board.appendChild(boxesWrap);
    };

    ui.click('Button_fight', () => withActionLock(async () => {
        try {
            const res = await GameApi.challengeOriginalAincrad();
            ain = res.overview || ain;
            if (res.battle) {
                await playBattle(res.battle, { host: document.getElementById('classicRoot'), ground: 5006 });
            }
            renderAin();
            if (typeof onUpdated === 'function') await onUpdated();
            await refreshState();
            showToast(res.message || (res.survivalMet ? 'Vượt ải thành công!' : 'Chưa đạt điều kiện vượt ải.'), !res.survivalMet);
        } catch (err) {
            showToast(err.message || 'Không thể khiêu chiến Ain Grande.', true);
        }
    }));

    renderAin();
}

/** Màn Giải Phong Ấn & Chúc Phúc Thần Khí (UIMagicWish.csb — TAB_ArtifactReopen & TAB_ArtifactBlessing, Luật 116) */
async function openMagicWishPopup(onChanged) {
    let wish = null;
    try {
        wish = await GameApi.getOriginalArtifactWish();
    } catch (e) {
        showToast(e.message || 'Không tải được Chúc Phúc Thần Khí.', true);
        return;
    }

    const ui = await openHvbvScreen('UIMagicWish', { touchClose: false });
    ['Panel_magic_ob_att', 'Panel_wish', 'Panel_unseal', 'Panel_max', 'Panel_effect_up', 'Button_skill_show']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy Tắc Chúc Phúc & Giải Phong Ấn', sections: WISH_RULE_116 }));

    // Khung điều khiển Giải Phong Ấn + Chúc Phúc + Ain Grande + Luyện Hóa đặt gọn trong vùng dưới Panel_culture (Image_5)
    const panel = document.createElement('div');
    panel.className = 'hvu cl-magic-wish-panel';
    panel.style.cssText = 'left:30px;bottom:192px;width:660px;height:366px;padding:12px 14px;border-radius:16px;'
        + 'background:rgba(20,16,38,.94);border:2px solid #d4af5a;display:flex;flex-direction:column;gap:8px;z-index:18;box-sizing:border-box';
    ui.root.appendChild(panel);

    const renderWish = () => {
        if (!wish) return;
        ui.text('Text_all_wish', 'Chúc phúc');
        ui.text('Text_all_lv', `Lv.${wish.blessingLv}/${wish.blessingCapForReopen || 0}`);

        // 5 Thần Khí quanh vòng tròn (Panel_magic_1..5)
        const extras = wish.magicExtraTargets || [];
        for (let i = 1; i <= 5; i++) {
            const p = ui.el(`Panel_magic_${i}`);
            if (!p) continue;
            const m = extras[i - 1];
            const showImg = p.querySelector('[data-n="Image_magic_show"]');
            if (showImg && m) setBg(showImg, `${ICON_MAGIC}magic_${m.icon || (60000 + i)}.png`);
            const noOpen = p.querySelector('[data-n="Image_no_open"]');
            if (noOpen) ui.show(noOpen, !m || Number(m.extraTargetBps || 0) <= 0);
            const badge = p.querySelector('[data-n="Image_magic_unseal"]');
            if (badge) {
                badge.textContent = m && m.extraTargetBps > 0 ? `+1 mục tiêu ${Math.round(m.extraTargetBps / 100)}%` : 'Chưa giải phong';
                badge.style.display = 'flex';
                badge.style.alignItems = 'center';
                badge.style.justifyContent = 'center';
                badge.style.color = '#ffe873';
                badge.style.font = '800 13px HVBV-UTM,sans-serif';
                badge.style.textShadow = '0 1px 2px #000';
            }
        }

        const blessAttrTxt = (wish.blessingAttrs || []).map(x => `${x.name} ${fmtAttrVal(x)}`).join(' • ') || 'Chưa kích hoạt';
        const reopenCostTxt = (wish.reopenCost || []).map(c => `${c.name}: ${fmtCompact(c.owned)}/${fmtCompact(c.required)}`).join(' • ') || 'Tối đa';
        const blessCostTxt = (wish.blessingCost || []).map(c => `${c.name}: ${fmtCompact(c.owned)}/${fmtCompact(c.required)}`).join(' • ') || 'Tối đa';

        panel.innerHTML = `
            <div style="display:flex;justify-content:space-between;align-items:center;gap:8px">
                <div style="color:#fde047;font:900 18px HVBV-UTM,sans-serif">Giải Phong Ấn: Bậc ${wish.reopenLv}/${wish.maxReopenLv} • Chúc Phúc: Lv.${wish.blessingLv}/${wish.blessingCapForReopen}</div>
                <div style="display:flex;gap:6px">
                    <button type="button" class="cl-wish-ain-btn hvu-clickable" style="padding:5px 10px;border-radius:8px;border:1.5px solid #38bdf8;background:#0369a1;color:#fff;font:800 14px HVBV-UTM,sans-serif;cursor:pointer">Ain Grande</button>
                    <button type="button" class="cl-wish-smelt-btn hvu-clickable" style="padding:5px 10px;border-radius:8px;border:1.5px solid #c084fc;background:#6b21a8;color:#fff;font:800 14px HVBV-UTM,sans-serif;cursor:pointer">Luyện Hóa</button>
                </div>
            </div>
            <div style="padding:8px 10px;border-radius:10px;background:rgba(30,41,59,.85);color:#e2e8f0;font:700 14px/1.38 HVBV-UTM,sans-serif">
                <div><b style="color:#7dd3fc">Hiệu quả Giải Phong Ấn kế:</b> ${escapeHtml(wish.nextReopenDesc || '')} (Yêu cầu Lv.${wish.nextReopenNeedRoleLv})</div>
                <div style="margin-top:3px"><b style="color:#86efac">Buff Chúc Phúc toàn đội (I2):</b> ${escapeHtml(blessAttrTxt)} • <b style="color:#fde047">ST kỹ năng +${(Number(wish.blessingAttGetBps || 0) / 100).toFixed(1)}%</b> Công tướng yếu nhất (Luật 116)</div>
            </div>
            <div style="display:flex;gap:10px;flex:1">
                <div style="flex:1;padding:10px;border-radius:12px;background:rgba(69,10,10,.55);border:1.5px solid #f87171;display:flex;flex-direction:column;justify-content:space-between;gap:6px">
                    <div style="color:#fecaca;font:800 15px HVBV-UTM,sans-serif">Giải Phong Ấn (1193)</div>
                    <div style="color:#fff;font:700 13px HVBV-UTM,sans-serif">${escapeHtml(reopenCostTxt)}</div>
                    <button type="button" class="cl-wish-reopen-btn hvu-clickable" style="padding:9px;border-radius:10px;border:2px solid #fca5a5;background:${wish.canReopen ? 'linear-gradient(180deg,#dc2626,#991b1b)' : '#475569'};color:#fff;font:900 16px HVBV-UTM,sans-serif;cursor:pointer">Giải Phong Ấn</button>
                </div>
                <div style="flex:1;padding:10px;border-radius:12px;background:rgba(20,83,45,.5);border:1.5px solid #4ade80;display:flex;flex-direction:column;justify-content:space-between;gap:6px">
                    <div style="color:#bbf7d0;font:800 15px HVBV-UTM,sans-serif">Chúc Phúc (1192 + Vàng)</div>
                    <div style="color:#fff;font:700 13px HVBV-UTM,sans-serif">${escapeHtml(blessCostTxt)}</div>
                    <button type="button" class="cl-wish-bless-btn hvu-clickable" style="padding:9px;border-radius:10px;border:2px solid #86efac;background:${wish.canBless ? 'linear-gradient(180deg,#16a34a,#166534)' : '#475569'};color:#fff;font:900 16px HVBV-UTM,sans-serif;cursor:pointer">Chúc Phúc +1</button>
                </div>
            </div>
            <div style="text-align:center;color:#cbd5e1;font:700 13px HVBV-UTM,sans-serif">
                Thạch Anh (1192): ${fmt(wish.stone1192Owned)} • Hồng Ngọc (1193): ${fmt(wish.stone1193Owned)} • Huyễn Hồn Thần (1054): ${fmt(wish.token1054Owned)}
            </div>
        `;

        panel.querySelector('.cl-wish-reopen-btn')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    wish = await GameApi.reopenOriginalArtifact();
                    renderWish();
                    if (typeof onChanged === 'function') await onChanged();
                    await refreshState();
                    showToast(wish.message || 'Giải Phong Ấn thành công!');
                } catch (err) {
                    showToast(err.message || 'Chưa đủ điều kiện Giải Phong Ấn.', true);
                }
            });
        });
        panel.querySelector('.cl-wish-bless-btn')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    wish = await GameApi.blessOriginalArtifact();
                    renderWish();
                    if (typeof onChanged === 'function') await onChanged();
                    await refreshState();
                    showToast(wish.message || 'Chúc Phúc thành công!');
                } catch (err) {
                    showToast(err.message || 'Chưa đủ điều kiện Chúc Phúc.', true);
                }
            });
        });
        panel.querySelector('.cl-wish-ain-btn')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            openAincradPopup(async () => {
                wish = await GameApi.getOriginalArtifactWish();
                renderWish();
                if (typeof onChanged === 'function') await onChanged();
            });
        });
        panel.querySelector('.cl-wish-smelt-btn')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            openSmeltPopup(wish, async (fresh) => {
                wish = fresh;
                renderWish();
                if (typeof onChanged === 'function') await onChanged();
            });
        });
    };

    renderWish();
}

function renderMagic() {
    if (!activeUi || !overview) return;
    const ui = activeUi;
    const artifacts = overview.artifacts || [];
    if (!artifacts.length) return;
    if (selectedIdx < 0 || selectedIdx >= artifacts.length) selectedIdx = 0;
    const a = artifacts[selectedIdx];
    const owned = !!a.unlocked;

    ui.text('Text_magic_name', `${a.displayName || a.name}${owned && a.lv > 1 ? ` +${a.lv}` : ''}`);
    showModel(ui, a);

    // Khung hiển thị ảnh Thần Khí chuẩn magic_60001..60005.png + huy hiệu Đang xuất chiến
    const stage = ui.el('Panel_model');
    if (stage) {
        stage.innerHTML = '';
        if (owned) {
            // Bản gốc chọn Thần Khí ra trận ở màn đội hình; giữ thêm lối tắt này ở đây
            const tag = document.createElement('div');
            tag.className = 'hvu-clickable';
            tag.dataset.n = 'Button_magic_equip'; // journey-routes.js chỉ tới nút này
            tag.style.cssText = `position:absolute;left:10px;bottom:-46px;width:180px;text-align:center;padding:5px 0;border-radius:12px;pointer-events:auto;cursor:pointer;z-index:6;`
                + `background:${a.equipped ? 'linear-gradient(180deg,#f59e0b,#b45309)' : 'linear-gradient(180deg,#4b5563,#1f2937)'};`
                + 'border:2px solid #fff3c4;color:#fff;font:800 17px HVBV-UTM,sans-serif;box-shadow:0 2px 8px rgba(0,0,0,.55)';
            tag.textContent = a.equipped ? '★ Đang xuất chiến' : 'Cho ra trận';
            tag.onclick = () => toggleEquip(a);
            stage.appendChild(tag);
            stage.style.pointerEvents = 'auto';
            stage.style.zIndex = '6';
        }
    }

    // Chế độ Chưa mở khóa vs Đã mở khóa
    ui.show('Panel_task_all', !owned);
    ui.show('Panel_culture', owned);

    if (!owned) {
        ui.hide('Panel_obtain');
        ui.hide('Panel_task');
        ui.hide('Image_skill_bonus_bg');
        drawOpenTasks(ui, a);
        ui.show('Panel_magic_skill');
        if (a.skillIcon) setBg(ui.el('Image_magic_skill'), `${ICON_SKILL}skill_${a.skillIcon}.png`);
        ui.text('Text_magic_skill_name', `${a.skillName} (Lv.1)`);
        ui.text('Text_magic_skill_des', a.skillDesc || '');
        return;
    }

    // ---- Đã mở khóa: 3 tab bồi dưỡng + 3 nút phụ (Đúc lại / Trang bị / Thần Ấn)
    ui.show('Button_refine', true);
    ['Button_recast', 'Button_magically', 'Button_seal'].forEach((bn) => {
        const b = ui.el(bn);
        if (b) {
            ui.show(b, true);
            b.style.bottom = '732px';
        }
    });
    ui.text('Text_recast', 'Đúc lại');
    ui.text('Text_magically', 'Ảo hóa');
    ui.text('Text_seal', 'Thần Ấn');

    // Khung cộng dồn Tinh Luyện / Tổng thuộc tính toàn đội phía trên 3 tab
    ui.show('Image_skill_bonus_bg', true);
    ui.text('Text_skill_bonus_des', `Tổng thuộc tính toàn bộ Thần Khí (${artifacts.filter(x => x.unlocked).length}/5 đã mở)`);
    const bonusList = ui.el('ListView_skill_bonus');
    if (bonusList) {
        bonusList.innerHTML = '';
        bonusList.style.display = 'grid';
        bonusList.style.gridTemplateColumns = 'repeat(2, 1fr)';
        bonusList.style.gap = '2px 8px';
        bonusList.style.padding = '4px 12px';
        bonusList.style.overflowY = 'auto';
        const totals = overview.totalTeamAttrs || [];
        for (const attr of totals) {
            const item = document.createElement('div');
            item.style.cssText = 'display:flex;align-items:center;gap:6px;font:700 16px system-ui;color:#fff6d6;text-shadow:0 1px 2px #000';
            item.innerHTML = `<span style="display:inline-block;width:22px;height:22px;background:url('${attrTex(attr.icon)}') center/contain no-repeat"></span>`
                + `<span>${attr.name}: <b style="color:#7ef7a0">${fmtAttrVal(attr)}</b></span>`;
            bonusList.appendChild(item);
        }
    }

    // Nổi bật tab đang chọn — khớp đúng tên panel trong UIMagic.json (Panel_level_up / Panel_skill_lv / Panel_refine)
    [
        { key: 'level', btn: 'Button_level_up', panel: 'Panel_level_up' },
        { key: 'skill', btn: 'Button_skill', panel: 'Panel_skill_lv' },
        { key: 'refine', btn: 'Button_refine', panel: 'Panel_refine' },
    ].forEach(t => {
        const active = subTab === t.key;
        ui.show(t.panel, active);
        const btn = ui.el(t.btn);
        if (btn) btn.style.filter = active ? 'brightness(1.25) saturate(1.15)' : 'brightness(.78)';
    });

    ui.hide('Text_max');
    ui.hide('Button_stop');
    ui.hide('Panel_1');

    // ---- TAB 1: TĂNG CẤP (Lv 1..70)
    if (subTab === 'level') {
        const maxed = a.lv >= a.maxLv;
        const titleDes = ui.text('Text_all_att_des', `Cấp Thần Khí: Lv.${a.lv}/${a.maxLv} (Mốc KN Lv.${a.maxSkillForLv} • Tinh Luyện Lv.${a.maxRefineForLv})`);
        if (titleDes) {
            titleDes.style.left = '60px';
            titleDes.style.width = '600px';
            titleDes.style.textAlign = 'center';
            titleDes.style.fontSize = '20px';
            titleDes.style.fontWeight = '700';
            titleDes.style.color = '#5e2e0a';
            titleDes.style.textShadow = 'none';
        }
        const attrHost = ui.el('ListView_magic_all_ob');
        if (attrHost) {
            attrHost.innerHTML = '';
            attrHost.style.display = 'flex';
            attrHost.style.alignItems = 'center';
            attrHost.style.justifyContent = 'center';
            attrHost.style.gap = '18px';
            const fmtWithIcons = (arr) => (arr || []).map(x => `<span style="display:inline-flex;align-items:center;gap:4px"><span style="display:inline-block;width:18px;height:18px;background:url('${attrTex(x.icon)}') center/contain no-repeat"></span>${x.name} ${fmtAttrVal(x)}</span>`).join('  •  ');
            const curHtml = fmtWithIcons(a.lvAttrs) || 'HP +0  •  Công +0';
            const nxtHtml = maxed ? 'Đạt cấp tối đa' : (fmtWithIcons(a.nextLvAttrs) || curHtml);
            const box = document.createElement('div');
            box.style.cssText = 'text-align:center;font:700 17px/1.35 system-ui;color:#fff6d6;text-shadow:0 1px 2px #000;background:rgba(48,25,10,0.82);border:1px solid rgba(255,216,122,0.4);border-radius:10px;padding:4px 16px';
            box.innerHTML = `<div style="display:flex;align-items:center;justify-content:center;gap:8px;flex-wrap:wrap"><span>Hiện tại:</span><span style="color:#7ef7a0;display:inline-flex;align-items:center;gap:8px">${curHtml}</span></div>`
                + `<div style="font-size:15px;color:#ffd87a;display:flex;align-items:center;justify-content:center;gap:8px;flex-wrap:wrap;margin-top:2px"><span>Cấp kế (Lv.${Math.min(a.maxLv, a.lv + 1)}):</span><span style="display:inline-flex;align-items:center;gap:8px">${nxtHtml}</span></div>`;
            attrHost.appendChild(box);
        }
        const pct = maxed ? 100 : Math.min(100, Math.round((Number(a.exp || 0) * 100) / Math.max(1, Number(a.expNeed || 1))));
        ui.bar('LoadingBar_magic_all_ob', pct);
        ui.text('Text_magic_all_num', maxed ? 'MAX' : `${fmt(a.exp)}/${fmt(a.expNeed)}`);
        renderCostSlots(ui, 'level_up', 'level', a.lvCost);
        ui.show('Button_use_lv_up', !maxed);
        ui.show('Button_one_click_lvup', !maxed);
        ui.text('Text_use_lv_up', 'Tăng cấp');
        ui.text('Text_one_click_lvup', 'Tăng nhanh');
        const btnUse = ui.el('Button_use_lv_up');
        if (btnUse) btnUse.style.left = '155px';
        const btnAuto = ui.el('Button_one_click_lvup');
        if (btnAuto) btnAuto.style.left = '420px';
        ui.show('Text_max', maxed);

        const doLevelUp = (oneKey) => withActionLock(async () => {
            try {
                const res = await GameApi.levelUpOriginalArtifact(a.id, oneKey);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Nâng cấp Thần Khí thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể nâng cấp Thần Khí.', true);
            }
        });
        ui.click('Button_use_lv_up', () => doLevelUp(false));
        ui.click('Button_one_click_lvup', () => doLevelUp(true));
    }

    // ---- TAB 2: KỸ NĂNG (Lv 1..16 + mốc Lv 4/8/12/16)
    if (subTab === 'skill') {
        const maxed = a.skillLv >= a.maxSkillTotal;
        const gated = !maxed && a.skillLv >= a.maxSkillForLv;
        if (a.skillIcon) setBg(ui.el('Image_skill_icon'), `${ICON_SKILL}skill_${a.skillIcon}.png`);
        const skTitle = ui.text('Text_skill_att_name', `${a.skillName} • Lv.${a.skillLv}/${a.maxSkillTotal}`);
        if (skTitle) {
            skTitle.style.width = '480px';
            skTitle.style.color = '#6e2b04';
            skTitle.style.fontWeight = '900';
            skTitle.style.textShadow = 'none';
        }
        const desEl = ui.text('Text_skill_att_des', String(a.skillDesc || '').replace(/[{}]/g, ''));
        if (desEl) {
            desEl.style.width = '510px';
            desEl.style.fontSize = '17px';
            desEl.style.lineHeight = '1.28';
            desEl.style.color = '#3b1e0a';
            desEl.style.fontWeight = '700';
            desEl.style.textShadow = 'none';
        }
        ui.hide('Text_seal_des');
        ui.hide('Text_wish_des');
        ui.hide('Text_look_skill');
        ui.hide('Image_skill_add');
        ui.hide('Image_seal');

        renderCostSlots(ui, 'skill', 'skill', a.skillCost);
        ui.show('Panel_lv_up_cost', !maxed && !gated);
        ui.show('Button_skill_lv_up', !maxed && !gated);
        ui.text('Text_skill_lv_up', 'Nâng kỹ năng');
        ui.show('Text_no_lv_up', gated);
        if (gated) {
            const noLv = ui.text('Text_no_lv_up', `Tăng cấp Thần Khí để mở giới hạn Kỹ năng (tối đa Lv.${a.maxSkillForLv})`);
            if (noLv) { noLv.style.left = '80px'; noLv.style.width = '560px'; noLv.style.textAlign = 'center'; noLv.style.fontWeight = '700'; noLv.style.color = '#8a260a'; noLv.style.textShadow = 'none'; }
        }
        ui.show('Text_max', maxed);

        ui.click('Button_skill_lv_up', () => withActionLock(async () => {
            try {
                const res = await GameApi.skillUpOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Nâng cấp kỹ năng thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể nâng cấp kỹ năng.', true);
            }
        }));
    }

    // ---- TAB 3: TINH LUYỆN (Lv 0..210)
    if (subTab === 'refine') {
        const maxed = a.refineLv >= a.maxRefineTotal;
        const gated = !maxed && a.refineLv >= a.maxRefineForLv;
        ui.show('Panel_refine_now', true);
        ui.show('Panel_refine_next', !maxed);
        ui.show('Image_arrow', !maxed);

        const rNow = ui.text('Text_refine_lv', `Tinh Luyện Lv.${a.refineLv}/${a.maxRefineTotal}`);
        if (rNow) rNow.style.width = '220px';
        const curRefTxt = (a.refineAttrs || []).slice(0, 2).map(x => `${x.name} ${fmtAttrVal(x)}`).join(' • ') || 'Chưa tinh luyện';
        const rCurAtt = ui.text('Text_skill_hurt_att', curRefTxt);
        if (rCurAtt) { rCurAtt.style.width = '230px'; rCurAtt.style.fontSize = '17px'; }

        if (!maxed) {
            const rNxt = ui.text('Text_refine_lv_next', `Tinh Luyện Lv.${a.refineLv + 1}`);
            if (rNxt) rNxt.style.width = '220px';
            const nxtRefTxt = (a.nextRefineAttrs || []).slice(0, 2).map(x => `${x.name} ${fmtAttrVal(x)}`).join(' • ');
            const rNxtAtt = ui.text('Text_skill_hurt_att_next', nxtRefTxt || curRefTxt);
            if (rNxtAtt) { rNxtAtt.style.width = '230px'; rNxtAtt.style.fontSize = '17px'; }
        }

        renderCostSlots(ui, 'refine', 'refine', a.refineCost);
        ui.show('Panel_refine_cost', !maxed && !gated);
        ui.show('Button_refine_lv_up', !maxed && !gated);
        ui.text('Text_refine_lv_up', 'Tinh Luyện');
        ui.show('Text_notice', gated);
        if (gated) {
            const nt = ui.text('Text_notice', `Tăng cấp Thần Khí để mở tiếp Tinh Luyện (tối đa Lv.${a.maxRefineForLv})`);
            if (nt) { nt.style.left = '80px'; nt.style.width = '560px'; nt.style.textAlign = 'center'; nt.style.fontWeight = '700'; nt.style.color = '#8a260a'; nt.style.textShadow = 'none'; }
        }
        ui.show('Text_max', maxed);

        ui.click('Button_refine_lv_up', () => withActionLock(async () => {
            try {
                const res = await GameApi.refineOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Tinh Luyện thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể Tinh Luyện.', true);
            }
        }));
    }

    // 3 nút phụ bên phải
    ui.click('Button_seal', () => openSealPopup(a));
    ui.click('Button_magically', () => openSkins(a));
    ui.click('Button_recast', async () => {
        const ok = await openComicConfirmModal({
            title: `Đúc lại ${a.name}`,
            desc: `Tốn 200 Kim Cương để đặt lại [${a.name}] về Lv.1 và hoàn trả 100% nguyên liệu đã tiêu hao?`,
            confirmLabel: 'Đúc lại',
            confirmTone: 'red',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.recastOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message);
            } catch (e) {
                showToast(e.message || 'Không thể đúc lại Thần Khí.', true);
            }
        });
    });
}

const toggleEquip = (a) => withActionLock(async () => {
    try {
        const res = await GameApi.equipOriginalArtifact(a.equipped ? 0 : a.id);
        overview = res.overview;
        await refreshState();
        renderMagic();
        window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
        showToast(res.message);
    } catch (e) {
        showToast(e.message || 'Không thể đổi trạng thái trang bị.', true);
    }
});

const reload = async () => {
    overview = await GameApi.getOriginalArtifacts();
    renderMagic();
};

const openSkins = (a) => openArtifactSkins(a, overview.artifacts, {
    onChanged: reload,
    openSmelt: async (done) => {
        try {
            openSmeltPopup(await GameApi.getOriginalArtifactWish(), done);
        } catch (e) {
            showToast(e.message || 'Không mở được Hồ Tôi Luyện.', true);
        }
    },
});

export async function openMagic() {
    closeMagic();
    overview = await GameApi.getOriginalArtifacts();
    const ui = await openHvbvScreen('UIMagic', { touchClose: false });
    activeUi = ui;
    subTab = 'level';

    const eqIdx = (overview.artifacts || []).findIndex(a => a.equipped);
    selectedIdx = eqIdx >= 0 ? eqIdx : 0;

    ['Image_18add', 'Panel_effect_wish', 'Button_model_show', 'Panel_magic_ob_att',
        'Panel_task_content', 'Panel_skill_bonus', 'Panel_skill_add', 'Image_seal']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    // Hiển thị nút Chúc Phúc / Giải Phong Ấn / Ain Grande (Button_wish trên UIMagic.json)
    const wishBtn = ui.el('Button_wish');
    if (wishBtn) {
        ui.show(wishBtn, true);
        wishBtn.title = 'Giải Phong Ấn, Chúc Phúc Thần Khí & Ain Grande (Luật 116 & 117)';
        const wt = wishBtn.querySelector('.hvu-text');
        if (wt) wt.textContent = 'Chúc Phúc';
        ui.click(wishBtn, () => openMagicWishPopup(async () => {
            overview = await GameApi.getOriginalArtifacts();
            renderMagic();
        }));
    }

    ui.click('Button_left', () => {
        const len = (overview?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx - 1 + len) % len;
        renderMagic();
    });
    ui.click('Button_right', () => {
        const len = (overview?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx + 1) % len;
        renderMagic();
    });
    ui.click('Button_level_up', () => { subTab = 'level'; renderMagic(); });
    ui.click('Button_skill', () => { subTab = 'skill'; renderMagic(); });
    ui.click('Button_refine', () => { subTab = 'refine'; renderMagic(); });
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy tắc Thần Khí', sections: ARTIFACT_RULE }));

    const backBtn = document.createElement('div');
    backBtn.className = 'hvu hvu-btn hvu-clickable';
    backBtn.style.cssText = `left:16px;bottom:102px;width:112px;height:58px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:25`;
    backBtn.onclick = () => {
        closeMagic();
        document.dispatchEvent(new CustomEvent('classic:return-city'));
    };
    ui.root.appendChild(backBtn);

    renderMagic();
    return ui;
}

export function closeMagic() {
    modelFx?.dispose();
    modelFx = null;
    modelActor = null;
    modelShown = '';
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
