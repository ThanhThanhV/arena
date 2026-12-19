// Classic — E1 Giải Phóng 13★ → 23★ chuẩn APK (UIMyHeroNextRasie.json & UIMyHeroNextUp.json)
// Nối 100% /api/original-heroes/liberation/{id}/next/** (TAB_ElevateStar sao 13..23, dùng lại cơ chế phôi/Búp Bê/khóa của Thức Tỉnh).

import { itemCell, mountItem, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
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
    if (req.matchKind === 'SAME_RACE') return Number(doll.race) === Number(req.targetValue);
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
        const need = Number(req.count || 1);
        const otherHeroIds = new Set();
        const otherDollCounts = new Map();
        selectedPerReq.forEach((arr, idx) => {
            if (idx === reqIdx) return;
            for (const x of arr) {
                if (x.kind === 'hero') otherHeroIds.add(x.id);
                else otherDollCounts.set(x.id, (otherDollCounts.get(x.id) || 0) + 1);
            }
        });

        const overlay = document.createElement('div');
        overlay.className = 'hvu-overlay';
        overlay.style.cssText = 'position:fixed;inset:0;background:rgba(0,0,0,.72);z-index:1500;display:flex;align-items:center;justify-content:center';
        const modal = document.createElement('div');
        modal.style.cssText = 'width:min(620px,92vw);max-height:76vh;background:#faf0dc;border:3px solid #d97706;border-radius:16px;padding:16px;display:flex;flex-direction:column;gap:12px;box-sizing:border-box';

        const eligibleHeroes = heroCandidates.filter(c => !otherHeroIds.has(c.instanceId) && matchesFodderCandidate(req, c, status.originalHeroId));
        const eligibleDolls = dollCandidates.filter(d => matchesDollCandidate(req, d) && (Number(d.count || 0) - (otherDollCounts.get(d.itemId) || 0)) > 0);
        const curSel = [...selectedPerReq[reqIdx]];

        const drawPicker = () => {
            modal.innerHTML = `<div style="display:flex;align-items:center;justify-content:space-between">`
                + `<div style="font:900 20px HVBV-UTM,sans-serif;color:#5a2804">Chọn phôi: ${escapeHtml(req.label)} (${curSel.length}/${need})</div>`
                + `<button type="button" class="np-close" style="padding:6px 14px;border:none;border-radius:8px;background:#b91c1c;color:#fff;font:800 15px system-ui;cursor:pointer">Xong</button></div>`;
            const grid = document.createElement('div');
            grid.style.cssText = 'display:grid;grid-template-columns:repeat(auto-fill,minmax(108px,1fr));gap:10px;overflow-y:auto;padding:4px;max-height:52vh';

            for (const d of eligibleDolls) {
                const maxAvail = Math.max(0, Number(d.count || 0) - (otherDollCounts.get(d.itemId) || 0));
                const pickedCnt = curSel.filter(x => x.kind === 'doll' && x.id === d.itemId).length;
                const tile = document.createElement('div');
                tile.style.cssText = `padding:8px;border-radius:10px;border:2px solid ${pickedCnt > 0 ? '#16a34a' : '#c9a66b'};background:${pickedCnt > 0 ? '#dcfce7' : '#fff8ec'};display:flex;flex-direction:column;align-items:center;gap:4px;cursor:pointer`;
                const ic = itemCell({ icon: `${ITEM_ICON}${d.icon || d.itemId}.png`, quality: 5, count: `${pickedCnt}/${maxAvail}`, size: 74 });
                ic.style.position = 'relative';
                tile.appendChild(ic);
                tile.insertAdjacentHTML('beforeend', `<div style="font:700 12px system-ui;color:#4a280a;text-align:center">${escapeHtml(d.name)}</div>`);
                tile.onclick = () => {
                    if (pickedCnt > 0 && (curSel.length >= need || pickedCnt >= maxAvail)) {
                        const i = curSel.findIndex(x => x.kind === 'doll' && x.id === d.itemId);
                        if (i >= 0) curSel.splice(i, 1);
                    } else if (curSel.length < need && pickedCnt < maxAvail) {
                        curSel.push({ kind: 'doll', id: d.itemId, label: d.name, icon: `${ITEM_ICON}${d.icon || d.itemId}.png` });
                    }
                    drawPicker();
                };
                grid.appendChild(tile);
            }

            for (const c of eligibleHeroes) {
                const isSel = curSel.some(x => x.kind === 'hero' && x.id === c.instanceId);
                const tile = document.createElement('div');
                tile.style.cssText = `padding:8px;border-radius:10px;border:2px solid ${isSel ? '#16a34a' : '#c9a66b'};background:${isSel ? '#dcfce7' : '#fff8ec'};display:flex;flex-direction:column;align-items:center;gap:4px;cursor:${c.locked ? 'not-allowed' : 'pointer'};opacity:${c.locked ? '.55' : '1'}`;
                const ic = itemCell({ icon: `${HERO_HEAD}${c.modelId}.png`, quality: c.quality || 4, lv: `Lv.${c.level}`, size: 74 });
                ic.style.position = 'relative';
                tile.appendChild(ic);
                const tag = c.locked ? '🔒 Đã khóa' : c.deployed ? '⚔ Ra trận' : (c.inResonance || c.resonating) ? '✦ Cộng hưởng' : `${c.stars}★`;
                tile.insertAdjacentHTML('beforeend', `<div style="font:700 12px system-ui;color:#4a280a;text-align:center">${escapeHtml(c.name)}<br><span style="color:#b45309">${tag}</span></div>`);
                tile.onclick = () => {
                    if (c.locked) { showToast('Anh hùng này đang bị khóa — mở khóa trước khi làm phôi.', true); return; }
                    if (isSel) {
                        const i = curSel.findIndex(x => x.kind === 'hero' && x.id === c.instanceId);
                        if (i >= 0) curSel.splice(i, 1);
                    } else if (curSel.length < need) {
                        curSel.push({
                            kind: 'hero', id: c.instanceId, label: c.name,
                            icon: `${HERO_HEAD}${c.modelId}.png`, deployed: !!c.deployed, resonating: !!(c.inResonance || c.resonating)
                        });
                    }
                    drawPicker();
                };
                grid.appendChild(tile);
            }

            if (!eligibleDolls.length && !eligibleHeroes.length) {
                grid.innerHTML = `<div style="grid-column:1/-1;padding:24px;text-align:center;font:700 16px system-ui;color:#7a4512">Chưa có tướng hoặc Búp Bê phù hợp (${escapeHtml(req.label)}).</div>`;
            }
            modal.appendChild(grid);
            modal.querySelector('.np-close').onclick = () => {
                selectedPerReq[reqIdx] = curSel;
                overlay.remove();
                renderCosts();
            };
        };

        overlay.appendChild(modal);
        overlay.onclick = (e) => { if (e.target === overlay) { selectedPerReq[reqIdx] = curSel; overlay.remove(); renderCosts(); } };
        document.body.appendChild(overlay);
        drawPicker();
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
// 3. Popup Chọn / Chuyển Tư Thế Giải Phóng — UIMyHeroNextSelect.json (HERO_STAR_SHAPE)
// =====================================================================
export async function openNextStarShapePopup({ instanceId, status, onChanged }) {
    const shapes = status?.availableShapes || [];
    if (!shapes.length) {
        showToast('Tướng cần đạt 18★ (Linh Nguyệt) mới mở khóa chọn Tư Thế Giải Phóng.', true);
        return null;
    }
    const ui = await openHvbvScreen('UIMyHeroNextSelect', { touchClose: true });
    // Ẩn toàn bộ template ngoài khung tránh rò text mẫu
    ['Text_skill_1', 'Text_skill_2', 'Button_next_skill_3', 'Button_next_skill_4', 'Image_change'].forEach(n => ui.hide(n));

    let curSelectedId = status.selectedShapeId || shapes.find(s => s.selected)?.shapeId || shapes[0].shapeId;
    const isQuincy = Number(status.originalHeroId) === 61503;

    const renderView = () => {
        const s1 = shapes[0];
        const s2 = shapes[1] || shapes[0];
        const activeShape = shapes.find(s => s.shapeId === curSelectedId) || s1;

        const b1 = ui.el('Button_next_skill_1');
        const b2 = ui.el('Button_next_skill_2');
        if (b1) {
            b1.classList.remove('hvu-hide');
            b1.style.left = '196px';
            b1.style.bottom = '768px';
            b1.style.filter = activeShape.shapeId === s1.shapeId ? 'brightness(1.18) drop-shadow(0 0 10px #fde047)' : 'brightness(.72)';
            b1.title = s1.name;
            b1.onclick = (ev) => { ev.stopPropagation(); chooseShape(s1); };
        }
        if (b2 && s2 && s2.shapeId !== s1.shapeId) {
            b2.classList.remove('hvu-hide');
            b2.style.left = '382px';
            b2.style.bottom = '768px';
            if (isQuincy) b2.style.backgroundImage = `url('${uiTex('common_402.png')}')`;
            b2.style.filter = activeShape.shapeId === s2.shapeId ? 'brightness(1.18) drop-shadow(0 0 10px #fde047)' : 'brightness(.72)';
            b2.title = s2.name;
            b2.onclick = (ev) => { ev.stopPropagation(); chooseShape(s2); };
        } else if (b2) {
            b2.classList.add('hvu-hide');
        }

        const fillDesc = (titleName, listName, sh) => {
            const titleEl = ui.text(titleName, `${sh.name}${sh.shapeId === curSelectedId ? ' (Đang dùng)' : ''}`);
            if (titleEl) {
                titleEl.style.width = '380px';
                titleEl.style.justifyContent = 'flex-start';
                titleEl.style.fontSize = '18px';
                titleEl.style.color = sh.shapeId === curSelectedId ? '#15803d' : '#7c2d12';
                titleEl.style.textShadow = 'none';
                titleEl.style.fontWeight = '800';
            }
            const lv = ui.el(listName);
            if (lv) {
                lv.innerHTML = '';
                lv.style.overflowY = 'auto';
                const box = document.createElement('div');
                box.style.cssText = 'position:relative;width:410px;padding:4px 6px;font:600 15px/1.35 HVBV-UTM,sans-serif;color:#3b220b;text-shadow:none;white-space:pre-wrap';
                box.textContent = sh.description || '';
                lv.appendChild(box);
            }
        };

        fillDesc('Text_tips_1', 'ListView_1', s1);
        if (s2 && s2.shapeId !== s1.shapeId) {
            fillDesc('Text_tips_2', 'ListView_2', s2);
        }
        const tipEl = ui.text('Text_tips', 'Chạm vào biểu tượng Vạn Giải hoặc Quy Nhận ở trên để chuyển đổi Tư Thế chiến đấu.');
        if (tipEl) {
            tipEl.style.color = '#5a2804';
            tipEl.style.textShadow = 'none';
            tipEl.style.fontSize = '15px';
            tipEl.style.lineHeight = '1.25';
            tipEl.style.whiteSpace = 'normal';
            tipEl.style.textAlign = 'center';
        }
    };

    const chooseShape = (shape) => {
        if (!shape || shape.shapeId === curSelectedId) {
            showToast(`Đang sử dụng tư thế [${shape?.name || ''}]!`);
            return;
        }
        withActionLock(async () => {
            try {
                const updated = await GameApi.selectOriginalNextStarShape(instanceId, shape.shapeId);
                curSelectedId = updated.selectedShapeId || shape.shapeId;
                showToast(updated.message || `Đã chuyển sang tư thế [${shape.name}]!`);
                await refreshState({ force: true });
                renderView();
                if (onChanged) await onChanged(updated);
            } catch (err) {
                showToast(err.message || 'Không chuyển được Tư Thế Giải Phóng', true);
            }
        });
    };

    renderView();
    return ui;
}
