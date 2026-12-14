// Module app/hero-modal.js — Modal chi tiết tướng & codex, canvas xem trước tướng (heroPreviewRenderer)

import { BattleCanvasRenderer } from '../battle-canvas.js?v=hvbv147';
import { GameApi } from '../api.js?v=hvbv125';
import { mountHeroDetailIdleCanvas } from '../idle-animator.js?v=hvbv145';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon, renderTalentIcon } from '../item-icons.js?v=hvbv148';
import { assetLoader, escapeHtml, findHero, fmtCompact, fmtNum, formatEqStats, heroAvatarHtml, openHeroStatsDetailModal, refreshState, showToast, state, withActionLock } from './core.js';
import { formatStarTierLabel, heroAptitude, rarityStarLabel } from './shell.js';
import { openSkinPopup } from './skins.js';
import { isTestMode } from './extras.js';
import { closeSkillDetailPopup, openSkillDetailPopup, renderHeroSkillsListHtml, renderHeroStarsHtml, renderMiniHeroStarsHtml, renderSkillQuickStripHtml, renderTierFlamesHtml } from './hero-skills.js';
import { runAction } from './formation.js';
import { openAwakenFactionFodderModal, openAwakenPartnerPickerModal, openAwakenSelfModal, openComicConfirmModal } from './awaken-modals.js';
import { hasHvbvUi, hvbvTalentSlotHtml } from './hvbv-talent-ui.js';
import { hvbvSigilSlotHtml } from './hvbv-sigil-ui.js';
import { openCraftTalentPopup, openEquipmentUpgradeModal, openEquippedTalentDetailPopup, openHeroGearPickerPopup, openQuickMergeTalentModal, openTalentPickerPopup, openViewHeroTalentsPopup } from './upgrade-modals.js';
import { openCraftSigilPopup, openSigilDetailModal, openSigilPickerPopup } from './inventory.js';
import { openRelicCodexModal, openRelicDetailModal, openRelicExploreModal, openRelicPickerPopup, openRelicSetManagerModal, openRelicShopModal } from './relics.js';

// Loại sát thương theo bản gốc (Vật Công / Pháp Công) — quyết định chip Hấp Thu/Tham Lam, Thần Lực/Ma Lực, Anh Dũng/Chuyên Chú...
function dmgTypeTag(h) {
    if (!h || !h.damageTypeName) return '';
    const magic = h.damageType === 'MAGIC';
    return ` <span class="hv-dmg-type" title="Loại sát thương: ${escapeHtml(h.damageTypeName)}" style="display:inline-block;margin-left:4px;padding:0 6px;border-radius:8px;font-size:0.85em;font-weight:700;color:#fff;background:${magic ? '#7c3aed' : '#c2410c'};">${magic ? '🔮' : '⚔️'} ${escapeHtml(h.damageTypeName)}</span>`;
}

let heroPreviewRenderer = null;

function closeHeroModal() {
    state.selectedHeroId = null;
    state.selectedCodexCode = null;
    state.pickerSlotType = null;
    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;
    closeSkillDetailPopup();
    document.getElementById('heroModal').style.display = 'none';
}

function getHeroPreviewModes() {
    return [
        { key: 'ENTER', label: 'Xuất Trận' },
        { key: 'IDLE', label: 'Idle' },
        { key: 'SKILL1', label: 'Kỹ Năng 1' },
        { key: 'BASIC', label: 'Đánh Thường' },
        { key: 'ULTIMATE', label: 'Tuyệt Kỹ' },
        { key: 'HURT', label: 'Trúng Đòn' },
        { key: 'DEATH', label: 'Hạ Gục' },
        { key: 'VICTORY', label: 'Thắng' }
    ];
}

function renderHeroPreviewDockHtml(activePreviewMode) {
    const primary = [
        { key: 'BASIC', label: '⚔️ Đánh' },
        { key: 'SKILL1', label: '⚡ KN1' },
        { key: 'ULTIMATE', label: '🔥 Tuyệt Kỹ' }
    ];
    const secondary = [
        { key: 'ENTER', label: 'Xuất Trận' },
        { key: 'IDLE', label: 'Idle' },
        { key: 'HURT', label: 'Trúng Đòn' },
        { key: 'DEATH', label: 'Hạ Gục' },
        { key: 'VICTORY', label: 'Thắng' }
    ];
    const spd = state.previewSpeed || 1;
    return `
        <div class="hv-preview-dock">
            <div class="hv-preview-row primary">
                ${primary.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
                <button type="button" class="preview-btn hv-preview-spd${spd > 1 ? ' active' : ''}" id="btnPreviewSpeed">Tốc x${spd}</button>
            </div>
            <div class="hv-preview-row secondary">
                ${secondary.map(m => `<button type="button" class="preview-btn sm${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;
}

function bindModalPreviewCanvas(heroLike, activePreviewMode) {
    const body = document.getElementById('heroModalBody');
    const previewCanvas = document.getElementById('heroPreviewCanvas');
    if (previewCanvas) {
        const rect = previewCanvas.getBoundingClientRect();
        const aspect = (rect.width > 80 && rect.height > 80) ? (rect.height / rect.width) : (780 / 480);
        const logicalH = Math.max(660, Math.min(920, Math.round(480 * aspect)));
        heroPreviewRenderer = new BattleCanvasRenderer(previewCanvas, assetLoader, {
            logicalWidth: 480,
            logicalHeight: logicalH,
            previewMode: false,
            suppressHudRelics: true
        });
        heroPreviewRenderer.setSpeed(state.previewSpeed || 1);
        heroPreviewRenderer.playHeroPreview(heroLike, activePreviewMode);
        body.querySelectorAll('.preview-btn[data-preview]').forEach(btn => {
            btn.onclick = () => {
                const mode = btn.dataset.preview || 'IDLE';
                state.heroPreviewMode = mode;
                body.querySelectorAll('.preview-btn[data-preview]').forEach(b => b.classList.toggle('active', b === btn));
                heroPreviewRenderer?.setSpeed(state.previewSpeed || 1);
                heroPreviewRenderer?.playHeroPreview(heroLike, mode);
            };
        });
        const spdBtn = document.getElementById('btnPreviewSpeed');
        if (spdBtn) {
            spdBtn.onclick = () => {
                state.previewSpeed = (state.previewSpeed || 1) === 1 ? 2 : 1;
                spdBtn.textContent = `Tốc x${state.previewSpeed}`;
                spdBtn.classList.toggle('active', state.previewSpeed > 1);
                heroPreviewRenderer?.setSpeed(state.previewSpeed);
            };
        }
    }
}

function buildHeroStageVisualHtml(heroLike, viewMode) {
    const artImg = assetLoader.getHeroImage(heroLike.assetKey);
    const spriteImg = assetLoader.getHeroSprite(heroLike.assetKey);
    const idleSheet = assetLoader.getHeroIdleSheet(heroLike.assetKey);
    const fc = heroLike.factionColor || '#38bdf8';
    if (viewMode === 'sprite' && (idleSheet || spriteImg)) {
        const chibiMedia = idleSheet
            ? `<canvas class="hv-stage-chibi hv-stage-chibi-canvas" data-idle-key="${escapeHtml(heroLike.assetKey)}" role="img" aria-label="${escapeHtml(heroLike.name)}"></canvas>`
            : `<img class="hv-stage-chibi hv-stage-chibi-still" src="${spriteImg.src}" alt="${escapeHtml(heroLike.name)}">`;
        return `
            <div class="hv-stage-sprite-bg" style="--faction-glow:${fc};">
                <div class="hv-chibi-anchor">
                    <div class="hv-pedestal-ring"></div>
                    ${chibiMedia}
                </div>
            </div>
        `;
    }
    if (artImg) {
        return `<img class="hv-stage-splash" src="${artImg.src}" alt="${escapeHtml(heroLike.name)}"${heroLike.skinFilter ? ` style="filter:${escapeHtml(heroLike.skinFilter)}"` : ''}>`;
    }
    return `
        <div class="hv-stage-fallback" style="background:linear-gradient(145deg, ${heroLike.primaryColor || fc}, #0b183a);">
            <span>${escapeHtml((heroLike.name || '?').slice(0, 2).toUpperCase())}</span>
        </div>
    `;
}

function mountHeroStageIdleCanvases(rootEl) {
    if (!rootEl) return;
    rootEl.querySelectorAll('canvas.hv-stage-chibi-canvas[data-idle-key]').forEach((canvasEl, idx) => {
        const key = canvasEl.dataset.idleKey;
        const idleSheet = assetLoader.getHeroIdleSheet(key);
        const fallbackImg = assetLoader.getHeroSprite(key);
        mountHeroDetailIdleCanvas(canvasEl, idleSheet, fallbackImg, 0.35 + idx * 0.7);
    });
}

function renderCodexModal(c) {
    const body = document.getElementById('heroModalBody');
    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.codexModalTab || 'stats';
    const statMode = state.codexStatMode || 'max';
    const stageView = state.heroStageView || 'art';
    const shownStats = statMode === 'base' ? c.baseStats : c.maxStats;
    const fc = c.factionColor || '#38bdf8';
    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';
    const heroPreviewModel = {
        ...c,
        level: statMode === 'base' ? 1 : 100,
        stats: shownStats
    };

    const allCodex = state.data?.codex || [];
    const filteredCodex = allCodex.filter(x => state.codexFactionFilter === 'ALL' || x.faction === state.codexFactionFilter);
    const navList = filteredCodex.some(x => x.templateCode === c.templateCode) ? filteredCodex : allCodex;
    const navIdx = navList.findIndex(x => x.templateCode === c.templateCode);
    const canCycle = navList.length > 1 && navIdx >= 0;

    const drawerContentHtml = `<div class="hv-drawer-title">⚡ Bộ Kỹ Năng Anh Hùng</div>${renderHeroSkillsListHtml(c, true)}`;

    body.innerHTML = `
        <div class="hv-ref-screen rarity-${c.rarity} tab-${modalTab}" style="--faction-glow:${fc};">
            <div class="hv-bg-art-layer">
                ${modalTab === 'preview'
                    ? `<canvas id="heroPreviewCanvas" class="hv-preview-arena-canvas" width="480" height="700"></canvas>`
                    : `${buildHeroStageVisualHtml(c, stageView)}<div class="hv-ref-vignette"></div>`}
            </div>

            <!-- TOP HEADER: Crest | Slanted Gold Name Ribbon + Stars | Top-Right Round Icons -->
            <div class="hv-ref-header">
                <div class="hv-grand-crest rarity-${c.rarity}" title="Độ hiếm ${rarityStarLabel(c.rarity)}">
                    <span class="hv-crest-wings">⚜</span>
                    <strong>${rarityStarLabel(c.rarity)}</strong>
                </div>

                <div class="hv-name-banner-wrap">
                    <div class="hv-name-ribbon">
                        <span class="hv-faction-orb" style="background:${fc};" title="${escapeHtml(c.factionName)}">${c.roleIcon}</span>
                        <h3>${escapeHtml(c.name)}</h3>
                    </div>
                    <div class="hv-star-plate">
                        ${modalTab === 'preview' ? '<span class="hv-preview-tag">⚔️ XEM THỬ 1v5</span>' : renderHeroStarsHtml(statMode === 'base' ? c.baseStars : 20)}
                    </div>
                </div>

                ${modalTab === 'preview' ? `
                <button type="button" class="hv-preview-exit-btn" id="btnExitPreview" title="Quay lại hồ sơ">✕ Thoát</button>
                ` : `
                <div class="hv-top-icon-pair">
                    <button type="button" class="hv-round-ico-btn" id="btnToggleStageView" title="Đổi Tranh / Mô hình Chibi">
                        <span>${stageView === 'sprite' ? '🎨' : '🧍'}</span>
                        <small>${stageView === 'sprite' ? 'Tranh' : 'Chibi'}</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn${c.canClaimReward ? ' pulse-gold' : ''}" id="btnCodexTopReward" title="Đồ Giám" ${c.canClaimReward ? '' : 'disabled'}>
                        <span>${c.owned ? '💎' : '🔒'}</span>
                        <small>Đồ Giám</small>
                    </button>
                </div>
                `}
            </div>

            <!-- LEFT FLOATING STAT + 2x2 SKILL COLUMN (Exact Reference Layout) -->
            ${modalTab === 'stats' ? `
            <div class="hv-ref-left-col">
                <div class="hv-power-line" title="Lực chiến: ${fmtNum(shownStats.combatPower)}">
                    <span class="hv-power-lbl">LỰC CHIẾN</span>
                    <strong class="hv-power-num">${fmtNum(shownStats.combatPower)}</strong>
                </div>
                <div class="hv-role-line">
                    <span class="hv-role-badge" style="color:${fc};">${c.roleIcon}</span>
                    <span>${escapeHtml(c.roleName)} (${escapeHtml(c.factionName)})${dmgTypeTag(c)}</span>
                </div>
                <div class="hv-qual-line"><span>Tư chất: <strong class="hv-apt-num">${heroAptitude(c.rarity)}</strong></span></div>
                <div class="hv-qual-line">
                    <span>💎 Đồ Giám: <strong>+${c.rewardGems}</strong></span>
                    <span class="hv-cap-tag">${c.owned ? 'Đã sở hữu' : 'Chưa có'}</span>
                    ${!c.owned && isTestMode() ? '<button type="button" class="hv-cap-tag hv-dev-grant" id="btnDevGrantHero" title="Chỉ có ở chế độ thử nghiệm">🧪 Nhận thử</button>' : ''}
                </div>
                <div class="hv-lv-line">
                    <span>Cấp: <strong>${statMode === 'base' ? '1/30' : '500/500'}</strong></span>
                    <span class="hv-cap-tag">${statMode === 'base' ? 'Cơ bản' : 'Tối đa'}</span>
                </div>
                <div class="hv-tier-line">
                    <span>Tiến bậc:</span>
                    <div class="hv-flame-row">${renderTierFlamesHtml(statMode === 'base' ? 1 : 6)}</div>
                </div>

                <div class="hv-skew-stats">
                    <div class="hv-skew-row">
                        <span class="hv-sk-k">HP</span>
                        <strong class="hv-sk-v">${fmtNum(shownStats.hp)}</strong>
                        <button type="button" class="hv-info-bang" id="btnHeroStatTip" title="Bạo kích: ${Math.round(shownStats.critRate * 100)}%">!</button>
                    </div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Công</span><strong class="hv-sk-v">${fmtNum(shownStats.atk)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Thủ</span><strong class="hv-sk-v">${fmtNum(shownStats.def)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Tốc Độ</span><strong class="hv-sk-v">${fmtNum(shownStats.spd)}</strong></div>
                </div>
                <div class="hv-stat-tip-pop" id="heroStatTipPop" style="display:none;">
                    💥 Bạo kích: <strong>${Math.round(shownStats.critRate * 100)}%</strong> • ${escapeHtml(c.title)}
                </div>

                ${renderSkillQuickStripHtml(c, true)}

                <button type="button" class="hv-form-badge" id="btnFormBadgeToggle">
                    <small>Hình thái:</small>
                    <strong>${stageView === 'sprite' ? 'Chibi' : 'Tranh'}</strong>
                </button>
            </div>
            ` : (modalTab === 'preview' ? '' : `
            <div class="hv-ref-center-drawer">
                <div class="hv-drawer-scroll">${drawerContentHtml}</div>
            </div>
            `)}

            <!-- RIGHT FLOATING VERTICAL TAB RAIL -->
            <div class="hv-ref-right-rail">
                <button type="button" class="hv-rtab${modalTab === 'stats' ? ' active' : ''}" data-codexmodaltab="stats">
                    <span>✨</span><small>Hồ sơ</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'skills' ? ' active' : ''}" data-codexmodaltab="skills">
                    <span>⚡</span><small>Kỹ năng</small>
                </button>
                <button type="button" class="hv-rtab-circle${modalTab === 'preview' ? ' active' : ''}" data-codexmodaltab="preview" title="Xem hoạt ảnh chiến đấu 1v5">
                    🎬
                </button>
            </div>

            <!-- BOTTOM FLOATING ACTION BAR & YELLOW CHEVRON ARROWS -->
            <div class="hv-ref-bottom-bar">
                ${canCycle ? `<button type="button" class="hv-yellow-chevron left" id="btnPrevHero" title="Tướng trước">◀</button>` : '<span class="hv-chevron-spacer"></span>'}

                <div class="hv-ref-bottom-center">
                    ${modalTab === 'stats' ? `
                        <div class="hv-codex-mode-row">
                            <button type="button" class="hv-mini-pill-btn${statMode === 'base' ? ' active' : ''}" data-codexstat="base">Lv.1 • ${c.baseStars}★</button>
                            <button type="button" class="hv-mini-pill-btn${statMode === 'max' ? ' active' : ''}" data-codexstat="max">Lv.500 • Mặt Trời 5</button>
                        </div>
                        ${c.canClaimReward ? `<button class="btn btn-gold btn-sm" id="btnClaimCodexSingle" style="margin-top:4px;width:100%;">🎁 Nhận Thưởng Đồ Giám (+${c.rewardGems} 💎)</button>` : ''}
                    ` : (modalTab === 'preview' ? renderHeroPreviewDockHtml(activePreviewMode) : '')}
                </div>

                ${canCycle ? `<button type="button" class="hv-yellow-chevron right" id="btnNextHero" title="Tướng kế tiếp">▶</button>` : '<span class="hv-chevron-spacer"></span>'}
            </div>
        </div>
    `;

    mountHeroStageIdleCanvases(body);

    const btnExitCodexPrev = document.getElementById('btnExitPreview');
    if (btnExitCodexPrev) {
        btnExitCodexPrev.onclick = () => {
            state.codexModalTab = 'stats';
            renderCodexModal(c);
        };
    }

    body.querySelectorAll('[data-codexmodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.codexModalTab = btn.dataset.codexmodaltab || 'stats';
            renderCodexModal(c);
        };
    });
    body.querySelectorAll('.hv-sk-sq[data-jump-skill]').forEach(tile => {
        tile.onclick = () => {
            openSkillDetailPopup(c, Number(tile.dataset.jumpSkill), true);
        };
    });
    body.querySelectorAll('[data-open-skill-idx]').forEach(card => {
        card.onclick = () => {
            openSkillDetailPopup(c, Number(card.dataset.openSkillIdx), true);
        };
    });
    body.querySelectorAll('[data-codexstat]').forEach(btn => {
        btn.onclick = () => {
            state.codexStatMode = btn.dataset.codexstat || 'max';
            renderCodexModal(c);
        };
    });
    const tipBtn = document.getElementById('btnHeroStatTip');
    if (tipBtn) {
        tipBtn.onclick = () => {
            openHeroStatsDetailModal(c, shownStats, `${statMode === 'base' ? 'Cơ bản Lv.1' : 'Tối đa Lv.100'} • ${c.title || ''}`);
        };
    }
    const doToggleStage = () => {
        state.heroStageView = state.heroStageView === 'sprite' ? 'art' : 'sprite';
        renderCodexModal(c);
    };
    const toggleBtn = document.getElementById('btnToggleStageView');
    if (toggleBtn) toggleBtn.onclick = doToggleStage;
    const formBadge = document.getElementById('btnFormBadgeToggle');
    if (formBadge) formBadge.onclick = doToggleStage;
    const devGrant = document.getElementById('btnDevGrantHero');
    if (devGrant) devGrant.onclick = () => withActionLock(async () => {
        try {
            await GameApi.devGrantHero(c.templateCode);
            showToast(`Đã nhận thử ${c.name} (test-mode).`);
            await refreshState();
            const fresh = (state.data?.codex || []).find(x => x.templateCode === c.templateCode);
            renderCodexModal(fresh || c);
        } catch (e) { showToast(e.message, true); }
    });

    if (canCycle) {
        document.getElementById('btnPrevHero').onclick = () => {
            const prev = navList[(navIdx - 1 + navList.length) % navList.length];
            state.selectedCodexCode = prev.templateCode;
            renderCodexModal(prev);
        };
        document.getElementById('btnNextHero').onclick = () => {
            const next = navList[(navIdx + 1) % navList.length];
            state.selectedCodexCode = next.templateCode;
            renderCodexModal(next);
        };
    }
    const doClaimCodex = () => withActionLock(async () => {
        try {
            const res = await GameApi.claimCodexReward(c.templateCode);
            showToast(`Đồ Giám ${res.heroName}: +${fmtNum(res.gemsGained)} 💎!`);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const claimBtn = document.getElementById('btnClaimCodexSingle');
    if (claimBtn) claimBtn.onclick = doClaimCodex;
    const topClaimBtn = document.getElementById('btnCodexTopReward');
    if (topClaimBtn && c.canClaimReward) topClaimBtn.onclick = doClaimCodex;
    bindModalPreviewCanvas(heroPreviewModel, activePreviewMode);
}

function getEquipGradeStars(eq) {
    const maxLv = Number(eq?.maxEnhanceLevel || 0);
    if (maxLv >= 40) return 5;
    if (maxLv >= 30) return 4;
    if (maxLv >= 20) return 3;
    if (maxLv >= 15) return 2;
    return 1;
}

function renderHeroModal(h) {
    const body = document.getElementById('heroModalBody');
    const stageView = state.heroStageView || 'art';
    const fc = h.factionColor || '#38bdf8';

    const slotOrder = [
        { type: 'WEAPON', icon: '⚔️', short: 'Vũ Khí' },
        { type: 'ACCESSORY', icon: '💍', short: 'Phụ Kiện' },
        { type: 'ARMOR', icon: '🛡️', short: 'Giáp' },
        { type: 'BOOTS', icon: '👢', short: 'Giày' }
    ];

    const equippedItems = h.equippedItems || [];
    const equippedCount = equippedItems.length;
    const gearGridTilesHtml = slotOrder.map(s => {
        const eq = equippedItems.find(item => item.slotType === s.type);
        if (eq) {
            const gStars = '★'.repeat(getEquipGradeStars(eq));
            return `
                <button type="button" class="hv-gear-sq modal-gear-slot equipped" data-slot="${s.type}"
                    style="--gear-color:${eq.gradeColor};"
                    title="${s.short} [${eq.gradeName}] +${eq.enhanceLevel} • ${eq.setName} (${formatEqStats(eq)})">
                    <span class="hv-gear-sq-top">Cấp +${eq.enhanceLevel}</span>
                    <span class="hv-gear-sq-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 42)}</span>
                    <span class="hv-gear-sq-stars">${gStars}</span>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-gear-sq modal-gear-slot empty" data-slot="${s.type}" title="${s.short}: Trống — Chạm để mặc">
                <span class="hv-gear-sq-top empty-top">${s.short}</span>
                <span class="hv-gear-sq-ico dimmed">${renderEquipIcon(s.type, 'GUARDIAN', 'BLUE', 36)}</span>
                <span class="hv-gear-sq-plus">+ Mặc</span>
            </button>
        `;
    }).join('');

    const setBonusList = h.activeSetBonuses || [];
    const setBonusHtml = setBonusList.map(b =>
        `<span class="set-chip">✨ ${escapeHtml(b.setName)} (${b.equippedCount}/4): ${escapeHtml(b.twoPieceDesc)}${b.fourPieceActive ? ' + ' + escapeHtml(b.fourPieceDesc) : ''}</span>`
    ).join('');
    const hasTwoSet = setBonusList.length > 0;
    const hasFourSet = setBonusList.some(b => b.fourPieceActive);
    const primarySet = setBonusList[0] || null;

    const allEquips = state.data?.equipments || [];
    const canQuickEquip = slotOrder.some(s =>
        !equippedItems.some(eq => eq.slotType === s.type)
        && allEquips.some(eq => eq.slotType === s.type && !eq.equippedHeroId)
    );

    const fodderHeroes = state.data.heroes.filter(other =>
        other.id !== h.id && other.faction === h.faction && !other.deployedInFormation
    );
    const fodderOptions = fodderHeroes.map(f =>
        `<option value="${f.id}">${escapeHtml(f.name)} (${f.rarity} • Lv.${f.level})</option>`
    ).join('');

    const allHeroes = state.data?.heroes || [];
    const filteredHeroes = allHeroes.filter(hero => state.heroFactionFilter === 'ALL' || hero.faction === state.heroFactionFilter);
    const navList = filteredHeroes.some(hero => hero.id === h.id) ? filteredHeroes : allHeroes;
    const navIdx = navList.findIndex(hero => hero.id === h.id);
    const canCycle = navList.length > 1 && navIdx >= 0;

    const previewModes = getHeroPreviewModes();
    const activePreviewMode = state.heroPreviewMode || 'IDLE';

    heroPreviewRenderer?.stop();
    heroPreviewRenderer = null;

    const modalTab = state.heroModalTab || 'stats';
    const needsBreakthrough = h.level >= h.maxLevelForTier && h.tier < 6;
    const isMaxCap = h.level >= h.maxLevelForTier && h.tier >= 6;
    const shardPct = h.starUpShardCost > 0 ? Math.min(100, Math.round((h.shards / h.starUpShardCost) * 100)) : 100;

    const sigilSlots = h.sigils || [];
    const unequippedSigils = (state.data?.sigils || []).filter(sg => !sg.equippedHeroId);
    const hasFreeSigilSlot = sigilSlots.some(sl => sl.unlocked && !sl.equipped) && unequippedSigils.length > 0;
    const sigilSlotsHtml = (sigilSlots.length > 0 ? sigilSlots : [
        { slotIndex: 0, slotLabel: 'Ấn Ký 1', requiredStars: 5, unlocked: h.stars >= 5, equipped: false, sigil: null },
        { slotIndex: 1, slotLabel: 'Ấn Ký 2', requiredStars: 9, unlocked: h.stars >= 9, equipped: false, sigil: null }
    ]).map(sl => {
        if (hasHvbvUi()) return hvbvSigilSlotHtml(sl, unequippedSigils.length);
        if (!sl.unlocked) {
            return `
                <button type="button" class="hv-rune-tile locked modal-sigil-slot" data-sigilslot="${sl.slotIndex}" data-locked="1" data-reqstars="${sl.requiredStars}"
                    title="${escapeHtml(sl.slotLabel)} mở khóa khi tướng đạt ${sl.requiredStars}★">
                    <span class="hv-rune-ico">🔒</span>
                    <small>${sl.requiredStars}★ mở</small>
                </button>
            `;
        }
        if (sl.equipped && sl.sigil) {
            const sg = sl.sigil;
            return `
                <button type="button" class="hv-rune-tile equipped modal-sigil-slot" data-sigilslot="${sl.slotIndex}" data-sigilid="${sg.id}"
                    style="--sigil-col:${sg.gradeColor};"
                    title="${escapeHtml(sg.typeName)} • ${escapeHtml(sg.statSummary)}">
                    <span class="hv-rune-hex">${renderSigilIcon(sg.sigilType, sg.grade, 40)}</span>
                    <small>${escapeHtml(sg.typeName.replace('Ấn ', ''))}</small>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-rune-tile empty modal-sigil-slot" data-sigilslot="${sl.slotIndex}"
                title="${escapeHtml(sl.slotLabel)} — Chạm để gắn Ấn Ký từ túi">
                ${unequippedSigils.length > 0 ? '<span class="notif-dot"></span>' : ''}
                <span class="hv-rune-ico">➕</span>
                <small>${escapeHtml(sl.slotLabel)}</small>
            </button>
        `;
    }).join('');

    const gearLeftColumnHtml = `
        <div class="hv-ref-gear-col">
            <div class="hv-stand-banner" title="${primarySet ? `${primarySet.setName}: ${primarySet.twoPieceDesc}${primarySet.fourPieceActive ? ' + ' + primarySet.fourPieceDesc : ''}` : 'Mặc 2 hoặc 4 món cùng bộ để kích hoạt bộ trang bị'}">
                <div class="hv-stand-text">
                    <strong>${primarySet ? escapeHtml(primarySet.setName) : 'Trang Bị'}</strong>
                    <small>${primarySet ? `Bộ ${primarySet.equippedCount}/4` : `Đang mặc ${equippedCount}/4`}</small>
                </div>
                <span class="hv-stand-orb">${primarySet ? '✨' : '⚔️'}</span>
            </div>

            <div class="hv-gear-grid-2x2">
                ${gearGridTilesHtml}
            </div>

            <div class="hv-rune-row">
                ${sigilSlotsHtml}
            </div>
        </div>
    `;

    // Awakening material selection state per hero (supports real duplicate copies + shards)
    const allHeroesList = state.data?.heroes || [];
    if (!state.awakenDraft || state.awakenDraft.heroId !== h.id || state.awakenDraft.stars !== h.stars) {
        const aw0 = h.awakening;
        const autoSelfCopies = aw0 && aw0.canAwakenFurther
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === h.templateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))
                .slice(0, aw0.selfCopiesNeeded)
                .map(oh => oh.id)
            : [];
        const autoPartnerHero = aw0?.partnerTemplateCode
            ? allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw0.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0]
            : null;
        const autoPartnerMode = aw0?.partnerTemplateCode
            ? (autoPartnerHero ? 'HERO' : (aw0.partnerShardsHave >= aw0.partnerShardsNeeded ? 'SHARDS' : null))
            : null;
        state.awakenDraft = {
            heroId: h.id,
            stars: h.stars,
            selfFodderHeroIds: autoSelfCopies,
            partnerMode: autoPartnerMode, // 'HERO' | 'SHARDS' | null
            partnerFodderHeroId: autoPartnerHero ? autoPartnerHero.id : null,
            factionFodderHeroIds: [],
            factionShardHeroIds: []
        };
    }
    const awDraft = state.awakenDraft;
    const aw = h.awakening;

    // Validate draft entries against latest heroes
    awDraft.selfFodderHeroIds = (awDraft.selfFodderHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.id !== h.id && sh.templateCode === h.templateCode && !sh.deployedInFormation;
    });
    if (awDraft.partnerMode === 'HERO') {
        const ph = awDraft.partnerFodderHeroId ? findHero(awDraft.partnerFodderHeroId) : null;
        if (!ph || ph.id === h.id || ph.templateCode !== aw?.partnerTemplateCode || ph.deployedInFormation) {
            const fallbackPartner = allHeroesList
                .filter(oh => oh.id !== h.id && oh.templateCode === aw?.partnerTemplateCode && !oh.deployedInFormation)
                .sort((a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id))[0];
            awDraft.partnerFodderHeroId = fallbackPartner ? fallbackPartner.id : null;
            if (!awDraft.partnerFodderHeroId) awDraft.partnerMode = null;
        }
    }
    const reservedOtherIds = new Set([
        ...(awDraft.selfFodderHeroIds || []),
        ...(awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId ? [awDraft.partnerFodderHeroId] : [])
    ]);
    awDraft.factionFodderHeroIds = (awDraft.factionFodderHeroIds || []).filter(fid => {
        const fh = findHero(fid);
        return fh && fh.id !== h.id && fh.faction === h.faction && !fh.deployedInFormation && !reservedOtherIds.has(fid);
    });
    awDraft.factionShardHeroIds = (awDraft.factionShardHeroIds || []).filter(sid => {
        const sh = findHero(sid);
        return sh && sh.faction === h.faction && !awDraft.factionFodderHeroIds.includes(sid) && !reservedOtherIds.has(sid);
    });

    const selfByShardsCount = Math.floor((h.shards || 0) / 50);
    const selfSelectedOrAvailable = aw && aw.canAwakenFurther
        ? Math.min(aw.selfCopiesNeeded, awDraft.selfFodderHeroIds.length + selfByShardsCount)
        : 0;
    const selfReady = aw && aw.canAwakenFurther && selfSelectedOrAvailable >= aw.selfCopiesNeeded;
    const partnerSelectedCount = aw?.partnerTemplateCode
        ? ((awDraft.partnerMode === 'SHARDS' && aw.partnerShardsHave >= aw.partnerShardsNeeded)
            || (awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId != null) ? 1 : 0)
        : 1;
    const factionSelectedCount = awDraft.factionFodderHeroIds.length + awDraft.factionShardHeroIds.length;
    const allAwakenSelected = aw && aw.canAwakenFurther
        && selfReady
        && partnerSelectedCount >= 1
        && factionSelectedCount >= aw.factionFoddersNeeded
        && (state.data?.profile?.gold ?? 0) >= aw.goldCost
        && (state.data?.profile?.breakthroughStones ?? 0) >= (aw.stoneCost || 0);

    const selfImg = assetLoader.getHeroAvatar(h.assetKey);
    const partnerImg = aw?.partnerAssetKey ? assetLoader.getHeroAvatar(aw.partnerAssetKey) : null;
    const firstPickedFactionHero = (awDraft.factionFodderHeroIds[0] && findHero(awDraft.factionFodderHeroIds[0]))
        || (awDraft.factionShardHeroIds[0] && findHero(awDraft.factionShardHeroIds[0]))
        || null;
    const firstPickedFactionImg = firstPickedFactionHero ? assetLoader.getHeroAvatar(firstPickedFactionHero.assetKey) : null;
    const ownedStones = state.data?.profile?.breakthroughStones ?? 0;
    const ownedGold = state.data?.profile?.gold ?? 0;
    const hasSelfEligible = !selfReady && ((state.data?.heroes || []).some(oh => oh.id !== h.id && oh.templateCode === h.templateCode && !oh.deployedInFormation) || (h.shards || 0) >= 50);
    const hasPartnerEligible = Boolean(aw?.partnerTemplateCode) && partnerSelectedCount < 1 && (aw.partnerCanUseHero || aw.partnerShardsHave >= aw.partnerShardsNeeded);
    const hasFactionEligible = Boolean(aw?.canAwakenFurther) && factionSelectedCount < aw.factionFoddersNeeded && Boolean(aw.quickReady);

    const awakenLeftColumnHtml = aw ? `
        <div class="hv-ref-awaken-col">
            <div class="hv-power-line" title="Lực chiến: ${fmtNum(h.stats.combatPower)}">
                <span class="hv-power-lbl">LỰC CHIẾN</span>
                <strong class="hv-power-num">${fmtNum(h.stats.combatPower)}</strong>
            </div>

            ${aw.canAwakenFurther ? `
                <div class="hv-awaken-star-row">
                    <div class="hv-awaken-stars-box">${renderHeroStarsHtml(aw.currentStars)}</div>
                    <span class="hv-awaken-arrow">➜</span>
                    <div class="hv-awaken-stars-box">${renderHeroStarsHtml(aw.nextStars)}</div>
                </div>

                <div class="hv-awaken-stat-lines">
                    <div class="hv-awaken-sline">
                        <span>Cấp tối đa:</span>
                        <strong>${aw.currentMaxLevel}</strong>
                        <span class="hv-awaken-arrow sm">➜</span>
                        <strong class="next">${aw.nextMaxLevel}</strong>
                    </div>
                    <div class="hv-awaken-sline">
                        <span>Tất cả kỹ năng:</span>
                        <strong>${aw.currentSkillLevel}</strong>
                        <span class="hv-awaken-arrow sm">➜</span>
                        <strong class="next">${aw.nextSkillLevel}</strong>
                    </div>
                    <div class="hv-awaken-sline">
                        <span>Công/HP tăng:</span>
                        <strong class="next">+${aw.atkBonusPct}% / +${aw.hpBonusPct}%</strong>
                    </div>
                </div>

                <div class="hv-awaken-mat-label">Tiêu hao</div>
                <div class="hv-awaken-mat-row">
                    <button type="button" class="hv-awaken-mat-card${selfReady ? ' ready' : ' lack'}" id="btnAwakenMatSelf"
                        title="Bản thể ${escapeHtml(aw.selfName)}: ${awDraft.selfFodderHeroIds.length} bản thể trùng + ${aw.selfShardsHave} mảnh (Chạm để chọn)">
                        ${hasSelfEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${selfSelectedOrAvailable}/${aw.selfCopiesNeeded}</span>
                            ${selfImg ? `<img src="${selfImg.src}" alt="${escapeHtml(aw.selfName)}">` : `<span class="hv-awaken-mat-fb">${h.roleIcon}</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(Math.min(5, h.stars))}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${escapeHtml(aw.selfName)}</span>
                    </button>

                    ${aw.partnerTemplateCode ? `
                    <button type="button" class="hv-awaken-mat-card${partnerSelectedCount >= 1 ? ' ready' : ' lack'}" id="btnAwakenMatPartner"
                        title="Tướng chỉ định ${escapeHtml(aw.partnerName)}: Chạm để chọn tiêu hao">
                        ${hasPartnerEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${partnerSelectedCount}/1</span>
                            ${partnerImg ? `<img src="${partnerImg.src}" alt="${escapeHtml(aw.partnerName)}">` : `<span class="hv-awaken-mat-fb">👤</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(5)}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${escapeHtml(aw.partnerName)}</span>
                    </button>
                    ` : ''}

                    <button type="button" class="hv-awaken-mat-card qmark${factionSelectedCount >= aw.factionFoddersNeeded ? ' ready' : ' lack'}" id="btnAwakenMatFaction"
                        title="Phôi cùng hệ ${escapeHtml(h.factionName)}: Đã chọn ${factionSelectedCount}/${aw.factionFoddersNeeded} (Chạm để chọn tiêu hao)">
                        ${hasFactionEligible ? '<span class="hv-awaken-mat-dot"></span>' : ''}
                        <div class="hv-awaken-mat-frame${firstPickedFactionImg ? '' : ' qmark-bg'}">
                            <span class="hv-awaken-mat-fac" style="background:${fc};">${h.roleIcon}</span>
                            <span class="hv-awaken-mat-cnt">${factionSelectedCount}/${aw.factionFoddersNeeded}</span>
                            ${firstPickedFactionImg
                                ? `<img src="${firstPickedFactionImg.src}" alt="${escapeHtml(firstPickedFactionHero.name)}">`
                                : `<span class="hv-awaken-qmark">?</span>`}
                            <span class="hv-awaken-mat-stars">${renderMiniHeroStarsHtml(firstPickedFactionHero ? firstPickedFactionHero.stars : 5)}</span>
                        </div>
                        <span class="hv-awaken-mat-name">${firstPickedFactionHero && aw.factionFoddersNeeded === 1 ? escapeHtml(firstPickedFactionHero.name) : `Hệ ${escapeHtml(h.factionName)}`}</span>
                    </button>
                </div>

                <div class="hv-awaken-refund-note">
                    (Hoàn trả 100% vật liệu dùng khi tăng cấp, tiến bậc anh hùng: Vàng, Exp, Đá Tiến Bậc)
                </div>
            ` : `
                <div class="hv-awaken-max-box">
                    <div class="hv-awaken-stars-box" style="margin-bottom:6px;">${renderHeroStarsHtml(h.stars)}</div>
                    <strong>🏆 Đã đạt Thức Tỉnh Cực Hạn (${formatStarTierLabel(h.stars)})</strong>
                    <div style="font-size:10.5px;color:#fef08a;margin-top:3px;">Cấp tối đa: ${aw.currentMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel}</div>
                </div>
            `}
        </div>
    ` : '';

    const previewDrawerHtml = `
        <div class="hv-drawer-title">🎬 Xem Thử Hoạt Ảnh Chiến Đấu</div>
        <div class="hero-preview-box" style="margin-bottom:0;">
            <canvas id="heroPreviewCanvas" class="hero-preview-canvas" width="440" height="205"></canvas>
            <div class="preview-btn-row">
                ${previewModes.map(m => `<button type="button" class="preview-btn${activePreviewMode === m.key ? ' active' : ''}" data-preview="${m.key}">${m.label}</button>`).join('')}
            </div>
        </div>
    `;

    const talentSlots = h.talents || [];
    const talentEssence = state.data?.profile?.talentEssence ?? 0;
    const allTalentItems = state.data?.talentItems || [];
    const unequippedTalentItems = allTalentItems.filter(ti => !ti.equippedHeroId);
    const equippedTalentCodes = new Set(talentSlots.filter(s => s.equipped).map(s => s.talentCode));
    const hasEquippableTalent = unequippedTalentItems.some(ti => !equippedTalentCodes.has(ti.talentCode));
    const hasTalentActionDot = talentSlots.some(s => (s.unlocked && !s.equipped && hasEquippableTalent) || s.canMerge);
    const activeTalentSummary = talentSlots
        .filter(s => s.equipped)
        .map(s => `<span class="hv-talent-mini-tag" style="border-color:${s.gradeColor};color:${s.gradeColor};">${s.icon} ${escapeHtml(s.name)} (C.${s.grade})</span>`)
        .join(' ');

    const renderTalentSquareTile = (slot) => {
        if (!slot) return '';
        if (hasHvbvUi()) return hvbvTalentSlotHtml(slot);
        if (!slot.unlocked) {
            return `
                <div class="hv-talent-sq-wrap">
                    <button type="button" class="hv-talent-sq locked" data-slot="${slot.slotIndex}" data-reqstars="${slot.requiredStars}"
                        title="${escapeHtml(slot.slotLabel)} — Mở khóa ở ${slot.requiredStars}★">
                        <span class="hv-talent-lock-ico">🔒</span>
                    </button>
                    <span class="hv-talent-sq-sub">Mở khóa ${slot.requiredStars}★</span>
                </div>
            `;
        }
        if (!slot.equipped) {
            return `
                <div class="hv-talent-sq-wrap">
                    <button type="button" class="hv-talent-sq empty btn-pick-talent" data-slot="${slot.slotIndex}"
                        title="${escapeHtml(slot.slotLabel)} — Chạm để gắn vật phẩm Thiên Phú từ kho">
                        <span class="hv-talent-plus-ico">+</span>
                    </button>
                    <span class="hv-talent-sq-sub open">Trống</span>
                </div>
            `;
        }
        const toneClass = slot.grade >= 4 ? 'grade-4' : (slot.grade === 3 ? 'grade-3' : (slot.grade === 2 ? 'grade-2' : 'grade-1'));
        const catBg = slot.category === 'OFFENSE'
            ? 'radial-gradient(circle at 50% 42%, #fff3b0 0%, #f59e0b 48%, #7c2d12 100%)'
            : (slot.category === 'DEFENSE'
                ? 'radial-gradient(circle at 50% 42%, #e0f2fe 0%, #38bdf8 48%, #1e3a8a 100%)'
                : 'radial-gradient(circle at 50% 42%, #f3e8ff 0%, #a855f7 48%, #3b0764 100%)');
        return `
            <div class="hv-talent-sq-wrap">
                <button type="button" class="hv-talent-sq equipped ${toneClass} btn-open-eq-talent" data-slot="${slot.slotIndex}"
                    style="background:${catBg};border-color:${slot.gradeColor};"
                    title="${escapeHtml(slot.name)} • Cấp ${slot.grade} (${escapeHtml(slot.gradeLabel)}): ${escapeHtml(slot.description)}">
                    <span class="hv-talent-sq-lv">${slot.grade}</span>
                    ${slot.canMerge ? '<span class="hv-talent-sq-dot" title="Đủ 3 vật phẩm để ghép lên cấp!"></span>' : ''}
                    <span class="hv-talent-sq-ico">${renderTalentIcon(slot.talentCode, slot.grade, 46, 'skill')}</span>
                    <span class="hv-talent-sq-nm">${escapeHtml(slot.name)}</span>
                </button>
                <span class="hv-talent-sq-sub eq" style="color:${slot.gradeColor};">${escapeHtml(slot.gradeLabel)}</span>
            </div>
        `;
    };

    const talentLeftColumnHtml = `
        <div class="hv-ref-talent-col">
            <div class="hv-talent-top-row single">
                <button type="button" class="hv-talent-qbtn" id="btnTalentHelpTip" title="Quy tắc Thiên Phú">?</button>
            </div>
            <div class="hv-talent-help-pop" id="heroTalentHelpPop" style="display:none;">
                <strong>💠 Quy tắc Thiên Phú</strong><br>
                • 3 ô Thiên Phú mở khóa theo mốc sao: <strong>5★ / 7★ / 10★</strong>.<br>
                • Trang bị vật phẩm Thiên Phú từ kho; ghép <strong>3 vật phẩm cùng loại cùng cấp → 1 cấp cao hơn</strong> (Cấp 1 → 4).<br>
                • Không gắn trùng cùng loại Thiên Phú trên 1 tướng.
            </div>
            <div class="hv-talent-col-stack">
                ${renderTalentSquareTile(talentSlots[0])}
                ${renderTalentSquareTile(talentSlots[1])}
                ${renderTalentSquareTile(talentSlots[2])}
            </div>
        </div>
    `;

    // Bảo Khí (Relic System - Học Viện Bá Vương Exact Orbital Layout)
    const relicSlotOrder = [
        { type: 'CROWN', label: 'Vương Miện', pos: 0 },
        { type: 'CHALICE', label: 'Chén Thánh', pos: 1 },
        { type: 'TOME', label: 'Ma Điển', pos: 2 },
        { type: 'PENDANT', label: 'Bảo Liễn', pos: 3 }
    ];
    const heroRelics = h.equippedRelics || [];
    const heroRelicSets = h.activeRelicSetBonuses || [];
    const primaryRelicSet = heroRelicSets[0] || null;
    const unequippedRelics = (state.data?.relics || []).filter(r => !r.equippedHeroId);
    const hasRelicActionDot = heroRelics.length < 4 && unequippedRelics.length > 0;
    const renderRelicStars = (stars) => '★'.repeat(Math.max(1, Math.min(5, Number(stars || 1))));
    const heroArtImg = assetLoader.getHeroAvatar(h.assetKey);

    const relicSlotsOrbitalHtml = relicSlotOrder.map(s => {
        const eq = heroRelics.find(r => r.slotType === s.type);
        if (eq) {
            return `
                <button type="button" class="hv-relic-slot pos-${s.pos} equipped modal-relic-slot"
                    data-rslot="${s.type}" data-relicid="${eq.id}"
                    style="--relic-col:${eq.gradeColor};"
                    title="${escapeHtml(eq.slotName)} [${escapeHtml(eq.setName)}] • ${escapeHtml(eq.statSummary)}">
                    <span class="hv-relic-grade-bar">${escapeHtml(eq.gradeName)}</span>
                    ${eq.enhanceLevel > 0 ? `<span class="hv-relic-enh">+${eq.enhanceLevel}</span>` : ''}
                    <span class="hv-relic-ico">${renderRelicIcon(eq.slotType, eq.setType, eq.grade, 42)}</span>
                    <span class="hv-relic-stars">${renderRelicStars(eq.stars)}</span>
                </button>
            `;
        }
        return `
            <button type="button" class="hv-relic-slot pos-${s.pos} empty modal-relic-slot"
                data-rslot="${s.type}"
                title="${escapeHtml(s.label)} — Chạm để trang bị Bảo Khí">
                <span class="hv-relic-grade-bar empty">${escapeHtml(s.label)}</span>
                <span class="hv-relic-ico dimmed">${renderRelicIcon(s.type, 'VOID_AEGIS', 'RARE', 34)}</span>
                <span class="hv-relic-plus">+ Mặc</span>
            </button>
        `;
    }).join('');

    const relicLeftColumnHtml = `
        <div class="hv-ref-relic-stage">
            <button type="button" class="hv-relic-mgr-btn" id="btnRelicSetManager" title="Quản lý bộ đồ Bảo Khí">
                <span class="hv-relic-mgr-ring">🛡️</span>
                <small>Quản lý bộ đồ</small>
            </button>

            <div class="hv-relic-wheel-wrap">
                <div class="hv-relic-wheel${primaryRelicSet?.fourPieceActive ? ' full-set' : (primaryRelicSet ? ' two-set' : '')}"
                    style="--wheel-glow:${primaryRelicSet ? primaryRelicSet.colorHex : '#34d399'};">
                    <div class="hv-relic-wheel-ring"></div>
                    <div class="hv-relic-wheel-core" id="btnRelicCoreInfo" title="Xem cộng hưởng Bộ Bảo Khí">
                        <span class="hv-relic-core-glyph">${primaryRelicSet?.fourPieceActive ? '⚜' : (primaryRelicSet ? '✦' : '✧')}</span>
                        <small>${primaryRelicSet ? `${primaryRelicSet.equippedCount}/4` : `${heroRelics.length}/4`}</small>
                    </div>
                </div>
                ${relicSlotsOrbitalHtml}
            </div>

            <button type="button" class="hv-relic-help-btn" id="btnRelicHelpTip" title="Quy tắc Bảo Khí">?</button>
            <div class="hv-talent-help-pop hv-relic-help-pop" id="heroRelicHelpPop" style="display:none;">
                <strong>🏺 Hệ Thống Bảo Khí</strong><br>
                • Mỗi tướng trang bị 4 vị trí: <strong>Vương Miện, Chén Thánh, Ma Điển, Bảo Liễn</strong>.<br>
                • Phẩm chất: <strong>Thường → Hiếm → Sử Thi → Truyền Thuyết → Hoàn mỹ</strong>.<br>
                • Mặc <strong>2 món / 4 món</strong> cùng bộ để kích hoạt hiệu ứng Cộng Hưởng cực mạnh.<br>
                • Cường hóa tăng cấp (+20) và Tăng Sao (tối đa 5★) bằng phôi cùng phẩm.
            </div>

            <button type="button" class="hv-relic-link-row" id="btnRelicLinkBonus" title="Cộng Hưởng Bảo Khí của ${escapeHtml(h.name)}">
                <span class="hv-relic-chain">🔗</span>
                <div class="hv-relic-link-ava" style="border-color:${primaryRelicSet ? primaryRelicSet.colorHex : '#facc15'};">
                    ${heroArtImg ? `<img src="${heroArtImg.src}" alt="${escapeHtml(h.name)}">` : `<span>${h.roleIcon}</span>`}
                    <span class="hv-relic-link-lv">${h.level}</span>
                </div>
                <span class="hv-relic-chain">🔗</span>
                ${primaryRelicSet ? `<span class="hv-relic-set-chip" style="border-color:${primaryRelicSet.colorHex};">${escapeHtml(primaryRelicSet.setName)} (${primaryRelicSet.equippedCount}/4)</span>` : ''}
            </button>
        </div>
    `;

    const drawerContentHtml = `<div class="hv-drawer-title">⚡ Bộ Kỹ Năng Anh Hùng (Lv.${h.skillLevel || 1})</div>${renderHeroSkillsListHtml(h, false)}`;

    body.innerHTML = `
        <div class="hv-ref-screen rarity-${h.rarity} tab-${modalTab}" style="--faction-glow:${fc};">
            <div class="hv-bg-art-layer">
                ${modalTab === 'preview'
                    ? `<canvas id="heroPreviewCanvas" class="hv-preview-arena-canvas" width="480" height="700"></canvas>`
                    : `${buildHeroStageVisualHtml(h, stageView)}<div class="hv-ref-vignette"></div>`}
            </div>

            <!-- TOP HEADER: Grand Crest | Slanted Gold Name Ribbon + Stars | Top-Right Round Icons -->
            <div class="hv-ref-header">
                <div class="hv-grand-crest rarity-${h.rarity}" title="Độ hiếm ${rarityStarLabel(h.rarity)}">
                    <span class="hv-crest-wings">⚜</span>
                    <strong>${rarityStarLabel(h.rarity)}</strong>
                </div>

                <div class="hv-name-banner-wrap">
                    <div class="hv-name-ribbon">
                        <span class="hv-faction-orb" style="background:${fc};" title="${escapeHtml(h.factionName)}">${h.roleIcon}</span>
                        <h3>${escapeHtml(h.name)}</h3>
                    </div>
                    <div class="hv-star-plate">
                        ${modalTab === 'preview' ? '<span class="hv-preview-tag">⚔️ XEM THỬ 1v5</span>' : renderHeroStarsHtml(h.stars)}
                    </div>
                </div>

                ${modalTab === 'preview' ? `
                <button type="button" class="hv-preview-exit-btn" id="btnExitPreview" title="Quay lại chi tiết tướng">✕ Thoát</button>
                ` : `
                <div class="hv-top-icon-pair">
                    <button type="button" class="hv-round-ico-btn" id="btnToggleStageView" title="Đổi Tranh / Mô hình Chibi">
                        <span>${stageView === 'sprite' ? '🎨' : '🧍'}</span>
                        <small>${stageView === 'sprite' ? 'Tranh' : 'Chibi'}</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn" id="btnHeroSkin" title="Skin${h.skinName ? ': ' + escapeHtml(h.skinName) : ''}">
                        <span>👗</span>
                        <small>Skin</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn" id="btnTopSplitToShards" ${h.canSplitToShards ? '' : 'disabled'}
                        title="${escapeHtml(h.canSplitToShards ? 'Tách bản thể Lv.1 này thành +50 Mảnh cho bản chính' : (h.splitBlockReason || 'Chỉ tách được tướng Lv.1, không đeo đồ/Thiên Phú, không ra trận'))}">
                        <span>🧩</span>
                        <small>Tách</small>
                    </button>
                    <button type="button" class="hv-round-ico-btn reset-btn" id="btnModalReset" title="Tái sinh: Hoàn 100% tài nguyên" ${h.level <= 1 && h.tier <= 1 ? 'disabled' : ''}>
                        <span>♻️</span>
                        <small>Tái sinh</small>
                    </button>
                </div>
                `}
            </div>

            <!-- UPPER-RIGHT CIRCULAR GEAR MEDALLION (Exact Reference Position) -->
            <button type="button" class="hv-gear-medallion" data-heromodaltab="gear" title="Trang bị đang mặc: ${equippedCount}/4 (Chạm để mở)">
                <span class="hv-medallion-badge">${equippedCount}/4</span>
                <span class="hv-medallion-ico">⚔️</span>
                <span class="hv-medallion-lv">Lv.${h.level}</span>
            </button>

            <!-- LEFT FLOATING COLUMN: Dưỡng (Stats + 2x2 Skills) OR Trang bị (2x2 Gear + Runes + Artifact) -->
            ${modalTab === 'stats' ? `
            <div class="hv-ref-left-col">
                <div class="hv-power-line" title="Lực chiến: ${fmtNum(h.stats.combatPower)}">
                    <span class="hv-power-lbl">LỰC CHIẾN</span>
                    <strong class="hv-power-num">${fmtNum(h.stats.combatPower)}</strong>
                </div>
                <div class="hv-role-line">
                    <span class="hv-role-badge" style="color:${fc};">${h.roleIcon}</span>
                    <span>${escapeHtml(h.roleName)} (${escapeHtml(h.factionName)})${dmgTypeTag(h)}</span>
                </div>
                <div class="hv-qual-line"><span>Tư chất: <strong class="hv-apt-num">${heroAptitude(h.rarity)}</strong></span></div>
                <div class="hv-qual-line">
                    <span>🧩 Mảnh: <strong>${h.shards}/${h.starUpShardCost}</strong></span>
                </div>
                <div class="hv-lv-line">
                    <span>Cấp: <strong>${h.level}/${h.maxLevelForTier}</strong></span>
                    ${needsBreakthrough ? '<span class="hv-cap-tag ready">Cần đột phá</span>' : (isMaxCap ? '<span class="hv-cap-tag">Đã đầy cấp</span>' : '')}
                </div>
                <div class="hv-tier-line">
                    <span>Tiến bậc:</span>
                    <div class="hv-flame-row">${renderTierFlamesHtml(h.tier)}</div>
                </div>

                <div class="hv-skew-stats">
                    <div class="hv-skew-row">
                        <span class="hv-sk-k">HP</span>
                        <strong class="hv-sk-v">${fmtNum(h.stats.hp)}</strong>
                        <button type="button" class="hv-info-bang" id="btnHeroStatTip" title="Xem Bạo kích & Bộ trang bị">!</button>
                    </div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Công</span><strong class="hv-sk-v">${fmtNum(h.stats.atk)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Thủ</span><strong class="hv-sk-v">${fmtNum(h.stats.def)}</strong></div>
                    <div class="hv-skew-row"><span class="hv-sk-k">Tốc Độ</span><strong class="hv-sk-v">${fmtNum(h.stats.spd)}</strong></div>
                </div>
                <div class="hv-stat-tip-pop" id="heroStatTipPop" style="display:none;">
                    💥 Bạo kích: <strong>${Math.round(h.stats.critRate * 100)}%</strong> • Bậc ${h.tier}/6
                    ${setBonusHtml ? `<div style="margin-top:3px;">${setBonusHtml}</div>` : ''}
                    ${activeTalentSummary ? `<div style="margin-top:4px;display:flex;flex-wrap:wrap;gap:3px;">${activeTalentSummary}</div>` : ''}
                </div>

                ${renderSkillQuickStripHtml(h, false)}

                <button type="button" class="hv-form-badge" id="btnFormBadgeToggle">
                    <small>Hình thái:</small>
                    <strong>${stageView === 'sprite' ? 'Chibi' : 'Tranh'}</strong>
                </button>
            </div>
            ` : (modalTab === 'gear' ? gearLeftColumnHtml : (modalTab === 'talents' ? talentLeftColumnHtml : (modalTab === 'relics' ? relicLeftColumnHtml : (modalTab === 'upgrade' ? awakenLeftColumnHtml : (modalTab === 'preview' ? '' : `
            <div class="hv-ref-center-drawer">
                <div class="hv-drawer-scroll">${drawerContentHtml}</div>
            </div>
            `)))))}

            <!-- RIGHT FLOATING VERTICAL TAB RAIL (Exact Reference: Dưỡng / Trang bị / Thiên phú / Bảo Khí / Kỹ năng / Thức tỉnh + 🎬) -->
            <div class="hv-ref-right-rail">
                <button type="button" class="hv-rtab${modalTab === 'stats' ? ' active' : ''}" data-heromodaltab="stats">
                    <span>✨</span><small>Dưỡng</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'gear' ? ' active' : ''}" data-heromodaltab="gear">
                    <span>⚔️</span><small>Trang bị</small>${hasFreeSigilSlot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'talents' ? ' active' : ''}" data-heromodaltab="talents">
                    <span>💠</span><small>Thiên phú</small>${hasTalentActionDot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'relics' ? ' active' : ''}" data-heromodaltab="relics">
                    <span>🏺</span><small>Bảo Khí</small>${hasRelicActionDot ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab${modalTab === 'skills' ? ' active' : ''}" data-heromodaltab="skills">
                    <span>⚡</span><small>Kỹ năng</small>
                </button>
                <button type="button" class="hv-rtab${modalTab === 'upgrade' ? ' active' : ''}" data-heromodaltab="upgrade">
                    <span>💥</span><small>Thức tỉnh</small>${aw?.quickReady ? '<span class="notif-dot"></span>' : ''}
                </button>
                <button type="button" class="hv-rtab-circle${modalTab === 'preview' ? ' active' : ''}" data-heromodaltab="preview" title="Xem hoạt ảnh chiến đấu">
                    🎬
                </button>
            </div>

            <!-- BOTTOM FLOATING ACTION STRIP & YELLOW CHEVRON ARROWS -->
            <div class="hv-ref-bottom-bar">
                ${canCycle ? `<button type="button" class="hv-yellow-chevron left" id="btnPrevHero" title="Tướng trước">◀</button>` : '<span class="hv-chevron-spacer"></span>'}

                <div class="hv-ref-bottom-center">
                    ${modalTab === 'stats' ? `
                        <div class="hv-float-cost-line">
                            ${needsBreakthrough
                                ? `🔮 Đột phá Bậc ${h.tier + 1}: <strong>${fmtCompact(h.breakthroughGoldCost)}🪙</strong> • <strong>${fmtCompact(h.breakthroughStoneCost)}🔮</strong>`
                                : (isMaxCap
                                    ? `🏆 Đã đạt cấp tối đa Bậc 6 (Lv.${h.level})`
                                    : `⬆ Lv.${h.level + 1}: <strong>${fmtCompact(h.nextLevelGoldCost)}🪙</strong> • <strong>${fmtCompact(h.nextLevelExpCost)}📘</strong>`)}
                        </div>
                        <div class="hv-float-upgrade-row">
                            <button class="btn ${needsBreakthrough ? 'btn-secondary' : 'btn-primary'} btn-xs" id="btnModalLv1" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>⬆ Tăng cấp</button>
                            <button class="btn btn-secondary btn-xs" id="btnModalLv5" ${h.level >= h.maxLevelForTier ? 'disabled' : ''}>+5 Cấp</button>
                            <button class="btn btn-gold btn-xs${needsBreakthrough ? ' hv-bt-pulse' : ''}" id="btnModalBt" ${h.level < h.maxLevelForTier || h.tier >= 6 ? 'disabled' : ''}>🔥 Đột phá</button>
                        </div>
                    ` : (modalTab === 'gear' ? `
                        <div class="hv-gear-bottom-actions">
                            ${canQuickEquip ? `<button type="button" class="hv-green-cta gold-cta" id="btnGearQuickEquip">⚡ Mặc nhanh</button>` : ''}
                            <button type="button" class="hv-green-cta" id="btnGearQuickUnequip" ${equippedCount === 0 ? 'disabled' : ''}>Gỡ nhanh</button>
                            <button type="button" class="hv-green-cta gold-cta" id="btnGearCraftSigil">🔮 Ấn Ký</button>
                        </div>
                    ` : (modalTab === 'talents' ? `
                        <div class="hv-talent-bottom-actions">
                            <button type="button" class="hv-talent-cta-yellow" id="btnViewHeroTalents">Xem Thiên Phú</button>
                            <button type="button" class="hv-talent-cta-blue" id="btnQuickMergeTalents">⚡ Ghép Nhanh${unequippedTalentItems.some(ti => ti.canMerge) ? '<span class="notif-dot"></span>' : ''}</button>
                            <button type="button" class="hv-talent-cta-green" id="btnOpenTalentShop">Tiệm Thiên Phú</button>
                        </div>
                    ` : (modalTab === 'relics' ? `
                        <div class="hv-relic-bottom-actions">
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicCodex">Sổ tay</button>
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicExplore">Thám hiểm</button>
                            <button type="button" class="hv-relic-cta-yellow" id="btnRelicShop">Cửa Hàng</button>
                        </div>
                    ` : (modalTab === 'upgrade' && aw?.canAwakenFurther ? `
                        <div class="hv-awaken-cta-stack">
                            <div class="hv-awaken-cost-bar">
                                ${(aw.stoneCost || 0) > 0 ? `<span class="hv-awaken-cost-item${ownedStones >= aw.stoneCost ? '' : ' lack'}" title="Đá Tiến Bậc">🔮 ${fmtCompact(ownedStones)}/${fmtCompact(aw.stoneCost)}</span>` : ''}
                                ${(aw.goldCost || 0) > 0 ? `<span class="hv-awaken-cost-item${ownedGold >= aw.goldCost ? '' : ' lack'}" title="Vàng">🪙 ${fmtCompact(ownedGold)}/${fmtCompact(aw.goldCost)}</span>` : ''}
                            </div>
                            <button type="button" class="hv-awaken-cta-green${allAwakenSelected ? ' ready' : ''}" id="btnAwakenConfirm">
                                Thức Tỉnh
                            </button>
                        </div>
                    ` : (modalTab === 'preview' ? renderHeroPreviewDockHtml(activePreviewMode) : '')))))}
                </div>

                ${canCycle ? `<button type="button" class="hv-yellow-chevron right" id="btnNextHero" title="Tướng kế tiếp">▶</button>` : '<span class="hv-chevron-spacer"></span>'}
            </div>
        </div>
    `;

    mountHeroStageIdleCanvases(body);

    const btnExitHeroPrev = document.getElementById('btnExitPreview');
    if (btnExitHeroPrev) {
        btnExitHeroPrev.onclick = () => {
            state.heroModalTab = 'stats';
            renderHeroModal(h);
        };
    }

    body.querySelectorAll('[data-heromodaltab]').forEach(btn => {
        btn.onclick = () => {
            state.heroModalTab = btn.dataset.heromodaltab || 'stats';
            renderHeroModal(h);
        };
    });

    body.querySelectorAll('.hv-sk-sq[data-jump-skill]').forEach(tile => {
        tile.onclick = () => {
            openSkillDetailPopup(h, Number(tile.dataset.jumpSkill), false);
        };
    });
    body.querySelectorAll('[data-open-skill-idx]').forEach(card => {
        card.onclick = () => {
            openSkillDetailPopup(h, Number(card.dataset.openSkillIdx), false);
        };
    });

    const tipBtn = document.getElementById('btnHeroStatTip');
    if (tipBtn) {
        tipBtn.onclick = () => {
            openHeroStatsDetailModal(h, h.stats, `Lv.${h.level} • Bậc ${h.tier}/6 • ${formatStarTierLabel(h.stars)}`);
        };
    }

    const doToggleStage = () => {
        state.heroStageView = state.heroStageView === 'sprite' ? 'art' : 'sprite';
        renderHeroModal(h);
    };
    const toggleBtn = document.getElementById('btnToggleStageView');
    if (toggleBtn) toggleBtn.onclick = doToggleStage;
    const formBadge = document.getElementById('btnFormBadgeToggle');
    if (formBadge) formBadge.onclick = doToggleStage;
    const skinBtn = document.getElementById('btnHeroSkin');
    if (skinBtn) skinBtn.onclick = () => openSkinPopup(h, () => { const fresh = findHero(h.id); if (fresh) renderHeroModal(fresh); });

    const btnQuickEquip = document.getElementById('btnGearQuickEquip');
    if (btnQuickEquip) {
        btnQuickEquip.onclick = () => withActionLock(async () => {
            try {
                let count = 0;
                for (const s of slotOrder) {
                    if (equippedItems.some(eq => eq.slotType === s.type)) continue;
                    const best = allEquips
                        .filter(eq => eq.slotType === s.type && !eq.equippedHeroId)
                        .sort((a, b) => (b.maxEnhanceLevel - a.maxEnhanceLevel) || (b.enhanceLevel - a.enhanceLevel) || (a.id - b.id))[0];
                    if (best) {
                        await GameApi.equipGear(best.id, h.id);
                        count++;
                    }
                }
                if (count > 0) {
                    showToast(`Đã mặc nhanh ${count} trang bị cho ${h.name}!`);
                    await refreshState();
                } else {
                    showToast('Không còn trang bị trống phù hợp trong túi.', true);
                }
            } catch (e) { showToast(e.message, true); }
        });
    }

    const btnQuickUnequip = document.getElementById('btnGearQuickUnequip');
    if (btnQuickUnequip) {
        btnQuickUnequip.onclick = () => withActionLock(async () => {
            try {
                for (const eq of equippedItems) {
                    await GameApi.unequipGear(eq.id);
                }
                showToast(`Đã gỡ nhanh toàn bộ trang bị của ${h.name}!`);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }

    if (canCycle) {
        document.getElementById('btnPrevHero').onclick = () => {
            const prev = navList[(navIdx - 1 + navList.length) % navList.length];
            state.selectedHeroId = prev.id;
            state.awakenDraft = null;
            renderHeroModal(prev);
        };
        document.getElementById('btnNextHero').onclick = () => {
            const next = navList[(navIdx + 1) % navList.length];
            state.selectedHeroId = next.id;
            state.awakenDraft = null;
            renderHeroModal(next);
        };
    }

    bindModalPreviewCanvas(h, activePreviewMode);

    body.querySelectorAll('.modal-gear-slot').forEach(el => {
        el.onclick = () => {
            const slotType = el.dataset.slot;
            const currentEq = (h.equippedItems || []).find(eq => eq.slotType === slotType);
            if (currentEq) {
                openEquipmentUpgradeModal(currentEq.id, h);
            } else {
                openHeroGearPickerPopup(h, slotType);
            }
        };
    });

    body.querySelectorAll('.modal-sigil-slot').forEach(el => {
        el.onclick = () => {
            if (el.dataset.locked === '1') {
                const req = el.dataset.reqstars || '9';
                showToast(`Ô Ấn Ký này mở khóa khi tướng đạt ${req}★! Đang chuyển sang Thức Tỉnh...`);
                state.heroModalTab = 'upgrade';
                renderHeroModal(h);
                return;
            }
            const slotIdx = Number(el.dataset.sigilslot);
            const sigilId = el.dataset.sigilid ? Number(el.dataset.sigilid) : null;
            if (sigilId && !hasHvbvUi()) {
                openSigilDetailModal(sigilId, h, slotIdx);
            } else {
                openSigilPickerPopup(h, slotIdx);
            }
        };
    });

    const btnGearCraftSigil = document.getElementById('btnGearCraftSigil');
    if (btnGearCraftSigil) {
        btnGearCraftSigil.onclick = () => openCraftSigilPopup();
    }

    const btnTalentHelp = document.getElementById('btnTalentHelpTip');
    if (btnTalentHelp) {
        btnTalentHelp.onclick = () => {
            const pop = document.getElementById('heroTalentHelpPop');
            if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
        };
    }

    const btnViewTalents = document.getElementById('btnViewHeroTalents');
    if (btnViewTalents) {
        btnViewTalents.onclick = () => openViewHeroTalentsPopup(h);
    }

    const btnQuickMergeTalents = document.getElementById('btnQuickMergeTalents');
    if (btnQuickMergeTalents) {
        btnQuickMergeTalents.onclick = () => openQuickMergeTalentModal('ALL');
    }

    const btnTalentShop = document.getElementById('btnOpenTalentShop');
    if (btnTalentShop) {
        btnTalentShop.onclick = () => openCraftTalentPopup();
    }

    // Bảo Khí Tab Event Bindings
    body.querySelectorAll('.modal-relic-slot').forEach(el => {
        el.onclick = () => {
            const slotType = el.dataset.rslot;
            const relicId = el.dataset.relicid ? Number(el.dataset.relicid) : null;
            if (relicId) {
                openRelicDetailModal(relicId, h);
            } else {
                openRelicPickerPopup(h, slotType);
            }
        };
    });
    const btnRelicMgr = document.getElementById('btnRelicSetManager');
    if (btnRelicMgr) btnRelicMgr.onclick = () => openRelicSetManagerModal(h);
    const btnRelicCore = document.getElementById('btnRelicCoreInfo');
    if (btnRelicCore) btnRelicCore.onclick = () => openRelicSetManagerModal(h);
    const btnRelicLink = document.getElementById('btnRelicLinkBonus');
    if (btnRelicLink) btnRelicLink.onclick = () => openRelicSetManagerModal(h);
    const btnRelicHelp = document.getElementById('btnRelicHelpTip');
    if (btnRelicHelp) {
        btnRelicHelp.onclick = () => {
            const pop = document.getElementById('heroRelicHelpPop');
            if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
        };
    }
    const btnRelicCodex = document.getElementById('btnRelicCodex');
    if (btnRelicCodex) btnRelicCodex.onclick = () => openRelicCodexModal();
    const btnRelicExplore = document.getElementById('btnRelicExplore');
    if (btnRelicExplore) btnRelicExplore.onclick = () => openRelicExploreModal();
    const btnRelicShop = document.getElementById('btnRelicShop');
    if (btnRelicShop) btnRelicShop.onclick = () => openRelicShopModal();

    body.querySelectorAll('.hv-talent-sq.locked').forEach(btn => {
        btn.onclick = () => {
            const req = btn.dataset.reqstars;
            showToast(`Ô này mở khóa khi tướng đạt ${req}★! Đang chuyển sang Tăng sao...`);
            state.heroModalTab = 'upgrade';
            renderHeroModal(h);
        };
    });
    body.querySelectorAll('.btn-pick-talent').forEach(btn => {
        btn.onclick = () => {
            openTalentPickerPopup(h, Number(btn.dataset.slot));
        };
    });
    body.querySelectorAll('.btn-open-eq-talent').forEach(btn => {
        btn.onclick = () => {
            const slotIdx = Number(btn.dataset.slot);
            const slot = (h.talents || []).find(s => s.slotIndex === slotIdx);
            if (slot && slot.equipped) {
                openEquippedTalentDetailPopup(h, slot);
            }
        };
    });

    const btnLv1 = document.getElementById('btnModalLv1');
    if (btnLv1) btnLv1.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 1), 'Đã tăng 1 cấp!');
    const btnLv5 = document.getElementById('btnModalLv5');
    if (btnLv5) btnLv5.onclick = () => runAction(() => GameApi.levelUpHero(h.id, 5), 'Đã tăng cấp nhanh!');
    const btnBt = document.getElementById('btnModalBt');
    if (btnBt) btnBt.onclick = () => runAction(() => GameApi.breakthroughHero(h.id), 'Đột phá thành công!');
    const btnReset = document.getElementById('btnModalReset');
    if (btnReset) btnReset.onclick = async () => {
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Xác nhận',
            ribbonAccent: 'Tái Sinh',
            sectionTitle: 'Thông tin tái sinh',
            avatarHtml: heroAvatarHtml(h, 44),
            title: `${h.name} • Lv.${h.level} (Bậc ${h.tier})`,
            desc: 'Đưa tướng về Lv.1 (Bậc 1) mà vẫn giữ nguyên bản thể và số sao.',
            note: 'Hoàn trả 100% Vàng, EXP và Đá Đột Phá đã đầu tư vào tướng này.',
            cancelLabel: 'Hủy',
            confirmLabel: 'Tái Sinh',
            confirmTone: 'yellow'
        });
        if (!ok) return;
        runAction(() => GameApi.resetHero(h.id), 'Đã hoàn trả 100% tài nguyên!');
    };

    const btnAwSelf = document.getElementById('btnAwakenMatSelf');
    if (btnAwSelf && aw) btnAwSelf.onclick = () => openAwakenSelfModal(h, aw, awDraft);

    const btnAwPartner = document.getElementById('btnAwakenMatPartner');
    if (btnAwPartner && aw) btnAwPartner.onclick = () => openAwakenPartnerPickerModal(h, aw, awDraft);

    const btnAwFaction = document.getElementById('btnAwakenMatFaction');
    if (btnAwFaction && aw) btnAwFaction.onclick = () => openAwakenFactionFodderModal(h, aw, awDraft);

    const doSplitToShards = () => withActionLock(async () => {
        if (!h.canSplitToShards) {
            showToast(h.splitBlockReason || 'Không đủ điều kiện tách tướng.', true);
            return;
        }
        const totalShards = 50 + (h.shards || 0);
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Xác nhận',
            ribbonAccent: 'Tách Tướng',
            sectionTitle: 'Tách bản thể thành Mảnh',
            avatarHtml: heroAvatarHtml(h, 44),
            title: `${h.name} • Lv.1 (${formatStarTierLabel(h.stars)})`,
            desc: `Chuyển đổi bản thể này thành +${totalShards} 🧩 Mảnh ${h.name}.`,
            note: 'Bản thể Lv.1 này sẽ biến mất và toàn bộ Mảnh được cộng thẳng vào bản thể chính cùng tướng.',
            cancelLabel: 'Hủy',
            confirmLabel: 'Tách Ngay',
            confirmTone: 'yellow'
        });
        if (!ok) return;
        try {
            const res = await GameApi.splitHeroToShards(h.id);
            closeHeroModal();
            showToast(res.message);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    });
    const btnTopSplit = document.getElementById('btnTopSplitToShards');
    if (btnTopSplit) btnTopSplit.onclick = doSplitToShards;

    const btnAwakenConfirm = document.getElementById('btnAwakenConfirm');
    if (btnAwakenConfirm && aw) {
        btnAwakenConfirm.onclick = () => withActionLock(async () => {
            if (!selfReady) {
                showToast(`Thiếu bản thể ${aw.selfName}. Hãy quay thêm bản thể hoặc chạm ô ${aw.selfName}!`, true);
                openAwakenSelfModal(h, aw, awDraft);
                return;
            }
            if (aw.partnerTemplateCode && partnerSelectedCount < 1) {
                showToast(`Chưa chọn tướng chỉ định ${aw.partnerName}. Hãy chạm vào ô ${aw.partnerName}!`, true);
                openAwakenPartnerPickerModal(h, aw, awDraft);
                return;
            }
            if (factionSelectedCount < aw.factionFoddersNeeded) {
                showToast(`Cần chọn đủ ${aw.factionFoddersNeeded} phôi cùng hệ ${h.factionName} (đã chọn ${factionSelectedCount}/${aw.factionFoddersNeeded}).`, true);
                openAwakenFactionFodderModal(h, aw, awDraft);
                return;
            }
            if ((aw.stoneCost || 0) > 0 && (state.data?.profile?.breakthroughStones ?? 0) < aw.stoneCost) {
                showToast(`Cần ${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc để Thức Tỉnh lên ${formatStarTierLabel(aw.nextStars)}.`, true);
                return;
            }
            const consumedSummary = [];
            for (const sid of awDraft.selfFodderHeroIds) {
                const sh = findHero(sid);
                if (sh) consumedSummary.push(`Bản thể ${sh.name} (Lv.${sh.level})`);
            }
            const selfByShards = Math.max(0, aw.selfCopiesNeeded - awDraft.selfFodderHeroIds.length);
            if (selfByShards > 0) {
                consumedSummary.push(`${selfByShards * 50} Mảnh ${aw.selfName}`);
            }
            if (aw.partnerTemplateCode) {
                if (awDraft.partnerMode === 'HERO' && awDraft.partnerFodderHeroId) {
                    const ph = findHero(awDraft.partnerFodderHeroId);
                    if (ph) consumedSummary.push(`Tướng chỉ định ${ph.name} (Lv.${ph.level})`);
                } else {
                    consumedSummary.push(`50 Mảnh ${aw.partnerName}`);
                }
            }
            for (const fid of awDraft.factionFodderHeroIds) {
                const fh = findHero(fid);
                if (fh) consumedSummary.push(`Phôi ${fh.name} (Lv.${fh.level})`);
            }
            for (const fsid of awDraft.factionShardHeroIds) {
                const fsh = findHero(fsid);
                if (fsh) consumedSummary.push(`30 Mảnh ${fsh.name}`);
            }
            if ((aw.stoneCost || 0) > 0) {
                consumedSummary.push(`${fmtNum(aw.stoneCost)} 🔮 Đá Tiến Bậc`);
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Thức Tỉnh',
                sectionTitle: 'Tiến hóa Thức Tỉnh',
                avatarHtml: heroAvatarHtml(h, 44),
                title: `${h.name}: ${formatStarTierLabel(h.stars)} ➜ ${formatStarTierLabel(aw.nextStars)}`,
                desc: `Cấp tối đa ${aw.currentMaxLevel} ➜ ${aw.nextMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel} ➜ Lv.${aw.nextSkillLevel}`,
                sub: consumedSummary.length > 0 ? `Tiêu hao: ${consumedSummary.join(' • ')}` : '',
                note: 'Hoàn trả 100% Vàng, EXP, Đá Tiến Bậc & tự động tháo Trang bị / Thiên Phú của tướng phôi về túi đồ.',
                cancelLabel: 'Hủy',
                confirmLabel: 'Thức Tỉnh',
                confirmTone: 'green'
            });
            if (!ok) return;
            try {
                await GameApi.awakenHero(h.id, {
                    selfFodderHeroIds: awDraft.selfFodderHeroIds,
                    partnerFodderHeroId: awDraft.partnerMode === 'HERO' ? awDraft.partnerFodderHeroId : null,
                    usePartnerHeroAsFodder: awDraft.partnerMode === 'HERO',
                    factionFodderHeroIds: awDraft.factionFodderHeroIds,
                    factionShardHeroIds: awDraft.factionShardHeroIds
                });
                state.awakenDraft = null;
                showToast(`🌟 Thức Tỉnh thành công ${h.name} lên ${formatStarTierLabel(aw.nextStars)}!`);
                await refreshState();
            } catch (e) {
                showToast(e.message, true);
            }
        });
    }
}

export {
    closeHeroModal, renderCodexModal, renderHeroModal
};
