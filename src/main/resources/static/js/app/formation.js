// Module app/formation.js — runAction, màn hình Đội hình

import { GameApi } from '../api.js?v=hvbv125';
import { mountHeroDetailIdleCanvas } from '../idle-animator.js?v=hvbv123';
import { renderArtifactIcon, renderDuelMonsterIcon } from '../item-icons.js?v=hvbv125';
import { assetLoader, escapeHtml, findHero, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { formatStarTierLabel, renderTileStarsHtml } from './shell.js';
import { openDuelSlotPickerModal } from './duel-disk.js';
import { openFormationArtifactPickerModal } from './upgrade-modals.js';


async function runAction(fn, okMsg) {
    await withActionLock(async () => {
        try {
            await fn();
            showToast(okMsg);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    });
}

let lastFormSlotTap = { slotIdx: -1, time: 0 };

function renderFormation() {
    const saveBtn = document.getElementById('btnSaveFormation');
    if (saveBtn) {
        saveBtn.textContent = state.formationDirty ? 'Lưu bày trận *' : 'Lưu bày trận';
        saveBtn.classList.toggle('is-dirty', Boolean(state.formationDirty));
    }

    const activePat = state.data.formationPatterns.find(p => p.code === state.draftPattern) || state.data.formationPatterns[0];
    const activeCells = activePat?.activeCells || [0, 2, 4, 6, 8];

    const buildDotsHtml = (cells) => {
        const s = new Set(cells || []);
        return [0, 1, 2].map(lane =>
            [2, 1, 0].map(col => `<span class="pat-mini-dot${s.has(col * 3 + lane) ? ' on' : ''}"></span>`).join('')
        ).join('');
    };

    const diamondEl = document.getElementById('formPatternDiamond');
    if (diamondEl) {
        diamondEl.innerHTML = `<div class="pat-mini-grid hv-diamond-dots">${buildDotsHtml(activeCells)}</div>`;
        diamondEl.title = `${activePat.displayName}: ${activePat.description}`;
    }

    const patBox = document.getElementById('patternSelector');
    patBox.innerHTML = '';
    for (const p of state.data.formationPatterns) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = `hv-pat-row-btn${state.draftPattern === p.code ? ' active' : ''}`;
        btn.title = p.description;
        btn.innerHTML = `
            <span class="hv-pat-row-name">${escapeHtml(p.displayName)}</span>
            <span class="pat-mini-grid">${buildDotsHtml(p.activeCells)}</span>
        `;
        btn.onclick = () => {
            state.draftPattern = p.code;
            state.formationDirty = true;
            renderFormation();
        };
        patBox.appendChild(btn);
    }

    const eqArt = (state.data.artifacts || []).find(a => a.equipped);
    const artBanner = document.getElementById('formationArtifactBanner');
    if (artBanner) {
        const lblSpan = artBanner.querySelector('span');
        if (lblSpan) {
            lblSpan.innerHTML = eqArt
                ? `<span style="display:inline-flex;align-items:center;gap:4px;">${renderArtifactIcon(eqArt.code, 18)}<strong>Lv.${eqArt.level}</strong></span>`
                : '🔱 Chưa chọn';
        }
        artBanner.title = eqArt
            ? `${eqArt.name} Lv.${eqArt.level} (Triển khai sau mỗi 3 hiệp): ${eqArt.description}`
            : 'Chọn Thần Khí cho toàn đội (Triển khai sau mỗi 3 hiệp)';
        artBanner.style.cursor = 'pointer';
        artBanner.onclick = (e) => {
            if (e.target && e.target.closest('#btnGoArtifacts')) return;
            openFormationArtifactPickerModal();
        };
    }

    // Học Viện Bá Vương: 4 Duel Disk Monster Cards directly below formation (click any card to equip/swap!)
    const duelBar = document.getElementById('formationDuelDiskBar');
    if (duelBar) {
        const ddSlots = state.data?.duelDisk?.slots || [];
        duelBar.innerHTML = [0, 1, 2, 3].map(idx => {
            const sl = ddSlots.find(s => s.slotIndex === idx);
            const m = sl && sl.equipped ? sl.monster : null;
            if (!m) {
                return `
                    <button type="button" class="hv-form-dd-card empty" data-form-dslot="${idx}" title="Ô Duel Disk #${idx + 1} (Chạm để trang bị Quái Thú)">
                        <span class="hv-form-dd-plus">+</span>
                    </button>
                `;
            }
            return `
                <button type="button" class="hv-form-dd-card filled" data-form-dslot="${idx}" style="border-color:${m.colorHex};"
                    title="Ô #${idx + 1}: ${escapeHtml(m.name)} • ${escapeHtml(m.skillName)} (Lv.${m.skillLevel}) — Chạm để đổi">
                    ${renderDuelMonsterIcon(m.code, 34)}
                    <span class="hv-form-dd-lv">${m.skillLevel || m.stars || 1}</span>
                </button>
            `;
        }).join('');
        duelBar.querySelectorAll('[data-form-dslot]').forEach(btn => {
            btn.onclick = () => openDuelSlotPickerModal(Number(btn.dataset.formDslot));
        });
    }
    const btnFormRot = document.getElementById('btnFormDuelRotate');
    if (btnFormRot) {
        btnFormRot.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.rotateDuelSkills();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    const factionCounts = {};
    let distinctCount = 0;
    let draftPowerSum = 0;
    for (const hid of state.draftSlots) {
        if (!hid) continue;
        const h = findHero(hid);
        if (h) {
            draftPowerSum += (h.stats?.combatPower || 0);
            if (!factionCounts[h.faction]) distinctCount++;
            factionCounts[h.faction] = (factionCounts[h.faction] || 0) + 1;
        }
    }
    const powerEl = document.getElementById('formDraftPower');
    if (powerEl) {
        const savedIds = (state.data?.formationSlots || []).map(s => s.heroInstanceId).filter(Boolean);
        const draftIds = (state.draftSlots || []).filter(Boolean);
        const savedHeroSum = savedIds.reduce((acc, hid) => acc + (findHero(hid)?.stats?.combatPower || 0), 0);
        const sameHeroSet = savedIds.length === draftIds.length
            && savedIds.every(id => draftIds.includes(id));
        let shownPower = draftPowerSum;
        if (state.data?.totalTeamPower) {
            if (!state.formationDirty || sameHeroSet) {
                shownPower = state.data.totalTeamPower;
            } else if (savedHeroSum > 0 && draftPowerSum > 0) {
                shownPower = Math.round(draftPowerSum * (state.data.totalTeamPower / savedHeroSum));
            }
        }
        powerEl.textContent = fmtNum(shownPower);
    }
    const topRightEl = document.getElementById('formTopRightSummary');
    if (topRightEl) {
        const deployedCount = (state.draftSlots || []).filter(Boolean).length;
        topRightEl.textContent = `${activePat.displayName} • ${deployedCount}/5`;
    }

    const factionNames = {};
    (state.data.factions || []).forEach(f => { factionNames[f.code] = f.displayName; });
    const countsDesc = Object.entries(factionCounts).map(([f, c]) => `${factionNames[f] || f}: ${c}`).join(' • ');
    // Phải khớp StatCalculatorService.computeFactionAura (Hào Quang Hệ theo bản gốc: các hệ cộng dồn, đủ 5 hệ = Hòa Hợp).
    const TRIAD_AURA = [[0, 0], [0, 0], [7, 5], [11, 8], [16, 12], [22, 16]];
    const DUAL_AURA = [[0, 0], [6, 4], [12, 8], [18, 12], [24, 16], [30, 20]];
    const CHAOS_AURA = [[0, 0], [0, 0], [8, 6], [14, 10], [22, 16], [35, 25]];
    const FULL_BONUS = { SCIENCE: 'spd', CHAOS: 'spd', MAGIC: 'atk', DEMON: 'atk', COMBAT: 'hp', DIVINE: 'hp' };
    const coreDistinct = Object.keys(factionCounts).filter(f => f !== 'CHAOS').length;
    let draftAuraShort = 'Đội Hình Tự Do';
    let draftAuraText = 'Đội Hình Tự Do (Chưa kích hoạt)';
    if (coreDistinct >= 5) {
        draftAuraShort = 'Hòa Hợp';
        draftAuraText = 'Hòa Hợp (HP +17%, Công +12%)';
    } else {
        let sumHp = 0, sumAtk = 0, sumSpd = 0;
        const parts = [];
        for (const [f, c] of Object.entries(factionCounts)) {
            const n = Math.min(5, c);
            const [h, a] = f === 'CHAOS' ? CHAOS_AURA[n] : (f === 'DEMON' || f === 'DIVINE') ? DUAL_AURA[n] : TRIAD_AURA[n];
            if (!h && !a) continue;
            sumHp += h; sumAtk += a;
            if (n >= 5) { if (FULL_BONUS[f] === 'spd') sumSpd += 3; else if (FULL_BONUS[f] === 'atk') sumAtk += 3; else sumHp += 3; }
            parts.push(`${factionNames[f] || f} ×${n}`);
        }
        if (parts.length) {
            draftAuraShort = parts.length === 1 ? `Sức Mạnh ${parts[0].split(' ×')[0]}` : `Hào Quang ${parts.length} Hệ`;
            draftAuraText = `${parts.join(' + ')} (HP +${sumHp}%, Công +${sumAtk}%${sumSpd ? `, Tốc +${sumSpd}%` : ''})`;
        }
    }

    const auraShortEl = document.getElementById('formAuraShort');
    if (auraShortEl) auraShortEl.textContent = draftAuraShort;

    document.getElementById('formationAuraBanner').innerHTML =
        `<strong>Hào Quang đã lưu (${state.data.activeAura.name}):</strong> ${state.data.activeAura.description}`
        + (countsDesc ? `<div style="font-size:10px;color:#38bdf8;margin-top:3px;">Nháp (${countsDesc}) → ${draftAuraText}</div>` : '');

    const colShortNames = ['Trước', 'Giữa', 'Sau'];
    const grid3x3 = document.getElementById('formationGrid3x3');
    grid3x3.innerHTML = '';
    grid3x3.classList.remove('is-dragging');
    const pickerCardEl = document.querySelector('#tab-formation .hv-form-picker-card');

    const syncSelectedSlotClass = (newIdx) => {
        state.selectedSlotIndex = newIdx;
        grid3x3.querySelectorAll('.hv-chibi-slot[data-slot-idx]').forEach((el) => {
            el.classList.toggle('selected', Number(el.dataset.slotIdx) === newIdx);
        });
    };

    const resolveDropTarget = (clientX, clientY) => {
        const activeEls = Array.from(grid3x3.querySelectorAll('.hv-chibi-slot[data-slot-idx]'));
        let bestIdx = null;
        let bestDist = Infinity;
        for (const el of activeEls) {
            const r = el.getBoundingClientRect();
            const inside = clientX >= r.left - 8 && clientX <= r.right + 8
                && clientY >= r.top - 12 && clientY <= r.bottom + 12;
            const cx = r.left + r.width * 0.5;
            const cy = r.bottom - 24;
            const d = Math.hypot(clientX - cx, clientY - cy);
            if (inside && d < bestDist) {
                bestDist = d;
                bestIdx = Number(el.dataset.slotIdx);
            }
        }
        if (bestIdx !== null) return { slotIdx: bestIdx, inPicker: false };
        // Gentle snap near any ring center within 46px
        for (const el of activeEls) {
            const r = el.getBoundingClientRect();
            const d = Math.hypot(clientX - (r.left + r.width * 0.5), clientY - (r.bottom - 14));
            if (d < 46 && d < bestDist) {
                bestDist = d;
                bestIdx = Number(el.dataset.slotIdx);
            }
        }
        if (bestIdx !== null) return { slotIdx: bestIdx, inPicker: false };
        if (pickerCardEl) {
            const pr = pickerCardEl.getBoundingClientRect();
            if (clientX >= pr.left && clientX <= pr.right && clientY >= pr.top && clientY <= pr.bottom) {
                return { slotIdx: null, inPicker: true };
            }
        }
        return { slotIdx: null, inPicker: false };
    };

    for (let lane = 0; lane < 3; lane++) {
        for (const col of [2, 1, 0]) {
            const cell = col * 3 + lane;
            const slotIdx = activeCells.indexOf(cell);
            if (slotIdx < 0) {
                const locked = document.createElement('div');
                locked.className = 'hv-chibi-slot locked';
                grid3x3.appendChild(locked);
                continue;
            }
            const hid = state.draftSlots[slotIdx];
            const hero = hid ? findHero(hid) : null;
            const slotEl = document.createElement('div');
            slotEl.className = `hv-chibi-slot${hero ? ' filled' : ' empty'}${state.selectedSlotIndex === slotIdx ? ' selected' : ''}`;
            slotEl.dataset.slotIdx = String(slotIdx);
            slotEl.style.zIndex = String(2 + lane * 3);
            const rowTag = colShortNames[col] || '';
            if (hero) {
                const idleSheet = assetLoader.getHeroIdleSheet(hero.assetKey);
                const spriteImg = assetLoader.getHeroSprite(hero.assetKey);
                const artImg = assetLoader.getHeroAvatar(hero.assetKey);
                const imgSrc = spriteImg ? spriteImg.src : (artImg ? artImg.src : '');
                const phaseVal = (0.35 + slotIdx * 1.15).toFixed(2);
                const unitVisualHtml = idleSheet
                    ? `<canvas class="hv-chibi-unit hv-chibi-unit-canvas" data-idle-key="${escapeHtml(hero.assetKey)}" data-idle-phase="${phaseVal}" role="img" aria-label="${escapeHtml(hero.name)}"></canvas>`
                    : (imgSrc
                        ? `<img class="hv-chibi-unit" src="${imgSrc}" alt="${escapeHtml(hero.name)}">`
                        : `<div class="hv-chibi-fallback">${escapeHtml(hero.name.slice(0, 2))}</div>`);
                slotEl.title = `${hero.name} (Lv.${hero.level}) • Ô #${slotIdx + 1} (${rowTag}) — Kéo thả để đổi vị trí • Nhấp đúp để cất vào kho`;
                slotEl.innerHTML = `
                    <div class="hv-chibi-hud">
                        <span class="hv-chibi-fac" style="background:${hero.factionColor};">${hero.roleIcon}</span>
                        <div class="hv-chibi-hp-col">
                            <span class="hv-chibi-lv">${hero.level}</span>
                            <span class="hv-chibi-hpbar"><span></span></span>
                        </div>
                    </div>
                    ${unitVisualHtml}
                    <div class="hv-chibi-ring"></div>
                `;

                slotEl.addEventListener('pointerdown', (e) => {
                    if (e.button != null && e.button !== 0) return;
                    if (e.pointerType === 'mouse') e.preventDefault();
                    const startX = e.clientX;
                    const startY = e.clientY;
                    let isDragging = false;
                    let hoveredSlotIdx = null;
                    let hoveredPicker = false;
                    let ghostEl = null;

                    const clearDropHighlights = () => {
                        grid3x3.querySelectorAll('.hv-chibi-slot.drop-target').forEach(el => el.classList.remove('drop-target'));
                        if (pickerCardEl) pickerCardEl.classList.remove('drop-remove-hover');
                    };

                    const onMove = (ev) => {
                        const dist = Math.hypot(ev.clientX - startX, ev.clientY - startY);
                        if (!isDragging && dist >= 8) {
                            isDragging = true;
                            lastFormSlotTap = { slotIdx: -1, time: 0 };
                            slotEl.classList.add('dragging-source');
                            grid3x3.classList.add('is-dragging');
                            ghostEl = document.createElement('div');
                            ghostEl.className = 'hv-drag-ghost';
                            if (imgSrc) {
                                ghostEl.innerHTML = `<img src="${imgSrc}" alt="${escapeHtml(hero.name)}">`;
                            }
                            document.body.appendChild(ghostEl);
                        }
                        if (!isDragging) return;
                        if (ghostEl) {
                            ghostEl.style.transform = `translate3d(${ev.clientX - 56}px, ${ev.clientY - 78}px, 0) scale(1.06)`;
                        }
                        const hit = resolveDropTarget(ev.clientX, ev.clientY);
                        hoveredSlotIdx = hit.slotIdx;
                        hoveredPicker = hit.inPicker;
                        clearDropHighlights();
                        if (hoveredSlotIdx !== null && hoveredSlotIdx !== slotIdx) {
                            const targetEl = grid3x3.querySelector(`.hv-chibi-slot[data-slot-idx="${hoveredSlotIdx}"]`);
                            if (targetEl) targetEl.classList.add('drop-target');
                        } else if (hoveredPicker && pickerCardEl) {
                            pickerCardEl.classList.add('drop-remove-hover');
                        }
                    };

                    const cleanup = () => {
                        window.removeEventListener('pointermove', onMove);
                        window.removeEventListener('pointerup', onUp);
                        window.removeEventListener('pointercancel', onCancel);
                        slotEl.classList.remove('dragging-source');
                        grid3x3.classList.remove('is-dragging');
                        clearDropHighlights();
                        if (ghostEl) {
                            ghostEl.remove();
                            ghostEl = null;
                        }
                    };

                    const onUp = (ev) => {
                        if (isDragging) {
                            const finalHit = resolveDropTarget(ev.clientX, ev.clientY);
                            const destSlot = finalHit.slotIdx ?? hoveredSlotIdx;
                            const dropToPicker = finalHit.inPicker || hoveredPicker;
                            cleanup();
                            if (destSlot !== null && destSlot !== slotIdx) {
                                const prevDest = state.draftSlots[destSlot];
                                state.draftSlots[destSlot] = state.draftSlots[slotIdx];
                                state.draftSlots[slotIdx] = prevDest;
                                state.selectedSlotIndex = destSlot;
                                state.formationDirty = true;
                                renderFormation();
                            } else if (dropToPicker) {
                                state.draftSlots[slotIdx] = null;
                                state.selectedSlotIndex = slotIdx;
                                state.formationDirty = true;
                                renderFormation();
                            }
                            return;
                        }

                        cleanup();
                        const now = performance.now();
                        if (lastFormSlotTap.slotIdx === slotIdx && (now - lastFormSlotTap.time) <= 380) {
                            // Double-click / double-tap -> return hero to warehouse
                            lastFormSlotTap = { slotIdx: -1, time: 0 };
                            state.draftSlots[slotIdx] = null;
                            state.selectedSlotIndex = slotIdx;
                            state.formationDirty = true;
                            renderFormation();
                        } else {
                            lastFormSlotTap = { slotIdx, time: now };
                            syncSelectedSlotClass(slotIdx);
                        }
                    };

                    const onCancel = () => {
                        cleanup();
                    };

                    window.addEventListener('pointermove', onMove, { passive: true });
                    window.addEventListener('pointerup', onUp);
                    window.addEventListener('pointercancel', onCancel);
                });
            } else {
                slotEl.title = `Ô #${slotIdx + 1} (${rowTag}) — Trống (Chạm chọn ô rồi chọn tướng bên dưới hoặc kéo tướng vào đây)`;
                slotEl.innerHTML = `
                    <span class="hv-chibi-empty-tag">#${slotIdx + 1} ${rowTag}</span>
                    <span class="hv-chibi-plus">+</span>
                    <div class="hv-chibi-ring empty-ring"></div>
                `;
                slotEl.onclick = () => {
                    lastFormSlotTap = { slotIdx: -1, time: 0 };
                    syncSelectedSlotClass(slotIdx);
                };
            }
            grid3x3.appendChild(slotEl);
        }
    }

    grid3x3.querySelectorAll('canvas.hv-chibi-unit-canvas[data-idle-key]').forEach((canvasEl, idx) => {
        const key = canvasEl.dataset.idleKey;
        const sheet = assetLoader.getHeroIdleSheet(key);
        const fallback = assetLoader.getHeroSprite(key);
        const phase = Number(canvasEl.dataset.idlePhase || (0.35 + idx * 1.15));
        mountHeroDetailIdleCanvas(canvasEl, sheet, fallback, phase, 216);
    });

    const picker = document.getElementById('formationHeroPicker');
    const prevPickerScroll = picker ? picker.scrollTop : 0;
    picker.innerHTML = '';
    const pickerHeroes = state.data.heroes
        .filter(h => state.formationFactionFilter === 'ALL' || h.faction === state.formationFactionFilter)
        .slice()
        .sort((a, b) =>
            ((state.draftSlots.includes(b.id) ? 1 : 0) - (state.draftSlots.includes(a.id) ? 1 : 0))
            || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0))
            || (b.level - a.level)
        );

    for (const h of pickerHeroes) {
        const usedAt = state.draftSlots.indexOf(h.id);
        const artImg = assetLoader.getHeroAvatar(h.assetKey);
        const fc = h.factionColor || '#38bdf8';
        const item = document.createElement('button');
        item.type = 'button';
        item.className = `hv-roster-tile hv-fpick-tile rarity-${h.rarity}${usedAt >= 0 ? ' in-team' : ''}`;
        item.title = `${h.name} (Lv.${h.level} • ${formatStarTierLabel(h.stars)} • ⚔️ ${fmtNum(h.stats.combatPower)})${usedAt >= 0 ? ` — Đang ở ô #${usedAt + 1} (Chạm để gỡ)` : ' — Chạm để xếp vào đội'}`;
        item.innerHTML = `
            <span class="hv-tile-faction" style="background:${fc};">${h.roleIcon}</span>
            <span class="hv-tile-lv">${h.level}</span>
            ${artImg
                ? `<img class="hv-tile-img" src="${artImg.src}" alt="${escapeHtml(h.name)}">`
                : `<div class="hv-tile-fallback" style="background:linear-gradient(135deg,${h.primaryColor},${h.accentColor});">${escapeHtml(h.name.slice(0, 2).toUpperCase())}</div>`}
            <div class="hv-tile-stars">${renderTileStarsHtml(h.stars)}</div>
            ${usedAt >= 0 ? '<span class="hv-fpick-check">✓</span>' : ''}
        `;
        item.onclick = () => {
            if (usedAt >= 0) {
                state.draftSlots[usedAt] = null;
                state.selectedSlotIndex = usedAt;
            } else {
                let targetSlot = state.selectedSlotIndex;
                if (state.draftSlots[targetSlot] != null) {
                    const firstEmpty = state.draftSlots.findIndex(x => x == null);
                    if (firstEmpty >= 0) targetSlot = firstEmpty;
                }
                state.draftSlots[targetSlot] = h.id;
                const nextEmpty = state.draftSlots.findIndex(x => x == null);
                if (nextEmpty >= 0) state.selectedSlotIndex = nextEmpty;
            }
            state.formationDirty = true;
            renderFormation();
        };
        picker.appendChild(item);
    }
    if (prevPickerScroll > 0) picker.scrollTop = prevPickerScroll;
}

export {
    runAction, renderFormation
};
