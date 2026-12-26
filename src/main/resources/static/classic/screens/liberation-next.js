// Classic — E1 Giải Phóng 13★ → 23★ chuẩn APK (UIMyHeroNextRasie.json & UIMyHeroNextUp.json)
// Nối 100% /api/original-heroes/liberation/{id}/next/** (TAB_ElevateStar sao 13..23, dùng lại cơ chế phôi/Búp Bê/khóa của Thức Tỉnh).

import { itemCell, mountItem, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { openNativeFodderPicker } from './original-hero-popups.js';
import { playLevelUpSfx } from '../engine/audio.js';

const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HERO_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const RACE_TEX = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    7: 'common_382.png',
};
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function matchesFodderCandidate(req, cand, targetOriginalHeroId) {
    if (Number(cand.stars) !== Number(req.requiredStars)) return false;
    if (req.matchKind === 'SELF') return Number(cand.originalHeroId) === Number(targetOriginalHeroId);
    if (req.matchKind === 'SPECIFIC_HERO') return Number(cand.originalHeroId) === Number(req.targetValue);
    if (req.matchKind === 'SAME_RACE') return Number(cand.race) === Number(req.targetValue);
    if (req.matchKind === 'ANY_RACE') return true;
    return false;
}

function matchesDollCandidate(req, doll) {
    if (Number(doll.stars ?? doll.star) !== Number(req.requiredStars)) return false;
    if (req.matchKind === 'SAME_RACE') return Number(doll.race) === 0 || Number(doll.race) === Number(req.targetValue);
    if (req.matchKind === 'ANY_RACE') return true;
    return false;
}

// =====================================================================
// 1. Popup Mở Khóa Hồn Hỏa — UIMyHeroNextRasie.json (TAB_ElevateStar 13..16 & 18..21)
// =====================================================================
export async function openNextStarRaisePopup({ instanceId, status, step, onAdvanced }) {
    const ui = await openHvbvScreen('UIMyHeroNextRasie', { touchClose: true });
    ui.hide('Panel_change');
    ui.show('Panel_unlock', true);
    ['Panel_main_star', 'Panel_star_high', 'Image_line_1', 'Image_line_2', 'Text_level', 'Panel_cost', 'Panel_cost1'].forEach(n => ui.hide(n));

    const titleEl = ui.el('Image_title');
    if (titleEl) {
        titleEl.style.backgroundImage = 'none';
        titleEl.innerHTML = `<div class="hvu hvu-text" style="inset:0;width:100%;height:100%;justify-content:center;align-items:center;font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">Giải Phóng • Hồn Hỏa ${step.stepIndex}/4</div>`;
    }

    const preview = status.nextStepPreview;
    const reqs = (preview?.requirements && preview.requirements.length) ? preview.requirements : (step.fodderRequirements || []);
    const heroCandidates = preview?.candidates || [];
    const dollCandidates = preview?.itemCandidates || [];
    const needStones = Number(preview?.breakthroughStoneCost ?? preview?.breakthroughStonesCost ?? step.stoneCost ?? 0);
    const haveStones = Number(preview?.breakthroughStoneOwned ?? preview?.playerBreakthroughStones ?? 0);
    const need1032 = Number(preview?.soulEssenceCost ?? preview?.soulCoinCost ?? step.item1032Cost ?? 0);
    const have1032 = Number(preview?.soulEssenceOwned ?? preview?.playerItem2 ?? 0);

    // Chọn phôi tự động cho từng ô yêu cầu (bỏ tướng khóa/ra trận/cộng hưởng trước)
    const selectedPerReq = reqs.map(() => []); // each entry: { kind: 'hero'|'doll', id: number, label: string, deployed?, resonating?, icon: string }
    const usedHeroIds = new Set();
    const usedDollCounts = new Map();

    reqs.forEach((req, rIdx) => {
        const need = Number(req.count || 1);
        for (const c of heroCandidates) {
            if (selectedPerReq[rIdx].length >= need) break;
            if (c.locked || c.deployed || c.inResonance || c.resonating || usedHeroIds.has(c.instanceId)) continue;
            if (matchesFodderCandidate(req, c, status.originalHeroId)) {
                usedHeroIds.add(c.instanceId);
                selectedPerReq[rIdx].push({
                    kind: 'hero',
                    id: c.instanceId,
                    label: c.name,
                    icon: `${HERO_HEAD}${c.modelId || status.modelId}.png`,
                    deployed: !!c.deployed,
                    resonating: !!(c.inResonance || c.resonating),
                });
            }
        }
        for (const d of dollCandidates) {
            if (selectedPerReq[rIdx].length >= need) break;
            if (!matchesDollCandidate(req, d)) continue;
            const used = usedDollCounts.get(d.itemId) || 0;
            const avail = Math.max(0, Number(d.count || 0) - used);
            const take = Math.min(avail, need - selectedPerReq[rIdx].length);
            for (let k = 0; k < take; k++) {
                usedDollCounts.set(d.itemId, (usedDollCounts.get(d.itemId) || 0) + 1);
                selectedPerReq[rIdx].push({
                    kind: 'doll',
                    id: d.itemId,
                    label: d.name,
                    icon: `${ITEM_ICON}${d.icon || d.itemId}.png`,
                });
            }
        }
    });

    // Chân dung tướng & tên trên Panel_unlock
    const drawBox = ui.el('Panel_draw');
    if (drawBox) {
        drawBox.innerHTML = `<img src="${HERO_HEAD}${status.modelId}.png" alt="" style="width:146px;height:146px;border-radius:18px;border:3px solid #fde047;object-fit:cover;box-shadow:0 8px 20px rgba(0,0,0,.6)">`;
        drawBox.style.display = 'flex';
        drawBox.style.alignItems = 'center';
        drawBox.style.justifyContent = 'center';
    }
    const nameHost = ui.el('Image_name');
    if (nameHost) {
        const raceTex = RACE_TEX[status.race] || 'common_382.png';
        nameHost.style.width = '300px';
        nameHost.innerHTML = `<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;gap:8px;font:900 22px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #000">`
            + `<img src="${uiTex(raceTex)}" alt="" style="width:30px;height:30px;object-fit:contain">`
            + `<span>${escapeHtml(status.heroName)} • ${status.currentStars}★</span></div>`;
    }

    ui.text('Text_tips_1', `${step.name} (${step.fromStar}★ → ${step.toStar}★):`);
    ui.text('Text_tips_2', 'Nguyên liệu mở khóa (chạm ô phôi để chọn):');
    const expEl = ui.text('Text_level_next_plus', `${step.explain || 'Tăng chỉ số cơ bản & tăng trưởng'}\nGiới hạn cấp: Lv.${step.maxLevel}`);
    if (expEl) {
        expEl.style.color = '#4a280a';
        expEl.style.fontSize = '17px';
        expEl.style.lineHeight = '1.35';
        expEl.style.textShadow = 'none';
        expEl.style.whiteSpace = 'pre-wrap';
    }

    // Khu nút Mở Khóa nằm gọn dưới ListView_1
    const unlockHost = ui.el('Panel_unlock') || ui.root;
    const btnUnlock = document.createElement('button');
    btnUnlock.type = 'button';
    btnUnlock.style.cssText = 'position:absolute;left:220px;bottom:14px;width:280px;height:62px;border-radius:12px;border:2px solid #fde047;'
        + 'background:linear-gradient(180deg,#f59e0b,#b45309);color:#fff;font:900 22px HVBV-UTM,sans-serif;cursor:pointer;'
        + 'text-shadow:0 2px 3px rgba(0,0,0,.5);box-shadow:0 4px 12px rgba(0,0,0,.4);z-index:20';
    btnUnlock.textContent = step.unlocked ? 'Đã mở khóa' : 'Mở Khóa Hồn Hỏa';
    unlockHost.appendChild(btnUnlock);

    function openFodderPicker(reqIdx) {
        const req = reqs[reqIdx];
        const otherHeroIds = new Set();
        const otherDollCounts = new Map();
        selectedPerReq.forEach((arr, idx) => {
            if (idx === reqIdx) return;
            for (const x of arr) {
                if (x.kind === 'hero') otherHeroIds.add(x.id);
                else otherDollCounts.set(x.id, (otherDollCounts.get(x.id) || 0) + 1);
            }
        });

        const eligibleHeroes = heroCandidates
            .filter(c => !otherHeroIds.has(c.instanceId) && matchesFodderCandidate(req, c, status.originalHeroId));
        const dollEntries = [];
        for (const d of dollCandidates) {
            if (!matchesDollCandidate(req, d)) continue;
            const avail = Math.max(0, Number(d.count || 0) - (otherDollCounts.get(d.itemId) || 0));
            for (let k = 0; k < Math.min(avail, Number(req.count || 1) + 4); k++) {
                dollEntries.push({
                    isDoll: true,
                    instanceId: `doll:${d.itemId}:${k}`,
                    itemId: d.itemId,
                    name: d.name,
                    icon: d.icon || d.itemId,
                    stars: Number(d.stars ?? d.star ?? req.requiredStars),
                    race: Number(d.race || 0),
                    level: 1,
                    locked: false,
                    deployed: false,
                    inResonance: false,
                    quality: 5,
                });
            }
        }

        // Chuyển danh sách đã chọn sang Set key cho UIMyHeroUp gốc
        const pickedSet = new Set();
        const dollUsedIdx = new Map();
        for (const x of selectedPerReq[reqIdx]) {
            if (x.kind === 'hero') {
                pickedSet.add(x.id);
            } else {
                const k = dollUsedIdx.get(x.id) || 0;
                dollUsedIdx.set(x.id, k + 1);
                pickedSet.add(`doll:${x.id}:${k}`);
            }
        }

        openNativeFodderPicker(req, [...dollEntries, ...eligibleHeroes], pickedSet, () => {
            const nextSel = [];
            for (const id of pickedSet) {
                if (typeof id === 'string' && id.startsWith('doll:')) {
                    const itemId = Number(id.split(':')[1]);
                    const d = dollCandidates.find(x => Number(x.itemId) === itemId);
                    if (d) {
                        nextSel.push({
                            kind: 'doll',
                            id: d.itemId,
                            label: d.name,
                            icon: `${ITEM_ICON}${d.icon || d.itemId}.png`,
                        });
                    }
                } else {
                    const c = heroCandidates.find(x => Number(x.instanceId) === Number(id));
                    if (c) {
                        nextSel.push({
                            kind: 'hero',
                            id: c.instanceId,
                            label: c.name,
                            icon: `${HERO_HEAD}${c.modelId}.png`,
                            deployed: !!c.deployed,
                            resonating: !!(c.inResonance || c.resonating),
                        });
                    }
                }
            }
            selectedPerReq[reqIdx] = nextSel;
            renderCosts();
        }, {
            allCandidates: heroCandidates,
            sourceHeroId: req.matchKind === 'SPECIFIC_HERO' ? req.targetValue : status.originalHeroId,
        });
    }

    function renderCosts() {
        const list = ui.el('ListView_1');
        if (!list) return;
        list.innerHTML = '';
        list.style.cssText = 'position:absolute;left:70px;bottom:98px;width:580px;height:132px;display:flex;align-items:center;justify-content:center;gap:18px;pointer-events:auto';

        let allReady = !step.unlocked && step.current;

        reqs.forEach((req, idx) => {
            const picked = selectedPerReq[idx] || [];
            const need = Number(req.count || 1);
            const ok = picked.length >= need;
            if (!ok) allReady = false;

            const box = document.createElement('div');
            box.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:4px;cursor:pointer';
            const icon = picked[0]?.icon || (req.matchKind === 'SELF' ? `${HERO_HEAD}${status.modelId}.png` : `${HERO_HEAD}0.png`);
            const ic = itemCell({ icon, quality: req.quality || 5, count: `${picked.length}/${need}`, size: 84 });
            ic.style.position = 'relative';
            ic.style.border = ok ? '2px solid #22c55e' : '2px solid #ef4444';
            ic.style.borderRadius = '10px';
            box.appendChild(ic);
            const lbl = document.createElement('div');
            lbl.style.cssText = `font:800 13px system-ui;color:${ok ? '#15803d' : '#b91c1c'};max-width:118px;text-align:center;white-space:nowrap;overflow:hidden;text-overflow:ellipsis`;
            lbl.textContent = req.label;
            lbl.title = req.label;
            box.appendChild(lbl);
            box.onclick = (ev) => { ev.stopPropagation(); if (!step.unlocked && step.current) openFodderPicker(idx); };
            list.appendChild(box);
        });

        const addMat = (itemId, label, have, need) => {
            if (need <= 0) return;
            const ok = have >= need;
            if (!ok) allReady = false;
            const box = document.createElement('div');
            box.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:4px';
            const ic = itemCell({ icon: `${ITEM_ICON}${itemId}.png`, quality: 4, count: fmtCompact(need), size: 84 });
            ic.style.position = 'relative';
            box.appendChild(ic);
            const lbl = document.createElement('div');
            lbl.style.cssText = `font:800 13px system-ui;color:${ok ? '#15803d' : '#b91c1c'};white-space:nowrap`;
            lbl.textContent = `${fmtCompact(have)}/${fmtCompact(need)}`;
            lbl.title = label;
            box.appendChild(lbl);
            list.appendChild(box);
        };

        addMat(1001, 'Đá Tiến Bậc', haveStones, needStones);
        addMat(1032, 'Tinh Hoa Anh Linh', have1032, need1032);

        btnUnlock.disabled = step.unlocked || !step.current;
        btnUnlock.style.opacity = (step.unlocked || !step.current) ? '.55' : (allReady ? '1' : '.85');
        btnUnlock.textContent = step.unlocked ? 'Đã mở khóa' : (!step.current ? `Cần mở Hồn Hỏa ${step.stepIndex - 1} trước` : 'Mở Khóa Hồn Hỏa');
    }

    btnUnlock.onclick = (ev) => {
        ev.stopPropagation();
        if (step.unlocked || !step.current) return;
        const flat = selectedPerReq.flat();
        const totalNeed = reqs.reduce((s, r) => s + Number(r.count || 1), 0);
        if (flat.length < totalNeed) {
            showToast('Hãy chạm vào ô phôi để chọn đủ tướng / Búp Bê yêu cầu.', true);
            return;
        }
        if (haveStones < needStones) { showToast(`Không đủ Đá Tiến Bậc (cần ${fmt(needStones)}).`, true); return; }
        if (have1032 < need1032) { showToast(`Không đủ Tinh Hoa Anh Linh 1032 (cần ${fmt(need1032)}).`, true); return; }

        const hasBusy = flat.some(x => x.deployed || x.resonating);
        withActionLock(async () => {
            if (hasBusy) {
                const ok = await openComicConfirmModal({
                    title: 'Gỡ tướng ra trận / Cộng hưởng?',
                    desc: 'Phôi đã chọn có tướng đang ra trận hoặc ở ô Cộng Hưởng. Xác nhận gỡ và tiêu hao để mở khóa Hồn Hỏa?',
                    confirmLabel: 'Xác nhận',
                });
                if (!ok) return;
            }
            try {
                const fodderIds = flat.filter(x => x.kind === 'hero').map(x => x.id);
                const fodderItemIds = flat.filter(x => x.kind === 'doll').map(x => x.id);
                const res = await GameApi.advanceOriginalNextStarStep(instanceId, fodderIds, fodderItemIds);
                playLevelUpSfx(true);
                ui.close();
                await refreshState();
                if (onAdvanced) await onAdvanced(res);
                showToast(res.message || 'Đã mở khóa Hồn Hỏa thành công!');
            } catch (err) {
                showToast(err.message || 'Không thể mở khóa Hồn Hỏa.', true);
            }
        });
    };

    renderCosts();
    return ui;
}

// =====================================================================
// 2. Popup Chúc Mừng Đột Phá Giải Phóng — UIMyHeroNextUp.json (17→18★ / 22→23★)
// =====================================================================
export async function openNextStarUpPopup({ heroName, modelId, beforeStats, afterStats, newlyUnlockedRunes, availableShapes = [] }) {
    const ui = await openHvbvScreen('UIMyHeroNextUp', { touchClose: true });
    ['Panel_att', 'Panel_fight', 'Panel_skill_allup', 'Text_des_2', 'Image_black'].forEach(n => ui.hide(n));

    const mountPortrait = (panelName, stars) => {
        const slot = ui.el(panelName);
        if (!slot) return;
        slot.innerHTML = '';
        const cell = itemCell({ icon: `${HERO_HEAD}${modelId}.png`, quality: 6, size: 96 });
        mountItem(slot, cell);
        const badge = originalStarBadge(stars, { width: 84, height: 22 });
        badge.style.left = '6px';
        badge.style.bottom = '-6px';
        badge.style.zIndex = '10';
        slot.appendChild(badge);
    };
    mountPortrait('Panel_hero_now', beforeStats?.stars || 17);
    mountPortrait('Panel_hero_next', afterStats?.stars || 18);

    const des3 = ui.text('Text_des_3', `Chúc mừng ${heroName} Giải Phóng lên ${afterStats?.stars || 18}★ (Trần cấp Lv.${afterStats?.maxLevel || 360})!`);
    if (des3) {
        des3.style.left = '60px';
        des3.style.width = '600px';
        des3.style.justifyContent = 'center';
        des3.style.color = '#ffe873';
        des3.style.fontSize = '21px';
        des3.style.textShadow = '0 2px 4px #000';
    }

    // Bảng so sánh Lực chiến & 4 chỉ số lõi trước → sau (gọn giữa khung)
    const root = ui.el('Panel_action1') || ui.root;
    const statsBox = document.createElement('div');
    statsBox.style.cssText = 'position:absolute;left:96px;bottom:344px;width:528px;border-radius:14px;padding:12px 18px;box-sizing:border-box;'
        + 'background:rgba(16,12,30,.86);border:2px solid #fbbf24;display:flex;flex-direction:column;gap:6px;z-index:20';
    const rows = [
        ['Lực chiến', beforeStats?.combatPower, afterStats?.combatPower],
        ['Sinh mệnh', beforeStats?.hp, afterStats?.hp],
        ['Công kích', beforeStats?.atk, afterStats?.atk],
        ['Phòng thủ', beforeStats?.def, afterStats?.def],
        ['Tốc độ', beforeStats?.spd, afterStats?.spd],
    ];
    const shapeNames = (availableShapes && availableShapes.length)
        ? availableShapes.map(s => s.name).join(' • ')
        : (newlyUnlockedRunes || []).join(', ');
    statsBox.innerHTML = rows.map(([lbl, b, a]) =>
        `<div style="display:flex;align-items:center;justify-content:space-between;font:800 18px HVBV-UTM,sans-serif;color:#fff6d6">`
        + `<span style="color:#fcd34d">${lbl}</span>`
        + `<span>${fmt(b)} <span style="color:#fbbf24">➜</span> <b style="color:#4ade80">${fmt(a)}</b></span>`
        + `</div>`
    ).join('')
        + (shapeNames
            ? `<div style="margin-top:4px;padding-top:6px;border-top:1px solid rgba(251,191,36,.35);text-align:center;font:800 15px system-ui;color:#93c5fd">✦ Đã mở khóa Tư Thế: ${escapeHtml(shapeNames)}</div>`
            : '');
    root.appendChild(statsBox);

    ui.show('Image_next_skill_1', (newlyUnlockedRunes?.length || 0) >= 1);
    ui.show('Image_next_skill_2', (newlyUnlockedRunes?.length || 0) >= 2);
    return ui;
}

// =====================================================================
// 3. Biểu tượng Hình Thái gốc trên tab Chi Tiết Tướng (UIMyHero.lua:1404-1432)
//    Image_next_puls_bg + Button_next_att (ui_myhero_208 / ui_myhero_207 / common_402)
// =====================================================================
export function syncHeroShapeBadge(ui, { instanceId, status, onChanged }) {
    const bg = ui?.el('Image_next_puls_bg');
    if (!bg) return;
    const shapes = status?.availableShapes || [];
    const selId = Number(status?.selectedShapeId || 0);
    if (!shapes.length || !selId) {
        ui.hide(bg);
        return;
    }
    ui.show(bg, true);
    bg.style.zIndex = '18';
    const des = bg.querySelector('[data-n="Text_next_des"]');
    if (des) {
        des.textContent = 'Hình thái:';
        des.style.whiteSpace = 'nowrap';
        des.style.width = '120px';
    }
    const selIdx = Math.max(0, shapes.findIndex(s => Number(s.shapeId) === selId));
    const activeShape = shapes[selIdx] || shapes[0];
    const isBankai = activeShape ? Boolean(activeShape.bankai) : (selIdx === 0);
    const isQuincy = Number(status?.originalHeroId) === 61503;
    const tex = isBankai ? 'ui_myhero_208.png' : (isQuincy ? 'common_402.png' : 'ui_myhero_207.png');

    const btn = bg.querySelector('[data-n="Button_next_att"]');
    if (btn) {
        btn.style.backgroundImage = `url('${uiTex(tex)}')`;
        btn.style.backgroundSize = '100% 100%';
        btn.style.backgroundPosition = 'center';
        btn.style.pointerEvents = 'auto';
        btn.style.cursor = 'pointer';
        btn.classList.add('hvu-clickable', 'hv-click');
        btn.title = `${activeShape?.name || 'Hình thái Giải Phóng'} — chạm để chuyển đổi`;
        btn.onclick = (ev) => {
            ev.stopPropagation();
            openNextStarShapePopup({
                instanceId,
                status,
                onChanged: async (updated) => {
                    syncHeroShapeBadge(ui, { instanceId, status: updated, onChanged });
                    if (onChanged) await onChanged(updated);
                },
            });
        };
    }
}

// =====================================================================
// 4. Popup Chọn / Chuyển Tư Thế Giải Phóng — UIMyHeroNextSelect.json (UIMyHeroNextSelect.lua)
// =====================================================================
export async function openNextStarShapePopup({ instanceId, status, onChanged }) {
    const shapes = status?.availableShapes || [];
    if (!shapes.length) {
        showToast('Tướng cần đạt 18★ (Linh Nguyệt) mới mở khóa chọn Tư Thế Giải Phóng.', true);
        return null;
    }
    const ui = await openHvbvScreen('UIMyHeroNextSelect', { touchClose: true });
    // Chỉ ẩn 2 template text gốc nằm ngoài khung (x=-1873 / x=2847); giữ nguyên toàn bộ bố cục CSB gốc
    ['Text_skill_1', 'Text_skill_2'].forEach(n => ui.hide(n));

    let curSelectedId = Number(status.selectedShapeId || shapes.find(s => s.selected)?.shapeId || shapes[0].shapeId);
    const heroStars = Number(status.currentStars || 18);
    const isQuincy = Number(status.originalHeroId) === 61503;
    const bankaiShape = shapes.find(s => s.bankai) || shapes[0];
    const resurShape = shapes.find(s => !s.bankai) || shapes[1] || shapes[0];
    const hasTwo = Boolean(resurShape && resurShape.shapeId !== bankaiShape.shapeId);

    const b1 = ui.el('Button_next_skill_1'); // Vạn Giải (trước, x=360 y=826)
    const b2 = ui.el('Button_next_skill_2'); // Quy Nhận (sau, x=430 y=880)
    const b3 = ui.el('Button_next_skill_3'); // Quy Nhận (trước, x=360 y=826)
    const b4 = ui.el('Button_next_skill_4'); // Vạn Giải (sau, x=430 y=880)
    const changeIc = ui.el('Image_change');  // Mũi tên đổi common_258.png (x=402 y=857)

    // Quincy (61503): thay biểu tượng Quy Nhận thành Thể Hoàn Hảo (common_402.png) chuẩn UIMyHeroNextSelect.lua:69-74
    if (isQuincy) {
        if (b2) b2.style.backgroundImage = `url('${uiTex('common_402.png')}')`;
        if (b3) b3.style.backgroundImage = `url('${uiTex('common_402.png')}')`;
    }

    const toggleShape = () => {
        if (!hasTwo) return;
        const target = Number(curSelectedId) === Number(bankaiShape.shapeId) ? resurShape : bankaiShape;
        withActionLock(async () => {
            try {
                const updated = await GameApi.selectOriginalNextStarShape(instanceId, target.shapeId);
                curSelectedId = Number(updated.selectedShapeId || target.shapeId);
                showToast(updated.message || `Đã chuyển sang ${target.bankai ? 'Vạn Giải' : (isQuincy ? 'Thể Hoàn Hảo' : 'Quy Nhận')}!`);
                await refreshState({ force: true });
                renderView();
                if (onChanged) await onChanged(updated);
            } catch (err) {
                showToast(err.message || 'Không chuyển được Tư Thế Giải Phóng', true);
            }
        });
    };

    const wireEmblem = (el, isFront) => {
        if (!el) return;
        el.style.zIndex = isFront ? '4' : '2';
        el.style.transform = isFront ? 'scale(1)' : 'scale(0.65)';
        el.style.filter = isFront ? 'none' : 'brightness(0.82)';
        el.style.transition = 'transform .18s ease, filter .18s ease';
        el.style.cursor = 'pointer';
        el.style.pointerEvents = 'auto';
        el.classList.add('hvu-clickable', 'hv-click');
        el.onclick = (ev) => { ev.stopPropagation(); toggleShape(); };
    };
    wireEmblem(b1, true);
    wireEmblem(b2, false);
    wireEmblem(b3, true);
    wireEmblem(b4, false);

    if (changeIc) {
        changeIc.style.zIndex = '6';
        changeIc.style.cursor = 'pointer';
        changeIc.style.pointerEvents = 'auto';
        changeIc.classList.add('hvu-clickable', 'hv-click');
        changeIc.title = 'Chuyển đổi Tư Thế';
        changeIc.onclick = (ev) => { ev.stopPropagation(); toggleShape(); };
    }

    const renderView = () => {
        const activeShape = shapes.find(s => Number(s.shapeId) === curSelectedId) || bankaiShape;
        const isFirst = Boolean(activeShape.bankai);

        // Khớp UIMyHeroNextSelect.lua:25-55 — nút 1+2 khi chọn Vạn Giải, nút 3+4 khi chọn Quy Nhận
        ui.show(b1, isFirst);
        ui.show(b2, isFirst && hasTwo);
        ui.show(b3, !isFirst);
        ui.show(b4, !isFirst && hasTwo);
        ui.show(changeIc, hasTwo);

        // Khớp UIMyHeroNextSelect.lua:98-127 — ListView_1 là Linh Nguyệt (18★), ListView_2 là Linh Nhật (23★) của tư thế đang chọn
        const t1 = ui.text('Text_tips_1', 'Cảnh giới: Linh Nguyệt');
        const t2 = ui.text('Text_tips_2', 'Cảnh giới: Linh Nhật');
        [t1, t2].forEach(el => {
            if (!el) return;
            el.style.width = '340px';
            el.style.justifyContent = 'flex-start';
            el.style.whiteSpace = 'nowrap';
        });

        const fillRealm = (listName, descText, unlocked) => {
            const lv = ui.el(listName);
            if (!lv) return;
            lv.innerHTML = '';
            lv.style.overflowY = 'auto';
            lv.style.overflowX = 'hidden';
            const box = document.createElement('div');
            box.style.cssText = `position:relative;width:416px;padding:2px 4px;font:700 18px/1.3 HVBV-UTM,sans-serif;`
                + `color:${unlocked ? '#964B12' : '#4D4D4D'};text-shadow:none;white-space:pre-wrap`;
            box.textContent = descText || '';
            lv.appendChild(box);
        };

        fillRealm('ListView_1', activeShape.moonDescription || activeShape.description || '', true);
        fillRealm('ListView_2', activeShape.sunDescription || activeShape.description || '', heroStars >= 23);

        const tipEl = ui.text('Text_tips', isQuincy
            ? 'Chọn 1 loại {Vạn Giải} và {Thể Hoàn Hảo} để dùng'
            : 'Chọn 1 loại {Vạn Giải} và {Quy Nhận} để dùng');
        if (tipEl) {
            tipEl.style.whiteSpace = 'normal';
            tipEl.style.textAlign = 'center';
            tipEl.style.lineHeight = '1.25';
        }
    };

    renderView();
    return ui;
}
