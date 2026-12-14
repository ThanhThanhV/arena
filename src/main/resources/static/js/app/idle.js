// Module app/idle.js — Epic 12 / BL-54 & BL-55: màn Ra Trận = cảnh treo máy sống như bản gốc Học Viện Bá Vương.
// Đội hình hiện tại đánh quái liên tục trên canvas (GET /api/campaign/idle-battle — chỉ để xem, không thưởng),
// đống vàng ở giữa = Rương treo máy (bấm mở popup Lợi ích treo máy), nút "Bắt đầu chiến" đánh ải tiếp theo.
// Tab "Mạo Hiểm" ở thanh dưới mở danh sách Tháp / Tháp Hệ / Phó Bản / Boss (campaignListView).

import { GameApi } from '../api.js?v=hvbv125';
import { BattleCanvasRenderer } from '../battle-canvas.js?v=hvbv147';
import { assetLoader, fmtDuration, state } from './core.js';
import { openAfkBenefitsModal, openQuickBattleModal } from './afk.js';
import { startStageBattle } from './battle.js';
import { switchPveSubTab } from './pve.js';
import { switchTab } from './shell.js';
import { openRecommendPopup } from './team-tools.js';

let idleRenderer = null;
let idleTimer = null;
let idleToken = 0;

function isIdleVisible() {
    const v = document.getElementById('idleView');
    return state.activeTab === 'battle' && v && v.style.display !== 'none';
}

/** Hiển thị "nhà" của tab Ra Trận: cảnh treo máy (mặc định) hoặc danh sách Mạo Hiểm. Ẩn màn đánh. */
function showBattleHome(view) {
    if (view) state.battleView = view;
    const listMode = state.battleView === 'list';
    const idleEl = document.getElementById('idleView');
    const listEl = document.getElementById('campaignListView');
    const arenaEl = document.getElementById('arenaView');
    if (arenaEl) arenaEl.style.display = 'none';
    if (idleEl) idleEl.style.display = listMode ? 'none' : 'flex';
    if (listEl) listEl.style.display = listMode ? 'block' : 'none';
    if (listMode) {
        stopIdleScene();
    } else {
        renderIdleHud();
        startIdleScene();
    }
    document.dispatchEvent(new CustomEvent('hv:battle-view'));
}

/** Gọi khi chuyển sang màn đánh thật hoặc rời tab Ra Trận. */
function stopIdleScene() {
    idleToken++;
    if (idleTimer) { clearTimeout(idleTimer); idleTimer = null; }
    idleRenderer?.stop();
}

function startIdleScene() {
    if (!state.data || !isIdleVisible()) return;
    const myToken = ++idleToken;
    const canvas = document.getElementById('idleCanvas');
    if (!canvas) return;
    if (!idleRenderer) {
        idleRenderer = new BattleCanvasRenderer(canvas, assetLoader, {
            logicalWidth: 480,
            logicalHeight: 700,
            suppressHudRelics: true,
            onComplete: () => {
                if (myToken !== idleToken) return;
                // Nghỉ một nhịp rồi đánh đợt quái mới — giống cảnh treo máy liên tục của bản gốc
                idleTimer = setTimeout(() => startIdleScene(), 900);
            }
        });
    } else {
        idleRenderer.callbacks.onComplete = () => {
            if (myToken !== idleToken) return;
            idleTimer = setTimeout(() => startIdleScene(), 900);
        };
    }
    idleRenderer.setSpeed(1);
    GameApi.getIdleBattle()
        .then((report) => {
            if (myToken !== idleToken || !isIdleVisible()) return;
            idleRenderer.playReport(report, {});
        })
        .catch(() => {
            // Chưa có đội hình hoặc lỗi mạng: thử lại sau, không làm phiền người chơi
            if (myToken === idleToken) idleTimer = setTimeout(() => startIdleScene(), 5000);
        });
}

/** Cập nhật chữ/đồng hồ trên màn treo máy; gọi mỗi giây từ shell.updateAfkTick. */
function renderIdleHud() {
    if (!state.data) return;
    const p = state.data.profile;
    const stages = state.data.stages || [];
    const nextNo = Math.min(stages.length, p.highestClearedStage + 1);
    const next = stages[nextNo - 1];
    const setText = (id, txt) => { const el = document.getElementById(id); if (el) el.textContent = txt; };
    if (next) {
        const t = next.title || '';
        setText('idleStageName', t.includes(next.stageCode) ? t : `${t} - Ải ${next.stageCode || nextNo}`.replace(/^ - /, ''));
    }
    const allCleared = p.highestClearedStage >= stages.length;
    setText('idleFightLabel', allCleared ? 'Đánh lại ải cuối' : 'Bắt đầu chiến');

    // Mốc thưởng kiểu "Vượt 90 ải tặng Mảnh Thần Khí": ải Boss kế tiếp (mỗi 5 ải)
    const nextBoss = Math.min(stages.length, Math.ceil((p.highestClearedStage + 1) / 5) * 5);
    setText('idleMilestone', allCleared
        ? `Đã vượt toàn bộ ${stages.length} ải`
        : `Vượt ${nextBoss} ải mở chương mới ${Math.min(p.highestClearedStage, nextBoss)}/${nextBoss}`);

    const afk = state.data.afkStatus;
    if (afk) {
        const extraSec = Math.floor((Date.now() - state.afkLoadedAt) / 1000);
        const elapsed = Math.min(afk.maxSeconds, afk.elapsedSeconds + extraSec);
        setText('idlePileTimer', fmtDuration(elapsed));
        const pile = document.getElementById('btnIdlePile');
        if (pile) {
            const fill = elapsed / afk.maxSeconds;
            pile.style.setProperty('--pile-scale', String(0.72 + 0.4 * fill));
            pile.classList.toggle('full', elapsed >= afk.maxSeconds);
        }
        const left = Math.max(0, afk.quickBattleMaxDaily - afk.quickBattleUsedToday);
        const quickDot = document.getElementById('idleQuickDot');
        if (quickDot) quickDot.style.display = afk.nextQuickBattleGemCost === 0 && left > 0 ? 'block' : 'none';
    }
}

function bindIdleEvents() {
    document.getElementById('btnIdlePile')?.addEventListener('click', () => openAfkBenefitsModal());
    document.getElementById('btnIdleQuick')?.addEventListener('click', () => openQuickBattleModal());
    document.getElementById('btnIdleFormation')?.addEventListener('click', () => openRecommendPopup());
    document.getElementById('btnIdleFight')?.addEventListener('click', () => {
        if (!state.data) return;
        const p = state.data.profile;
        const nextStage = Math.min(state.data.stages.length, p.highestClearedStage + 1);
        stopIdleScene();
        startStageBattle(nextStage);
    });
    document.getElementById('btnIdleMap')?.addEventListener('click', () => {
        showBattleHome('list');
        switchPveSubTab('campaign');
    });
    document.getElementById('btnIdleQuests')?.addEventListener('click', () => {
        document.getElementById('btnOpenQuests')?.click();
    });
    document.getElementById('btnNavAdventure')?.addEventListener('click', () => {
        if (!state.pveSubTab || state.pveSubTab === 'campaign') state.pveSubTab = 'tower';
        state.battleView = 'list';
        switchTab('battle');
        switchPveSubTab(state.pveSubTab);
    });
    window.addEventListener('resize', () => { if (isIdleVisible()) startIdleScene(); });
}

export {
    showBattleHome, startIdleScene, stopIdleScene, renderIdleHud, bindIdleEvents, isIdleVisible
};
